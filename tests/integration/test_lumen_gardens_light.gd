extends GutTest
## LG-2: the gardens answer the Resonance tier read on arrival. Each tier is reached through real choices:
## Sabotage + Answer = +40 (Listener), Sabotage + Drive off = +10 (Neutral), Defend + Drive off = -40 (Hostile).
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://lg2-%d.json" % Time.get_ticks_usec()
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
func _step(seconds: float) -> void:
	for i: int in range(int(seconds*10)): game.journey.gardens_lights.step(0.1)
# ---------------------------------------------------------------- the three tiers
func test_a_listener_finds_the_gardens_lit_and_the_lights_coming_closer() -> void:
	await _listener()
	var view: TwilightVisibility = game.journey.visibility
	assert_true(view.covers())
	assert_eq(view.source(),game.journey.gardens_layout)
	assert_eq(view.profile,TwilightVisibility.GARDENS_PROFILES[StoryState.Tier.LISTENER])
	var lights: LumenGardensLights = game.journey.gardens_lights
	assert_eq(lights.behaviour(),&"approach")
	var vessel: Vector2 = game.submarine.global_position
	var before: float = lights.nearest_distance(vessel)
	_step(10.0)
	assert_lt(lights.nearest_distance(vessel),before,"lights drift toward the vessel")
	assert_gte(lights.nearest_distance(vessel),LumenGardensLights.NEAR-0.5,"but never onto it")
	assert_eq(lights.visible_count(),LumenGardensLights.COUNT)
	assert_string_contains(String(game.revision.ui.notifications.texts.get("gardens-tier","")),"coming closer","Wick says it")
func test_a_neutral_vessel_finds_the_gardens_dim_and_the_lights_keeping_away() -> void:
	await _neutral()
	var view: TwilightVisibility = game.journey.visibility
	assert_eq(view.profile,TwilightVisibility.GARDENS_PROFILES[StoryState.Tier.NEUTRAL])
	var lights: LumenGardensLights = game.journey.gardens_lights
	assert_eq(lights.behaviour(),&"keep_distance")
	game.submarine.global_position = lights.homes[0]+Vector2(60,0)
	_step(20.0)
	assert_gte(lights.nearest_distance(game.submarine.global_position),LumenGardensLights.DISTANCE-0.5,"they back off to a distance")
	assert_eq(lights.visible_count(),LumenGardensLights.COUNT)
	assert_string_contains(String(game.revision.ui.notifications.texts.get("gardens-tier","")),"keeping their distance")
func test_a_hostile_vessel_finds_the_gardens_dark_and_the_lights_fleeing() -> void:
	await _hostile()
	var view: TwilightVisibility = game.journey.visibility
	assert_eq(view.profile,TwilightVisibility.GARDENS_PROFILES[StoryState.Tier.HOSTILE])
	var lights: LumenGardensLights = game.journey.gardens_lights
	assert_eq(lights.behaviour(),&"scatter")
	assert_eq(lights.visible_count(),LumenGardensLights.COUNT,"seen at first")
	var before: float = lights.nearest_distance(game.submarine.global_position)
	_step(LumenGardensLights.FADE_SECONDS+0.5)
	assert_gt(lights.nearest_distance(game.submarine.global_position),before,"they move away")
	assert_eq(lights.visible_count(),0,"then they are gone")
	assert_string_contains(String(game.revision.ui.notifications.texts.get("gardens-tier","")),"leaving")
func test_the_profiles_order_from_dark_to_lit_and_reduced_darkness_is_honoured() -> void:
	var dark: TwilightVisibilityProfile = TwilightVisibility.GARDENS_PROFILES[StoryState.Tier.HOSTILE]
	var dim: TwilightVisibilityProfile = TwilightVisibility.GARDENS_PROFILES[StoryState.Tier.NEUTRAL]
	var lit: TwilightVisibilityProfile = TwilightVisibility.GARDENS_PROFILES[StoryState.Tier.LISTENER]
	for profile: TwilightVisibilityProfile in [dark,dim,lit]: assert_true(profile.is_valid())
	assert_lt(dark.ambient,dim.ambient)
	assert_lt(dim.ambient,lit.ambient)
	assert_gte(dark.reduced_ambient,TwilightVisibility.PLAIN_PROFILE.reduced_ambient,"Reduced darkness keeps even the dark gardens as playable as the plain")
