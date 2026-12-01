class_name ReleaseSmoke
extends Node
## Runs in the actual exported application when explicitly requested.
## Limited to the playtest export: ordinary builds ignore the flag entirely.
func _ready() -> void:
	if not OS.has_feature("playtest") or not OS.get_cmdline_user_args().has("--release-smoke"): return
	call_deferred("_verify")
## assert() is stripped from release exports, so prove the Twilight sonar and discovery
## registrations exist in this exact binary: every echo, the sentinel and the net contact.
func _verify_registration(game: ShelfPrototype) -> bool:
	var bus: AcousticBus = game.get_node_or_null("AcousticBus") as AcousticBus
	var expedition: TwilightExpedition = game.journey.expedition if game.journey!=null else null
	if bus==null or expedition==null or expedition.echoes().is_empty(): return false
	if OS.get_cmdline_user_args().has("--break-registration-wiring"):
		expedition.echoes()[0].bind_bus(null)
	for echo: SonarRevealTarget in expedition.echoes():
		if echo.receiver.get_bus()!=bus or not game.submarine.sonar.is_listening_to(echo) or not game.discoveries.is_sonar_bound(echo):
			push_error("RELEASE_REGISTRATION_WIRING_FAIL echo "+String(echo.target_id))
			return false
	if expedition.sentinel==null or expedition.sentinel.receiver.get_bus()!=bus:
		push_error("RELEASE_REGISTRATION_WIRING_FAIL sentinel")
		return false
	if expedition.contact==null or expedition.contact.emitter.get_bus()!=bus:
		push_error("RELEASE_REGISTRATION_WIRING_FAIL net contact")
		return false
	print("RELEASE_REGISTRATION_WIRING_PASS")
	return true
func _verify() -> void:
	var game: ShelfPrototype = get_parent() as ShelfPrototype
	if not _verify_registration(game):
		get_tree().quit(1)
		return
	var view: TwilightVisibility = game.journey.visibility
	if view!=null and OS.get_cmdline_user_args().has("--break-visibility-wiring"):
		game.submarine.sonar.pulse_emitted.disconnect(view._ping)
	if view==null or view.material==null or view.contours.get_child_count()<game.journey.layout.bodies.size() or not game.submarine.sonar.pulse_emitted.is_connected(view._ping):
		push_error("RELEASE_VISIBILITY_WIRING_FAIL")
		get_tree().quit(1)
		return
	if not game.journey.habitat.ambient.get_child_count()>0:
		get_tree().quit(1)
		return
	game.journey.prepare({"phase":"twilight","commissioned":true})
	# Continue and refitting reapply upgrade profiles after regional preparation.
	game.upgrades.reapply()
	if OS.get_cmdline_user_args().has("--break-resource-wiring"):
		game.submarine.sonar.set_battery_cost(game.journey._shallow_ping_cost)
		game.torpedoes.set_battery_cost(game.journey._shallow_torpedo_cost)
	var costs: ActionCostProfile = ChapterJourney.ACTION_COSTS
	if game.submarine.sonar.battery_cost()!=costs.ping_battery or game.torpedoes.battery_cost()!=costs.torpedo_battery:
		push_error("RELEASE_RESOURCE_WIRING_FAIL")
		get_tree().quit(1)
		return
	game.submarine.global_position = TwilightShelfLayout.SPAWN
	(game.get_node("WorldRoot") as Node2D).show()
	game.submarine.set_simulation_enabled(true)
	var battery_before: float = game.submarine.resource_system.battery
	var emitted: Error = game.submarine.sonar.request_ping()
	if emitted!=OK or view.speeds[0]<=0:
		push_error("RELEASE_VISIBILITY_EMISSION_FAIL")
		get_tree().quit(1)
		return
	if not is_equal_approx(game.submarine.resource_system.battery,battery_before-costs.ping_battery):
		push_error("RELEASE_RESOURCE_WIRING_FAIL ping debit")
		get_tree().quit(1)
		return
	var fired: Error = game.torpedoes.request_fire()
	if fired!=OK or not is_equal_approx(game.submarine.resource_system.battery,battery_before-costs.ping_battery-costs.torpedo_battery):
		push_error("RELEASE_RESOURCE_WIRING_FAIL torpedo debit")
		get_tree().quit(1)
		return
	print("RELEASE_RESOURCE_WIRING_PASS")
	game.submarine.sonar.advance(0.25)
	view._process(0)
	if view.pings[0].z<0.24 or not view.veil.visible:
		push_error("RELEASE_VISIBILITY_CLOCK_FAIL")
		get_tree().quit(1)
		return
	print("RELEASE_VISIBILITY_WIRING_PASS")
	if not _verify_tunnels(game):
		get_tree().quit(1)
		return
	if not await _verify_stalker(game):
		get_tree().quit(1)
		return
	await _verify_depth_gate(game)

func _verify_depth_gate(game: ShelfPrototype) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var rank_before: int = game.revision.campaign.ranks.hull
	for rank: int in range(4):
		game.revision.campaign.ranks.hull = rank
		game.upgrades.reapply()
		if args.has("--break-depth-rating-wiring"): game.submarine.damage_system.set_maximum_depth_m(300)
		var expected: float = game.revision.tree.hull_ratings[rank]+ChapterJourney.PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0]
		if game.submarine.damage_system.get_maximum_depth_m()!=expected:
			push_error("RELEASE_DEPTH_RATING_WIRING_FAIL")
			get_tree().quit(1)
			return
	game.revision.campaign.ranks.hull = rank_before
	game.upgrades.reapply()
	var gate: DepthGateProfile = TwilightShelfLayout.DEPTH_GATE
	if args.has("--break-depth-section-wiring"): game.journey.layout.set_enabled(false)
	var registered: bool = game.submarine.scanner._known(&"twilight-deep-crust") and game.journey.layout.visible and Rect2(game.region.camera_bounds).has_point(gate.lower_left)
	for rock: GrayboxRock in game.journey.layout.bodies:
		registered = registered and rock.collision_layer==1
	if not registered:
		push_error("RELEASE_DEPTH_SECTION_WIRING_FAIL")
		get_tree().quit(1)
		return
	if not await _verify_oxygen_recovery(game):
		get_tree().quit(1)
		return
	# Hull destruction uses the same Halcyon recovery (supersedes the BTA-059 respawn).
	var flow: VesselRecoveryFlow = game.journey.recovery
	if args.has("--break-failure-wiring"): game.submarine.hull_system.vessel_destroyed.disconnect(flow._destroyed)
	if not game.submarine.hull_system.vessel_destroyed.is_connected(flow._destroyed):
		push_error("RELEASE_FAILURE_WIRING_FAIL")
		get_tree().quit(1)
		return
	game.submarine.hull_system.apply_damage(game.submarine.hull_system.hull,&"pressure")
	await get_tree().process_frame
	await get_tree().process_frame
	if not flow.pending or not flow.panel.visible or game.submarine.is_physics_processing():
		push_error("RELEASE_FAILURE_WIRING_FAIL presentation")
		get_tree().quit(1)
		return
	if not flow.committed or game.submarine.hull_system.hull!=game.submarine.hull_system.max_hull or not game.journey.at_station():
		push_error("RELEASE_FAILURE_WIRING_FAIL recovery save_status="+game.saves.status)
		get_tree().quit(1)
		return
	print("RELEASE_DEPTH_GATE_PASS")
	flow.acknowledge()
	if not await _verify_caves(game):
		get_tree().quit(1)
		return
	_arm_scene_change_hazards(game)
	var proof: CombatBoxReleaseProof = CombatBoxReleaseProof.new()
	get_tree().root.add_child(proof)
	proof.start(game)

func _verify_stalker(game: ShelfPrototype) -> bool:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var hunt: TwilightHunt = game.journey.hunt
	if hunt==null or hunt.actors.size()!=1:
		push_error("RELEASE_STALKER_REGISTRATION_WIRING_FAIL actor")
		return false
	var actor: RiftStalker = hunt.actors[0]
	var bus: AcousticBus = game.get_node("AcousticBus") as AcousticBus
	if args.has("--break-stalker-registration-wiring"): actor.bind_bus(null)
	if actor.receiver.get_bus()!=bus or not hunt.enabled or actor.damageable or actor.collision_layer!=8:
		push_error("RELEASE_STALKER_REGISTRATION_WIRING_FAIL")
		return false
	for node: Node in actor.get_children():
		if node is BlastReceiver:
			push_error("RELEASE_STALKER_REGISTRATION_WIRING_FAIL damage receiver")
			return false
	if args.has("--break-stalker-passive-wiring"): hunt.passive.bind_bus(null)
	game.submarine.global_position = actor.global_position+Vector2(hunt.PROFILE.sense_radius*0.5,0)
	game.submarine.passive.reset_session()
	hunt._next_contact = 0
	hunt._physics_process(0.01)
	var heard: bool = false
	for contact: Dictionary in game.submarine.passive.contacts_snapshot():
		if contact.source_id==hunt.passive.source_id and contact.classification==&"marine_life": heard = true
	if hunt.passive.get_bus()!=bus or not heard:
		push_error("RELEASE_STALKER_PASSIVE_WIRING_FAIL")
		return false
	actor.set_physics_process(false)
	actor.hunt.reset_session()
	if args.has("--break-stalker-hearing-wiring"): actor.receiver.profile.accepted_event_types = [&"ambient"]
	game.submarine.sonar.reset_session()
	var ping: Error = game.submarine.sonar.request_ping()
	actor.hunt.advance(0.01,actor.position)
	if ping!=OK or actor.hunt.phase!=RiftStalkerState.Phase.INVESTIGATE:
		push_error("RELEASE_STALKER_HEARING_WIRING_FAIL ping")
		return false
	actor.hunt.reset_session()
	var far: TorpedoProjectile = TorpedoProjectile.new()
	far.event_id = &"release/stalker-far"
	game.get_node("WorldRoot/WorldEffects").add_child(far)
	game.torpedoes._impact(far,actor.global_position+Vector2(hunt.PROFILE.scare_radius*1.5,0))
	actor.hunt.advance(0.01,actor.position)
	if actor.hunt.phase!=RiftStalkerState.Phase.INVESTIGATE:
		push_error("RELEASE_STALKER_HEARING_WIRING_FAIL explosion")
		return false
	actor.hunt.reset_session()
	if args.has("--break-stalker-scare-wiring"): game.torpedoes.detonated.disconnect(hunt._blast)
	# Prove the real projectile reaches the invulnerable weapon-contact collider.
	game.submarine.global_position = actor.global_position-Vector2(hunt.PROFILE.scare_radius*0.8,0)
	await get_tree().physics_frame
	game.torpedoes._cooldown = 0
	var fired: Error = game.torpedoes.request_fire()
	if fired!=OK:
		push_error("RELEASE_STALKER_SCARE_WIRING_FAIL launch")
		return false
	var near: TorpedoProjectile = game.torpedoes._projectiles.back()
	for tick: int in range(240):
		near.advance(1.0/120.0)
		if near.exploded: break
	if not near.exploded or actor.hunt.phase!=RiftStalkerState.Phase.STUN or actor._destroyed:
		push_error("RELEASE_STALKER_SCARE_WIRING_FAIL")
		return false
	print("RELEASE_STALKER_WIRING_PASS")
	game.submarine.global_position = TwilightShelfLayout.SPAWN
	return true

