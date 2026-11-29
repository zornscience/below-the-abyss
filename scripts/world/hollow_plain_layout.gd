class_name HollowPlainLayout
extends Node2D
## Zone 5 graybox (HP-1 foundation): an anchor and a long, nearly flat abyssal plain with a few low mounds,
## ending against a sealed eastern wall where the Warden will stand (HP-4). Owns geometry only, never campaign
## progress. Depth is the shared world mapping (0.25 m per unit), so the plain reads about 4,100 to 4,800 m.
const SPAWN: Vector2 = Vector2(43600,16800)
const CAMERA: Rect2i = Rect2i(42000,16400,13800,2800)
## Open water at the far end of the plain. HP-4 places the Warden beyond this.
const FAR_END: Vector2 = Vector2(53000,18200)
## Rock masses, in order: the four bounds, then low mounds on the floor.
const SHAPES: Array[Rect2] = [
	Rect2(41800,16200,14400,200),Rect2(41800,19200,14400,200),Rect2(41800,16200,200,3200),Rect2(55600,16200,300,3200),
	Rect2(46200,18800,900,400),
	Rect2(49400,18700,1200,500),
	Rect2(52000,18900,700,300)]
var bodies: Array[GrayboxRock] = []
func configure(paint: ShaderMaterial) -> void:
	var water: Polygon2D = Polygon2D.new()
	water.polygon = SunlitSurveyData._rect(Rect2(CAMERA))
	water.texture = preload("res://assets/art/twilight/deep_water.png")
	var size: Vector2 = water.texture.get_size()
	water.uv = PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
	water.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# The darkest water yet; the darkness itself is HP-2's sonar veil, so this tint is not the only cue.
	water.color = Color(0.22,0.24,0.3,1)
	water.z_index = -20
	add_child(water)
	for polygon: PackedVector2Array in contours():
		var body: GrayboxRock = preload("res://scenes/props/graybox_rock.tscn").instantiate() as GrayboxRock
		body.outline = polygon
		body.draw_outline = false
		add_child(body)
		(body.get_node("Silhouette") as Polygon2D).material = paint
		bodies.append(body)
	var anchor: Sprite2D = Sprite2D.new()
	anchor.texture = preload("res://assets/art/sunlit/service_cradle.png")
	anchor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	anchor.position = SPAWN+Vector2(0,120)
	anchor.scale = Vector2.ONE*220.0/anchor.texture.get_width()
	add_child(anchor)
	set_enabled(false)
static func contours() -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for index: int in range(SHAPES.size()):
		result.append(SunlitSurveyData.rough_contour(SunlitSurveyData._rect(SHAPES[index]),index+500))
	return result
func set_enabled(value: bool) -> void:
	visible = value
	for body: GrayboxRock in bodies: body.collision_layer = 1 if value else 0
