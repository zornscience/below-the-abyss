extends GutTest
## HT-4: Tethys follows you down, and Crane. Coordinates come from HalvardTrenchTethys, HalvardTrenchData and
## HalvardTrenchLayout, never this file.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://ht4-%d.json" % Time.get_ticks_usec()
	game.settings_path = path
	game.expedition_path = path+".expedition.json"
	view.add_child(game)
	game.chapter.start()
	game.chapter.launch()
	game.submarine.set_simulation_enabled(false)
	await wait_physics_frames(3)
func after_each() -> void:
	for stem: String in ["", ".expedition.json", ".discoveries.json", ".research.json", ".missions.json", ".upgrades.json"]:
		for suffix: String in ["", ".bak", ".tmp", ".invalid", ".rejected"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path+stem+suffix))
# ---------------------------------------------------------------- helpers
func _deploy() -> void:
	assert_eq(game.story.apply_choice(LightBloomEncounter.COLLECT),OK)
	game.bloom.reset_session()
	assert_eq(game.discoveries.discover(SunlitShallowsData.POI,&"test/buoy"),OK)
	game.submarine.global_position = SunlitSurveyData.BUOY
	var records: Array[StringName] = game.research.completed_ids()
	records.append(SunlitShallowsData.BUOY)
	assert_eq(game.saves.commit_research_checkpoint(records),OK)
	game.research.restore_completed(records)
	game.missions.reconcile()
	assert_eq(game.saves.finish_sunlit_return(),OK)
	assert_eq(game.saves.transfer_chapter("twilight",true),OK)
func _study(id: StringName) -> void:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	assert_eq(game.submarine.scanner.request_scan(id),OK)
	assert_eq(game.submarine.scanner.advance(5.0),OK)
	assert_true(game.research.is_completed(id))
	game.submarine.set_simulation_enabled(false)
## Twilight evidence, the released sentinel, the tether return and the claimed debrief.
func _claim_twilight() -> void:
	_deploy()
	for id: StringName in [&"twilight-severed-cable",&"twilight-mara-log-one",&"twilight-whaler-marking",&"twilight-net-survey"]: await _study(id)
	game.submarine.global_position = TwilightShelfData.NET-Vector2(90,0)
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.story.apply_choice(TwilightShelfData.RELEASE),OK)
	game.revision.ui.radio_page.hide()
	game.submarine.global_position = TwilightShelfLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_eq(game.missions.claim(TwilightShelfData.MISSION),OK)
## The caves with Mara's required log recorded, then back to Halcyon through the cave anchor.
func _record_caves(required: bool = true) -> void:
	await _claim_twilight()
	assert_eq(game.saves.transfer_chapter("caves",true),OK)
	if required: await _study(DrownedCavesData.REQUIRED)
	game.submarine.global_position = DrownedCavesLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(game.journey.at_station())
## The vents with the data core recorded and the drill decided (or not), back at Halcyon.
func _finish_vents(decide: bool = true) -> void:
	await _record_caves()
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	await _study(FurnaceVentsData.DATA_CORE)
	if decide:
		game.submarine.global_position = FurnaceVentsDrill.HEAD+Vector2(-120,-150)
		game.submarine.velocity = Vector2.ZERO
		game.submarine.set_simulation_enabled(false)
		assert_eq(game.story.apply_choice(FurnaceVentsDrill.SABOTAGE),OK)
		game.revision.ui.radio_page.hide()
	game.submarine.global_position = FurnaceVentsLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(game.journey.at_station())
## The plain with Mara's final log recorded and the Warden answered (or not), back at Halcyon.
func _finish_plain(decide: bool = true,drive_off: bool = false) -> void:
	await _finish_vents()
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("plain",true),OK)
	game.revision.ui.radio_page.hide()
	await _study(HollowPlainData.MARA_FINAL_LOG)
	if decide:
		game.submarine.global_position = HollowPlainWarden.AT+Vector2(-150,-120)
		game.submarine.velocity = Vector2.ZERO
		game.submarine.set_simulation_enabled(false)
		assert_eq(game.story.apply_choice(HollowPlainWarden.DRIVE_OFF if drive_off else HollowPlainWarden.ANSWER),OK)
		game.revision.ui.radio_page.hide()
	game.submarine.global_position = HollowPlainLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(game.journey.at_station())
