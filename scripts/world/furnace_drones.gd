class_name FurnaceDrones
extends Node
## FV-3: Tethys survey drones in the eastern plain, an avoid-only hazard (brief decision C). They hum on
## passive sonar, an active ping or a torpedo blast within hearing range draws them to investigate, a drone
## that sees the vessel warns and then pursues, and contact damages the hull. They cannot be destroyed, and
## no blast or stun affects them: HANDOFF forbids new combat until the combat test box has been played.
const PROFILES: Array[RiftStalkerProfile] = [preload("res://resources/creatures/tethys_drone_upper.tres"),preload("res://resources/creatures/tethys_drone_lower.tres")]
var scene: ShelfPrototype
## The profiles this set runs (HT-4 reuses the class for the trench with its own). Defaults to the vents drones.
var profiles: Array[RiftStalkerProfile] = PROFILES.duplicate()
## The first-sighting warning, per set.
var warning_id: String = "vents-drone-warning"
var actors: Array[TethysDrone] = []
var emitters: Array[AcousticEmitter] = []
var enabled: bool = false
var _clock: float = 0.0
var _next_hum: float = 0.0
var _epoch: int = 0
var _sequence: int = 0
var _warned: bool = false
func setup(game: ShelfPrototype,layout: Node2D,own_profiles: Array[RiftStalkerProfile] = [],id_prefix: String = "tethys-drone") -> void:
	scene = game
	if not own_profiles.is_empty(): profiles = own_profiles
	var bus: AcousticBus = scene.get_node("AcousticBus") as AcousticBus
	for index: int in range(profiles.size()):
		var base: AcousticCreature = preload("res://scenes/creatures/acoustic_creature.tscn").instantiate() as AcousticCreature
		base.set_script(preload("res://scripts/ai/tethys_drone.gd"))
		var actor: TethysDrone = base as TethysDrone
		actor.creature_id = StringName("%s-%d" % [id_prefix,index+1])
		actor.configuration = profiles[index]
		actor.position = profiles[index].patrol_points[0]
		layout.add_child(actor)
		actor.player = scene.submarine
		if actor.bind_bus(bus)!=OK: push_error("Tethys drone receiver registration failed")
		actor.phase_changed.connect(_phase)
		actor.contact_damage_applied.connect(func(_amount: float) -> void: scene.hud.show_threat_notice("! DRONE / HULL CONTACT"))
		actors.append(actor)
		var emitter: AcousticEmitter = AcousticEmitter.new()
		emitter.source_id = StringName("%s-%d/motor" % [id_prefix,index+1])
		emitter.profile = profiles[index].passive_emission
		layout.add_child(emitter)
		if emitter.bind_bus(bus)!=OK: push_error("Tethys drone passive registration failed")
		emitters.append(emitter)
	scene.submarine.simulation_enabled_changed.connect(_simulation)
	scene.saves.checkpoint_restored.connect(reset_session)
	set_enabled(false)
func set_enabled(value: bool) -> void:
	var changed: bool = enabled!=value
	enabled = value
	if changed: reset_session()
	_simulation(scene.submarine.is_physics_processing())
func _simulation(value: bool) -> void:
	for actor: TethysDrone in actors:
		actor.set_suspended(not enabled or not value)
		actor.visible = enabled
		# The weapon layer, as the Rift Stalker: torpedoes meet it, the vessel does not, and nothing damages it.
		actor.collision_layer = 8 if enabled else 0
func reset_session() -> void:
	_epoch += 1
	_sequence = 0
	_clock = 0.0
	_next_hum = 0.0
	for actor: TethysDrone in actors: actor.reset_session()
	_simulation(scene.submarine.is_physics_processing())
func _phase(phase: int) -> void:
	if phase in [RiftStalkerState.Phase.WARNING,RiftStalkerState.Phase.PURSUE]:
		scene.hud.show_threat_notice("! DRONE / "+RiftStalkerState.Phase.keys()[phase])
	if phase==RiftStalkerState.Phase.WARNING and not _warned:
		_warned = true
		scene.revision.ui.notifications.enqueue(warning_id,"Wick: A Tethys drone has our position. It cannot be damaged and will not give up quickly. Break line of sight and keep moving, and keep the sonar quiet near them.","Wick")
## The nearest drone's distance, for prompts and tests. INF when disabled.
func nearest_distance(at: Vector2) -> float:
	var best: float = INF
	if not enabled: return best
	for actor: TethysDrone in actors: best = minf(best,actor.global_position.distance_to(at))
	return best
func _physics_process(delta: float) -> void:
	if not enabled or scene==null or not scene.submarine.is_physics_processing(): return
	_clock += delta
	if _clock<_next_hum: return
	_next_hum = _clock+profiles[0].contact_interval
	_sequence += 1
	for index: int in range(actors.size()):
		emitters[index].global_position = actors[index].global_position
		emitters[index].emit_event(StringName("%s/%d/%d" % [emitters[index].source_id,_epoch,_sequence]),scene.submarine.passive._clock)
