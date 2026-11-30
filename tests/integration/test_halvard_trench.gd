extends GutTest
## HT-1 foundation: the Halvard Trench journey phase, save validation, pressure fit, geometry, radio silence,
## recovery and the Halcyon round trip. Coordinates come from HalvardTrenchLayout and the gardens data, never this file.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://ht1-%d.json" % Time.get_ticks_usec()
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
# ---------------------------------------------------------------- authorisation
func test_descent_is_refused_until_the_hull_is_decided() -> void:
	await _finish_gardens(false)
	assert_true(game.journey.gardens_unlocked())
	assert_true(game.research.is_completed(LumenGardensData.REQUIRED))
	assert_false(game.journey.trench_unlocked(),"the hull choice is the gate")
	assert_eq(game.saves.transfer_chapter("trench",true),ERR_UNAVAILABLE)
func test_descent_is_refused_from_the_field_and_without_a_full_restock() -> void:
	await _finish_gardens()
	assert_true(game.journey.trench_unlocked())
	assert_eq(game.saves.transfer_chapter("trench",false),ERR_UNAVAILABLE,"arrival is fully supplied")
	assert_eq(game.saves.transfer_chapter("gardens",true),OK)
	assert_eq(game.saves.transfer_chapter("trench",true),ERR_UNAVAILABLE,"only from Halcyon")
# Rewritten on purpose in HT-6: the trench is on by default; --no-halvard-trench hides it.
func test_the_dock_offers_the_descent_by_default_and_the_facilitator_flag_hides_it() -> void:
	await _finish_gardens()
	assert_false(OS.get_cmdline_user_args().has("--no-halvard-trench"))
	assert_true(game.journey.trench_entry_available(),"on in a normal launch")
	game.revision.ui.show_dock()
	var button: Button = game.revision.ui.find_child("TrenchDescent",true,false) as Button
	assert_not_null(button)
	assert_eq(button.text,"Descend to the Halvard Trench","no longer marked in development")
	game.journey.trench_entry_enabled = false
	game.revision.ui.show_dock()
	await get_tree().process_frame  # the rebuilt dock frees its old buttons at the end of the frame
	assert_null(game.revision.ui.find_child("TrenchDescent",true,false),"--no-halvard-trench hides it")
# ---------------------------------------------------------------- phase and save
func test_descent_commits_a_valid_trench_checkpoint_pressure_fit_and_region() -> void:
	await _finish_gardens()
	_descend()
	assert_true(game.journey.trench())
	assert_true(game.journey.in_field())
	assert_false(game.journey.gardens())
	var written: Dictionary = _saved()
	assert_eq(written.region_id,ExpeditionJourneyState.TRENCH)
	assert_eq(int(written.schema_version),ExpeditionSchema.VERSION)
	assert_eq(written.size(),12)
	assert_eq(ExpeditionSchema.decode(written).error,OK)
	var at: Array = written.player.position
	assert_eq(Vector2(at[0],at[1]),HalvardTrenchLayout.SPAWN)
	var rating: float = game.submarine.damage_system.get_maximum_depth_m()
	assert_eq(rating,game.revision.tree.hull_ratings[int(game.revision.campaign.ranks.hull)]+ChapterJourney.TRENCH_PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0])
	for probe: Vector2 in [HalvardTrenchLayout.SPAWN,HalvardTrenchLayout.FAR_END]:
		game.submarine.damage_system.advance(0.0,game.region.depth_at_world(probe),game.submarine.hull_system)
		assert_between(game.submarine.damage_system.depth_m,8000.0,11000.0,"authored inside the Bible's 8,000 to 11,000 m")
		assert_gt(rating,game.submarine.damage_system.depth_m)
func test_continue_restores_the_trench_phase_geometry_and_camera() -> void:
	await _finish_gardens()
	_descend()
	assert_eq(game.saves.continue_expedition(),OK)
	assert_true(game.journey.trench())
	assert_true(game.journey.trench_layout.visible)
	assert_false(game.journey.gardens_layout.visible)
	assert_eq(game.region.camera_bounds,HalvardTrenchLayout.CAMERA)
	assert_eq(game.submarine.global_position,HalvardTrenchLayout.SPAWN)
	assert_eq(game.chapter.primary_title(),"Continue The Halvard Trench")
func test_trench_geometry_is_solid_only_in_the_trench_and_is_descended() -> void:
	await _finish_gardens()
	for rock: GrayboxRock in game.journey.trench_layout.bodies: assert_eq(rock.collision_layer,0)
	_descend()
	for rock: GrayboxRock in game.journey.trench_layout.bodies: assert_eq(rock.collision_layer,1)
	assert_true(game.saves.position_clear(HalvardTrenchLayout.SPAWN,0.0))
	assert_true(game.saves.position_clear(HalvardTrenchLayout.FAR_END,0.0))
	assert_false(game.saves.position_clear(Vector2(HalvardTrenchLayout.FAR_END.x,float(HalvardTrenchLayout.CAMERA.end.y)-50.0),0.0),"the trench floor is sealed")
	assert_gt(HalvardTrenchLayout.FAR_END.y-HalvardTrenchLayout.SPAWN.y,float(HalvardTrenchLayout.CAMERA.size.x)*2.0,"descended, not crossed")
func test_a_tampered_trench_checkpoint_without_a_hull_decision_or_air_pocket_is_rejected() -> void:
	await _finish_gardens()
	_descend()
	var no_record: Dictionary = _saved()
	var research: Array = no_record.progress.research
	research.erase(String(LumenGardensData.AIR_POCKET))
	assert_ne(ExpeditionSchema.decode(no_record).error,OK,"no air pocket")
	var no_choice: Dictionary = _saved()
	no_choice.story.decisions.erase(String(LumenGardensHull.GRAFT))
	for flag: String in ["zone6-vael-graft","zone6-sethi-trust"]: no_choice.story.flags.erase(flag)
	no_choice.story.resonance = int(no_choice.story.resonance)-15
	assert_ne(ExpeditionSchema.decode(no_choice).error,OK,"no hull decision")
# ---------------------------------------------------------------- radio silence (brief decision H)
func test_halcyon_voices_stay_held_in_the_trench_and_are_delivered_at_the_dock() -> void:
	await _finish_gardens()
	_descend()
	var radio: RadioNotifications = game.revision.ui.notifications
	radio.enqueue("test-okafor","Okafor: Lantern-2?","Okafor")
	radio.enqueue("test-wick","Wick: Still here.","Wick")
	assert_false(radio.texts.has("test-okafor"),"Okafor is held")
	assert_true(radio.texts.has("test-wick"),"Wick speaks")
	game.submarine.global_position = HalvardTrenchLayout.SPAWN
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(radio.texts.has("test-okafor"),"delivered at the dock, not lost")
# ---------------------------------------------------------------- return and recovery
func test_the_trench_anchor_returns_to_halcyon_and_recovery_lands_there() -> void:
	await _finish_gardens()
	game.journey.trench_entry_enabled = true
	await game.journey.descend_trench()
	assert_true(game.journey.trench())
	assert_true(game.journey.near_tether())
	game.submarine.set_simulation_enabled(false)
	await game.journey.return_to_station()
	assert_true(game.journey.at_station())
	_descend()
	assert_eq(game.saves.continue_expedition(),OK)
	assert_true(game.journey.recovery.campaign_active())
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.recover_vessel(),OK)
	assert_true(game.journey.at_station())
	assert_eq(game.submarine.hull_system.hull,game.submarine.hull_system.max_hull)
	await wait_physics_frames(1)
