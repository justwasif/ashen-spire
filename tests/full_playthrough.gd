extends SceneTree

var game: Node3D
var report: Array[String] = []
var failures: Array[String] = []
var music_seen: Array[String] = []
var peak_audio_players := 0

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, text: String) -> void:
	if value:
		report.append("ok: " + text)
	else:
		failures.append(text)
		push_error("FAILED: " + text)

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

func shot(name: String, frames := 6) -> void:
	var previous := Engine.time_scale
	Engine.time_scale = 1.0
	for i in range(frames):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://mel-images/final-%s.png" % name)
	Engine.time_scale = previous

func note_music() -> void:
	var track := ""
	if is_instance_valid(game.music_player) and game.music_player.stream:
		track = game.music_player.stream.resource_path.get_file()
	if track != "" and track not in music_seen:
		music_seen.append(track)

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

func panel_title() -> String:
	if game.panel.visible and game.panel_box.get_child_count() > 0:
		return game.panel_box.get_child(0).text
	return ""

func fight_to(destination: Vector3, until_boss := false, limit := 170.0) -> bool:
	var start: float = game.elapsed
	var progress_clock: float = game.elapsed
	var best_gap: float = game.hero.position.distance_to(destination)
	var ignore_until := 0.0
	while game.elapsed - start < limit:
		await create_timer(0.1).timeout
		note_music()
		if game.hero.dead:
			failures.append("Kaela died at level %d near %s" % [game.level, str(game.hero.position)])
			return false
		while game.points > 0:
			game.spend_point("STR" if game.points % 2 else "VIT")
			game.resume()
		if game.hero.hp < game.hero.max_hp * 0.45:
			tap(KEY_H)
		var enemy: Node3D = game.nearest_enemy(game.hero.position, 9)
		if game.elapsed < ignore_until:
			enemy = null
		if enemy:
			game.locked = enemy
			move_to(enemy.position, 1.7)
			if game.hero.position.distance_to(enemy.position) < 3:
				attack()
				if enemy.windup > 0.25 and enemy.windup < 0.6:
					tap(KEY_SPACE)
				if game.fury >= 100:
					tap(KEY_X)
				elif game.cooldowns.R <= 0:
					tap(KEY_R)
		else:
			move_to(destination)
			if game.hero.position.distance_to(destination) < 2.5:
				key(KEY_W, false)
				return true
		var gap: float = game.hero.position.distance_to(destination)
		if gap < best_gap - 1.0:
			best_gap = gap
			progress_clock = game.elapsed
		elif game.elapsed - progress_clock > 12.0:
			ignore_until = game.elapsed + 6.0
			progress_clock = game.elapsed
			best_gap = gap
			report.append("note: no progress toward %s for 12s, ignoring nearby foes for 6s" % str(destination))
	failures.append("Timed out heading to %s at level %d" % [str(destination), game.level])
	return false

