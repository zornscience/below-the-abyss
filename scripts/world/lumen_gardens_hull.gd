class_name LumenGardensHull
extends Node2D
## LG-5: the hull choice (brief decisions D and E). Offered beside the dome after Mara's account, while the zone6-hull
## encounter is open. Which hulls are offered follows the tier held for the visit (decision C):
##   Listener: Sethi offers the graft directly; the Tethys hull is also there (behind a confirmation).
##   Neutral:  Sethi signals one mark; answer it on the glyph page (Wick gives the hint, no wait) and the graft is
##             offered. The Tethys hull is there from the start.
##   Hostile:  the Vael have fled. The Tethys hull is the only hull, installed without changing Resonance.
## Saved atomically with Resonance and flags; the save gate and the schema both check the tier rule. The catalog lets a
## flag belong to one choice only, so the forced install has its own flags; tethys_hull() and beacon() read both.
## Flags only: no stat changes (Zone 7 reads them). PLACEHOLDER ART; DRAFT TEXT.
const ENCOUNTER: StringName = &"zone6-hull"
const GRAFT: StringName = &"zone6-hull-graft"
const TETHYS: StringName = &"zone6-hull-tethys"
const FORCED: StringName = &"zone6-hull-tethys-forced"
## The mark Sethi signals at a Neutral vessel, from the caves glyph wall's marks.
const SIGNAL: String = "Return"
const TITLE: String = "THE TRENCH / A HULL"
const BASE: String = "Mara: Lantern-2 will not survive the trench as she is. Nothing human will.\n\nWick: Tethys shipped a pressure hull rated for the trench with our last refit. It is in the cradle. I can fit it here."
const CONFIRM: String = "Sethi's offer will not be made again. Install the Tethys pressure hull instead?"
var scene: ShelfPrototype
var journey: ChapterJourney
var enabled: bool = false
## The Neutral light answer. Session only: a new arrival asks again.
var answered: bool = false
var _contrast: bool = false
static func allowed(id: StringName,tier: int) -> bool:
	match id:
		GRAFT,TETHYS: return tier!=StoryState.Tier.HOSTILE
		FORCED: return tier==StoryState.Tier.HOSTILE
	return false
static func tethys_hull(story: StoryState) -> bool:
	return story.has_flag(&"zone6-tethys-hull") or story.has_flag(&"zone6-tethys-hull-forced")
static func beacon(story: StoryState) -> bool:
	return story.has_flag(&"zone6-tethys-beacon") or story.has_flag(&"zone6-tethys-beacon-forced")
func setup(game: ShelfPrototype,owner_journey: ChapterJourney) -> void:
	scene = game
	journey = owner_journey
	z_index = 1
	scene.story.choice_applied.connect(_decided)
	scene.saves.checkpoint_restored.connect(func() -> void: answered = false)
	scene.settings.settings_changed.connect(_preferences)
	_preferences()
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	answered = false
	queue_redraw()
func resolved() -> bool:
	return scene.story.resolved(ENCOUNTER)
func ready_to_decide() -> bool:
	return enabled and journey.gardens_vael.account_available() and not resolved()
func graft_offered() -> bool:
	return journey.gardens_tier==StoryState.Tier.LISTENER or (journey.gardens_tier==StoryState.Tier.NEUTRAL and answered)
## The hull page. Reached from the last page of Mara's account while the choice is open.
func offer() -> void:
	if not ready_to_decide():
		_close()
		return
	var tier: int = journey.gardens_tier
	var text: String = BASE
	if tier==StoryState.Tier.HOSTILE:
		text += "\n\nMara: The Vael have gone. Nobody is offering you anything else."
		scene.revision.ui.show_story_page(TITLE,text,String(scene.story.definition(FORCED).action_text),func() -> void: _choose(FORCED),&"InstallForced",_close)
		return
	if graft_offered():
		text += "\n\nMara: Sethi is offering you something else. A graft: Vael stone grown over your hull, alive, the way they grow everything. They have never offered it to anyone."
		scene.revision.ui.show_story_page(TITLE,text,String(scene.story.definition(GRAFT).action_text),func() -> void: _choose(GRAFT),&"AcceptGraft",_close)
		scene.revision.ui.add_story_option(String(scene.story.definition(TETHYS).action_text),_confirm_tethys,&"InstallTethys")
		return
	text += "\n\nMara: Sethi might offer you a graft: Vael stone grown over your hull. Not yet. It is signalling one mark at you. Answer it first."
	scene.revision.ui.show_story_page(TITLE,text,"Answer Sethi's signal",_show_signal,&"AnswerSethi",_close)
	scene.revision.ui.add_story_option(String(scene.story.definition(TETHYS).action_text),func() -> void: _choose(TETHYS),&"InstallTethys")
## The Neutral light answer: one mark, hinted, no wait.
func _show_signal() -> void:
	var marks: Array[String] = HollowPlainWarden.MARKS
	var body: String = "Sethi repeats one mark, slowly.\n\nWick: That is the mark for return. I think it wants the same mark back."
	scene.revision.ui.show_story_page("SETHI / ANSWER",body,marks[0],func() -> void: _pick(marks[0]),&"Glyph0",_close)
	for index: int in range(1,marks.size()):
		var mark: String = marks[index]
		scene.revision.ui.add_story_option(mark,func() -> void: _pick(mark),StringName("Glyph%d" % index))
func _pick(mark: String) -> void:
	if not ready_to_decide(): return
	if mark==SIGNAL:
		answered = true
		offer()
		return
	scene.revision.ui.show_story_page("SETHI","Sethi's light dims, then repeats the mark.\n\nWick: Not that one. Return.","Try again",_show_signal,&"SethiWrong",_close)
func _confirm_tethys() -> void:
	scene.revision.ui.show_story_page("CONFIRM / THE TETHYS HULL",CONFIRM,"Install it",func() -> void: _choose(TETHYS),&"ConfirmTethys",_close)
func _choose(id: StringName) -> void:
	if not ready_to_decide() or not allowed(id,journey.gardens_tier) or (id==GRAFT and not graft_offered()):
		_close()
		return
	var result: Error = scene.story.apply_choice(id)
	if result!=OK:
		scene.revision.ui.add_story_notice("The decision was not recorded. Nothing changed. Recover the checkpoint and try again.")
func _close() -> void:
	scene.revision.ui.radio_page.hide()
	scene.resume_route()
func _decided(id: StringName,encounter: StringName) -> void:
	if encounter!=ENCOUNTER: return
	queue_redraw()
	journey.refresh()
	if enabled:
		scene.revision.ui.show_story_page("THE TRENCH",scene.story.definition(id).response_text,"Return to piloting",_close,&"ReturnFromHull",_close)
func _preferences() -> void:
	_contrast = bool(scene.settings.snapshot().accessibility.get("high_contrast",false))
	queue_redraw()
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	if scene==null or not resolved(): return
	# The way down, not playable in this build: a ring and a downward arrow on the floor beside the dome.
	var pale: Color = Color(1,1,1,0.9) if _contrast else Color(0.85,0.9,0.8,0.6)
	var width: float = 5.0 if _contrast else 3.0
	var at: Vector2 = LumenGardensData.DOME_AT+Vector2(-700,700)
	draw_arc(at,80.0,0.0,TAU,32,pale,width)
	draw_line(at+Vector2(0,-40),at+Vector2(0,40),pale,width)
	draw_line(at+Vector2(-20,20),at+Vector2(0,40),pale,width)
	draw_line(at+Vector2(20,20),at+Vector2(0,40),pale,width)