## The gardens with Mara's air pocket recorded and the given hull installed, back at Halcyon. The default history is
## Listener, so both the graft and the Tethys hull (with its beacon) are open at the dome.
func _finish_gardens(hull: StringName = LumenGardensHull.GRAFT) -> void:
	await _finish_plain()
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("gardens",true),OK)
	game.revision.ui.radio_page.hide()
	await _study(LumenGardensData.AIR_POCKET)
	game.submarine.global_position = LumenGardensData.DOME_AT+Vector2(-420,60)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.story.apply_choice(hull),OK)
	game.revision.ui.radio_page.hide()
	game.submarine.global_position = LumenGardensLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(game.journey.at_station())
func _trench(hull: StringName = LumenGardensHull.GRAFT) -> void:
	await _finish_gardens(hull)
	game.journey.trench_entry_enabled = true
	await game.journey.descend_trench()
	await wait_physics_frames(1)
	game.submarine.set_simulation_enabled(false)
func _to_depth(metres: float) -> void:
	game.submarine.global_position = Vector2(HalvardTrenchLayout.SPAWN.x,metres/0.25)
	game.submarine.velocity = Vector2.ZERO
func _tethys() -> HalvardTrenchTethys:
	return game.journey.trench_tethys
func _scan(id: StringName) -> Error:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	var requested: Error = game.submarine.scanner.request_scan(id)
	if requested==OK: requested = game.submarine.scanner.advance(5.0)
	# The scanner reports OK when the completion gate refuses; the record is what counts.
	if requested==OK and not game.research.is_completed(id): requested = ERR_UNAVAILABLE
	game.submarine.set_simulation_enabled(false)
	return requested
func _delivered(id: String) -> bool:
	return game.revision.ui.notifications.texts.has(id)
# ---------------------------------------------------------------- Tethys follows
func test_two_bounded_drones_patrol_open_water_inside_the_trench() -> void:
	assert_eq(HalvardTrenchTethys.PROFILES.size(),2)
	for profile: RiftStalkerProfile in HalvardTrenchTethys.PROFILES:
		assert_true(profile.is_valid(),"inside the 1,024-cell navigation cap")
		assert_true(Rect2(HalvardTrenchLayout.CAMERA).encloses(profile.navigation_bounds),"each section lies inside the trench")
	assert_lt(HalvardTrenchTethys.PROFILES[0].navigation_bounds.end.y,HalvardTrenchTethys.PROFILES[1].navigation_bounds.position.y,"an upper and a lower section")
	await _trench()
	for profile: RiftStalkerProfile in HalvardTrenchTethys.PROFILES:
		for point: Vector2 in profile.patrol_points: assert_true(game.saves.position_clear(point,profile.body_radius),"patrol point %s is open water" % point)
	assert_true(_tethys().enabled)
	assert_eq(_tethys().drones.actors.size(),2)
	assert_true(game.journey.trench_layout.is_ancestor_of(_tethys()),"drawn in the region the sonar darkness covers")
	assert_false(game.journey.vents_drones.enabled,"the vents drones stay in the vents")
