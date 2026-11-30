class_name LumenGardensVael
extends Node2D
## LG-4: Mara and Sethi (brief decision F). After Mara's air pocket is recorded, interact beside the dome to hear her
## account: three short pages in the Bible's order (the Heart, Tethys, the Choir). The facts are the same at every
## tier; her opening line follows the tier read on arrival (trusting, guarded, wary). Sethi, elder of the Listeners,
## makes first contact by tier: approaches the vessel (Listener), signals from a distance (Neutral), or is seen
## leaving (Hostile); Wick names what Sethi does, so the cue is not light alone. Derived from saved state and the
## held tier, never saved. Presentation only: no collision, no damage. PLACEHOLDER ART; DRAFT TEXT.
const SETHI_AT: Vector2 = Vector2(67200,25500)
const MARA_RANGE: float = 640.0
const CONTACT_RANGE: float = 1400.0
const SETHI_NEAR: float = 260.0
const SETHI_SPEED: float = 70.0
const LEAVE_SECONDS: float = 6.0
const TITLES: Array[String] = ["MARA / THE HEART","MARA / TETHYS","MARA / THE CHOIR"]
const PAGES: Array[String] = [
	"Mara: At the bottom of the trench there is something the Vael call the Deep Heart. It heats these gardens and feeds their city, Ith. It hides them too. It bends sound and light, so sonar and cameras see only empty rock. They call that the Hush.\n\nMara: The Heart is dying.",
	"Mara: It was old and already weakening. Then Tethys drilled at the vents and cut into its roots. The drilling drains its heat, and now it is failing faster.\n\nMara: As it fails, the Hush slips. That is why anyone can see them now. That is why the shallows went strange.",
	"Mara: Elias thought the Choir was a voice. He was right. It is a distress song. The Listeners took the Heart's failing call and made it louder, and broke the Vow of Silence to do it, hoping someone up there would answer.\n\nMara: I answered. So did you."]
var scene: ShelfPrototype
var journey: ChapterJourney
var enabled: bool = false
var tier: int = StoryState.Tier.NEUTRAL
var sethi: Vector2 = SETHI_AT
var contacted: bool = false
var _fade: float = 1.0
var _static: bool = false
var _contrast: bool = false
var _time: float = 0.0
func setup(game: ShelfPrototype,owner_journey: ChapterJourney) -> void:
	scene = game
	journey = owner_journey
	z_index = 1
	scene.settings.settings_changed.connect(_preferences)
	_preferences()
	set_enabled(false)
func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	set_process(value)
## Start the visit with the tier read on arrival.
func configure(value: int) -> void:
	tier = value
	sethi = SETHI_AT
	contacted = false
	# A new visit is a new first contact, and Wick must be able to say it again (Codex on #90).
	scene.revision.ui.notifications.renew("gardens-sethi")
	_fade = 0.0 if _static and tier==StoryState.Tier.HOSTILE else 1.0
	queue_redraw()
static func opening(value: int) -> String:
	match value:
		StoryState.Tier.LISTENER: return "Mara: You came down the way they hoped someone would. They trust you, so I will too."
		StoryState.Tier.HOSTILE: return "Mara: I watched the lights go out when you arrived. I will tell you the truth because someone has to. But they are afraid of you, and so am I."
	return "Mara: They are not sure about you yet. Neither am I. Listen anyway."
static func sethi_line(value: int) -> String:
	match value:
		StoryState.Tier.LISTENER: return "Wick: One of them is coming to us. Large, slow, and signalling slowly enough that I can follow. Mara calls it Sethi. It says: welcome."
		StoryState.Tier.HOSTILE: return "Wick: One of them, larger than the rest. It saw us and it is leaving. It did not signal."
	return "Wick: One of them is watching from a distance, signalling. Mara calls it Sethi. I can read one mark: wait."
func behaviour() -> StringName:
	match tier:
		StoryState.Tier.LISTENER: return &"approach"
		StoryState.Tier.HOSTILE: return &"leave"
	return &"signal"
func sethi_visible() -> bool:
	return enabled and _fade>0.0
