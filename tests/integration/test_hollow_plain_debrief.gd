extends GutTest
## HP-5: the Hollow Plain debrief and chapter close. Real dock, real checkpoints, the radio restored at Halcyon.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://hp5-%d.json" % Time.get_ticks_usec()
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
func _finish_vents(decide: bool = true,drill: StringName = FurnaceVentsDrill.SABOTAGE) -> void:
	await _record_caves()
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	await _study(FurnaceVentsData.DATA_CORE)
	if decide:
		game.submarine.global_position = FurnaceVentsDrill.HEAD+Vector2(-120,-150)
		game.submarine.velocity = Vector2.ZERO
		game.submarine.set_simulation_enabled(false)
		assert_eq(game.story.apply_choice(drill),OK)
		game.revision.ui.radio_page.hide()
	game.submarine.global_position = FurnaceVentsLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(game.journey.at_station())
func _descend() -> void:
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("plain",true),OK)
func _saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
func _plain(drill: StringName = FurnaceVentsDrill.SABOTAGE,final_log: bool = true) -> void:
	await _finish_vents(true,drill)
	_descend()
	game.revision.ui.radio_page.hide()
	game.route_layer.hide()
	await wait_physics_frames(2)
	if final_log: await _study(HollowPlainData.MARA_FINAL_LOG)
func _at_warden() -> void:
	game.submarine.global_position = HollowPlainWarden.AT+Vector2(-150,-120)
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
func _to_dock() -> void:
	game.submarine.global_position = HollowPlainLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(game.journey.at_station())
# ---------------------------------------------------------------- the debrief
func test_the_debrief_waits_for_maras_final_log_and_shows_at_the_dock_without_writing() -> void:
	await _plain(FurnaceVentsDrill.SABOTAGE,false)
	_to_dock()
	assert_false(game.journey.plain_debrief_available(),"not before the final log")
	assert_eq(game.saves.transfer_chapter("plain",true),OK)
	await _study(HollowPlainData.MARA_FINAL_LOG)
	_to_dock()
	assert_true(game.journey.plain_debrief_available())
	game.revision.ui.show_dock()
	var button: Button = game.revision.ui.find_child("PlainDebrief",true,false) as Button
	assert_not_null(button)
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	button.pressed.emit()
	assert_not_null(game.revision.ui.find_child("PlainDebriefBack",true,false))
	assert_eq(FileAccess.get_file_as_string(game.saves.store.path),before,"showing the debrief writes nothing")
func test_the_debrief_reports_each_warden_outcome_the_outposts_and_the_zone_six_teaser() -> void:
	await _plain()
	_to_dock()
	var undecided: String = game.journey.plain_debrief_text()
	assert_string_contains(undecided,"waiting for an answer")
	assert_string_contains(undecided,"Archived from the plain: 0 of 2 outposts.")
	# Rewritten on purpose in LG-6 and again for Codex on #100: with the Warden undecided the gardens are not offered,
	# so the teaser says what is needed instead of promising the descent.
	assert_false(game.journey.gardens_entry_available())
	assert_false(undecided.contains("can descend"))
	assert_string_contains(undecided,"The way down opens once the Warden is decided.")
	assert_string_contains(undecided,"you are back on the radio")
	assert_eq(game.saves.transfer_chapter("plain",true),OK)
	_at_warden()
	assert_eq(game.story.apply_choice(HollowPlainWarden.ANSWER),OK)
	game.revision.ui.radio_page.hide()
	_to_dock()
	assert_string_contains(game.journey.plain_debrief_text(),"let us pass")
	assert_string_contains(game.journey.plain_debrief_text(),"Lantern-2 can descend to the Lumen Gardens from the dock.","decided: the descent is offered")
func test_the_driven_off_debrief_says_the_warden_was_wounded() -> void:
	await _plain()
	_at_warden()
	assert_eq(game.story.apply_choice(HollowPlainWarden.DRIVE_OFF),OK)
	game.revision.ui.radio_page.hide()
	_to_dock()
	assert_string_contains(game.journey.plain_debrief_text(),"was wounded")
func test_the_vents_debrief_now_points_at_the_plain() -> void:
	await _finish_vents()
	assert_string_contains(game.journey.vents_debrief_text(),"onto the Hollow Plain")
	assert_false(game.journey.vents_debrief_text().contains("not playable"),"the plain is playable now")
