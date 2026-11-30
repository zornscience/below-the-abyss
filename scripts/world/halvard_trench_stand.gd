class_name HalvardTrenchStand
extends Node2D
## HT-5: who stands with you (brief decision C). Read on arrival from the Zone 5 Warden decision and the tier read on
## arrival, and held for the visit; never saved.
## - Allied (the Warden was answered and the tier is Listener): Wardens and Listeners hold a line across the trench
##   where Ith begins, under the upper drone section. The drone below it never comes.
## - Hunted (the Warden was driven off, or the tier is Hostile): two Wardens rise out of Ith as avoid-only hazards
##   (decision F; no combat), and the Tethys drones hold station as an escort: Tethys clears your way.
## - Aside (everything else): the Vael keep out of it; the HT-4 drones are unchanged.
## Wick names which it is, so the cue is text and shape, never light or colour alone. PLACEHOLDER ART; DRAFT TEXT.
const ALLIED: StringName = &"allied"
const ASIDE: StringName = &"aside"
const HUNTED: StringName = &"hunted"
const WARDEN_PROFILES: Array[RiftStalkerProfile] = [preload("res://resources/creatures/trench_warden_upper.tres"),preload("res://resources/creatures/trench_warden_lower.tres")]
## The allied line: across the trench where Ith begins, below the upper drone section and above the lower one.
const LINE_Y: float = 36000.0
## The Tethys drone held behind the allied line (the lower section's).
const HELD_DRONE: int = 1
const LINES: Dictionary[StringName,String] = {
	ALLIED:"Wick: The Wardens have come out of Ith, and the Listeners with them. They are holding a line across the trench below the drones. Nothing from Tethys is getting past it.",
	ASIDE:"Wick: Ith is watching us and doing nothing. The Vael are keeping out of this, whatever happens to us.",
	HUNTED:"Wick: Wardens, rising out of Ith, and they are coming for us. The Tethys drones are leaving us alone. They are clearing our way. Keep away from the Wardens; nothing we carry will stop one."}
const WARNING: String = "Wick: A Warden has our position. It cannot be hurt and it will not be scared off. Break line of sight, keep moving, and keep the sonar quiet near Ith."
var scene: ShelfPrototype
var journey: ChapterJourney
var wardens: FurnaceDrones
var enabled: bool = false
var stand: StringName = ASIDE
var _contrast: bool = false
## Decision C. The tier is the one read on arrival (journey.trench_tier).
static func allegiance(story: StoryState,tier: StoryState.Tier) -> StringName:
	if story.has_decision(HollowPlainWarden.ANSWER) and tier==StoryState.Tier.LISTENER: return ALLIED
	if story.has_decision(HollowPlainWarden.DRIVE_OFF) or tier==StoryState.Tier.HOSTILE: return HUNTED
	return ASIDE
func setup(game: ShelfPrototype,owner_journey: ChapterJourney) -> void:
	scene = game
	journey = owner_journey
	z_index = 1
	wardens = FurnaceDrones.new()
	add_child(wardens)
	var own: Array[RiftStalkerProfile] = WARDEN_PROFILES.duplicate()
	wardens.setup(scene,self,own,"trench-warden",preload("res://scripts/ai/hunting_warden.gd"))
	wardens.warning_id = "trench-warden-warning"
	wardens.warning_text = WARNING
	wardens.notice = "! WARDEN"
	scene.settings.settings_changed.connect(_preferences)
	_preferences()
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	if not value:
		wardens.set_enabled(false)
		var none: Array[int] = []
		journey.trench_tethys.drones.set_posture(false,none)
## Start the visit: after HalvardTrenchTethys.configure(), so the drones it set up take this stand's posture.
func configure() -> void:
	stand = allegiance(scene.story,journey.trench_tier)
	scene.revision.ui.notifications.renew("trench-stand")
	scene.revision.ui.notifications.enqueue("trench-stand",LINES[stand],"Wick")
	wardens.set_enabled(stand==HUNTED)
	var held: Array[int] = []
	if stand==ALLIED: held.append(HELD_DRONE)
	journey.trench_tethys.drones.set_posture(stand==HUNTED,held)
	queue_redraw()
func _preferences() -> void:
	_contrast = bool(scene.settings.snapshot().accessibility.get("high_contrast",false))
	queue_redraw()
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	if stand!=ALLIED: return
	# The line: Warden silhouettes nose to tail across the trench, with Listener lights between them. Shape first.
	var pale: Color = Color(1,1,1,0.95) if _contrast else Color(0.62,0.85,0.78,0.9)
	var width: float = 5.0 if _contrast else 3.0
	var left: float = HalvardTrenchLayout.SHAPES[0].end.x+120.0
	var right: float = HalvardTrenchLayout.SHAPES[1].position.x-120.0
	var count: int = 6
	for index: int in range(count):
		var at: Vector2 = Vector2(lerpf(left,right,(index+0.5)/count),LINE_Y)
		draw_colored_polygon(PackedVector2Array([at+Vector2(-34,0),at+Vector2(-10,-12),at+Vector2(30,-6),at+Vector2(40,0),at+Vector2(30,6),at+Vector2(-10,12)]),pale)
		draw_line(at+Vector2(-6,-12),at+Vector2(6,-26),pale,width)
		if index<count-1: draw_circle(at+Vector2((right-left)/count*0.5,-30),10.0,Color(0.7,1.0,0.9,0.8))
	draw_dashed_line(Vector2(left,LINE_Y+40),Vector2(right,LINE_Y+40),pale,width,24.0)
