extends GutTest
## FV-4: the vents records and the memory-crystal payoff. Real scan gate, real checkpoints, real layout.
## Every position comes from FurnaceVentsData and FurnaceVentsLayout.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://fv4-%d.json" % Time.get_ticks_usec()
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
func _scan(id: StringName) -> Error:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	var requested: Error = game.submarine.scanner.request_scan(id)
	if requested==OK: requested = game.submarine.scanner.advance(5.0)
	game.submarine.set_simulation_enabled(false)
	return requested
func _to_halcyon_after_caves() -> void:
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
	for id: StringName in [&"twilight-severed-cable",&"twilight-mara-log-one",&"twilight-whaler-marking",&"twilight-net-survey"]: assert_eq(await _scan(id),OK)
	game.submarine.global_position = TwilightShelfData.NET-Vector2(90,0)
	assert_eq(game.story.apply_choice(TwilightShelfData.RELEASE),OK)
	game.revision.ui.radio_page.hide()
	game.submarine.global_position = TwilightShelfLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_eq(game.missions.claim(TwilightShelfData.MISSION),OK)
	assert_eq(game.saves.transfer_chapter("caves",true),OK)
	assert_eq(await _scan(DrownedCavesData.REQUIRED),OK)
	game.submarine.global_position = DrownedCavesLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
func _descend() -> void:
	await _to_halcyon_after_caves()
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	game.revision.ui.radio_page.hide()
	game.route_layer.hide()
	await wait_physics_frames(2)
## A detached story with the given choices, built through preview_choice so flags and resonance match.
func _story(decisions: Array[String]) -> StoryState:
	# StoryState is a Node: autofree it, or its catalog resources outlive the run.
	var story: StoryState = autofree(StoryState.new())
	assert_eq(story.configure(),OK)
	for id: String in decisions:
		var preview: Dictionary = story.preview_choice(StringName(id))
		assert_eq(preview.error,OK)
		assert_eq(story.restore(preview.data),OK)
	return story
# ---------------------------------------------------------------- records
func test_five_records_are_in_the_shared_catalogs_with_one_required() -> void:
	assert_eq(FurnaceVentsData.ids().size(),5)
	assert_eq(FurnaceVentsData.REQUIRED,FurnaceVentsData.DATA_CORE)
	for id: StringName in FurnaceVentsData.ids():
		assert_not_null(game.research.definition(id),"%s is a research definition" % id)
		assert_not_null(game.region.get_node_or_null(String(id)),"%s has a scan target" % id)
		assert_true(TwilightShelfData.discoveries().survey_bounds.has_point(FurnaceVentsData.record(id).at),"%s is inside the survey bounds" % id)
func test_every_record_sits_in_open_water_outside_the_heat_curtain() -> void:
	await _descend()
	for id: StringName in FurnaceVentsData.ids():
		var at: Vector2 = FurnaceVentsData.record(id).at
		assert_true(game.saves.position_clear(at,0.0),"%s at %s is open water" % [id,at])
		assert_true(game.saves.position_clear(at-Vector2(90,0),0.0),"the scan position for %s is open water" % id)
		for vent: ThermalVent in game.journey.vents_field.vents: assert_false(vent.exposes(at-Vector2(90,0)),"%s is scanned outside a plume" % id)
func test_vents_records_cannot_be_scanned_outside_the_vents() -> void:
	await _to_halcyon_after_caves()
	assert_eq(game.saves.transfer_chapter("caves",true),OK)
	assert_ne(await _scan(FurnaceVentsData.DATA_CORE),OK,"refused in the caves")
	assert_false(game.research.is_completed(FurnaceVentsData.DATA_CORE))
func test_scanning_the_data_core_commits_a_checkpoint_shows_its_text_and_completes_the_guidance() -> void:
	await _descend()
	var points: int = CampaignData.earned(game.revision.campaign)
	assert_false(game.journey.vents_site.is_required_done())
	assert_eq(await _scan(FurnaceVentsData.DATA_CORE),OK)
	assert_true(game.research.is_completed(FurnaceVentsData.DATA_CORE))
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	assert_true(String(FurnaceVentsData.DATA_CORE) in written.progress.research,"saved at once")
	assert_eq(ExpeditionSchema.decode(written).error,OK)
	assert_eq(game.revision.ui.notifications.texts.get(String(FurnaceVentsData.DATA_CORE)),FurnaceVentsData.record(FurnaceVentsData.DATA_CORE).text)
	assert_string_contains(game.journey.vents_guidance(),"✓")
	assert_eq(CampaignData.earned(game.revision.campaign),points,"no research points for a record")
	var logged: bool = false
	for entry: NarrativeEntry in game.journey.entries(): logged = logged or entry.stable_id==FurnaceVentsData.DATA_CORE
	assert_true(logged,"listed in the expedition log")
func test_optional_records_scan_and_are_not_required() -> void:
	await _descend()
	for id: StringName in [FurnaceVentsData.DRILL_LOG,FurnaceVentsData.MARA_LOG,FurnaceVentsData.TUBE_WORMS,FurnaceVentsData.BLACK_SMOKER]:
		assert_eq(await _scan(id),OK,"%s scans" % id)
	assert_false(game.journey.vents_site.is_required_done(),"optional records do not complete the zone")
# ---------------------------------------------------------------- the crystal payoff
func test_the_crystal_decision_picks_the_guide_variant() -> void:
	assert_eq(FurnaceVentsGuide.variant(_story(["zone3-crystal-leave"])),&"listeners")
	assert_true(FurnaceVentsGuide.available(_story(["zone3-crystal-leave"])))
	assert_eq(FurnaceVentsGuide.variant(_story(["zone3-crystal-take"])),&"keepers")
	assert_false(FurnaceVentsGuide.available(_story(["zone3-crystal-take"])))
	assert_eq(FurnaceVentsGuide.variant(_story([])),&"",)
	assert_eq(FurnaceVentsGuide.reaction(_story([])),"","no line without a decision")
func test_the_listener_lights_follow_the_cool_route_and_stay_clear_of_the_curtain() -> void:
	await _descend()
	var lights: PackedVector2Array = FurnaceVentsGuide.waypoints()
	assert_gt(lights.size(),4)
	for at: Vector2 in lights:
		assert_true(game.saves.position_clear(at,0.0),"light at %s is in open water" % at)
		for vent: ThermalVent in game.journey.vents_field.vents: assert_false(vent.exposes(at),"no light inside a plume")
	assert_false(game.journey.vents_guide.visible,"no decision, no lights")
	var preview: Dictionary = game.story.preview_choice(DrownedCavesData.CRYSTAL_LEAVE)
	assert_eq(preview.error,OK)
	assert_eq(game.story.restore(preview.data),OK)
	game.journey.refresh_vents_guide()
	assert_true(game.journey.vents_guide.visible,"a left crystal lights the way")
	game.submarine.global_position = FurnaceVentsLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_false(game.journey.vents_guide.visible,"lights only in the vents")