func _verify_tunnels(game: ShelfPrototype) -> bool:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var layout: TwilightShelfLayout = game.journey.layout
	var tunnels: TwilightTunnels = game.journey.tunnels
	if args.has("--break-tunnel-geometry-wiring") and not layout.tunnel_bodies.is_empty(): layout.tunnel_bodies[0].collision_layer = 0
	var expected: int = 0
	for profile: TunnelProfile in TwilightTunnelCatalog.DATA.systems: expected += profile.rock_polygons().size()
	if expected==0 or layout.tunnel_bodies.size()!=expected:
		push_error("RELEASE_TUNNEL_GEOMETRY_WIRING_FAIL count")
		return false
	for body: GrayboxRock in layout.tunnel_bodies:
		var covered: bool = false
		for child: Node in game.journey.visibility.contours.get_children():
			if child is Line2D and (child as Line2D).points==body.outline: covered = true
		if body.collision_layer!=1 or not covered or body.find_children("*","CollisionPolygon2D",true,false).is_empty():
			push_error("RELEASE_TUNNEL_GEOMETRY_WIRING_FAIL collision/visibility")
			return false
	if args.has("--break-tunnel-gates-wiring") and not tunnels.gates.is_empty(): game.excavation._rocks.erase(tunnels.gates[0].rock_id)
	if args.has("--break-tunnel-vents-wiring") and not tunnels.vents.is_empty():
		var removed: ThermalVent = tunnels.vents.pop_back()
		removed.enabled = false
	for profile: TunnelProfile in TwilightTunnelCatalog.DATA.systems:
		var rock: DestructibleRock = game.excavation._rocks.get(profile.gate_id) as DestructibleRock
		if rock==null or rock not in tunnels.gates or rock.collision_layer!=1 or rock.get_parent()!=tunnels:
			push_error("RELEASE_TUNNEL_GATES_WIRING_FAIL "+profile.gate_id)
			return false
		var covered: bool = false
		for child: Node in game.journey.visibility.contours.get_children():
			if child is Line2D and (child as Line2D).points==rock.original: covered = true
		if not covered or not game.excavation.geometry_changed.is_connected(game.journey.visibility.rebuild_contours):
			push_error("RELEASE_TUNNEL_GEOMETRY_WIRING_FAIL gate outlines")
			return false
		if profile.vent_id.is_empty(): continue
		var found: bool = false
		for vent: ThermalVent in tunnels.vents:
			if vent.stable_id==profile.vent_id and vent.enabled and vent._solid!=null and vent._solid.collision_layer==1 and vent.damage_applied.is_connected(game.hud.show_thermal_damage): found = true
		if not found or not tunnels.is_physics_processing():
			push_error("RELEASE_TUNNEL_VENTS_WIRING_FAIL "+String(profile.vent_id))
			return false
	print("RELEASE_TUNNEL_GEOMETRY_WIRING_PASS")
	print("RELEASE_TUNNEL_GATES_WIRING_PASS")
	print("RELEASE_TUNNEL_VENTS_WIRING_PASS")
	return true

## Oxygen exhaustion in this exact binary: a real physics step at zero oxygen starts the
## life-support countdown and shows the border, expiry recovers the vessel at Halcyon with
## a full restock, and the recovery card shows the approved text.
func _verify_oxygen_recovery(game: ShelfPrototype) -> bool:
	var flow: VesselRecoveryFlow = game.journey.recovery if game.journey!=null else null
	if flow==null or flow.countdown==null or flow.warning==null:
		push_error("RELEASE_OXYGEN_WIRING_FAIL flow")
		return false
	if OS.get_cmdline_user_args().has("--break-oxygen-wiring"): flow.set_physics_process(false)
	var vessel: SubmarineController = game.submarine
	vessel.set_simulation_enabled(false)
	# Recovery writes a real refit checkpoint, which the schema accepts only for a genuinely
	# commissioned deployment. Commission Twilight through the real chapter path first.
	if not _commission_twilight(game):
		push_error("RELEASE_OXYGEN_WIRING_FAIL commissioning save_status="+game.saves.status)
		return false
	vessel.set_simulation_enabled(false)
	vessel.global_position = TwilightShelfLayout.SPAWN
	vessel.velocity = Vector2.ZERO
	var restored: Error = vessel.resource_system.restore_snapshot(vessel.resource_system.battery,0.0)
	if restored!=OK:
		push_error("RELEASE_OXYGEN_WIRING_FAIL setup")
		return false
	vessel.set_simulation_enabled(true)
	for frame: int in range(2): await get_tree().physics_frame
	if not flow.countdown.running or not flow.warning.visible or not flow.warning.label.text.begins_with("OXYGEN DEPLETED, LIFE SUPPORT") or flow.alarms_requested<1:
		push_error("RELEASE_OXYGEN_WIRING_FAIL countdown")
		return false
	if not vessel.is_physics_processing() or flow.pending:
		push_error("RELEASE_OXYGEN_WIRING_FAIL premature recovery")
		return false
	# Expire through the real countdown signal. Recovery presents synchronously.
	flow.countdown.advance(flow.countdown.remaining,0.0)
	if not flow.pending or not flow.panel.visible or flow.body.text!=VesselRecoveryFlow.OXYGEN_TEXT or vessel.is_physics_processing():
		push_error("RELEASE_OXYGEN_WIRING_FAIL presentation pending=%s committed=%s save_status=%s" % [flow.pending,flow.committed,game.saves.status])
		return false
	if not flow.committed or vessel.resource_system.oxygen!=vessel.resource_system.max_oxygen or vessel.hull_system.hull!=vessel.hull_system.max_hull or game.torpedoes.ammunition!=TorpedoLauncher.CAPACITY or not game.journey.at_station():
		push_error("RELEASE_OXYGEN_WIRING_FAIL recovery save_status="+game.saves.status)
		return false
	flow.acknowledge()
	if flow.pending:
		push_error("RELEASE_OXYGEN_WIRING_FAIL acknowledge")
		return false
	print("RELEASE_OXYGEN_WIRING_PASS")
	# Back to the shelf for the hull-failure check that follows.
	game.revision.ui.dock_page.hide()
	game.station.end_interaction()
	game.station_menu.hide()
	game.journey.prepare({"phase":"twilight","commissioned":true})
	vessel.global_position = TwilightShelfLayout.SPAWN
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(true)
	return true

## The same commissioning path the integration tests use: buoy evidence, the off-screen
## Sunlit return and the real Twilight transfer. Returns false if any step is refused.
func _commission_twilight(game: ShelfPrototype) -> bool:
	game.journey.prepare(ExpeditionJourneyState.fresh())
	game.chapter.start()
	game.chapter.launch()
	game.submarine.set_simulation_enabled(false)
	game.submarine.global_position = SunlitSurveyData.BUOY
	game.submarine.velocity = Vector2.ZERO
	game.submarine.hull_system.restore_snapshot(game.submarine.hull_system.max_hull)
	var pools: SubmarineResourceSystem = game.submarine.resource_system
	if pools.restore_snapshot(pools.max_battery,pools.max_oxygen)!=OK: return false
	if game.story.apply_choice(LightBloomEncounter.COLLECT)!=OK: return false
	game.bloom.reset_session()
	if game.discoveries.discover(SunlitShallowsData.POI,&"smoke/buoy")!=OK: return false
	var records: Array[StringName] = game.research.completed_ids()
	records.append(SunlitShallowsData.BUOY)
	if game.saves.commit_research_checkpoint(records)!=OK: return false
	game.research.restore_completed(records)
	game.missions.reconcile()
	if game.saves.finish_sunlit_return()!=OK: return false
	if game.saves.transfer_chapter("twilight",true)!=OK: return false
	game.revision.ui.title_page.hide()
	game.revision.ui.radio_page.hide()
	game.route_layer.hide()
	return game.journey.active()

## DC-1: the Drowned Caves foundation in this exact binary. Claims the Twilight debrief through
## the real evidence, choice, tether and claim path, descends through the real journey call, then
## checks the phase, region, pressure rating, geometry and anchor return. assert() is stripped
## from exports, so every check is a plain statement and a push_error.
func _verify_caves(game: ShelfPrototype) -> bool:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var vessel: SubmarineController = game.submarine
	vessel.set_simulation_enabled(false)
	if game.saves.transfer_chapter("twilight",false)!=OK or not game.journey.active():
		push_error("RELEASE_CAVES_WIRING_FAIL twilight resume save_status="+game.saves.status)
		return false
	for id: StringName in [&"twilight-severed-cable",&"twilight-mara-log-one",&"twilight-whaler-marking",&"twilight-net-survey"]:
		vessel.global_position = game.research.definition(id).position-Vector2(90,0)
		vessel.velocity = Vector2.ZERO
		vessel.set_simulation_enabled(true)
		await get_tree().physics_frame
		var requested: Error = vessel.scanner.request_scan(id)
		var advanced: Error = vessel.scanner.advance(5.0)
		vessel.set_simulation_enabled(false)
		if requested!=OK or advanced!=OK or not game.research.is_completed(id):
			push_error("RELEASE_CAVES_WIRING_FAIL evidence "+String(id))
			return false
	vessel.global_position = TwilightShelfData.NET-Vector2(90,0)
	if game.story.apply_choice(TwilightShelfData.RELEASE)!=OK:
		push_error("RELEASE_CAVES_WIRING_FAIL sentinel choice")
		return false
	game.revision.ui.radio_page.hide()
	vessel.global_position = TwilightShelfLayout.SPAWN
	if game.saves.transfer_chapter("refit",true)!=OK or game.missions.claim(TwilightShelfData.MISSION)!=OK or not game.journey.caves_unlocked():
		push_error("RELEASE_CAVES_WIRING_FAIL debrief claim save_status="+game.saves.status)
		return false
	# Not set here: the descent must be on by default in this exact export (DC-6).
	if not game.journey.caves_entry_available():
		push_error("RELEASE_CAVES_WIRING_FAIL entry offer")
		return false
	await game.journey.descend_caves()
	if args.has("--break-caves-wiring"): game.journey.caves_layout.set_enabled(false)
	var expected_rating: float = game.revision.tree.hull_ratings[int(game.revision.campaign.ranks.hull)]+ChapterJourney.CAVES_PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0]
	var solid: bool = game.journey.caves_layout.visible and not game.journey.caves_layout.bodies.is_empty()
	for rock: GrayboxRock in game.journey.caves_layout.bodies:
		solid = solid and rock.collision_layer==1
	var sealed: Vector2 = Vector2(float(DrownedCavesLayout.CAMERA.end.x)-50.0,DrownedCavesLayout.PASSAGE_END.y)
	var open: bool = game.saves.position_clear(DrownedCavesLayout.SPAWN,0.0) and game.saves.position_clear(DrownedCavesLayout.PASSAGE_END,0.0) and not game.saves.position_clear(sealed,0.0)
	if not game.journey.caves() or game.journey.active() or vessel.damage_system.get_maximum_depth_m()!=expected_rating or not solid or not open:
		push_error("RELEASE_CAVES_WIRING_FAIL region caves=%s rating=%s solid=%s open=%s" % [game.journey.caves(),vessel.damage_system.get_maximum_depth_m(),solid,open])
		return false
	if not _verify_caves_gate(game):
		return false
	if not _verify_caves_guide(game):
		return false
	if not await _verify_caves_site(game):
		return false
	if not _verify_caves_shrine(game):
		return false
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	if not stored is Dictionary or stored.get("region_id")!=ExpeditionJourneyState.CAVES:
		push_error("RELEASE_CAVES_WIRING_FAIL checkpoint region")
		return false
	vessel.global_position = DrownedCavesLayout.SPAWN
	vessel.set_simulation_enabled(false)
	if args.has("--break-caves-debrief-wiring"): game.journey.caves_debrief_enabled = false
	await game.journey.return_to_station()
	if not game.journey.at_station() or game.journey.caves():
		push_error("RELEASE_CAVES_WIRING_FAIL anchor return save_status="+game.saves.status)
		return false
	if not _verify_caves_debrief(game):
		return false
	if not await _verify_vents(game):
		return false
	if not await _verify_plain(game):
		return false
	if not await _verify_gardens(game):
		return false
	if not await _verify_trench(game):
		return false
	# Leave Halcyon exactly as the oxygen check does, so the scene change that follows
	# does not free a scene with an open dock interaction.
	game.revision.ui.dock_page.hide()
	game.station.end_interaction()
	game.station_menu.hide()
	print("RELEASE_CAVES_WIRING_PASS")
	return true

