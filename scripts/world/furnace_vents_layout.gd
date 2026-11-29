class_name FurnaceVentsLayout
extends Node2D
## Zone 4 graybox (FV-1 foundation): an anchor chamber and an open vent plain bounded by rock, with
## chimney columns and a sealed eastern wall where Orison will stand. Owns geometry only, never campaign
## progress. Depth is the shared world mapping (0.25 m per unit), so the plain reads about 2,100 to
## 2,700 m. Later issues add the heat curtain, drones, Orison and the drill; nothing here is a level.
const SPAWN: Vector2 = Vector2(43600,8800)
const CAMERA: Rect2i = Rect2i(42000,8400,13800,2400)
## Open water at the eastern end of the plain. FV-4 places Orison's drill head beyond this.
const FAR_PLAIN: Vector2 = Vector2(53000,9800)
## Rock masses, in order: the four bounds, then chimney columns rising from the floor.
const SHAPES: Array[Rect2] = [
	Rect2(41800,8200,14400,200),Rect2(41800,10800,14400,200),Rect2(41800,8200,200,2800),Rect2(55600,8200,300,2800),
	Rect2(45200,9900,500,900),
	Rect2(47800,9500,600,1300),
	Rect2(50600,9700,500,1100)]
var bodies: Array[GrayboxRock] = []
func configure(paint: ShaderMaterial) -> void:
	var water: Polygon2D = Polygon2D.new()
	water.polygon = SunlitSurveyData._rect(Rect2(CAMERA))
	water.texture = preload("res://assets/art/twilight/deep_water.png")
	var size: Vector2 = water.texture.get_size()
	water.uv = PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
	water.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Warmer and darker than the caves, so the zone reads differently without colour being the only cue.
	water.color = Color(0.5,0.4,0.36,1)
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
		result.append(SunlitSurveyData.rough_contour(SunlitSurveyData._rect(SHAPES[index]),index+400))
	return result
func set_enabled(value: bool) -> void:
	visible = value
	for body: GrayboxRock in bodies: body.collision_layer = 1 if value else 0
