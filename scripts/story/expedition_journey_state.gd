class_name ExpeditionJourneyState
extends RefCounted
## Validated chapter location/commissioning, stored inside the expedition checkpoint.
const SHELF: String = "continental_shelf"
const TWILIGHT: String = "twilight_shelf"
const CAVES: String = "drowned_caves"
const VENTS: String = "furnace_vents"
const PLAIN: String = "hollow_plain"
const GARDENS: String = "lumen_gardens"
const TRENCH: String = "halvard_trench"
static func fresh() -> Dictionary:
	return {"phase":"sunlit","commissioned":false}
static func region(state: Dictionary) -> String:
	match state.phase:
		"twilight": return TWILIGHT
		"caves": return CAVES
		"vents": return VENTS
		"plain": return PLAIN
		"gardens": return GARDENS
		"trench": return TRENCH
	return SHELF
static func valid(value: Variant, progress: Dictionary) -> bool:
	if not value is Dictionary or value.size()!=2 or value.get("phase") not in ["sunlit","twilight","refit","prototype","caves","vents","plain","gardens","trench"] or not value.get("commissioned") is bool: return false
	if value.phase in ["twilight","refit","caves","vents","plain","gardens","trench"] and not value.commissioned: return false
	# The Drowned Caves are reachable only after the Twilight debrief is claimed.
	if value.phase=="caves":
		var twilight: Variant = progress.missions.get(String(TwilightShelfData.MISSION),{})
		if not twilight is Dictionary or twilight.get("state")!="claimed": return false
	# The Furnace Vents are reachable only after Mara's required cave log is recorded (FV-1).
	if value.phase=="vents" and String(DrownedCavesData.REQUIRED) not in progress.research: return false
	# The Hollow Plain needs the vents data core as well (HP-1). The drill decision is checked by the schema.
	if value.phase=="plain" and (String(DrownedCavesData.REQUIRED) not in progress.research or String(FurnaceVentsData.REQUIRED) not in progress.research): return false
	# The Lumen Gardens need Mara's final log from the plain as well (LG-1). The Warden decision is checked by the schema.
	if value.phase=="gardens" and (String(DrownedCavesData.REQUIRED) not in progress.research or String(FurnaceVentsData.REQUIRED) not in progress.research or String(HollowPlainData.REQUIRED) not in progress.research): return false
	# The Halvard Trench needs Mara's air pocket as well (HT-1). The hull decision is checked by the schema.
	if value.phase=="trench" and (String(DrownedCavesData.REQUIRED) not in progress.research or String(FurnaceVentsData.REQUIRED) not in progress.research or String(HollowPlainData.REQUIRED) not in progress.research or String(LumenGardensData.REQUIRED) not in progress.research): return false
	if value.commissioned:
		var record: Variant = progress.missions.get(String(SunlitShallowsData.MISSION),{})
		if not record is Dictionary or record.get("state")!="claimed": return false
	return true
