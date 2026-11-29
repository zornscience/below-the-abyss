class_name HollowPlainData
extends RefCounted
## HP-3: the Hollow Plain records. Authored facts only; the scan registries and the research list own
## progress. Four records: Mara's final log aboard Lantern-1 (required), Lantern-1's hull, and two abandoned
## Vael outposts (optional). No research points, no experience, no mission.
## EVERY LINE OF TEXT BELOW IS NEW AND AWAITS DESIGNER EDITING. It stays within the Story Bible (page 7):
## Lantern-1 intact, hatch open, empty; Mara left voluntarily, following a guide; the outposts are empty because
## the Vael are pulling back to Ith as the Heart weakens. Ith and the Heart are named only as the Bible names them.
const MARA_FINAL_LOG: StringName = &"plain-mara-final-log"
const LANTERN_ONE: StringName = &"plain-lantern-one"
const OUTPOST_WEST: StringName = &"plain-outpost-west"
const OUTPOST_EAST: StringName = &"plain-outpost-east"
const REQUIRED: StringName = MARA_FINAL_LOG
const LANTERN_AT: Vector2 = Vector2(48000,18550)
## Outposts are drawn only for this long after a ping reaches them: they flicker in and out of sonar.
const OUTPOST_REVEAL_SECONDS: float = 6.0
static func records() -> Array[Dictionary]:
	return [
		{"id":String(MARA_FINAL_LOG),"title":"Mara / final log","at":LANTERN_AT+Vector2(60,-40),"type":"artificial","source":"Mara",
			"text":"Mara Voss / Lantern-1 cabin recorder\n\nIf you are reading this, you found the sub, and you can see I did not die in it. Nothing went wrong. The hull is sound and there was air for nine more days.\n\nSomething came to the viewport. It waited until I understood that it was waiting for me. It is not the first time it has shown me the way.\n\nI am going with it. Nobody made me. Tell Elias I am sorry, and that I was right about the Choir.\n\nThe hatch is open because I opened it."},
		{"id":String(LANTERN_ONE),"title":"Lantern-1 (optional)","at":LANTERN_AT+Vector2(-160,10),"type":"artificial","source":"Wick",
			"text":"Lantern-1 rests upright on the sediment, its emergency beacon still blinking. The hull is intact. The hatch is open.\n\nWick: No damage, no flooding in the cabin, no sign of a struggle. The batteries were drained by the beacon, not by the drive. She stopped here on purpose."},
		{"id":String(OUTPOST_WEST),"title":"Vael outpost, west (optional)","at":Vector2(45500,17400),"type":"artificial","source":"Wick",
			"text":"A lattice of pale grown stone, hollow inside, with light-writing on the walls that has gone dark.\n\nWick: Empty, and recently. The marks near the entrance are the ones from the caves: deep water, withdrawal. Whoever lived here went deeper."},
		{"id":String(OUTPOST_EAST),"title":"Vael outpost, east (optional)","at":Vector2(53400,17300),"type":"artificial","source":"Wick",
			"text":"A second outpost, larger, its doors sealed from the outside.\n\nWick: They closed it behind them. The same direction again: down, toward the trench. I think they are all going to one place, and I think it is because something there is failing."}]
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
static func outposts() -> Array[StringName]:
	return [OUTPOST_WEST,OUTPOST_EAST]
