extends GutTest
## LG-4: Mara's account and Sethi's first contact, by the tier read on arrival. Each tier is reached through real choices:
## Sabotage + Answer = +40 (Listener), Sabotage + Drive off = +10 (Neutral), Defend + Drive off = -40 (Hostile).
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://lg4-%d.json" % Time.get_ticks_usec()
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
func _scan(id: StringName) -> Error:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	var requested: Error = game.submarine.scanner.request_scan(id)
	if requested==OK: requested = game.submarine.scanner.advance(5.0)
	game.submarine.set_simulation_enabled(false)
	return requested
func _at_dome() -> void:
	game.submarine.global_position = LumenGardensData.DOME_AT+Vector2(-420,60)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
func _press(id: String) -> void:
	var button: Button = game.revision.ui.find_child(id,true,false) as Button
	assert_not_null(button,"button %s" % id)
	if button!=null: button.pressed.emit()
func _page_text() -> String:
	var shown: PackedStringArray = []
	for node: Node in game.revision.ui.radio_page.find_children("*","Label",true,false): shown.append((node as Label).text)
	return "\n".join(shown)
func _read_account() -> PackedStringArray:
	var pages: PackedStringArray = []
	assert_true(game.journey.gardens_vael.interact())
	for index: int in range(3):
		await get_tree().process_frame
		pages.append(_page_text())
		_press("MaraPage%d" % index)
	return pages
# ---------------------------------------------------------------- Mara
func test_mara_waits_for_the_air_pocket_and_her_account_writes_nothing() -> void:
	await _listener()
	_at_dome()
	assert_string_contains(game.journey.gardens_vael.prompt(),"Scan the dome first")
	assert_false(game.journey.gardens_vael.interact(),"not before the air pocket is recorded")
	assert_eq(await _scan(LumenGardensData.AIR_POCKET),OK)
	_at_dome()
	assert_string_contains(game.journey.gardens_vael.prompt(),"Speak with Mara")
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	var pages: PackedStringArray = await _read_account()
	assert_eq(FileAccess.get_file_as_string(game.saves.store.path),before,"derived, never saved")
	# Rewritten on purpose in LG-5: while the hull choice is open, the last page leads into it instead of closing.
	assert_not_null(game.revision.ui.find_child("AcceptGraft",true,false),"the last page leads into the hull choice")
	assert_string_contains(pages[0],"Deep Heart")
	assert_string_contains(pages[1],"Tethys")
	assert_string_contains(pages[2],"distress song")
	await wait_physics_frames(1)
func test_maras_facts_are_the_same_at_every_tier_and_only_her_opening_changes() -> void:
	var openings: Array[String] = []
	for tier: int in [StoryState.Tier.HOSTILE,StoryState.Tier.NEUTRAL,StoryState.Tier.LISTENER]: openings.append(LumenGardensVael.opening(tier))
	assert_eq(openings.size(),3)
	assert_ne(openings[0],openings[1])
	assert_ne(openings[1],openings[2])
	assert_eq(LumenGardensVael.PAGES.size(),3,"three short pages (decision F)")
	for page: String in LumenGardensVael.PAGES: assert_lt(page.length(),600,"short pages, not a wall of text")
func test_a_hostile_vessel_hears_the_wary_opening_and_the_same_truth() -> void:
	await _hostile()
	assert_eq(await _scan(LumenGardensData.AIR_POCKET),OK)
	_at_dome()
	var pages: PackedStringArray = await _read_account()
	assert_string_contains(pages[0],"afraid of you")
	assert_string_contains(pages[0],"Deep Heart")
	assert_string_contains(pages[2],"distress song")
	await wait_physics_frames(1)
# ---------------------------------------------------------------- Sethi
func test_sethi_approaches_a_listener_and_wick_says_welcome() -> void:
	await _listener()
	var vael: LumenGardensVael = game.journey.gardens_vael
	assert_eq(vael.behaviour(),&"approach")
	_at_dome()
	var before: float = vael.sethi.distance_to(game.submarine.global_position)
	for i: int in range(100): vael.step(0.1)
	assert_true(vael.contacted)
	assert_string_contains(String(game.revision.ui.notifications.texts.get("gardens-sethi","")),"welcome")
	assert_lt(vael.sethi.distance_to(game.submarine.global_position),before,"Sethi comes to the vessel")
	assert_gte(vael.sethi.distance_to(game.submarine.global_position),LumenGardensVael.SETHI_NEAR-0.5)
	assert_true(vael.sethi_visible())
func test_sethi_signals_from_a_distance_to_a_neutral_vessel() -> void:
	await _neutral()
	var vael: LumenGardensVael = game.journey.gardens_vael
	assert_eq(vael.behaviour(),&"signal")
	_at_dome()
	for i: int in range(100): vael.step(0.1)
	assert_eq(vael.sethi,LumenGardensVael.SETHI_AT,"Sethi holds position")
	assert_string_contains(String(game.revision.ui.notifications.texts.get("gardens-sethi","")),"wait")
	assert_true(vael.sethi_visible())
func test_sethi_is_seen_leaving_a_hostile_vessel() -> void:
	await _hostile()
	var vael: LumenGardensVael = game.journey.gardens_vael
	assert_eq(vael.behaviour(),&"leave")
	_at_dome()
	vael.step(0.1)
	assert_true(vael.sethi_visible(),"seen at first")
	for i: int in range(int(LumenGardensVael.LEAVE_SECONDS*10)+5): vael.step(0.1)
	assert_false(vael.sethi_visible(),"then gone")
	assert_gt(vael.sethi.distance_to(LumenGardensVael.SETHI_AT),100.0,"it moved away")
	assert_string_contains(String(game.revision.ui.notifications.texts.get("gardens-sethi","")),"leaving")
func test_sethi_is_not_contacted_from_the_anchor_and_first_contact_is_once_per_visit() -> void:
	await _neutral()
	var vael: LumenGardensVael = game.journey.gardens_vael
	game.submarine.global_position = LumenGardensLayout.SPAWN
	vael.step(0.1)
	assert_false(vael.contacted,"too far away")
	_at_dome()
	vael.step(0.1)
	assert_true(vael.contacted)
	game.revision.ui.notifications.texts.erase("gardens-sethi")
	vael.step(0.1)
	assert_false(game.revision.ui.notifications.texts.has("gardens-sethi"),"not repeated")
	assert_eq(game.saves.continue_expedition(),OK)
	assert_false(game.journey.gardens_vael.contacted,"a new arrival is a new first contact")
	await wait_physics_frames(1)
## Codex on #90: the radio ignores an id it has ever delivered, so Wick's first-contact line was never spoken again.
func test_wick_names_first_contact_again_on_a_new_visit() -> void:
	await _neutral()
	var vael: LumenGardensVael = game.journey.gardens_vael
	var radio: RadioNotifications = game.revision.ui.notifications
	_at_dome()
	vael.step(0.1)
	assert_true(radio.contains_message("gardens-sethi"))
	radio.remove_message("gardens-sethi")  # read
	assert_eq(game.saves.continue_expedition(),OK)  # a new arrival: prepare() configures the visit
	_at_dome()
	game.journey.gardens_vael.step(0.1)
	assert_true(radio.contains_message("gardens-sethi"),"spoken again on the new visit")
	await wait_physics_frames(1)

