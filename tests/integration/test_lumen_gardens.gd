extends GutTest
## LG-1 foundation: the Lumen Gardens journey phase, save validation, pressure fit, geometry, radio silence,
## recovery and the Halcyon round trip. Coordinates come from LumenGardensLayout and the plain data, never this file.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://lg1-%d.json" % Time.get_ticks_usec()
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
func _descend() -> void:
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("gardens",true),OK)
func _saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
# ---------------------------------------------------------------- authorisation
func test_descent_is_refused_until_the_warden_is_decided() -> void:
	await _finish_plain(false)
	assert_true(game.journey.plain_unlocked())
	assert_true(game.research.is_completed(HollowPlainData.REQUIRED))
	assert_false(game.journey.gardens_unlocked(),"the Warden choice is the gate")
	assert_eq(game.saves.transfer_chapter("gardens",true),ERR_UNAVAILABLE)
func test_descent_is_refused_from_the_field_and_without_a_full_restock() -> void:
	await _finish_plain()
	assert_true(game.journey.gardens_unlocked())
	assert_eq(game.saves.transfer_chapter("gardens",false),ERR_UNAVAILABLE,"arrival is fully supplied")
	assert_eq(game.saves.transfer_chapter("plain",true),OK)
	assert_eq(game.saves.transfer_chapter("gardens",true),ERR_UNAVAILABLE,"only from Halcyon")
## Rewritten on purpose in LG-6: the descent was hidden behind a foundation flag, and is now on by default.
func test_the_dock_offers_the_descent_by_default_and_the_facilitator_flag_hides_it() -> void:
	await _finish_plain()
	assert_true(game.journey.gardens_entry_available(),"offered in a normal launch")
	game.revision.ui.show_dock()
	assert_not_null(game.revision.ui.find_child("GardensDescent",true,false))
	game.journey.gardens_entry_enabled = false
	game.revision.ui.show_dock()
	await get_tree().process_frame  # the rebuilt dock frees its old buttons at the end of the frame
	assert_null(game.revision.ui.find_child("GardensDescent",true,false),"--no-lumen-gardens hides it")
# ---------------------------------------------------------------- phase and save
func test_descent_commits_a_valid_gardens_checkpoint_pressure_fit_and_region() -> void:
	await _finish_plain()
	_descend()
	assert_true(game.journey.gardens())
	assert_true(game.journey.in_field())
	assert_false(game.journey.plain())
	var written: Dictionary = _saved()
	assert_eq(written.region_id,ExpeditionJourneyState.GARDENS)
	assert_eq(int(written.schema_version),ExpeditionSchema.VERSION)
	assert_eq(written.size(),12)
	assert_eq(ExpeditionSchema.decode(written).error,OK)
	var at: Array = written.player.position
	assert_eq(Vector2(at[0],at[1]),LumenGardensLayout.SPAWN)
	var rating: float = game.submarine.damage_system.get_maximum_depth_m()
	assert_eq(rating,game.revision.tree.hull_ratings[int(game.revision.campaign.ranks.hull)]+ChapterJourney.GARDENS_PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0])
	for probe: Vector2 in [LumenGardensLayout.SPAWN,LumenGardensLayout.FAR_END]:
		game.submarine.damage_system.advance(0.0,game.region.depth_at_world(probe),game.submarine.hull_system)
		assert_between(game.submarine.damage_system.depth_m,6000.0,8000.0,"authored inside the Bible's 6,000 to 8,000 m")
		assert_gt(rating,game.submarine.damage_system.depth_m)
func test_continue_restores_the_gardens_phase_geometry_and_camera() -> void:
	await _finish_plain()
	_descend()
	assert_eq(game.saves.continue_expedition(),OK)
	assert_true(game.journey.gardens())
	assert_true(game.journey.gardens_layout.visible)
	assert_false(game.journey.plain_layout.visible)
	assert_eq(game.region.camera_bounds,LumenGardensLayout.CAMERA)
	assert_eq(game.submarine.global_position,LumenGardensLayout.SPAWN)
	assert_eq(game.chapter.primary_title(),"Continue The Lumen Gardens")
func test_gardens_geometry_is_solid_only_in_the_gardens() -> void:
	await _finish_plain()
	for rock: GrayboxRock in game.journey.gardens_layout.bodies: assert_eq(rock.collision_layer,0)
	_descend()
	for rock: GrayboxRock in game.journey.gardens_layout.bodies: assert_eq(rock.collision_layer,1)
	assert_true(game.saves.position_clear(LumenGardensLayout.SPAWN,0.0))
	assert_true(game.saves.position_clear(LumenGardensLayout.FAR_END,0.0))
	assert_false(game.saves.position_clear(Vector2(float(LumenGardensLayout.CAMERA.end.x)-50.0,LumenGardensLayout.FAR_END.y),0.0),"the eastern wall is sealed")
func test_a_tampered_gardens_checkpoint_without_a_warden_decision_or_final_log_is_rejected() -> void:
	await _finish_plain()
	_descend()
	var no_log: Dictionary = _saved()
	var research: Array = no_log.progress.research
	research.erase(String(HollowPlainData.MARA_FINAL_LOG))
	assert_ne(ExpeditionSchema.decode(no_log).error,OK,"no final log")
	var no_choice: Dictionary = _saved()
	no_choice.story.decisions.erase(String(HollowPlainWarden.ANSWER))
	for flag: String in ["zone5-warden-answered","zone5-warden-curious"]: no_choice.story.flags.erase(flag)
	no_choice.story.resonance = int(no_choice.story.resonance)-15
	assert_ne(ExpeditionSchema.decode(no_choice).error,OK,"no Warden decision")
func test_a_driven_off_warden_also_opens_the_gardens() -> void:
	await _finish_plain(true,true)
	assert_true(game.journey.gardens_unlocked(),"either Warden decision opens the way")
	_descend()
	assert_eq(ExpeditionSchema.decode(_saved()).error,OK)
# ---------------------------------------------------------------- radio silence (brief decision G)
func test_halcyon_voices_stay_held_in_the_gardens_and_are_delivered_at_the_dock() -> void:
	await _finish_plain()
	_descend()
	var radio: RadioNotifications = game.revision.ui.notifications
	radio.enqueue("test-okafor","Okafor: Lantern-2?","Okafor")
	radio.enqueue("test-wick","Wick: Still here.","Wick")
	assert_false(radio.texts.has("test-okafor"),"Okafor is held")
	assert_true(radio.texts.has("test-wick"),"Wick speaks")
	game.submarine.global_position = LumenGardensLayout.SPAWN
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(radio.texts.has("test-okafor"),"delivered at the dock, not lost")
# ---------------------------------------------------------------- return and recovery
func test_the_gardens_anchor_returns_to_halcyon_and_recovery_lands_there() -> void:
	await _finish_plain()
	game.journey.gardens_entry_enabled = true
	await game.journey.descend_gardens()
	assert_true(game.journey.gardens())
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
