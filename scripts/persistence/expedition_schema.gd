class_name ExpeditionSchema
extends RefCounted
## Pure validation/migration. No node restoration or executable data from disk.

const VERSION: int = 10
const REGION: String = "continental_shelf"
const DISCOVERIES: DiscoveryCatalog = preload("res://resources/regions/shelf_discoveries.tres")
const RESEARCH: ResearchCatalog = preload("res://resources/regions/shelf_research.tres")
const UPGRADES: UpgradeCatalog = preload("res://resources/equipment/shelf_upgrades.tres")
const MISSIONS: MissionCatalog = preload("res://resources/missions/shelf_missions.tres")
const POOLS: SubmarineResourceConfig = preload("res://resources/balance/prototype_resources.tres")


static func number(value: Variant, minimum: float, maximum: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= minimum and float(value) <= maximum


static func ids(values: Variant, allowed: Array[StringName]) -> bool:
	if not values is Array or values.size() > allowed.size():
		return false
	var seen: Array[String] = []
	for value: Variant in values:
		if not value is String or StringName(value) not in allowed or value in seen:
			return false
		seen.append(value)
	return true


static func valid_progress(progress: Variant) -> bool:
	if not progress is Dictionary or progress.size() != 4:
		return false
	var discoveries: Array[StringName] = []
	for point: Resource in TwilightShelfData.discoveries().points:
		discoveries.append(point.stable_id)
	var research: Array[StringName] = []
	for target: Resource in TwilightShelfData.research().targets:
		research.append(target.stable_id)
	var upgrades: Array[StringName] = []
	for definition: Resource in UPGRADES.upgrades:
		upgrades.append(definition.stable_id)
	return ids(progress.get("discoveries"), discoveries) and ids(progress.get("research"), research) \
		and ids(progress.get("upgrades"), upgrades) and progress.get("missions") is Dictionary \
		and (MISSIONS.valid_records(progress.missions) or ShelfChapterData.missions().valid_records(progress.missions) or SunlitShallowsData.valid_records(progress.missions) or TwilightShelfData.missions().valid_records(progress.missions))


static func decode(value: Variant) -> Dictionary:
	if not value is Dictionary or not InputBindings.is_integer(value.get("schema_version")):
		return {"error": ERR_INVALID_DATA}
	var version: int = int(value.schema_version)
	if version not in [1, 2, 3, 4, 5, 6, 7, 8, 9, VERSION]:
		return {"error": ERR_UNAVAILABLE}
	var data: Dictionary = value.duplicate(true)
	if version in [1,2]:
		if data.size() != 7:
			return {"error": ERR_INVALID_DATA}
		data.terrain = []
		var old: Variant = data.get("progress",{}).get("missions",{}) if data.get("progress") is Dictionary else {}
		data.legacy_conclusion = old is Dictionary and MISSIONS.valid_records(old) and old["shelf-expedition"].state == "claimed" and old["shelf-calibration-study"].state == "claimed"
	if version <= 3:
		if data.size()!=9 or not valid_progress(data.get("progress")): return {"error":ERR_INVALID_DATA}
		data.prototype = {"ammunition":10,"campaign":CampaignData.migrate(data.progress)}
	if version <= 4:
		if data.size()!=10: return {"error": ERR_INVALID_DATA}
		data.story = StoryState.fresh()
	if version<=6 and data.get("prototype") is Dictionary and data.prototype.get("campaign") is Dictionary:
		if not valid_progress(data.get("progress")): return {"error":ERR_INVALID_DATA}
		var old_campaign: Dictionary = data.prototype.campaign
		if version>=4 and (old_campaign.size()!=4 or old_campaign.has("science")): return {"error":ERR_INVALID_DATA}
		old_campaign.science = ResearchExperienceData.reconcile(ResearchExperienceData.fresh(),data.get("progress",{}).get("research",[]))
	if version<=7 and data.get("prototype") is Dictionary and data.prototype.get("campaign") is Dictionary:
		if version>=4:
			var previous_campaign: Dictionary = CampaignData.migrate_previous(data.prototype.campaign)
			if previous_campaign.is_empty(): return {"error":ERR_INVALID_DATA}
			data.prototype.campaign = previous_campaign
	if version<9:
		if data.has("journey"): return {"error":ERR_INVALID_DATA}
		data.journey = ExpeditionJourneyState.fresh()
	if data.size() != 12 or not StoryState.valid_snapshot(data.get("story")) or not valid_prototype(data.get("prototype")) or not data.get("legacy_conclusion") is bool or not ExcavationState.valid(data.get("terrain")) or not data.get("format") is String or data.format != "bta-expedition" or not data.get("region_id") is String or data.region_id not in [REGION,ExpeditionJourneyState.TWILIGHT,ExpeditionJourneyState.CAVES,ExpeditionJourneyState.VENTS,ExpeditionJourneyState.PLAIN,ExpeditionJourneyState.GARDENS,ExpeditionJourneyState.TRENCH] \
		or not data.get("legacy_imported") is bool or data.legacy_imported != true or not data.get("player") is Dictionary \
		or not data.get("route") is Dictionary or not valid_progress(data.get("progress")):
		return {"error": ERR_INVALID_DATA}
	if version<8:
		for cut: Dictionary in data.terrain:
			if cut.radius>160: return {"error":ERR_INVALID_DATA}
	if not ResearchExperienceData.valid_against(data.prototype.campaign.science,data.progress.research): return {"error":ERR_INVALID_DATA}
	for choice: Resource in StoryState.CATALOG.choices:
		if choice.research_record_id!=&"" and ((String(choice.research_record_id) in data.progress.research)!=(String(choice.stable_id) in data.story.decisions)):
			return {"error": ERR_INVALID_DATA}
	if data.progress.missions.has(String(SunlitShallowsData.MISSION)):
		var objectives: Array = data.progress.missions[String(SunlitShallowsData.MISSION)].objectives
		if ("recover-maras-message" in objectives or "return-message-to-halcyon" in objectives) and String(SunlitShallowsData.BUOY) not in data.progress.research: return {"error":ERR_INVALID_DATA}
		if "study-light-bloom" in objectives and not (String(LightBloomEncounter.OBSERVE) in data.story.decisions or String(LightBloomEncounter.COLLECT) in data.story.decisions): return {"error":ERR_INVALID_DATA}
	if "zone2-released-sentinel-lost" in data.story.flags and String(TwilightShelfData.RELEASE) not in data.story.decisions: return {"error":ERR_INVALID_DATA}
	var twilight: Dictionary = data.progress.missions.get(String(TwilightShelfData.MISSION),{})
	var claimed: bool = twilight.get("state")=="claimed"
	var capture: bool = String(TwilightShelfData.CAPTURE) in data.story.decisions
	var awards: Array = data.prototype.campaign.awards
	if ("twilight-expedition" in awards)!=claimed or ("twilight-specimen" in awards)!=(claimed and capture): return {"error":ERR_INVALID_DATA}
	# The shrine decision exists only after the Twilight debrief, which is what unlocks the caves.
	if (String(DrownedCavesData.CRYSTAL_LEAVE) in data.story.decisions or String(DrownedCavesData.CRYSTAL_TAKE) in data.story.decisions) and not claimed: return {"error":ERR_INVALID_DATA}
	# FV-5: the drill decision exists only after the vents data core is recorded, which is where it is offered.
	if (String(FurnaceVentsDrill.SABOTAGE) in data.story.decisions or String(FurnaceVentsDrill.DEFEND) in data.story.decisions) and String(FurnaceVentsData.REQUIRED) not in data.progress.research: return {"error":ERR_INVALID_DATA}
	# HP-4: the Warden decision exists only after Mara's final log, which is where it is offered.
	if (String(HollowPlainWarden.ANSWER) in data.story.decisions or String(HollowPlainWarden.DRIVE_OFF) in data.story.decisions) and String(HollowPlainData.REQUIRED) not in data.progress.research: return {"error":ERR_INVALID_DATA}
	# LG-5: a hull decision exists only after Mara's air pocket is recorded, and only a hull the tier allowed when it was
	# made (brief decision D). The tier is the Resonance of the decisions before it, in order.
	var before: int = 0
	for id: Variant in data.story.decisions:
		var definition: ChoiceData = StoryState.CATALOG.definition(StringName(id))
		if definition!=null and definition.encounter_id==LumenGardensHull.ENCOUNTER:
			if String(LumenGardensData.REQUIRED) not in data.progress.research or not LumenGardensHull.allowed(StringName(id),StoryState.tier_for(before)): return {"error":ERR_INVALID_DATA}
		if definition!=null: before = clampi(before+definition.resonance_delta,-100,100)
	# FV-6: Tethys's defence point exists exactly when the drill was defended.
	if ("tethys-drill-defence" in awards)!=(String(FurnaceVentsDrill.DEFEND) in data.story.decisions): return {"error":ERR_INVALID_DATA}
	if not twilight.is_empty():
		for objective: MissionObjective in TwilightShelfData.missions().definition(TwilightShelfData.MISSION).objectives:
			if String(objective.stable_id) not in twilight.objectives: continue
			if objective.kind==MissionObjective.Kind.STORY_CHOICE:
				if not (String(TwilightShelfData.RELEASE) in data.story.decisions or capture or String(TwilightShelfData.LOST) in data.story.decisions): return {"error":ERR_INVALID_DATA}
			elif String(objective.target_id) not in data.progress.research: return {"error":ERR_INVALID_DATA}
	if not ExpeditionJourneyState.valid(data.get("journey"),data.progress) or data.region_id!=ExpeditionJourneyState.region(data.journey): return {"error":ERR_INVALID_DATA}
	# HP-1: the Hollow Plain opens only after Zone 4's choice (brief decision B).
	if data.journey.phase=="plain" and String(FurnaceVentsDrill.SABOTAGE) not in data.story.decisions and String(FurnaceVentsDrill.DEFEND) not in data.story.decisions: return {"error":ERR_INVALID_DATA}
	# LG-1: the Lumen Gardens open only after Zone 5's choice (brief decision B).
	if data.journey.phase=="gardens" and String(HollowPlainWarden.ANSWER) not in data.story.decisions and String(HollowPlainWarden.DRIVE_OFF) not in data.story.decisions: return {"error":ERR_INVALID_DATA}
	# HT-1: the trench opens only after Zone 6's hull decision, whichever hull (brief decision B).
	if data.journey.phase=="trench" and String(LumenGardensHull.GRAFT) not in data.story.decisions and String(LumenGardensHull.TETHYS) not in data.story.decisions and String(LumenGardensHull.FORCED) not in data.story.decisions: return {"error":ERR_INVALID_DATA}
	data.story.resonance = int(data.story.resonance)
	data.schema_version = VERSION
	var player: Dictionary = data.player
	if version == 1:
		if player.size() != 4:
			return {"error": ERR_INVALID_DATA}
		player.rotation = 0.0
		player.sonar_cooldown = 0.0
		data.schema_version = VERSION
	if player.size() != 6 or not player.get("position") is Array or player.position.size() != 2 \
		or not number(player.position[0], -1000000, 1000000) or not number(player.position[1], -1000000, 1000000) \
		or not number(player.get("rotation"), -PI, PI) or not number(player.get("hull"), 0, POOLS.max_hull) \
		or not number(player.get("battery"), 0, POOLS.max_battery) or not number(player.get("oxygen"), 0, POOLS.max_oxygen) \
		or not number(player.get("sonar_cooldown"), 0, 4.0):
		return {"error": ERR_INVALID_DATA}
	if data.route.size() != 2 or not InputBindings.is_integer(data.route.get("stage")) \
		or int(data.route.stage) not in [0, 1, 2, 3] or not number(data.route.get("elapsed_seconds"), 0, 360000):
		return {"error": ERR_INVALID_DATA}
	data.prototype.ammunition = int(data.prototype.ammunition)
	data.prototype.campaign = CampaignData.normalized(data.prototype.campaign)
	return {"error": OK, "data": data, "migrated": version != VERSION}


static func merge_progress(a: Dictionary, b: Dictionary) -> Dictionary:
	var merged: Dictionary = a.duplicate(true)
	for key: String in ["discoveries", "research", "upgrades"]:
		for id: Variant in b[key]:
			if String(id) not in merged[key]:
				merged[key].append(String(id))
		merged[key].sort()
	var left: Dictionary = a.missions
	var right: Dictionary = b.missions
	if left.size()==7 or right.size()==7:
		if left.size()!=7: left = TwilightShelfData.upgrade_records(left)
		if right.size()!=7: right = TwilightShelfData.upgrade_records(right)
		merged.missions = TwilightShelfData.missions().merge_records(left,right)
	elif left.size()==6 or right.size()==6:
		if left.size()!=6: left = SunlitShallowsData.upgrade_records(left)
		if right.size()!=6: right = SunlitShallowsData.upgrade_records(right)
		merged.missions = SunlitShallowsData.missions().merge_records(left,right)
	elif left.size() == 2 and right.size() == 2:
		merged.missions = MISSIONS.merge_records(left,right)
	else:
		if left.size() == 2: left = ShelfChapterData.upgrade_missions(left)
		if right.size() == 2: right = ShelfChapterData.upgrade_missions(right)
		merged.missions = ShelfChapterData.missions().merge_records(left,right)
	return merged

static func valid_prototype(value: Variant) -> bool:
	return value is Dictionary and value.size()==2 and InputBindings.is_integer(value.get("ammunition")) and value.ammunition>=0 and value.ammunition<=10 and CampaignData.valid(value.get("campaign"))
