class_name ChapterJourney
extends Node
## Scene-owned explicit transfers; existing mission/checkpoint/resource APIs own state.
const PRESSURE_FIT: ExpeditionPressureFit = preload("res://resources/story/twilight_pressure_fit.tres")
const CAVES_PRESSURE_FIT: ExpeditionPressureFit = preload("res://resources/story/drowned_caves_pressure_fit.tres")
## Zone 4 (FV-1): its own baseline, so every hull rank rates the 2,000 to 4,000 m vents (brief decision A).
const VENTS_PRESSURE_FIT: ExpeditionPressureFit = preload("res://resources/story/furnace_vents_pressure_fit.tres")
## Zone 5 (HP-1): its own baseline, so every hull rank rates the 4,000 to 6,000 m plain (brief decision A).
const PLAIN_PRESSURE_FIT: ExpeditionPressureFit = preload("res://resources/story/hollow_plain_pressure_fit.tres")
## Zone 6 (LG-1): its own baseline, so every hull rank rates the 6,000 to 8,000 m gardens (brief decision A).
const GARDENS_PRESSURE_FIT: ExpeditionPressureFit = preload("res://resources/story/lumen_gardens_pressure_fit.tres")
## Zone 7 (HT-1): its own baseline, so every hull rank rates the 8,000 to 11,000 m trench (brief decision A).
const TRENCH_PRESSURE_FIT: ExpeditionPressureFit = preload("res://resources/story/halvard_trench_pressure_fit.tres")
## Oxygen is the main pressure in the caves (brief §2, DC-2): their own rate, authored in a Resource.
const CAVES_RESOURCES: SubmarineResourceConfig = preload("res://resources/balance/drowned_caves_resources.tres")
## FV-2: heat loads the cooling plant, so the vents drain battery faster; oxygen sits between Twilight and the caves.
const VENTS_RESOURCES: SubmarineResourceConfig = preload("res://resources/balance/furnace_vents_resources.tres")
## HP-2: the plain's own rates. Darkness, not air, is its pressure, so oxygen sits just above Twilight's.
const PLAIN_RESOURCES: SubmarineResourceConfig = preload("res://resources/balance/hollow_plain_resources.tres")
## LG-2: warm water, so oxygen drains a little slower than on the plain.
const GARDENS_RESOURCES: SubmarineResourceConfig = preload("res://resources/balance/lumen_gardens_resources.tres")
## HT-2: cold and pressure load the plant, so the battery drains faster; oxygen as on the plain.
const TRENCH_RESOURCES: SubmarineResourceConfig = preload("res://resources/balance/halvard_trench_resources.tres")
var scene: ShelfPrototype
var tunnels: TwilightTunnels
var habitat: TwilightHabitat
var visibility: TwilightVisibility
var hunt: TwilightHunt
var depth_gate: TwilightDepthGate
var recovery: VesselRecoveryFlow
var expedition: TwilightExpedition
const FINISH_OXYGEN_REFUSAL: String = "Return not saved: oxygen depleted. Evidence retained. Refill oxygen at Halcyon, then retry."
const ACTION_COSTS: ActionCostProfile = preload("res://resources/balance/twilight_action_costs.tres")
var _shallow_ping_cost: float
var _shallow_torpedo_cost: float
var _shallow_resources: SubmarineResourceConfig
var layout: TwilightShelfLayout
var caves_layout: DrownedCavesLayout
var caves_tunnels: TwilightTunnels
var caves_guide: DrownedCavesGuide
var caves_site: DrownedCavesSite
var caves_shrine: DrownedCavesShrine
var vents_layout: FurnaceVentsLayout
var vents_field: FurnaceVentsField
var vents_drones: FurnaceDrones
var vents_site: FurnaceVentsSite
var vents_guide: FurnaceVentsGuide
var vents_drill: FurnaceVentsDrill
var plain_layout: HollowPlainLayout
var plain_site: HollowPlainSite
var plain_warden: HollowPlainWarden
## Radio silence in the plain (brief decision C): only these sources speak; the rest are held until the dock.
const PLAIN_VOICES: Array[String] = ["Wick","Mara"]
## The plain descent is offered at the dock once the vents data core is recorded and the drill decided (HP-5). A
## facilitator can launch with --no-hollow-plain to hide it, for a session that should stop at the vents.
var plain_entry_enabled: bool = not OS.get_cmdline_user_args().has("--no-hollow-plain")
## Smoke-test seam: the release smoke clears this to prove the debrief button is the debrief's only way in.
var plain_debrief_enabled: bool = true
var gardens_layout: LumenGardensLayout
var gardens_lights: LumenGardensLights
var gardens_site: LumenGardensSite
var gardens_vael: LumenGardensVael
var gardens_hull: LumenGardensHull
## The Resonance tier read on arrival in the gardens (brief decision C). It does not change during the visit.
var gardens_tier: int = StoryState.Tier.NEUTRAL
## The gardens descent is offered at the dock once Mara's final log is recorded and the Warden decided (LG-6). A
## facilitator can launch with --no-lumen-gardens to hide it, for a session that should stop at the plain.
var gardens_entry_enabled: bool = not OS.get_cmdline_user_args().has("--no-lumen-gardens")
## Smoke-test seam: the release smoke clears this to prove the gardens debrief is wired.
var gardens_debrief_enabled: bool = true
var trench_layout: HalvardTrenchLayout
var trench_pressure: HalvardTrenchPressure
var trench_site: HalvardTrenchSite
var trench_tethys: HalvardTrenchTethys
var trench_stand: HalvardTrenchStand
## The Resonance tier read on arrival in the trench (as in the gardens). HT-3 and HT-5 read it; it is held for the visit.
var trench_tier: int = StoryState.Tier.NEUTRAL
## The trench descent is offered at the dock once the Zone 6 hull is decided (HT-6). A facilitator can launch with
## --no-halvard-trench to hide it, for a session that should stop at the gardens.
var trench_entry_enabled: bool = not OS.get_cmdline_user_args().has("--no-halvard-trench")
## Smoke-test seam: the release smoke clears this to prove the trench debrief is wired.
var trench_debrief_enabled: bool = true
## The vents descent is offered at the Halcyon dock once Mara's required cave log is recorded (FV-6). A facilitator
## can launch with --no-furnace-vents to hide it, for a session that should stop at the caves.
var vents_entry_enabled: bool = not OS.get_cmdline_user_args().has("--no-furnace-vents")
## Smoke-test seam: the release smoke clears this to prove the debrief button is the debrief's only way in.
var vents_debrief_enabled: bool = true
## The descent is offered at the Halcyon dock once the Twilight debrief is claimed (DC-6). A facilitator can
## launch with --no-drowned-caves to hide it, for a session that should stop at Twilight.
var caves_entry_enabled: bool = not OS.get_cmdline_user_args().has("--no-drowned-caves")
## Smoke-test seam: the release smoke clears this to prove the debrief button is the debrief's only way in.
var caves_debrief_enabled: bool = true
var state: Dictionary = ExpeditionJourneyState.fresh()
signal camera_settled
var transitioning: bool = false
var _settle_frames: int = 0
var _settle_world_visible: bool = true
var _prompt_open: bool = false
var _pause_title: String
func setup(game: ShelfPrototype) -> void:
	scene = game
	_shallow_ping_cost = scene.submarine.sonar.battery_cost()
	_shallow_torpedo_cost = scene.torpedoes.battery_cost()
	_shallow_resources = scene.submarine.resource_system.configuration
	set_physics_process(false)
	var title: Label = scene.route_menu.find_child("Title",true,false) as Label
	_pause_title = title.text if title!=null else "EXPEDITION / PAUSED"
	assert(PRESSURE_FIT.is_valid() and CAVES_PRESSURE_FIT.is_valid() and VENTS_PRESSURE_FIT.is_valid() and PLAIN_PRESSURE_FIT.is_valid() and GARDENS_PRESSURE_FIT.is_valid() and TRENCH_PRESSURE_FIT.is_valid() and CAVES_RESOURCES.is_valid() and VENTS_RESOURCES.is_valid() and PLAIN_RESOURCES.is_valid() and GARDENS_RESOURCES.is_valid() and TRENCH_RESOURCES.is_valid())
	layout = TwilightShelfLayout.new()
	scene.region.add_child(layout)
	layout.configure(scene.chapter.dressing.rocks._paint)
	caves_layout = DrownedCavesLayout.new()
	scene.region.add_child(caves_layout)
	caves_layout.configure(scene.chapter.dressing.rocks._paint)
	vents_layout = FurnaceVentsLayout.new()
	scene.region.add_child(vents_layout)
	vents_layout.configure(scene.chapter.dressing.rocks._paint)
	plain_layout = HollowPlainLayout.new()
	scene.region.add_child(plain_layout)
	plain_layout.configure(scene.chapter.dressing.rocks._paint)
	trench_layout = HalvardTrenchLayout.new()
	scene.region.add_child(trench_layout)
	trench_layout.configure(scene.chapter.dressing.rocks._paint)
	trench_pressure = HalvardTrenchPressure.new()
	trench_layout.add_child(trench_pressure)
	trench_pressure.setup(scene)
	trench_site = HalvardTrenchSite.new()
	trench_layout.add_child(trench_site)
	trench_site.setup(scene,self)
	trench_tethys = HalvardTrenchTethys.new()
	trench_layout.add_child(trench_tethys)
	trench_tethys.setup(scene,self)
	trench_stand = HalvardTrenchStand.new()
	trench_layout.add_child(trench_stand)
	trench_stand.setup(scene,self)
	gardens_layout = LumenGardensLayout.new()
	scene.region.add_child(gardens_layout)
	gardens_layout.configure(scene.chapter.dressing.rocks._paint)
	gardens_lights = LumenGardensLights.new()
	gardens_layout.add_child(gardens_lights)
	gardens_lights.setup(scene)
	gardens_site = LumenGardensSite.new()
	gardens_layout.add_child(gardens_site)
	gardens_site.setup(scene,self)
	gardens_vael = LumenGardensVael.new()
	gardens_layout.add_child(gardens_vael)
	gardens_vael.setup(scene,self)
	gardens_hull = LumenGardensHull.new()
	gardens_layout.add_child(gardens_hull)
	gardens_hull.setup(scene,self)
	vents_field = FurnaceVentsField.new()
	vents_layout.add_child(vents_field)
	vents_field.setup(scene)
	vents_drones = FurnaceDrones.new()
	vents_drones.name = "VentsDrones"
	add_child(vents_drones)
	vents_drones.setup(scene,vents_layout)
	vents_guide = FurnaceVentsGuide.new()
	vents_layout.add_child(vents_guide)
	vents_guide.setup(scene)
	scene.saves.checkpoint_restored.connect(refresh_vents_guide)
	caves_tunnels = TwilightTunnels.new()
	caves_tunnels.systems = DrownedCavesLayout.TUNNELS
	caves_layout.add_child(caves_tunnels)
	caves_tunnels.setup(scene)
	caves_guide = DrownedCavesGuide.new()
	caves_layout.add_child(caves_guide)
	caves_guide.setup(scene)
	# Continue restores the story after prepare(), so the guide is refreshed once the checkpoint is back.
	scene.saves.checkpoint_restored.connect(refresh_caves_guide)
	tunnels = TwilightTunnels.new()
	layout.add_child(tunnels)
	tunnels.setup(scene)
	habitat = TwilightHabitat.new()
	add_child(habitat)
	habitat.setup(scene,layout)
	expedition = TwilightExpedition.new()
	add_child(expedition)
	expedition.setup(scene,self)
	visibility = TwilightVisibility.new()
	add_child(visibility)
	var visibility_result: Error = visibility.setup(scene)
	if visibility_result!=OK: push_error("Twilight visibility setup failed")
	depth_gate = TwilightDepthGate.new()
	add_child(depth_gate)
	depth_gate.setup(scene)
	recovery = VesselRecoveryFlow.new()
	recovery.name = "VesselRecovery"
	add_child(recovery)
	recovery.setup(scene)
	hunt = TwilightHunt.new()
	add_child(hunt)
	hunt.setup(scene)
	# After the Twilight expedition: both chain the scan completion gate, each passing on ids it does not own.
	caves_site = DrownedCavesSite.new()
	caves_layout.add_child(caves_site)
	caves_site.setup(scene,self)
	caves_shrine = DrownedCavesShrine.new()
	caves_layout.add_child(caves_shrine)
	caves_shrine.setup(scene,self)
	vents_site = FurnaceVentsSite.new()
	vents_layout.add_child(vents_site)
	vents_site.setup(scene,self)
	vents_drill = FurnaceVentsDrill.new()
	vents_layout.add_child(vents_drill)
	vents_drill.setup(scene,self)
	plain_site = HollowPlainSite.new()
	plain_layout.add_child(plain_site)
	plain_site.setup(scene,self)
	plain_warden = HollowPlainWarden.new()
	plain_layout.add_child(plain_warden)
	plain_warden.setup(scene,self)
	state = scene.saves._state.journey.duplicate(true)
	scene.expedition_log.finish_available = can_finish
	scene.expedition_log.finish_requested.connect(offer_finish)
	scene.revision.ui.show_title()
