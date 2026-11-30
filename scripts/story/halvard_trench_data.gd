class_name HalvardTrenchData
extends RefCounted
## HT-3: the Halvard Trench records. Authored facts only; the scan registries and the research list own progress.
## Three records: the Cradle's entrance on the trench floor (required), Ith's grown terraces and a Keeper crystal
## archive (optional). No research points, no experience, no mission.
## EVERY LINE OF TEXT BELOW IS NEW AND AWAITS DESIGNER EDITING. It stays within the Story Bible (pages 3, 7 and 8):
## Ith is a vertical living city carved into the trench walls; nothing in Ith is built, everything is cultivated;
## memories are kept in living crystal archives, so first contact still feels recent to them; the Cradle, where the
## seed vessel became the Deep Heart, lies beneath the trench floor.
const CRADLE_ENTRANCE: StringName = &"trench-cradle-entrance"
const ITH_TERRACES: StringName = &"trench-ith-terraces"
const KEEPER_ARCHIVE: StringName = &"trench-keeper-archive"
## HT-4: Crane's deep sub, parked on the floor beside the seam; scannable only once it has arrived.
const CRANE_SUB: StringName = &"trench-crane-sub"
const CRANE_PARK: Vector2 = Vector2(72950,42500)
const REQUIRED: StringName = CRADLE_ENTRANCE
## Ith's tiers: the ledges stepping down both walls (HalvardTrenchLayout.SHAPES 4 to 7).
const ITH_LEDGES: Array[int] = [4,5,6,7]
## The centre of one drawn Ith arch: the ledge index into HalvardTrenchLayout.SHAPES, then the arch on it (0 to 2).
## The terraces record sits on one, so the scan target is where the city is drawn (Codex on #97). Here, not in
## HalvardTrenchSite: data must not depend on a node script, or the per-script parser check finds a load cycle.
static func arch(ledge: int,index: int) -> Vector2:
	var shelf: Rect2 = HalvardTrenchLayout.SHAPES[ledge]
	return shelf.position+Vector2(120+index*260,-60)
static func records() -> Array[Dictionary]:
	return [
		{"id":String(CRADLE_ENTRANCE),"title":"The way into the Cradle","at":HalvardTrenchLayout.FAR_END+Vector2(120,0),"type":"geological","source":"Wick",
			"text":"A seam in the trench floor, wider than Lantern-2, lit faintly from below. The water rising through it is warm.\n\nWick: Whatever the Heart is, it is under this. The way down is open. I do not think we are ready for it yet."},
		{"id":String(ITH_TERRACES),"title":"Ith (optional)","at":arch(ITH_LEDGES[1],0),"type":"artificial","source":"Wick",
			"text":"Terraces of pale grown stone climb both walls of the trench, one above another, with doorways and no doors. Light moves along them in slow patterns.\n\nWick: A city. Grown into the walls, all the way up. Nobody built this. It was raised."},
		{"id":String(KEEPER_ARCHIVE),"title":"Keeper archive (optional)","at":Vector2(73400,38350),"type":"artificial","source":"Wick",
			"text":"A wall of living crystal on one of the lower terraces, each facet holding a slow pulse of light.\n\nWick: It is an archive. They keep memories in it. I can read one line: the first time they met people, long ago, in caves above the water, and how it ended. They remember it as if it were last year."},
		{"id":String(CRANE_SUB),"title":"Crane's deep sub (optional)","at":CRANE_PARK,"type":"artificial","source":"Wick",
			"text":"A Tethys deep submersible, rated far deeper than Lantern-2, parked on the trench floor beside the seam. Its lights are on. Nobody answers.\n\nWick: Hull registration recorded, and her voice from the hydrophone. If anyone asks later what Tethys came down here for, this is the answer."}]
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
