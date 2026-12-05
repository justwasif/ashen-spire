extends Control

var game: Node3D
var portraits := {}
var text_font := ThemeDB.fallback_font
const VIOLET := Color("b68bff")
const INK := Color(0.025, 0.024, 0.055, 0.88)
const WHITE := Color("e8e3ef")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func style(fill: Color, edge := Color("63517d")) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	return box

func glass(rect: Rect2, edge := Color("63517d")) -> void:
	draw_style_box(style(INK, edge), rect)
	draw_line(rect.position + Vector2(8, 0), rect.position + Vector2(rect.size.x * .4, 0), VIOLET, 2)

func text(at: Vector2, value: String, size_px := 16, color := WHITE) -> void:
	draw_string(text_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)

func bar(rect: Rect2, ratio: float, color: Color) -> void:
	draw_style_box(style(Color("17121f"), Color("453a51")), rect)
	var inner := rect.grow(-3)
	inner.size.x *= clampf(ratio, 0, 1)
	draw_rect(inner, color)
	if inner.size.x > 1:
		draw_line(inner.position, inner.position + Vector2(inner.size.x, 0), color.lightened(.4), 1)

func glyph(center: Vector2, index: int, color := VIOLET) -> void:
	match index:
		0:
			for x in [-8, 0, 8]:
				draw_polyline(PackedVector2Array([center + Vector2(x-7, 9), center + Vector2(x+4, -8), center + Vector2(x-1, -2), center + Vector2(x+7, -12)]), color, 2.5, true)
		1:
			for x in [-10, 0, 10]:
				draw_line(center + Vector2(x-5, 12), center + Vector2(x+4, -12), color, 3, true)
		2:
			draw_colored_polygon(PackedVector2Array([center + Vector2(-4, 7), center + Vector2(-3, -8), center + Vector2(10, -15), center + Vector2(7, -2)]), color)
			draw_line(center + Vector2(-10, 4), center + Vector2(3, 13), WHITE, 2, true)
			draw_line(center + Vector2(-7, 10), center + Vector2(-13, 17), color, 4, true)
		3:
			for sign_x in [-1, 1]:
				draw_line(center + Vector2(-14, -14*sign_x), center + Vector2(14, 14*sign_x), color, 5, true)
				draw_line(center + Vector2(-19, -10*sign_x), center + Vector2(10, 19*sign_x), WHITE, 1, true)

func portrait(kind: String) -> Texture2D:
	if portraits.has(kind):
		return portraits[kind].get_texture()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(96, 96)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	var model: Node3D = load("res://assets/models/" + kind + ".glb").instantiate()
	viewport.add_child(model)
	var animator := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animator and animator.has_animation("Idle"):
		animator.play("Idle")
		animator.seek(.3, true)
		animator.pause()
	var camera := Camera3D.new()
	viewport.add_child(camera)
	var height := 1.65
	if kind in ["warden", "vharok"]:
		height = 3.4
	if kind == "hound":
		height = 1.0
	if kind == "imp":
		height = 1.3
	camera.position = Vector3(.55, height + .05, 1.25)
	camera.look_at(Vector3(0, height - .22, 0))
	camera.fov = 38
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -25, 0)
	light.light_color = Color("cbb1ff")
	light.light_energy = 2.6
	viewport.add_child(light)
	portraits[kind] = viewport
	return viewport.get_texture()