func snapshot() -> Dictionary:
	return state.duplicate(true)
func active() -> bool:
	return state.phase=="twilight"
func at_station() -> bool:
	return state.phase=="refit"
func caves() -> bool:
	return state.phase=="caves"
func vents() -> bool:
	return state.phase=="vents"
func plain() -> bool:
	return state.phase=="plain"
func gardens() -> bool:
	return state.phase=="gardens"
func trench() -> bool:
	return state.phase=="trench"
## A deep chapter is being flown: the Twilight Shelf, the Drowned Caves, the Furnace Vents or the Hollow Plain.
func in_field() -> bool:
	return active() or caves() or vents() or plain() or gardens() or trench()
func pressure_fit() -> ExpeditionPressureFit:
	if trench(): return TRENCH_PRESSURE_FIT
	if gardens(): return GARDENS_PRESSURE_FIT
	if plain(): return PLAIN_PRESSURE_FIT
	if vents(): return VENTS_PRESSURE_FIT
	return CAVES_PRESSURE_FIT if caves() else PRESSURE_FIT
func near_tether() -> bool:
	if caves(): return scene.submarine.global_position.distance_to(DrownedCavesLayout.SPAWN)<=180
	if vents(): return scene.submarine.global_position.distance_to(FurnaceVentsLayout.SPAWN)<=180
	if plain(): return scene.submarine.global_position.distance_to(HollowPlainLayout.SPAWN)<=180
	if gardens(): return scene.submarine.global_position.distance_to(LumenGardensLayout.SPAWN)<=180
	if trench(): return scene.submarine.global_position.distance_to(HalvardTrenchLayout.SPAWN)<=180
	return active() and scene.submarine.global_position.distance_to(TwilightShelfLayout.SPAWN)<=180
func caves_unlocked() -> bool:
	return scene.missions.snapshot().get(String(TwilightShelfData.MISSION),{}).get("state")=="claimed"
func caves_entry_available() -> bool:
	return caves_entry_enabled and at_station() and caves_unlocked()
