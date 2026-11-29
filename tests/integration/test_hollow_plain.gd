extends GutTest
## HP-1 foundation: the Hollow Plain journey phase, save validation, pressure fit, geometry, recovery and
## the Halcyon round trip. Coordinates come from HollowPlainLayout and the vents data, never this file.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://hp1-%d.json" % Time.get_ticks_usec()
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
func _descend() -> void:
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("plain",true),OK)
func _saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
# ---------------------------------------------------------------- authorisation
func test_descent_is_refused_until_the_drill_is_decided() -> void:
	await _finish_vents(false)
	assert_true(game.journey.vents_unlocked())
	assert_false(game.journey.plain_unlocked(),"the drill choice is the gate")
	assert_eq(game.saves.transfer_chapter("plain",true),ERR_UNAVAILABLE)
func test_descent_is_refused_from_the_field_and_without_a_full_restock() -> void:
	await _finish_vents()
	assert_true(game.journey.plain_unlocked())
	assert_eq(game.saves.transfer_chapter("plain",false),ERR_UNAVAILABLE,"arrival is fully supplied")
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	assert_eq(game.saves.transfer_chapter("plain",true),ERR_UNAVAILABLE,"only from Halcyon")
## Rewritten on purpose in HP-5: the descent was hidden behind a foundation flag, and is now on by default.
func test_the_dock_offers_the_descent_by_default_and_the_facilitator_flag_hides_it() -> void:
	await _finish_vents()
	assert_true(game.journey.plain_entry_available(),"offered in a normal launch")
	game.revision.ui.show_dock()
	assert_not_null(game.revision.ui.find_child("PlainDescent",true,false))
	game.journey.plain_entry_enabled = false
	game.revision.ui.show_dock()
	await get_tree().process_frame  # the rebuilt dock frees its old buttons at the end of the frame
	assert_null(game.revision.ui.find_child("PlainDescent",true,false),"--no-hollow-plain hides it")
# ---------------------------------------------------------------- phase and save
func test_descent_commits_a_valid_plain_checkpoint_pressure_fit_and_region() -> void:
	await _finish_vents()
	_descend()
	assert_true(game.journey.plain())
	assert_true(game.journey.in_field())
	assert_false(game.journey.vents())
	var written: Dictionary = _saved()
	assert_eq(written.region_id,ExpeditionJourneyState.PLAIN)
	assert_eq(int(written.schema_version),ExpeditionSchema.VERSION)
	assert_eq(written.size(),12)
	assert_eq(ExpeditionSchema.decode(written).error,OK)
	var at: Array = written.player.position
	assert_eq(Vector2(at[0],at[1]),HollowPlainLayout.SPAWN)
	var rating: float = game.submarine.damage_system.get_maximum_depth_m()
	assert_eq(rating,game.revision.tree.hull_ratings[int(game.revision.campaign.ranks.hull)]+ChapterJourney.PLAIN_PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0])
	for probe: Vector2 in [HollowPlainLayout.SPAWN,HollowPlainLayout.FAR_END]:
		game.submarine.damage_system.advance(0.0,game.region.depth_at_world(probe),game.submarine.hull_system)
		assert_between(game.submarine.damage_system.depth_m,4000.0,6000.0,"authored inside the Bible's 4,000 to 6,000 m")
		assert_gt(rating,game.submarine.damage_system.depth_m)
func test_continue_restores_the_plain_phase_geometry_and_camera() -> void:
	await _finish_vents()
	_descend()
	assert_eq(game.saves.continue_expedition(),OK)
	assert_true(game.journey.plain())
	assert_true(game.journey.plain_layout.visible)
	assert_false(game.journey.vents_layout.visible)
	assert_eq(game.region.camera_bounds,HollowPlainLayout.CAMERA)
	assert_eq(game.submarine.global_position,HollowPlainLayout.SPAWN)
	assert_eq(game.chapter.primary_title(),"Continue The Hollow Plain")
func test_plain_geometry_is_solid_only_in_the_plain() -> void:
	await _finish_vents()
	for rock: GrayboxRock in game.journey.plain_layout.bodies: assert_eq(rock.collision_layer,0)
	_descend()
	for rock: GrayboxRock in game.journey.plain_layout.bodies: assert_eq(rock.collision_layer,1)
	assert_true(game.saves.position_clear(HollowPlainLayout.SPAWN,0.0))
	assert_true(game.saves.position_clear(HollowPlainLayout.FAR_END,0.0))
	assert_false(game.saves.position_clear(Vector2(float(HollowPlainLayout.CAMERA.end.x)-50.0,HollowPlainLayout.FAR_END.y),0.0),"the eastern wall is sealed")
func test_a_tampered_plain_checkpoint_without_a_drill_decision_or_data_core_is_rejected() -> void:
	await _finish_vents()
	_descend()
	var no_core: Dictionary = _saved()
	var research: Array = no_core.progress.research
	research.erase(String(FurnaceVentsData.DATA_CORE))
	assert_ne(ExpeditionSchema.decode(no_core).error,OK,"no data core")
	var no_choice: Dictionary = _saved()
	no_choice.story.decisions.erase(String(FurnaceVentsDrill.SABOTAGE))
	no_choice.story.flags.erase("zone4-drill-sabotaged")
	no_choice.story.flags.erase("zone4-okafor-covers")
	no_choice.story.resonance = int(no_choice.story.resonance)-25
	assert_ne(ExpeditionSchema.decode(no_choice).error,OK,"no drill decision")
# ---------------------------------------------------------------- return and recovery
func test_the_plain_anchor_returns_to_halcyon_and_recovery_lands_there() -> void:
	await _finish_vents()
	game.journey.plain_entry_enabled = true
	await game.journey.descend_plain()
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