## DC-2 in this exact binary: the flooded squeeze's gate is registered with the real excavation
## system and solid in the caves, real blasts cut it and the cuts are a valid saved journal, and the
## caves run on their own oxygen rate. Plain statements only: assert() is stripped from exports.
func _verify_caves_gate(game: ShelfPrototype) -> bool:
	var profile: TunnelProfile = DrownedCavesLayout.TUNNELS.systems[0] as TunnelProfile
	if OS.get_cmdline_user_args().has("--break-caves-gate-wiring"): game.excavation._rocks.erase(profile.gate_id)
	var rock: DestructibleRock = game.excavation._rocks.get(profile.gate_id) as DestructibleRock
	if rock==null or rock not in game.journey.caves_tunnels.gates or rock.collision_layer!=1 or rock.get_parent()!=game.journey.caves_tunnels or not game.journey.caves_tunnels.enabled:
		push_error("RELEASE_CAVES_GATE_WIRING_FAIL gate")
		return false
	var pools: SubmarineResourceSystem = game.submarine.resource_system
	if pools.configuration!=ChapterJourney.CAVES_RESOURCES or not is_equal_approx(pools.configuration.oxygen_drain_per_second,0.3):
		push_error("RELEASE_CAVES_GATE_WIRING_FAIL oxygen")
		return false
	var before: Array[Dictionary] = game.excavation.snapshot()
	var centre: Vector2 = profile.world_gate().get_center()
	var carved: int = game.excavation.excavate(centre,game.torpedoes._rules.radius)
	var cuts: Array[Dictionary] = game.excavation.snapshot()
	var valid: bool = ExcavationState.valid(cuts) and cuts.size()==before.size()+1 and cuts[-1].rock==profile.gate_id
	var restored: Error = game.excavation.restore(before)
	if carved!=1 or not valid or restored!=OK or game.excavation.snapshot().size()!=before.size():
		push_error("RELEASE_CAVES_GATE_WIRING_FAIL cut carved=%d valid=%s restored=%s" % [carved,valid,error_string(restored)])
		return false
	print("RELEASE_CAVES_GATE_WIRING_PASS")
	return true

## DC-3 in this exact binary: a released, living sentinel lights the long route and the arrival text says
## so. The smoke released the sentinel above, so the guide must be on, in the caves, with every light of
## the authored trail. Plain statements only: assert() is stripped from exports.
func _verify_caves_guide(game: ShelfPrototype) -> bool:
	if OS.get_cmdline_user_args().has("--break-caves-guide-wiring"): game.journey.caves_guide.set_enabled(false)
	var guide: DrownedCavesGuide = game.journey.caves_guide
	var expected: PackedVector2Array = DrownedCavesGuide.waypoints()
	var text: String = String(game.revision.ui.notifications.texts.get("caves-sentinel",""))
	if not DrownedCavesGuide.available(game.story) or guide==null or not guide.visible or expected.size()<6 or guide.lights()!=expected or guide.get_parent()!=game.journey.caves_layout:
		push_error("RELEASE_CAVES_GUIDE_WIRING_FAIL guide visible=%s lights=%d" % [guide!=null and guide.visible,expected.size()])
		return false
	if text!=String(DrownedCavesGuide.TEXT[&"guide"]):
		push_error("RELEASE_CAVES_GUIDE_WIRING_FAIL arrival text")
		return false
	for light: Vector2 in expected:
		if not game.saves.position_clear(light,0.0):
			push_error("RELEASE_CAVES_GUIDE_WIRING_FAIL light in rock "+str(light))
			return false
	print("RELEASE_CAVES_GUIDE_WIRING_PASS")
	return true

## DC-4 in this exact binary: the first-contact records are in the research catalog and the save validator's
## allowed list, their scan targets exist and are live in the caves, and a real scan of the required record
## completes, delivers its authored text and commits a checkpoint the schema accepts. Plain statements only.
func _verify_caves_site(game: ShelfPrototype) -> bool:
	if OS.get_cmdline_user_args().has("--break-caves-site-wiring"): game.journey.caves_site.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	var ids: Array[StringName] = DrownedCavesData.ids()
	if ids.size()!=4:
		push_error("RELEASE_CAVES_SITE_WIRING_FAIL records")
		return false
	for id: StringName in ids:
		var target: ScientificScanTarget = game.region.get_node_or_null(String(id)) as ScientificScanTarget
		if game.research.definition(id)==null or target==null or not target.scan_enabled or not game.journey.caves_site.enabled:
			push_error("RELEASE_CAVES_SITE_WIRING_FAIL target "+String(id))
			return false
	var required: StringName = DrownedCavesData.REQUIRED
	vessel.global_position = DrownedCavesData.record(required).at-Vector2(90,0)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(true)
	await get_tree().physics_frame
	var requested: Error = vessel.scanner.request_scan(required)
	var advanced: Error = vessel.scanner.advance(5.0)
	vessel.set_simulation_enabled(false)
	var text: String = String(game.revision.ui.notifications.texts.get(String(required),""))
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var saved: bool = stored is Dictionary and String(required) in stored.progress.research
	if requested!=OK or advanced!=OK or not game.research.is_completed(required) or text!=String(DrownedCavesData.record(required).text) or not saved or decoded!=OK:
		push_error("RELEASE_CAVES_SITE_WIRING_FAIL scan requested=%s completed=%s text=%s saved=%s decoded=%s" % [error_string(requested),game.research.is_completed(required),text==String(DrownedCavesData.record(required).text),saved,error_string(decoded)])
		return false
	print("RELEASE_CAVES_SITE_WIRING_PASS")
	return true

## DC-5 in this exact binary: the shrine is live in the caves, the two choices are in the story catalog,
## and taking the crystal through the real page buttons scores its resonance, commits a checkpoint the
## schema accepts and adds the authored calibration to the sonar range. Plain statements only.
func _verify_caves_shrine(game: ShelfPrototype) -> bool:
	if OS.get_cmdline_user_args().has("--break-caves-shrine-wiring"): game.journey.caves_shrine.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	var shrine: DrownedCavesShrine = game.journey.caves_shrine
	var take: ChoiceData = game.story.definition(DrownedCavesData.CRYSTAL_TAKE)
	if take==null or game.story.definition(DrownedCavesData.CRYSTAL_LEAVE)==null or not DrownedCavesData.CALIBRATION.is_valid():
		push_error("RELEASE_CAVES_SHRINE_WIRING_FAIL catalog")
		return false
	vessel.global_position = DrownedCavesData.shrine_at()+Vector2(-100,0)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(false)
	var before_sonar: float = vessel.sonar.maximum_radius()
	var before_resonance: int = game.story.resonance()
	var ui: Node = game.revision.ui
	if not shrine.interact() or ui.find_child("TakeCrystal",true,false)==null:
		push_error("RELEASE_CAVES_SHRINE_WIRING_FAIL interact")
		return false
	(ui.find_child("TakeCrystal",true,false) as Button).pressed.emit()
	if ui.find_child("ConfirmTake",true,false)==null:
		push_error("RELEASE_CAVES_SHRINE_WIRING_FAIL confirm")
		return false
	(ui.find_child("ConfirmTake",true,false) as Button).pressed.emit()
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var saved: bool = stored is Dictionary and String(DrownedCavesData.CRYSTAL_TAKE) in stored.story.decisions
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var expected_sonar: float = before_sonar+DrownedCavesData.CALIBRATION.sonar_range_bonus
	if not game.story.has_decision(DrownedCavesData.CRYSTAL_TAKE) or game.story.resonance()!=before_resonance+take.resonance_delta or not is_equal_approx(vessel.sonar.maximum_radius(),expected_sonar) or not saved or decoded!=OK or not shrine.taken():
		push_error("RELEASE_CAVES_SHRINE_WIRING_FAIL take decision=%s resonance=%d sonar=%s saved=%s decoded=%s" % [game.story.has_decision(DrownedCavesData.CRYSTAL_TAKE),game.story.resonance(),vessel.sonar.maximum_radius(),saved,error_string(decoded)])
		return false
	var done: Button = ui.find_child("ReturnFromShrine",true,false) as Button
	if done!=null: done.pressed.emit()
	vessel.set_simulation_enabled(false)
	print("RELEASE_CAVES_SHRINE_WIRING_PASS")
	return true

## DC-6 in this exact binary: back at Halcyon, with Mara's required log recorded, the dock offers the caves
## debrief through its real button, the page shows the derived text with the Zone 4 teaser, and showing it
## changes no saved file. The smoke took the crystal, so the text must name the calibration. Plain statements only.
func _verify_caves_debrief(game: ShelfPrototype) -> bool:
	var ui: Node = game.revision.ui
	var button: Button = ui.find_child("CavesDebrief",true,false) as Button
	if button==null or not game.journey.caves_debrief_available() or ui.find_child("ChapterDebrief",true,false)!=null:
		push_error("RELEASE_CAVES_DEBRIEF_WIRING_FAIL dock button")
		return false
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	button.pressed.emit()
	var shown: PackedStringArray = []
	for node: Node in game.revision.ui.radio_page.find_children("*","Label",true,false): shown.append((node as Label).text)
	var text: String = game.journey.caves_debrief_text()
	var page: String = "\n".join(shown)
	var calibration: String = "%.0f units farther" % DrownedCavesData.CALIBRATION.sonar_range_bonus
	if not text.contains("to the Furnace Vents below the caves") or not text.contains(calibration) or ui.find_child("CavesDebriefBack",true,false)==null or not page.contains(text.substr(0,40)):
		push_error("RELEASE_CAVES_DEBRIEF_WIRING_FAIL page")
		return false
	(ui.find_child("CavesDebriefBack",true,false) as Button).pressed.emit()
	if FileAccess.get_file_as_string(game.saves.store.path)!=before:
		push_error("RELEASE_CAVES_DEBRIEF_WIRING_FAIL wrote a checkpoint")
		return false
	print("RELEASE_CAVES_DEBRIEF_WIRING_PASS")
	return true


