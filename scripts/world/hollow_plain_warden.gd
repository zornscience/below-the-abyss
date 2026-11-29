class_name HollowPlainWarden
extends Node2D
## HP-4: the Warden's light challenge at the far end of the plain (Story Bible p. 7). One exclusive story
## encounter, saved atomically with its Resonance (+/-15) and flags. **Answer**: pick the three caves glyph marks in
## order on a glyph page (silence, deep water, withdrawal). **Drive it off**: a page choice behind a confirmation;
## no pulse fires, as at the drill. Earlier Warden flags change the challenge (brief decision D): with any wary or
## hostile flag there is no hint and a wrong answer makes the Warden wait before it will be answered again. Never
## damage. Offered after Mara's final log. The Warden is drawn, not an AI. PLACEHOLDER ART; DRAFT TEXT.
const ENCOUNTER: StringName = &"zone5-warden-challenge"
const ANSWER: StringName = &"zone5-warden-answer"
const DRIVE_OFF: StringName = &"zone5-warden-drive-off"
const AT: Vector2 = Vector2(54600,18100)
const RADIUS: float = 280.0
## The marks, in the order the caves glyph wall gives them, and two that are not the answer.
const MARKS: Array[String] = ["Silence","Deep water","Withdrawal","Light","Return"]
const SOLUTION: Array[String] = ["Silence","Deep water","Withdrawal"]
## Flags that mean the Wardens already have reason to distrust this vessel.
const DISTRUST: Array[StringName] = [&"zone2-wardens-wary",&"zone2-wardens-hostile",&"zone4-wardens-hostile"]
const WAIT_SECONDS: float = 10.0
const TITLE: String = "THE WARDEN"
const TEXT: String = "A Warden lies across the only way deeper, longer than Lantern-2 and marked from end to end with living light. It is not attacking. It is signalling: three marks, over and over, then darkness, then the marks again.\n\nWick: It is asking a question. I think it wants an answer in the same language.\n\nWick: Or we could make it move."
const DRIVE_CONFIRM: String = "A pulse at this range will hurt the Warden and drive it off the path. It will not be the last Warden to remember this vessel. You may still answer it."
var scene: ShelfPrototype
var journey: ChapterJourney
var enabled: bool = false
## The marks picked so far on the glyph page. Session only.
var picked: Array[String] = []
var _wait_until: float = -1.0
var _time: float = 0.0
var _static: bool = false
var _contrast: bool = false
func setup(game: ShelfPrototype,owner_journey: ChapterJourney) -> void:
	scene = game
	journey = owner_journey
	z_index = 1
	scene.story.choice_applied.connect(_decided)
	scene.settings.settings_changed.connect(_preferences)
	# The wait is measured on the sonar clock, which restarts at zero on Continue: clear it with the clock.
	scene.saves.checkpoint_restored.connect(_clear_session)
	_preferences()
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	set_process(value)
	picked.clear()
	queue_redraw()
func _clear_session() -> void:
	_wait_until = -1.0
	picked.clear()
func resolved() -> bool:
	return scene.story.resolved(ENCOUNTER)
func answered() -> bool:
	return scene.story.has_decision(ANSWER)
func distrusted() -> bool:
	for flag: StringName in DISTRUST:
		if scene.story.has_flag(flag): return true
	return false
func ready_to_decide() -> bool:
	return scene.research.is_completed(HollowPlainData.REQUIRED)
func near() -> bool:
	return enabled and scene.submarine.global_position.distance_to(AT)<=RADIUS
func waiting() -> bool:
	return _wait_until>scene.submarine.sonar._time
func prompt() -> String:
	if not near(): return ""
	var binding: String = scene.input_context.describe(&"interact")
	if resolved(): return binding+" · Review the Warden"
	if not ready_to_decide(): return "THE WARDEN · It will not let anything pass. Find Lantern-1 first."
	if waiting(): return "THE WARDEN · It is waiting before it will be answered again"
	return binding+" · Face the Warden"
## Interact beside the Warden. Returns true when it handled the press.
func interact() -> bool:
	if not near() or (not resolved() and (not ready_to_decide() or waiting())): return false
	_pause()
	if resolved(): _show_response()
	else: _show_challenge()
	return true
func _show_challenge() -> void:
	picked.clear()
	scene.revision.ui.show_story_page(TITLE,TEXT,String(scene.story.definition(ANSWER).action_text),_show_glyphs,&"AnswerWarden",_close)
	scene.revision.ui.add_story_option(String(scene.story.definition(DRIVE_OFF).action_text),_confirm_drive_off,&"DriveOffWarden")
