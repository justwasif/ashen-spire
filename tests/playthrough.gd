extends SceneTree

var failures: Array[String] = []

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures.append(detail)
		push_error("FAIL: " + detail)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	await process_frame
	game.new_game()
	check(game.hero != null and game.hero.title == "Kaela Voss", "Hero title must be Kaela Voss")
	check(game.hero.visual != null, "Kaela visual must be loaded")
	check(game.shadows.size() >= 1, "Initial shadow Ser Vael must be spawned")
	game.load_stage(1)
	await process_frame
	check(game.enemies.size() > 0, "Floor 1 must spawn enemies")
	game.hero.strike(2.0, 3.0, true, "Attack")
	check(game.hero.animator != null and game.hero.animator.has_animation("Attack"), "Kaela must have Attack animation")
	game.load_stage(2)
	await process_frame
	check(game.enemies.size() > 0, "Floor 2 must spawn enemies")
	game.modal = true
	game.voice_player.stop()
	game.sfx_player.stop()
	game.music_player.stop()
	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: Kaela Voss playthrough stages 0-2, hero, shadow and combat clips")
	quit(0 if failures.is_empty() else 1)