func test_without_the_beacon_the_drones_arrive_behind_partway_down() -> void:
	await _trench(LumenGardensHull.GRAFT)
	assert_eq(_tethys().route,&"behind")
	assert_false(_tethys().drones.enabled,"nothing waits at the anchor")
	assert_false(_delivered("trench-tethys-arrival"))
	_to_depth(HalvardTrenchTethys.BEHIND_DEPTH-200.0)
	_tethys().step(0.1)
	assert_false(_tethys().drones.enabled)
	_to_depth(HalvardTrenchTethys.BEHIND_DEPTH+50.0)
	_tethys().step(0.1)
	assert_true(_tethys().drones.enabled,"they follow once Lantern-2 is partway down")
	assert_eq(game.revision.ui.notifications.texts.get("trench-tethys-arrival"),HalvardTrenchTethys.LINE_BEHIND,"Wick names it; the radio silence does not hold Wick")
	var upper: RiftStalkerProfile = HalvardTrenchTethys.PROFILES[0]
	assert_lt(upper.navigation_bounds.end.y*0.25,HalvardTrenchTethys.BEHIND_DEPTH,"the drones come from above")
func test_with_the_beacon_the_drones_are_already_waiting_at_the_anchor() -> void:
	await _trench(LumenGardensHull.TETHYS)
	assert_true(LumenGardensHull.beacon(game.story))
	assert_eq(_tethys().route,&"beacon")
	assert_true(_tethys().drones.enabled,"already active on arrival")
	assert_eq(game.revision.ui.notifications.texts.get("trench-tethys-arrival"),HalvardTrenchTethys.LINE_BEACON)
	assert_lt(_tethys().drones.nearest_distance(HalvardTrenchLayout.SPAWN),HalvardTrenchTethys.PROFILES[0].navigation_bounds.size.length(),"waiting near the anchor")
func test_wick_never_names_the_beacon() -> void:
	for line: String in [HalvardTrenchTethys.LINE_BEACON,HalvardTrenchTethys.LINE_BEHIND,HalvardTrenchTethys.LINE_CRANE,HalvardTrenchTethys.LINE_PARKED]:
		assert_false(line.to_lower().contains("beacon"),line)
		assert_false(line.to_lower().contains("tracking"),line)
	assert_eq(HalvardTrenchTethys.route_for(game.story),&"behind","a history without a Tethys hull has no beacon")
func test_drones_outside_the_trench_are_off() -> void:
	await _finish_gardens(LumenGardensHull.TETHYS)
	assert_false(_tethys().enabled)
	assert_false(_tethys().drones.enabled,"a beacon hull at Halcyon brings no drones to the station")
# ---------------------------------------------------------------- Crane
func test_crane_descends_past_ith_speaks_through_the_silence_and_parks_on_the_floor() -> void:
	await _trench()
	_to_depth(HalvardTrenchTethys.CRANE_DEPTH-100.0)
	_tethys().step(0.1)
	assert_lt(_tethys().crane_t,0.0,"not yet")
	_to_depth(HalvardTrenchTethys.CRANE_DEPTH+20.0)
	_tethys().step(0.1)
	assert_eq(_tethys().crane_t,0.0)
	assert_eq(_tethys().crane_position(),HalvardTrenchTethys.CRANE_TOP)
	assert_eq(game.revision.ui.notifications.sources.get("trench-crane"),HalvardTrenchTethys.CRANE_SOURCE)
	assert_eq(game.revision.ui.notifications.texts.get("trench-crane"),HalvardTrenchTethys.LINE_CRANE,"Crane's hydrophone voice is not held by the radio silence")
	for item: Dictionary in game.revision.ui.notifications.held: assert_ne(item.id,"trench-crane")
	_tethys().step(HalvardTrenchTethys.CRANE_SECONDS*0.5)
	assert_false(_tethys().crane_parked())
	var midway: Vector2 = _tethys().crane_position()
	assert_gt(midway.y,HalvardTrenchTethys.CRANE_TOP.y,"she passes down the trench")
	_tethys().step(HalvardTrenchTethys.CRANE_SECONDS)
	assert_true(_tethys().crane_parked())
	assert_eq(_tethys().crane_position(),HalvardTrenchData.CRANE_PARK)
	assert_true(_delivered("trench-crane-parked"))
	assert_true(game.saves.position_clear(HalvardTrenchData.CRANE_PARK,40.0),"she parks in open water above the floor")
	assert_true(Rect2(HalvardTrenchLayout.CAMERA).has_point(HalvardTrenchTethys.CRANE_TOP))