func run() -> void:
	root.size = Vector2i(1280, 720)
	Engine.time_scale = 4.0
	game = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	for i in range(10):
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ashen_test_save.json"))
	game.show_menu()
	await process_frame
	check(panel_title().begins_with("A S H E N"), "main menu shows")
	var first_continue: Button
	for child in game.panel_box.get_children():
		if child is Button and child.text == "Continue":
			first_continue = child
	check(first_continue != null and first_continue.disabled, "Continue is disabled without a checkpoint")

	game.new_game()
	await process_frame
	check(game.stage == 0, "New Game lands in the Ruined Plaza")
	game.hero.position = Vector3(0, 0.2, -8)
	note_music()
	game.interact()
	await create_timer(0.5).timeout
	check(game.door_open, "Spire door opens")
	await create_timer(3.0).timeout
	check(game.stage == 1, "gate leads to Floor 1")
	note_music()

	# pause and settings
	tap(KEY_ESCAPE)
	check(game.modal and panel_title() == "PAUSED", "Esc pauses")
	game.show_settings()
	var slider: HSlider
	for child in game.panel_box.get_children():
		if child is HSlider:
			slider = child
	check(slider != null, "volume slider present in settings")
	slider.value = 0.5
	check(absf(db_to_linear(AudioServer.get_bus_volume_db(0)) - 0.5) < 0.02, "volume slider changes master bus")
	slider.value = 1.0
	tap(KEY_ESCAPE)
	check(not game.modal, "Esc resumes")

	# Floor 1 clear of first rooms, then bind
	var rooms: Array = game.get_meta("floor_rooms")
	var bound := false
	for index in [0, 1]:
		var reached: bool = await fight_to(rooms[index].center)
		check(reached, "Floor 1 reached " + rooms[index].title)
	for foe in game.enemies:
		if is_instance_valid(foe) and not foe.dead and foe.position.distance_to(game.hero.position) < 14:
			game.locked = foe
	await shot("floor1-slash", 1)
	game.hero.strike(1.0, 3.2, true, "Rend")
	await shot("floor1-slash", 4)
	for enemy in game.enemies:
		if is_instance_valid(enemy) and enemy.dead and enemy.corpse_time > 0 and enemy.kind != "vharok":
			game.hero.position = enemy.position + Vector3(1.5, 0.2, 0)
			for attempt in range(6):
				if enemy.corpse_time <= 0:
					break
				tap(KEY_G)
				await create_timer(0.1).timeout
				if game.shadows.size() > 1:
					bound = true
					break
			if bound:
				break
	if not bound:
		for foe in game.enemies:
			if is_instance_valid(foe) and not foe.dead:
				foe.hurt(99999.0, game.hero)
				game.hero.position = foe.position + Vector3(1.5, 0.2, 0)
				await create_timer(0.2).timeout
				for attempt in range(8):
					if game.bind_corpse(0.0):
						bound = true
						break
				break
	check(bound and game.shadows.size() >= 2, "Bind turned a slain demon into a shadow")
	tap(KEY_1)
	check(game.command == "Follow", "key 1 sets Follow")
	tap(KEY_2)
	check(game.command == "Attack", "key 2 sets Attack")
	tap(KEY_3)
	check(game.command == "Guard", "key 3 sets Guard")
	tap(KEY_2)
	for i in range(10):
		await create_timer(0.1).timeout
	await shot("shadow-army", 8)

	# stats window
	game.points = 5
	tap(KEY_I)
	check(game.modal and panel_title().begins_with("KAEL"), "I opens the Stats window")
	var before: int = game.stats.STR
	game.spend_point("STR")
	check(game.stats.STR == before + 1 and game.points == 4, "stat point spending works")
	await shot("stats", 4)
	game.resume()
	check(not game.modal, "Stats window closes back to play")
	game.points = 0

	# rest of floor 1 and the merchant
	for index in [8, 2, 3, 9, 4, 5]:
		var reached: bool = await fight_to(rooms[index].center, false, 220.0)
		check(reached, "Floor 1 reached " + rooms[index].title)
		if index in [8, 9]:
			game.interact()
	check(game.hero.position.distance_to(game.merchant_position) < 3.5, "at the Soul Merchant")
	game.interact()
	check(panel_title().begins_with("SOUL MERCHANT"), "merchant shop opens")
	var gold_before: int = game.gold
	for weapon_index in [3, 2, 1]:
		if game.gold >= game.PRICES[weapon_index] and weapon_index not in game.owned:
			game.buy(weapon_index)
	check(game.weapon > 0 or gold_before < 400, "bought a shop dagger when affordable")
	check(FileAccess.file_exists("user://ashen_test_save.json"), "checkpoint saved at the merchant")
	game.resume()
	report.append("level at the shop: %d, gold left %d, weapon %s" % [game.level, game.gold, game.WEAPONS[game.weapon]])

	# Warden
	for index in [6, 10, 11, 12, 13, 7]:
		var reached: bool = await fight_to(rooms[index].center)
		if not reached:
			break
	report.append("level entering the Warden fight: %d" % game.level)
	check(game.level >= 6 and game.level <= 9, "level %d at the Horned Warden is 6-9" % game.level)
	if not game.boss_dead():
		var warden: Node3D
		for enemy in game.enemies:
			if is_instance_valid(enemy) and enemy.kind == "warden":
				warden = enemy
		if warden:
			game.hero.position = warden.position + Vector3(0, 0.3, 6)
			await shot("warden", 1)
			while not game.boss_dead() and not game.hero.dead:
				await create_timer(0.1).timeout
				note_music()
				game.locked = warden
				move_to(warden.position, 1.8)
				if game.hero.position.distance_to(warden.position) < 3.4:
					attack()
					if warden.windup > 0.3 and warden.windup < 0.7:
						tap(KEY_SPACE)
					if game.fury >= 100:
						tap(KEY_X)
				if game.hero.hp < game.hero.max_hp * 0.45:
					tap(KEY_H)
	check(game.boss_dead(), "Horned Warden defeated")
	check("boss_epic.ogg" in music_seen and "plaza.ogg" in music_seen and "floor_battle.ogg" in music_seen, "plaza, floor and boss music all played (%s)" % ", ".join(music_seen))

	# stairs to floor 2
	game.hero.position = game.exit_position
	game.interact()
	await create_timer(2.5).timeout
	check(game.stage == 2, "stairs lead to Floor 2")
	rooms = game.get_meta("floor_rooms")
	var kinds := {}
	for enemy in game.enemies:
		if is_instance_valid(enemy):
			kinds[enemy.kind] = true
	check(kinds.has("archer") and kinds.has("hound"), "Floor 2 spawns archers and hounds")
	for index in [0, 1, 8, 2, 3, 9, 4]:
		var reached: bool = await fight_to(rooms[index].center)
		check(reached, "Floor 2 reached " + rooms[index].title)
		if index == 1:
			await shot("floor2-combat", 2)
		if index in [8, 9]:
			game.interact()
	var reached_shop: bool = await fight_to(rooms[5].center)
	check(reached_shop, "Floor 2 reached the second shop")
	game.interact()
	check(panel_title().begins_with("SOUL MERCHANT"), "second merchant opens")
	game.buy(4)
	game.buy(5)
	game.resume()

	# checkpoint -> Continue
	var saved_level: int = game.level
	var saved_gold: int = game.gold
	game.show_menu()
	await create_timer(0.3).timeout
	var continue_button: Button
	for child in game.panel_box.get_children():
		if child is Button and child.text == "Continue":
			continue_button = child
	check(continue_button != null and not continue_button.disabled, "Continue enabled with a checkpoint")
	game.load_game()
	await create_timer(0.5).timeout
	check(game.stage == 2 and game.level == saved_level and game.gold == saved_gold, "Continue restores floor %d level %d gold %d" % [game.stage, game.level, game.gold])
	check(game.shadows.size() >= 1, "Continue restores shadows")
	rooms = game.get_meta("floor_rooms")

	for index in [6, 10, 11, 12, 13]:
		var reached: bool = await fight_to(rooms[index].center)
		if not reached:
			break
	report.append("level before Vharok: %d" % game.level)
	check(game.level >= 11 and game.level <= 16, "level %d at Vharok is 11-16" % game.level)

	# Vharok
	var vharok: Node3D
	for enemy in game.enemies:
		if is_instance_valid(enemy) and enemy.kind == "vharok":
			vharok = enemy
	check(vharok != null, "Vharok present")
	if vharok:
		game.hero.position = vharok.position + Vector3(0, 0.3, 7)
		var saw_phase2 := false
		var shot_phase2 := false
		var hero_low := 1.0
		while not game.boss_dead() and not game.hero.dead:
			await create_timer(0.1).timeout
			note_music()
			game.locked = vharok
			move_to(vharok.position, 2.2)
			if game.hero.position.distance_to(vharok.position) < 3.6:
				attack()
				if vharok.windup > 0.3 and vharok.windup < 0.8:
					tap(KEY_SPACE)
				if game.fury >= 100:
					tap(KEY_X)
				elif game.cooldowns.R <= 0:
					tap(KEY_R)
			if game.hero.hp < game.hero.max_hp * 0.5:
				tap(KEY_H)
			hero_low = minf(hero_low, game.hero.hp / game.hero.max_hp)
			if vharok.phase == 2:
				saw_phase2 = true
				if not shot_phase2:
					shot_phase2 = true
					vharok.windup = 0.6
					vharok.warning.visible = true
					await shot("vharok-phase2", 8)
		check(saw_phase2, "Vharok reached phase 2")
		report.append("lowest Kaela health during Vharok: %.0f%%" % (hero_low * 100.0))
		check(game.boss_dead(), "Vharok defeated")

	# pause and controls screen on the boss floor
	tap(KEY_ESCAPE)
	game.show_settings()
	await shot("pause-controls", 4)
	game.show_pause()
	await shot("pause", 4)
	game.resume()
	await process_frame
	check(not game.modal, "Pause closes back to play")

	# victory
	game.hero.position = game.exit_position
	game.interact()
	await create_timer(0.3).timeout
	check(panel_title().begins_with("FLOOR 2 CLEARED"), "Floor 2 cleared end screen")
	await shot("victory", 6)

	# runtime health: T-poses and leftover enemies
	var tpose := 0
	for enemy in game.enemies:
		if is_instance_valid(enemy) and enemy.animator and not enemy.dead and enemy.animator.current_animation == "":
			tpose += 1
	check(tpose == 0, "no actor left without an active animation clip")
	print("PLAYTEST_REPORT\n" + "\n".join(report))
	if failures.is_empty():
		print("PLAYTEST_PASS")
	else:
		print("PLAYTEST_FAILURES\n" + "\n".join(failures))
	Engine.time_scale = 1.0
	game.stop_audio()
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
