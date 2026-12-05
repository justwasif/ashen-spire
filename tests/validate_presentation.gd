extends SceneTree

var failures: Array[String] = []

func check(value: bool, text: String) -> void:
	if not value:
		failures.append(text)
		push_error(text)

func _initialize() -> void:
	call_deferred("run")

func distance_map(cells: Dictionary, start: Vector2i) -> Dictionary:
	var distances := {start:0}
	var pending := [start]
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_front()
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = cell + direction
			if cells.has(next) and not distances.has(next):
				distances[next] = distances[cell] + 1
				pending.append(next)
	return distances

func run() -> void:
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	await process_frame
	for floor_number in [1, 2]:
		game.load_stage(floor_number)
		game.modal = true
		await physics_frame
		await create_timer(0.2).timeout
		var cells: Dictionary = game.get_meta("floor_cells")
		var rooms: Array = game.get_meta("floor_rooms")
		var distances := distance_map(cells, Vector2i.ZERO)
		check(distances.size() == cells.size(), "Disconnected floor tiles")
		check(rooms.size() >= 10, "Missing authored rooms")
		check(game.chest_positions.size() >= 3, "Missing optional chest rooms")
		for at in game.chest_positions + [game.merchant_position, game.exit_position]:
			var cell := Vector2i(roundi(at.x / 4), roundi(at.z / 4))
			check(distances.has(cell), "Unreachable interaction")
		var target := Vector2i(roundi(game.exit_position.x / 4), roundi(game.exit_position.z / 4))
		print("LAYOUT floor %d: %d connected tiles, %d named rooms, %dm critical route, %d enemies" % [floor_number, cells.size(), rooms.size(), distances.get(target, 0) * 4, game.enemies.size()])
		var query := PhysicsRayQueryParameters3D.create(Vector3(0, 2, 5), Vector3(0, -2, 5), 1)
		check(not game.get_world_3d().direct_space_state.intersect_ray(query).is_empty(), "Spawn floor has no collision")
		var nav_map: RID = game.hero.agent.get_navigation_map()
		NavigationServer3D.map_force_update(nav_map)
		var path := NavigationServer3D.map_get_path(nav_map, Vector3(0, 0, 5), game.merchant_position, true)
		check(path.size() > 2, "Navmesh did not connect spawn to merchant")
		if not path.is_empty():
			check(path[-1].distance_to(game.merchant_position) < 2, "Navmesh route ends before merchant")
	await create_timer(2.5).timeout
	game.stop_audio()
	await create_timer(0.2, true, false, true).timeout
	game.queue_free()
	await process_frame
	await process_frame
	if failures.is_empty():
		print("PASS: castle routes, optional rooms, collision and navigation")
	quit(0 if failures.is_empty() else 1)
