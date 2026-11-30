class_name LumenGardensSite
extends Node2D
## LG-3: Mara's air pocket and the garden records. Registers the three gardens records with the real scan gate (each
## scan is an atomic checkpoint), shows each record's text through Wick (who is never held by the radio silence),
## lists completed records in the expedition log, and draws the air pocket: a dome lit from inside, read by its shape
## and ring as well as its light. PLACEHOLDER shapes; no asset was invented.
var scene: ShelfPrototype
var journey: ChapterJourney
var enabled: bool = false
var _previous_gate: Callable
var _contrast: bool = false
func setup(game: ShelfPrototype,owner_journey: ChapterJourney) -> void:
	scene = game
	journey = owner_journey
	z_index = 1
	_previous_gate = scene.research.completion_gate
	scene.research.completion_gate = _scan_gate
	scene.research.scan_completed.connect(_scanned)
	scene.settings.settings_changed.connect(_preferences)
	_preferences()
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	for id: StringName in LumenGardensData.ids():
		var target: ScientificScanTarget = scene.region.get_node_or_null(String(id)) as ScientificScanTarget
		if target!=null: target.scan_enabled = value
	queue_redraw()
func is_required_done() -> bool:
	return scene.research.is_completed(LumenGardensData.REQUIRED)
func _scan_gate(id: StringName) -> Error:
	if not LumenGardensData.knows(id): return _previous_gate.call(id) if _previous_gate.is_valid() else OK
	if not enabled or not scene.submarine.scanner._in_range(id): return ERR_UNAVAILABLE
	var proposed: Array[StringName] = scene.research.completed_ids()
	proposed.append(id)
	return scene.saves.commit_research_checkpoint(proposed)
func _scanned(id: StringName) -> void:
	if not enabled or not LumenGardensData.knows(id): return
	var item: Dictionary = LumenGardensData.record(id)
	scene.revision.ui.notifications.enqueue(String(id),String(item.text),String(item.source))
	queue_redraw()
	journey.refresh()
func entries() -> Array[NarrativeEntry]:
	var result: Array[NarrativeEntry] = []
	for item: Dictionary in LumenGardensData.records():
		if not scene.research.is_completed(StringName(item.id)): continue
		var entry: NarrativeEntry = NarrativeEntry.new()
		entry.stable_id = StringName(item.id)
		entry.title = item.title
		entry.text = item.text
		result.append(entry)
	return result
## Where each record is drawn. Every gardens record has a marker, so the sonar darkness (LG-2) reveals it where a ping's
## echo or the headlight reaches, as it reveals Lantern-1 on the plain (Codex on #89: the optional sites had none).
static func markers() -> Dictionary[StringName,Vector2]:
	var result: Dictionary[StringName,Vector2] = {}
	for item: Dictionary in LumenGardensData.records(): result[StringName(item.id)] = item.at
	return result
func _preferences() -> void:
	_contrast = bool(scene.settings.snapshot().accessibility.get("high_contrast",false))
	queue_redraw()
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	var pale: Color = Color(1,1,1,0.95) if _contrast else Color(0.85,0.9,0.8,0.9)
	var width: float = 5.0 if _contrast else 3.0
	var at: Vector2 = LumenGardensData.DOME_AT
	# A half-dome on the floor with a lit interior and a ring: the shape reads without the light.
	draw_arc(at,LumenGardensData.DOME_RADIUS,PI,TAU,40,pale,width)
	draw_line(at+Vector2(-LumenGardensData.DOME_RADIUS,0),at+Vector2(LumenGardensData.DOME_RADIUS,0),pale,width)
	draw_circle(at+Vector2(0,-120),70.0,Color(1.0,0.9,0.6,0.55))
	draw_arc(at+Vector2(0,-120),90.0,0.0,TAU,32,pale,width)
	# The recorder's place inside, marked once it is recorded.
	if scene!=null and is_required_done(): draw_rect(Rect2(at+Vector2(-20,-60),Vector2(40,40)),pale,false,width)
	var found: Dictionary[StringName,Vector2] = markers()
	# The reef terrace: level steps, each cut to the same height. Shape, not colour, identifies it.
	var terrace: Vector2 = found[LumenGardensData.TERRACE]
	for step: int in range(3):
		var y: float = 40.0-step*28.0
		draw_line(terrace+Vector2(-130+step*40,y),terrace+Vector2(130-step*40,y),pale,width)
		draw_line(terrace+Vector2(-130+step*40,y),terrace+Vector2(-130+step*40,y+28.0),pale,width)
	# The seed-pod drift: a loose cluster of ringed pods, each with a point of light.
	var drift: Vector2 = found[LumenGardensData.SEED_DRIFT]
	for pod: int in range(6):
		var at_pod: Vector2 = drift+Vector2(cos(pod*1.7)*70.0,sin(pod*1.3)*45.0)
		draw_arc(at_pod,14.0,0.0,TAU,16,pale,width*0.7)
		draw_circle(at_pod,4.0,Color(1.0,0.9,0.6,0.9))