## FV-1 in this exact binary: with Mara's required cave log recorded, the vents descent is hidden in a
## launch only when the facilitator flag turns it off, offered by default (FV-6), and the real descent commits a vents checkpoint
## the schema accepts, with the 4,000 m pressure fit, solid geometry and a working anchor return.
## Plain statements only: assert() is stripped from exports.
func _verify_vents(game: ShelfPrototype) -> bool:
	var journey: ChapterJourney = game.journey
	var ui: Node = game.revision.ui
	# Not set here: the descent must be on by default in this exact export (FV-6).
	game.revision.ui.show_dock()
	if not journey.vents_entry_available() or not journey.vents_unlocked() or ui.find_child("VentsDescent",true,false)==null:
		push_error("RELEASE_VENTS_WIRING_FAIL entry offer")
		return false
	journey.vents_entry_enabled = false
	game.revision.ui.show_dock()
	# The rebuilt dock frees its old buttons at the end of the frame.
	await get_tree().process_frame
	var hidden: bool = ui.find_child("VentsDescent",true,false)==null
	journey.vents_entry_enabled = true
	if not hidden:
		push_error("RELEASE_VENTS_WIRING_FAIL the facilitator flag does not hide the descent")
		return false
	await journey.descend_vents()
	if OS.get_cmdline_user_args().has("--break-vents-wiring"): journey.vents_layout.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	var expected_rating: float = game.revision.tree.hull_ratings[int(game.revision.campaign.ranks.hull)]+ChapterJourney.VENTS_PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0]
	var solid: bool = journey.vents_layout.visible and not journey.vents_layout.bodies.is_empty()
	for rock: GrayboxRock in journey.vents_layout.bodies:
		solid = solid and rock.collision_layer==1
	var sealed: Vector2 = Vector2(float(FurnaceVentsLayout.CAMERA.end.x)-50.0,FurnaceVentsLayout.FAR_PLAIN.y)
	var open: bool = game.saves.position_clear(FurnaceVentsLayout.SPAWN,0.0) and game.saves.position_clear(FurnaceVentsLayout.FAR_PLAIN,0.0) and not game.saves.position_clear(sealed,0.0)
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var region: bool = stored is Dictionary and stored.get("region_id")==ExpeditionJourneyState.VENTS
	if not journey.vents() or journey.caves() or vessel.damage_system.get_maximum_depth_m()!=expected_rating or not solid or not open or not region or decoded!=OK:
		push_error("RELEASE_VENTS_WIRING_FAIL region vents=%s rating=%s solid=%s open=%s saved=%s decoded=%s" % [journey.vents(),vessel.damage_system.get_maximum_depth_m(),solid,open,region,error_string(decoded)])
		return false
	if not _verify_vents_heat(game):
		return false
	if not _verify_vents_drones(game):
		return false
	if not await _verify_vents_site(game):
		return false
	if not _verify_vents_drill(game):
		return false
	vessel.global_position = FurnaceVentsLayout.SPAWN
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(false)
	await journey.return_to_station()
	if not journey.at_station() or journey.vents() or journey.vents_layout.visible or journey.vents_field.enabled or journey.vents_drones.enabled:
		push_error("RELEASE_VENTS_WIRING_FAIL anchor return save_status="+game.saves.status)
		return false
	if not await _verify_vents_debrief(game):
		return false
	print("RELEASE_VENTS_WIRING_PASS")
	return true


## FV-2 in this exact binary: the heat curtain's vents are live and in step in the vents, an eruption
## makes the gap unsafe and damages the hull with a thermal cause, the cool bypass is never exposed, and
## the vents run on their own rates. Plain statements only: assert() is stripped from exports.
func _verify_vents_heat(game: ShelfPrototype) -> bool:
	var field: FurnaceVentsField = game.journey.vents_field
	if OS.get_cmdline_user_args().has("--break-vents-heat-wiring"): field.set_enabled(false)
	var pools: SubmarineResourceSystem = game.submarine.resource_system
	if not field.enabled or field.vents.size()!=FurnaceVentsLayout.CURTAIN_VENTS.size() or pools.configuration!=ChapterJourney.VENTS_RESOURCES:
		push_error("RELEASE_VENTS_HEAT_WIRING_FAIL field enabled=%s vents=%d rates=%s" % [field.enabled,field.vents.size(),pools.configuration==ChapterJourney.VENTS_RESOURCES])
		return false
	var vessel: SubmarineController = game.submarine
	var gap: Vector2 = Vector2(48300,10200)
	vessel.global_position = gap
	vessel.velocity = Vector2.ZERO
	for step: int in range(200):
		if field.vents[0].model.phase()==ThermalVentState.Phase.ERUPTING: break
		for vent: ThermalVent in field.vents: vent.model.advance(0.1,false)
	var in_step: bool = true
	for vent: ThermalVent in field.vents: in_step = in_step and vent.model.phase()==ThermalVentState.Phase.ERUPTING
	var hull: float = vessel.hull_system.hull
	vessel.set_simulation_enabled(true)
	field.vents[0].advance(1.0)
	vessel.set_simulation_enabled(false)
	var cool: bool = true
	for at: Vector2 in FurnaceVentsLayout.cool_route():
		for vent: ThermalVent in field.vents: cool = cool and not vent.exposes(at)
	var damaged: bool = vessel.hull_system.hull<hull and String(vessel.hull_system.last_damage_source).begins_with("thermal/")
	if not in_step or not game.journey.unsafe_at(gap) or not damaged or not cool:
		push_error("RELEASE_VENTS_HEAT_WIRING_FAIL curtain in_step=%s unsafe=%s damaged=%s cool=%s" % [in_step,game.journey.unsafe_at(gap),damaged,cool])
		return false
	vessel.hull_system.restore_snapshot(vessel.hull_system.max_hull)
	field.reset_session()
	print("RELEASE_VENTS_HEAT_WIRING_PASS")
	return true


## FV-3 in this exact binary: both drones are live in the vents with their receivers on the bus, a ping
## draws one to investigate, pursuit contact damages the hull with the drone's own cause, and a drone has
## no damage receiver. Plain statements only: assert() is stripped from exports.
func _verify_vents_drones(game: ShelfPrototype) -> bool:
	var drones: FurnaceDrones = game.journey.vents_drones
	if OS.get_cmdline_user_args().has("--break-vents-drones-wiring"): drones.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	vessel.set_simulation_enabled(true)
	var live: bool = drones.enabled and drones.actors.size()==FurnaceDrones.PROFILES.size()
	for actor: TethysDrone in drones.actors:
		live = live and actor.visible and actor.receiver.enabled and actor.receiver.get_bus()==game.get_node("AcousticBus")
		for node: Node in actor.get_children(): live = live and not node is BlastReceiver
	if not live:
		vessel.set_simulation_enabled(false)
		push_error("RELEASE_VENTS_DRONES_WIRING_FAIL live enabled=%s actors=%d" % [drones.enabled,drones.actors.size()])
		return false
	# The simulation stays on: a suspended drone never builds its navigation, and contact needs a clear line.
	var actor: TethysDrone = drones.actors[0]
	actor.set_physics_process(false)
	var stepped: Error = actor.advance_simulation(0)
	var ping: AcousticEvent = AcousticEvent.create(&"release/vents-ping",&"neris-01/sonar",&"active_sonar",&"scientific",actor.global_position,1,1600,0)
	var offered: Error = actor.hunt.offer(ping,1,0,actor.position)
	actor.hunt.sense(actor.position,true,true)
	actor.hunt.advance(0.01,actor.position)
	actor.hunt.advance(actor.hunt.profile.warning_seconds,actor.position)
	vessel.global_position = actor.global_position
	var hull: float = vessel.hull_system.hull
	actor._after_step(0.01)
	var cause: bool = vessel.hull_system.hull<hull and vessel.hull_system.last_damage_source==&"tethys-drone/contact"
	actor.set_physics_process(true)
	vessel.set_simulation_enabled(false)
	if stepped!=OK or offered!=OK or actor.hunt.phase!=RiftStalkerState.Phase.PURSUE or not cause:
		push_error("RELEASE_VENTS_DRONES_WIRING_FAIL pursuit offered=%s phase=%d cause=%s" % [error_string(offered),actor.hunt.phase,cause])
		return false
	vessel.hull_system.restore_snapshot(vessel.hull_system.max_hull)
	drones.reset_session()
	print("RELEASE_VENTS_DRONES_WIRING_PASS")
	return true


## FV-4 in this exact binary: the five vents records are registered and scannable only in the vents, and
## scanning the required data core through the real scanner commits a checkpoint the schema accepts and
## shows the record's text. Plain statements only: assert() is stripped from exports.
func _verify_vents_site(game: ShelfPrototype) -> bool:
	if OS.get_cmdline_user_args().has("--break-vents-site-wiring"): game.journey.vents_site.set_enabled(false)
	var ids: Array[StringName] = FurnaceVentsData.ids()
	if ids.size()!=5:
		push_error("RELEASE_VENTS_SITE_WIRING_FAIL records")
		return false
	for id: StringName in ids:
		var target: ScientificScanTarget = game.region.get_node_or_null(String(id)) as ScientificScanTarget
		if game.research.definition(id)==null or target==null or not target.scan_enabled or not game.journey.vents_site.enabled:
			push_error("RELEASE_VENTS_SITE_WIRING_FAIL target "+String(id))
			return false
	var vessel: SubmarineController = game.submarine
	var required: StringName = FurnaceVentsData.REQUIRED
	vessel.global_position = FurnaceVentsData.record(required).at-Vector2(90,0)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(true)
	await get_tree().physics_frame
	var requested: Error = vessel.scanner.request_scan(required)
	var advanced: Error = vessel.scanner.advance(5.0)
	vessel.set_simulation_enabled(false)
	var text: String = String(game.revision.ui.notifications.texts.get(String(required),""))
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var saved: bool = stored is Dictionary and String(required) in stored.progress.research
	if requested!=OK or advanced!=OK or not game.research.is_completed(required) or text!=String(FurnaceVentsData.record(required).text) or not saved or decoded!=OK:
		push_error("RELEASE_VENTS_SITE_WIRING_FAIL scan requested=%s completed=%s saved=%s decoded=%s" % [error_string(requested),game.research.is_completed(required),saved,error_string(decoded)])
		return false
	print("RELEASE_VENTS_SITE_WIRING_PASS")
	return true


## FV-5 in this exact binary: with the data core recorded, the drill head offers the choice through its real
## page, Sabotage scores +25 Resonance with its flags, and the checkpoint the schema accepts holds it.
## Plain statements only: assert() is stripped from exports.
func _verify_vents_drill(game: ShelfPrototype) -> bool:
	var drill: FurnaceVentsDrill = game.journey.vents_drill
	if OS.get_cmdline_user_args().has("--break-vents-drill-wiring"): drill.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	vessel.global_position = FurnaceVentsDrill.HEAD+Vector2(-120,-150)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(false)
	var ui: Node = game.revision.ui
	if game.story.definition(FurnaceVentsDrill.SABOTAGE)==null or game.story.definition(FurnaceVentsDrill.DEFEND)==null or not drill.interact() or ui.find_child("SabotageDrill",true,false)==null or ui.find_child("DefendDrill",true,false)==null:
		push_error("RELEASE_VENTS_DRILL_WIRING_FAIL page enabled=%s near=%s" % [drill.enabled,drill.near_head()])
		return false
	var before: int = game.story.resonance()
	(ui.find_child("SabotageDrill",true,false) as Button).pressed.emit()
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var saved: bool = stored is Dictionary and String(FurnaceVentsDrill.SABOTAGE) in stored.story.decisions
	if not drill.sabotaged() or game.story.resonance()!=before+25 or not game.story.has_flag(&"zone4-drill-sabotaged") or not saved or decoded!=OK:
		push_error("RELEASE_VENTS_DRILL_WIRING_FAIL sabotage decided=%s resonance=%d saved=%s decoded=%s" % [drill.sabotaged(),game.story.resonance(),saved,error_string(decoded)])
		return false
	var done: Button = ui.find_child("ReturnFromDrill",true,false) as Button
	if done!=null: done.pressed.emit()
	vessel.set_simulation_enabled(false)
	print("RELEASE_VENTS_DRILL_WIRING_PASS")
	return true


