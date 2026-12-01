class_name TethysDrone
extends RiftStalker
## FV-3: a Tethys survey drone. It reuses the Rift Stalker's hearing, investigation, warning and pursuit
## rules, but it is a machine: its own caption, its own damage cause, a machine silhouette, and nothing
## scares it off. FurnaceDrones never connects torpedo blasts to it, and it has no damage receiver.
## HT-5: the caption and the damage cause are fields so a hunting Warden can reuse the same avoid-only rules.
var caption: String = "! TETHYS DRONE / "
var contact_cause: StringName = &"tethys-drone/contact"
func _after_step(_delta: float) -> void:
	if not is_instance_valid(player) or hunt.phase!=RiftStalkerState.Phase.PURSUE: return
	var distance: float = global_position.distance_to(player.global_position)
	if not hunt.contact_ready(distance): return
	var cost: float = hunt.contact_cost(distance,distance<=hunt.profile.contact_radius and navigation.segment_clear(position,_region.to_local(player.global_position)))
	if cost>0:
		var applied: float = player.hull_system.apply_damage(cost,contact_cause)
		if applied>0: contact_damage_applied.emit(applied)
func _refresh() -> void:
	if not is_node_ready(): return
	if _phase_seen!=hunt.phase:
		_phase_seen = hunt.phase
		($StateCaption as Label).text = caption+RiftStalkerState.Phase.keys()[hunt.phase]
		phase_changed.emit(hunt.phase)
		queue_redraw()
	($StateCaption as Label).visible = not _suspended and hunt.phase!=RiftStalkerState.Phase.QUIET and hunt.phase!=RiftStalkerState.Phase.RETURN
func _draw() -> void:
	# A boxy hull with a rotor and a lamp: shape tells it apart from wildlife, not colour alone.
	var hull: Color = Color("c9c2b0")
	draw_rect(Rect2(-18,-10,36,20),hull)
	draw_rect(Rect2(-24,-4,6,8),hull)
	draw_line(Vector2(18,-12),Vector2(18,12),hull,3.0,true)
	draw_circle(Vector2(10,0),3.0,Color("2a2a2a"))
	if hunt.phase==RiftStalkerState.Phase.WARNING or hunt.phase==RiftStalkerState.Phase.PURSUE:
		draw_arc(Vector2.ZERO,32,0,TAU,32,Color("f4dc94"),3)
		draw_string(ThemeDB.fallback_font,Vector2(-4,-34),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	elif hunt.phase==RiftStalkerState.Phase.INVESTIGATE:
		draw_arc(Vector2.ZERO,28,0,TAU,32,Color("f4dc94"),2)
