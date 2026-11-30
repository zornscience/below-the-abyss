class_name HalvardTrenchLayout
extends Node2D
## Zone 7 graybox (HT-1 foundation): an anchor at the trench lip and a vertical shaft between two walls, with ledges
## stepping down both sides where Ith will be grown (HT-3), closed by the trench floor where the Cradle's entrance
## will be (HT-3). The zone is descended, not crossed (brief decision A). Owns geometry only, never campaign progress.
## Depth is the shared world mapping (0.25 m per unit), so the trench reads about 8,250 to 10,650 m.
const SPAWN: Vector2 = Vector2(73600,33000)
const CAMERA: Rect2i = Rect2i(72000,32600,3200,10800)
## Open water just above the trench floor. HT-3 places the Cradle's entrance here.
const FAR_END: Vector2 = Vector2(73600,42600)
## Rock masses, in order: the walls, the lip, the floor, then ledges alternating down the walls.
const SHAPES: Array[Rect2] = [
	Rect2(71800,32400,300,11100),Rect2(75000,32400,300,11100),Rect2(71800,32400,3500,200),Rect2(71800,43200,3500,300),
	Rect2(72100,35000,900,300),
	Rect2(74100,36800,900,300),
	Rect2(72100,38600,900,300),
	Rect2(74100,40400,900,300)]
var bodies: Array[GrayboxRock] = []
func configure(paint: ShaderMaterial) -> void:
	var water: Polygon2D = Polygon2D.new()
	water.polygon = SunlitSurveyData._rect(Rect2(CAMERA))
	water.texture = preload("res://assets/art/twilight/deep_water.png")
	var size: Vector2 = water.texture.get_size()
	water.uv = PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
	water.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# The coldest, darkest water yet. PLACEHOLDER: hadal darkness and pressure are HT-2's.
	water.color = Color(0.18,0.2,0.26,1)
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
		result.append(SunlitSurveyData.rough_contour(SunlitSurveyData._rect(SHAPES[index]),index+700))
	return result
func set_enabled(value: bool) -> void:
	visible = value
	for body: GrayboxRock in bodies: body.collision_layer = 1 if value else 0
