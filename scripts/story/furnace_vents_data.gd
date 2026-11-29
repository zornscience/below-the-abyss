class_name FurnaceVentsData
extends RefCounted
## FV-4: the Furnace Vents records. Authored facts only; the scan registries and the existing research list
## own progress. Five records: the drone data core with Crane's messages (required), Orison's drill log, one
## Mara log, and two optional geology/biology records. No research points, no experience, no mission.
## EVERY LINE OF TEXT BELOW IS NEW AND AWAITS DESIGNER EDITING. It stays within what the Story Bible (page 6)
## states: Tethys's platform Orison drilling into something below the vents that is warm, rhythmic and alive
## (the roots of the Deep Heart, not named here), animals fleeing, which explains the strandings and quiet
## quakes, and Crane's private messages showing she has known about "a biological power source" for months.
const DATA_CORE: StringName = &"vents-drone-data-core"
const DRILL_LOG: StringName = &"vents-orison-drill-log"
const MARA_LOG: StringName = &"vents-mara-log"
const TUBE_WORMS: StringName = &"vents-tube-worm-field"
const BLACK_SMOKER: StringName = &"vents-black-smoker"
## The only required record. The others are optional codex entries.
const REQUIRED: StringName = DATA_CORE
static func records() -> Array[Dictionary]:
	return [
		{"id":String(DATA_CORE),"title":"Tethys drone / data core","at":Vector2(53100,10200),"type":"artificial","source":"Wick",
			"text":"A survey drone lies wedged against the floor here, its housing split by heat. The data core is intact.\n\nWick: Most of it is survey telemetry. One folder is not. It is a thread of private messages between Director Crane and Tethys operations, encrypted badly.\n\nCrane, eleven months ago: \"The readings are not geological. It is a biological power source. Keep it out of the station reports.\"\n\nCrane, four months ago: \"Lantern-1 is getting close to the vents. Slow her down.\"\n\nOkafor: She knew. All of this time, she knew."},
		{"id":String(DRILL_LOG),"title":"Orison / drill log","at":Vector2(54000,10450),"type":"artificial","source":"Wick",
			"text":"A logging buoy is clamped to Orison's drill string where it enters the floor.\n\nWick: The drill is through the vent crust and into something below it. The bit temperature rises and falls on a cycle of about forty seconds. It is too regular for rock and too slow for machinery. The log calls it \"thermal pulse, source unknown\" and keeps drilling.\n\nOkafor: Something down there has a rhythm. Like breathing."},
		{"id":String(MARA_LOG),"title":"Mara / field log 06","at":Vector2(50800,8900),"type":"artificial","source":"Mara",
			"text":"Mara Voss / recovered survey instrument\n\nThe animals are leaving. Fish I have only seen in pictures are coming up the slope in schools, all in the same direction, away from the drill. The tremors on the shelf, the strandings on the coast, the empty reefs: it is all the same thing. They are not dying of the heat. They are running from what the drill is doing to it.\n\nI cannot stop Orison. I am going to find out what it is drilling into."},
		{"id":String(TUBE_WORMS),"title":"Tube-worm field (optional)","at":Vector2(49500,11650),"type":"biological","source":"Wick",
			"text":"A field of giant tube worms crowds the cool water under the shelf. Half of them have withdrawn into their tubes, which they do when the water around them changes.\n\nWick: They have moved here from somewhere warmer. The field is new."},
		{"id":String(BLACK_SMOKER),"title":"Black smoker chimney (optional)","at":Vector2(46800,10650),"type":"geological","source":"Wick",
			"text":"A mineral chimney stands on the shelf, still warm, its vent sealed by fresh crust.\n\nWick: It shut down recently. The heat that fed it has shifted east, toward Orison."}]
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