## The Furnace Vents open once Mara's required cave log is recorded, the same record the caves debrief needs.
func vents_unlocked() -> bool:
	return caves_unlocked() and scene.research.is_completed(DrownedCavesData.REQUIRED)
func vents_entry_available() -> bool:
	return vents_entry_enabled and at_station() and vents_unlocked()
## The Hollow Plain opens once the vents data core is recorded and the drill is decided (brief decision B).
func plain_unlocked() -> bool:
	return vents_unlocked() and scene.research.is_completed(FurnaceVentsData.REQUIRED) and scene.story.resolved(FurnaceVentsDrill.ENCOUNTER)
func plain_entry_available() -> bool:
	return plain_entry_enabled and at_station() and plain_unlocked()
## The Halcyon debrief for the plain: derived, never saved, offered once Mara's final log is recorded (HP-5).
func plain_debrief_available() -> bool:
	return plain_debrief_enabled and at_station() and plain_unlocked() and scene.research.is_completed(HollowPlainData.REQUIRED)
func plain_debrief_text() -> String:
	var parts: PackedStringArray = []
	parts.append("Okafor: Lantern-2, you are back on the radio. We lost you for the whole descent.\n\nWick: Mara's final recorder is archived. Lantern-1 is intact on the plain. She left it on purpose, following something she called a guide.\n\nOkafor: Then she is alive. Or she was, when she wrote it.")
	if scene.story.has_decision(HollowPlainWarden.ANSWER): parts.append("Wick: The Warden let us pass after we answered it. It followed us at a distance all the way back to the anchor.")
	elif scene.story.has_decision(HollowPlainWarden.DRIVE_OFF): parts.append("Wick: The Warden we drove off was wounded. I do not think the others will let that go.\n\nOkafor: Write down exactly what happened. All of it.")
	else: parts.append("Wick: The Warden is still lying across the way deeper. It is waiting for an answer.")
	var outposts: int = 0
	for id: StringName in HollowPlainData.outposts():
		if scene.research.is_completed(id): outposts += 1
	parts.append("Archived from the plain: %d of 2 outposts." % outposts)
	parts.append(_onward("Whatever Mara followed went deeper still.","Lantern-2 can descend to the Lumen Gardens from the dock.",gardens_entry_available(),gardens_entry_enabled,"The way down opens once the Warden is decided."))
	return "\n\n".join(parts)
func show_plain_debrief() -> void:
	if not plain_debrief_available(): return
	scene.revision.ui.dock_page.hide()
	scene.revision.ui.show_story_page("HALCYON / THE HOLLOW PLAIN",plain_debrief_text(),"Return to operations",_back_to_dock,&"PlainDebriefBack",_back_to_dock)
func plain_guidance() -> String:
	if plain_site.is_required_done() and not plain_warden.resolved(): return "✓ Mara's final log recorded · the Warden blocks the way deeper in the east: answer it or drive it off · no radio here"
	if plain_site.is_required_done(): return "✓ Mara's final log recorded · the Warden is decided · the outposts are optional · return to the anchor when ready"
	return "◇ Find Lantern-1 on the plain and scan Mara's recorder · ping to see the terrain · no radio contact with Halcyon"
func offer_plain() -> void:
	if not plain_entry_available(): return
	_show("THE HOLLOW PLAIN / DESCENT","Lantern-2 will be serviced and refitted with a 6,000 m pressure baseline, then lowered to the plain anchor at about 4,200 m. The plain is almost completely dark: ping to see the terrain. Radio contact with Halcyon will fail below the anchor. Lantern-1's beacon was last heard to the east. The plain anchor returns you to Halcyon.","Descend",descend_plain,&"BeginPlain")
	(scene.revision.ui.find_child("StoryBack",true,false) as Button).text = "Stay at Halcyon"
func descend_plain() -> void:
	if not plain_entry_available(): return
	await _transfer("plain",true)
## The Lumen Gardens open once Mara's final log is recorded and the Warden is decided (brief decision B).
func gardens_unlocked() -> bool:
	return plain_unlocked() and scene.research.is_completed(HollowPlainData.REQUIRED) and scene.story.resolved(HollowPlainWarden.ENCOUNTER)
func gardens_entry_available() -> bool:
	return gardens_entry_enabled and at_station() and gardens_unlocked()
## What Wick says on arrival, by the tier read on arrival: the cue that is not light alone (LG-2). DRAFT TEXT.
static func gardens_arrival_text(tier: int) -> String:
	match tier:
		StoryState.Tier.LISTENER: return "Wick: The reefs are lighting up as we pass, and the small lights are coming closer. I think they know this vessel."
		StoryState.Tier.HOSTILE: return "Wick: Every light ahead of us is going out. The small lights are leaving. I think they know what this vessel has done."
	return "Wick: The gardens are dim. The small lights are keeping their distance. They are watching us."
## The Halcyon debrief for the gardens: derived, never saved, offered once Mara's air pocket is recorded (LG-6). The
## radio is back: Okafor hears that Mara is alive. It reports the hull, the Vael as the current tier sees it, the
## optional records, and the Zone 7 teaser. DRAFT TEXT.
func gardens_debrief_available() -> bool:
	return gardens_debrief_enabled and at_station() and gardens_unlocked() and scene.research.is_completed(LumenGardensData.REQUIRED)
func gardens_debrief_text() -> String:
	var parts: PackedStringArray = []
	parts.append("Okafor: Lantern-2, you are back on the radio. Tell me you found her.\n\nWick: Mara is alive. She lives in an air pocket the Vael grew for her, in the gardens at six thousand metres. She is working with them as an interpreter.\n\nOkafor: ...Alive. Thank you. Tell me everything.")
	if scene.story.has_decision(LumenGardensHull.GRAFT): parts.append("Wick: Lantern-2 carries a Vael graft over her hull. Sethi's people grew it. Mara says it will hold in the trench.")
	elif LumenGardensHull.tethys_hull(scene.story): parts.append("Wick: Lantern-2 carries the Tethys pressure hull. It is rated for the trench.")
	else: parts.append("Wick: Lantern-2 still has no hull rated for the trench. Mara is waiting for an answer about that.")
	match scene.story.tier():
		StoryState.Tier.LISTENER: parts.append("Wick: The Vael came to meet us. Sethi called this vessel welcome.")
		StoryState.Tier.HOSTILE: parts.append("Wick: The Vael left when we arrived. I do not think they will come back for us.")
		_: parts.append("Wick: The Vael watched us from a distance. They have not decided about us yet.")
	var found: int = 0
	for id: StringName in [LumenGardensData.TERRACE,LumenGardensData.SEED_DRIFT]:
		if scene.research.is_completed(id): found += 1
	parts.append("Archived from the gardens: %d of 2 garden records." % found)
	parts.append(_onward("The Heart is at the bottom of the Halvard Trench, under Ith.","Lantern-2 can descend to the trench from the dock.",trench_entry_available(),trench_entry_enabled,"Lantern-2 cannot go down until she has a hull for the trench."))
	return "\n\n".join(parts)
func show_gardens_debrief() -> void:
	if not gardens_debrief_available(): return
	scene.revision.ui.dock_page.hide()
	scene.revision.ui.show_story_page("HALCYON / THE LUMEN GARDENS",gardens_debrief_text(),"Return to operations",_back_to_dock,&"GardensDebriefBack",_back_to_dock)
func gardens_guidance() -> String:
	if gardens_hull.resolved(): return "✓ Lantern-2 has a hull for the trench · return to the anchor"+("; the trench descent is at the Halcyon dock" if trench_entry_enabled else "")
	if gardens_site.is_required_done(): return "✓ Mara's air pocket found · speak with Mara beside the dome about a hull for the trench · the terrace and the seed drift are optional · no radio here"
	return "◇ Follow the gardens east to the lit dome against the far wall and scan it · no radio contact with Halcyon"
