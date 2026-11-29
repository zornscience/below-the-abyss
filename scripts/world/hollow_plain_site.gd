class_name HollowPlainSite
extends Node2D
## HP-3: Lantern-1 and the outposts. Registers the four plain records with the real scan gate (each scan is an
## atomic checkpoint), shows each record's text, lists completed records in the expedition log, draws Lantern-1
## with a blinking beacon (steady with reduced motion or flashing), and draws each outpost only for a few seconds
## after a ping reaches it: they flicker in and out of sonar. PLACEHOLDER shapes; no asset was invented.
var scene: ShelfPrototype
var journey: ChapterJourney
var enabled: bool = false
var _previous_gate: Callable
var _contrast: bool = false
var _static: bool = false
var _time: float = 0.0
## Simulation time (sonar clock) until which each outpost is drawn.
var _revealed_until: Dictionary[StringName,float] = {}
func setup(game: ShelfPrototype,owner_journey: ChapterJourney) -> void:
	scene = game
	journey = owner_journey
	z_index = 1
	_previous_gate = scene.research.completion_gate
	scene.research.completion_gate = _scan_gate
	scene.research.scan_completed.connect(_scanned)
	scene.settings.settings_changed.connect(_preferences)
	scene.submarine.sonar.pulse_emitted.connect(_ping)
	scene.saves.checkpoint_restored.connect(func() -> void: _revealed_until.clear())
	_preferences()
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	set_process(value)
	for id: StringName in HollowPlainData.ids():
		var target: ScientificScanTarget = scene.region.get_node_or_null(String(id)) as ScientificScanTarget
		if target!=null: target.scan_enabled = value
	queue_redraw()
func is_required_done() -> bool:
	return scene.research.is_completed(HollowPlainData.REQUIRED)
func revealed(id: StringName) -> bool:
	return enabled and float(_revealed_until.get(id,-1.0))>scene.submarine.sonar._time
func _ping(event: AcousticEvent) -> void:
	if not enabled: return
	for id: StringName in HollowPlainData.outposts():
		var at: Vector2 = HollowPlainData.record(id).at
		if event.origin.distance_to(at)<=event.range_units:
			_revealed_until[id] = scene.submarine.sonar._time+HollowPlainData.OUTPOST_REVEAL_SECONDS
	queue_redraw()
func _scan_gate(id: StringName) -> Error:
	if not HollowPlainData.knows(id): return _previous_gate.call(id) if _previous_gate.is_valid() else OK
	if not enabled or not scene.submarine.scanner._in_range(id): return ERR_UNAVAILABLE
	var proposed: Array[StringName] = scene.research.completed_ids()
	proposed.append(id)
	return scene.saves.commit_research_checkpoint(proposed)
func _scanned(id: StringName) -> void:
	if not enabled or not HollowPlainData.knows(id): return
	var item: Dictionary = HollowPlainData.record(id)
	scene.revision.ui.notifications.enqueue(String(id),String(item.text),String(item.source))
	queue_redraw()
	journey.refresh()
func entries() -> Array[NarrativeEntry]:
	var result: Array[NarrativeEntry] = []
	for item: Dictionary in HollowPlainData.records():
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
	_time += delta
	queue_redraw()
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	var pale: Color = Color(1,1,1,0.95) if _contrast else Color(0.8,0.82,0.86,0.9)
	var width: float = 5.0 if _contrast else 3.0
	# Lantern-1: a hull with a conning tower and an open hatch, so it reads as a vessel by shape.
	var at: Vector2 = HollowPlainData.LANTERN_AT
	draw_rect(Rect2(at+Vector2(-150,-30),Vector2(300,60)),pale,false,width)
	draw_rect(Rect2(at+Vector2(-30,-70),Vector2(60,40)),pale,false,width)
	draw_line(at+Vector2(-20,-70),at+Vector2(-40,-100),pale,width)
	# The beacon blinks about once a second; steady with reduced motion or flashing. A ring marks it either way.
	var lit: bool = _static or fmod(_time,1.2)<0.6
	draw_arc(at+Vector2(120,-50),22.0,0.0,TAU,24,pale,width)
	if lit: draw_circle(at+Vector2(120,-50),12.0,Color(1,0.85,0.5,0.95))
	# Outposts: lattices drawn only while a recent ping has reached them.
	for id: StringName in HollowPlainData.outposts():
		if not revealed(id): continue
		var post: Vector2 = HollowPlainData.record(id).at
		for index: int in range(4):
			draw_line(post+Vector2(-90+index*60,80),post+Vector2(-60+index*40,-80),pale,width)
		draw_arc(post,110.0,0.0,TAU,32,pale,width)