# ---------------------------------------------------------------- decision C
func test_the_tier_is_read_on_arrival_and_held_for_the_visit() -> void:
	await _listener()
	var view: TwilightVisibility = game.journey.visibility
	assert_eq(game.journey.gardens_tier,StoryState.Tier.LISTENER,"read on arrival")
	# Stand in for a tier that changed mid-visit: the held value, not the live story, drives the light.
	game.journey.gardens_tier = StoryState.Tier.HOSTILE
	game.journey.refresh()
	view._process(0.0)
	assert_eq(view.profile,TwilightVisibility.GARDENS_PROFILES[StoryState.Tier.HOSTILE],"refresh does not re-read the tier")
	assert_eq(game.saves.continue_expedition(),OK)
	view._process(0.0)
	assert_eq(game.journey.gardens_tier,StoryState.Tier.LISTENER,"Continue is an arrival: it reads the saved tier")
	assert_eq(view.profile,TwilightVisibility.GARDENS_PROFILES[StoryState.Tier.LISTENER])
func test_reduced_motion_holds_the_lights_still_and_hostile_lights_are_simply_gone() -> void:
	await _hostile()
	var accessibility: Dictionary = game.settings.snapshot().accessibility
	accessibility.reduced_motion = true
	assert_eq(game.settings.set_accessibility(accessibility),OK)
	game.journey.gardens_lights.configure(StoryState.Tier.HOSTILE)
	assert_eq(game.journey.gardens_lights.visible_count(),0,"no fade to watch")
	game.journey.gardens_lights.configure(StoryState.Tier.LISTENER)
	var before: PackedVector2Array = game.journey.gardens_lights.positions.duplicate()
	_step(5.0)
	assert_eq(game.journey.gardens_lights.positions,before,"still")
# ---------------------------------------------------------------- rates and coverage
func test_the_gardens_run_on_their_own_warm_water_rates() -> void:
	await _neutral()
	assert_eq(game.submarine.resource_system.configuration,ChapterJourney.GARDENS_RESOURCES)
	assert_lt(ChapterJourney.GARDENS_RESOURCES.oxygen_drain_per_second,ChapterJourney.PLAIN_RESOURCES.oxygen_drain_per_second,"warm water")
func test_the_lights_and_the_tier_light_are_off_outside_the_gardens() -> void:
	await _listener()
	game.submarine.global_position = LumenGardensLayout.SPAWN
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	game.journey.visibility._process(0.0)
	assert_false(game.journey.gardens_lights.visible)
	assert_eq(game.journey.gardens_lights.visible_count(),0)
	assert_false(game.journey.visibility.covers())
	await wait_physics_frames(1)
## Codex on #90: the tier line belongs to each arrival; it must be spoken again, with the tier of that visit.
func test_wick_names_the_tier_again_on_every_arrival() -> void:
	await _neutral()
	var radio: RadioNotifications = game.revision.ui.notifications
	assert_true(radio.contains_message("gardens-tier"))
	radio.remove_message("gardens-tier")  # read
	game.submarine.global_position = LumenGardensLayout.SPAWN
	game.submarine.set_simulation_enabled(false)
	await game.journey.return_to_station()
	await wait_physics_frames(1)
	game.submarine.set_simulation_enabled(false)
	await game.journey.descend_gardens()
	await wait_physics_frames(1)
	assert_true(radio.contains_message("gardens-tier"),"spoken again on the next arrival")
	assert_eq(String(radio.texts.get("gardens-tier","")),ChapterJourney.gardens_arrival_text(game.story.tier()))