func offer_gardens() -> void:
	if not gardens_entry_available(): return
	_show("THE LUMEN GARDENS / DESCENT","Lantern-2 will be serviced and refitted with an 8,000 m pressure baseline, then lowered past the Warden's path to the gardens anchor at about 6,200 m. Radio contact with Halcyon will fail below the anchor. Something is lit against the far eastern wall. The gardens anchor returns you to Halcyon.","Descend",descend_gardens,&"BeginGardens")
	(scene.revision.ui.find_child("StoryBack",true,false) as Button).text = "Stay at Halcyon"
func descend_gardens() -> void:
	if not gardens_entry_available(): return
	await _transfer("gardens",true)
## The Halvard Trench opens once the Zone 6 hull is decided, whichever hull (brief decision B).
func trench_unlocked() -> bool:
	return gardens_unlocked() and scene.research.is_completed(LumenGardensData.REQUIRED) and scene.story.resolved(LumenGardensHull.ENCOUNTER)
func trench_entry_available() -> bool:
	return trench_entry_enabled and at_station() and trench_unlocked()
func trench_guidance() -> String:
	if trench_site.is_required_done(): return "✓ The way into the Cradle is recorded · it is not open in this build · Ith's terraces and the archive are optional · return to the anchor when ready"
	return "◇ Descend past Ith to the trench floor and scan the warm seam · ping to see the walls · no radio contact with Halcyon"
func offer_trench() -> void:
	if not trench_entry_available(): return
	_show("THE HALVARD TRENCH / DESCENT","Lantern-2 will be serviced and refitted with an 11,000 m pressure baseline, then lowered to an anchor at the lip of the Halvard Trench, about 8,250 m down. Radio contact with Halcyon will fail below the anchor. Ith is somewhere on the walls below. The trench anchor returns you to Halcyon.","Descend",descend_trench,&"BeginTrench")
	(scene.revision.ui.find_child("StoryBack",true,false) as Button).text = "Stay at Halcyon"
func descend_trench() -> void:
	if not trench_entry_available(): return
	await _transfer("trench",true)
## The Halcyon debrief for the trench: derived, never saved, offered once the Cradle's entrance is recorded (HT-6). It
## reports who stood with Lantern-2 (decision C, from the saved choices and the tier now, which nothing in the trench
## changes), how Tethys followed, Crane and her sub, the optional records, and the Zone 8 teaser. DRAFT TEXT.
func trench_debrief_available() -> bool:
	return trench_debrief_enabled and at_station() and trench_unlocked() and scene.research.is_completed(HalvardTrenchData.REQUIRED)
func trench_debrief_text() -> String:
	var parts: PackedStringArray = []
	parts.append("Okafor: Lantern-2, you are back on the radio. How deep did you go?\n\nWick: To the floor of the Halvard Trench, past Ith. There is a warm seam in the floor, wider than Lantern-2. It is the way into the Cradle. The Heart is under it.")
	match HalvardTrenchStand.allegiance(scene.story,scene.story.tier()):
		HalvardTrenchStand.ALLIED: parts.append("Wick: The Wardens came out of Ith with the Listeners and held a line across the trench. The Tethys drones never got below it.")
		HalvardTrenchStand.HUNTED: parts.append("Wick: The Wardens hunted us through Ith. The Tethys drones let us pass and held station like an escort.\n\nOkafor: Tethys does not escort anyone for nothing.")
		_: parts.append("Wick: The Vael watched from Ith and kept out of it. The Tethys drones were ours to deal with.")
	if HalvardTrenchTethys.route_for(scene.story)==&"beacon": parts.append("Wick: The drones were already waiting at the anchor when we arrived. I still do not know how they knew where we would be.")
	else: parts.append("Wick: The drones followed us down the trench from above.")
	if scene.research.is_completed(HalvardTrenchData.CRANE_SUB): parts.append("Wick: Director Crane went down past us in a Tethys deep sub. We have her hull on record, and her voice from the hydrophone.\n\nOkafor: Keep that record off the Tethys relay. All of it.")
	else: parts.append("Wick: Director Crane went down past us in a Tethys deep sub. She told us to stay out of the way.\n\nOkafor: Crane, in the trench herself. Then Tethys wants the Heart.")
	var found: int = 0
	for id: StringName in [HalvardTrenchData.ITH_TERRACES,HalvardTrenchData.KEEPER_ARCHIVE,HalvardTrenchData.CRANE_SUB]:
		if scene.research.is_completed(id): found += 1
	parts.append("Archived from the trench: %d of 3 optional records." % found)
	parts.append("Okafor: The Cradle is under that seam, and Crane is already at its door. That is where this ends; that region is not playable in this build.")
	return "\n\n".join(parts)
func show_trench_debrief() -> void:
	if not trench_debrief_available(): return
	scene.revision.ui.dock_page.hide()
	scene.revision.ui.show_story_page("HALCYON / THE HALVARD TRENCH",trench_debrief_text(),"Return to operations",_back_to_dock,&"TrenchDebriefBack",_back_to_dock)
## The Halcyon debrief for the vents: derived, never saved, offered once the data core is recorded (FV-6).
## It reports Tethys's response to the drill decision; the defence point itself was saved with the decision.
func vents_debrief_available() -> bool:
	return vents_debrief_enabled and at_station() and vents_unlocked() and scene.research.is_completed(FurnaceVentsData.REQUIRED)
func vents_debrief_text() -> String:
	var parts: PackedStringArray = []
	parts.append("Wick: The data core is archived. Director Crane has known for eleven months that Orison is drilling into something alive, and she asked Tethys to slow Lantern-1 down.\n\nOkafor: I am putting that in the station record. All of it.")
	if scene.story.has_decision(FurnaceVentsDrill.SABOTAGE):
		parts.append("Crane: Tethys has lost Orison's drill head and will not pay for this expedition. There is no allowance for the Furnace Vents.\n\nOkafor: The report says pressure failure. Leave it that way.")
	elif scene.story.has_decision(FurnaceVentsDrill.DEFEND):
		parts.append("Crane: Tethys is grateful. One research point has been credited to Lantern-2 for the defence of Orison.\n\nOkafor: The Wardens will not forget that pulse. Neither will I.")
	else:
		parts.append("Okafor: The drill is still turning, and the Wardens are still fighting it. That decision is still waiting at the drill head.")
	match FurnaceVentsGuide.variant(scene.story):
		&"listeners": parts.append("Wick: The lights under the shelf went out once we were past them. They were for us.")
		&"keepers": parts.append("Wick: Nothing lit the way down there. I think something chose not to.")
	var recorded: int = 0
	for id: StringName in FurnaceVentsData.ids():
		if scene.research.is_completed(id): recorded += 1
	parts.append("Archived from the vents: %d of %d records." % [recorded,FurnaceVentsData.ids().size()])
	parts.append(_onward("Mara went further down than Orison, onto the Hollow Plain.","Lantern-2 can descend from the dock.",plain_entry_available(),plain_entry_enabled,"The way down opens once the drill is decided."))
	return "\n\n".join(parts)
func show_vents_debrief() -> void:
	if not vents_debrief_available(): return
	scene.revision.ui.dock_page.hide()
	scene.revision.ui.show_story_page("HALCYON / THE FURNACE VENTS",vents_debrief_text(),"Return to operations",_back_to_dock,&"VentsDebriefBack",_back_to_dock)
func refresh_vents_guide() -> void:
	vents_guide.set_enabled(vents() and FurnaceVentsGuide.available(scene.story))