## FV-6 in this exact binary: back at Halcyon after the data core and a sabotaged drill, the dock offers the
## vents debrief through its real button, the page shows the derived text with the withheld allowance and the
## Zone 5 teaser, and showing it changes no saved file. Plain statements only.
func _verify_vents_debrief(game: ShelfPrototype) -> bool:
	if OS.get_cmdline_user_args().has("--break-vents-debrief-wiring"): game.journey.vents_debrief_enabled = false
	var ui: Node = game.revision.ui
	game.revision.ui.show_dock()
	await get_tree().process_frame
	var button: Button = ui.find_child("VentsDebrief",true,false) as Button
	if button==null or not game.journey.vents_debrief_available():
		push_error("RELEASE_VENTS_DEBRIEF_WIRING_FAIL dock button")
		return false
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	button.pressed.emit()
	var shown: PackedStringArray = []
	for node: Node in ui.radio_page.find_children("*","Label",true,false): shown.append((node as Label).text)
	var text: String = game.journey.vents_debrief_text()
	if not text.contains("onto the Hollow Plain") or not text.contains("no allowance for the Furnace Vents") or ui.find_child("VentsDebriefBack",true,false)==null or not "\n".join(shown).contains(text.substr(0,40)):
		push_error("RELEASE_VENTS_DEBRIEF_WIRING_FAIL page")
		return false
	(ui.find_child("VentsDebriefBack",true,false) as Button).pressed.emit()
	if FileAccess.get_file_as_string(game.saves.store.path)!=before:
		push_error("RELEASE_VENTS_DEBRIEF_WIRING_FAIL wrote a checkpoint")
		return false
	print("RELEASE_VENTS_DEBRIEF_WIRING_PASS")
	return true


## HP-1 in this exact binary: with the vents data core and the drill decided, the plain descent is hidden in a
## normal launch, offered once the foundation flag is set, and the real descent commits a plain checkpoint the
## schema accepts, with the 6,000 m pressure fit, solid geometry and a working anchor return. Plain statements.
func _verify_plain(game: ShelfPrototype) -> bool:
	var journey: ChapterJourney = game.journey
	var ui: Node = game.revision.ui
	# Not set here: the descent must be on by default in this exact export (HP-5).
	game.revision.ui.show_dock()
	await get_tree().process_frame
	if not journey.plain_entry_available() or not journey.plain_unlocked() or ui.find_child("PlainDescent",true,false)==null:
		push_error("RELEASE_PLAIN_WIRING_FAIL entry offer unlocked=%s" % journey.plain_unlocked())
		return false
	journey.plain_entry_enabled = false
	game.revision.ui.show_dock()
	await get_tree().process_frame
	var hidden: bool = ui.find_child("PlainDescent",true,false)==null
	journey.plain_entry_enabled = true
	if not hidden:
		push_error("RELEASE_PLAIN_WIRING_FAIL the facilitator flag does not hide the descent")
		return false
	await journey.descend_plain()
	if OS.get_cmdline_user_args().has("--break-plain-wiring"): journey.plain_layout.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	var expected_rating: float = game.revision.tree.hull_ratings[int(game.revision.campaign.ranks.hull)]+ChapterJourney.PLAIN_PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0]
	var solid: bool = journey.plain_layout.visible and not journey.plain_layout.bodies.is_empty()
	for rock: GrayboxRock in journey.plain_layout.bodies:
		solid = solid and rock.collision_layer==1
	var sealed: Vector2 = Vector2(float(HollowPlainLayout.CAMERA.end.x)-50.0,HollowPlainLayout.FAR_END.y)
	var open: bool = game.saves.position_clear(HollowPlainLayout.SPAWN,0.0) and game.saves.position_clear(HollowPlainLayout.FAR_END,0.0) and not game.saves.position_clear(sealed,0.0)
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var region: bool = stored is Dictionary and stored.get("region_id")==ExpeditionJourneyState.PLAIN
	if not journey.plain() or vessel.damage_system.get_maximum_depth_m()!=expected_rating or not solid or not open or not region or decoded!=OK:
		push_error("RELEASE_PLAIN_WIRING_FAIL region plain=%s rating=%s solid=%s open=%s saved=%s decoded=%s" % [journey.plain(),vessel.damage_system.get_maximum_depth_m(),solid,open,region,error_string(decoded)])
		return false
	if not _verify_plain_dark(game):
		return false
	if not await _verify_plain_site(game):
		return false
	if not _verify_plain_warden(game):
		return false
	vessel.global_position = HollowPlainLayout.SPAWN
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(false)
	await journey.return_to_station()
	if not journey.at_station() or journey.plain() or journey.plain_layout.visible:
		push_error("RELEASE_PLAIN_WIRING_FAIL anchor return save_status="+game.saves.status)
		return false
	if not await _verify_plain_debrief(game):
		return false
	print("RELEASE_PLAIN_WIRING_PASS")
	return true


## LG-1 in this exact binary: with Mara's final log and the Warden decided, the gardens descent is hidden in a
## normal launch, offered once the foundation flag is set, and the real descent commits a gardens checkpoint the
## schema accepts, with the 8,000 m pressure fit, solid geometry, Halcyon voices still held, and a working anchor
## return that delivers them. Plain statements only: assert() is stripped from exports.
func _verify_gardens(game: ShelfPrototype) -> bool:
	var journey: ChapterJourney = game.journey
	var ui: Node = game.revision.ui
	# Not set here: the descent must be on by default in this exact export (LG-6).
	game.revision.ui.show_dock()
	await get_tree().process_frame
	if not journey.gardens_entry_available() or not journey.gardens_unlocked() or ui.find_child("GardensDescent",true,false)==null:
		push_error("RELEASE_GARDENS_WIRING_FAIL entry offer unlocked=%s" % journey.gardens_unlocked())
		return false
	journey.gardens_entry_enabled = false
	game.revision.ui.show_dock()
	await get_tree().process_frame
	var hidden: bool = ui.find_child("GardensDescent",true,false)==null
	journey.gardens_entry_enabled = true
	if not hidden:
		push_error("RELEASE_GARDENS_WIRING_FAIL the facilitator flag does not hide the descent")
		return false
	await journey.descend_gardens()
	if OS.get_cmdline_user_args().has("--break-gardens-wiring"): journey.gardens_layout.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	var expected_rating: float = game.revision.tree.hull_ratings[int(game.revision.campaign.ranks.hull)]+ChapterJourney.GARDENS_PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0]
	var solid: bool = journey.gardens_layout.visible and not journey.gardens_layout.bodies.is_empty()
	for rock: GrayboxRock in journey.gardens_layout.bodies:
		solid = solid and rock.collision_layer==1
	var sealed: Vector2 = Vector2(float(LumenGardensLayout.CAMERA.end.x)-50.0,LumenGardensLayout.FAR_END.y)
	var open: bool = game.saves.position_clear(LumenGardensLayout.SPAWN,0.0) and game.saves.position_clear(LumenGardensLayout.FAR_END,0.0) and not game.saves.position_clear(sealed,0.0)
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var region: bool = stored is Dictionary and stored.get("region_id")==ExpeditionJourneyState.GARDENS
	var radio: RadioNotifications = ui.notifications
	radio.enqueue("smoke-gardens-okafor","Okafor: Lantern-2?","Okafor")
	var silent: bool = not radio.texts.has("smoke-gardens-okafor")
	if not journey.gardens() or vessel.damage_system.get_maximum_depth_m()!=expected_rating or not solid or not open or not region or decoded!=OK or not silent:
		push_error("RELEASE_GARDENS_WIRING_FAIL region gardens=%s rating=%s solid=%s open=%s saved=%s decoded=%s silent=%s" % [journey.gardens(),vessel.damage_system.get_maximum_depth_m(),solid,open,region,error_string(decoded),silent])
		return false
	if not _verify_gardens_light(game):
		return false
	if not await _verify_gardens_site(game):
		return false
	if not _verify_gardens_vael(game):
		return false
	if not _verify_gardens_hull(game):
		return false
	vessel.global_position = LumenGardensLayout.SPAWN
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(false)
	await journey.return_to_station()
	if not journey.at_station() or journey.gardens() or journey.gardens_layout.visible or not radio.texts.has("smoke-gardens-okafor"):
		push_error("RELEASE_GARDENS_WIRING_FAIL anchor return delivered=%s save_status=%s" % [radio.texts.has("smoke-gardens-okafor"),game.saves.status])
		return false
	if not await _verify_gardens_debrief(game):
		return false
	print("RELEASE_GARDENS_WIRING_PASS")
	return true


## HT-3 in this exact binary: the three trench records are live, Ith is lit for the tier held for the visit, and
## scanning the Cradle's entrance through the real scanner commits a checkpoint the schema accepts and shows its text
## through Wick. Plain statements only: assert() is stripped from exports.
func _verify_trench_site(game: ShelfPrototype) -> bool:
	var site: HalvardTrenchSite = game.journey.trench_site
	if OS.get_cmdline_user_args().has("--break-trench-site-wiring"): site.set_enabled(false)
	var live: bool = site.enabled and HalvardTrenchData.ids().size()==4
	for id: StringName in HalvardTrenchData.ids():
		var target: ScientificScanTarget = game.region.get_node_or_null(String(id)) as ScientificScanTarget
		live = live and game.research.definition(id)!=null and target!=null and target.scan_enabled
	if not live:
		push_error("RELEASE_TRENCH_SITE_WIRING_FAIL live=false enabled=%s" % site.enabled)
		return false
	var vessel: SubmarineController = game.submarine
	var required: StringName = HalvardTrenchData.REQUIRED
	vessel.global_position = HalvardTrenchData.record(required).at-Vector2(90,0)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(true)
	await get_tree().physics_frame
	var requested: Error = vessel.scanner.request_scan(required)
	var advanced: Error = vessel.scanner.advance(5.0)
	vessel.set_simulation_enabled(false)
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var saved: bool = stored is Dictionary and String(required) in stored.progress.research
	var text: String = String(game.revision.ui.notifications.texts.get(String(required),""))
	if requested!=OK or advanced!=OK or not saved or decoded!=OK or text!=String(HalvardTrenchData.record(required).text):
		push_error("RELEASE_TRENCH_SITE_WIRING_FAIL scan requested=%s saved=%s decoded=%s" % [error_string(requested),saved,error_string(decoded)])
		return false
	vessel.global_position = HalvardTrenchLayout.SPAWN
	print("RELEASE_TRENCH_SITE_WIRING_PASS")
	return true


