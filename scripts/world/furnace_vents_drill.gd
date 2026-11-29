class_name FurnaceVentsDrill
extends Node2D
## FV-5: Orison's drill head and the zone's major choice (Story Bible p. 6). Wardens attack the drill head;
## sabotage it yourself, or defend it with the sonic pulse. One exclusive story encounter, saved atomically
## with its Resonance (+/-25, the Bible's weight for this choice) and flags. The Warden attack is staged as
## drawn shapes around the drill head, not an AI fight: HANDOFF forbids new combat until the combat test box
## has been played. Offered only after the data core is scanned, so the player knows what Tethys is doing.
## The consequences in the brief (decision D) are paid by the FV-6 debrief. PLACEHOLDER ART; DRAFT TEXT.
const ENCOUNTER: StringName = &"zone4-orison-drill"
const SABOTAGE: StringName = &"zone4-drill-sabotage"
const DEFEND: StringName = &"zone4-drill-defend"
const HEAD: Vector2 = Vector2(54300,10650)
const RADIUS: float = 260.0
const TITLE: String = "ORISON / THE DRILL HEAD"
const TEXT: String = "Long shapes marked with living light are striking at the drill head, again and again. Wardens. The bit keeps turning.\n\nWick: They are trying to stop it. They cannot.\n\nOkafor: Lantern-2 could. The coupling is exposed. If you jam it, Orison loses its drill head and Tethys loses months.\n\nCrane: Or you could do your job. One sonic pulse would clear them off Tethys's property.\n\nOkafor: Whatever you choose, Tethys will see it."
const DEFEND_CONFIRM: String = "A sonic pulse will drive the Wardens away from the drill head, and Orison will keep drilling. They will know which vessel did it. Tethys will reward the defence at the debrief. You may still sabotage the drill instead."
var scene: ShelfPrototype
var journey: ChapterJourney
var enabled: bool = false
var _time: float = 0.0
var _static: bool = false
var _contrast: bool = false
func setup(game: ShelfPrototype,owner_journey: ChapterJourney) -> void:
	scene = game
	journey = owner_journey
	z_index = 1
	scene.story.choice_applied.connect(_decided)
	scene.settings.settings_changed.connect(_preferences)
	_preferences()
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	set_process(value)
	queue_redraw()
func resolved() -> bool:
	return scene.story.resolved(ENCOUNTER)
func sabotaged() -> bool:
	return scene.story.has_decision(SABOTAGE)
func ready_to_decide() -> bool:
	return scene.research.is_completed(FurnaceVentsData.REQUIRED)
func near_head() -> bool:
	return enabled and scene.submarine.global_position.distance_to(HEAD)<=RADIUS
func prompt() -> String:
	if not near_head(): return ""
	var binding: String = scene.input_context.describe(&"interact")
	if resolved(): return binding+" · Review the drill head"
	if not ready_to_decide(): return "ORISON / DRILL HEAD · Scan the wrecked drone's data core first"
	return binding+" · Decide at the drill head"
## Interact beside the drill head. Returns true when it handled the press.
func interact() -> bool:
	if not near_head() or (not resolved() and not ready_to_decide()): return false
	_pause()
	if resolved(): _show_response()
	else:
		scene.revision.ui.show_story_page(TITLE,TEXT,String(scene.story.definition(SABOTAGE).action_text),_sabotage,&"SabotageDrill",_close)
		scene.revision.ui.add_story_option(String(scene.story.definition(DEFEND).action_text),_confirm_defend,&"DefendDrill")
	return true
func _pause() -> void:
	scene.submarine.velocity = Vector2.ZERO
	scene.submarine.set_simulation_enabled(false)
	scene.revision.ui.notifications.collapse()
func _close() -> void:
	scene.revision.ui.radio_page.hide()
	scene.resume_route()
func _confirm_defend() -> void:
	scene.revision.ui.show_story_page("CONFIRM / DEFEND THE DRILL",DEFEND_CONFIRM,"Defend the drill",_defend,&"ConfirmDefend",_close)
func _sabotage() -> void:
	_choose(SABOTAGE)
func _defend() -> void:
	_choose(DEFEND)
func _choose(id: StringName) -> void:
	if not near_head() or resolved() or not ready_to_decide():
		_close()
		return
	var result: Error = scene.story.apply_choice(id)
	if result!=OK:
		scene.revision.ui.add_story_notice("The decision was not recorded. Nothing changed. Recover the checkpoint and try again.")
func _decided(_id: StringName,encounter: StringName) -> void:
	if encounter!=ENCOUNTER: return
	queue_redraw()
	journey.refresh()
	if enabled:
		_pause()
		_show_response()
func _show_response() -> void:
	var id: StringName = SABOTAGE if sabotaged() else DEFEND
	scene.revision.ui.show_story_page("ORISON",scene.story.definition(id).response_text,"Return to piloting",_close,&"ReturnFromDrill",_close)
func _preferences() -> void:
	var accessibility: Dictionary = scene.settings.snapshot().accessibility
	_static = bool(accessibility.get("reduced_motion",false)) or bool(accessibility.get("reduced_flashing",false))
	_contrast = bool(accessibility.get("high_contrast",false))
	queue_redraw()
func _process(delta: float) -> void:
	if _static or resolved(): return
	_time += delta
	queue_redraw()
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	var metal: Color = Color(1,1,1,0.95) if _contrast else Color(0.82,0.76,0.62,0.95)
	var width: float = 5.0 if _contrast else 3.0
	# The drill head: a block with a bit below it. Cracked and still after sabotage.
	draw_rect(Rect2(HEAD+Vector2(-60,-90),Vector2(120,70)),metal,false,width)
	draw_colored_polygon(PackedVector2Array([HEAD+Vector2(-30,-20),HEAD+Vector2(30,-20),HEAD+Vector2(0,60)]),Color(metal,0.7))
	if scene!=null and sabotaged():
		draw_line(HEAD+Vector2(-50,-80),HEAD+Vector2(40,-30),Color(0.1,0.1,0.1,0.9),width)
		return
	if scene!=null and resolved(): return
	# The Wardens: three long light-marked shapes circling the head. Steady with reduced motion/flashing.
	var glow: Color = Color(0.55,0.95,0.85,0.9)
	for index: int in range(3):
		var angle: float = _time*0.6+index*TAU/3.0
		var at: Vector2 = HEAD+Vector2(cos(angle),sin(angle)*0.6)*180.0
		var along: Vector2 = Vector2(-sin(angle),cos(angle)*0.6).normalized()*60.0
		draw_line(at-along,at+along,glow,width*2.0)
		draw_circle(at+along,8.0,Color(1,1,1,0.9))
	# A ring on the head so the decision point reads without colour.
	draw_arc(HEAD,RADIUS*0.6,0.0,TAU,40,Color(metal,0.6),width)
