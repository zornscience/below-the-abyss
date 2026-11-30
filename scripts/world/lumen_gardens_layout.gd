class_name LumenGardensLayout
extends Node2D
## Zone 6 graybox (LG-1 foundation): an anchor and a broad basin of low cultivated terraces, closed to the east
## where Mara's air pocket will stand (LG-3). Owns geometry only, never campaign progress. Depth is the shared world
## mapping (0.25 m per unit), so the gardens read about 6,200 to 7,000 m. The tier-driven light is LG-2's.
const SPAWN: Vector2 = Vector2(59600,24900)
const CAMERA: Rect2i = Rect2i(58000,24600,12000,3200)
## Open water at the far end of the gardens. LG-3 places Mara's air pocket here.
const FAR_END: Vector2 = Vector2(68200,26400)
## Rock masses, in order: the four bounds, then terraces on the floor and one overhang.
const SHAPES: Array[Rect2] = [
	Rect2(57800,24400,12400,200),Rect2(57800,27800,12400,200),Rect2(57800,24400,200,3600),Rect2(69800,24400,300,3600),
	Rect2(60600,27300,1600,500),
	Rect2(63400,27000,1400,800),
	Rect2(66400,27200,1200,600),
	Rect2(64800,24600,900,500)]
var bodies: Array[GrayboxRock] = []
func configure(paint: ShaderMaterial) -> void:
	var water: Polygon2D = Polygon2D.new()
	water.polygon = SunlitSurveyData._rect(Rect2(CAMERA))
	water.texture = preload("res://assets/art/twilight/deep_water.png")
	var size: Vector2 = water.texture.get_size()
	water.uv = PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
	water.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Warm-tinted deep water. PLACEHOLDER: the living light that defines the zone arrives with LG-2.
	water.color = Color(0.26,0.3,0.34,1)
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
		result.append(SunlitSurveyData.rough_contour(SunlitSurveyData._rect(SHAPES[index]),index+600))
	return result
func set_enabled(value: bool) -> void:
	visible = value
	for body: GrayboxRock in bodies: body.collision_layer = 1 if value else 0
