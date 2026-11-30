class_name HalvardTrenchPressure
extends Node
## HT-2: the hadal pressure cue. The first time in each visit that Lantern-2 passes each authored depth, Wick says
## what the hull is doing. The cue is words, not colour or sound alone, and sits beside the existing close-terrain
## cue of the sonar darkness. Presentation only: pressure damage stays with the existing depth rating, which the
## 11,000 m fit already covers. DRAFT TEXT.
const MARKS: Array[float] = [9000.0,10000.0]
const LINES: Array[String] = [
	"Wick: Nine thousand metres. The hull is creaking. That is normal at this depth. I am telling you so that you know I am listening to it.",
	"Wick: Ten thousand metres. Every seam is talking now. We are still inside the rating. Ith should be above us."]
var scene: ShelfPrototype
var enabled: bool = false
var passed: Array[float] = []
func setup(game: ShelfPrototype) -> void:
	scene = game
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	set_process(value)
## A new visit: every mark can be spoken again (as the gardens' per-visit lines, renewed on the radio).
func reset_visit() -> void:
	passed.clear()
	for index: int in range(MARKS.size()): scene.revision.ui.notifications.renew(line_id(index))
static func line_id(index: int) -> String:
	return "trench-depth-%d" % int(MARKS[index])
func step() -> void:
	if not enabled: return
	var depth: float = scene.region.depth_at_world(scene.submarine.global_position)
	if not is_finite(depth): return
	for index: int in range(MARKS.size()):
		if depth>=MARKS[index] and MARKS[index] not in passed:
			passed.append(MARKS[index])
			scene.revision.ui.notifications.enqueue(line_id(index),LINES[index],"Wick")
func _process(_delta: float) -> void:
	if scene!=null and scene.submarine.is_physics_processing(): step()
