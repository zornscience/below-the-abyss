extends GutTest
## FV-1 foundation: the Furnace Vents journey phase, save validation, pressure fit, geometry,
## recovery and the Halcyon round trip. Coordinates come from FurnaceVentsLayout, never this file.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://fv1-%d.json" % Time.get_ticks_usec()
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
func _descend() -> void:
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
func _journey_data(phase: String,with_required: bool) -> Dictionary:
	var progress: Dictionary = game.saves.progress_snapshot()
	var research: Array = progress.research.duplicate()
	if not with_required: research.erase(String(DrownedCavesData.REQUIRED))
	progress.research = research
	return {"progress":progress,"journey":{"phase":phase,"commissioned":true}}
# ---------------------------------------------------------------- authorisation
func test_descent_is_refused_until_maras_required_cave_log_is_recorded() -> void:
	await _record_caves(false)
	assert_true(game.journey.caves_unlocked())
	assert_false(game.journey.vents_unlocked())
	assert_eq(game.saves.transfer_chapter("vents",true),ERR_UNAVAILABLE,"the cave log is the gate")
	assert_true(game.journey.at_station())
func test_descent_is_refused_from_the_field_and_without_a_full_restock() -> void:
	await _record_caves()
	assert_true(game.journey.vents_unlocked())
	assert_eq(game.saves.transfer_chapter("vents",false),ERR_UNAVAILABLE,"arrival is fully supplied")
	assert_eq(game.saves.transfer_chapter("caves",true),OK)
	assert_eq(game.saves.transfer_chapter("vents",true),ERR_UNAVAILABLE,"only from Halcyon, not from the caves")
## Rewritten on purpose in FV-6: the descent was hidden behind a foundation flag, and is now on by default.
func test_the_dock_offers_the_descent_by_default_and_the_facilitator_flag_hides_it() -> void:
	await _record_caves()
	assert_true(game.journey.vents_entry_available(),"offered in a normal launch")
	game.revision.ui.show_dock()
	assert_not_null(game.revision.ui.find_child("VentsDescent",true,false),"the dock offers the descent")
	game.journey.vents_entry_enabled = false
	assert_false(game.journey.vents_entry_available())
	game.revision.ui.show_dock()
	await get_tree().process_frame  # the rebuilt dock frees its old buttons at the end of the frame
	assert_null(game.revision.ui.find_child("VentsDescent",true,false),"--no-furnace-vents hides it")
# ---------------------------------------------------------------- phase and save
func test_descent_commits_a_valid_vents_checkpoint_pressure_fit_and_region() -> void:
	await _record_caves()
	_descend()
	assert_true(game.journey.vents())
	assert_false(game.journey.caves())
	assert_false(game.journey.active())
	assert_true(game.journey.in_field())
	assert_eq(game.journey.snapshot(),{"phase":"vents","commissioned":true})
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	assert_eq(written.region_id,ExpeditionJourneyState.VENTS)
	assert_eq(int(written.schema_version),ExpeditionSchema.VERSION,"no schema number change")
	assert_eq(written.size(),12,"still twelve top-level fields")
	assert_eq(ExpeditionSchema.decode(written).error,OK)
	var at: Array = written.player.position
	assert_eq(Vector2(at[0],at[1]),FurnaceVentsLayout.SPAWN)
	var rating: float = game.submarine.damage_system.get_maximum_depth_m()
	assert_eq(rating,game.revision.tree.hull_ratings[int(game.revision.campaign.ranks.hull)]+ChapterJourney.VENTS_PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0])
	assert_gte(rating,ChapterJourney.VENTS_PRESSURE_FIT.baseline_safe_depth_m,"every rank rates the vent range safe")
	for probe: Vector2 in [FurnaceVentsLayout.SPAWN,FurnaceVentsLayout.FAR_PLAIN]:
		game.submarine.damage_system.advance(0.0,game.region.depth_at_world(probe),game.submarine.hull_system)
		assert_between(game.submarine.damage_system.depth_m,2000.0,4000.0,"authored inside the Bible's 2,000 to 4,000 m")
		assert_gt(rating,game.submarine.damage_system.depth_m)
