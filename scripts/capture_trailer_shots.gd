extends SceneTree

var game: Node3D

func _initialize() -> void:
	call_deferred("run")

func shot(name: String, frames := 6) -> void:
	for i in range(frames):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://mel-images/trailer-%s.png" % name)
	print("SHOT ", name)

func boss_of(kind: String) -> Node3D:
	for enemy in game.enemies:
		if is_instance_valid(enemy) and enemy.kind == kind:
			return enemy
	return null

func stage_fight(number: int, boss_kind := "") -> void:
	game.load_stage(number)
	game.resume()
	game.toast("", 0.1)
	game.hero.invulnerable = 9999.0
	for i in range(10):
		await process_frame
	if boss_kind != "":
		var boss := boss_of(boss_kind)
		game.hero.global_position = boss.global_position + Vector3(0, 0.3, 7)
		game.hero.velocity = Vector3.ZERO
	else:
		for i in range(3):
			game.spawn_enemy(["imp", "ghoul", "archer"][i], game.hero.global_position + Vector3(i * 2.0 - 2.0, 0, -3.5))

func run() -> void:
	root.size = Vector2i(1280, 720)
	game = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	for i in range(20):
		await process_frame
	await shot("1-main-menu", 40)

	game.load_stage(0)
	game.resume()
	for i in range(10):
		await process_frame
	game.hero.global_position = Vector3(0, 0.2, -3)
	await shot("2-plaza-spire-door", 60)

	await stage_fight(1)
	for i in range(30):
		await process_frame
	game.hero.strike(1.0, 3.2, true, "Rend")
	await shot("3-floor1-combat-slash", 5)

	await stage_fight(1, "warden")
	for i in range(20):
		await process_frame
	var warden := boss_of("warden")
	warden.windup = 0.5
	warden.warning.visible = true
	game.hero.strike(1.0, 3.2, true, "Heavy")
	await shot("4-warden-fight", 6)

	await stage_fight(2)
	for i in range(30):
		await process_frame
	game.hero.strike(1.0, 3.2, true, "Rend")
	await shot("5-floor2-combat", 5)

	await stage_fight(2, "vharok")
	var vharok := boss_of("vharok")
	vharok.hp = vharok.max_hp * 0.45
	for i in range(40):
		await process_frame
	vharok.windup = 0.5
	vharok.warning.visible = true
	await shot("6-vharok-phase2", 10)

	game.stop_audio()
	await create_timer(0.2, true, false, true).timeout
	game.free()
	quit()
