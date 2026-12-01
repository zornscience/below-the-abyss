extends GutTest
## LG-6: the Halcyon debrief for the gardens. Derived, never saved. Each tier is reached through real choices:
## Sabotage + Answer = +40 (Listener), Sabotage + Drive off = +10 (Neutral), Defend + Drive off = -40 (Hostile).
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://lg6-%d.json" % Time.get_ticks_usec()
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
func _reach_gardens(drill: StringName,warden: StringName) -> void:
	await _record_caves()
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	await _study(FurnaceVentsData.DATA_CORE)
	game.submarine.global_position = FurnaceVentsDrill.HEAD+Vector2(-120,-150)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.story.apply_choice(drill),OK)
	game.revision.ui.radio_page.hide()
	game.submarine.global_position = FurnaceVentsLayout.SPAWN
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_eq(game.saves.transfer_chapter("plain",true),OK)
	game.revision.ui.radio_page.hide()
	await _study(HollowPlainData.MARA_FINAL_LOG)
	game.submarine.global_position = HollowPlainWarden.AT+Vector2(-150,-120)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.story.apply_choice(warden),OK)
	game.revision.ui.radio_page.hide()
	game.submarine.global_position = HollowPlainLayout.SPAWN
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	game.journey.gardens_entry_enabled = true
	await game.journey.descend_gardens()
	# Let the transfer's signal finish before the test can end; GUT frees the scene at the end of each test.
	await wait_physics_frames(1)
	game.submarine.set_simulation_enabled(false)
	assert_true(game.journey.gardens())
	game.journey.visibility._process(0.0)
func _listener() -> void:
	await _reach_gardens(FurnaceVentsDrill.SABOTAGE,HollowPlainWarden.ANSWER)
	assert_eq(game.story.tier(),StoryState.Tier.LISTENER,"+40")
func _neutral() -> void:
	await _reach_gardens(FurnaceVentsDrill.SABOTAGE,HollowPlainWarden.DRIVE_OFF)
	assert_eq(game.story.tier(),StoryState.Tier.NEUTRAL,"+10")
func _hostile() -> void:
	await _reach_gardens(FurnaceVentsDrill.DEFEND,HollowPlainWarden.DRIVE_OFF)
	assert_eq(game.story.tier(),StoryState.Tier.HOSTILE,"-40")
func _scan(id: StringName) -> Error:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	var requested: Error = game.submarine.scanner.request_scan(id)
	if requested==OK: requested = game.submarine.scanner.advance(5.0)
	game.submarine.set_simulation_enabled(false)
	return requested
func _at_dome() -> void:
	game.submarine.global_position = LumenGardensData.DOME_AT+Vector2(-420,60)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
func _press(id: String) -> void:
	var button: Button = game.revision.ui.find_child(id,true,false) as Button
	assert_not_null(button,"button %s" % id)
	if button!=null: button.pressed.emit()
func _page_text() -> String:
	var shown: PackedStringArray = []
	for node: Node in game.revision.ui.radio_page.find_children("*","Label",true,false): shown.append((node as Label).text)
	return "\n".join(shown)
func _read_account() -> PackedStringArray:
	var pages: PackedStringArray = []
	assert_true(game.journey.gardens_vael.interact())
	for index: int in range(3):
		await get_tree().process_frame
		pages.append(_page_text())
		_press("MaraPage%d" % index)
	return pages
func _ready_at_dome() -> void:
	assert_eq(await _scan(LumenGardensData.AIR_POCKET),OK)
	_at_dome()
func _saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
func _decided(id: StringName,delta: int,before: int) -> void:
	assert_true(game.story.has_decision(id))
	assert_eq(game.story.resonance(),before+delta)
	var written: Dictionary = _saved()
	assert_has(written.story.decisions,String(id))
	assert_eq(ExpeditionSchema.decode(written).error,OK,"the schema accepts it")
	assert_not_null(game.revision.ui.find_child("ReturnFromHull",true,false))
func _to_dock() -> void:
	game.revision.ui.radio_page.hide()
	game.submarine.global_position = LumenGardensLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	game.revision.ui.radio_page.hide()
# ---------------------------------------------------------------- availability
func test_the_debrief_waits_for_the_air_pocket_and_shows_at_the_dock_without_writing() -> void:
	await _listener()
	_to_dock()
	assert_false(game.journey.gardens_debrief_available(),"not before Mara is found")
	assert_eq(game.saves.transfer_chapter("gardens",true),OK)
	await _ready_at_dome()
	_to_dock()
	assert_true(game.journey.gardens_debrief_available())
	game.revision.ui.show_dock()
	await get_tree().process_frame
	var button: Button = game.revision.ui.find_child("GardensDebrief",true,false) as Button
	assert_not_null(button)
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	button.pressed.emit()
	assert_not_null(game.revision.ui.find_child("GardensDebriefBack",true,false))
	assert_eq(FileAccess.get_file_as_string(game.saves.store.path),before,"showing the debrief writes nothing")
	await wait_physics_frames(1)
# ---------------------------------------------------------------- content
func test_the_debrief_says_mara_is_alive_reports_the_graft_and_teases_zone_seven() -> void:
	await _listener()
	await _ready_at_dome()
	game.journey.gardens_hull.offer()
	_press("AcceptGraft")
	_to_dock()
	var text: String = game.journey.gardens_debrief_text()
	assert_string_contains(text,"Mara is alive")
	assert_string_contains(text,"Vael graft")
	assert_string_contains(text,"Sethi called this vessel welcome")
	assert_string_contains(text,"Archived from the gardens: 0 of 2 garden records.")
	# Rewritten on purpose in HT-6: the trench is playable, so the teaser points at the descent.
	assert_string_contains(text,"Lantern-2 can descend to the trench from the dock.")
	assert_false(text.contains("not playable"))
	game.journey.trench_entry_enabled = false
	assert_string_contains(game.journey.gardens_debrief_text(),"That descent is not open in this session.","--no-halvard-trench")
	assert_false(game.journey.gardens_guidance().contains("trench descent"),"the guidance does not point at a closed descent")
	assert_false(text.contains("beacon"),"the beacon stays hidden")
func test_the_debrief_reports_the_forced_tethys_hull_for_a_hostile_vessel() -> void:
	await _hostile()
	await _ready_at_dome()
	game.journey.gardens_hull.offer()
	_press("InstallForced")
	_to_dock()
	var text: String = game.journey.gardens_debrief_text()
	assert_string_contains(text,"Tethys pressure hull")
	assert_string_contains(text,"The Vael left")
	assert_false(text.contains("beacon"),"the beacon stays hidden")
func test_the_debrief_says_the_hull_is_still_open_when_undecided() -> void:
	await _neutral()
	await _ready_at_dome()
	_to_dock()
	var text: String = game.journey.gardens_debrief_text()
	assert_string_contains(text,"no hull rated for the trench")
	assert_string_contains(text,"watched us from a distance")
	# Codex on #100: no hull, so no trench descent is offered or promised.
	assert_false(game.journey.trench_entry_available())
	assert_false(text.contains("can descend"))
	assert_string_contains(text,"Lantern-2 cannot go down until she has a hull for the trench.")
