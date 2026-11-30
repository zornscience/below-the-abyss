extends GutTest
## LG-5: the hull choice, by the tier held for the visit (brief decisions D and E). Each tier is reached through real choices:
## Sabotage + Answer = +40 (Listener), Sabotage + Drive off = +10 (Neutral), Defend + Drive off = -40 (Hostile).
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://lg5-%d.json" % Time.get_ticks_usec()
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
# ---------------------------------------------------------------- catalogue
func test_the_hull_choices_are_catalogued_with_zone_weight_and_flags_only() -> void:
	await _neutral()
	var graft: ChoiceData = game.story.definition(LumenGardensHull.GRAFT)
	var tethys: ChoiceData = game.story.definition(LumenGardensHull.TETHYS)
	var forced: ChoiceData = game.story.definition(LumenGardensHull.FORCED)
	assert_eq(graft.resonance_delta,15)
	assert_eq(tethys.resonance_delta,-15)
	assert_eq(forced.resonance_delta,0,"a forced install is not a choice")
	for choice: ChoiceData in [graft,tethys,forced]: assert_eq(choice.encounter_id,LumenGardensHull.ENCOUNTER)
	assert_true(LumenGardensHull.allowed(LumenGardensHull.GRAFT,StoryState.Tier.LISTENER))
	assert_true(LumenGardensHull.allowed(LumenGardensHull.GRAFT,StoryState.Tier.NEUTRAL))
	assert_false(LumenGardensHull.allowed(LumenGardensHull.GRAFT,StoryState.Tier.HOSTILE))
	assert_false(LumenGardensHull.allowed(LumenGardensHull.TETHYS,StoryState.Tier.HOSTILE))
	assert_true(LumenGardensHull.allowed(LumenGardensHull.FORCED,StoryState.Tier.HOSTILE))
	assert_false(LumenGardensHull.allowed(LumenGardensHull.FORCED,StoryState.Tier.LISTENER))
# ---------------------------------------------------------------- Listener
func test_a_listener_is_offered_the_graft_directly_and_accepting_saves_it() -> void:
	await _listener()
	await _ready_at_dome()
	var before: int = game.story.resonance()
	game.journey.gardens_hull.offer()
	assert_null(game.revision.ui.find_child("AnswerSethi",true,false),"no light test for a Listener")
	_press("AcceptGraft")
	_decided(LumenGardensHull.GRAFT,15,before)
	assert_true(game.story.has_flag(&"zone6-vael-graft"))
	assert_false(LumenGardensHull.tethys_hull(game.story))
	assert_string_contains(game.journey.gardens_guidance(),"hull for the trench")
func test_a_listener_can_still_take_the_tethys_hull_behind_a_confirmation() -> void:
	await _listener()
	await _ready_at_dome()
	var before: int = game.story.resonance()
	game.journey.gardens_hull.offer()
	_press("InstallTethys")
	assert_false(game.story.resolved(LumenGardensHull.ENCOUNTER),"not without the confirmation")
	_press("ConfirmTethys")
	_decided(LumenGardensHull.TETHYS,-15,before)
	assert_true(LumenGardensHull.tethys_hull(game.story))
	assert_true(LumenGardensHull.beacon(game.story),"the beacon is recorded, though nothing in this zone reveals it")
	assert_false(_page_text().contains("beacon"),"the beacon stays hidden from the player")
# ---------------------------------------------------------------- Neutral
func test_a_neutral_vessel_must_answer_sethis_signal_before_the_graft_is_offered() -> void:
	await _neutral()
	await _ready_at_dome()
	var before: int = game.story.resonance()
	game.journey.gardens_hull.offer()
	assert_null(game.revision.ui.find_child("AcceptGraft",true,false),"no graft before the answer")
	assert_not_null(game.revision.ui.find_child("InstallTethys",true,false),"the Tethys hull is there from the start")
	_press("AnswerSethi")
	assert_string_contains(_page_text(),"mark for return","Wick gives the hint")
	_press("Glyph0")
	assert_not_null(game.revision.ui.find_child("SethiWrong",true,false),"a wrong mark is not accepted")
	_press("SethiWrong")
	_press("Glyph%d" % HollowPlainWarden.MARKS.find(LumenGardensHull.SIGNAL))
	assert_true(game.journey.gardens_hull.answered)
	_press("AcceptGraft")
	_decided(LumenGardensHull.GRAFT,15,before)
