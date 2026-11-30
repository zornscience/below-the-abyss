class_name LumenGardensData
extends RefCounted
## LG-3: the Lumen Gardens records. Authored facts only; the scan registries and the research list own progress.
## Three records: Mara's air pocket (required: reaching her), a cultivated reef terrace and a seed-pod drift
## (optional). No research points, no experience, no mission.
## EVERY LINE OF TEXT BELOW IS NEW AND AWAITS DESIGNER EDITING. It stays within the Story Bible (pages 3 and 7):
## Vael farmland, cultivated reefs, drifting seed pods, warm currents, living light; nothing in Ith is built, everything
## is cultivated; Mara lives in a Vael-grown air pocket. Her account and Sethi are LG-4, not here.
const AIR_POCKET: StringName = &"gardens-mara-air-pocket"
const TERRACE: StringName = &"gardens-reef-terrace"
const SEED_DRIFT: StringName = &"gardens-seed-drift"
const REQUIRED: StringName = AIR_POCKET
## Mara's air pocket: a Vael-grown dome against the eastern wall, the gardens' landmark.
const DOME_AT: Vector2 = Vector2(68400,26200)
const DOME_RADIUS: float = 360.0
static func records() -> Array[Dictionary]:
	return [
		{"id":String(AIR_POCKET),"title":"Mara's air pocket","at":DOME_AT+Vector2(-420,60),"type":"artificial","source":"Wick",
			"text":"A dome of pale grown stone against the eastern wall, lit from inside. Its skin is a living membrane, thin enough to see through. Behind it there is air, a sleeping mat of woven fibre, a recorder, and a human-shaped shadow moving in the light.\n\nWick: There is a person in there. Lantern-2, I think we have found Mara."},
		{"id":String(TERRACE),"title":"Cultivated reef terrace (optional)","at":Vector2(63800,26750),"type":"biological","source":"Wick",
			"text":"Reef growth in level steps, each step a different colour, each one cut back to the same height.\n\nWick: Nobody built this. Somebody grows it, and keeps it trimmed. It is a farm."},
		{"id":String(SEED_DRIFT),"title":"Seed-pod drift (optional)","at":Vector2(61200,25400),"type":"biological","source":"Wick",
			"text":"Translucent pods the size of a fist, drifting together on a warm current from the east. Each one holds a point of light.\n\nWick: The current is warmer than the water around it. Something down here is heating it, and the pods ride it out across the gardens."}]
static func ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for item: Dictionary in records(): result.append(StringName(item.id))
	return result
static func knows(id: StringName) -> bool:
	return id in ids()
static func record(id: StringName) -> Dictionary:
	for item: Dictionary in records():
		if StringName(item.id)==id: return item.duplicate(true)
	return {}
