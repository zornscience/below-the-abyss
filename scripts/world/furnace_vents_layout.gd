class_name FurnaceVentsLayout
extends Node2D
## Zone 4 graybox. FV-1 foundation, FV-2 navigation: an anchor plain, a curtain wall that hangs from the
## ceiling with a heat curtain in the gap beneath it, a cool bypass under the floor shelf, and an eastern
## plain that ends against a sealed wall where Orison's drill string hangs. Owns geometry only, never
## campaign progress. Depth is the shared world mapping (0.25 m per unit): about 2,100 to 2,950 m.
const SPAWN: Vector2 = Vector2(43600,8800)
const CAMERA: Rect2i = Rect2i(42000,8400,13800,3400)
## Open water in the eastern plain, past the curtain. FV-4 places Orison's data core here.
const FAR_PLAIN: Vector2 = Vector2(52500,9800)
## The heat curtain (FV-2): vents on the floor shelf under the curtain wall's gap. Their plumes overlap,
## so the gap is only safe between pulses. Positions are world space, on the shelf's top surface.
const CURTAIN_VENTS: Array[Vector2] = [Vector2(48100,10800),Vector2(48500,10800)]
const CURTAIN_PROFILE: ThermalVentProfile = preload("res://resources/hazards/furnace_heat_curtain.tres")
## Orison's drill string, the landmark: a lit vertical line beyond the far plain. Drawn, not solid.
const DRILL_STRING_X: float = 54300.0
## Rock masses, in order: the four bounds, the floor shelf over the bypass, the curtain wall.
const SHAPES: Array[Rect2] = [
	Rect2(41800,8200,14400,200),Rect2(41800,11800,14400,200),Rect2(41800,8200,200,3800),Rect2(55600,8200,300,3800),
	Rect2(44600,10800,9000,300),
	Rect2(48000,8400,600,1400)]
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
	# The landmark is a shape (a long vertical line with a lamp), not only a colour.
	var drill: Line2D = Line2D.new()
	drill.name = "OrisonDrillString"
	drill.points = PackedVector2Array([Vector2(DRILL_STRING_X,float(CAMERA.position.y)),Vector2(DRILL_STRING_X,10700.0)])
	drill.width = 26.0
	drill.default_color = Color(0.86,0.78,0.6,1)
	drill.z_index = -5
	add_child(drill)
	var lamp: Sprite2D = Sprite2D.new()
	lamp.name = "OrisonLamp"
	lamp.texture = preload("res://assets/art/painted/searchlight.png")
	lamp.position = Vector2(DRILL_STRING_X,10620.0)
	lamp.scale = Vector2.ONE*0.6
	lamp.modulate = Color(1,0.9,0.7,0.5)
	lamp.z_index = -4
	add_child(lamp)
	set_enabled(false)
static func contours() -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for index: int in range(SHAPES.size()):
		result.append(SunlitSurveyData.rough_contour(SunlitSurveyData._rect(SHAPES[index]),index+400))
	return result
## Anchor to the far plain through the gap under the curtain wall, in world space.
static func direct_route() -> PackedVector2Array:
	return PackedVector2Array([SPAWN,Vector2(46000,10200),Vector2(48300,10200),Vector2(50800,10200),FAR_PLAIN])
## Anchor to the far plain by the cool bypass under the floor shelf. Longer, and no vent on it.
static func cool_route() -> PackedVector2Array:
	return PackedVector2Array([SPAWN,Vector2(43300,10300),Vector2(43300,11450),Vector2(54600,11450),Vector2(54600,10300),FAR_PLAIN])
func set_enabled(value: bool) -> void:
	visible = value
	for body: GrayboxRock in bodies: body.collision_layer = 1 if value else 0
