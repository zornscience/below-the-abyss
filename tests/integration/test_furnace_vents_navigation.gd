extends GutTest
## FV-2: the heat curtain, the cool bypass, the drill-string landmark and the vents' own rates. Every
## coordinate comes from FurnaceVentsLayout. The vessel capsule, collision and vent rays are real.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://fv2-%d.json" % Time.get_ticks_usec()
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
func _study(id: StringName) -> void:
	game.submarine.global_position = game.research.definition(id).position-Vector2(90,0)
	game.submarine.velocity = Vector2.ZERO
	game.submarine.set_simulation_enabled(true)
	await wait_physics_frames(1)
	assert_eq(game.submarine.scanner.request_scan(id),OK)
	assert_eq(game.submarine.scanner.advance(5.0),OK)
	game.submarine.set_simulation_enabled(false)
## Sunlit, Twilight claimed, Mara's cave log, back at Halcyon, then into the vents.
func _descend() -> void:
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
	for id: StringName in [&"twilight-severed-cable",&"twilight-mara-log-one",&"twilight-whaler-marking",&"twilight-net-survey"]: await _study(id)
	game.submarine.global_position = TwilightShelfData.NET-Vector2(90,0)
	assert_eq(game.story.apply_choice(TwilightShelfData.RELEASE),OK)
	game.revision.ui.radio_page.hide()
	game.submarine.global_position = TwilightShelfLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_eq(game.missions.claim(TwilightShelfData.MISSION),OK)
	assert_eq(game.saves.transfer_chapter("caves",true),OK)
	await _study(DrownedCavesData.REQUIRED)
	game.submarine.global_position = DrownedCavesLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_eq(game.saves.transfer_chapter("vents",true),OK)
	game.revision.ui.radio_page.hide()
	game.route_layer.hide()
	await wait_physics_frames(2)
## True when the real vessel capsule can travel the whole polyline.
func _path_clear(points: PackedVector2Array) -> bool:
	var collision: CollisionShape2D = game.submarine.get_node("CollisionShape2D") as CollisionShape2D
	var space: PhysicsDirectSpaceState2D = game.submarine.get_world_2d().direct_space_state
	for index: int in range(points.size()-1):
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		query.shape = collision.shape
		query.transform = Transform2D(0,points[index])*collision.transform
		query.motion = points[index+1]-points[index]
		query.collision_mask = 1
		query.exclude = [game.submarine.get_rid()]
		if not space.intersect_shape(query).is_empty() or space.cast_motion(query)[0]<1.0: return false
	return true
## Points every `step` units along a polyline.
func _samples(points: PackedVector2Array,step: float = 40.0) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for index: int in range(points.size()-1):
		var count: int = maxi(1,int(points[index].distance_to(points[index+1])/step))
		for part: int in range(count): result.append(points[index].lerp(points[index+1],float(part)/count))
	result.append(points[-1])
	return result
func _exposed(at: Vector2) -> bool:
	for vent: ThermalVent in game.journey.vents_field.vents:
		if vent.exposes(at): return true
	return false
## Run every curtain vent to the given phase without simulating the vessel.
func _to_phase(wanted: ThermalVentState.Phase) -> void:
	for step: int in range(400):
		if game.journey.vents_field.vents[0].model.phase()==wanted: return
		for vent: ThermalVent in game.journey.vents_field.vents: vent.model.advance(0.1,false)
# ---------------------------------------------------------------- routes
func test_both_routes_are_flyable_and_the_cool_route_is_longer() -> void:
	await _descend()
	assert_true(_path_clear(FurnaceVentsLayout.direct_route()),"anchor to far plain under the curtain wall")
	assert_true(_path_clear(FurnaceVentsLayout.cool_route()),"anchor to far plain by the cool bypass")
	var ratio: float = TunnelProfile.length(FurnaceVentsLayout.cool_route())/TunnelProfile.length(FurnaceVentsLayout.direct_route())
	assert_between(ratio,1.4,2.5,"the bypass costs a real detour (%.2fx)" % ratio)
func test_the_direct_route_crosses_the_curtain_and_the_cool_route_never_does() -> void:
	await _descend()
	var crossed: bool = false
	for at: Vector2 in _samples(FurnaceVentsLayout.direct_route()): crossed = crossed or _exposed(at)
	assert_true(crossed,"the direct way east runs through a plume")
	for at: Vector2 in _samples(FurnaceVentsLayout.cool_route()): assert_false(_exposed(at),"no plume reaches the bypass at %s" % at)
func test_every_open_point_in_the_gap_is_inside_a_plume() -> void:
	# The gap is a curtain only if there is no clear lane through it that the plumes miss.
	await _descend()
	var open: int = 0
	for x: float in [48050.0,48300.0,48550.0]:
		for y: float in range(9800,10560,20):
			var at: Vector2 = Vector2(x,y)
			if not game.saves.position_clear(at,0.0): continue
			open += 1
			assert_true(_exposed(at),"open water at %s is inside a plume" % at)
	assert_gt(open,10,"the gap has open water to cross")
func test_the_curtain_wall_is_solid_above_the_gap() -> void:
	await _descend()
	for y: float in [8600.0,9200.0,9600.0]: assert_false(game.saves.position_clear(Vector2(48300,y),0.0),"wall at %.0f" % y)
