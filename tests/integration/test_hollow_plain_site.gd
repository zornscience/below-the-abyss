extends GutTest
## HP-3: radio silence in the plain, Lantern-1 with Mara's final log, and the outposts that flicker in and out
## of sonar. Real scan gate, real checkpoints, real radio queue.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://hp3-%d.json" % Time.get_ticks_usec()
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
func _plain() -> void:
	await _finish_vents()
	_descend()
	game.revision.ui.radio_page.hide()
	game.route_layer.hide()
	await wait_physics_frames(2)
func _scan(id: StringName) -> Error:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	var requested: Error = game.submarine.scanner.request_scan(id)
	if requested==OK: requested = game.submarine.scanner.advance(5.0)
	game.submarine.set_simulation_enabled(false)
	return requested
# ---------------------------------------------------------------- radio silence
func test_halcyon_voices_are_held_in_the_plain_and_delivered_at_the_dock() -> void:
	await _plain()
	var radio: RadioNotifications = game.revision.ui.notifications
	radio.enqueue("test-okafor","Okafor: Can you hear me?","Okafor")
	radio.enqueue("test-halcyon","Station traffic.")
	radio.enqueue("test-wick","Wick: I can.","Wick")
	assert_false(radio.texts.has("test-okafor"),"Okafor is held")
	assert_false(radio.texts.has("test-halcyon"),"default Halcyon traffic is held")
	assert_true(radio.texts.has("test-wick"),"Wick speaks")
	game.submarine.global_position = HollowPlainLayout.SPAWN
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(radio.texts.has("test-okafor"),"delivered at the dock, not lost")
	assert_true(radio.texts.has("test-halcyon"))
	assert_eq(String(radio.sources.get("test-okafor","")),"Okafor","the speaker is kept")
func test_the_radio_is_not_held_outside_the_plain() -> void:
	await _finish_vents()
	var radio: RadioNotifications = game.revision.ui.notifications
	radio.enqueue("test-dock","Okafor: At the dock.","Okafor")
	assert_true(radio.texts.has("test-dock"))
func test_arrival_says_the_radio_is_lost_through_wick() -> void:
	# The real descent path, which sends the arrival notices (the direct save transfer does not).
	await _finish_vents()
	game.journey.plain_entry_enabled = true
	await game.journey.descend_plain()
	await wait_physics_frames(1)
	var radio: RadioNotifications = game.revision.ui.notifications
	assert_true(radio.texts.has("plain-radio-lost"))
	assert_eq(String(radio.sources.get("plain-radio-lost","")),"Wick")
# ---------------------------------------------------------------- records
func test_four_records_with_maras_final_log_required_in_open_water() -> void:
	await _plain()
	assert_eq(HollowPlainData.ids().size(),4)
	for id: StringName in HollowPlainData.ids():
		assert_not_null(game.research.definition(id))
		assert_true(TwilightShelfData.discoveries().survey_bounds.has_point(HollowPlainData.record(id).at),"%s inside the survey bounds" % id)
		assert_true(game.saves.position_clear(HollowPlainData.record(id).at-Vector2(90,0),0.0),"%s is scanned from open water" % id)
func test_maras_final_log_commits_a_checkpoint_and_completes_the_guidance() -> void:
	await _plain()
	assert_false(game.journey.plain_site.is_required_done())
	assert_eq(await _scan(HollowPlainData.MARA_FINAL_LOG),OK)
	var written: Dictionary = _saved()
	assert_has(written.progress.research,String(HollowPlainData.MARA_FINAL_LOG))
	assert_eq(ExpeditionSchema.decode(written).error,OK)
	assert_eq(game.revision.ui.notifications.texts.get(String(HollowPlainData.MARA_FINAL_LOG)),HollowPlainData.record(HollowPlainData.MARA_FINAL_LOG).text,"Mara's own log is not held")
	assert_string_contains(game.journey.plain_guidance(),"✓")
func test_plain_records_cannot_be_scanned_outside_the_plain() -> void:
	await _finish_vents()
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	assert_ne(await _scan(HollowPlainData.MARA_FINAL_LOG),OK)
func test_an_outpost_is_drawn_only_for_a_while_after_a_ping_reaches_it() -> void:
	await _plain()
	var site: HollowPlainSite = game.journey.plain_site
	var at: Vector2 = HollowPlainData.record(HollowPlainData.OUTPOST_WEST).at
	assert_false(site.revealed(HollowPlainData.OUTPOST_WEST),"dark until pinged")
	game.submarine.global_position = at+Vector2(-400,0)
	game.submarine.set_simulation_enabled(true)
	assert_eq(game.submarine.sonar.request_ping(),OK)
	assert_true(site.revealed(HollowPlainData.OUTPOST_WEST),"a ping that reaches it shows it")
	assert_false(site.revealed(HollowPlainData.OUTPOST_EAST),"a ping that does not reach the other leaves it dark")
	game.submarine.sonar.advance(HollowPlainData.OUTPOST_REVEAL_SECONDS+0.5)
	assert_false(site.revealed(HollowPlainData.OUTPOST_WEST),"then it fades")
	game.submarine.set_simulation_enabled(false)
