extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for kind in ["imp", "ghoul", "archer", "hound"]:
		var model: Node3D = preload("res://scripts/enemy_visuals.gd").load_enemy(kind)
		root.add_child(model)
		if model.scene_file_path != "res://assets/models/" + kind + ".glb":
			push_error("Enemy still uses a stand-in: " + kind)
			quit(1)
			return
		model.free()
	for kind in ["imp", "ghoul", "archer", "hound", "warden", "vharok"]:
		var model: Node3D = load("res://assets/models/" + kind + ".glb").instantiate()
		root.add_child(model)
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
		assert(player and skeleton, kind + " missing animated skeleton")
		for clip in ["Idle", "Run", "Attack", "Death"]:
			assert(player.has_animation(clip), kind + " missing " + clip)
			player.play(clip)
			player.seek(0.0, true)
			skeleton.force_update_all_bone_transforms()
			var before: Array[Transform3D] = []
			for bone in range(skeleton.get_bone_count()):
				before.append(skeleton.get_bone_global_pose(bone))
			player.seek(player.get_animation(clip).length * .5, true)
			skeleton.force_update_all_bone_transforms()
			var moved := false
			for bone in range(skeleton.get_bone_count()):
				moved = moved or not before[bone].is_equal_approx(skeleton.get_bone_global_pose(bone))
			assert(moved, kind + " static " + clip)
		print("DEMON ", kind, " bones=", skeleton.get_bone_count(), " clips=", player.get_animation_list())
		model.free()
	print("PASS: custom demon models loaded; six animated rigs have moving idle/run/attack/death")
	quit()
