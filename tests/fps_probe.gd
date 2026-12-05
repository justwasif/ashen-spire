extends SceneTree

func fps(n := 180) -> float:
	var start := Time.get_ticks_usec()
	for i in range(n):
		await process_frame
	return n * 1000000.0 / (Time.get_ticks_usec() - start)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	await process_frame
	game.load_stage(1)
	game.resume()
	for i in range(30):
		await process_frame
	print("PERFORMANCE adapter=%s window=%s scale=%.2f FPS=%.2f" % [RenderingServer.get_video_adapter_name(), root.size, root.scaling_3d_scale, await fps()])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://mel-images/completion-floor.png")
	game.show_shop()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://mel-images/completion-shop.png")
	game.stop_audio()
	await create_timer(0.2, true, false, true).timeout
	game.free()
	await create_timer(0.2, true, false, true).timeout
	quit()
