extends GutTest
## HT-2: hadal pressure and dark. The sonar darkness covers the trench with its own profile, the trench runs on its
## own rates, Wick names the pressure at 9,000 and 10,000 m once per visit, and the tier is read on arrival.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://ht2-%d.json" % Time.get_ticks_usec()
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
## The gardens with Mara's air pocket recorded and a hull chosen (or not), back at Halcyon. The default history is
## Listener, so the graft is offered directly at the dome.
func _finish_gardens(decide: bool = true) -> void:
	await _finish_plain()
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("gardens",true),OK)
	game.revision.ui.radio_page.hide()
	await _study(LumenGardensData.AIR_POCKET)
	if decide:
		game.submarine.global_position = LumenGardensData.DOME_AT+Vector2(-420,60)
		game.submarine.velocity = Vector2.ZERO
		game.submarine.set_simulation_enabled(false)
		assert_eq(game.story.apply_choice(LumenGardensHull.GRAFT),OK)
		game.revision.ui.radio_page.hide()
	game.submarine.global_position = LumenGardensLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(game.journey.at_station())
func _descend() -> void:
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("trench",true),OK)
func _saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
func _trench() -> void:
	await _finish_gardens()
	game.journey.trench_entry_enabled = true
	await game.journey.descend_trench()
	await wait_physics_frames(1)
	game.submarine.set_simulation_enabled(false)
	game.journey.visibility._process(0.0)
func _to_depth(metres: float) -> void:
	game.submarine.global_position = Vector2(HalvardTrenchLayout.SPAWN.x,metres/0.25)
	game.submarine.velocity = Vector2.ZERO
# ---------------------------------------------------------------- darkness
func test_the_sonar_darkness_covers_the_trench_with_its_own_profile_and_outlines() -> void:
	await _trench()
	var view: TwilightVisibility = game.journey.visibility
	assert_true(view.covers())
	assert_eq(view.source(),game.journey.trench_layout)
	assert_eq(view.profile,TwilightVisibility.TRENCH_PROFILE)
	assert_true(view.veil.visible)
	assert_gte(view.contours.get_child_count(),game.journey.trench_layout.bodies.size(),"the walls are outlined")
	game.submarine.set_simulation_enabled(true)
	assert_eq(game.submarine.sonar.request_ping(),OK)
	assert_gt(view.speeds[(view.slot+7)%8],0.0,"a real ping is recorded as an echo")
	game.submarine.set_simulation_enabled(false)
	await wait_physics_frames(1)
func test_the_trench_is_the_darkest_profile_and_reduced_darkness_keeps_it_playable() -> void:
	var trench: TwilightVisibilityProfile = TwilightVisibility.TRENCH_PROFILE
	assert_true(trench.is_valid())
	assert_lt(trench.ambient,TwilightVisibility.PLAIN_PROFILE.ambient,"darker than the plain")
	assert_gte(trench.reduced_ambient,TwilightVisibility.PLAIN_PROFILE.reduced_ambient,"Reduced darkness as playable as the plain")
func test_the_darkness_is_off_outside_the_trench() -> void:
	await _finish_gardens()
	game.journey.visibility._process(0.0)
	assert_false(game.journey.visibility.covers())
# ---------------------------------------------------------------- rates
func test_the_trench_runs_on_its_own_cold_rates() -> void:
	await _trench()
	assert_eq(game.submarine.resource_system.configuration,ChapterJourney.TRENCH_RESOURCES)
	assert_gt(ChapterJourney.TRENCH_RESOURCES.battery_thrust_drain_per_second,ChapterJourney.GARDENS_RESOURCES.battery_thrust_drain_per_second,"the cold loads the plant")
# ---------------------------------------------------------------- pressure cue
func test_wick_names_the_pressure_at_nine_and_ten_thousand_metres_once_per_visit() -> void:
	await _trench()
	var radio: RadioNotifications = game.revision.ui.notifications
	var pressure: HalvardTrenchPressure = game.journey.trench_pressure
	_to_depth(8800.0)
	pressure.step()
	assert_false(radio.contains_message(HalvardTrenchPressure.line_id(0)),"not yet")
	_to_depth(9100.0)
	pressure.step()
	assert_true(radio.contains_message(HalvardTrenchPressure.line_id(0)),"9,000 m")
	assert_string_contains(String(radio.texts.get(HalvardTrenchPressure.line_id(0),"")),"creaking","in words, not colour or sound alone")
	radio.remove_message(HalvardTrenchPressure.line_id(0))  # read
	_to_depth(9200.0)
	pressure.step()
	assert_false(radio.contains_message(HalvardTrenchPressure.line_id(0)),"once per visit")
	_to_depth(10100.0)
	pressure.step()
	assert_true(radio.contains_message(HalvardTrenchPressure.line_id(1)),"10,000 m")
	radio.remove_message(HalvardTrenchPressure.line_id(1))
	assert_eq(game.saves.continue_expedition(),OK)  # a new arrival
	_to_depth(9100.0)
	game.journey.trench_pressure.step()
	assert_true(radio.contains_message(HalvardTrenchPressure.line_id(0)),"spoken again on a new visit")
	await wait_physics_frames(1)
func test_the_authored_marks_lie_inside_the_trench() -> void:
	for mark: float in HalvardTrenchPressure.MARKS:
		assert_true(Rect2(HalvardTrenchLayout.CAMERA).has_point(Vector2(HalvardTrenchLayout.SPAWN.x,mark/0.25)),"%d m is inside the trench" % int(mark))
# ---------------------------------------------------------------- tier
func test_the_tier_is_read_on_arrival() -> void:
	await _trench()
	assert_eq(game.journey.trench_tier,game.story.tier())
	assert_eq(game.journey.trench_tier,StoryState.Tier.LISTENER,"the default history graft path ends Listener (+55)")
