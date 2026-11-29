class_name FurnaceVentsSite
extends Node2D
## FV-4: Orison and the data core. Registers the five vents records with the real scan gate (each scan is
## an atomic checkpoint, as in the caves), shows each record's text when it is scanned, lists completed
## records in the expedition log, and draws PLACEHOLDER shapes for the drone wreck, the logging buoy, Mara's
## recorder, the worms and the chimney. No asset was invented. Progress lives in the research list.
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
	for id: StringName in FurnaceVentsData.ids():
		var target: ScientificScanTarget = scene.region.get_node_or_null(String(id)) as ScientificScanTarget
		if target!=null: target.scan_enabled = value
func is_required_done() -> bool:
	return scene.research.is_completed(FurnaceVentsData.REQUIRED)
func _scan_gate(id: StringName) -> Error:
	if not FurnaceVentsData.knows(id): return _previous_gate.call(id) if _previous_gate.is_valid() else OK
	if not enabled or not scene.submarine.scanner._in_range(id): return ERR_UNAVAILABLE
	var proposed: Array[StringName] = scene.research.completed_ids()
	proposed.append(id)
	return scene.saves.commit_research_checkpoint(proposed)
func _scanned(id: StringName) -> void:
	if not enabled or not FurnaceVentsData.knows(id): return
	var item: Dictionary = FurnaceVentsData.record(id)
	scene.revision.ui.notifications.enqueue(String(id),String(item.text),String(item.source))
	queue_redraw()
	journey.refresh()
func entries() -> Array[NarrativeEntry]:
	var result: Array[NarrativeEntry] = []
	for item: Dictionary in FurnaceVentsData.records():
		if not scene.research.is_completed(StringName(item.id)): continue
		var entry: NarrativeEntry = NarrativeEntry.new()
		entry.stable_id = StringName(item.id)
		entry.title = item.title
		entry.text = item.text
		result.append(entry)
	return result
func _preferences() -> void:
	_contrast = bool(scene.settings.snapshot().accessibility.get("high_contrast",false))
	queue_redraw()
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	var pale: Color = Color(1,1,1,0.95) if _contrast else Color(0.86,0.8,0.7,0.85)
	var width: float = 5.0 if _contrast else 3.0
	for item: Dictionary in FurnaceVentsData.records():
		var at: Vector2 = item.at
		var done: bool = scene!=null and scene.research.is_completed(StringName(item.id))
		var ink: Color = Color(pale,0.4 if done else 0.9)
		match StringName(item.id):
			FurnaceVentsData.DATA_CORE:
				# A split drone housing: two offset boxes.
				draw_rect(Rect2(at+Vector2(-40,-14),Vector2(36,26)),ink)
				draw_rect(Rect2(at+Vector2(6,-8),Vector2(34,22)),ink)
			FurnaceVentsData.DRILL_LOG:
				draw_rect(Rect2(at+Vector2(-18,-30),Vector2(36,60)),ink,false,width)
			FurnaceVentsData.MARA_LOG:
				draw_rect(Rect2(at-Vector2(22,14),Vector2(44,28)),ink)
			FurnaceVentsData.TUBE_WORMS:
				for index: int in range(6): draw_line(at+Vector2(-75.0+index*30.0,60),at+Vector2(-75.0+index*30.0,-20.0-(index%3)*20.0),ink,width)
			FurnaceVentsData.BLACK_SMOKER:
				draw_colored_polygon(PackedVector2Array([at+Vector2(-40,150),at+Vector2(-15,-60),at+Vector2(15,-60),at+Vector2(40,150)]),Color(ink,0.6))
		# A ring on every record, so it reads as a scan target without colour.
		draw_arc(at,48.0,0.0,TAU,28,ink,width)