## The glyph page. The hint is shown only when the Wardens have no reason to distrust the vessel.
func _show_glyphs() -> void:
	var body: String = "Answer with three marks, in order.\n\nYour answer: "+(" · ".join(picked) if not picked.is_empty() else "(none yet)")
	if not distrusted(): body += "\n\nWick: The wall in the caves repeated three marks after the struggle. Silence. Deep water. Withdrawal."
	else: body += "\n\nWick: It does not trust us. I will not guess for you."
	scene.revision.ui.show_story_page("THE WARDEN / ANSWER",body,MARKS[0],func() -> void: _pick(MARKS[0]),&"Glyph0",_close)
	for index: int in range(1,MARKS.size()):
		var mark: String = MARKS[index]
		scene.revision.ui.add_story_option(mark,func() -> void: _pick(mark),StringName("Glyph%d" % index))
func _pick(mark: String) -> void:
	if not near() or resolved(): return
	picked.append(mark)
	if picked.size()<SOLUTION.size():
		_show_glyphs()
		return
	if picked==SOLUTION:
		_choose(ANSWER)
		return
	picked.clear()
	if distrusted(): _wait_until = scene.submarine.sonar._time+WAIT_SECONDS
	var text: String = "The Warden's light dims. It goes back to the first mark and starts again."
	if distrusted(): text += "\n\nWick: It has turned away. It will not be answered again for a while."
	scene.revision.ui.show_story_page("THE WARDEN",text,"Try again" if not distrusted() else "Back to piloting",_show_glyphs if not distrusted() else _close,&"WardenWrong",_close)
func _confirm_drive_off() -> void:
	scene.revision.ui.show_story_page("CONFIRM / DRIVE IT OFF",DRIVE_CONFIRM,"Drive it off",func() -> void: _choose(DRIVE_OFF),&"ConfirmDriveOff",_close)
func _choose(id: StringName) -> void:
	if not near() or resolved() or not ready_to_decide():
		_close()
		return
	var result: Error = scene.story.apply_choice(id)
	if result!=OK:
		scene.revision.ui.add_story_notice("The decision was not recorded. Nothing changed. Recover the checkpoint and try again.")
func _pause() -> void:
	scene.submarine.velocity = Vector2.ZERO
	scene.submarine.set_simulation_enabled(false)
	scene.revision.ui.notifications.collapse()
func _close() -> void:
	picked.clear()
	scene.revision.ui.radio_page.hide()
	scene.resume_route()
func _decided(_id: StringName,encounter: StringName) -> void:
	if encounter!=ENCOUNTER: return
	picked.clear()
	queue_redraw()
	journey.refresh()
	if enabled:
		_pause()
		_show_response()
func _show_response() -> void:
	var id: StringName = ANSWER if answered() else DRIVE_OFF
	scene.revision.ui.show_story_page("THE WARDEN",scene.story.definition(id).response_text,"Return to piloting",_close,&"ReturnFromWarden",_close)
func _preferences() -> void:
	var accessibility: Dictionary = scene.settings.snapshot().accessibility
	_static = bool(accessibility.get("reduced_motion",false)) or bool(accessibility.get("reduced_flashing",false))
	_contrast = bool(accessibility.get("high_contrast",false))
	queue_redraw()
func _process(delta: float) -> void:
	if _static: return
	_time += delta
	queue_redraw()
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	var glow: Color = Color(1,1,1,0.95) if _contrast else Color(0.55,0.95,0.85,0.9)
	var width: float = 5.0 if _contrast else 3.0
	if scene!=null and resolved():
		# The way is open: a ring and an arrow where the Warden lay. Zone 6 is not playable yet.
		draw_arc(AT,90.0,0.0,TAU,32,Color(glow,0.5),width)
		draw_line(AT+Vector2(-40,0),AT+Vector2(40,0),Color(glow,0.5),width)
		draw_line(AT+Vector2(20,-20),AT+Vector2(40,0),Color(glow,0.5),width)
		draw_line(AT+Vector2(20,20),AT+Vector2(40,0),Color(glow,0.5),width)
		return
	# A long body across the path, with three marks that pulse in turn (steady with reduced motion/flashing).
	draw_line(AT+Vector2(-260,40),AT+Vector2(260,-40),glow,width*3.0)
	draw_circle(AT+Vector2(260,-40),16.0,Color(1,1,1,0.9))
	for index: int in range(3):
		var at: Vector2 = AT+Vector2(-120+index*120,-80)
		var lit: bool = _static or int(_time*1.5)%3==index
		draw_arc(at,22.0,0.0,TAU,24,Color(glow,0.95 if lit else 0.35),width)
	draw_arc(AT,RADIUS*0.6,0.0,TAU,40,Color(glow,0.4),width)