func vents_guidance() -> String:
	if vents_site.is_required_done() and not vents_drill.resolved(): return "✓ Crane's messages recorded · decide at Orison's drill head, where the Wardens are attacking · the other records are optional"
	if vents_site.is_required_done(): return "✓ Crane's messages recorded · the drill is decided · the other records are optional · return to the anchor when ready"
	return "◇ Reach the drone wreck in the east and scan its data core · cross the heat curtain between pulses or take the cool bypass · keep the sonar quiet near drones"
## The Halcyon debrief for the caves: derived, never saved, offered once Mara's required log is recorded.
func caves_debrief_available() -> bool:
	return caves_debrief_enabled and at_station() and caves_unlocked() and scene.research.is_completed(DrownedCavesData.REQUIRED)
func caves_debrief_text() -> String:
	var parts: PackedStringArray = []
	parts.append("Wick: Mara's recorder is archived. The wall in the far chamber describes a meeting between two peoples that ended in violence on both sides, and a vow made afterwards.\n\nOkafor: She was right. The Choir is a language.")
	match DrownedCavesGuide.variant(scene.story):
		&"guide": parts.append("Okafor: The animal you freed kept its distance and lit the way. We owe it more than a line in a report.")
		&"guide_lost": parts.append("Okafor: The animal that would have gone first is dead. We found the way ourselves.")
		&"captured": parts.append("Crane: The specimen is safe aboard. The caves were quiet; I would not read much into that.")
		&"lost": parts.append("Okafor: The animal died in the net, and the caves answered with silence. Record both.")
	if scene.story.has_decision(DrownedCavesData.CRYSTAL_LEAVE): parts.append("Okafor: You left the crystal in its niche. Something there noticed. I do not think it minded.")
	elif scene.story.has_decision(DrownedCavesData.CRYSTAL_TAKE): parts.append("Crane: Tethys has the crystal, and Lantern-2's sonar reaches %.0f units farther for it.\n\nOkafor: Write down what you took." % DrownedCavesData.CALIBRATION.sonar_range_bonus)
	else: parts.append("Okafor: The shrine is still there for anyone who goes back.")
	var recorded: int = 0
	for id: StringName in DrownedCavesData.ids():
		if scene.research.is_completed(id): recorded += 1
	parts.append("Archived from the site: %d of %d records. Nothing is awarded for this debrief." % [recorded,DrownedCavesData.ids().size()])
	parts.append(_onward("Mara's trail goes deeper, to the Furnace Vents below the caves.","Lantern-2 can descend from the dock.",vents_entry_available(),vents_entry_enabled,"The way down is not ready yet."))
	return "\n\n".join(parts)
## A debrief's last line: Okafor names the next region, and promises the descent only when the dock offers it (Codex on
## #100). Otherwise it says what is still needed, or that a facilitator has closed the descent for this session.
func _onward(lead: String,open: String,available: bool,enabled: bool,needed: String) -> String:
	var tail: String = open if available else (needed if enabled else "That descent is not open in this session.")
	return "Okafor: %s %s" % [lead,tail]
func show_caves_debrief() -> void:
	if not caves_debrief_available(): return
	scene.revision.ui.dock_page.hide()
	scene.revision.ui.show_story_page("HALCYON / THE DROWNED CAVES",caves_debrief_text(),"Return to operations",_back_to_dock,&"CavesDebriefBack",_back_to_dock)
func _back_to_dock() -> void:
	scene.revision.ui.radio_page.hide()
	scene.revision.ui.show_dock()
## The dock expedition log: Twilight's entries, then any recorded cave records.
func log_text() -> String:
	var parts: PackedStringArray = [expedition.log_text()]
	for entry: NarrativeEntry in caves_site.entries(): parts.append(entry.title+"\n"+entry.text)
	for entry: NarrativeEntry in vents_site.entries(): parts.append(entry.title+"\n"+entry.text)
	for entry: NarrativeEntry in plain_site.entries(): parts.append(entry.title+"\n"+entry.text)
	for entry: NarrativeEntry in gardens_site.entries(): parts.append(entry.title+"\n"+entry.text)
	for entry: NarrativeEntry in trench_site.entries(): parts.append(entry.title+"\n"+entry.text)
	return "\n\n".join(parts)
func refresh_caves_guide() -> void:
	caves_guide.set_enabled(caves() and DrownedCavesGuide.available(scene.story))
func caves_guidance() -> String:
	if caves_site.is_required_done() and not caves_shrine.resolved(): return "✓ Mara's log recorded · the paintings, glyph wall and a crystal shrine are optional · return to the anchor when ready"
	if caves_site.is_required_done(): return "✓ Mara's log recorded · the paintings and glyph wall are optional · return to the anchor when ready"
	if DrownedCavesGuide.available(scene.story): return "◇ Follow the freed animal's lights east, or not · reach the far chamber and scan Mara's recorder · watch oxygen"
	return "◇ Follow the passage east · reach the far chamber and scan Mara's recorder · squeeze through or blast the shortcut · watch oxygen"
func can_finish() -> bool:
	return scene.chapter.active and not scene.chapter.concluded() and scene.chapter.state() in ["accepted","completed"] \
		and scene.research.is_completed(SunlitShallowsData.BUOY) and scene.story.resolved(LightBloomEncounter.ENCOUNTER)
func _show(title: String,body: String,action: String,callback: Callable,id: StringName) -> void:
	if transitioning: return
	scene.submarine.set_simulation_enabled(false)
	scene.submarine.velocity = Vector2.ZERO
	scene.expedition_log.hide()
	scene.revision.ui.notifications.collapse()
	_prompt_open = true
	scene.revision.ui.show_story_page(title,body,action,callback,id,_dismiss)
func _dismiss() -> void:
	_prompt_open = false
	scene.revision.ui.radio_page.hide()
	if at_station(): show_station()
	else: scene.resume_route()
func offer_finish() -> void:
	if not can_finish(): return
	_show("MARA'S RECORDING / EXPEDITION SECURED","The recording is safely aboard. Return directly to Halcyon for a debrief, or remain to explore. Your observations and light-bloom decision are preserved.","Finish chapter",_finish,&"FinishChapterAtBuoy")
	var back: Button = scene.revision.ui.find_child("StoryBack",true,false) as Button
	back.text = "Keep exploring"
func _finish() -> void:
	if transitioning: return
	var result: Error = scene.saves.finish_sunlit_return()
	if result!=OK:
		scene.revision.ui.add_story_notice(FINISH_OXYGEN_REFUSAL if scene.submarine.resource_system.oxygen<=0.0 else "Return not saved. Evidence retained; retry after checkpoint recovery.")
		return
	await settle_camera()
	_prompt_open = false
	scene.chapter.show_conclusion()
func offer_deploy() -> void:
	if not scene.chapter.concluded(): return
	_show("THE TWILIGHT SHELF / DEEP DEPLOYMENT","Lantern-2 will be serviced and commissioned with a 1,000 m baseline pressure fit before deployment at 350 m. Existing research bonuses carry over. A nearby ascent tether provides return and refit access. Explore the west and east passages.\n\nFollow the severed sensor line and investigate the historic whaler in either order. Recover Mara's field record, record the untranslated marking and investigate the trapped living contact. Return through the ascent tether for a debrief. Optional loggers and thermal-vent pockets can be explored without weapons.","Begin deep expedition",deploy,&"BeginTwilight")
func deploy() -> void:
	if not scene.chapter.concluded(): return
	await _transfer("twilight",not state.commissioned)
