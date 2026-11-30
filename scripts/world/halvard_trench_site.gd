class_name HalvardTrenchSite
extends Node2D
## HT-3: Ith and the trench records. Registers the three trench records with the real scan gate (each scan is an
## atomic checkpoint), shows each record's text through Wick, lists completed records in the expedition log, and draws
## Ith on the ledges of both walls and the warm seam on the floor. Ith's windows are lit by the tier read on arrival:
## many and steady (Listener), few (Neutral), none, with the doorways still drawn (Hostile). Shape, not light alone,
## identifies the city: arches and doorways are drawn at every tier. PLACEHOLDER shapes; no asset was invented.
var scene: ShelfPrototype
var journey: ChapterJourney
var enabled: bool = false
var _previous_gate: Callable
var _contrast: bool = false
var _static: bool = false
var _time: float = 0.0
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
	set_process(value)
	for id: StringName in HalvardTrenchData.ids():
		var target: ScientificScanTarget = scene.region.get_node_or_null(String(id)) as ScientificScanTarget
		if target!=null: target.scan_enabled = value
	queue_redraw()
func is_required_done() -> bool:
	return scene.research.is_completed(HalvardTrenchData.REQUIRED)
## How many of Ith's windows are lit for a tier: the city answers the vessel's history, as the gardens did.
static func lit_windows(tier: int) -> int:
	match tier:
		StoryState.Tier.LISTENER: return 6
		StoryState.Tier.HOSTILE: return 0
	return 2
## Where each record is drawn, so the sonar darkness reveals it where a ping's echo or the headlight reaches.
## The centre of one drawn Ith arch: the ledge index into HalvardTrenchLayout.SHAPES, then the arch on it (0 to 2).
## The terraces record sits on one, so the scan target is where the city is drawn (Codex on #97).
static func arch(ledge: int,index: int) -> Vector2:
	var shelf: Rect2 = HalvardTrenchLayout.SHAPES[ledge]
	return shelf.position+Vector2(120+index*260,-60)
## Every point the trench draws something a record can be scanned beside: the arches, the seam, the archive and
## Crane's parking place (drawn by HalvardTrenchTethys).
static func drawn_points() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for ledge: int in HalvardTrenchData.ITH_LEDGES:
		for index: int in range(3): points.append(arch(ledge,index))
	points.append(HalvardTrenchData.record(HalvardTrenchData.CRADLE_ENTRANCE).at)
	points.append(HalvardTrenchData.record(HalvardTrenchData.KEEPER_ARCHIVE).at)
	points.append(HalvardTrenchData.CRANE_PARK)
	return points
static func markers() -> Dictionary[StringName,Vector2]:
	var result: Dictionary[StringName,Vector2] = {}
	for item: Dictionary in HalvardTrenchData.records(): result[StringName(item.id)] = item.at
	return result
func _scan_gate(id: StringName) -> Error:
	if not HalvardTrenchData.knows(id): return _previous_gate.call(id) if _previous_gate.is_valid() else OK
	if not enabled or not scene.submarine.scanner._in_range(id): return ERR_UNAVAILABLE
	# HT-4: Crane's sub can be recorded only once it has parked on the floor.
	if id==HalvardTrenchData.CRANE_SUB and (journey.trench_tethys==null or not journey.trench_tethys.crane_parked()): return ERR_UNAVAILABLE
	var proposed: Array[StringName] = scene.research.completed_ids()
	proposed.append(id)
	return scene.saves.commit_research_checkpoint(proposed)
func _scanned(id: StringName) -> void:
	if not enabled or not HalvardTrenchData.knows(id): return
	var item: Dictionary = HalvardTrenchData.record(id)
	scene.revision.ui.notifications.enqueue(String(id),String(item.text),String(item.source))
	queue_redraw()
	journey.refresh()
func entries() -> Array[NarrativeEntry]:
	var result: Array[NarrativeEntry] = []
	for item: Dictionary in HalvardTrenchData.records():
		if not scene.research.is_completed(StringName(item.id)): continue
		var entry: NarrativeEntry = NarrativeEntry.new()
		entry.stable_id = StringName(item.id)
		entry.title = item.title
		entry.text = item.text
		result.append(entry)
	return result
func _preferences() -> void:
	var accessibility: Dictionary = scene.settings.snapshot().accessibility
	_contrast = bool(accessibility.get("high_contrast",false))
	_static = bool(accessibility.get("reduced_motion",false)) or bool(accessibility.get("reduced_flashing",false))
	queue_redraw()
func _process(delta: float) -> void:
	if _static: return
	_time += delta
	queue_redraw()
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	var pale: Color = Color(1,1,1,0.95) if _contrast else Color(0.82,0.86,0.9,0.85)
	var width: float = 5.0 if _contrast else 3.0
	var windows: int = lit_windows(journey.trench_tier if journey!=null else StoryState.Tier.NEUTRAL)
	# Ith: arches and doorways on every ledge, at every tier, so the city reads by shape.
	for ledge: int in HalvardTrenchData.ITH_LEDGES:
		for index: int in range(3):
			var at: Vector2 = arch(ledge,index)+Vector2(0,60)
			draw_arc(at+Vector2(0,-90),70.0,PI,TAU,16,pale,width)
			draw_line(at+Vector2(-70,-90),at+Vector2(-70,0),pale,width)
			draw_line(at+Vector2(70,-90),at+Vector2(70,0),pale,width)
			var lit: bool = (ledge-HalvardTrenchData.ITH_LEDGES[0])*3+index<windows
			if lit:
				var pulse: float = 1.0 if _static else 0.8+0.2*sin(_time*1.5+index+ledge)
				draw_circle(arch(ledge,index),22.0*pulse,Color(0.7,1.0,0.9,0.8))
	# The warm seam on the floor: a jagged crack with a faint glow beneath, the way into the Cradle.
	var seam: Vector2 = HalvardTrenchData.record(HalvardTrenchData.CRADLE_ENTRANCE).at
	var points: PackedVector2Array = PackedVector2Array([seam+Vector2(-200,120),seam+Vector2(-80,90),seam+Vector2(0,130),seam+Vector2(90,95),seam+Vector2(200,125)])
	draw_polyline(points,pale,width)
	draw_circle(seam+Vector2(0,150),60.0,Color(1.0,0.7,0.4,0.35))
	# The Keeper archive: a cluster of crystal facets.
	var archive: Vector2 = HalvardTrenchData.record(HalvardTrenchData.KEEPER_ARCHIVE).at
	for facet: int in range(5):
		var tip: Vector2 = archive+Vector2(-60+facet*30,-40-(facet%2)*30)
		draw_line(archive+Vector2(-60+facet*30,40),tip,pale,width)
	if scene!=null and is_required_done(): draw_arc(seam,90.0,0.0,TAU,32,pale,width)
