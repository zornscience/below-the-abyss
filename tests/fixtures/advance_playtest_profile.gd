extends "res://tests/fixtures/finish_playtest_profile.gd"
## Third step of tools/build_playtest_profile.py --target gardens (LG-6). Runs on the game's DEFAULT save paths,
## continuing from the caves-ready dock checkpoint, through the Drowned Caves, the Furnace Vents and the Hollow Plain
## with the requested choices, back to the Halcyon dock with "Descend to the Lumen Gardens" offered.
## HONEST SCOPE: Zones 1 and 2 are played with real controller input (steps 1 and 2). Zones 3 to 5 are advanced here
## through the game's own code paths (chapter transfers, the real scanner, and story choices through the real save
## gate at the real positions), NOT through simulated controller input: no input driver exists for those zones.
## Plain checks with push_error, not assert, so a failure is reported the same way in any build.
var _crystal: String = "leave"
var _drill: String = "sabotage"
var _warden: String = "answer"


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--crystal="): _crystal = argument.get_slice("=",1)
		if argument.begins_with("--drill="): _drill = argument.get_slice("=",1)
		if argument.begins_with("--warden="): _warden = argument.get_slice("=",1)
	_keyboard = false
	_captures = ""
	_scene = load("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	_scene.settings_path = SettingsStore.DEFAULT_PATH
	_scene.expedition_path = ""
	root.add_child(_scene)
	root.size = Vector2i(1280,800)
	await _frames(10)
	if OS.get_cmdline_user_args().has("--check"):
		await _check_gardens()
		return
	if not _scene.saves.has_checkpoint() or _scene.journey.state.get("phase")!="refit":
		_fail("the default save path does not hold the caves-ready dock checkpoint")
		return
	await _activate(_control("Begin"))
	await _wait_transfer()
	if not _scene.journey.at_station():
		_fail("Continue did not land at the Halcyon dock")
		return
	_scene.revision.ui.dock_page.hide()
	# The Drowned Caves: Mara's required log, then the crystal.
	if not await _enter("caves") or not await _scan(DrownedCavesData.REQUIRED): return
	if _crystal!="none" and not await _decide(DrownedCavesData.shrine_at()+Vector2(-100,0),DrownedCavesData.CRYSTAL_TAKE if _crystal=="take" else DrownedCavesData.CRYSTAL_LEAVE): return
	if not await _leave(DrownedCavesLayout.SPAWN): return
	# The Furnace Vents: the data core, then the drill.
	if not await _enter("vents") or not await _scan(FurnaceVentsData.REQUIRED): return
	if not await _decide(FurnaceVentsDrill.HEAD+Vector2(-120,-150),FurnaceVentsDrill.DEFEND if _drill=="defend" else FurnaceVentsDrill.SABOTAGE): return
	if not await _leave(FurnaceVentsLayout.SPAWN): return
	# The Hollow Plain: Mara's final log, then the Warden.
	if not await _enter("plain") or not await _scan(HollowPlainData.REQUIRED): return
	if not await _decide(HollowPlainWarden.AT+Vector2(-150,-120),HollowPlainWarden.DRIVE_OFF if _warden=="drive-off" else HollowPlainWarden.ANSWER): return
	if not await _leave(HollowPlainLayout.SPAWN): return
	_scene.revision.ui.show_dock()
	await _frames(2)
	if not _scene.journey.gardens_entry_available() or _control("GardensDescent")==null:
		_fail("the dock does not offer Descend to the Lumen Gardens")
		return
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(ExpeditionStore.DEFAULT_PATH))
	if not stored is Dictionary or (stored as Dictionary).get("journey",{}).get("phase")!="refit" or ExpeditionSchema.decode((stored as Dictionary).duplicate(true)).error!=OK:
		_fail("the last checkpoint on disk is not a valid dock checkpoint")
		return
	print("PLAYTEST_PROFILE_GARDENS_PASS resonance=",_scene.story.resonance()," tier=",["hostile","neutral","listener"][_scene.story.tier()])
	await _finish_process()


func _quiet() -> void:
	_scene.submarine.velocity = Vector2.ZERO
	_scene.submarine.set_simulation_enabled(false)
	_scene.revision.ui.radio_page.hide()
	_scene.revision.ui.dock_page.hide()


func _enter(phase: String) -> bool:
	_quiet()
	var result: Error = _scene.saves.transfer_chapter(phase,true)
	await _frames(3)
	if result!=OK:
		_fail("could not descend to %s: %s" % [phase,error_string(result)])
		return false
	_quiet()
	return true


func _scan(id: StringName) -> bool:
	_scene.submarine.global_position = _scene.research.definition(id).position-Vector2(90,0)
	_scene.submarine.velocity = Vector2.ZERO
	_scene.submarine.set_simulation_enabled(true)
	await physics_frame
	var requested: Error = _scene.submarine.scanner.request_scan(id)
	var advanced: Error = _scene.submarine.scanner.advance(5.0) if requested==OK else requested
	_quiet()
	await _frames(2)
	if advanced!=OK or not _scene.research.is_completed(id):
		_fail("could not record %s: %s" % [id,error_string(advanced)])
		return false
	return true


func _decide(at: Vector2,id: StringName) -> bool:
	_scene.submarine.global_position = at
	_quiet()
	var result: Error = _scene.story.apply_choice(id)
	await _frames(3)
	_quiet()
	if result!=OK or not _scene.story.has_decision(id):
		_fail("the save gate refused %s: %s" % [id,error_string(result)])
		return false
	return true


func _leave(anchor: Vector2) -> bool:
	_scene.submarine.global_position = anchor
	_quiet()
	var result: Error = _scene.saves.transfer_chapter("refit",true)
	await _frames(3)
	if result!=OK or not _scene.journey.at_station():
		_fail("could not return to Halcyon: %s" % error_string(result))
		return false
	_quiet()
	return true


## --check, in a separate process on a throwaway copy: Continue lands at the dock with the gardens offered.
func _check_gardens() -> void:
	if not _scene.saves.has_checkpoint() or _scene.journey.state.get("phase")!="refit":
		_fail("the template's checkpoint is not at the dock")
		return
	await _activate(_control("Begin"))
	await _wait_transfer()
	if not _scene.journey.at_station() or not _scene.revision.ui.dock_page.visible or _control("GardensDescent")==null:
		_fail("Continue on the template did not land at the dock with the gardens descent offered")
		return
	print("PLAYTEST_PROFILE_GARDENS_CHECK_PASS")
	await _finish_process()
