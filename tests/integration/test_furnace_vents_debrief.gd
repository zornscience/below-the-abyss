extends GutTest
## FV-6: the Furnace Vents debrief and the drill consequences (brief decision D). Real dock, real checkpoints.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://fv6-%d.json" % Time.get_ticks_usec()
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
func _decide(id: StringName) -> void:
	await _scan(FurnaceVentsData.DATA_CORE)
	_at_head()
	assert_eq(game.story.apply_choice(id),OK)
	game.revision.ui.radio_page.hide()
func _to_dock() -> void:
	game.submarine.global_position = FurnaceVentsLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(game.journey.at_station())
# ---------------------------------------------------------------- consequences
func test_defend_credits_one_research_point_in_the_same_write_as_the_decision() -> void:
	await _descend()
	var earned: int = CampaignData.earned(game.revision.campaign)
	await _decide(FurnaceVentsDrill.DEFEND)
	assert_has(game.revision.campaign.awards,"tethys-drill-defence","the live campaign has it at once")
	assert_eq(CampaignData.earned(game.revision.campaign),earned+1)
	var written: Dictionary = _saved()
	assert_has(written.prototype.campaign.awards,"tethys-drill-defence","saved with the decision")
	assert_has(written.story.decisions,String(FurnaceVentsDrill.DEFEND))
	assert_eq(ExpeditionSchema.decode(written).error,OK)
func test_sabotage_credits_nothing() -> void:
	await _descend()
	var earned: int = CampaignData.earned(game.revision.campaign)
	await _decide(FurnaceVentsDrill.SABOTAGE)
	assert_does_not_have(game.revision.campaign.awards,"tethys-drill-defence")
	assert_eq(CampaignData.earned(game.revision.campaign),earned,"Tethys withholds the allowance")
	assert_does_not_have(_saved().prototype.campaign.awards,"tethys-drill-defence")
func test_the_schema_requires_the_defence_point_exactly_when_the_drill_was_defended() -> void:
	await _descend()
	await _decide(FurnaceVentsDrill.DEFEND)
	var without_point: Dictionary = _saved()
	without_point.prototype.campaign.awards.erase("tethys-drill-defence")
	assert_ne(ExpeditionSchema.decode(without_point).error,OK,"a defended drill without its point")
	var forged: Dictionary = _saved()
	forged.story.decisions.erase(String(FurnaceVentsDrill.DEFEND))
	forged.story.flags.erase("zone4-drill-defended")
	forged.story.flags.erase("zone4-wardens-hostile")
	forged.story.resonance = int(forged.story.resonance)+25
	assert_ne(ExpeditionSchema.decode(forged).error,OK,"a point without the defence")
# ---------------------------------------------------------------- the debrief
func test_the_debrief_waits_for_the_data_core_and_offers_itself_at_the_dock() -> void:
	await _descend()
	_to_dock()
	assert_false(game.journey.vents_debrief_available(),"not before the data core")
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	await _scan(FurnaceVentsData.DATA_CORE)
	_to_dock()
	assert_true(game.journey.vents_debrief_available())
	game.revision.ui.show_dock()
	var button: Button = game.revision.ui.find_child("VentsDebrief",true,false) as Button
	assert_not_null(button)
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	button.pressed.emit()
	assert_not_null(game.revision.ui.find_child("VentsDebriefBack",true,false))
	assert_eq(FileAccess.get_file_as_string(game.saves.store.path),before,"showing the debrief writes nothing")
func test_the_debrief_reports_each_drill_outcome_and_the_zone_five_teaser() -> void:
	await _descend()
	await _scan(FurnaceVentsData.DATA_CORE)
	_to_dock()
	var undecided: String = game.journey.vents_debrief_text()
	assert_string_contains(undecided,"still waiting at the drill head")
	# Changed on purpose in HP-5: the plain is playable, so the teaser points at the descent.
	assert_string_contains(undecided,"Mara went further down than Orison, onto the Hollow Plain.")
	assert_string_contains(undecided,"Archived from the vents: 1 of 5 records.")
	# Codex on #100: with the drill undecided the plain is not offered, so the teaser says what is needed.
	assert_false(game.journey.plain_entry_available())
	assert_false(undecided.contains("can descend"))
	assert_string_contains(undecided,"The way down opens once the drill is decided.")
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	_at_head()
	assert_eq(game.story.apply_choice(FurnaceVentsDrill.SABOTAGE),OK)
	game.revision.ui.radio_page.hide()
	_to_dock()
	assert_string_contains(game.journey.vents_debrief_text(),"no allowance for the Furnace Vents")
	assert_string_contains(game.journey.vents_debrief_text(),"Lantern-2 can descend from the dock.","decided: the descent is offered")
	game.journey.plain_entry_enabled = false
	assert_string_contains(game.journey.vents_debrief_text(),"That descent is not open in this session.","--no-hollow-plain")
func test_the_defended_debrief_names_the_point() -> void:
	await _descend()
	await _decide(FurnaceVentsDrill.DEFEND)
	_to_dock()
	assert_string_contains(game.journey.vents_debrief_text(),"One research point has been credited")
