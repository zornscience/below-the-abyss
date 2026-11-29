extends GutTest
## HP-2: the Twilight sonar darkness generalised to the Hollow Plain, with its own darker profile, its own
## outlines and the existing Reduced darkness setting; and the plain's own rates.
var game: ShelfPrototype
var path: String
func before_each() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(800,600)
	view.world_2d = World2D.new()
	add_child_autofree(view)
	game = preload("res://scenes/main/main.tscn").instantiate() as ShelfPrototype
	path = "user://hp2-%d.json" % Time.get_ticks_usec()
	game.settings_path = path
	game.expedition_path = path+".expedition.json"
	view.add_child(game)
	game.chapter.start()
	game.chapter.launch()
	game.submarine.set_simulation_enabled(false)
	await wait_physics_frames(3)
func after_each() -> void:
	for stem: String in ["", ".expedition.json", ".discoveries.json", ".research.json", ".missions.json", ".upgrades.json"]:
		for suffix: String in ["", ".bak", ".tmp", ".invalid", ".rejected"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path+stem+suffix))
func _enter(phase: String) -> void:
	game.journey.prepare({"phase":phase,"commissioned":true})
	game.revision.ui.title_page.hide()
	game.route_layer.hide()
	game.submarine.global_position = HollowPlainLayout.SPAWN if phase=="plain" else TwilightShelfLayout.SPAWN
	game.journey.visibility._process(0.0)
func _outlined(view: TwilightVisibility, layout: Node2D) -> int:
	var count: int = 0
	for candidate: Node in layout.find_children("*","CollisionPolygon2D",true,false):
		if candidate.get_parent() is StaticBody2D: count += 1
	return count
# ---------------------------------------------------------------- coverage
func test_the_darkness_covers_the_plain_with_its_own_outlines_and_profile() -> void:
	var view: TwilightVisibility = game.journey.visibility
	_enter("plain")
	assert_true(view.covers())
	assert_eq(view.source(),game.journey.plain_layout)
	assert_eq(view.profile,TwilightVisibility.PLAIN_PROFILE)
	assert_true(view.veil.visible,"the veil is drawn in the plain")
	assert_eq(view.contours.get_child_count(),_outlined(view,game.journey.plain_layout),"outlines are the plain's rocks")
func test_the_plain_is_darker_than_twilight_but_reduced_darkness_keeps_it_readable() -> void:
	assert_lt(TwilightVisibility.PLAIN_PROFILE.ambient,TwilightVisibility.TWILIGHT_PROFILE.ambient,"darker by default")
	assert_lt(TwilightVisibility.PLAIN_PROFILE.headlight_range,TwilightVisibility.TWILIGHT_PROFILE.headlight_range,"a shorter headlight")
	assert_gte(TwilightVisibility.PLAIN_PROFILE.reduced_ambient,0.3,"Reduced darkness stays playable")
	assert_true(TwilightVisibility.PLAIN_PROFILE.is_valid())
	var view: TwilightVisibility = game.journey.visibility
	_enter("plain")
	var preferences: Dictionary = game.settings.snapshot().accessibility
	preferences.darkness = "reduced"
	game.settings.set_accessibility(preferences)
	assert_true(view.reduced)
	assert_almost_eq(float(view.material.get_shader_parameter("ambient")),TwilightVisibility.PLAIN_PROFILE.reduced_ambient,0.0001)
func test_a_ping_in_the_plain_is_recorded_as_an_echo() -> void:
	var view: TwilightVisibility = game.journey.visibility
	_enter("plain")
	game.submarine.set_simulation_enabled(true)
	assert_eq(game.submarine.sonar.request_ping(),OK)
	assert_gt(view.speeds[(view.slot+7)%8],0.0,"the plain records the echo")
	game.submarine.set_simulation_enabled(false)
func test_switching_regions_swaps_profile_and_outlines_back_and_forth() -> void:
	var view: TwilightVisibility = game.journey.visibility
	_enter("plain")
	_enter("twilight")
	assert_eq(view.source(),game.journey.layout)
	assert_eq(view.profile,TwilightVisibility.TWILIGHT_PROFILE)
	assert_eq(view.contours.get_child_count(),_outlined(view,game.journey.layout),"Twilight's outlines are back")
	_enter("vents")
	assert_false(view.covers(),"the vents are not dark")
	assert_false(view.veil.visible)
func test_the_seam_switches_the_plain_off() -> void:
	var view: TwilightVisibility = game.journey.visibility
	view.plain_enabled = false
	_enter("plain")
	assert_false(view.covers())
	assert_false(view.veil.visible)
# ---------------------------------------------------------------- rates
func test_the_plain_uses_its_own_rates() -> void:
	_enter("plain")
	assert_eq(game.submarine.resource_system.configuration,ChapterJourney.PLAIN_RESOURCES)
	var twilight: SubmarineResourceConfig = preload("res://resources/balance/twilight_resources.tres")
	assert_between(ChapterJourney.PLAIN_RESOURCES.oxygen_drain_per_second,twilight.oxygen_drain_per_second,ChapterJourney.VENTS_RESOURCES.oxygen_drain_per_second,"air is not this zone's pressure")
