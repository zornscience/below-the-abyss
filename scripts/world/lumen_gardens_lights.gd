class_name LumenGardensLights
extends Node2D
## LG-2: the gardens answer the Resonance tier read on arrival (brief decisions C and LG-2). Small drawn Vael lights
## drift toward the vessel (Listener), keep their distance (Neutral) or scatter and go out (Hostile). The cue is never
## light alone: the lights move, and Wick says what is happening on arrival. Presentation only: no save data, no
## collision, no gameplay effect. Reduced motion holds every light still (Hostile lights are simply gone).
## PLACEHOLDER shapes drawn in code; no asset was invented.
const COUNT: int = 18
const SEED: int = 6
const NEAR: float = 160.0
const DISTANCE: float = 520.0
const REACH: float = 900.0
const SPEED: float = 40.0
const FADE_SECONDS: float = 4.0
var scene: ShelfPrototype
var enabled: bool = false
var tier: int = StoryState.Tier.NEUTRAL
var homes: PackedVector2Array = PackedVector2Array()
var positions: PackedVector2Array = PackedVector2Array()
var _fade: float = 1.0
var _static: bool = false
var _contrast: bool = false
var _time: float = 0.0
func setup(game: ShelfPrototype) -> void:
	scene = game
	z_index = 1
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = SEED
	for index: int in range(COUNT):
		var rect: Rect2 = Rect2(LumenGardensLayout.CAMERA).grow_individual(-800,-400,-800,-900)
		homes.append(Vector2(random.randf_range(rect.position.x,rect.end.x),random.randf_range(rect.position.y,rect.end.y)))
	scene.settings.settings_changed.connect(_preferences)
	_preferences()
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	set_process(value)
## Start the visit with the tier read on arrival. Positions return home; Hostile lights begin fully lit, then fade.
func configure(value: int) -> void:
	tier = value
	positions = homes.duplicate()
	_fade = 1.0
	_time = 0.0
	if _static and tier==StoryState.Tier.HOSTILE: _fade = 0.0
	queue_redraw()
func behaviour() -> StringName:
	match tier:
		StoryState.Tier.LISTENER: return &"approach"
		StoryState.Tier.HOSTILE: return &"scatter"
	return &"keep_distance"
## Lights still showing (a Hostile visit ends with none).
func visible_count() -> int:
	return 0 if not enabled or _fade<=0.0 else positions.size()
func nearest_distance(at: Vector2) -> float:
	var best: float = INF
	for point: Vector2 in positions: best = minf(best,point.distance_to(at))
	return best
func _preferences() -> void:
	var accessibility: Dictionary = scene.settings.snapshot().accessibility
	_static = bool(accessibility.get("reduced_motion",false))
	_contrast = bool(accessibility.get("high_contrast",false))
	if _static and tier==StoryState.Tier.HOSTILE: _fade = 0.0
	queue_redraw()
func step(delta: float) -> void:
	if not enabled or delta<=0.0: return
	_time += delta
	if tier==StoryState.Tier.HOSTILE: _fade = maxf(0.0,_fade-delta/FADE_SECONDS)
	if _static:
		queue_redraw()
		return
	var vessel: Vector2 = scene.submarine.global_position
	for index: int in range(positions.size()):
		var point: Vector2 = positions[index]
		var away: Vector2 = point-vessel
		var gap: float = away.length()
		var direction: Vector2 = away/gap if gap>0.001 else Vector2.UP
		match tier:
			StoryState.Tier.LISTENER:
				if gap<REACH and gap>NEAR: point -= direction*minf(SPEED*delta,gap-NEAR)
			StoryState.Tier.HOSTILE:
				point += direction*SPEED*2.0*delta
			_:
				if gap<DISTANCE: point += direction*minf(SPEED*delta,DISTANCE-gap)
		positions[index] = point
	queue_redraw()
func _process(delta: float) -> void:
	if scene!=null and scene.submarine.is_physics_processing(): step(delta)
func _draw() -> void:
	if _fade<=0.0: return
	var glow: Color = Color(1,1,1,0.95*_fade) if _contrast else Color(0.6,1.0,0.85,0.9*_fade)
	var width: float = 4.0 if _contrast else 2.0
	for index: int in range(positions.size()):
		var pulse: float = 1.0 if _static else 0.8+0.2*sin(_time*2.0+index)
		draw_circle(positions[index],8.0*pulse,glow)
		draw_arc(positions[index],16.0,0.0,TAU,20,Color(glow,0.5*_fade),width)
