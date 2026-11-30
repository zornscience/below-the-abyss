class_name TwilightVisibility
extends Node
## One screen pass; cached collision outlines. Never changes gameplay eligibility.
## HP-2: the same darkness covers the Hollow Plain, with its own darker profile and its own outlines.
## LG-2: and the Lumen Gardens, lit, dim or dark by the Resonance tier read on arrival.
## HT-2: and the Halvard Trench, the darkest profile yet.
const TWILIGHT_PROFILE: TwilightVisibilityProfile = preload("res://resources/balance/twilight_visibility.tres")
const PLAIN_PROFILE: TwilightVisibilityProfile = preload("res://resources/balance/hollow_plain_visibility.tres")
const TRENCH_PROFILE: TwilightVisibilityProfile = preload("res://resources/balance/halvard_trench_visibility.tres")
## Indexed by StoryState.Tier: HOSTILE (dark), NEUTRAL (dim), LISTENER (lit).
const GARDENS_PROFILES: Array[TwilightVisibilityProfile] = [preload("res://resources/balance/lumen_gardens_dark_visibility.tres"),preload("res://resources/balance/lumen_gardens_dim_visibility.tres"),preload("res://resources/balance/lumen_gardens_lit_visibility.tres")]
var profile: TwilightVisibilityProfile = TWILIGHT_PROFILE
## Smoke-test seam: the release smoke clears this to prove the plain's darkness is wired.
var plain_enabled: bool = true
## Smoke-test seam: the release smoke clears this to prove the gardens' tier light is wired.
var gardens_enabled: bool = true
## Smoke-test seam: the release smoke clears this to prove the trench darkness is wired.
var trench_enabled: bool = true
var _source: Node2D
var scene: ShelfPrototype
var veil: CanvasLayer
var edges: CanvasLayer
var contours: Node2D
var headlight: SubmarineHeadlight
var material: ShaderMaterial
var edge_material: ShaderMaterial
var status: Label
var pings: PackedVector4Array = PackedVector4Array()
var speeds: PackedFloat32Array = PackedFloat32Array()
var starts: PackedFloat64Array = PackedFloat64Array()
var shaders: Array[ShaderMaterial] = []
var slot: int = 0
var reduced: bool = false
var _active: bool = false
var _epoch: int = 0
var _sample: float = 0.0
var _distance: float = INF
func setup(game: ShelfPrototype) -> Error:
	if not TWILIGHT_PROFILE.is_valid() or not PLAIN_PROFILE.is_valid() or not TRENCH_PROFILE.is_valid(): return ERR_INVALID_PARAMETER
	for gardens: TwilightVisibilityProfile in GARDENS_PROFILES:
		if not gardens.is_valid(): return ERR_INVALID_PARAMETER
	scene = game
	_source = scene.journey.layout
	for child: Node in scene.chapter.get_children():
		if child is SubmarineHeadlight: headlight = child as SubmarineHeadlight
	pings.resize(8)
	speeds.resize(8)
	starts.resize(8)
	material = ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/twilight_visibility.gdshader")
	edge_material = material.duplicate() as ShaderMaterial
	shaders = [material,edge_material]
	edge_material.set_shader_parameter("outline",true)
	veil = CanvasLayer.new()
	veil.layer = 1
	add_child(veil)
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.material = material
	veil.add_child(rect)
	edges = CanvasLayer.new()
	edges.layer = 2
	add_child(edges)
	contours = Node2D.new()
	edges.add_child(contours)
	rebuild_contours()
	scene.excavation.geometry_changed.connect(rebuild_contours)
	var hud_layer: CanvasLayer = CanvasLayer.new()
	hud_layer.layer = 3
	add_child(hud_layer)
	status = Label.new()
	status.position = Vector2(16,190)
	UiTypography.style(status,&"secondary")
	hud_layer.add_child(status)
	_epoch = scene.submarine.sonar._epoch
	scene.submarine.sonar.state_changed.connect(_sonar_state_changed)
	scene.settings.settings_changed.connect(_preferences)
	scene.submarine.sonar.pulse_emitted.connect(_ping)
	scene.saves.checkpoint_restored.connect(clear_echoes)
	_preferences()
	return OK
func _preferences() -> void:
	var preferences: Dictionary = scene.settings.snapshot().accessibility
	UiTypography.apply(status,preferences.ui_scale)
	reduced = preferences.get("darkness","standard")=="reduced" or preferences.high_contrast
	for shader: ShaderMaterial in shaders:
		shader.set_shader_parameter("ambient",profile.reduced_ambient if reduced else profile.ambient)
		shader.set_shader_parameter("reduced",reduced)
		shader.set_shader_parameter("passive_radius",profile.passive_radius)
		shader.set_shader_parameter("safety_radius",profile.safety_radius*(1.3 if reduced else 1.0))
		shader.set_shader_parameter("light_range",profile.headlight_range)
		shader.set_shader_parameter("cone_angle",profile.cone_half_angle)
		shader.set_shader_parameter("echo_gain",profile.calm_echo_gain if preferences.reduced_flashing else profile.echo_gain)
		shader.set_shader_parameter("duration",profile.reveal_seconds)