func test_halcyon_is_still_held_while_crane_speaks() -> void:
	await _trench()
	assert_true(game.revision.ui.notifications.hold.is_valid())
	assert_true(game.revision.ui.notifications.hold.call("Halcyon"),"Halcyon voices are still held in the trench")
	assert_false(game.revision.ui.notifications.hold.call(HalvardTrenchTethys.CRANE_SOURCE))
	assert_true(game.revision.ui.notifications.hold.call("Crane"),"Crane's Halcyon radio voice is held; only the hydrophone is heard")
	assert_false(game.revision.ui.notifications.hold.call("Wick"))
func test_reduced_motion_parks_crane_at_once() -> void:
	await _trench()
	var accessibility: Dictionary = game.settings.snapshot().accessibility
	accessibility.reduced_motion = true
	assert_eq(game.settings.set_accessibility(accessibility),OK)
	_to_depth(HalvardTrenchTethys.CRANE_DEPTH+20.0)
	_tethys().step(0.1)
	assert_true(_tethys().crane_parked(),"no slow descent to watch")
	assert_true(_delivered("trench-crane"))
	assert_true(_delivered("trench-crane-parked"))
## Codex on #98: switching reduced motion on while she descends parked her without Wick's line.
func test_reduced_motion_switched_on_mid_descent_parks_crane_with_wick_s_line() -> void:
	await _trench()
	_to_depth(HalvardTrenchTethys.CRANE_DEPTH+20.0)
	_tethys().step(0.1)
	_tethys().step(HalvardTrenchTethys.CRANE_SECONDS*0.3)
	assert_false(_tethys().crane_parked())
	assert_false(_delivered("trench-crane-parked"))
	var accessibility: Dictionary = game.settings.snapshot().accessibility
	accessibility.reduced_motion = true
	assert_eq(game.settings.set_accessibility(accessibility),OK)
	assert_true(_tethys().crane_parked())
	assert_eq(game.revision.ui.notifications.texts.get("trench-crane-parked"),HalvardTrenchTethys.LINE_PARKED,"Wick says she has arrived")
	assert_eq(await _scan(HalvardTrenchData.CRANE_SUB),OK,"and her sub can be recorded")
func test_crane_s_sub_is_an_optional_record_only_once_she_has_parked() -> void:
	await _trench()
	assert_ne(await _scan(HalvardTrenchData.CRANE_SUB),OK,"nothing to record before she arrives")
	assert_false(game.research.is_completed(HalvardTrenchData.CRANE_SUB))
	_to_depth(HalvardTrenchTethys.CRANE_DEPTH+20.0)
	_tethys().step(0.1)
	_tethys().step(HalvardTrenchTethys.CRANE_SECONDS)
	assert_true(_tethys().crane_parked())
	assert_eq(await _scan(HalvardTrenchData.CRANE_SUB),OK)
	assert_false(game.journey.trench_site.is_required_done(),"optional")
	assert_string_contains(game.journey.log_text(),"Crane's deep sub")
	assert_eq(ExpeditionSchema.decode(JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))).error,OK)
func test_continue_starts_the_visit_again_without_a_saved_field() -> void:
	await _trench(LumenGardensHull.TETHYS)
	_to_depth(HalvardTrenchTethys.CRANE_DEPTH+20.0)
	_tethys().step(0.1)
	assert_gte(_tethys().crane_t,0.0)
	game.submarine.global_position = HalvardTrenchLayout.SPAWN
	assert_eq(game.saves.continue_expedition(),OK)
	await wait_physics_frames(1)
	assert_lt(_tethys().crane_t,0.0,"Crane's descent is per visit")
	assert_true(_tethys().drones.enabled,"the beacon route is derived again")
	assert_eq(_tethys().route,&"beacon")
	assert_true(_delivered("trench-tethys-arrival"),"renewed and said again")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	assert_false(JSON.stringify(saved).contains("crane"),"nothing about Crane is saved")
