class_name SunlitShallows
extends Node
## Canonical presentation and interaction adapter. Mission/research/story own all progress.
const DATA: NarrativeCatalog = preload("res://resources/story/sunlit_narrative.tres")
var scene: ShelfPrototype
var active: bool = false
var buoy: EmergencyBuoyVisual
var guide: SunlitFieldGuide
var dressing: SunlitDressing
var ocean: SunlitOcean
var _old_spawn: Vector2
var _old_base: Vector2
var _old_station: Vector2
var departure: HalcyonDeparture
var _water_polygon: PackedVector2Array
var _water_color: Color
var boundary: StaticBody2D
var _needs_rebase: bool = false
var _previous_scan_gate: Callable
var _plate_description: String = ""
func setup(owner_scene: ShelfPrototype) -> void:
	scene = owner_scene
	assert(DATA.is_valid())
	_water_color = (scene.region.get_node("Water") as Polygon2D).color
	_water_polygon = (scene.region.get_node("Water") as Polygon2D).polygon
	dressing = SunlitDressing.new()
	dressing.z_index = -2
	scene.region.add_child(dressing)
	dressing.hide()
	departure = HalcyonDeparture.new()
	departure.name = "HalcyonDeparture"
	scene.region.add_child(departure)
	departure.hide()
	_old_spawn = scene.region.spawn.position
	_old_base = scene.region.base_zone.position
	_old_station = scene.station.position
	ocean = SunlitOcean.new()
	scene.region.add_child(ocean)
	ocean.configure(scene)
	ocean.hide()
	buoy = EmergencyBuoyVisual.new()
	buoy.position = SunlitSurveyData.BUOY
	buoy.hide()
	scene.region.add_child(buoy)
	boundary = StaticBody2D.new()
	boundary.collision_layer = 0
	boundary.collision_mask = 2
	scene.region.add_child(boundary)
	boundary.name = "OceanSurfaceBoundary"
	var collision: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(22000,1000)
	collision.shape = shape
	collision.position = Vector2(11000,-500)
	boundary.add_child(collision)
	boundary.hide()
	dressing.configure(scene.region,boundary,[scene.creature,scene.predator])
	scene.submarine.simulation_enabled_changed.connect(dressing.set_simulating)
	scene.excavation.geometry_changed.connect(dressing.refresh_surfaces)
	_previous_scan_gate = scene.research.completion_gate
	scene.research.completion_gate = _before_scan_completion
	scene.research.scan_completed.connect(_scan_completed)
	scene.story.choice_applied.connect(_choice_applied)
	scene.missions.missions_changed.connect(_refresh)
	scene.missions.records_restored.connect(_refresh)
	if scene.saves!=null: scene.saves.checkpoint_restored.connect(_refresh)
	guide = SunlitFieldGuide.new()
	add_child(guide)
	guide.setup(scene)
	scene.discoveries.registry_changed.connect(_refresh)
	scene.revision.ui.show_title()
	var headlight: SubmarineHeadlight = SubmarineHeadlight.new()
	add_child(headlight)
	headlight.configure(scene)
	_refresh()
func state() -> String:
	return String(scene.missions.snapshot()[String(SunlitShallowsData.MISSION)].state)
func entry(id: StringName) -> NarrativeEntry:
	for item: Resource in DATA.entries:
		if item.stable_id==id: return item.duplicate(true) as NarrativeEntry
	return null
func primary_title() -> String:
	if scene.journey!=null and scene.journey.state.phase=="prototype": return "Continue prototype expedition"
	if scene.journey!=null and scene.journey.caves(): return "Continue The Drowned Caves"
	if scene.journey!=null and scene.journey.vents(): return "Continue The Furnace Vents"
	if scene.journey!=null and scene.journey.plain(): return "Continue The Hollow Plain"
	if scene.journey!=null and scene.journey.gardens(): return "Continue The Lumen Gardens"
	if scene.journey!=null and scene.journey.trench(): return "Continue The Halvard Trench"
	if scene.journey!=null and scene.journey.state.phase!="sunlit": return "Continue The Twilight Shelf"
	return "Begin The Sunlit Shallows" if state()=="available" else "Continue The Sunlit Shallows"
