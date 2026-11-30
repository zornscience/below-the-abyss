extends GutTest
## HT-5: who stands with you (decision C). Coordinates come from HalvardTrenchStand, the creature profiles and
## HalvardTrenchLayout, never this file.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://ht5-%d.json" % Time.get_ticks_usec()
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
## The gardens with Mara's air pocket recorded and the given hull installed, back at Halcyon. The default history is
## Listener, so both the graft and the Tethys hull (with its beacon) are open at the dome.
func _finish_gardens(hull: StringName = LumenGardensHull.GRAFT,drive_off: bool = false) -> void:
	await _finish_plain(true,drive_off)
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("gardens",true),OK)
	game.revision.ui.radio_page.hide()
	await _study(LumenGardensData.AIR_POCKET)
	game.submarine.global_position = LumenGardensData.DOME_AT+Vector2(-420,60)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.story.apply_choice(hull),OK)
	game.revision.ui.radio_page.hide()
	game.submarine.global_position = LumenGardensLayout.SPAWN
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_true(game.journey.at_station())
func _trench(hull: StringName = LumenGardensHull.GRAFT,drive_off: bool = false) -> void:
	await _finish_gardens(hull,drive_off)
	game.journey.trench_entry_enabled = true
	await game.journey.descend_trench()
	await wait_physics_frames(1)
	game.submarine.set_simulation_enabled(false)
func _to_depth(metres: float) -> void:
	game.submarine.global_position = Vector2(HalvardTrenchLayout.SPAWN.x,metres/0.25)
	game.submarine.velocity = Vector2.ZERO
func _tethys() -> HalvardTrenchTethys:
	return game.journey.trench_tethys
func _scan(id: StringName) -> Error:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	var requested: Error = game.submarine.scanner.request_scan(id)
	if requested==OK: requested = game.submarine.scanner.advance(5.0)
	# The scanner reports OK when the completion gate refuses; the record is what counts.
	if requested==OK and not game.research.is_completed(id): requested = ERR_UNAVAILABLE
	game.submarine.set_simulation_enabled(false)
	return requested
func _delivered(id: String) -> bool:
	return game.revision.ui.notifications.texts.has(id)
func _stand() -> HalvardTrenchStand:
	return game.journey.trench_stand
## Allied: the Warden answered and Listener (the default history). Aside: the Warden answered, then the Tethys hull
## brings the tier down to Neutral. Hunted: the Warden driven off.
func _allied() -> void:
	await _trench()
func _aside() -> void:
	await _trench(LumenGardensHull.TETHYS)
func _hunted() -> void:
	await _trench(LumenGardensHull.TETHYS,true)
# ---------------------------------------------------------------- decision C
func test_the_stand_follows_the_warden_decision_and_the_tier_read_on_arrival() -> void:
	await _allied()
	assert_eq(game.journey.trench_tier,StoryState.Tier.LISTENER)
	assert_eq(_stand().stand,HalvardTrenchStand.ALLIED)
	assert_eq(game.revision.ui.notifications.texts.get("trench-stand"),HalvardTrenchStand.LINES[HalvardTrenchStand.ALLIED],"Wick names it")
func test_an_answered_warden_at_neutral_stays_aside() -> void:
	await _aside()
	assert_eq(game.journey.trench_tier,StoryState.Tier.NEUTRAL,"the Tethys hull brought the tier down")
	assert_true(game.story.has_decision(HollowPlainWarden.ANSWER))
	assert_eq(_stand().stand,HalvardTrenchStand.ASIDE)
	assert_eq(game.revision.ui.notifications.texts.get("trench-stand"),HalvardTrenchStand.LINES[HalvardTrenchStand.ASIDE])
	assert_false(_stand().wardens.enabled)
	assert_eq(_tethys().drones.hunting_count(),2,"the HT-4 drones are unchanged")
