extends GutTest
## HP-4: the Warden's light challenge. Real story catalog, real page buttons, real checkpoints. A peaceful history
## (released sentinel, sabotaged drill) gets the glyph hint; a distrusted one (defended drill) does not, and waits.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://hp4-%d.json" % Time.get_ticks_usec()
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
# ---------------------------------------------------------------- availability
func test_the_choices_are_catalogued_with_zone_weight() -> void:
	var answer: ChoiceData = game.story.definition(HollowPlainWarden.ANSWER)
	var drive: ChoiceData = game.story.definition(HollowPlainWarden.DRIVE_OFF)
	assert_eq(answer.resonance_delta,15)
	assert_eq(drive.resonance_delta,-15)
	assert_has(answer.flags,&"zone5-warden-curious")
	assert_has(drive.flags,&"zone5-wardens-hunt")
func test_the_warden_waits_for_maras_final_log_and_open_water() -> void:
	await _plain(FurnaceVentsDrill.SABOTAGE,false)
	_at_warden()
	assert_true(game.saves.position_clear(game.submarine.global_position,0.0))
	assert_string_contains(game.journey.plain_warden.prompt(),"Lantern-1 first")
	assert_false(game.journey.plain_warden.interact())
	assert_eq(game.story.apply_choice(HollowPlainWarden.ANSWER),ERR_UNAUTHORIZED,"the save refuses it too")
func test_the_decision_is_refused_away_from_the_warden() -> void:
	await _plain()
	game.submarine.global_position = HollowPlainLayout.SPAWN
	assert_eq(game.story.apply_choice(HollowPlainWarden.ANSWER),ERR_UNAUTHORIZED)
# ---------------------------------------------------------------- answer
func test_a_peaceful_history_gets_the_hint_and_the_right_marks_answer_it() -> void:
	await _plain()
	assert_false(game.journey.plain_warden.distrusted())
	_at_warden()
	var before: int = game.story.resonance()
	assert_true(game.journey.plain_warden.interact())
	_press("AnswerWarden")
	assert_string_contains(_page_text(),"Silence. Deep water. Withdrawal.","the hint")
	_press("Glyph0")
	_press("Glyph1")
	assert_false(game.story.resolved(HollowPlainWarden.ENCOUNTER),"not after two marks")
	_press("Glyph2")
	assert_true(game.story.has_decision(HollowPlainWarden.ANSWER))
	assert_eq(game.story.resonance(),before+15)
	assert_has(_saved().story.decisions,String(HollowPlainWarden.ANSWER))
	assert_eq(ExpeditionSchema.decode(_saved()).error,OK)
	assert_not_null(game.revision.ui.find_child("ReturnFromWarden",true,false))
	assert_string_contains(game.journey.plain_guidance(),"the Warden is decided")
func test_a_wrong_answer_with_a_peaceful_history_can_be_retried_at_once() -> void:
	await _plain()
	_at_warden()
	assert_true(game.journey.plain_warden.interact())
	_press("AnswerWarden")
	for i: int in range(3): _press("Glyph3")
	assert_false(game.story.resolved(HollowPlainWarden.ENCOUNTER))
	assert_not_null(game.revision.ui.find_child("WardenWrong",true,false))
	assert_false(game.journey.plain_warden.waiting(),"no wait for a trusted vessel")
	_press("WardenWrong")
	_press("Glyph0")
	_press("Glyph1")
	_press("Glyph2")
	assert_true(game.story.has_decision(HollowPlainWarden.ANSWER))
func test_a_distrusted_vessel_gets_no_hint_and_waits_after_a_wrong_answer() -> void:
	await _plain(FurnaceVentsDrill.DEFEND)
	assert_true(game.journey.plain_warden.distrusted(),"the defended drill marked the Wardens hostile")
	_at_warden()
	assert_true(game.journey.plain_warden.interact())
	_press("AnswerWarden")
	assert_false(_page_text().contains("Silence. Deep water. Withdrawal."),"no hint")
	for i: int in range(3): _press("Glyph4")
	assert_true(game.journey.plain_warden.waiting())
	_press("WardenWrong")
	_at_warden()
	assert_string_contains(game.journey.plain_warden.prompt(),"waiting")
	assert_false(game.journey.plain_warden.interact(),"it will not be answered yet")
	game.submarine.sonar.advance(HollowPlainWarden.WAIT_SECONDS+0.5)
	assert_false(game.journey.plain_warden.waiting())
	assert_true(game.journey.plain_warden.interact(),"it can be answered again")
	assert_eq(game.submarine.hull_system.hull,game.submarine.hull_system.max_hull,"never damage")
func test_continue_clears_the_wait_with_the_sonar_clock() -> void:
	await _plain(FurnaceVentsDrill.DEFEND)
	_at_warden()
	game.submarine.sonar.advance(500.0)
	assert_true(game.journey.plain_warden.interact())
	_press("AnswerWarden")
	for i: int in range(3): _press("Glyph4")
	assert_true(game.journey.plain_warden.waiting())
	_press("WardenWrong")
	var result: Error = game.saves.continue_expedition()
	assert_eq(result,OK)
	assert_lt(game.submarine.sonar._time,HollowPlainWarden.WAIT_SECONDS,"Continue restarted the sonar clock")
	assert_false(game.journey.plain_warden.waiting(),"a deadline from the old clock does not survive Continue")
	_at_warden()
	assert_true(game.journey.plain_warden.interact(),"it can be answered after Continue")
# ---------------------------------------------------------------- drive off
func test_driving_it_off_needs_a_confirmation_then_scores_minus_15_and_starts_the_hunt() -> void:
	await _plain()
	_at_warden()
	var before: int = game.story.resonance()
	assert_true(game.journey.plain_warden.interact())
	_press("DriveOffWarden")
	assert_false(game.story.resolved(HollowPlainWarden.ENCOUNTER),"a confirmation first")
	_press("ConfirmDriveOff")
	assert_true(game.story.has_decision(HollowPlainWarden.DRIVE_OFF))
	assert_eq(game.story.resonance(),before-15)
	assert_true(game.story.has_flag(&"zone5-wardens-hunt"))
	assert_eq(game.story.apply_choice(HollowPlainWarden.ANSWER),ERR_ALREADY_EXISTS,"one decision only")
# ---------------------------------------------------------------- save validation
func test_a_tampered_warden_decision_without_the_final_log_is_rejected() -> void:
	await _plain()
	_at_warden()
	assert_eq(game.story.apply_choice(HollowPlainWarden.ANSWER),OK)
	var written: Dictionary = _saved()
	var research: Array = written.progress.research
	research.erase(String(HollowPlainData.MARA_FINAL_LOG))
	assert_ne(ExpeditionSchema.decode(written).error,OK)