func start() -> void:
	if scene.journey!=null and scene.journey.state.phase!="sunlit":
		scene.journey.continue_from_title()
		return
	if not scene.revision.can_write(): return
	var saved: Dictionary = scene.saves._state.player
	var at: Vector2 = Vector2(saved.position[0],saved.position[1])
	_needs_rebase = state()=="available" or not SunlitShallowsData.BOUNDS.has_point(at)
	if _needs_rebase:
		show_briefing()
	else:
		_activate(true)
		scene.revision.ui.title_page.hide()
		scene.revision.start()
		scene.missions.reconcile()
		scene.narrative._silent_refresh()
func show_briefing() -> void:
	scene.revision.ui.title_page.hide()
	var body: String = entry(&"sunlit-arrival").text
	if scene.saves.has_checkpoint(): body += "\n\nThis expedition launches from Halcyon. Existing observations, choices and technology remain archived; accepting replaces the vessel's departure checkpoint."
	scene.revision.ui.show_story_page("THE SUNLIT SHALLOWS / HALCYON",body,"Accept first dive" if state()=="available" else "Resume from Halcyon",launch,&"LaunchSunlit",cancel_briefing)
	scene.revision.ui.add_story_option("Ask Okafor about the anomalies",ask_okafor,&"AskOkafor")
func ask_okafor() -> void:
	scene.revision.ui.show_story_page("OKAFOR / HALCYON RADIO",entry(&"sunlit-anomalies").text,"Back to briefing",show_briefing,&"BackBriefing",show_briefing)
func cancel_briefing() -> void:
	if active and state()=="available": _activate(false)
	scene.revision.ui.radio_page.hide()
	scene.revision.ui.show_title()
func launch() -> void:
	if not scene.revision.ui.radio_page.visible or not scene.revision.can_write(): return
	_activate(true)
	if scene.saves.new_expedition()!=OK:
		scene.revision.ui.add_story_notice("Launch not saved. Recover the existing checkpoint before retrying.")
		return
	if state()=="available" and scene.missions.accept(SunlitShallowsData.MISSION)!=OK:
		scene.revision.ui.add_story_notice("Mission not accepted. Records retained; recover or retry the save.")
		return
	scene.revision.ui.radio_page.hide()
	scene.revision.start()
	scene.missions.reconcile()
func start_prototype() -> void:
	if scene.journey!=null:
		if scene.saves.transfer_prototype()!=OK: return
		await scene.journey.settle_camera()
		scene.revision.ui.title_page.hide()
		scene.resume_route()
		return
	_activate(false)
	scene.revision.ui.title_page.hide()
	scene.revision.start()
func _activate(value: bool) -> void:
	active = value
	scene.region.spawn.position = SunlitSurveyData.SPAWN if value else _old_spawn
	scene.region.base_zone.position = SunlitSurveyData.SPAWN if value else _old_base
	scene.station.position = SunlitSurveyData.SPAWN if value else _old_station
	ocean.visible = value
	guide.set_enabled(value)
	for echo: SonarRevealTarget in scene.region.get_node("SonarTargets").get_children():
		if echo.target_id==SunlitShallowsData.ECHO:
			echo.requires_clear_path = value
			echo.receiver.profile.maximum_range_units = SunlitSurveyData.BUOY_ECHO_RANGE if value else 1000000.0
	for definition: ScanDefinition in scene.research._catalog.targets:
		if definition.stable_id==&"shelf-calibration-plate":
			if _plate_description.is_empty(): _plate_description = definition.description
			definition.description = "The engraved reference face checks the scanner against a known scientific baseline. Fine intervals and weathered brass distinguish the manufactured instrument from the surrounding mineral deposits. Halcyon uses these marks to compare field measurements." if value else _plate_description
	dressing.visible = value
	departure.visible = value
	(scene.region.get_node("Water") as Polygon2D).color = Color("123643") if value else _water_color
	(scene.region.get_node("Water") as Polygon2D).polygon = SunlitSurveyData._rect(Rect2(0,0,22000,2600)) if value else _water_polygon
	boundary.visible = value
	boundary.collision_layer = 1 if value else 0
	(scene.hud.identity_container().get_node("Vessel") as Label).text = "LANTERN-2" if value else "NERIS / 01"
	scene.missions.progress_filter = _is_chapter if value else Callable()
	scene.narrative.entries_provider = entries if value else Callable()
	scene.narrative.guidance_provider = guidance if value else Callable()
	scene.narrative.conclusion_provider = concluded if value else Callable()
	scene.narrative.debrief_ready_provider = can_debrief if value else Callable()
	scene.narrative.debrief_provider = debrief if value else Callable()
	scene.exploration_map.presentation_bounds = SunlitShallowsData.BOUNDS if value else Rect2()
	scene.exploration_map.presentation_excluded_ids.clear()
	if value: scene.exploration_map.presentation_excluded_ids.append(&"shelf-overlook")
	if value:
		for point: Dictionary in ShelfChapterData.POINTS:
			if point.at.x>=3900: scene.exploration_map.presentation_excluded_ids.append(StringName(point.id))
	scene.exploration_map.canvas.report_caption = "BUOY SEARCH AREA · HALCYON" if value else "LAST CONTACT · BASE REPORT"
	scene.region.camera_bounds = SunlitSurveyData.CAMERA if value else ShelfChapterData.BOUNDS
	scene.region.configure_camera(scene.submarine.get_node("Camera2D") as Camera2D)
	(scene.submarine.get_node("Camera2D") as Camera2D).reset_smoothing()
	scene.exploration_map.refresh()
	scene.narrative.presentation_changed()
	for node: Node in scene.region.get_children():
		if node is StationIllustration:
			node.visible = not value
			node.station_name = "HALCYON" if value else "SHELF BASE"
			node.queue_redraw()
	(scene.route_menu.get_node("%Brief") as Label).text = entry(&"sunlit-orders").text if value else "Prototype expedition / NERIS and Shelf Base. Earlier records remain archived."
	_refresh()
