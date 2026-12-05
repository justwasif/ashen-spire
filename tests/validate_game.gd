extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	await process_frame
	game.new_game()
	await physics_frame
	assert(game.stage == 0 and game.hero.hp == 200)
	assert(game.shadows.size() == 1)
	game.hero.position = Vector3(0, 0.2, -8)
	game.interact()
	await create_timer(3.0).timeout
	assert(game.stage == 1, "Gate did not lead to Floor 1")
	assert(game.enemies.size() == 51, "Authored floor must contain all ten encounters and its boss")
	var foe = game.enemies[0]
	game.hero.position = foe.position + Vector3(0, 0, 1)
	var before: float = foe.hp
	game.hero.strike(1, 3, true)
	assert(foe.hp < before, "Dagger attack caused no damage")
	foe.hurt(9999, game.hero)
	assert(foe.dead and game.kills == 1)
	assert(game.bind_corpse(0.0), "Guaranteed binding roll failed")
	assert(game.shadows.size() == 2)
	game.gold = 399
	assert(not game.buy(1), "Shop allowed unaffordable purchase")
	game.gold = 400
	assert(game.buy(1) and game.gold == 0 and game.weapon == 1)
	game.resume()
	game.gain_xp(500)
	assert(game.level > 1 and game.points > 0)
	var old_vit: int = game.stats.VIT
	game.spend_point("VIT")
	assert(game.stats.VIT == old_vit + 1)
	game.resume()
	game.save_game()
	var saved_level: int = game.level
	game.level = 99
	game.load_game()
	assert(game.level == saved_level and game.stage == 1)
	assert(game.weapon == 1 and game.shadows.size() == 2)
	for enemy in game.enemies:
		if enemy.boss:
			enemy.hurt(99999, game.hero)
	assert(game.boss_dead())
	game.hero.position = game.exit_position
	game.interact()
	await create_timer(1.8).timeout
	assert(game.stage == 2)
	var boss: Node3D
	for enemy in game.enemies:
		if enemy.boss:
			boss = enemy
	game.hero.position = boss.position + Vector3(0, 0, 4)
	boss.hurt(boss.max_hp * 0.55, game.hero)
	await physics_frame
	await physics_frame
	assert(boss.phase == 2, "Vharok never entered phase 2")
	boss.hurt(99999, game.hero)
	game.hero.position = game.exit_position
	game.interact()
	assert(game.modal)
	assert(game.panel_box.get_child(0).text.begins_with("FLOOR 2 CLEARED"))
	print("PASS: gate transition, combat damage, kills, binding, shop affordability/equip, levelling, stats, checkpoint roundtrip, both boss gates, Vharok phase 2 and victory")
	await create_timer(3.0).timeout
	game.stop_audio()
	await create_timer(0.2, true, false, true).timeout
	game.queue_free()
	await create_timer(0.2, true, false, true).timeout
	quit()