func offer_caves() -> void:
	if not caves_entry_available(): return
	var minutes: String = "%.0f" % (CAVES_RESOURCES.max_oxygen/CAVES_RESOURCES.oxygen_drain_per_second/60.0)
	_show("THE DROWNED CAVES / DESCENT","Lantern-2 will be serviced and refitted with a 2,000 m pressure baseline, then lowered to the cave anchor at about 1,200 m. A flooded passage leads east to a far chamber where Mara's trail ends. Oxygen drains much faster here: a full tank lasts about "+minutes+" minutes. The cave anchor returns you to Halcyon, and you may come back.","Descend",descend_caves,&"BeginCaves")
	(scene.revision.ui.find_child("StoryBack",true,false) as Button).text = "Stay at Halcyon"
func descend_caves() -> void:
	if not caves_entry_available(): return
	await _transfer("caves",true)
func offer_vents() -> void:
	if not vents_entry_available(): return
	_show("THE FURNACE VENTS / DESCENT","Lantern-2 will be serviced and refitted with a 4,000 m pressure baseline, then lowered to the vent anchor at about 2,200 m. A heat curtain blocks the direct way east: cross it between pulses, or take the longer cool bypass under the shelf. Tethys drones patrol beyond it. A wrecked drone in the east may still hold its data core. The cooling plant works harder here, so battery drains faster. The vent anchor returns you to Halcyon.","Descend",descend_vents,&"BeginVents")
	(scene.revision.ui.find_child("StoryBack",true,false) as Button).text = "Stay at Halcyon"
func descend_vents() -> void:
	if not vents_entry_available(): return
	await _transfer("vents",true)
func offer_return() -> void:
	if not near_tether(): return
	var title: String = "CAVE ANCHOR / HALCYON TRANSFER" if caves() else ("VENT ANCHOR / HALCYON TRANSFER" if vents() else ("PLAIN ANCHOR / HALCYON TRANSFER" if plain() else ("GARDENS ANCHOR / HALCYON TRANSFER" if gardens() else ("TRENCH ANCHOR / HALCYON TRANSFER" if trench() else "ASCENT TETHER / HALCYON TRANSFER"))))
	_show(title,"Return to Halcyon for repair, supplies and research refitting. Resume from this deployment pocket afterward; expedition records remain intact.","Return to Halcyon",return_to_station,&"ReturnHalcyon")
	(scene.revision.ui.find_child("StoryBack",true,false) as Button).text = "Stay here"
func return_to_station() -> void:
	if not near_tether(): return
	await _transfer("refit",true)
func resume_expedition() -> void:
	if not at_station(): return
	await _transfer("twilight",false)
func _arrival_notice(phase: String) -> void:
	if phase=="trench":
		scene.revision.ui.notifications.renew("trench-arrival")
		scene.revision.ui.notifications.enqueue("trench-arrival","Wick: Lantern-2 is at the lip of the Halvard Trench, about 8,250 metres down. It is darker here than anywhere we have been: ping to see the walls. There is no radio contact with Halcyon. The floor is about 2,400 metres below us. The anchor returns to Halcyon.","Wick")
		return
	if phase=="gardens":
		# Each arrival says what this visit's tier looks like, even if an earlier visit said something else (Codex on #90).
		scene.revision.ui.notifications.renew("gardens-tier")
		scene.revision.ui.notifications.enqueue("gardens-tier",gardens_arrival_text(gardens_tier),"Wick")
		scene.revision.ui.notifications.enqueue("gardens-arrival","Lantern-2 is at the gardens anchor, deeper than any human vessel has been. The water is warmer than it should be. There is no radio contact with Halcyon. There is a light against the far wall to the east. The anchor returns to Halcyon.","Wick")
		return
	if phase=="plain":
		scene.revision.ui.notifications.enqueue("plain-radio-lost","Wick: Okafor's last transmission broke up at the anchor: \"...hear you, Lantern-2, we're losing the...\" Nothing since. From here it is just us.","Wick")
		scene.revision.ui.notifications.enqueue("plain-arrival","Lantern-2 is at the plain anchor. Flat sediment in every direction, and almost no light. The headlight reaches a few metres; a sonar ping shows the terrain for a few seconds. Lantern-1's beacon should be somewhere east. The anchor returns to Halcyon.","Wick")
		return
	if phase=="vents":
		var reaction: String = FurnaceVentsGuide.reaction(scene.story)
		if not reaction.is_empty(): scene.revision.ui.notifications.enqueue("vents-crystal",reaction,"Wick")
		scene.revision.ui.notifications.enqueue("vents-arrival","Lantern-2 is at the vent anchor. The water is warm. Orison's drill string hangs to the east, past a heat curtain that pulses on a cycle. A cooler way runs under the shelf. Tethys drones patrol beyond it, and they hear our sonar. A wrecked drone in the east may still hold its data. The anchor returns to Halcyon.","Wick")
		return
	if phase!="caves": return
	scene.revision.ui.notifications.enqueue("caves-arrival","Lantern-2 is at the cave anchor. A flooded passage leads east to the far chamber where Mara's trail ends. Oxygen is the clock here; the anchor returns to Halcyon.","Wick")
	# One text-only line for how the Twilight sentinel choice reads here (DC-3). No variant is hostile.
	var reaction: String = DrownedCavesGuide.reaction(scene.story)
	if not reaction.is_empty(): scene.revision.ui.notifications.enqueue("caves-sentinel",reaction,"Wick")
func _transfer(phase: String,restock: bool) -> void:
	if transitioning: return
	var first_deployment: bool = phase=="twilight" and not state.commissioned
	var result: Error = scene.saves.transfer_chapter(phase,restock)
	if result!=OK:
		scene.revision.ui.add_story_notice("Transfer not saved; current expedition preserved. Retry after recovery.")
		return
	await settle_camera()
	_prompt_open = false
	scene.revision.ui.radio_page.hide()
	scene.revision.ui.dock_page.hide()
	scene.revision.ui.title_page.hide()
	if at_station(): show_station()
	else:
		scene.resume_route()
		_arrival_notice(phase)
		if first_deployment: scene.revision.ui.notifications.enqueue("twilight-arrival","Lantern-2 is commissioned for the deeper shelf. The ascent tether is behind us. The eastern cable is broken; the western gallery holds older wrecks. Investigate either approach, keep the records and return here for Halcyon.","Wick")
func show_station() -> void:
	scene.station.interact(scene.submarine)
	scene.revision.docking_report = "HALCYON TRANSFER · Supplies serviced · Expedition records preserved"
	scene.revision.ui.show_dock()