func test_continue_restores_the_vents_phase_geometry_and_camera() -> void:
	await _record_caves()
	_descend()
	assert_eq(game.saves.continue_expedition(),OK)
	assert_true(game.journey.vents())
	assert_true(game.journey.vents_layout.visible)
	assert_false(game.journey.caves_layout.visible,"the caves are hidden")
	assert_false(game.journey.layout.visible,"the Twilight shelf is hidden")
	assert_eq(game.region.camera_bounds,FurnaceVentsLayout.CAMERA)
	assert_eq(game.submarine.global_position,FurnaceVentsLayout.SPAWN)
	assert_eq(game.chapter.primary_title(),"Continue The Furnace Vents")
func test_vents_geometry_is_solid_only_in_the_vents() -> void:
	await _record_caves()
	for rock: GrayboxRock in game.journey.vents_layout.bodies: assert_eq(rock.collision_layer,0,"inert outside the vents")
	_descend()
	assert_false(game.journey.vents_layout.bodies.is_empty())
	for rock: GrayboxRock in game.journey.vents_layout.bodies: assert_eq(rock.collision_layer,1)
	assert_true(game.saves.position_clear(FurnaceVentsLayout.SPAWN,0.0),"the anchor is open water")
	assert_true(game.saves.position_clear(FurnaceVentsLayout.FAR_PLAIN,0.0),"the far plain is open water")
	var sealed: Vector2 = Vector2(float(FurnaceVentsLayout.CAMERA.end.x)-50.0,FurnaceVentsLayout.FAR_PLAIN.y)
	assert_false(game.saves.position_clear(sealed,0.0),"the eastern wall is sealed")
func test_validator_accepts_only_a_commissioned_vents_phase_after_the_required_cave_log() -> void:
	await _record_caves()
	var good: Dictionary = _journey_data("vents",true)
	assert_true(ExpeditionJourneyState.valid(good.journey,good.progress))
	var missing: Dictionary = _journey_data("vents",false)
	assert_false(ExpeditionJourneyState.valid(missing.journey,missing.progress),"no vents phase without Mara's cave log")
	assert_false(ExpeditionJourneyState.valid({"phase":"vents","commissioned":false},good.progress),"never uncommissioned")
	assert_eq(ExpeditionJourneyState.region({"phase":"vents","commissioned":true}),ExpeditionJourneyState.VENTS)
func test_a_tampered_checkpoint_in_the_vents_without_the_cave_log_is_rejected() -> void:
	await _record_caves()
	_descend()
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var research: Array = written.progress.research
	research.erase(String(DrownedCavesData.REQUIRED))
	assert_ne(ExpeditionSchema.decode(written).error,OK)
# ---------------------------------------------------------------- return and recovery
func test_the_vent_anchor_returns_to_halcyon_and_the_descent_can_be_repeated() -> void:
	await _record_caves()
	game.journey.vents_entry_enabled = true
	await game.journey.descend_vents()
	assert_true(game.journey.vents())
	assert_true(game.journey.near_tether())
	game.submarine.set_simulation_enabled(false)
	await game.journey.return_to_station()
	assert_true(game.journey.at_station())
	assert_false(game.journey.vents_layout.visible)
	assert_true(game.journey.vents_entry_available(),"the descent stays open")
	# The await above resumes inside camera_settled's emission. Let it return before autofree runs.
	await wait_physics_frames(1)
func test_recovery_in_the_vents_lands_at_halcyon_with_a_full_restock() -> void:
	await _record_caves()
	_descend()
	assert_eq(game.saves.continue_expedition(),OK)
	assert_true(game.journey.recovery.campaign_active(),"the vents have the failure flow")
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.recover_vessel(),OK)
	assert_true(game.journey.at_station())
	assert_eq(game.submarine.hull_system.hull,game.submarine.hull_system.max_hull)
	assert_eq(game.submarine.resource_system.oxygen,game.submarine.resource_system.max_oxygen)
	assert_true(game.research.is_completed(DrownedCavesData.REQUIRED),"records are kept")