func test_a_driven_off_warden_means_hunted_at_any_tier() -> void:
	await _hunted()
	assert_ne(game.journey.trench_tier,StoryState.Tier.HOSTILE,"hunted by the Zone 5 choice alone")
	assert_eq(_stand().stand,HalvardTrenchStand.HUNTED)
	assert_eq(game.revision.ui.notifications.texts.get("trench-stand"),HalvardTrenchStand.LINES[HalvardTrenchStand.HUNTED])
func test_every_line_names_its_state_in_words() -> void:
	assert_eq(HalvardTrenchStand.LINES.size(),3)
	assert_string_contains(HalvardTrenchStand.LINES[HalvardTrenchStand.ALLIED],"holding a line")
	assert_string_contains(HalvardTrenchStand.LINES[HalvardTrenchStand.ASIDE],"keeping out")
	assert_string_contains(HalvardTrenchStand.LINES[HalvardTrenchStand.HUNTED],"coming for us")
# ---------------------------------------------------------------- allied
func test_allied_the_line_holds_the_lower_drone_away() -> void:
	var upper: Rect2 = HalvardTrenchTethys.PROFILES[0].navigation_bounds
	var lower: Rect2 = HalvardTrenchTethys.PROFILES[HalvardTrenchStand.HELD_DRONE].navigation_bounds
	assert_gt(HalvardTrenchStand.LINE_Y,upper.end.y,"the line is below the upper drones")
	assert_lt(HalvardTrenchStand.LINE_Y,lower.position.y,"and above the section it closes")
	await _allied()
	assert_false(_stand().wardens.enabled,"allied Wardens are not hazards")
	_to_depth(HalvardTrenchTethys.BEHIND_DEPTH+50.0)
	_tethys().step(0.1)
	var drones: FurnaceDrones = _tethys().drones
	assert_true(drones.enabled)
	assert_eq(drones.hunting_count(),1)
	var held: TethysDrone = drones.actors[HalvardTrenchStand.HELD_DRONE]
	assert_false(held.visible)
	assert_eq(held.collision_layer,0)
	assert_true(drones.actors[0].visible)
	assert_eq(drones.actors[0].collision_layer,8,"the drone above the line still hunts")
	assert_true(is_inf(drones.nearest_distance(held.global_position)) or drones.nearest_distance(held.global_position)>1.0,"the held drone is not counted")
	assert_true(_stand().visible,"the line is drawn")
func test_allied_the_held_drone_stays_away_after_it_arrives_and_after_continue() -> void:
	await _allied()
	_to_depth(HalvardTrenchTethys.BEHIND_DEPTH+50.0)
	_tethys().step(0.1)
	game.submarine.global_position = HalvardTrenchLayout.SPAWN
	assert_eq(game.saves.continue_expedition(),OK)
	await wait_physics_frames(1)
	assert_eq(_stand().stand,HalvardTrenchStand.ALLIED,"read again on arrival")
	assert_eq(_tethys().drones.held,[HalvardTrenchStand.HELD_DRONE])
	_to_depth(HalvardTrenchTethys.BEHIND_DEPTH+50.0)
	_tethys().step(0.1)
	assert_false(_tethys().drones.actors[HalvardTrenchStand.HELD_DRONE].visible)