func prepare(value: Dictionary) -> void:
	state = value.duplicate(true)
	scene.exploration_map.presentation_name = "TWILIGHT SHELF" if active() else ("DROWNED CAVES" if caves() else ("FURNACE VENTS" if vents() else ("HOLLOW PLAIN" if plain() else ("LUMEN GARDENS" if gardens() else ("HALVARD TRENCH" if trench() else "CONTINENTAL SHELF")))))
	scene.chapter._activate(not in_field() and state.phase!="prototype")
	layout.set_enabled(active())
	caves_layout.set_enabled(caves())
	vents_layout.set_enabled(vents())
	plain_layout.set_enabled(plain())
	plain_site.set_enabled(plain())
	plain_warden.set_enabled(plain())
	gardens_layout.set_enabled(gardens())
	trench_layout.set_enabled(trench())
	if trench():
		trench_tier = scene.story.tier()
		trench_pressure.reset_visit()
	trench_pressure.set_enabled(trench())
	trench_site.set_enabled(trench())
	trench_tethys.set_enabled(trench())
	trench_stand.set_enabled(trench())
	if trench():
		trench_tethys.configure()
		trench_stand.configure()
	if gardens():
		gardens_tier = scene.story.tier()
		gardens_lights.configure(gardens_tier)
		gardens_vael.configure(gardens_tier)
	gardens_lights.set_enabled(gardens())
	gardens_site.set_enabled(gardens())
	gardens_vael.set_enabled(gardens())
	gardens_hull.set_enabled(gardens())
	# Radio silence from Zone 5 on (gardens brief decision G): hold Halcyon voices; deliver what was held at the dock.
	# In the trench Crane can also be heard, on the hydrophone, from her own sub (decision H).
	var voices: Array[String] = PLAIN_VOICES.duplicate()
	if trench(): voices.append(HalvardTrenchTethys.CRANE_SOURCE)
	if plain() or gardens() or trench(): scene.revision.ui.notifications.hold = func(source: String) -> bool: return source not in voices
	elif scene.revision.ui.notifications.hold.is_valid(): scene.revision.ui.notifications.release_held()
	vents_field.set_enabled(vents())
	vents_drones.set_enabled(vents())
	vents_site.set_enabled(vents())
	vents_drill.set_enabled(vents())
	refresh_vents_guide()
	caves_tunnels.set_enabled(caves())
	caves_site.set_enabled(caves())
	caves_shrine.set_enabled(caves())
	refresh_caves_guide()
	habitat.set_enabled(active())
	tunnels.set_enabled(active())
	hunt.set_enabled(active())
	expedition.set_enabled(active())
	var pools: SubmarineResourceSystem = scene.submarine.resource_system
	var profile: SubmarineResourceConfig = CAVES_RESOURCES if caves() else (VENTS_RESOURCES if vents() else (PLAIN_RESOURCES if plain() else (GARDENS_RESOURCES if gardens() else (TRENCH_RESOURCES if trench() else (preload("res://resources/balance/twilight_resources.tres") if active() else _shallow_resources)))))
	if pools.configuration!=profile:
		var battery: float = pools.battery
		var oxygen: float = pools.oxygen
		pools.configure(profile)
		pools.restore_snapshot(battery,oxygen)
	if not ACTION_COSTS.is_valid():
		push_error("Invalid Twilight action costs")
		return
	var ping_result: Error = scene.submarine.sonar.set_battery_cost(ACTION_COSTS.ping_battery if in_field() else _shallow_ping_cost)
	var torpedo_result: Error = scene.torpedoes.set_battery_cost(ACTION_COSTS.torpedo_battery if in_field() else _shallow_torpedo_cost)
	if ping_result!=OK or torpedo_result!=OK: push_error("Regional action cost selection failed")
	scene.chapter.dressing.set_legacy_hidden(in_field() or scene.chapter.active)
	if not in_field():
		scene.exploration_map.canvas.chart_caption = ""
		scene.exploration_map.canvas.public_anchor = Vector2.INF
	var title: Label = scene.route_menu.find_child("Title",true,false) as Label
	if title!=null: title.text = "TWILIGHT SHELF / PAUSED" if active() else ("DROWNED CAVES / PAUSED" if caves() else ("FURNACE VENTS / PAUSED" if vents() else ("HOLLOW PLAIN / PAUSED" if plain() else ("LUMEN GARDENS / PAUSED" if gardens() else ("HALVARD TRENCH / PAUSED" if trench() else _pause_title)))))
	if caves():
		(scene.route_menu.get_node("%Brief") as Label).text = "The Drowned Caves: follow the flooded passage east to the far chamber and scan Mara's recorder; the rest is optional. Oxygen drains much faster here. Return through the cave anchor for Halcyon."
		(scene.hud.identity_container().get_node("Vessel") as Label).text = "LANTERN-2"
		scene.region.spawn.position = DrownedCavesLayout.SPAWN
		scene.region.camera_bounds = DrownedCavesLayout.CAMERA
		scene.region.configure_camera(scene.submarine.get_node("Camera2D") as Camera2D)
		scene.missions.progress_filter = func(id: StringName) -> bool: return id==TwilightShelfData.MISSION
		scene.narrative.entries_provider = entries
		scene.narrative.conclusion_provider = func() -> bool: return false
		scene.narrative.debrief_ready_provider = func() -> bool: return false
		scene.narrative.guidance_provider = caves_guidance
	elif vents():
		(scene.route_menu.get_node("%Brief") as Label).text = "The Furnace Vents: scan the wrecked drone's data core in the east. Cross the heat curtain between pulses or take the cool bypass under the shelf. Return through the vent anchor for Halcyon."
		(scene.hud.identity_container().get_node("Vessel") as Label).text = "LANTERN-2"
		scene.region.spawn.position = FurnaceVentsLayout.SPAWN
		scene.region.camera_bounds = FurnaceVentsLayout.CAMERA
		scene.region.configure_camera(scene.submarine.get_node("Camera2D") as Camera2D)
		scene.missions.progress_filter = func(id: StringName) -> bool: return id==TwilightShelfData.MISSION
		scene.narrative.entries_provider = entries
		scene.narrative.conclusion_provider = func() -> bool: return false
		scene.narrative.debrief_ready_provider = func() -> bool: return false
		scene.narrative.guidance_provider = vents_guidance
	elif plain():
		(scene.route_menu.get_node("%Brief") as Label).text = "The Hollow Plain: find Lantern-1 and scan Mara's recorder. There is no radio contact with Halcyon here. Ping to see the terrain. Return through the plain anchor for Halcyon."
		(scene.hud.identity_container().get_node("Vessel") as Label).text = "LANTERN-2"
		scene.region.spawn.position = HollowPlainLayout.SPAWN
		scene.region.camera_bounds = HollowPlainLayout.CAMERA
		scene.region.configure_camera(scene.submarine.get_node("Camera2D") as Camera2D)
		scene.missions.progress_filter = func(id: StringName) -> bool: return id==TwilightShelfData.MISSION
		scene.narrative.entries_provider = entries
		scene.narrative.conclusion_provider = func() -> bool: return false
		scene.narrative.debrief_ready_provider = func() -> bool: return false
		scene.narrative.guidance_provider = plain_guidance
	elif gardens():
		(scene.route_menu.get_node("%Brief") as Label).text = "The Lumen Gardens: follow the gardens east to the lit dome against the far wall and scan it. There is no radio contact with Halcyon here. Return through the gardens anchor for Halcyon."
		(scene.hud.identity_container().get_node("Vessel") as Label).text = "LANTERN-2"
		scene.region.spawn.position = LumenGardensLayout.SPAWN
		scene.region.camera_bounds = LumenGardensLayout.CAMERA
		scene.region.configure_camera(scene.submarine.get_node("Camera2D") as Camera2D)
		scene.missions.progress_filter = func(id: StringName) -> bool: return id==TwilightShelfData.MISSION
		scene.narrative.entries_provider = entries
		scene.narrative.conclusion_provider = func() -> bool: return false
		scene.narrative.debrief_ready_provider = func() -> bool: return false
		scene.narrative.guidance_provider = gardens_guidance
	elif trench():
		(scene.route_menu.get_node("%Brief") as Label).text = "The Halvard Trench: descend past Ith to the trench floor and scan the warm seam. There is no radio contact with Halcyon here. Ping to see the walls. Return through the trench anchor for Halcyon."
		(scene.hud.identity_container().get_node("Vessel") as Label).text = "LANTERN-2"
		scene.region.spawn.position = HalvardTrenchLayout.SPAWN
		scene.region.camera_bounds = HalvardTrenchLayout.CAMERA
		scene.region.configure_camera(scene.submarine.get_node("Camera2D") as Camera2D)
		scene.missions.progress_filter = func(id: StringName) -> bool: return id==TwilightShelfData.MISSION
		scene.narrative.entries_provider = entries
		scene.narrative.conclusion_provider = func() -> bool: return false
		scene.narrative.debrief_ready_provider = func() -> bool: return false
		scene.narrative.guidance_provider = trench_guidance
	elif scene.narrative.guidance_provider==caves_guidance or scene.narrative.guidance_provider==vents_guidance or scene.narrative.guidance_provider==plain_guidance or scene.narrative.guidance_provider==gardens_guidance or scene.narrative.guidance_provider==trench_guidance:
		scene.narrative.guidance_provider = expedition.guidance
	if active():
		(scene.route_menu.get_node("%Brief") as Label).text = "Trace the severed line, recover Mara's field log, inspect the western whaler and resolve the trapped contact in either order. Optional loggers are not required. Return through the ascent tether for Halcyon refit and debrief."
		(scene.hud.identity_container().get_node("Vessel") as Label).text = "LANTERN-2"
		scene.region.spawn.position = TwilightShelfLayout.SPAWN
		scene.region.camera_bounds = TwilightShelfLayout.CAMERA
		scene.region.configure_camera(scene.submarine.get_node("Camera2D") as Camera2D)
		scene.missions.progress_filter = func(id: StringName) -> bool: return id==TwilightShelfData.MISSION
		scene.narrative.entries_provider = entries
		scene.narrative.conclusion_provider = func() -> bool: return false
		scene.narrative.debrief_ready_provider = func() -> bool: return false
		scene.narrative.guidance_provider = expedition.guidance
	refresh()
