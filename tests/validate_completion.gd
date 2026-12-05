extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		quit(1)
		assert(ok, label)

func run() -> void:
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	await process_frame
	game.new_game()
	var hound: Node3D = game.spawn_enemy("hound", game.hero.position + Vector3(0, 0, -5))
	hound.move_ai(0.016)
	check(hound.windup > 0, "Hound must telegraph a leap at five metres")
	var before: Vector3 = hound.position
	hound.resolve_attack()
	for i in range(20):
		await physics_frame
	check(hound.position.distance_to(before) > 1.0, "Hound leap must move through physics")
	game.show_shop()
	check(game.panel_box.find_children("ShopCard*", "PanelContainer", true, false).size() == 6, "Merchant must display six item cards")
	var icons: Array[Node] = game.panel_box.find_children("ItemIcon*", "TextureRect", true, false)
	check(icons.size() == 6, "All merchant cards must display rendered icons")
	for icon in icons:
		check(icon.texture != null and icon.texture.get_width() > 0, "Merchant icon must load")
	for clip in ["shadow_step", "fang_flurry", "dagger_throw", "umbral_rend", "shadow_rise", "imp", "ghoul", "hound", "archer", "warden_slam", "level_chime"]:
		check(ResourceLoader.exists("res://assets/audio/sfx/" + clip + ".mp3"), "Missing cached effect: " + clip)
	for track in ["plaza", "floor", "boss"]:
		game.play_music(track)
		check(game.music_player.playing and game.music_player.stream != null, "Music failed: " + track)
	await create_timer(1.4).timeout
	check(game.get_children().filter(func(node): return node is AudioStreamPlayer).size() <= 4, "Crossfade must dispose outgoing players")
	print("PASS: telegraphed hound leap, rendered merchant cards, cached effects and three crossfading music tracks")
	game.stop_audio()
	await create_timer(0.2, true, false, true).timeout
	game.free()
	await create_timer(0.2, true, false, true).timeout
	quit()
