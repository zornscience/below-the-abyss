class_name HalvardTrenchTethys
extends Node2D
## HT-4: Tethys follows you down, and Crane (brief decisions D and G). Two Tethys drones patrol bounded sections of
## the trench (the creature navigation grid is capped at 1,024 cells, so a 3 km trench cannot be one grid); they are
## the avoid-only FV-3 drones, reused. How they arrive follows the hull (decision D): with the Tethys hull's beacon
## they are already active when Lantern-2 arrives; without it they arrive behind, from above, once Lantern-2 passes
## 9,000 m. Wick says which, and never names the beacon. Past 9,200 m Crane's deep sub descends the trench and parks
## on the floor beside the seam; her voice reaches Lantern-2 on the local channel, which the radio silence lets
## through. Her parked sub is an optional evidence record. Reduced motion parks the sub at once. Never saved: the
## visit's state is derived from the hull and the depth. PLACEHOLDER ART; DRAFT TEXT.
const PROFILES: Array[RiftStalkerProfile] = [preload("res://resources/creatures/tethys_trench_drone_upper.tres"),preload("res://resources/creatures/tethys_trench_drone_lower.tres")]
const BEHIND_DEPTH: float = 9000.0
const CRANE_DEPTH: float = 9200.0
const CRANE_SECONDS: float = 30.0
const CRANE_TOP: Vector2 = Vector2(74400,33200)
## Crane's voice on the hydrophone, allowed through the radio silence in the trench (decision H).
const CRANE_SOURCE: String = "Crane (hydrophone)"
const LINE_BEACON: String = "Wick: Tethys drones. Already here, waiting at the anchor. I do not know how they found us so fast."
const LINE_BEHIND: String = "Wick: Something is coming down the trench above us. Tethys drones. They followed our route."
const LINE_CRANE: String = "Crane: Lantern-2. I wondered when you would catch up. The Heart is below us, and Tethys is going to have it. Stay out of the way and you can still go home."
const LINE_PARKED: String = "Wick: Crane's sub has settled on the floor beside the seam. If we scan it, we have her hull and her voice on record."
var scene: ShelfPrototype
var journey: ChapterJourney
var drones: FurnaceDrones
var enabled: bool = false
## &"beacon" or &"behind" for this visit.
var route: StringName = &"behind"
var arrived: bool = false
## Crane's descent: below 0 not started, 0 to 1 descending, 1 parked.
var crane_t: float = -1.0
var _static: bool = false
var _contrast: bool = false
static func route_for(story: StoryState) -> StringName:
	return &"beacon" if LumenGardensHull.beacon(story) else &"behind"
func setup(game: ShelfPrototype,owner_journey: ChapterJourney) -> void:
	scene = game
	journey = owner_journey
	z_index = 1
	drones = FurnaceDrones.new()
	add_child(drones)
	var own: Array[RiftStalkerProfile] = PROFILES.duplicate()
	drones.setup(scene,self,own,"trench-drone")
	drones.warning_id = "trench-drone-warning"
	scene.settings.settings_changed.connect(_preferences)
	_preferences()
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	set_process(value)
	if not value: drones.set_enabled(false)
## Start the visit: the route from the hull, nothing arrived, Crane not yet seen. Lines renewed for the visit.
func configure() -> void:
	route = route_for(scene.story)
	arrived = false
	crane_t = -1.0
	for id: String in ["trench-tethys-arrival","trench-crane","trench-crane-parked"]: scene.revision.ui.notifications.renew(id)
	drones.set_enabled(false)
	if route==&"beacon": _arrive()
	queue_redraw()
func _arrive() -> void:
	arrived = true
	drones.set_enabled(true)
	scene.revision.ui.notifications.enqueue("trench-tethys-arrival",LINE_BEACON if route==&"beacon" else LINE_BEHIND,"Wick")
func crane_parked() -> bool:
	return crane_t>=1.0
func crane_position() -> Vector2:
	return CRANE_TOP.lerp(HalvardTrenchData.CRANE_PARK,clampf(crane_t,0.0,1.0))
func step(delta: float) -> void:
	if not enabled: return
	var depth: float = scene.region.depth_at_world(scene.submarine.global_position)
	if not is_finite(depth): return
	if not arrived and route==&"behind" and depth>=BEHIND_DEPTH: _arrive()
	if crane_t<0.0 and depth>=CRANE_DEPTH:
		crane_t = 1.0 if _static else 0.0
		scene.revision.ui.notifications.enqueue("trench-crane",LINE_CRANE,CRANE_SOURCE)
		if crane_parked(): scene.revision.ui.notifications.enqueue("trench-crane-parked",LINE_PARKED,"Wick")
	elif crane_t>=0.0 and not crane_parked():
		crane_t = minf(1.0,crane_t+delta/CRANE_SECONDS)
		if crane_parked(): scene.revision.ui.notifications.enqueue("trench-crane-parked",LINE_PARKED,"Wick")
	queue_redraw()
func _process(delta: float) -> void:
	if scene!=null and scene.submarine.is_physics_processing(): step(delta)
func _preferences() -> void:
	var accessibility: Dictionary = scene.settings.snapshot().accessibility
	_static = bool(accessibility.get("reduced_motion",false))
	_contrast = bool(accessibility.get("high_contrast",false))
	# Reduced motion switched on mid-descent parks her at once, with the same line as an ordinary arrival (Codex on #98).
	if _static and crane_t>=0.0 and not crane_parked():
		crane_t = 1.0
		scene.revision.ui.notifications.enqueue("trench-crane-parked",LINE_PARKED,"Wick")
	queue_redraw()
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	if crane_t<0.0: return
	# Crane's deep sub: a long hull, a fin and a running light. The Tethys hull shape, not a colour, identifies it.
	var at: Vector2 = crane_position()
	var hull: Color = Color(1,1,1,0.95) if _contrast else Color(0.85,0.75,0.55,0.9)
	var width: float = 5.0 if _contrast else 3.0
	draw_rect(Rect2(at+Vector2(-120,-28),Vector2(240,56)),hull,false,width)
	draw_line(at+Vector2(-40,-28),at+Vector2(-20,-70),hull,width)
	draw_line(at+Vector2(-20,-70),at+Vector2(30,-28),hull,width)
	draw_circle(at+Vector2(115,0),10.0,Color(1.0,0.6,0.2,0.9))
