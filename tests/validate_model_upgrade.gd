extends SceneTree

const IDS := ["kaela", "ser_vael", "kaela_lite", "ser_vael_lite", "imp", "ghoul", "archer", "hound", "warden", "vharok"]
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)

func load_model(id: String) -> Node3D:
	if "baseline" in OS.get_cmdline_user_args():
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var path := "res://assets/source/upgrade_inputs/" + id.trim_suffix("_lite") + ".glb"
		check(document.append_from_file(path, state) == OK, "Cannot read baseline")
		return document.generate_scene(state)
	return load("res://assets/models/" + id + ".glb").instantiate()

func run() -> void:
	for id in IDS:
		var model := load_model(id)
		root.add_child(model)
		var costume := model.find_child(id.trim_suffix("_lite") + "_dark_fantasy_costume", true, false) as MeshInstance3D
		check(costume != null, id + ": upgraded skinned costume missing")
		if failed:
			model.free()
			quit(1)
			return
		var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		check(skeleton != null and player != null, id + ": rig missing")
		var materials: Array[String] = []
		for surface in costume.mesh.get_surface_count():
			var material := costume.mesh.surface_get_material(surface)
			materials.append(material.resource_name)
			if id.begins_with("kael") and material.resource_name.begins_with("Lara face"):
				var vertices: PackedVector3Array = costume.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				for vertex in vertices:
					check(vertex.y > 1.48, id + ": exposed skin below the scarf")
		check(materials.any(func(name: String) -> bool: return name.begins_with("Layered blackened") or name.begins_with("Hunter midnight")), id + ": costume materials missing")
		if id in ["imp", "ghoul", "archer", "hound", "warden", "vharok"]:
			check(materials.any(func(name: String) -> bool: return name.begins_with("Living ember")), id + ": ember fissures missing")
		if id.begins_with("kael"):
			preload("res://scripts/character_details.gd").equip_daggers(model, "res://assets/props/rusted_kris.glb")
			player.play("Idle")
			player.seek(0.45, true)
			skeleton.force_update_all_bone_transforms()
			await process_frame
			await process_frame
			var hand_bones := ["J_Bip_L_Hand_0127", "J_Bip_R_Hand_0159"] if skeleton.find_bone("J_Bip_L_Hand_0127") >= 0 else ["hand_l", "hand_r"]
			for bone in hand_bones:
				var hand := skeleton.get_node("Equipped" + bone) as BoneAttachment3D
				check(hand.bone_name == bone and hand.get_child_count() == 1, "Dual dagger attachment missing")
				var pose := skeleton.get_bone_global_pose(skeleton.find_bone(bone))
				check(hand.position.distance_to(pose.origin) < 0.02, "Dagger attachment not following animated hand")
				for part in hand.find_children("*", "MeshInstance3D", true, false):
					var material: StandardMaterial3D = part.mesh.surface_get_material(0)
					var texture_image := material.albedo_texture.get_image()
					if texture_image.is_compressed():
						check(texture_image.decompress() == OK, "Cannot decompress dagger texture")
					var pixel := texture_image.get_pixel(8, 8)
					check(pixel.a > 0.95 and pixel.get_luminance() > 0.03, "Invisible dagger texture")
			for clip in ["Idle", "Run", "Attack", "Dodge", "Heavy", "Flurry", "Throw", "Rend", "Step", "Hit", "Death"]:
				check(player.has_animation(clip), id + ": missing " + clip)
		if id.begins_with("ser_vael") or id == "vharok":
			preload("res://scripts/character_details.gd").add_sword_aura(model, id == "vharok")
			check(skeleton.get_node("SwordAura").bone_name == "hand_r", "Sword aura must follow weapon hand")
		for clip in ["Idle", "Run", "Attack", "Death"]:
			check(player.has_animation(clip), id + ": missing " + clip)
			player.play(clip)
			for fraction in [0.0, 0.3, 0.6, 0.95]:
				player.seek(player.get_animation(clip).length * fraction, true)
				skeleton.force_update_all_bone_transforms()
				for bone in skeleton.get_bone_count():
					check(skeleton.get_bone_global_pose(bone).origin.is_finite(), id + ": non-finite pose")
		print("UPGRADE_RIG ", id, " materials=", materials.size(), " clips=", player.get_animation_list())
		model.free()
	for id in ["fang_of_the_hollow", "nightglass_edge", "vowbreaker", "health_potion", "mana_potion", "shadow_ember"]:
		var texture := load("res://assets/icons/" + id + ".png") as Texture2D
		check(texture != null, "Missing merchant icon: " + id)
		var image := texture.get_image()
		var visible := 0
		var transparent := 0
		for y in image.get_height():
			for x in image.get_width():
				var alpha := image.get_pixel(x, y).a
				if alpha > 0.1: visible += 1
				if alpha < 0.01: transparent += 1
		var pixels := image.get_width() * image.get_height()
		check(visible > pixels * 0.005 and transparent > pixels * 0.1, "Empty or opaque icon: " + id)
		print("VISIBLE_ICON ", id, " pixels=", visible)
	if not failed:
		print("PASS: upgraded costumes, covered trousers, dual daggers, sword auras, animated rigs and six visible transparent icons")
	quit(1 if failed else 0)