# ---------------------------------------------------------------- pulses
func test_curtain_vents_pulse_in_step_and_are_dangerous_only_in_warning_and_eruption() -> void:
	await _descend()
	var vents: Array[ThermalVent] = game.journey.vents_field.vents
	assert_eq(vents.size(),FurnaceVentsLayout.CURTAIN_VENTS.size())
	var gap: Vector2 = Vector2(48300,10200)
	for wanted: ThermalVentState.Phase in [ThermalVentState.Phase.QUIET,ThermalVentState.Phase.WARNING,ThermalVentState.Phase.ERUPTING,ThermalVentState.Phase.COOLING]:
		_to_phase(wanted)
		for vent: ThermalVent in vents: assert_eq(vent.model.phase(),wanted,"in step")
		var dangerous: bool = wanted in [ThermalVentState.Phase.WARNING,ThermalVentState.Phase.ERUPTING]
		assert_eq(game.journey.unsafe_at(gap),dangerous,"unsafe in phase %d" % wanted)
func test_an_eruption_damages_the_hull_in_the_gap_and_the_prompt_names_the_curtain() -> void:
	await _descend()
	game.submarine.global_position = Vector2(48300,10200)
	game.submarine.velocity = Vector2.ZERO
	_to_phase(ThermalVentState.Phase.WARNING)
	assert_string_contains(game.journey.hazard_prompt(),"HEAT CURTAIN")
	var hull: float = game.submarine.hull_system.hull
	game.submarine.set_simulation_enabled(true)
	for step: int in range(8): for vent: ThermalVent in game.journey.vents_field.vents: vent.advance(1.0)
	game.submarine.set_simulation_enabled(false)
	assert_lt(game.submarine.hull_system.hull,hull,"a full pulse in the gap costs hull")
	assert_true(String(game.submarine.hull_system.last_damage_source).begins_with("thermal/"),"the recovery card can name heat")
func test_the_curtain_is_inert_outside_the_vents_and_resets_on_continue() -> void:
	await _descend()
	assert_true(game.journey.vents_field.enabled)
	_to_phase(ThermalVentState.Phase.ERUPTING)
	assert_eq(game.saves.continue_expedition(),OK)
	assert_eq(game.journey.vents_field.vents[0].model.phase(),ThermalVentState.Phase.QUIET,"a restore starts a fresh cycle")
	game.submarine.global_position = FurnaceVentsLayout.SPAWN
	game.submarine.set_simulation_enabled(false)
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_false(game.journey.vents_field.enabled)
	for vent: ThermalVent in game.journey.vents_field.vents: assert_false(vent.enabled)
# ---------------------------------------------------------------- landmark and rates
func test_the_drill_string_is_drawn_in_the_vents_and_beyond_the_far_plain() -> void:
	await _descend()
	var drill: Line2D = game.journey.vents_layout.get_node("OrisonDrillString") as Line2D
	assert_not_null(drill)
	assert_true(drill.is_visible_in_tree())
	assert_gt(FurnaceVentsLayout.DRILL_STRING_X,FurnaceVentsLayout.FAR_PLAIN.x,"past the far plain")
	assert_lt(FurnaceVentsLayout.DRILL_STRING_X,float(FurnaceVentsLayout.CAMERA.end.x),"inside the zone")
func test_the_vents_use_their_own_rates_and_twilight_gets_its_own_back() -> void:
	await _descend()
	var pools: SubmarineResourceSystem = game.submarine.resource_system
	assert_eq(pools.configuration,ChapterJourney.VENTS_RESOURCES)
	var twilight: SubmarineResourceConfig = preload("res://resources/balance/twilight_resources.tres")
	assert_gt(ChapterJourney.VENTS_RESOURCES.battery_thrust_drain_per_second,twilight.battery_thrust_drain_per_second,"heat loads the cooling plant")
	assert_between(ChapterJourney.VENTS_RESOURCES.oxygen_drain_per_second,twilight.oxygen_drain_per_second,ChapterJourney.CAVES_RESOURCES.oxygen_drain_per_second,"oxygen is not this zone's main pressure")
	game.submarine.global_position = FurnaceVentsLayout.SPAWN
	assert_eq(game.saves.transfer_chapter("refit",true),OK)
	assert_eq(game.saves.transfer_chapter("twilight",false),OK)
	assert_eq(pools.configuration,twilight)
func test_a_full_tank_covers_several_round_trips_by_the_cool_route() -> void:
	# A tuning hypothesis, not a measurement: taking the safe way must never be what runs the tank dry.
	var tank: float = ChapterJourney.VENTS_RESOURCES.max_oxygen/ChapterJourney.VENTS_RESOURCES.oxygen_drain_per_second
	var motion: SubmarineMotion = preload("res://resources/balance/expedition_motion.tres")
	var round_trip: float = 2.0*TunnelProfile.length(FurnaceVentsLayout.cool_route())/motion.maximum_speed
	assert_between(tank/round_trip,4.0,20.0,"tank %.0f s, cool round trip at top speed %.0f s" % [tank,round_trip])
