extends GutTest
## FV-5: the drill choice at Orison's drill head. Real story catalog, real page buttons, real checkpoints.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://fv5-%d.json" % Time.get_ticks_usec()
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
func _scan(id: StringName) -> void:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	assert_eq(game.submarine.scanner.request_scan(id),OK)
	assert_eq(game.submarine.scanner.advance(5.0),OK)
	game.submarine.set_simulation_enabled(false)
func _descend() -> void:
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
	for id: StringName in [&"twilight-severed-cable",&"twilight-mara-log-one",&"twilight-whaler-marking",&"twilight-net-survey"]: await _scan(id)
	game.submarine.global_position = TwilightShelfData.NET-Vector2(90,0)
	assert_eq(game.story.apply_choice(TwilightShelfData.RELEASE),OK)
	game.revision.ui.radio_page.hide()
	game.submarine.global_position = TwilightShelfLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_eq(game.missions.claim(TwilightShelfData.MISSION),OK)
	assert_eq(game.saves.transfer_chapter("caves",true),OK)
	await _scan(DrownedCavesData.REQUIRED)
	game.submarine.global_position = DrownedCavesLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	game.revision.ui.radio_page.hide()
	game.route_layer.hide()
	await wait_physics_frames(2)
func _at_head() -> void:
	game.submarine.global_position = FurnaceVentsDrill.HEAD+Vector2(-120,-150)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
func _press(id: String) -> void:
	var button: Button = game.revision.ui.find_child(id,true,false) as Button
	assert_not_null(button,"button %s" % id)
	if button!=null: button.pressed.emit()
func _saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
# ---------------------------------------------------------------- availability
func test_the_choices_are_catalogued_with_the_bibles_weight() -> void:
	var sabotage: ChoiceData = game.story.definition(FurnaceVentsDrill.SABOTAGE)
	var defend: ChoiceData = game.story.definition(FurnaceVentsDrill.DEFEND)
	assert_not_null(sabotage)
	assert_not_null(defend)
	assert_eq(sabotage.resonance_delta,25)
	assert_eq(defend.resonance_delta,-25)
	assert_true(sabotage.exceptional_weight and defend.exceptional_weight)
	assert_has(defend.flags,&"zone4-wardens-hostile")
	assert_has(sabotage.flags,&"zone4-drill-sabotaged")
func test_the_drill_head_is_open_water_and_the_decision_waits_for_the_data_core() -> void:
	await _descend()
	_at_head()
	assert_true(game.saves.position_clear(game.submarine.global_position,0.0))
	assert_true(game.journey.vents_drill.near_head())
	assert_string_contains(game.journey.vents_drill.prompt(),"data core first")
	assert_false(game.journey.vents_drill.interact(),"no page before the data core")
	assert_eq(game.story.apply_choice(FurnaceVentsDrill.SABOTAGE),ERR_UNAUTHORIZED,"the save refuses it too")
	assert_false(game.story.resolved(FurnaceVentsDrill.ENCOUNTER))
func test_the_decision_is_refused_away_from_the_drill_head() -> void:
	await _descend()
	await _scan(FurnaceVentsData.DATA_CORE)
	game.submarine.global_position = FurnaceVentsLayout.SPAWN
	assert_false(game.journey.vents_drill.near_head())
	assert_eq(game.story.apply_choice(FurnaceVentsDrill.SABOTAGE),ERR_UNAUTHORIZED)
	assert_false(game.story.resolved(FurnaceVentsDrill.ENCOUNTER))
# ---------------------------------------------------------------- the two outcomes
func test_sabotage_through_the_page_scores_plus_25_saves_and_shows_the_response() -> void:
	await _descend()
	await _scan(FurnaceVentsData.DATA_CORE)
	_at_head()
	var before: int = game.story.resonance()
	assert_true(game.journey.vents_drill.interact())
	_press("SabotageDrill")
	assert_true(game.story.has_decision(FurnaceVentsDrill.SABOTAGE))
	assert_eq(game.story.resonance(),before+25)
	assert_true(game.story.has_flag(&"zone4-okafor-covers"))
	var written: Dictionary = _saved()
	assert_has(written.story.decisions,String(FurnaceVentsDrill.SABOTAGE))
	assert_eq(ExpeditionSchema.decode(written).error,OK)
	assert_not_null(game.revision.ui.find_child("ReturnFromDrill",true,false),"the response page is shown")
	assert_string_contains(game.journey.vents_guidance(),"the drill is decided")
	assert_eq(game.story.apply_choice(FurnaceVentsDrill.DEFEND),ERR_ALREADY_EXISTS,"one decision only")
func test_defend_needs_a_confirmation_then_scores_minus_25_and_marks_the_wardens_hostile() -> void:
	await _descend()
	await _scan(FurnaceVentsData.DATA_CORE)
	_at_head()
	var before: int = game.story.resonance()
	assert_true(game.journey.vents_drill.interact())
	_press("DefendDrill")
	assert_false(game.story.resolved(FurnaceVentsDrill.ENCOUNTER),"not yet: a confirmation first")
	_press("ConfirmDefend")
	assert_true(game.story.has_decision(FurnaceVentsDrill.DEFEND))
	assert_eq(game.story.resonance(),before-25)
	assert_true(game.story.has_flag(&"zone4-wardens-hostile"))
	assert_eq(ExpeditionSchema.decode(_saved()).error,OK)
func test_continue_keeps_the_decision_and_review_shows_the_response_again() -> void:
	await _descend()
	await _scan(FurnaceVentsData.DATA_CORE)
	_at_head()
	assert_true(game.journey.vents_drill.interact())
	_press("SabotageDrill")
	_press("ReturnFromDrill")
	assert_eq(game.saves.continue_expedition(),OK)
	assert_true(game.journey.vents_drill.sabotaged())
	_at_head()
	assert_string_contains(game.journey.vents_drill.prompt(),"Review")
	assert_true(game.journey.vents_drill.interact())
	assert_not_null(game.revision.ui.find_child("ReturnFromDrill",true,false))
# ---------------------------------------------------------------- save validation
func test_a_tampered_checkpoint_with_a_drill_decision_but_no_data_core_is_rejected() -> void:
	await _descend()
	await _scan(FurnaceVentsData.DATA_CORE)
	_at_head()
	assert_eq(game.story.apply_choice(FurnaceVentsDrill.SABOTAGE),OK)
	var written: Dictionary = _saved()
	assert_eq(ExpeditionSchema.decode(written.duplicate(true)).error,OK)
	var research: Array = written.progress.research
	research.erase(String(FurnaceVentsData.DATA_CORE))
	assert_ne(ExpeditionSchema.decode(written).error,OK)
