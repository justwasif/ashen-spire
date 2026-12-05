extends SceneTree

var game: Node3D
var report: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	if pressed:
		game._unhandled_input(event)

func tap(code: Key) -> void:
	key(code, true)
	key(code, false)

func attack() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	game._unhandled_input(event)

func move_to(at: Vector3, stop := 1.8) -> void:
	var query: RID = game.hero.agent.get_navigation_map()
	var path := NavigationServer3D.map_get_path(query, game.hero.position, at, true)
	var step: Vector3 = at
	for p in path:
		if Vector2(p.x - game.hero.position.x, p.z - game.hero.position.z).length() > 0.75:
			step = p
			break
	var offset: Vector3 = step - game.hero.position
	game.camera_yaw = atan2(-offset.x, -offset.z)
	key(KEY_W, Vector2(at.x - game.hero.position.x, at.z - game.hero.position.z).length() > stop)

func run() -> void:
	Engine.time_scale = 4.0
	game = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	await process_frame
	game.new_game()
	game.load_stage(1)
	game.rng.seed = 77
	await create_timer(0.3).timeout
	for floor_number in [1, 2]:
		var start: float = game.elapsed
		var rooms: Array = game.get_meta("floor_rooms")
		var boss_room := 7
		var checked_pre_boss := false
		for index in [0, 1, 8, 2, 3, 9, 4, 5, 6, 10, 11, 12, 13, 7]:
			var destination: Vector3 = rooms[index].center
			var room_start: float = game.elapsed
			while game.elapsed - room_start < 150:
				await create_timer(0.1).timeout
				if game.hero.dead:
					report.append("floor %d died near %s at level %d" % [floor_number, rooms[index].title, game.level])
					print("MEASURE ", "; ".join(report))
					quit(1)
					return
				while game.points > 0:
					game.spend_point("STR" if game.points % 2 else "VIT")
					game.resume()
				if game.hero.hp < game.hero.max_hp * .45:
					tap(KEY_H)
				if index == boss_room and not checked_pre_boss:
					checked_pre_boss = true
					report.append("floor %d entering boss room: level %d, kills %d, gold %d, elapsed %ds" % [floor_number, game.level, game.kills, game.gold, int(game.elapsed - start)])
				var enemy: Node3D = game.nearest_enemy(game.hero.position, 13)
				if enemy:
					game.locked = enemy
					move_to(enemy.position, 1.7)
					if game.hero.position.distance_to(enemy.position) < 3:
						attack()
						if enemy.windup > 0.2 and enemy.windup < 0.5:
							tap(KEY_SPACE)
						if game.fury >= 100:
							tap(KEY_X)
						elif game.cooldowns.R <= 0:
							tap(KEY_R)
				else:
					move_to(destination)
					if game.hero.position.distance_to(destination) < 2.5:
						key(KEY_W, false)
						break
			if index in [8, 9]:
				game.interact()
			if index == 5:
				game.interact()
				for weapon_index in [3, 2, 1]:
					if game.gold >= game.PRICES[weapon_index] and weapon_index not in game.owned:
						game.buy(weapon_index)
				game.resume()
		report.append("floor %d cleared: level %d, %ds, boss dead %s" % [floor_number, game.level, int(game.elapsed - start), game.boss_dead()])
		if floor_number == 1:
			game.hero.position = game.exit_position
			game.interact()
			await create_timer(2.0).timeout
	print("MEASURE ", "; ".join(report))
	Engine.time_scale = 1.0
	game.stop_audio()
	game.queue_free()
	await process_frame
	quit()
