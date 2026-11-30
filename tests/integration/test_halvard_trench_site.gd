extends GutTest
## HT-3: Ith and the trench records. Coordinates come from HalvardTrenchData and HalvardTrenchLayout, never this file.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://ht3-%d.json" % Time.get_ticks_usec()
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
func _scan(id: StringName) -> Error:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	var requested: Error = game.submarine.scanner.request_scan(id)
	if requested==OK: requested = game.submarine.scanner.advance(5.0)
	game.submarine.set_simulation_enabled(false)
	return requested
# ---------------------------------------------------------------- records
func test_three_records_with_the_cradle_entrance_required_in_open_water() -> void:
	await _trench()
	# Rewritten on purpose in HT-4: Crane's sub is a fourth, optional record.
	assert_eq(HalvardTrenchData.ids().size(),4)
	assert_eq(HalvardTrenchData.REQUIRED,HalvardTrenchData.CRADLE_ENTRANCE)
	for id: StringName in HalvardTrenchData.ids():
		assert_not_null(game.research.definition(id))
		assert_true(TwilightShelfData.discoveries().survey_bounds.has_point(HalvardTrenchData.record(id).at),"%s inside the survey bounds" % id)
		assert_true(Rect2(HalvardTrenchLayout.CAMERA).has_point(HalvardTrenchData.record(id).at),"%s inside the trench" % id)
		assert_true(game.saves.position_clear(HalvardTrenchData.record(id).at-Vector2(90,0),0.0),"%s is scanned from open water" % id)
	var cradle: Vector2 = HalvardTrenchData.record(HalvardTrenchData.CRADLE_ENTRANCE).at
	assert_gt(cradle.y,HalvardTrenchData.record(HalvardTrenchData.ITH_TERRACES).at.y,"the Cradle's entrance is below Ith")
func test_the_cradle_entrance_commits_a_checkpoint_and_completes_the_guidance() -> void:
	await _trench()
	assert_false(game.journey.trench_site.is_required_done())
	assert_string_contains(game.journey.trench_guidance(),"warm seam")
	assert_eq(await _scan(HalvardTrenchData.CRADLE_ENTRANCE),OK)
	var written: Dictionary = _saved()
	assert_has(written.progress.research,String(HalvardTrenchData.CRADLE_ENTRANCE))
	assert_eq(ExpeditionSchema.decode(written).error,OK)
	assert_eq(game.revision.ui.notifications.texts.get(String(HalvardTrenchData.CRADLE_ENTRANCE)),HalvardTrenchData.record(HalvardTrenchData.CRADLE_ENTRANCE).text,"Wick's report is not held by the radio silence")
	assert_string_contains(game.journey.trench_guidance(),"✓")
func test_the_optional_records_are_logged_and_do_not_complete_the_goal() -> void:
	await _trench()
	assert_eq(await _scan(HalvardTrenchData.ITH_TERRACES),OK)
	assert_eq(await _scan(HalvardTrenchData.KEEPER_ARCHIVE),OK)
	assert_false(game.journey.trench_site.is_required_done())
	assert_eq(game.journey.trench_site.entries().size(),2)
	assert_string_contains(game.journey.log_text(),"Keeper archive")
func test_trench_records_cannot_be_scanned_outside_the_trench() -> void:
	await _finish_gardens()
	assert_eq(game.saves.transfer_chapter("gardens",true),OK)
	assert_ne(await _scan(HalvardTrenchData.CRADLE_ENTRANCE),OK)
func test_the_records_award_nothing_and_survive_continue() -> void:
	await _trench()
	var science: Variant = _saved().prototype.campaign.science
	assert_eq(await _scan(HalvardTrenchData.CRADLE_ENTRANCE),OK)
	assert_eq(_saved().prototype.campaign.science,science,"no research points or experience")
	assert_eq(game.saves.continue_expedition(),OK)
	assert_true(game.journey.trench_site.is_required_done())
	await wait_physics_frames(1)
# ---------------------------------------------------------------- Ith
func test_every_record_has_a_drawn_marker_the_darkness_can_reveal() -> void:
	await _trench()
	var markers: Dictionary[StringName,Vector2] = HalvardTrenchSite.markers()
	assert_eq(markers.size(),HalvardTrenchData.ids().size())
	for id: StringName in HalvardTrenchData.ids(): assert_true(Rect2(HalvardTrenchLayout.CAMERA).has_point(markers.get(id,Vector2.INF)))
	assert_true(game.journey.trench_layout.is_ancestor_of(game.journey.trench_site),"drawn in the region the sonar darkness covers")
## Codex on #97: the terraces target sat in unmarked water 560 units from the nearest arch. Every record must be in
## scan range of something the trench draws.
func test_every_record_is_scanned_beside_something_drawn() -> void:
	await _trench()
	var drawn: PackedVector2Array = HalvardTrenchSite.drawn_points()
	for id: StringName in HalvardTrenchData.ids():
		var at: Vector2 = HalvardTrenchData.record(id).at
		var nearest: float = INF
		for point: Vector2 in drawn: nearest = minf(nearest,point.distance_to(at))
		assert_lt(nearest,game.research.definition(id).radius,"%s is within scan range of a drawn shape" % id)
	assert_eq(HalvardTrenchData.record(HalvardTrenchData.ITH_TERRACES).at,HalvardTrenchSite.arch(HalvardTrenchData.ITH_LEDGES[1],0),"the terraces record sits on a drawn arch")
func test_ith_is_lit_by_the_tier_and_always_drawn_by_shape() -> void:
	assert_gt(HalvardTrenchSite.lit_windows(StoryState.Tier.LISTENER),HalvardTrenchSite.lit_windows(StoryState.Tier.NEUTRAL))
	assert_gt(HalvardTrenchSite.lit_windows(StoryState.Tier.NEUTRAL),HalvardTrenchSite.lit_windows(StoryState.Tier.HOSTILE))
	assert_eq(HalvardTrenchSite.lit_windows(StoryState.Tier.HOSTILE),0,"a Hostile vessel finds Ith dark")
	assert_lte(HalvardTrenchSite.lit_windows(StoryState.Tier.LISTENER),HalvardTrenchData.ITH_LEDGES.size()*3,"no more windows than arches")
	for ledge: int in HalvardTrenchData.ITH_LEDGES: assert_lt(ledge,HalvardTrenchLayout.SHAPES.size(),"Ith sits on the layout's ledges")
