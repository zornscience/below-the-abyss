class_name HuntingWarden
extends TethysDrone
## HT-5 (decision F): a Warden hunting an aggressive pilot in the Halvard Trench. Avoid-only, like the FV-3 drones it
## reuses: it hears sonar, investigates, warns, pursues and damages the hull on contact, and it cannot be damaged or
## scared off. No combat. Its own caption, damage cause and long finned silhouette tell it apart from a drone by shape
## and text, not colour. PLACEHOLDER ART.
func _init() -> void:
	caption = "! WARDEN / "
	contact_cause = &"warden/contact"
func _draw() -> void:
	var body: Color = Color("9fd8c8")
	# A long body, a crest and two trailing fins.
	draw_colored_polygon(PackedVector2Array([Vector2(-34,0),Vector2(-10,-12),Vector2(30,-6),Vector2(40,0),Vector2(30,6),Vector2(-10,12)]),body)
	draw_line(Vector2(-6,-12),Vector2(6,-26),body,3.0,true)
	draw_line(Vector2(-34,0),Vector2(-48,-12),body,3.0,true)
	draw_line(Vector2(-34,0),Vector2(-48,12),body,3.0,true)
	if hunt.phase==RiftStalkerState.Phase.WARNING or hunt.phase==RiftStalkerState.Phase.PURSUE:
		draw_arc(Vector2.ZERO,44,0,TAU,32,Color("f4dc94"),3)
		draw_string(ThemeDB.fallback_font,Vector2(-4,-46),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	elif hunt.phase==RiftStalkerState.Phase.INVESTIGATE:
		draw_arc(Vector2.ZERO,40,0,TAU,32,Color("f4dc94"),2)
