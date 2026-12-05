extends SceneTree

const SPEED := 6.0
const LIMIT_SECONDS := 1500.0

var game: Node3D
var clock := 0.0
var attack_timer := 0.0
var skill_timer := 0.0
var report := []

func _initialize() -> void:
	call_deferred("run")

func press(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)

func tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	game._unhandled_input(event)

func click(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	game._unhandled_input(event)

func live_enemies() -> Array:
	return game.enemies.filter(func(e): return is_instance_valid(e) and not e.dead)

func steer(target: Vector3, stop: float) -> void:
	var offset: Vector3 = target - game.hero.global_position
	offset.y = 0
	var moving := offset.length() > stop
	game.camera_yaw = atan2(-offset.x, -offset.z)
	press(KEY_W, moving)

func shop() -> void:
	for index in [3, 2, 1]:
		if game.gold >= game.PRICES[index] and index not in game.owned:
			game.buy(index)
	game.resume()

func spend_points() -> void:
	while game.points > 0:
		game.spend_point("STR" if game.points % 2 == 0 else "VIT")
	game.resume()

func fight_stage(label: String) -> bool:
	var start := clock
	while clock - start < LIMIT_SECONDS / 2.0:
		await physics_frame
		clock += 1.0 / 60.0
		if game.modal and not game.panel_box.get_child_count() == 0 and game.panel_box.get_child(0).text.begins_with("THE SPIRE"):
			var near := live_enemies().filter(func(e): return e.global_position.distance_to(game.hero.global_position) < 8)
			var kinds := near.map(func(e): return "%s %d/%d" % [e.kind, e.hp, e.max_hp])
			report.append("nearby at death: " + ", ".join(kinds))
			report.append("%s: Kaela died at %.0fs bot clock, %.0fs game timer, %d kills, level %d" % [label, clock, game.elapsed, game.kills, game.level])
			return false
		if game.modal:
			game.resume()
		if game.points > 0:
			spend_points()
		var hero = game.hero
		if hero.hp < hero.max_hp * 0.4 and game.potions > 0 and fmod(clock, 1.0) < 0.02:
			tap(KEY_H)
		for threat in live_enemies():
			if threat.windup > 0.25 and threat.global_position.distance_to(hero.global_position) < (5.5 if threat.boss else 2.5):
				tap(KEY_SPACE)
				break
		var foes := live_enemies()
		if foes.is_empty():
			press(KEY_W, false)
			return true
		var best: Node3D = foes[0]
		for foe in foes:
			if hero.global_position.distance_to(foe.global_position) < hero.global_position.distance_to(best.global_position):
				best = foe
		game.locked = best
		steer(best.global_position, 1.6)
		attack_timer -= 1.0 / 60.0
		if hero.global_position.distance_to(best.global_position) < 2.4 and attack_timer <= 0:
			click(MOUSE_BUTTON_LEFT)
			attack_timer = 0.34
			if game.fury >= 100:
				tap(KEY_X)
			elif game.mana >= 35 and game.cooldowns.R <= 0:
				tap(KEY_R)
	report.append("%s: timed out with %d enemies left" % [label, live_enemies().size()])
	return false

func run() -> void:
	Engine.time_scale = SPEED
	var scene: Node3D = load("res://scenes/game.tscn").instantiate()
	scene.set_meta("test_run", true)
	game = scene
	root.add_child(game)
	await process_frame
	game.new_game()
	await physics_frame
	game.hero.position = Vector3(0, 0.2, -8)
	game.interact()
	await create_timer(3.0).timeout
	var ok := await fight_stage("Floor 1")
	if ok:
		report.append("Floor 1 cleared at %.0fs bot clock, %.0fs game timer, %d kills, level %d, gold %d, shadows %d" % [clock, game.elapsed, game.kills, game.level, game.gold, game.shadows.size()])
		shop()
		game.hero.position = game.exit_position
		game.interact()
		await create_timer(2.0).timeout
		ok = await fight_stage("Floor 2")
		if ok:
			report.append("Floor 2 cleared at %.0fs sim time, level %d" % [clock, game.level])
	print("BOT RESULT: ", "; ".join(report))
	press(KEY_W, false)
	game.voice_player.stop()
	game.sfx_player.stop()
	game.music_player.stop()
	Engine.time_scale = 1.0
	game.queue_free()
	await process_frame
	quit()