func _is_chapter(id: StringName) -> bool:
	return id==SunlitShallowsData.MISSION
func concluded() -> bool:
	return state()=="claimed"
func can_debrief() -> bool:
	return state()=="completed"
func debrief(station: ServiceStation) -> Error:
	if not active or station!=scene.station or not can_debrief(): return ERR_UNAVAILABLE
	var result: Error = station.mission_action(&"claim",SunlitShallowsData.MISSION)
	if result==OK: _refresh()
	return result
func show_debrief() -> void:
	if not active or not scene.revision.ui.dock_page.visible: return
	scene.revision.ui.dock_page.hide()
	var text: String = entry(&"sunlit-debrief").text if concluded() else debrief_text()
	scene.revision.ui.show_story_page("HALCYON / FIRST EXPEDITION",text,"Return to operations" if concluded() or not can_debrief() else "Submit expedition debrief",_submit_debrief,&"SubmitSunlitDebrief",_back_to_dock)
func debrief_text() -> String:
	if not scene.research.is_completed(SunlitShallowsData.BUOY): return "Okafor: We still need Lantern-1's buoy recording. Keep to the shallows and consult the charted search area on your map.\n\n"+guidance()
	var response: String = scene.bloom.response_text() if scene.story.resolved(LightBloomEncounter.ENCOUNTER) else "Crane: The light bloom still needs a deliberate study. A scan or a bottled specimen will suffice."
	return entry(&"sunlit-buoy-recovered").text+"\n\n"+response+"\n\n"+guidance()
func _submit_debrief() -> void:
	if can_debrief():
		if debrief(scene.station)!=OK:
			scene.revision.ui.add_story_notice("Debrief not saved. Your evidence is retained; retry after checkpoint recovery.")
			return
		show_conclusion()
	else: _back_to_dock()
func show_conclusion() -> void:
	scene.revision.ui.show_story_page("THE SUNLIT SHALLOWS / CHAPTER COMPLETE",entry(&"sunlit-debrief").text+"\n\n"+scene.bloom.response_text(),"Return to operations",_back_to_dock,&"FinishSunlit",_back_to_dock)
	if scene.journey!=null: scene.revision.ui.add_story_option("Explore The Twilight Shelf",scene.journey.offer_deploy,&"ExploreTwilight")
func _back_to_dock() -> void:
	scene.revision.ui.radio_page.hide()
	scene.revision.ui.show_dock()