func _process(_dt: float) -> void:
	if is_instance_valid(game.hero):
		for ally in game.shadows:
			portrait("ser_vael" if ally.look == "" else ally.look)
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(game.hero) or game.modal:
		return
	var hero = game.hero
	glass(Rect2(22, 22, 314, 178))
	text(Vector2(40, 49), "KAELA VOSS", 21)
	text(Vector2(257, 48), "LV.%02d" % game.level, 14, VIOLET)
	bar(Rect2(40, 62, 278, 22), hero.hp / hero.max_hp, Color("a73d56"))
	text(Vector2(48, 79), "HEALTH   %d / %d" % [hero.hp, hero.max_hp], 12)
	bar(Rect2(40, 91, 278, 18), game.mana / game.max_mana(), Color("4476ba"))
	text(Vector2(48, 105), "MANA   %d / %d" % [game.mana, game.max_mana()], 11)
	bar(Rect2(40, 116, 278, 13), game.fury / 100.0, Color("a873e8"))
	text(Vector2(40, 147), "FURY %d%%" % game.fury, 11, VIOLET)
	text(Vector2(184, 147), "%d GOLD" % game.gold, 12, Color("e5bf78"))
	bar(Rect2(40, 159, 278, 7), float(game.experience) / game.xp_required(), Color("ba985b"))
	text(Vector2(40, 187), "XP %d / %d    [ I ] SYSTEM" % [game.experience, game.xp_required()], 11, Color("aaa0bc"))
	text(Vector2(26, 225), "SHADOW LEGION  /  " + game.command.to_upper(), 12, VIOLET)
	for index in range(game.shadows.size()):
		var ally = game.shadows[index]
		var is_selected: bool = (index == game.selected_shadow_idx)
		var rect := Rect2(22, 239 + index * 66, 235, 58)
		glass(rect, Color("d1a9ff") if is_selected else Color("63517d"))
		if is_selected:
			draw_rect(rect, Color(0.7, 0.4, 1.0, 0.12))
		var kind: String = "ser_vael" if ally.look == "" else ally.look
		if portraits.has(kind):
			draw_texture_rect(portraits[kind].get_texture(), Rect2(rect.position + Vector2(3, 3), Vector2(52, 52)), false, Color("a38dce") if ally.dead else WHITE)
		text(rect.position + Vector2(62, 20), ("> " if is_selected else "") + ally.title.replace(" · Bound", "").left(18), 12, Color("f0e5ff") if is_selected else WHITE)
		bar(Rect2(rect.position + Vector2(62, 28), Vector2(160, 7)), ally.hp / ally.max_hp, Color("9070cc"))
		text(rect.position + Vector2(62, 48), "Returns %ds" % ally.respawn_time if ally.dead else "Lv.%d  ·  %d HP" % [ally.level, ally.hp], 11, Color("b0a4c0"))
	# Draw thin violet lines from shadows to their targets on screen
	var cam := get_viewport().get_camera_3d()
	if cam and not game.modal:
		for ally in game.shadows:
			if is_instance_valid(ally) and not ally.dead and is_instance_valid(ally.target) and not ally.target.dead:
				if not cam.is_position_behind(ally.global_position) and not cam.is_position_behind(ally.target.global_position):
					var p1 := cam.unproject_position(ally.global_position + Vector3(0, 1.2, 0))
					var p2 := cam.unproject_position(ally.target.global_position + Vector3(0, 1.2, 0))
					draw_line(p1, p2, Color(0.72, 0.45, 1.0, 0.55), 1.5, true)
					draw_circle(p2, 4.0, Color(0.85, 0.6, 1.0, 0.8))
	var origin := Vector2(468, 612)
	for index in range(4):
		var key: String = ["Q", "R", "F", "X"][index]
		var at := origin + Vector2(index * 89, 0)
		var remaining: float = game.cooldowns[key]
		var available: bool = remaining <= 0 if key != "X" else game.fury >= 100
		glass(Rect2(at, Vector2(76, 68)), VIOLET if available else Color("51435e"))
		glyph(at + Vector2(38, 29), index, Color("d2b3ff") if available else Color("594c6d"))
		if remaining > 0:
			var fraction := remaining / float({"Q":6, "R":12, "F":4, "X":1}[key])
			draw_rect(Rect2(at + Vector2(1, 1), Vector2(74, 64 * clampf(fraction, 0, 1))), Color(0.01, 0, 0.025, .75))
			text(at + Vector2(25, 36), "%.1f" % remaining, 20)
		elif key == "X" and not available:
			draw_rect(Rect2(at + Vector2(1, 1), Vector2(74, 64 * (1.0 - clampf(game.fury / 100.0, 0, 1)))), Color(0.01, 0, 0.025, .6))
			text(at + Vector2(46, 63), "%d%%" % game.fury, 12, Color("aaa0bc"))
		text(at + Vector2(5, 63), key, 14, WHITE)
		text(at + Vector2(4, 86), ["STEP", "FLURRY", "THROW", "REND"][index], 11, VIOLET)
	glass(Rect2(25, 641, 308, 56))
	text(Vector2(40, 662), game.WEAPONS[game.weapon], 14)
	text(Vector2(40, 684), "[H] Health %d    [J] Mana %d" % [game.potions, game.mana_potions], 12, Color("b0a4c0"))
	if game.toast_timer > 0:
		var fade := clampf(game.toast_timer / 0.5, 0.0, 1.0)
		var width := clampf(game.message.text.length() * 8.5 + 36, 120, 420)
		var box := Rect2(640 - width * 0.5, 150, width, 30)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		glass(box, Color(VIOLET, fade))
		draw_string(text_font, box.position + Vector2(18, 20), game.message.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, fade))