# ---------------------------------------------------------------- hunted
func test_hunted_wardens_are_bounded_avoid_only_hazards_around_ith() -> void:
	for profile: RiftStalkerProfile in HalvardTrenchStand.WARDEN_PROFILES:
		assert_true(profile.is_valid(),"inside the 1,024-cell navigation cap")
		assert_true(Rect2(HalvardTrenchLayout.CAMERA).encloses(profile.navigation_bounds))
		assert_eq(profile.passive_emission.classification,&"marine_life","heard as life, not a machine")
		var ith: Rect2 = Rect2(HalvardTrenchLayout.SHAPES[HalvardTrenchData.ITH_LEDGES[0]].position,Vector2.ZERO).expand(HalvardTrenchLayout.SHAPES[HalvardTrenchData.ITH_LEDGES[-1]].end)
		assert_true(profile.navigation_bounds.get_center().y>ith.position.y and profile.navigation_bounds.get_center().y<ith.end.y,"around Ith")
	await _hunted()
	for profile: RiftStalkerProfile in HalvardTrenchStand.WARDEN_PROFILES:
		for point: Vector2 in profile.patrol_points: assert_true(game.saves.position_clear(point,profile.body_radius),"patrol point %s is open water" % point)
	var wardens: FurnaceDrones = _stand().wardens
	assert_true(wardens.enabled)
	assert_eq(wardens.hunting_count(),2)
	for actor: TethysDrone in wardens.actors:
		assert_true(actor is HuntingWarden)
		assert_true(actor.visible)
		assert_eq(actor.collision_layer,8,"torpedoes meet it, as the drones")
		assert_false(actor.damageable,"it cannot be damaged")
func test_hunted_warden_contact_damages_the_hull_with_its_own_cause_and_wick_warns() -> void:
	await _hunted()
	var actor: TethysDrone = _stand().wardens.actors[0]
	game.submarine.global_position = actor.global_position+Vector2(actor.hunt.profile.sense_radius*0.5,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	actor.set_physics_process(false)
	assert_eq(actor.advance_simulation(0),OK)
	actor.hunt.sense(game.submarine.global_position,true,true)
	assert_eq(actor.hunt.offer(AcousticEvent.create(&"test/ping",&"neris-01/sonar",&"active_sonar",&"scientific",actor.position,1,1600,0),1,0,actor.position),OK)
	actor.hunt.advance(0.01,actor.position)
	assert_eq(actor.hunt.phase,RiftStalkerState.Phase.WARNING)
	actor._refresh()
	assert_string_contains((actor.get_node("StateCaption") as Label).text,"WARDEN","its own caption")
	assert_eq(game.revision.ui.notifications.texts.get("trench-warden-warning"),HalvardTrenchStand.WARNING,"Wick explains it; the silence does not hold Wick")
	actor.hunt.advance(actor.hunt.profile.warning_seconds,actor.position)
	game.submarine.global_position = actor.global_position
	var hull: float = game.submarine.hull_system.hull
	actor._after_step(0.01)
	assert_eq(game.submarine.hull_system.hull,hull-actor.hunt.profile.contact_damage)
	assert_eq(game.submarine.hull_system.last_damage_source,&"warden/contact")
	game.submarine.set_simulation_enabled(false)
func test_hunted_the_tethys_drones_hold_station_as_an_escort() -> void:
	await _hunted()
	assert_eq(_tethys().route,&"beacon","the Tethys hull carries the beacon")
	var drones: FurnaceDrones = _tethys().drones
	assert_true(drones.enabled)
	assert_true(drones.escort)
	assert_eq(drones.hunting_count(),0,"Tethys clears your way")
	for actor: TethysDrone in drones.actors:
		assert_true(actor.visible,"drawn")
		assert_eq(actor.collision_layer,0,"they never touch Lantern-2")
	var before: Vector2 = drones.actors[0].global_position
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(10)
	game.submarine.set_simulation_enabled(false)
	assert_eq(drones.actors[0].global_position,before,"holding station")
# ---------------------------------------------------------------- leaving
func test_leaving_the_trench_clears_the_stand() -> void:
	await _hunted()
	game.submarine.global_position = HalvardTrenchLayout.SPAWN
	await game.journey.return_to_station()
	await wait_physics_frames(1)
	assert_true(game.journey.at_station())
	assert_false(_stand().enabled)
	assert_false(_stand().wardens.enabled)
	assert_false(_tethys().drones.escort)
	assert_eq(_tethys().drones.held,[])
	assert_false(game.journey.vents_drones.escort,"the vents drones never take a stand")
