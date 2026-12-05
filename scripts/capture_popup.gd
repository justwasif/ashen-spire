extends SceneTree

var game: Node3D

func _initialize() -> void:
	call_deferred("run")

func shot(name: String, frames := 4) -> void:
	for i in range(frames):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://mel-images/check-%s.png" % name)
	print("SHOT ", name, " toast_timer=", game.toast_timer, " text=", game.message.text)

func run() -> void:
	root.size = Vector2i(1280, 720)
	game = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	for i in range(10):
		await process_frame
	game.load_stage(1)
	game.resume()
	for i in range(10):
		await process_frame
	game.mana = 0.0
	game.hero.invulnerable = 9999.0
	game.cooldowns.Q = 0.0
	var event := InputEventKey.new()
	event.physical_keycode = KEY_Q
	event.pressed = true
	Input.parse_input_event(event)
	await shot("popup-visible", 3)
	for i in range(130):
		await process_frame
	await shot("popup-gone", 2)
	game.stop_audio()
	await create_timer(0.2, true, false, true).timeout
	game.free()
	quit()
