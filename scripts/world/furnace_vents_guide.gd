class_name FurnaceVentsGuide
extends Node2D
## FV-4: the memory-crystal payoff (Story Bible p. 6: leave it, and "the first guide lights appear in the
## next zone"). A left crystal lights the cool bypass, the safe way past the heat curtain. A taken crystal
## leaves no lights and one Keeper line. Optional: nothing requires the lights and nothing gates on them.
## Derived from the saved decision, so there is no save field. Presentation only. TEXT IS DRAFT.
const SPACING: float = 1400.0
const TEXT: Dictionary = {
	&"listeners":"Wick: Lights below the shelf, low and steady, in the cooler water. Not ours, and not the animal from the shelf.\n\nOkafor: You left the crystal where it was. Someone noticed.",
	&"keepers":"Wick: No lights here. Twice now something has gone dark when we came close.\n\nOkafor: The crystal. Whoever kept it knows it is gone."}
var scene: ShelfPrototype
var _lights: PackedVector2Array = waypoints()
var _time: float = 0.0
var _static: bool = false
var _contrast: bool = false
## Evenly spaced points along the cool bypass, ending in the far plain.
static func waypoints() -> PackedVector2Array:
	var route: PackedVector2Array = FurnaceVentsLayout.cool_route()
	var result: PackedVector2Array = []
	var travelled: float = 0.0
	var next: float = SPACING
	for index: int in range(route.size()-1):
		var length: float = route[index].distance_to(route[index+1])
		if length<0.001: continue
		while travelled+length>=next:
			result.append(route[index].lerp(route[index+1],(next-travelled)/length))
			next += SPACING
		travelled += length
	return result
static func variant(story: StoryState) -> StringName:
	if story.has_decision(DrownedCavesData.CRYSTAL_LEAVE): return &"listeners"
	if story.has_decision(DrownedCavesData.CRYSTAL_TAKE): return &"keepers"
	return &""
static func available(story: StoryState) -> bool:
	return variant(story)==&"listeners"
static func reaction(story: StoryState) -> String:
	return String(TEXT.get(variant(story),""))
func setup(game: ShelfPrototype) -> void:
	scene = game
	z_index = 2
	scene.settings.settings_changed.connect(_preferences)
	_preferences()
	set_enabled(false)
func lights() -> PackedVector2Array:
	return _lights
func set_enabled(value: bool) -> void:
	visible = value
	set_process(value)
func _preferences() -> void:
	var accessibility: Dictionary = scene.settings.snapshot().accessibility
	_static = bool(accessibility.get("reduced_motion",false)) or bool(accessibility.get("reduced_flashing",false))
	_contrast = bool(accessibility.get("high_contrast",false))
	modulate.a = 1.0
	queue_redraw()
func is_steady() -> bool:
	return _static
func _process(delta: float) -> void:
	if _static:
		modulate.a = 1.0
		return
	_time += delta
	# The same slow swell as the cave guide: about 0.3 Hz, never a flash.
	modulate.a = 0.85+0.15*sin(_time*1.8)
func _draw() -> void:
	var glow: Color = Color(0.6,0.85,1.0)
	for at: Vector2 in _lights:
		draw_circle(at,80.0,Color(glow,0.10))
		draw_circle(at,40.0,Color(glow,0.22))
		draw_circle(at,12.0,Color(0.92,0.97,1.0,0.95))
		draw_arc(at,56.0,0.0,TAU,40,Color(1,1,1,0.95) if _contrast else Color(glow,0.7),6.0 if _contrast else 3.0)
