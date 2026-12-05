extends SceneTree

var game: Node3D

func _initialize() -> void:
	call_deferred("run")

func shot(name: String, frames := 6) -> void:
	for i in range(frames):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://mel-images/check-%s.png" % name)
	print("SHOT ", name, " title='", game.room_title.text, "' visible=", game.room_title.visible, " alpha=", game.room_title.modulate.a)

func visit(stage: int, index: int, name: String) -> void:
	game.load_stage(stage)
	game.resume()
	game.toast("", 0.1)
	game.hero.invulnerable = 9999.0
	for i in range(10):
		await process_frame
	var rooms: Array = game.get_meta("floor_rooms")
	game.hero.global_position = rooms[index].center + Vector3(0, 0.3, 4)
	game.hero.velocity = Vector3.ZERO
	await shot(name, 12)

func run() -> void:
	root.size = Vector2i(1280, 720)
	game = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	for i in range(10):
		await process_frame
	await visit(1, 1, "floor1-lower-halls")
	await visit(2, 1, "floor2-nave")
	game.stop_audio()
	await create_timer(0.2, true, false, true).timeout
	game.free()
	quit()
