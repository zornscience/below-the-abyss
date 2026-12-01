extends GutTest
## HT-6: the trench debrief at Halcyon. Derived from saved state, never saved. Coordinates come from the trench classes,
## never this file.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://ht6-%d.json" % Time.get_ticks_usec()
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
func _finish_gardens(hull: StringName = LumenGardensHull.GRAFT,drive_off: bool = false) -> void:
	await _finish_plain(true,drive_off)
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
func _trench(hull: StringName = LumenGardensHull.GRAFT,drive_off: bool = false) -> void:
	await _finish_gardens(hull,drive_off)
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
func _stand() -> HalvardTrenchStand:
	return game.journey.trench_stand
## Allied: the Warden answered and Listener (the default history). Aside: the Warden answered, then the Tethys hull
## brings the tier down to Neutral. Hunted: the Warden driven off.
func _allied() -> void:
	await _trench()
func _aside() -> void:
	await _trench(LumenGardensHull.TETHYS)
func _hunted() -> void:
	await _trench(LumenGardensHull.TETHYS,true)
## Record the Cradle's entrance (and, optionally, Crane's parked sub), then return to Halcyon through the anchor.
func _record_and_return(crane: bool = false) -> void:
	assert_eq(await _scan(HalvardTrenchData.CRADLE_ENTRANCE),OK)
	if crane:
		_to_depth(HalvardTrenchTethys.CRANE_DEPTH+20.0)
		_tethys().step(0.1)
		_tethys().step(HalvardTrenchTethys.CRANE_SECONDS)
		assert_eq(await _scan(HalvardTrenchData.CRANE_SUB),OK)
	game.submarine.global_position = HalvardTrenchLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	await wait_physics_frames(1)
	assert_true(game.journey.at_station())
# ---------------------------------------------------------------- availability
func test_the_debrief_waits_for_the_cradle_entrance_and_shows_at_the_dock_without_writing() -> void:
	await _allied()
	game.submarine.global_position = HalvardTrenchLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	await wait_physics_frames(1)
	assert_false(game.journey.trench_debrief_available(),"nothing to report before the Cradle's entrance")
	game.revision.ui.show_dock()
	assert_null(game.revision.ui.find_child("TrenchDebrief",true,false))
	assert_eq(game.saves.transfer_chapter("trench",true),OK)
	await wait_physics_frames(1)
	await _record_and_return()
	assert_true(game.journey.trench_debrief_available())
	game.revision.ui.show_dock()
	var button: Button = game.revision.ui.find_child("TrenchDebrief",true,false) as Button
	assert_not_null(button)
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	button.pressed.emit()
	assert_not_null(game.revision.ui.find_child("TrenchDebriefBack",true,false))
	(game.revision.ui.find_child("TrenchDebriefBack",true,false) as Button).pressed.emit()
	assert_eq(FileAccess.get_file_as_string(game.saves.store.path),before,"showing the debrief writes nothing")
func test_the_debrief_is_not_offered_in_the_field() -> void:
	await _allied()
	assert_eq(await _scan(HalvardTrenchData.CRADLE_ENTRANCE),OK)
	assert_false(game.journey.trench_debrief_available(),"only at Halcyon")
# ---------------------------------------------------------------- content
func test_allied_debrief_names_the_line_the_followed_route_and_the_zone_eight_teaser() -> void:
	await _allied()
	await _record_and_return()
	var text: String = game.journey.trench_debrief_text()
	assert_string_contains(text,"you are back on the radio")
	assert_string_contains(text,"way into the Cradle")
	assert_string_contains(text,"held a line")
	assert_string_contains(text,"followed us down the trench from above")
	assert_string_contains(text,"She told us to stay out of the way","Crane's line, without her sub recorded")
	assert_string_contains(text,"Archived from the trench: 0 of 3 optional records.")
	assert_string_contains(text,"that region is not playable in this build")
	assert_false(text.contains("beacon"),"the beacon stays hidden")
func test_hunted_debrief_names_the_hunt_the_escort_and_the_waiting_drones() -> void:
	await _hunted()
	await _record_and_return()
	var text: String = game.journey.trench_debrief_text()
	assert_string_contains(text,"hunted us through Ith")
	assert_string_contains(text,"Tethys does not escort anyone for nothing")
	assert_string_contains(text,"already waiting at the anchor")
	assert_false(text.contains("beacon"),"Wick still cannot say why")
func test_aside_debrief_says_the_vael_kept_out() -> void:
	await _aside()
	await _record_and_return()
	var text: String = game.journey.trench_debrief_text()
	assert_string_contains(text,"kept out of it")
	assert_false(text.contains("held a line"))
	assert_false(text.contains("hunted us"))
func test_a_recorded_crane_sub_and_optional_records_are_reported() -> void:
	await _allied()
	assert_eq(await _scan(HalvardTrenchData.ITH_TERRACES),OK)
	await _record_and_return(true)
	var text: String = game.journey.trench_debrief_text()
	assert_string_contains(text,"We have her hull on record")
	assert_string_contains(text,"Keep that record off the Tethys relay")
	assert_string_contains(text,"Archived from the trench: 2 of 3 optional records.")
	assert_false(text.contains("stay out of the way"))
func test_the_debrief_survives_continue_and_is_derived_not_saved() -> void:
	await _allied()
	await _record_and_return()
	var text: String = game.journey.trench_debrief_text()
	assert_eq(game.saves.continue_expedition(),OK)
	await wait_physics_frames(1)
	assert_true(game.journey.trench_debrief_available())
	assert_eq(game.journey.trench_debrief_text(),text)
	assert_false(FileAccess.get_file_as_string(game.saves.store.path).contains("Cradle is under that seam"),"never saved")