func test_a_neutral_vessel_can_take_the_tethys_hull_without_answering() -> void:
	await _neutral()
	await _ready_at_dome()
	var before: int = game.story.resonance()
	game.journey.gardens_hull.offer()
	_press("InstallTethys")
	_decided(LumenGardensHull.TETHYS,-15,before)
func test_the_neutral_answer_is_forgotten_on_continue() -> void:
	await _neutral()
	await _ready_at_dome()
	game.journey.gardens_hull.offer()
	_press("AnswerSethi")
	_press("Glyph%d" % HollowPlainWarden.MARKS.find(LumenGardensHull.SIGNAL))
	assert_true(game.journey.gardens_hull.graft_offered())
	game.revision.ui.radio_page.hide()
	assert_eq(game.saves.continue_expedition(),OK)
	assert_false(game.journey.gardens_hull.graft_offered(),"a new arrival asks again")
	await wait_physics_frames(1)
# ---------------------------------------------------------------- Hostile
func test_a_hostile_vessel_gets_only_the_tethys_hull_and_no_resonance_change() -> void:
	await _hostile()
	await _ready_at_dome()
	var before: int = game.story.resonance()
	game.journey.gardens_hull.offer()
	assert_null(game.revision.ui.find_child("AcceptGraft",true,false))
	assert_null(game.revision.ui.find_child("AnswerSethi",true,false))
	_press("InstallForced")
	_decided(LumenGardensHull.FORCED,0,before)
	assert_true(LumenGardensHull.tethys_hull(game.story))
	assert_true(LumenGardensHull.beacon(game.story))
func test_a_hostile_vessel_cannot_take_the_graft_even_directly() -> void:
	await _hostile()
	await _ready_at_dome()
	assert_eq(game.story.apply_choice(LumenGardensHull.GRAFT),ERR_UNAUTHORIZED,"the save gate checks the tier")
	assert_false(game.story.resolved(LumenGardensHull.ENCOUNTER))
# ---------------------------------------------------------------- gate and schema
func test_the_choice_is_refused_before_the_air_pocket_and_away_from_the_dome() -> void:
	await _listener()
	_at_dome()
	assert_ne(game.story.apply_choice(LumenGardensHull.GRAFT),OK,"not before the air pocket is recorded")
	assert_eq(await _scan(LumenGardensData.AIR_POCKET),OK)
	game.submarine.global_position = LumenGardensLayout.SPAWN
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.story.apply_choice(LumenGardensHull.GRAFT),ERR_UNAUTHORIZED,"not away from the dome")
func test_a_tampered_hull_decision_the_tier_did_not_allow_is_rejected() -> void:
	await _hostile()
	await _ready_at_dome()
	game.journey.gardens_hull.offer()
	_press("InstallForced")
	var tampered: Dictionary = _saved()
	tampered.story.decisions.erase(String(LumenGardensHull.FORCED))
	for flag: String in ["zone6-tethys-hull-forced","zone6-tethys-beacon-forced"]: tampered.story.flags.erase(flag)
	tampered.story.decisions.append(String(LumenGardensHull.GRAFT))
	tampered.story.flags.append_array(["zone6-vael-graft","zone6-sethi-trust"])
	tampered.story.resonance = int(tampered.story.resonance)+15
	assert_ne(ExpeditionSchema.decode(tampered).error,OK,"a Hostile vessel was never offered the graft")
	var no_record: Dictionary = _saved()
	no_record.progress.research.erase(String(LumenGardensData.AIR_POCKET))
	assert_ne(ExpeditionSchema.decode(no_record).error,OK,"no hull decision without the air pocket")
