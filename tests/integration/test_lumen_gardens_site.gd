extends GutTest
## LG-3: Mara's air pocket and the garden records. Coordinates come from LumenGardensData, never this file.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://lg3-%d.json" % Time.get_ticks_usec()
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
func _gardens() -> void:
	await _finish_plain()
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("gardens",true),OK)
	game.revision.ui.radio_page.hide()
	game.route_layer.hide()
	await wait_physics_frames(2)
func _saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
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
func test_three_records_with_the_air_pocket_required_in_open_water() -> void:
	await _gardens()
	assert_eq(LumenGardensData.ids().size(),3)
	assert_eq(LumenGardensData.REQUIRED,LumenGardensData.AIR_POCKET)
	for id: StringName in LumenGardensData.ids():
		assert_not_null(game.research.definition(id))
		assert_true(TwilightShelfData.discoveries().survey_bounds.has_point(LumenGardensData.record(id).at),"%s inside the survey bounds" % id)
		assert_true(Rect2(LumenGardensLayout.CAMERA).has_point(LumenGardensData.record(id).at),"%s inside the gardens" % id)
		assert_true(game.saves.position_clear(LumenGardensData.record(id).at-Vector2(90,0),0.0),"%s is scanned from open water" % id)
func test_the_air_pocket_commits_a_checkpoint_and_completes_the_guidance() -> void:
	await _gardens()
	assert_false(game.journey.gardens_site.is_required_done())
	assert_string_contains(game.journey.gardens_guidance(),"dome")
	assert_eq(await _scan(LumenGardensData.AIR_POCKET),OK)
	var written: Dictionary = _saved()
	assert_has(written.progress.research,String(LumenGardensData.AIR_POCKET))
	assert_eq(ExpeditionSchema.decode(written).error,OK)
	assert_eq(game.revision.ui.notifications.texts.get(String(LumenGardensData.AIR_POCKET)),LumenGardensData.record(LumenGardensData.AIR_POCKET).text,"Wick's report is not held by the radio silence")
	assert_string_contains(game.journey.gardens_guidance(),"✓")
func test_the_optional_records_are_logged_and_do_not_complete_the_goal() -> void:
	await _gardens()
	assert_eq(await _scan(LumenGardensData.TERRACE),OK)
	assert_eq(await _scan(LumenGardensData.SEED_DRIFT),OK)
	assert_false(game.journey.gardens_site.is_required_done())
	var titles: PackedStringArray = []
	for entry: NarrativeEntry in game.journey.gardens_site.entries(): titles.append(entry.title)
	assert_eq(titles.size(),2)
	assert_string_contains(game.journey.log_text(),"Cultivated reef terrace")
func test_gardens_records_cannot_be_scanned_outside_the_gardens() -> void:
	await _finish_plain()
	assert_eq(game.saves.transfer_chapter("plain",true),OK)
	assert_ne(await _scan(LumenGardensData.AIR_POCKET),OK)
func test_the_records_survive_continue_and_award_nothing() -> void:
	await _gardens()
	var science: Variant = _saved().prototype.campaign.science
	assert_eq(await _scan(LumenGardensData.AIR_POCKET),OK)
	assert_eq(_saved().prototype.campaign.science,science,"no research points or experience")
	assert_eq(game.saves.continue_expedition(),OK)
	assert_true(game.journey.gardens_site.is_required_done())
	assert_eq(game.journey.gardens_site.entries().size(),1)
	await wait_physics_frames(1)
## Codex on #89: the optional sites had no drawn marker, so they could not be found by sight or sonar.
func test_every_record_has_a_drawn_marker_the_darkness_can_reveal() -> void:
	await _gardens()
	var markers: Dictionary[StringName,Vector2] = LumenGardensSite.markers()
	assert_eq(markers.size(),LumenGardensData.ids().size(),"one marker per record")
	for id: StringName in LumenGardensData.ids():
		assert_true(markers.has(id),"%s has a marker" % id)
		assert_true(Rect2(LumenGardensLayout.CAMERA).has_point(markers.get(id,Vector2.INF)),"%s is drawn inside the gardens" % id)
	var site: LumenGardensSite = game.journey.gardens_site
	assert_true(site.visible)
	assert_true(game.journey.gardens_layout.is_ancestor_of(site),"drawn in the region the sonar darkness covers")
	game.journey.visibility._process(0.0)
	assert_eq(game.journey.visibility.source(),game.journey.gardens_layout)