## HT-4 in this exact binary: the Tethys drones take the route the hull gives them (waiting at the anchor with the
## beacon, following from above past 9,000 m without it) and Wick says which; past 9,200 m Crane's line reaches
## Lantern-2 through the radio silence on the hydrophone, her sub parks on the floor, and only then can it be recorded,
## in a checkpoint the schema accepts. Plain statements only: assert() is stripped from exports.
func _verify_trench_tethys(game: ShelfPrototype) -> bool:
	var tethys: HalvardTrenchTethys = game.journey.trench_tethys
	if OS.get_cmdline_user_args().has("--break-trench-tethys-wiring"): tethys.set_enabled(false)
	var route: StringName = HalvardTrenchTethys.route_for(game.story)
	var beacon: bool = route==&"beacon"
	var radio: RadioNotifications = game.revision.ui.notifications
	var arrival: bool = tethys.enabled and tethys.route==route and tethys.drones.enabled==beacon and tethys.drones.actors.size()==HalvardTrenchTethys.PROFILES.size()
	var vessel: SubmarineController = game.submarine
	# At the floor beside Crane's parking place: passing 9,000 m and 9,200 m on the way, in real frames.
	vessel.global_position = HalvardTrenchData.CRANE_PARK-Vector2(90,0)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(true)
	await get_tree().process_frame
	await get_tree().physics_frame
	if vessel.scanner.request_scan(HalvardTrenchData.CRANE_SUB)==OK: vessel.scanner.advance(5.0)
	vessel.set_simulation_enabled(false)
	# The scanner reports OK when the completion gate refuses, so the record is what counts. Reduced motion parks her
	# at once; otherwise nothing can be recorded before she arrives.
	var early: bool = game.research.is_completed(HalvardTrenchData.CRANE_SUB)
	var gated: bool = early==tethys.crane_parked()
	var line: String = HalvardTrenchTethys.LINE_BEACON if beacon else HalvardTrenchTethys.LINE_BEHIND
	var followed: bool = tethys.drones.enabled and String(radio.texts.get("trench-tethys-arrival",""))==line
	var crane: bool = tethys.crane_t>=0.0 and String(radio.sources.get("trench-crane",""))==HalvardTrenchTethys.CRANE_SOURCE and String(radio.texts.get("trench-crane",""))==HalvardTrenchTethys.LINE_CRANE
	if not arrival or not followed or not crane or not gated:
		push_error("RELEASE_TRENCH_TETHYS_WIRING_FAIL arrival=%s followed=%s crane=%s early=%s route=%s" % [arrival,followed,crane,early,route])
		return false
	tethys.step(HalvardTrenchTethys.CRANE_SECONDS)
	vessel.global_position = HalvardTrenchData.CRANE_PARK-Vector2(90,0)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(true)
	await get_tree().physics_frame
	var requested: Error = OK if game.research.is_completed(HalvardTrenchData.CRANE_SUB) else vessel.scanner.request_scan(HalvardTrenchData.CRANE_SUB)
	var advanced: Error = OK if game.research.is_completed(HalvardTrenchData.CRANE_SUB) else vessel.scanner.advance(5.0)
	vessel.set_simulation_enabled(false)
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var saved: bool = stored is Dictionary and String(HalvardTrenchData.CRANE_SUB) in stored.progress.research
	if not tethys.crane_parked() or not radio.texts.has("trench-crane-parked") or requested!=OK or advanced!=OK or not saved or decoded!=OK:
		push_error("RELEASE_TRENCH_TETHYS_WIRING_FAIL crane parked=%s requested=%s saved=%s decoded=%s" % [tethys.crane_parked(),error_string(requested),saved,error_string(decoded)])
		return false
	vessel.global_position = HalvardTrenchLayout.SPAWN
	print("RELEASE_TRENCH_TETHYS_WIRING_PASS")
	return true


## HT-5 in this exact binary: the stand is read on arrival by decision C and Wick names it; the Tethys drones and the
## Wardens take its posture (allied: the lower drone held away; hunted: Warden hazards and escort drones; aside:
## neither). Runs after the HT-4 check, so the drones have arrived on either route. Plain statements only: assert() is
## stripped from exports.
func _verify_trench_stand(game: ShelfPrototype) -> bool:
	var stand: HalvardTrenchStand = game.journey.trench_stand
	if OS.get_cmdline_user_args().has("--break-trench-stand-wiring"): stand.set_enabled(false)
	var expected: StringName = HalvardTrenchStand.allegiance(game.story,game.journey.trench_tier)
	var drones: FurnaceDrones = game.journey.trench_tethys.drones
	var named: bool = String(game.revision.ui.notifications.texts.get("trench-stand",""))==HalvardTrenchStand.LINES[expected]
	var posture: bool = stand.enabled and stand.stand==expected and drones.enabled
	if expected==HalvardTrenchStand.ALLIED:
		var away: TethysDrone = drones.actors[HalvardTrenchStand.HELD_DRONE]
		posture = posture and not stand.wardens.enabled and drones.hunting_count()==drones.actors.size()-1 and not away.visible and away.collision_layer==0
	elif expected==HalvardTrenchStand.HUNTED:
		posture = posture and stand.wardens.enabled and stand.wardens.hunting_count()==HalvardTrenchStand.WARDEN_PROFILES.size() and drones.escort and drones.hunting_count()==0
		for actor: TethysDrone in stand.wardens.actors: posture = posture and actor is HuntingWarden and actor.visible and actor.collision_layer==8
	else:
		posture = posture and not stand.wardens.enabled and drones.hunting_count()==drones.actors.size()
	if not named or not posture:
		push_error("RELEASE_TRENCH_STAND_WIRING_FAIL expected=%s stand=%s enabled=%s named=%s posture=%s" % [expected,stand.stand,stand.enabled,named,posture])
		return false
	print("RELEASE_TRENCH_STAND_WIRING_PASS")
	return true


## HT-2 in this exact binary: the sonar darkness covers the trench with its profile and outlines, a real ping is
## recorded as an echo there, the trench runs on its own rates, the tier is read on arrival, and passing 9,000 m makes
## Wick name the pressure. Plain statements only: assert() is stripped from exports.
func _verify_trench_dark(game: ShelfPrototype) -> bool:
	var view: TwilightVisibility = game.journey.visibility
	if OS.get_cmdline_user_args().has("--break-trench-dark-wiring"): view.trench_enabled = false
	var vessel: SubmarineController = game.submarine
	vessel.global_position = HalvardTrenchLayout.SPAWN
	view._process(0.0)
	var outlines: bool = view.contours.get_child_count()>=game.journey.trench_layout.bodies.size()
	if not view.covers() or view.source()!=game.journey.trench_layout or view.profile!=TwilightVisibility.TRENCH_PROFILE or not view.veil.visible or not outlines or vessel.resource_system.configuration!=ChapterJourney.TRENCH_RESOURCES or game.journey.trench_tier!=game.story.tier():
		push_error("RELEASE_TRENCH_DARK_WIRING_FAIL covers=%s outlines=%s rates=%s tier=%s" % [view.covers(),outlines,vessel.resource_system.configuration==ChapterJourney.TRENCH_RESOURCES,game.journey.trench_tier==game.story.tier()])
		return false
	vessel.set_simulation_enabled(true)
	var pinged: Error = vessel.sonar.request_ping()
	var echoed: bool = view.speeds[(view.slot+7)%8]>0.0
	vessel.set_simulation_enabled(false)
	vessel.global_position = Vector2(HalvardTrenchLayout.SPAWN.x,9100.0/0.25)
	game.journey.trench_pressure.step()
	var named: bool = game.revision.ui.notifications.contains_message(HalvardTrenchPressure.line_id(0))
	vessel.global_position = HalvardTrenchLayout.SPAWN
	if pinged!=OK or not echoed or not named:
		push_error("RELEASE_TRENCH_DARK_WIRING_FAIL echo pinged=%s named=%s" % [error_string(pinged),named])
		return false
	print("RELEASE_TRENCH_DARK_WIRING_PASS")
	return true


## HT-1 and HT-6 in this exact binary: with the Zone 6 hull decided, the trench descent is offered in a normal launch
## and hidden by the facilitator flag, and the real descent commits a trench checkpoint the schema accepts, with the
## 11,000 m pressure fit, solid geometry sealed at the floor, Halcyon voices still held, and a working anchor return
## that delivers them. Plain statements only: assert() is stripped from exports.
func _verify_trench(game: ShelfPrototype) -> bool:
	var journey: ChapterJourney = game.journey
	var ui: Node = game.revision.ui
	# Not set here: the descent must be on by default in this exact export (HT-6).
	game.revision.ui.show_dock()
	await get_tree().process_frame
	if not journey.trench_entry_available() or not journey.trench_unlocked() or ui.find_child("TrenchDescent",true,false)==null:
		push_error("RELEASE_TRENCH_WIRING_FAIL entry offer unlocked=%s" % journey.trench_unlocked())
		return false
	journey.trench_entry_enabled = false
	game.revision.ui.show_dock()
	await get_tree().process_frame
	var hidden: bool = ui.find_child("TrenchDescent",true,false)==null
	journey.trench_entry_enabled = true
	if not hidden:
		push_error("RELEASE_TRENCH_WIRING_FAIL the facilitator flag does not hide the descent")
		return false
	await journey.descend_trench()
	if OS.get_cmdline_user_args().has("--break-trench-wiring"): journey.trench_layout.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	var expected_rating: float = game.revision.tree.hull_ratings[int(game.revision.campaign.ranks.hull)]+ChapterJourney.TRENCH_PRESSURE_FIT.baseline_safe_depth_m-game.revision.tree.hull_ratings[0]
	var solid: bool = journey.trench_layout.visible and not journey.trench_layout.bodies.is_empty()
	for rock: GrayboxRock in journey.trench_layout.bodies:
		solid = solid and rock.collision_layer==1
	var sealed: Vector2 = Vector2(HalvardTrenchLayout.FAR_END.x,float(HalvardTrenchLayout.CAMERA.end.y)-50.0)
	var open: bool = game.saves.position_clear(HalvardTrenchLayout.SPAWN,0.0) and game.saves.position_clear(HalvardTrenchLayout.FAR_END,0.0) and not game.saves.position_clear(sealed,0.0)
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var region: bool = stored is Dictionary and stored.get("region_id")==ExpeditionJourneyState.TRENCH
	var radio: RadioNotifications = ui.notifications
	radio.enqueue("smoke-trench-okafor","Okafor: Lantern-2?","Okafor")
	var silent: bool = not radio.texts.has("smoke-trench-okafor")
	if not journey.trench() or vessel.damage_system.get_maximum_depth_m()!=expected_rating or not solid or not open or not region or decoded!=OK or not silent:
		push_error("RELEASE_TRENCH_WIRING_FAIL region trench=%s rating=%s solid=%s open=%s saved=%s decoded=%s silent=%s" % [journey.trench(),vessel.damage_system.get_maximum_depth_m(),solid,open,region,error_string(decoded),silent])
		return false
	if not await _verify_trench_tethys(game):
		return false
	if not _verify_trench_stand(game):
		return false
	if not _verify_trench_dark(game):
		return false
	if not await _verify_trench_site(game):
		return false
	vessel.global_position = HalvardTrenchLayout.SPAWN
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(false)
	await journey.return_to_station()
	if not journey.at_station() or journey.trench() or journey.trench_layout.visible or not radio.texts.has("smoke-trench-okafor"):
		push_error("RELEASE_TRENCH_WIRING_FAIL anchor return delivered=%s save_status=%s" % [radio.texts.has("smoke-trench-okafor"),game.saves.status])
		return false
	if not await _verify_trench_debrief(game):
		return false
	print("RELEASE_TRENCH_WIRING_PASS")
	return true


