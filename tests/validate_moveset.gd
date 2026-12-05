extends SceneTree

var failures: Array[String] = []

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures.append(detail)
		push_error(detail)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game: Node3D = load("res://scenes/game.tscn").instantiate()
	game.set_meta("test_run", true)
	root.add_child(game)
	await process_frame
	game.new_game()
	var hero = game.hero
	var skeleton := hero.visual.find_child("Skeleton3D", true, false) as Skeleton3D
	var wrist := skeleton.find_bone("J_Bip_R_Hand_0159")
	if wrist < 0:
		wrist = skeleton.find_bone("hand_r")
	var signatures := {}
	for clip in ["Dodge", "Heavy", "Flurry", "Throw", "Rend", "Step", "Hit"]:
		check(hero.animator.has_animation(clip), "Missing combat clip " + clip)
		if not hero.animator.has_animation(clip):
			continue
		hero.play_action(clip, .5)
		hero.animator.seek(0, true)
		skeleton.force_update_all_bone_transforms()
		var start := skeleton.get_bone_global_pose(wrist)
		hero.animator.seek(hero.animator.get_animation(clip).length * .5, true)
		skeleton.force_update_all_bone_transforms()
		var middle := skeleton.get_bone_global_pose(wrist)
		check(not start.is_equal_approx(middle), "Static combat clip " + clip)
		var signature := str(middle)
		check(not signatures.has(signature), "Duplicate combat pose " + clip)
		signatures[signature] = true
		print("MOVESET ", clip, " duration=", hero.animator.get_animation(clip).length)
	hero.strike(2, 3, false, "Heavy")
	check(hero.animator.current_animation == "Heavy", "Heavy did not select its clip")
	game.skill("F")
	check(hero.animator.current_animation == "Throw", "Throw did not select its clip")
	game.fury = 100
	game.skill("X")
	check(hero.animator.current_animation == "Rend", "Ultimate did not select its clip")
	game.flurry_hits = 4
	var dodge := InputEventKey.new()
	dodge.physical_keycode = KEY_SHIFT
	dodge.pressed = true
	game._unhandled_input(dodge)
	var release := InputEventKey.new()
	release.physical_keycode = KEY_SHIFT
	release.pressed = false
	game._unhandled_input(release)
	check(hero.animator.current_animation == "Dodge" and game.flurry_hits == 0, "Dodge failed to cancel the skill")
	var focus := Vector3(0, 1.4, 0)
	game.block(Vector3(0, 2, 3), Vector3(4, 4, .6), Color.BLACK)
	await physics_frame
	await physics_frame
	var destination: Vector3 = game.camera_destination(focus, Vector3(0, 0, 8))
	check(destination.z < 2.4 and destination.z > 1, "Camera crossed foreground collision")
	var hud: Control = game.ui.get_child(-1)
	check(hud.get_script().resource_path == "res://scripts/spire_hud.gd", "Glass HUD not connected")
	check(not game.hud.visible and not game.hud_bars[0].visible, "Legacy HUD is still visible")
	await process_frame
	check(hud.portraits.has("ser_vael"), "Shadow portrait not created")
	game.modal = true
	game.voice_player.stop()
	game.sfx_player.stop()
	game.music_player.stop()
	await create_timer(3).timeout
	game.queue_free()
	await process_frame
	await process_frame
	if failures.is_empty():
		print("PASS: seven distinct moving combat clips, action routing, dodge cancel, camera clearance, glass HUD and portrait")
	quit(0 if failures.is_empty() else 1)