func refresh() -> void:
	if trench():
		scene.exploration_map.presentation_bounds = Rect2(HalvardTrenchLayout.CAMERA)
		scene.exploration_map.canvas.has_report = false
		scene.exploration_map.canvas.survey_enabled = false
		scene.exploration_map.canvas.chart_caption = "HALVARD TRENCH / SURVEYED EXTENT"
		scene.exploration_map.canvas.public_anchor = HalvardTrenchLayout.SPAWN
		(scene.exploration_map.find_child("Legend",true,false) as Label).text = "▲ YOU / vessel position\n◇ TRENCH ANCHOR / Halcyon access\n— Surveyed extent"
		scene.exploration_map.refresh()
	elif gardens():
		scene.exploration_map.presentation_bounds = Rect2(LumenGardensLayout.CAMERA)
		scene.exploration_map.canvas.has_report = false
		scene.exploration_map.canvas.survey_enabled = false
		scene.exploration_map.canvas.chart_caption = "LUMEN GARDENS / SURVEYED EXTENT"
		scene.exploration_map.canvas.public_anchor = LumenGardensLayout.SPAWN
		(scene.exploration_map.find_child("Legend",true,false) as Label).text = "▲ YOU / vessel position\n◇ GARDENS ANCHOR / Halcyon access\n— Surveyed extent"
		scene.exploration_map.refresh()
	elif plain():
		scene.exploration_map.presentation_bounds = Rect2(HollowPlainLayout.CAMERA)
		scene.exploration_map.canvas.has_report = false
		scene.exploration_map.canvas.survey_enabled = false
		scene.exploration_map.canvas.chart_caption = "HOLLOW PLAIN / SURVEYED EXTENT"
		scene.exploration_map.canvas.public_anchor = HollowPlainLayout.SPAWN
		(scene.exploration_map.find_child("Legend",true,false) as Label).text = "▲ YOU / vessel position\n◇ PLAIN ANCHOR / Halcyon access\n— Surveyed extent"
		scene.exploration_map.refresh()
	elif vents():
		scene.exploration_map.presentation_bounds = Rect2(FurnaceVentsLayout.CAMERA)
		scene.exploration_map.canvas.has_report = false
		scene.exploration_map.canvas.survey_enabled = false
		scene.exploration_map.canvas.chart_caption = "FURNACE VENTS / SURVEYED EXTENT"
		scene.exploration_map.canvas.public_anchor = FurnaceVentsLayout.SPAWN
		(scene.exploration_map.find_child("Legend",true,false) as Label).text = "▲ YOU / vessel position\n◇ VENT ANCHOR / Halcyon access\n— Surveyed extent"
		scene.exploration_map.refresh()
	elif caves():
		scene.exploration_map.presentation_bounds = Rect2(DrownedCavesLayout.CAMERA)
		scene.exploration_map.canvas.has_report = false
		scene.exploration_map.canvas.survey_enabled = false
		scene.exploration_map.canvas.chart_caption = "DROWNED CAVES / SURVEYED EXTENT"
		scene.exploration_map.canvas.public_anchor = DrownedCavesLayout.SPAWN
		(scene.exploration_map.find_child("Legend",true,false) as Label).text = "▲ YOU / vessel position\n◇ CAVE ANCHOR / Halcyon access\n— Surveyed extent"
		scene.exploration_map.refresh()
	elif active():
		scene.exploration_map.presentation_bounds = Rect2(TwilightShelfLayout.CAMERA)
		scene.exploration_map.canvas.has_report = false
		scene.exploration_map.canvas.survey_enabled = false
		scene.exploration_map.canvas.chart_caption = "TWILIGHT SHELF / PUBLIC EXTENT"
		scene.exploration_map.canvas.public_anchor = TwilightShelfLayout.SPAWN
		(scene.exploration_map.find_child("Legend",true,false) as Label).text = "▲ YOU / vessel position\n◇ ASCENT TETHER / Halcyon access\n— PUBLIC survey boundary"
		scene.exploration_map.refresh()
	if scene.mission_tracker!=null: scene.mission_tracker.refresh()
func continue_from_title() -> void:
	if transitioning or scene.saves.continue_expedition()!=OK: return
	await settle_camera()
	scene.revision.ui.title_page.hide()
	if active() and scene.missions.snapshot()[String(TwilightShelfData.MISSION)].state=="available": scene.missions.accept(TwilightShelfData.MISSION)
	if at_station(): show_station()
	else: scene.resume_route()

func entries() -> Array[NarrativeEntry]:
	var result: Array[NarrativeEntry] = scene.chapter.entries()
	result.append_array(expedition.entries())
	result.append_array(caves_site.entries())
	result.append_array(vents_site.entries())
	result.append_array(plain_site.entries())
	result.append_array(gardens_site.entries())
	result.append_array(trench_site.entries())
	return result

func settle_camera() -> void:
	# The wait belongs to this node, so freeing a region cannot resume a dead coroutine.
	if not transitioning:
		transitioning = true
		_settle_frames = 2
		var world: Node2D = scene.get_node("WorldRoot") as Node2D
		_settle_world_visible = world.visible
		world.hide()
		set_physics_process(true)
	await camera_settled

func _physics_process(_delta: float) -> void:
	if not transitioning or scene.is_queued_for_deletion():
		set_physics_process(false)
		return
	_settle_frames -= 1
	if _settle_frames>0: return
	set_physics_process(false)
	var camera: Camera2D = scene.submarine.get_node("Camera2D") as Camera2D
	camera.reset_physics_interpolation()
	camera.reset_smoothing()
	camera.force_update_scroll()
	(scene.get_node("WorldRoot") as Node2D).visible = _settle_world_visible
	transitioning = false
	camera_settled.emit()

func hazard_prompt() -> String:
	var heat: String = vents_field.hazard_prompt() if vents_field!=null else ""
	if not heat.is_empty(): return heat
	var text: String = tunnels.hazard_prompt() if tunnels!=null else ""
	return text if not text.is_empty() else (habitat.hazard_prompt() if habitat!=null else "")
func unsafe_at(at: Vector2) -> bool:
	return (habitat!=null and habitat.unsafe_at(at)) or (tunnels!=null and tunnels.unsafe_at(at)) or (vents_field!=null and vents_field.unsafe_at(at))
