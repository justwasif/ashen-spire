extends SceneTree

func _initialize() -> void:
	call_deferred("validate")

func validate() -> void:
	for model in ["kaela", "ser_vael", "kaela_lite", "ser_vael_lite"]:
		var actor: Node3D = load("res://assets/models/" + model + ".glb").instantiate()
		root.add_child(actor)
		var player := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var skeleton := actor.find_child("Skeleton3D", true, false) as Skeleton3D
		assert(player != null and skeleton != null)
		var head := skeleton.find_bone("J_Bip_C_Head_030")
		if head < 0:
			head = skeleton.find_bone("Head")
		for clip in ["Idle", "Run", "Attack", "Death"]:
			assert(player.has_animation(clip), model + ": missing " + clip)
			var anim := player.get_animation(clip)
			print(model, " ", clip, " duration=", anim.length, " tracks=", anim.get_track_count())
			assert(skeleton.get_bone_count() >= 65)
			assert(anim.length > 0.3 and anim.get_track_count() > 0)
			player.play(clip)
			var samples: Array[Vector3] = []
			for fraction in [0.0, 0.25, 0.5, 0.75, 0.99]:
				player.seek(anim.length * fraction, true)
				skeleton.force_update_all_bone_transforms()
				samples.append(skeleton.get_bone_global_pose(head).origin)
			print(model, " ", clip, " length=", anim.length, " head_samples=", samples)
			assert(samples[0].distance_to(samples[2]) > 0.001, "Static animation: " + clip)
			if clip == "Death":
				assert(samples[-1].y < samples[0].y - 0.5, "Death does not reach the ground")
		actor.free()
	print("PASS: both rigs contain four distinct moving clips; deaths lower the head to the ground")
	quit()