## LG-6 in this exact binary: back at Halcyon after the air pocket and the hull decision, the dock offers the gardens
## debrief; it says Mara is alive, reports the hull that was chosen and the Zone 7 teaser, and writes nothing.
## Plain statements only: assert() is stripped from exports.
func _verify_gardens_debrief(game: ShelfPrototype) -> bool:
	if OS.get_cmdline_user_args().has("--break-gardens-debrief-wiring"): game.journey.gardens_debrief_enabled = false
	var ui: Node = game.revision.ui
	game.revision.ui.show_dock()
	await get_tree().process_frame
	var button: Button = ui.find_child("GardensDebrief",true,false) as Button
	if button==null or not game.journey.gardens_debrief_available():
		push_error("RELEASE_GARDENS_DEBRIEF_WIRING_FAIL dock button enabled=%s" % game.journey.gardens_debrief_enabled)
		return false
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	button.pressed.emit()
	var shown: PackedStringArray = []
	for node: Node in ui.radio_page.find_children("*","Label",true,false): shown.append((node as Label).text)
	var text: String = game.journey.gardens_debrief_text()
	var hull: bool = text.contains("Vael graft") if game.story.has_decision(LumenGardensHull.GRAFT) else text.contains("Tethys pressure hull")
	if not text.contains("Mara is alive") or not text.contains("descend to the trench from the dock") or not hull or ui.find_child("GardensDebriefBack",true,false)==null or not "\n".join(shown).contains(text.substr(0,40)):
		push_error("RELEASE_GARDENS_DEBRIEF_WIRING_FAIL page hull=%s" % hull)
		return false
	(ui.find_child("GardensDebriefBack",true,false) as Button).pressed.emit()
	if FileAccess.get_file_as_string(game.saves.store.path)!=before:
		push_error("RELEASE_GARDENS_DEBRIEF_WIRING_FAIL wrote a checkpoint")
		return false
	print("RELEASE_GARDENS_DEBRIEF_WIRING_PASS")
	return true


## HT-6 in this exact binary: back at Halcyon after the Cradle's entrance, the dock offers the trench debrief; it names
## the stand the saved choices give, Crane, the optional records and the Zone 8 teaser, and writes nothing. Plain
## statements only: assert() is stripped from exports.
func _verify_trench_debrief(game: ShelfPrototype) -> bool:
	if OS.get_cmdline_user_args().has("--break-trench-debrief-wiring"): game.journey.trench_debrief_enabled = false
	var ui: Node = game.revision.ui
	game.revision.ui.show_dock()
	await get_tree().process_frame
	var button: Button = ui.find_child("TrenchDebrief",true,false) as Button
	if button==null or not game.journey.trench_debrief_available():
		push_error("RELEASE_TRENCH_DEBRIEF_WIRING_FAIL dock button enabled=%s" % game.journey.trench_debrief_enabled)
		return false
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	button.pressed.emit()
	var shown: PackedStringArray = []
	for node: Node in ui.radio_page.find_children("*","Label",true,false): shown.append((node as Label).text)
	var text: String = game.journey.trench_debrief_text()
	var stand: StringName = HalvardTrenchStand.allegiance(game.story,game.story.tier())
	var named: bool = text.contains({HalvardTrenchStand.ALLIED:"held a line",HalvardTrenchStand.HUNTED:"hunted us",HalvardTrenchStand.ASIDE:"kept out of it"}[stand])
	var crane: bool = text.contains("on record") if game.research.is_completed(HalvardTrenchData.CRANE_SUB) else text.contains("stay out of the way")
	if not text.contains("way into the Cradle") or not text.contains("not playable in this build") or not named or not crane or ui.find_child("TrenchDebriefBack",true,false)==null or not "\n".join(shown).contains(text.substr(0,40)):
		push_error("RELEASE_TRENCH_DEBRIEF_WIRING_FAIL page stand=%s named=%s crane=%s" % [stand,named,crane])
		return false
	(ui.find_child("TrenchDebriefBack",true,false) as Button).pressed.emit()
	if FileAccess.get_file_as_string(game.saves.store.path)!=before:
		push_error("RELEASE_TRENCH_DEBRIEF_WIRING_FAIL wrote a checkpoint")
		return false
	print("RELEASE_TRENCH_DEBRIEF_WIRING_PASS")
	return true


## LG-5 in this exact binary: beside the dome after the account, the hull page offers what the held tier allows and the
## real page path decides it (at Neutral, through Sethi's one-mark answer), saved with Resonance and flags in a
## checkpoint the schema accepts. Plain statements only: assert() is stripped from exports.
func _verify_gardens_hull(game: ShelfPrototype) -> bool:
	var hull: LumenGardensHull = game.journey.gardens_hull
	if OS.get_cmdline_user_args().has("--break-gardens-hull-wiring"): hull.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	vessel.global_position = LumenGardensData.DOME_AT+Vector2(-420,60)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(false)
	var ui: Node = game.revision.ui
	var tier: int = game.journey.gardens_tier
	var before: int = game.story.resonance()
	hull.offer()
	var steps: Array[String] = []
	match tier:
		StoryState.Tier.LISTENER: steps = ["AcceptGraft"]
		StoryState.Tier.NEUTRAL: steps = ["AnswerSethi","Glyph%d" % HollowPlainWarden.MARKS.find(LumenGardensHull.SIGNAL),"AcceptGraft"]
		_: steps = ["InstallForced"]
	for step: String in steps:
		var button: Button = ui.find_child(step,true,false) as Button
		if button==null:
			push_error("RELEASE_GARDENS_HULL_WIRING_FAIL page tier=%d missing=%s enabled=%s" % [tier,step,hull.enabled])
			return false
		button.pressed.emit()
	var expected: StringName = LumenGardensHull.FORCED if tier==StoryState.Tier.HOSTILE else LumenGardensHull.GRAFT
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var saved: bool = stored is Dictionary and String(expected) in stored.story.decisions
	var delta: int = game.story.definition(expected).resonance_delta
	if not game.story.has_decision(expected) or game.story.resonance()!=before+delta or not saved or decoded!=OK or ui.find_child("ReturnFromHull",true,false)==null:
		push_error("RELEASE_GARDENS_HULL_WIRING_FAIL decision tier=%d decided=%s saved=%s decoded=%s" % [tier,game.story.has_decision(expected),saved,error_string(decoded)])
		return false
	(ui.find_child("ReturnFromHull",true,false) as Button).pressed.emit()
	vessel.set_simulation_enabled(false)
	print("RELEASE_GARDENS_HULL_WIRING_PASS")
	return true


## LG-4 in this exact binary: beside the dome after the air pocket is recorded, the interact path opens Mara's account
## through its three real pages, starting with the tier's opening line, and writes nothing; Sethi is configured for
## the held tier and Wick names first contact. Plain statements only: assert() is stripped from exports.
func _verify_gardens_vael(game: ShelfPrototype) -> bool:
	var vael: LumenGardensVael = game.journey.gardens_vael
	if OS.get_cmdline_user_args().has("--break-gardens-vael-wiring"): vael.set_enabled(false)
	var vessel: SubmarineController = game.submarine
	vessel.global_position = LumenGardensData.DOME_AT+Vector2(-420,60)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(false)
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	var ui: Node = game.revision.ui
	var tier: int = game.journey.gardens_tier
	if not vael.interact() or ui.find_child("MaraPage0",true,false)==null:
		push_error("RELEASE_GARDENS_VAEL_WIRING_FAIL page enabled=%s near=%s" % [vael.enabled,vael.near_mara()])
		return false
	var shown: PackedStringArray = []
	for node: Node in ui.radio_page.find_children("*","Label",true,false): shown.append((node as Label).text)
	var opened: bool = "\n".join(shown).contains(LumenGardensVael.opening(tier))
	(ui.find_child("MaraPage0",true,false) as Button).pressed.emit()
	var second: bool = ui.find_child("MaraPage1",true,false)!=null
	if second: (ui.find_child("MaraPage1",true,false) as Button).pressed.emit()
	var third: bool = ui.find_child("MaraPage2",true,false)!=null
	# LG-5: while the hull choice is open the last page leads into it; leave that to the hull check.
	ui.radio_page.hide()
	vessel.set_simulation_enabled(false)
	vael.step(0.1)
	var contact: bool = vael.contacted and String(ui.notifications.texts.get("gardens-sethi",""))==LumenGardensVael.sethi_line(tier) and vael.behaviour()==[&"leave",&"signal",&"approach"][tier]
	if not opened or not second or not third or not contact or FileAccess.get_file_as_string(game.saves.store.path)!=before:
		push_error("RELEASE_GARDENS_VAEL_WIRING_FAIL opened=%s pages=%s/%s contact=%s" % [opened,second,third,contact])
		return false
	print("RELEASE_GARDENS_VAEL_WIRING_PASS")
	return true


## LG-3 in this exact binary: the three gardens records are live, and scanning Mara's air pocket through the real
## scanner commits a checkpoint the schema accepts and shows its text through Wick despite the radio silence.
## Plain statements only: assert() is stripped from exports.
func _verify_gardens_site(game: ShelfPrototype) -> bool:
	var site: LumenGardensSite = game.journey.gardens_site
	if OS.get_cmdline_user_args().has("--break-gardens-site-wiring"): site.set_enabled(false)
	var live: bool = site.enabled and LumenGardensData.ids().size()==3
	for id: StringName in LumenGardensData.ids():
		var target: ScientificScanTarget = game.region.get_node_or_null(String(id)) as ScientificScanTarget
		live = live and game.research.definition(id)!=null and target!=null and target.scan_enabled
	if not live:
		push_error("RELEASE_GARDENS_SITE_WIRING_FAIL live=false enabled=%s" % site.enabled)
		return false
	var vessel: SubmarineController = game.submarine
	var required: StringName = LumenGardensData.REQUIRED
	vessel.global_position = LumenGardensData.record(required).at-Vector2(90,0)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(true)
	await get_tree().physics_frame
	var requested: Error = vessel.scanner.request_scan(required)
	var advanced: Error = vessel.scanner.advance(5.0)
	vessel.set_simulation_enabled(false)
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var saved: bool = stored is Dictionary and String(required) in stored.progress.research
	var text: String = String(game.revision.ui.notifications.texts.get(String(required),""))
	if requested!=OK or advanced!=OK or not saved or decoded!=OK or text!=String(LumenGardensData.record(required).text):
		push_error("RELEASE_GARDENS_SITE_WIRING_FAIL scan requested=%s saved=%s decoded=%s" % [error_string(requested),saved,error_string(decoded)])
		return false
	print("RELEASE_GARDENS_SITE_WIRING_PASS")
	return true