func _sonar_state_changed() -> void:
	if _epoch!=scene.submarine.sonar._epoch:
		_epoch = scene.submarine.sonar._epoch
		clear_echoes()
func clear_echoes() -> void:
	for index: int in range(8): speeds[index] = 0
## True in a region this darkness covers: the Twilight Shelf, the Hollow Plain (HP-2), the Lumen Gardens (LG-2) or the
## Halvard Trench (HT-2).
func covers() -> bool:
	return scene.journey.active() or (plain_enabled and scene.journey.plain()) or (gardens_enabled and scene.journey.gardens()) or (trench_enabled and scene.journey.trench())
## The layout whose outlines and transform the darkness follows.
func source() -> Node2D:
	if scene.journey.gardens(): return scene.journey.gardens_layout
	if scene.journey.trench(): return scene.journey.trench_layout
	return scene.journey.plain_layout if scene.journey.plain() else scene.journey.layout
## The profile for the covered region; in the gardens, the one for the tier read on arrival.
func wanted_profile() -> TwilightVisibilityProfile:
	if scene.journey.gardens(): return GARDENS_PROFILES[clampi(scene.journey.gardens_tier,0,GARDENS_PROFILES.size()-1)]
	if scene.journey.trench(): return TRENCH_PROFILE
	return PLAIN_PROFILE if scene.journey.plain() else TWILIGHT_PROFILE
## Switch profile and outlines when the covered region changes. Cheap when nothing changed.
func _follow_region() -> void:
	var wanted: Node2D = source()
	var look: TwilightVisibilityProfile = wanted_profile()
	if wanted==_source and look==profile: return
	var moved: bool = wanted!=_source
	_source = wanted
	profile = look
	if moved:
		clear_echoes()
		rebuild_contours()
	_preferences()
func _ping(event: AcousticEvent) -> void:
	if not covers(): return
	pings[slot] = Vector4(event.origin.x,event.origin.y,0,event.range_units)
	starts[slot] = event.simulation_time
	speeds[slot] = scene.submarine.sonar.pulse_speed(event.event_id)
	slot = (slot+1)%8
func _process(delta: float) -> void:
	if scene==null: return
	_follow_region()
	_active = covers() and (scene.get_node("WorldRoot") as Node2D).visible
	veil.visible = _active
	edges.visible = _active
	status.visible = _active and not status.text.is_empty()
	if not _active: return
	if scene.submarine.is_physics_processing():
		for index: int in range(8):
			if speeds[index]>0:
				pings[index].z = maxf(0,scene.submarine.sonar._time-starts[index])
				if pings[index].z>pings[index].w/speeds[index]+profile.reveal_seconds: speeds[index] = 0
	# Presentation samples the existing sonar simulation clock; pause freezes it.
	status.position = Vector2(16,scene.get_viewport().get_visible_rect().size.y-145)
	var canvas: Transform2D = scene.get_viewport().get_canvas_transform()
	contours.transform = canvas * _source.global_transform
	for shader: ShaderMaterial in shaders:
		var inverse: Transform2D = canvas.affine_inverse()
		shader.set_shader_parameter("screen_to_world",Transform3D(Basis(Vector3(inverse.x.x,inverse.x.y,0),Vector3(inverse.y.x,inverse.y.y,0),Vector3(0,0,1)),Vector3(inverse.origin.x,inverse.origin.y,0)))
		shader.set_shader_parameter("view_size",scene.get_viewport().get_visible_rect().size)
		shader.set_shader_parameter("vessel",scene.submarine.global_position)
		shader.set_shader_parameter("facing",scene.submarine.facing_direction())
		if headlight!=null and headlight.stops.size()==9: shader.set_shader_parameter("light_stops",headlight.stops)
		shader.set_shader_parameter("pings",pings)
		shader.set_shader_parameter("speeds",speeds)
	_sample += delta
	if _sample>=0.1:
		_sample = 0
		_distance = INF
		for index: int in range(16):
			var direction: Vector2 = Vector2.from_angle(TAU*index/16.0)
			var at: Vector2 = scene.submarine.global_position
			var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(at,at+direction*profile.safety_radius,1)
			var hit: Dictionary = scene.submarine.get_world_2d().direct_space_state.intersect_ray(query)
			if not hit.is_empty(): _distance = minf(_distance,at.distance_to(hit.position))
		# Only the safety cue is shown; sonar state already lives in the main HUD and the vision setting in Accessibility.
		status.text = "CLOSE TERRAIN %.0f units" % _distance if is_finite(_distance) else ""
		status.visible = not status.text.is_empty()

func rebuild_contours() -> void:
	for child: Node in contours.get_children():
		contours.remove_child(child)
		child.free()
	if _source==null: _source = scene.journey.layout
	for candidate: Node in _source.find_children("*","CollisionPolygon2D",true,false):
		var boundary: CollisionPolygon2D = candidate as CollisionPolygon2D
		if not boundary.get_parent() is StaticBody2D: continue
		var line: Line2D = Line2D.new()
		line.points = boundary.polygon
		line.transform = _source.global_transform.affine_inverse()*boundary.global_transform
		line.closed = true
		line.width = 2.0
		line.material = edge_material
		contours.add_child(line)
