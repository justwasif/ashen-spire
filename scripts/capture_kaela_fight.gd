extends SceneTree

var game: Node3D

func _initialize() -> void:
	call_deferred("run")

func shot(name: String, frames := 4) -> void:
	for i in range(frames):
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://mel-images/fight-%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("CAPTURE ", path)

func key(code: Key, pressed := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	game._unhandled_input(event)

func mouse(button: MouseButton, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	game._unhandled_input(event)

func physics(count: int) -> void:
	for i in range(count):
		await physics_frame

func run() -> void:
	root.size = Vector2i(1280, 720)
	game = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	for i in range(20):
		await process_frame
	game.load_stage(1)
	game.resume()
	await physics(20)
	var hero = game.hero
	hero.invulnerable = 9999.0
	var origin: Vector3 = hero.global_position
	print("FIGHT shadows at start ", game.shadows.size())
	if game.shadows.is_empty():
		game.spawn_shadow("Ser Vael", origin + Vector3(1.5, 0, 1.0), 1, "")
	var imp_a = game.spawn_enemy("imp", origin + Vector3(-2.5, 0.1, -5))
	var imp_b = game.spawn_enemy("imp", origin + Vector3(2.5, 0.1, -6))
	var magus = game.spawn_enemy("magus", origin + Vector3(0, 0.1, -22))
	await physics(30)

	key(KEY_SPACE)
	await physics(10)
	print("FIGHT jump is_in_air=", hero.is_in_air, " y=", snappedf(hero.global_position.y, 0.01))
	var imp_hp: float = imp_a.hp
	imp_a.global_position = hero.global_position + hero.visual.basis.z * 1.6
	mouse(MOUSE_BUTTON_LEFT)
	await physics(3)
	print("FIGHT air slash imp hp ", imp_hp, " -> ", imp_a.hp)
	await shot("1-jump-air-slash", 1)

	await physics(4)
	var slam_hp: float = imp_b.hp
	imp_b.global_position = hero.global_position + Vector3(1.5, -hero.global_position.y, -1.5)
	mouse(MOUSE_BUTTON_RIGHT)
	print("FIGHT slam started air_slam=", hero.air_slam, " in_air=", hero.is_in_air)
	for i in range(90):
		await physics_frame
		if not hero.is_in_air:
			break
	print("FIGHT slam landed, imp_b hp ", slam_hp, " -> ", imp_b.hp, " air_slam=", hero.air_slam)
	await shot("2-falling-slam", 2)

	await physics(30)
	var before: Vector3 = hero.global_position
	key(KEY_D)
	key(KEY_SHIFT)
	key(KEY_SHIFT, false)
	print("FIGHT dash dodge_time=", hero.dodge_time, " invulnerable>0 ", hero.invulnerable > 0)
	await physics(6)
	print("FIGHT dash moved ", snappedf(before.distance_to(hero.global_position), 0.01))
	await shot("3-dash", 1)

	game.enemies.erase(imp_a)
	imp_a.queue_free()
	magus.global_position = hero.global_position + Vector3(0, 0, -1.5)
	magus.hurt(99999.0, hero)
	await physics(4)
	var count_before: int = game.shadows.size()
	var bound: bool = game.bind_corpse(0.0)
	print("FIGHT bind magus result=", bound, " shadows ", count_before, " -> ", game.shadows.size())
	await physics(20)

	var imp_c = game.spawn_enemy("imp", hero.global_position + Vector3(5, 0.1, -4))
	game.locked = imp_b
	imp_b.global_position = hero.global_position + Vector3(-4, 0, -6)
	game.command = "Attack"
	await physics(10)
	key(KEY_Z)
	var chosen = game.shadows[game.selected_shadow_idx]
	key(KEY_2)
	await physics(10)
	var others := []
	for s in game.shadows:
		if s != chosen:
			others.append(s.target)
	print("FIGHT selected shadow ", chosen.title, " target=", chosen.target, " locked=", game.locked, " others=", others)
	print("FIGHT selected target is locked: ", chosen.target == game.locked)
	await shot("4-bind-and-shadow-command", 20)

	game.stop_audio()
	await create_timer(0.2, true, false, true).timeout
	game.free()
	quit()
