extends SceneTree

var game: Node3D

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
	game.rng.seed = 4102
	await create_timer(0.3).timeout
	for floor_number in [1, 2]:
		var start: float = game.elapsed
		var rooms: Array = game.get_meta("floor_rooms")
		for index in [0, 1, 8, 2, 3, 9, 4, 5, 6, 10, 11, 12, 13, 7]:
			var destination: Vector3 = rooms[index].center
			var reached := false
			var room_start: float = game.elapsed
			while game.elapsed - room_start < 150:
				await create_timer(0.1).timeout
				if game.hero.dead:
					print("TRAVERSAL floor %d FAILED: died after %.1fs near %s, level %d, kills %d" % [floor_number, game.elapsed - start, rooms[index].title, game.level, game.kills])
					quit(1)
					return
				while game.points > 0:
					game.spend_point("STR" if game.points % 2 else "VIT")
					game.resume()
				if game.hero.hp < game.hero.max_hp * .45:
					tap(KEY_H)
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
						reached = true
						break
			if not reached:
				push_error("Traversal timed out: " + rooms[index].title)
				quit(1)
				return
			print("VISITED floor %d %s at %.1fs" % [floor_number, rooms[index].title, game.elapsed - start])
			if index in [8, 9]:
				game.interact()
			if index == 5:
				game.interact()
				for weapon_index in [3, 2, 1]:
					if game.gold >= game.PRICES[weapon_index]:
						game.buy(weapon_index)
				game.resume()
		print("TRAVERSAL floor %d duration %.1fs, boss dead %s, level %d" % [floor_number, game.elapsed - start, game.boss_dead(), game.level])
		if not game.boss_dead():
			push_error("Traversal did not defeat the floor boss")
			quit(1)
			return
		if floor_number == 1:
			game.hero.position = game.exit_position
			game.interact()
			await create_timer(2.0).timeout
	game.hero.position = game.exit_position
	game.interact()
	if not game.modal or not game.panel_box.get_child(0).text.begins_with("FLOOR 2 CLEARED"):
		quit(1)
		return
	print("PASS: combat traversal through both floors and victory, without supplied health, gold, XP or damage")
	Engine.time_scale = 1.0
	await create_timer(3).timeout
	game.stop_audio()
	await create_timer(0.2, true, false, true).timeout
	game.queue_free()
	await create_timer(0.2, true, false, true).timeout
	quit()