## LG-2 in this exact binary: on arrival the gardens read the saved Resonance tier, the darkness covers them with that
## tier's profile and outlines, the Vael lights behave for that tier, Wick names it, and the gardens run on their own
## rates. Plain statements only: assert() is stripped from exports.
func _verify_gardens_light(game: ShelfPrototype) -> bool:
	var view: TwilightVisibility = game.journey.visibility
	if OS.get_cmdline_user_args().has("--break-gardens-light-wiring"): view.gardens_enabled = false
	var vessel: SubmarineController = game.submarine
	vessel.global_position = LumenGardensLayout.SPAWN
	view._process(0.0)
	var tier: int = game.story.tier()
	var lights: LumenGardensLights = game.journey.gardens_lights
	var expected: StringName = [&"scatter",&"keep_distance",&"approach"][tier]
	var outlines: bool = view.contours.get_child_count()>=game.journey.gardens_layout.bodies.size()
	var named: bool = String(game.revision.ui.notifications.texts.get("gardens-tier",""))==ChapterJourney.gardens_arrival_text(tier)
	if game.journey.gardens_tier!=tier or not view.covers() or view.source()!=game.journey.gardens_layout or view.profile!=TwilightVisibility.GARDENS_PROFILES[tier] or not view.veil.visible or not outlines or not lights.visible or lights.behaviour()!=expected or not named or vessel.resource_system.configuration!=ChapterJourney.GARDENS_RESOURCES:
		push_error("RELEASE_GARDENS_LIGHT_WIRING_FAIL tier=%d held=%d covers=%s outlines=%s lights=%s named=%s rates=%s" % [tier,game.journey.gardens_tier,view.covers(),outlines,lights.behaviour(),named,vessel.resource_system.configuration==ChapterJourney.GARDENS_RESOURCES])
		return false
	print("RELEASE_GARDENS_LIGHT_WIRING_PASS")
	return true


## HP-2 in this exact binary: the sonar darkness covers the plain with the plain's profile and outlines, a real
## ping is recorded as an echo there, and the plain runs on its own rates. Plain statements only.
func _verify_plain_dark(game: ShelfPrototype) -> bool:
	var view: TwilightVisibility = game.journey.visibility
	if OS.get_cmdline_user_args().has("--break-plain-dark-wiring"): view.plain_enabled = false
	var vessel: SubmarineController = game.submarine
	vessel.global_position = HollowPlainLayout.SPAWN
	view._process(0.0)
	var outlines: bool = view.contours.get_child_count()>=game.journey.plain_layout.bodies.size()
	if not view.covers() or view.source()!=game.journey.plain_layout or view.profile!=TwilightVisibility.PLAIN_PROFILE or not view.veil.visible or not outlines or vessel.resource_system.configuration!=ChapterJourney.PLAIN_RESOURCES:
		push_error("RELEASE_PLAIN_DARK_WIRING_FAIL covers=%s outlines=%s rates=%s" % [view.covers(),outlines,vessel.resource_system.configuration==ChapterJourney.PLAIN_RESOURCES])
		return false
	vessel.set_simulation_enabled(true)
	var pinged: Error = vessel.sonar.request_ping()
	var echoed: bool = view.speeds[(view.slot+7)%8]>0.0
	vessel.set_simulation_enabled(false)
	if pinged!=OK or not echoed:
		push_error("RELEASE_PLAIN_DARK_WIRING_FAIL echo pinged=%s" % error_string(pinged))
		return false
	print("RELEASE_PLAIN_DARK_WIRING_PASS")
	return true


## HP-3 in this exact binary: in the plain a Halcyon message is held while Wick's is delivered, the four plain
## records are live, and scanning Mara's final log through the real scanner commits a checkpoint the schema
## accepts and shows its text. Plain statements only: assert() is stripped from exports.
func _verify_plain_site(game: ShelfPrototype) -> bool:
	var site: HollowPlainSite = game.journey.plain_site
	if OS.get_cmdline_user_args().has("--break-plain-site-wiring"): site.set_enabled(false)
	var radio: RadioNotifications = game.revision.ui.notifications
	radio.enqueue("release-plain-okafor","Okafor: release smoke.","Okafor")
	radio.enqueue("release-plain-wick","Wick: release smoke.","Wick")
	var silent: bool = not radio.texts.has("release-plain-okafor") and radio.texts.has("release-plain-wick")
	var live: bool = site.enabled and HollowPlainData.ids().size()==4
	for id: StringName in HollowPlainData.ids():
		var target: ScientificScanTarget = game.region.get_node_or_null(String(id)) as ScientificScanTarget
		live = live and game.research.definition(id)!=null and target!=null and target.scan_enabled
	if not silent or not live:
		push_error("RELEASE_PLAIN_SITE_WIRING_FAIL silent=%s live=%s" % [silent,live])
		return false
	var vessel: SubmarineController = game.submarine
	var required: StringName = HollowPlainData.REQUIRED
	vessel.global_position = HollowPlainData.record(required).at-Vector2(90,0)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(true)
	await get_tree().physics_frame
	var requested: Error = vessel.scanner.request_scan(required)
	var advanced: Error = vessel.scanner.advance(5.0)
	vessel.set_simulation_enabled(false)
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var saved: bool = stored is Dictionary and String(required) in stored.progress.research
	var text: String = String(radio.texts.get(String(required),""))
	if requested!=OK or advanced!=OK or not saved or decoded!=OK or text!=String(HollowPlainData.record(required).text):
		push_error("RELEASE_PLAIN_SITE_WIRING_FAIL scan requested=%s saved=%s decoded=%s" % [error_string(requested),saved,error_string(decoded)])
		return false
	print("RELEASE_PLAIN_SITE_WIRING_PASS")
	return true


## HP-4 in this exact binary: after Mara's final log, the Warden's challenge is offered through its real page, the
## three marks picked on the glyph page answer it (+15 with its flags), and the checkpoint the schema accepts holds
## the decision. Plain statements only: assert() is stripped from exports.
func _verify_plain_warden(game: ShelfPrototype) -> bool:
	var warden: HollowPlainWarden = game.journey.plain_warden
	var vessel: SubmarineController = game.submarine
	# A distrusted wait is measured on the sonar clock, which restarts on Continue: the real Continue must clear it.
	if OS.get_cmdline_user_args().has("--break-plain-warden-wait-wiring"): game.saves.checkpoint_restored.disconnect(warden._clear_session)
	warden._wait_until = vessel.sonar._time+1000.0
	var restored: Error = game.saves.continue_expedition()
	if restored!=OK or warden.waiting():
		push_error("RELEASE_PLAIN_WARDEN_WAIT_WIRING_FAIL continue=%s waiting=%s" % [error_string(restored),warden.waiting()])
		return false
	print("RELEASE_PLAIN_WARDEN_WAIT_WIRING_PASS")
	# After Continue, which prepares the journey again and would otherwise undo the break.
	if OS.get_cmdline_user_args().has("--break-plain-warden-wiring"): warden.set_enabled(false)
	vessel.global_position = HollowPlainWarden.AT+Vector2(-150,-120)
	vessel.velocity = Vector2.ZERO
	vessel.set_simulation_enabled(false)
	var ui: Node = game.revision.ui
	if game.story.definition(HollowPlainWarden.ANSWER)==null or not warden.interact() or ui.find_child("AnswerWarden",true,false)==null or ui.find_child("DriveOffWarden",true,false)==null:
		push_error("RELEASE_PLAIN_WARDEN_WIRING_FAIL page enabled=%s near=%s" % [warden.enabled,warden.near()])
		return false
	var before: int = game.story.resonance()
	(ui.find_child("AnswerWarden",true,false) as Button).pressed.emit()
	for index: int in range(3):
		var mark: Button = ui.find_child("Glyph%d" % index,true,false) as Button
		if mark==null:
			push_error("RELEASE_PLAIN_WARDEN_WIRING_FAIL glyph page")
			return false
		mark.pressed.emit()
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.saves.store.path))
	var decoded: Error = ExpeditionSchema.decode(stored.duplicate(true)).error if stored is Dictionary else ERR_INVALID_DATA
	var saved: bool = stored is Dictionary and String(HollowPlainWarden.ANSWER) in stored.story.decisions
	if not warden.answered() or game.story.resonance()!=before+15 or not game.story.has_flag(&"zone5-warden-curious") or not saved or decoded!=OK:
		push_error("RELEASE_PLAIN_WARDEN_WIRING_FAIL answer decided=%s resonance=%d saved=%s decoded=%s" % [warden.answered(),game.story.resonance(),saved,error_string(decoded)])
		return false
	var done: Button = ui.find_child("ReturnFromWarden",true,false) as Button
	if done!=null: done.pressed.emit()
	vessel.set_simulation_enabled(false)
	print("RELEASE_PLAIN_WARDEN_WIRING_PASS")
	return true


## HP-5 in this exact binary: back at Halcyon after Mara's final log and an answered Warden, the dock offers the
## plain debrief through its real button, the page shows the derived text with the Zone 6 teaser, the held radio is
## delivered, and showing it changes no saved file. Plain statements only.
func _verify_plain_debrief(game: ShelfPrototype) -> bool:
	if OS.get_cmdline_user_args().has("--break-plain-debrief-wiring"): game.journey.plain_debrief_enabled = false
	var ui: Node = game.revision.ui
	var delivered: bool = ui.notifications.texts.has("release-plain-okafor") and not ui.notifications.hold.is_valid()
	game.revision.ui.show_dock()
	await get_tree().process_frame
	var button: Button = ui.find_child("PlainDebrief",true,false) as Button
	if button==null or not game.journey.plain_debrief_available() or not delivered:
		push_error("RELEASE_PLAIN_DEBRIEF_WIRING_FAIL dock button delivered=%s" % delivered)
		return false
	var before: String = FileAccess.get_file_as_string(game.saves.store.path)
	button.pressed.emit()
	var shown: PackedStringArray = []
	for node: Node in ui.radio_page.find_children("*","Label",true,false): shown.append((node as Label).text)
	var text: String = game.journey.plain_debrief_text()
	if not text.contains("descend to the Lumen Gardens") or not text.contains("let us pass") or ui.find_child("PlainDebriefBack",true,false)==null or not "\n".join(shown).contains(text.substr(0,40)):
		push_error("RELEASE_PLAIN_DEBRIEF_WIRING_FAIL page")
		return false
	(ui.find_child("PlainDebriefBack",true,false) as Button).pressed.emit()
	if FileAccess.get_file_as_string(game.saves.store.path)!=before:
		push_error("RELEASE_PLAIN_DEBRIEF_WIRING_FAIL wrote a checkpoint")
		return false
	print("RELEASE_PLAIN_DEBRIEF_WIRING_PASS")
	return true


## Queue, in the same frame as the combat-box scene change that follows, every deferred UI
## callback that once reached a null tree or viewport after the scene left the tree (a
## segfault in this release binary, a script error in a debug one): the tutorial layout and
## accessibility reflow on a simulation toggle, the story-page read reset, and a deferred
## recovery trigger after hull failure. Surviving into the combat box (its ENTRY proof and a
## zero exit status) proves the guards in this exact binary. No flush frames on purpose.
func _arm_scene_change_hazards(game: ShelfPrototype) -> void:
	game.submarine.set_simulation_enabled(true)
	game.submarine.set_simulation_enabled(false)
	game.accessibility_service.queue_apply()
	game.revision.ui.show_story_page("RELEASE SMOKE","Scene-change hazard check.","Continue",func() -> void: pass,&"ReleaseSmokeHazard",func() -> void: pass)
	game.revision.ui.radio_page.hide()
	game.submarine.hull_system.apply_damage(game.submarine.hull_system.hull,&"collision")
	print("RELEASE_SCENE_CHANGE_HAZARDS_ARMED")