func entries() -> Array[NarrativeEntry]:
	var result: Array[NarrativeEntry] = [entry(&"sunlit-arrival")]
	if state()!="available":
		result.append(entry(&"sunlit-orders"))
		var field: NarrativeEntry = NarrativeEntry.new()
		field.stable_id = &"sunlit-field-course"
		field.title = "Shallows field course"
		field.text = "Use the map to follow charted passages toward the approximate buoy signal. Optional caves have fractured entrances that excavation torpedoes can open; the surface route stays clear. Halcyon rearms the vessel. The volcanic shaft is an optional pressure hazard, not the next chapter. Sonar must reach the hidden buoy before it can be scanned. Unique scientific records earn research XP; revisit them through Map → Research."
		result.append(field)
	if scene.story.resolved(LightBloomEncounter.ENCOUNTER):
		var bloom_entry: NarrativeEntry = NarrativeEntry.new()
		bloom_entry.stable_id = &"sunlit-bloom-observation"
		bloom_entry.title = "Light bloom · field decision"
		bloom_entry.text = scene.bloom.response_text()
		result.append(bloom_entry)
	if scene.research.is_completed(SunlitShallowsData.BUOY): result.append(entry(&"sunlit-buoy-recovered"))
	if concluded(): result.append(entry(&"sunlit-debrief"))
	return result
func log_text() -> String:
	var parts: PackedStringArray = []
	for record: NarrativeEntry in entries(): parts.append(record.title+"\n"+record.text)
	return "\n\n".join(parts)
func guidance() -> String:
	if concluded(): return "CHAPTER COMPLETE · Mara's message is archived · Twilight Shelf exploration available at Halcyon"
	if not scene.story.resolved(LightBloomEncounter.ENCOUNTER): return "Study the light bloom east of Halcyon · scan unharmed or bottle a specimen"
	if not scene.research.is_completed(SunlitShallowsData.BUOY): return "Consult the map · explore the open shelf · search the reported signal area with sonar"
	return "Recording secured · Finish chapter at the buoy / expedition log, or return to Halcyon"
func _scan_completed(id: StringName) -> void:
	if active and id==SunlitShallowsData.BUOY:
		scene.revision.ui.notifications.enqueue("sunlit-buoy-recovered",entry(&"sunlit-buoy-recovered").text,"Wick / Mara’s buoy")
	_refresh()
func _choice_applied(id: StringName,_encounter: StringName) -> void:
	if active:
		scene.narrative._evidence_event(id)
		var collected: bool = id==LightBloomEncounter.COLLECT
		var response: String = "The specimen is secured. We will examine what it can tell us at Halcyon." if collected else "Thank you for leaving the colony intact. We can learn from how it lives, not just from what we take."
		scene.revision.ui.notifications.enqueue("sunlit-bloom-response",response,"Crane" if collected else "Okafor")
	_refresh()
func _refresh() -> void:
	if buoy==null: return
	buoy.recovered = scene.research.is_completed(SunlitShallowsData.BUOY)
	buoy.visible = active and scene.discoveries.state_of(SunlitShallowsData.POI)==DiscoveryRegistry.State.DISCOVERED
	buoy.queue_redraw()
	if not active: return
	scene.exploration_map.canvas.has_report = scene.discoveries.state_of(SunlitShallowsData.POI)==DiscoveryRegistry.State.HIDDEN
	scene.exploration_map.canvas.reported_position = SunlitSurveyData.REPORT
	scene.exploration_map.canvas.queue_redraw()

func can_offer_prototype() -> bool:
	if OS.get_cmdline_user_args().has("--development"): return true
	if scene.saves==null or not scene.saves.has_checkpoint(): return false
	for id: String in scene.missions.snapshot():
		if id!=String(SunlitShallowsData.MISSION) and scene.missions.snapshot()[id].state!="available": return true
	return state()=="available"

func close_buoy_message() -> void:
	scene.revision.ui.notifications.collapse()
func _before_scan_completion(id: StringName) -> Error:
	if id==LightBloomEncounter.SCAN or not active:
		return _previous_scan_gate.call(id) if _previous_scan_gate.is_valid() else OK
	if scene.saves==null or not scene.submarine.scanner.eligible(id): return ERR_UNAVAILABLE
	var proposed: Array[StringName] = scene.research.completed_ids()
	proposed.append(id)
	return scene.saves.commit_research_checkpoint(proposed) if active else scene.saves.commit_progress(&"research",proposed)

func can_review_buoy() -> bool:
	return active and scene.research.is_completed(SunlitShallowsData.BUOY) and scene.submarine.global_position.distance_to(buoy.global_position)<=180.0
func read_buoy() -> Error:
	if not can_review_buoy() or scene.revision.ui.modal(): return ERR_UNAVAILABLE
	if scene.journey!=null and scene.journey.can_finish():
		scene.journey.offer_finish()
		return OK
	scene.revision.ui.notifications.replay("sunlit-buoy-recovered",entry(&"sunlit-buoy-recovered").text,"Wick / Mara’s buoy")
	return OK
