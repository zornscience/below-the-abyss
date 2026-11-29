class_name FurnaceVentsField
extends Node2D
## FV-2 heat: the heat curtain, built from the existing ThermalVent. Every curtain vent shares one profile
## and is reset together, so their pulses stay in step and the gap has one readable rhythm. No save file:
## a checkpoint restore resets the cycle, as the Twilight tunnel vents do.
var scene: ShelfPrototype
var vents: Array[ThermalVent] = []
var enabled: bool = false
func setup(game: ShelfPrototype) -> void:
	scene = game
	for index: int in range(FurnaceVentsLayout.CURTAIN_VENTS.size()):
		var vent: ThermalVent = ThermalVent.new()
		vent.stable_id = StringName("vents-curtain-%d" % (index+1))
		vent.configuration = FurnaceVentsLayout.CURTAIN_PROFILE
		vent.position = FurnaceVentsLayout.CURTAIN_VENTS[index]
		add_child(vent)
		var result: Error = vent.setup(scene)
		if result!=OK:
			push_error("Invalid heat curtain vent: "+error_string(result))
			continue
		vent.damage_applied.connect(scene.hud.show_thermal_damage)
		vents.append(vent)
	scene.saves.checkpoint_restored.connect(reset_session)
	scene.settings.settings_changed.connect(_preferences)
	set_enabled(false)
func set_enabled(value: bool) -> void:
	var changed: bool = enabled!=value
	enabled = value
	visible = value
	for vent: ThermalVent in vents: vent.enabled = value
	if changed: reset_session()
func reset_session() -> void:
	for vent: ThermalVent in vents: vent.reset_session()
func _preferences() -> void:
	for vent: ThermalVent in vents: vent.refresh_visuals()
func hazard_prompt() -> String:
	if not enabled: return ""
	for vent: ThermalVent in vents:
		var text: String = vent.prompt(scene.submarine.global_position)
		if not text.is_empty(): return text.replace("THERMAL VENT","HEAT CURTAIN").replace("THERMAL JET","HEAT CURTAIN")
	return ""
func unsafe_at(at: Vector2) -> bool:
	for vent: ThermalVent in vents:
		if vent.danger_at(at): return true
	return false
func _physics_process(delta: float) -> void:
	if not enabled or scene==null or not scene.submarine.is_physics_processing(): return
	for vent: ThermalVent in vents: vent.advance(delta)
