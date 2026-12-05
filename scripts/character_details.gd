extends RefCounted

static func equip_daggers(visual: Node3D, path: String) -> void:
	var skeleton := visual.find_child("Skeleton3D", true, false) as Skeleton3D
	for old in skeleton.get_children():
		if old is BoneAttachment3D and old.name.begins_with("Equipped"):
			skeleton.remove_child(old)
			old.queue_free()
	var bones := ["J_Bip_L_Hand_0127", "J_Bip_R_Hand_0159"] if skeleton.find_bone("J_Bip_L_Hand_0127") >= 0 else ["hand_l", "hand_r"]
	for bone in bones:
		var attachment := BoneAttachment3D.new()
		attachment.name = "Equipped" + bone
		skeleton.add_child(attachment)
		attachment.bone_name = bone
		attachment.bone_idx = skeleton.find_bone(bone)
		var dagger: Node3D = load(path).instantiate()
		attachment.add_child(dagger)
		dagger.rotation_degrees.x = 90
		dagger.position.y = 0.07

static func apply_cel_shading(visual: Node3D) -> void:
	for mesh in visual.find_children("*", "MeshInstance3D", true, false):
		var m := mesh as MeshInstance3D
		for surface in m.mesh.get_surface_count():
			var material := m.mesh.surface_get_material(surface) as StandardMaterial3D
			if material == null or material.resource_name.begins_with("Anime cel ink"):
				continue
			material = material.duplicate()
			material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			material.specular_mode = BaseMaterial3D.SPECULAR_TOON
			material.rim_enabled = not material.resource_name.begins_with("Kael face")
			material.rim = 0.35
			material.rim_tint = 0.6
			m.set_surface_override_material(surface, material)

static func add_sword_aura(visual: Node3D, flaming := false) -> void:
	var skeleton := visual.find_child("Skeleton3D", true, false) as Skeleton3D
	var attachment := BoneAttachment3D.new()
	attachment.name = "SwordAura"
	attachment.bone_name = "hand_r"
	skeleton.add_child(attachment)
	var smoke := CPUParticles3D.new()
	smoke.name = "EmberFlame" if flaming else "VioletSwordSmoke"
	attachment.add_child(smoke)
	smoke.amount = 22 if flaming else 12
	smoke.lifetime = 0.9 if flaming else 1.8
	smoke.preprocess = 1.0
	smoke.local_coords = false
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(0.38, 0.008, 0.008)
	smoke.position = Vector3(0.48, 0, 0)
	smoke.direction = Vector3.UP
	smoke.spread = 24
	smoke.gravity = Vector3(0, 0.10, 0)
	smoke.initial_velocity_min = 0.025
	smoke.initial_velocity_max = 0.10
	smoke.scale_amount_min = 0.025 if flaming else 0.035
	smoke.scale_amount_max = 0.065 if flaming else 0.08
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 0.28, 0.03, 0.65), Color(0.5, 0.05, 0.01, 0)]) if flaming else PackedColorArray([Color(0.39, 0.15, 0.6, 0.30), Color(0.16, 0.05, 0.24, 0)])
	smoke.color_ramp = ramp
	var radial := Gradient.new()
	radial.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = radial
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	texture.width = 32
	texture.height = 32
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = texture
	material.no_depth_test = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	quad.material = material
	smoke.mesh = quad
