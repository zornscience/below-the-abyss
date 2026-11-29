extends GutTest
## FV-3: Tethys drones in the vents. An avoid-only hazard: heard on passive sonar, drawn by a ping, a
## warning and then pursuit, hull contact with its own cause. No damage receiver, no reward, and no blast
## or stun moves them. Coordinates come from the drone profiles and FurnaceVentsLayout.
var game: ShelfPrototype
func before_each() -> void:
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	game.settings_path = "user://fv3-%d.json" % Time.get_ticks_usec()
	game.expedition_path = game.settings_path+".expedition.json"
	add_child_autofree(game)
	await wait_physics_frames(3)
	game.journey.prepare({"phase":"vents","commissioned":true})
	game.revision.ui.title_page.hide()
	game.route_layer.hide()
func after_each() -> void:
	for suffix: String in ["", ".expedition.json"]:
		for tail: String in ["", ".bak", ".tmp", ".invalid", ".rejected"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(game.settings_path+suffix+tail))
func _drones() -> FurnaceDrones:
	return game.journey.vents_drones
func _near(actor: TethysDrone) -> void:
	game.submarine.global_position = actor.global_position+Vector2(actor.hunt.profile.sense_radius*0.5,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
# ---------------------------------------------------------------- presence
func test_two_drones_patrol_open_water_inside_the_eastern_plain_only_in_the_vents() -> void:
	var drones: FurnaceDrones = _drones()
	assert_eq(drones.actors.size(),FurnaceDrones.PROFILES.size())
	assert_true(drones.enabled)
	for profile: RiftStalkerProfile in FurnaceDrones.PROFILES:
		assert_true(profile.is_valid())
		assert_gt(profile.navigation_bounds.position.x,float(FurnaceVentsLayout.CURTAIN_VENTS[-1].x)+300.0,"east of the curtain")
		assert_lt(profile.navigation_bounds.end.y,10800.0,"above the floor shelf, never in the cool bypass")
		assert_lt(profile.pursuit_speed,preload("res://resources/balance/expedition_motion.tres").maximum_speed,"the vessel can outrun them")
		for point: Vector2 in profile.patrol_points: assert_true(game.saves.position_clear(point,0.0),"patrol point %s is open water" % point)
	game.journey.prepare({"phase":"twilight","commissioned":true})
	assert_false(drones.enabled)
	for actor: TethysDrone in drones.actors:
		assert_false(actor.visible)
		assert_eq(actor.collision_layer,0)
		assert_false(actor.receiver.enabled,"deaf outside the vents")
func test_drones_cannot_be_damaged_and_award_nothing() -> void:
	for actor: TethysDrone in _drones().actors:
		assert_false(actor.damageable)
		for node: Node in actor.get_children(): assert_false(node is BlastReceiver)
		for receiver: BlastReceiver in game.torpedoes._receivers: assert_ne(receiver.get_parent(),actor)
		actor.set_destroyed(true)
		assert_false(actor._destroyed)
# ---------------------------------------------------------------- sound
func test_a_real_ping_draws_a_drone_and_its_motor_is_heard_as_mechanical() -> void:
	var drones: FurnaceDrones = _drones()
	var actor: TethysDrone = drones.actors[0]
	_near(actor)
	var campaign: Dictionary = game.revision.campaign.duplicate(true)
	assert_eq(game.submarine.sonar.request_ping(),OK)
	await wait_physics_frames(4)
	assert_true(actor.hunt.phase in [RiftStalkerState.Phase.INVESTIGATE,RiftStalkerState.Phase.WARNING],"the ping drew it (phase %d)" % actor.hunt.phase)
	game.submarine.passive.reset_session()
	drones._next_hum = 0
	drones._physics_process(0.01)
	var heard: bool = false
	for contact: Dictionary in game.submarine.passive.contacts_snapshot():
		if contact.source_id==drones.emitters[0].source_id:
			heard = true
			assert_eq(contact.classification,&"mechanical","a machine, not wildlife")
	assert_true(heard,"the motor is on passive sonar")
	assert_eq(game.revision.campaign,campaign,"no reward")
func test_quiet_travel_past_a_patrolling_drone_does_not_start_a_chase() -> void:
	var actor: TethysDrone = _drones().actors[0]
	_near(actor)
	actor.set_physics_process(false)
	for tick: int in range(120): actor.advance_simulation(0.1)
	assert_eq(actor.hunt.phase,RiftStalkerState.Phase.QUIET,"no sound, no investigation")
# ---------------------------------------------------------------- pursuit and contact
func test_pursuit_contact_uses_the_hull_api_with_a_drone_cause_and_a_warning() -> void:
	var actor: TethysDrone = _drones().actors[0]
	_near(actor)
	actor.set_physics_process(false)
	assert_eq(actor.advance_simulation(0),OK)
	actor.hunt.sense(game.submarine.global_position,true,true)
	assert_eq(actor.hunt.offer(AcousticEvent.create(&"test/ping",&"neris-01/sonar",&"active_sonar",&"scientific",actor.position,1,1600,0),1,0,actor.position),OK)
	actor.hunt.advance(0.01,actor.position)
	assert_eq(actor.hunt.phase,RiftStalkerState.Phase.WARNING)
	actor._refresh()
	assert_string_contains((actor.get_node("StateCaption") as Label).text,"TETHYS DRONE","its own caption")
	assert_true(game.revision.ui.notifications.texts.has("vents-drone-warning"),"Wick explains it once")
	actor.hunt.advance(actor.hunt.profile.warning_seconds,actor.position)
	assert_eq(actor.hunt.phase,RiftStalkerState.Phase.PURSUE)
	game.submarine.global_position = actor.global_position
	var hull: float = game.submarine.hull_system.hull
	actor._after_step(0.01)
	assert_eq(game.submarine.hull_system.hull,hull-actor.hunt.profile.contact_damage)
	assert_eq(game.submarine.hull_system.last_damage_source,&"tethys-drone/contact")
	actor._after_step(0.01)
	assert_eq(game.submarine.hull_system.hull,hull-actor.hunt.profile.contact_damage,"the cooldown holds")
func test_a_torpedo_blast_beside_a_drone_neither_stuns_nor_destroys_it() -> void:
	var actor: TethysDrone = _drones().actors[0]
	_near(actor)
	actor.set_physics_process(false)
	assert_eq(actor.advance_simulation(0),OK)
	var projectile: TorpedoProjectile = TorpedoProjectile.new()
	game.get_node("WorldRoot/WorldEffects").add_child(projectile)
	projectile.event_id = &"test/blast"
	projectile.blast_radius = game.torpedoes._rules.radius
	projectile.blast_damage = game.torpedoes._rules.damage
	game.torpedoes._impact(projectile,actor.global_position)
	assert_ne(actor.hunt.phase,RiftStalkerState.Phase.STUN,"no stun")
	assert_ne(actor.hunt.phase,RiftStalkerState.Phase.FLEE,"no flight")
	assert_false(actor._destroyed)
func test_a_long_patrol_stays_inside_its_bounds() -> void:
	for actor: TethysDrone in _drones().actors:
		actor.set_physics_process(false)
		for tick: int in range(600): actor.advance_simulation(0.1)
		assert_true(actor.hunt.profile.navigation_bounds.has_point(actor.position),"inside bounds at %s" % actor.position)
func test_continue_resets_drones_to_their_patrol_start() -> void:
	var actor: TethysDrone = _drones().actors[0]
	actor.set_physics_process(false)
	for tick: int in range(100): actor.advance_simulation(0.1)
	_drones().reset_session()
	assert_eq(actor.position,actor.hunt.profile.patrol_points[0])
	assert_eq(actor.hunt.phase,RiftStalkerState.Phase.QUIET)