func near_mara() -> bool:
	return enabled and scene.submarine.global_position.distance_to(LumenGardensData.DOME_AT)<=MARA_RANGE
func account_available() -> bool:
	return near_mara() and scene.research.is_completed(LumenGardensData.REQUIRED)
func prompt() -> String:
	if not near_mara(): return ""
	if not scene.research.is_completed(LumenGardensData.REQUIRED): return "MARA'S AIR POCKET · Scan the dome first"
	return scene.input_context.describe(&"interact")+" · Speak with Mara"
## Interact beside the dome. Returns true when it handled the press.
func interact() -> bool:
	if not account_available(): return false
	scene.submarine.velocity = Vector2.ZERO
	scene.submarine.set_simulation_enabled(false)
	scene.revision.ui.notifications.collapse()
	show_page(0)
	return true
func show_page(index: int) -> void:
	var text: String = (opening(tier)+"\n\n" if index==0 else "")+PAGES[index]
	var last: bool = index==PAGES.size()-1
	# LG-5: while the hull choice is open, the account leads into it.
	var choosing: bool = last and journey.gardens_hull!=null and journey.gardens_hull.ready_to_decide()
	var next: Callable = journey.gardens_hull.offer if choosing else (_close if last else func() -> void: show_page(index+1))
	var label: String = "Talk about the trench" if choosing else ("Return to piloting" if last else "Continue")
	scene.revision.ui.show_story_page(TITLES[index],text,label,next,StringName("MaraPage%d" % index),_close)
func _close() -> void:
	scene.revision.ui.radio_page.hide()
	scene.resume_route()
func _preferences() -> void:
	var accessibility: Dictionary = scene.settings.snapshot().accessibility
	_static = bool(accessibility.get("reduced_motion",false))
	_contrast = bool(accessibility.get("high_contrast",false))
	if _static and tier==StoryState.Tier.HOSTILE: _fade = 0.0
	queue_redraw()
func step(delta: float) -> void:
	if not enabled or delta<=0.0: return
	_time += delta
	var vessel: Vector2 = scene.submarine.global_position
	if not contacted and vessel.distance_to(SETHI_AT)<=CONTACT_RANGE:
		contacted = true
		scene.revision.ui.notifications.enqueue("gardens-sethi",sethi_line(tier),"Wick")
	if contacted and tier==StoryState.Tier.HOSTILE: _fade = maxf(0.0,_fade-delta/LEAVE_SECONDS)
	if _static or not contacted:
		queue_redraw()
		return
	match tier:
		StoryState.Tier.LISTENER:
			var gap: float = sethi.distance_to(vessel)
			if gap>SETHI_NEAR: sethi = sethi.move_toward(vessel,minf(SETHI_SPEED*delta,gap-SETHI_NEAR))
		StoryState.Tier.HOSTILE:
			sethi += Vector2(SETHI_SPEED*1.5*delta,-SETHI_SPEED*0.5*delta)
	queue_redraw()
func _process(delta: float) -> void:
	if scene!=null and scene.submarine.is_physics_processing(): step(delta)
# ---------------------------------------------------------------- placeholder art
func _draw() -> void:
	if _fade<=0.0: return
	# Sethi: a long translucent body with fine limbs (Bible p. 3), and light marks along it that pulse in turn.
	var body: Color = Color(1,1,1,0.9*_fade) if _contrast else Color(0.75,0.95,1.0,0.6*_fade)
	var width: float = 5.0 if _contrast else 3.0
	draw_line(sethi+Vector2(-150,0),sethi+Vector2(150,-20),body,width*3.0)
	for index: int in range(8):
		var root: Vector2 = sethi+Vector2(-120+index*34,-index*2.5)
		draw_line(root,root+Vector2(-10,40),Color(body,0.6*_fade),width*0.6)
	for index: int in range(3):
		var lit: bool = _static or int(_time*1.2)%3==index or tier==StoryState.Tier.NEUTRAL
		draw_arc(sethi+Vector2(-60+index*60,-30),14.0,0.0,TAU,20,Color(body,(0.95 if lit else 0.3)*_fade),width)
