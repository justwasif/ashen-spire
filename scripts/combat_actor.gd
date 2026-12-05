extends CharacterBody3D

var game: Node3D
var kind := "hero"
var title := "Kaela Voss"
var hp := 100.0
var max_hp := 100.0
var damage := 10.0
var speed := 4.0
var dead := false
var corpse_time := 6.0
var respawn_time := 0.0
var attack_time := 0.0
var attack_cooldown := 0.0
var invulnerable := 0.0
var dodge_time := 0.0
var windup := 0.0
var pending_attack := 0
var phase := 1
var combo := 0
var xp := 0
var level := 1
var target: Node3D
var visual: Node3D
var animator: AnimationPlayer
var badge: Label3D
var health_bar: MeshInstance3D
var health_bar_material: ShaderMaterial
var damaged_time := 0.0
var warning: MeshInstance3D
var agent: NavigationAgent3D
var boss := false
var ranged := false
var spawn_position := Vector3.ZERO
var hit_flash := 0.0
var cleave_cooldown := 10.0
var look := ""
var leap_time := 0.0
var leap_direction := Vector3.ZERO
var leap_hit := false
var is_in_air := false
var air_slam := false
var rune_cooldown := 0.0
var shield_cooldown := 0.0
var teleport_cooldown := 0.0

func setup(owner_game: Node3D, actor_kind: String, actor_title: String, health: float, power: float, pace: float) -> void:
	game = owner_game
	kind = actor_kind
	title = actor_title
	max_hp = health
	hp = health
	damage = power
	speed = pace
	boss = kind in ["warden", "vharok"]
	ranged = kind in ["archer", "magus"]
	collision_layer = 2 if kind == "hero" else 4
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35 if not boss else 0.8
	capsule.height = 1.8 if not boss else 3.4
	shape.shape = capsule
	shape.position.y = capsule.height / 2.0
	add_child(shape)
	var path := "res://assets/models/kaela.glb" if kind == "hero" else "res://assets/models/ser_vael.glb"
	if boss:
		path = "res://assets/models/" + kind + ".glb"
		if not ResourceLoader.exists(path):
			path = "res://assets/models/ser_vael.glb"
	if game.software_mode and path in ["res://assets/models/kaela.glb", "res://assets/models/ser_vael.glb"]:
		path = path.trim_suffix(".glb") + "_lite.glb"
	var enemy_look := look if look in ["imp", "ghoul", "archer", "hound", "warden", "magus"] else ""
	if kind == "shadow" and enemy_look != "":
		visual = preload("res://scripts/enemy_visuals.gd").load_enemy(enemy_look)
		var shade := StandardMaterial3D.new()
		shade.albedo_color = Color("1a1030")
		shade.emission_enabled = true
		shade.emission = Color("6a3cc0")
		shade.emission_energy_multiplier = 0.6
		for mesh in visual.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = shade
	else:
		visual = load(path).instantiate() if kind in ["hero", "shadow"] or boss else preload("res://scripts/enemy_visuals.gd").load_enemy(kind)
	add_child(visual)
	visual.scale = Vector3.ONE * (1.18 if kind in ["hero", "shadow"] or boss else 1.3)
	if kind == "hero":
		preload("res://scripts/character_details.gd").apply_cel_shading(visual)
		var fill := OmniLight3D.new()
		fill.light_color = Color("ffb27a")
		fill.light_energy = 2.6
		fill.omni_range = 9.0
		fill.position = Vector3(0, 2.6, 1.2)
		add_child(fill)
	if (kind == "shadow" and enemy_look == "") or kind == "vharok":
		preload("res://scripts/character_details.gd").add_sword_aura(visual, kind == "vharok")
	for mesh in visual.find_children("*", "GeometryInstance3D", true, false):
		mesh.visibility_range_end = 32.0
	animator = visual.find_child("AnimationPlayer", true, false)
	badge = Label3D.new()
	badge.visible = false
	add_child(badge)
	health_bar = MeshInstance3D.new()
	var bar_mesh := QuadMesh.new()
	bar_mesh.size = Vector2(1.5 if boss else 0.9, 0.09)
	health_bar.mesh = bar_mesh
	health_bar_material = ShaderMaterial.new()
	health_bar_material.shader = preload("res://assets/materials/health_bar.gdshader")
	health_bar.material_override = health_bar_material
	health_bar.position.y = 4.3 if boss else 2.9
	health_bar.visible = false
	health_bar.visibility_range_end = 16.0
	add_child(health_bar)
	warning = MeshInstance3D.new()
	var ring := QuadMesh.new()
	var ring_radius := 3.2 if boss else 1.5
	ring.size = Vector2(ring_radius * 2.0, ring_radius * 2.0)
	ring.orientation = PlaneMesh.FACE_Y
	warning.mesh = ring
	var warning_mat := ShaderMaterial.new()
	warning_mat.shader = preload("res://assets/materials/telegraph_ring.gdshader")
	warning.material_override = warning_mat
	warning.visible = false
	warning.position.y = 0.06
	add_child(warning)
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.5
	agent.target_desired_distance = 1.5
	add_child(agent)
	play("Idle")

func play(clip: String, rate := 1.0) -> void:
	if animator and animator.has_animation(clip):
		if animator.current_animation != clip:
			animator.play(clip, 0.1)
		animator.speed_scale = rate

func play_action(clip: String, duration: float) -> void:
	attack_time = duration
	if animator and animator.has_animation(clip):
		animator.stop()
		animator.play(clip, 0.06)
		animator.speed_scale = animator.get_animation(clip).length / duration
	else:
		play("Attack", 1.7)

func _physics_process(dt: float) -> void:
	if not game or game.modal:
		return
	if kind not in ["hero", "shadow"]:
		var nearby := global_position.distance_squared_to(game.hero.global_position) < 32 * 32
		visual.visible = nearby and (not dead or corpse_time > 0)
		if animator:
			animator.active = nearby
		if not nearby and not dead:
			return
	attack_cooldown = maxf(0.0, attack_cooldown - dt)
	attack_time = maxf(0.0, attack_time - dt)
	invulnerable = maxf(0.0, invulnerable - dt)
	if dead:
		if kind == "shadow":
			respawn_time -= dt
			if respawn_time <= 0:
				dead = false
				hp = max_hp
				global_position = game.hero.global_position + game.shadow_slot(self)
				visual.visible = true
		else:
			corpse_time -= dt
			if corpse_time <= 0:
				visual.visible = false
		return
	damaged_time = maxf(0.0, damaged_time - dt)
	var locked_on: bool = game.locked == self
	health_bar.visible = kind not in ["hero", "shadow"] and (locked_on or (damaged_time > 0 and hp < max_hp)) and global_position.distance_to(game.hero.global_position) < 16
	health_bar_material.set_shader_parameter("ratio", hp / max_hp)
	health_bar_material.set_shader_parameter("fill_color", Color("ff7a2e") if boss else Color("d8405f"))
	if warning.visible:
		var total := windup_time()
		(warning.material_override as ShaderMaterial).set_shader_parameter("progress", clampf(1.0 - windup / total, 0.0, 1.0))
	if kind == "hero":
		move_hero(dt)
	else:
		move_ai(dt)
	var on_ground := is_on_floor()
	if not on_ground:
		velocity.y -= 26 * dt
		if kind == "hero" and not is_in_air:
			is_in_air = true
			if velocity.y < 0:
				play("Jump_Fall")
	else:
		if kind == "hero" and is_in_air:
			is_in_air = false
			if air_slam:
				air_slam = false
				land_falling_slam()
			else:
				play("Jump_Land", 1.8)
		if velocity.y <= 0:
			velocity.y = 0
	move_and_slide()
	if global_position.y < -5:
		global_position = spawn_position
	if attack_time <= 0 and windup <= 0:
		if kind == "hero" and is_in_air:
			if velocity.y < -1.0:
				play("Jump_Fall")
		else:
			play("Run" if Vector2(velocity.x, velocity.z).length() > 0.1 else "Idle", maxf(0.5, Vector2(velocity.x, velocity.z).length() / 4.2))

func land_falling_slam() -> void:
	game.burst(global_position, Color("b37dff"), 5.0)
	game.shake = 0.28
	game.audio("warden_slam")
	for foe in game.enemies.duplicate():
		if is_instance_valid(foe) and not foe.dead:
			var d := global_position.distance_to(foe.global_position)
			if d < 5.0:
				foe.hurt(damage * 2.2, self, true)
	game.slash_trail(global_position, visual.basis.z, Color("e0b8ff"), 4.0, true)

func move_hero(dt: float) -> void:
	var axis := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var direction := Vector3(axis.x, 0, axis.y).rotated(Vector3.UP, game.camera_yaw).normalized()
	dodge_time = maxf(0.0, dodge_time - dt)
	var pace := speed * (1.65 if game.is_sprinting else 1.0)
	if dodge_time > 0:
		pace = 13.0
		if direction.length() < 0.1:
			direction = visual.basis.z
	if attack_time > 0 and dodge_time <= 0 and not is_in_air:
		pace *= 0.25
	if air_slam:
		pace = 2.0
		velocity.y = -18.0
	velocity.x = direction.x * pace
	velocity.z = direction.z * pace
	if direction.length() > 0.1:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), 14 * dt)
	if is_instance_valid(game.locked) and not game.locked.dead:
		var aim: Vector3 = game.locked.global_position - global_position
		visual.rotation.y = atan2(aim.x, aim.z)

func move_ai(dt: float) -> void:
	var friendly := kind == "shadow"
	if leap_time > 0:
		leap_time = maxf(0, leap_time - dt)
		velocity.x = leap_direction.x * 12
		velocity.z = leap_direction.z * 12
		visual.position.y = sin(leap_time / 0.5 * PI) * 0.9
		if not leap_hit and is_instance_valid(target) and global_position.distance_to(target.global_position) < 2.0:
			leap_hit = true
			target.hurt(damage * 1.3, self)
		if leap_time <= 0:
			visual.position.y = 0
			velocity = Vector3.ZERO
		return
	if friendly:
		cleave_cooldown -= dt
		if cleave_cooldown <= 0 and game.nearest_enemy(global_position, 3.5):
			cleave_cooldown = 10.0
			play("Attack", 1.4)
			game.burst(global_position, Color("b37dff"), 3.5)
			for foe in game.enemies:
				if is_instance_valid(foe) and not foe.dead and global_position.distance_to(foe.global_position) < 3.5:
					foe.hurt(damage * 2, self)
	if friendly:
		# Smart shadow targeting: check manual focus, or distribute across alive enemies
		if not is_instance_valid(target) or target.dead or game.command == "Follow":
			if game.command == "Follow":
				target = null
			elif game.command == "Guard":
				target = game.nearest_enemy(global_position, 4.0)
			else:
				# Spread out: pick enemies not heavily targeted by other shadows
				var candidate: Node3D = null
				var best_score: float = -9999.0
				for foe in game.enemies:
					if is_instance_valid(foe) and not foe.dead:
						var d: float = global_position.distance_to(foe.global_position)
						if d < 14.0:
							var shadow_focus: int = 0
							for other in game.shadows:
								if other != self and is_instance_valid(other) and other.target == foe:
									shadow_focus += 1
							var score: float = -d - shadow_focus * 8.0
							if score > best_score:
								best_score = score
								candidate = foe
				target = candidate
		if game.command == "Guard" and global_position.distance_to(game.hero.global_position) > 4.5:
			target = null
	else:
		# Hollow Magus enemy unique AI (teleport, shields, rune)
		if kind == "magus":
			rune_cooldown = maxf(0.0, rune_cooldown - dt)
			shield_cooldown = maxf(0.0, shield_cooldown - dt)
			teleport_cooldown = maxf(0.0, teleport_cooldown - dt)
			# Teleport away if hero is closer than 3.5m
			if teleport_cooldown <= 0 and global_position.distance_to(game.hero.global_position) < 3.5:
				teleport_cooldown = 5.0
				var escape_dir: Vector3 = (global_position - game.hero.global_position).normalized()
				var dest: Vector3 = global_position + escape_dir * 7.0 + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
				game.smoke_burst(global_position, Color("6a29b0"), 2.0)
				global_position = dest
				game.smoke_burst(global_position, Color("6a29b0"), 2.0)
			# Cast shield on nearby allies every 8s
			if shield_cooldown <= 0:
				shield_cooldown = 8.0
				for ally_demon in game.enemies:
					if is_instance_valid(ally_demon) and ally_demon != self and not ally_demon.dead:
						if global_position.distance_to(ally_demon.global_position) < 6.0:
							ally_demon.invulnerable = maxf(ally_demon.invulnerable, 3.0)
							game.burst(ally_demon.global_position, Color("5b1896"), 2.0)
			# Drop explosive rune at hero position every 6s
			if rune_cooldown <= 0 and global_position.distance_to(game.hero.global_position) < 14.0:
				rune_cooldown = 6.0
				spawn_magus_rune(game.hero.global_position)
		target = game.hero
		for ally in game.shadows:
			if is_instance_valid(ally) and not ally.dead and global_position.distance_to(ally.global_position) < global_position.distance_to(target.global_position):
				target = ally
	if not is_instance_valid(target) or target.dead:
		if friendly:
			follow_point(game.hero.global_position + game.shadow_slot(self), dt, 0.6)
		return
	var distance := global_position.distance_to(target.global_position)
	if not friendly and distance > (18 if boss else 11):
		velocity.x = 0
		velocity.z = 0
		return
	var aim := target.global_position - global_position
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(aim.x, aim.z), 8 * dt)
	if windup > 0:
		windup -= dt
		velocity.x = 0
		velocity.z = 0
		if windup <= 0:
			warning.visible = false
			resolve_attack()
		return
	if kind == "vharok" and hp < max_hp * 0.5 and phase == 1:
		phase = 2
		game.toast("VHAROK  /  THE CHAPEL IGNITES")
		game.audio("vharok_phase")
		for i in range(3):
			game.spawn_enemy("imp", global_position + Vector3(i * 2 - 2, 0, 4))
		game.ignite_edges()
	var reach := 8.0 if ranged else (3.0 if boss else 6.0 if kind == "hound" else 1.65)
	if ranged and not friendly and distance < 4.5:
		var away := (global_position - target.global_position)
		away.y = 0
		away = away.normalized()
		velocity.x = away.x * speed
		velocity.z = away.z * speed
		return
	if distance > reach:
		follow_point(target.global_position, dt, reach)
	elif attack_cooldown <= 0:
		pending_attack = (pending_attack + 1) % (3 if boss else 1)
		windup = windup_time()
		warning.visible = true
		attack_cooldown = (3.4 if boss else 1.9) / (1.0 if phase == 1 else 1.25)
		play("Attack", 0.7)
	else:
		velocity.x = 0
		velocity.z = 0

func windup_time() -> float:
	if boss:
		return 1.5 if phase == 1 else 1.3
	return 0.8

func spawn_magus_rune(at: Vector3) -> void:
	var rune := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3.5, 3.5)
	quad.orientation = PlaneMesh.FACE_Y
	rune.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("c026d3")
	mat.emission_enabled = true
	mat.emission = Color("9333ea")
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rune.material_override = mat
	rune.position = at + Vector3(0, 0.08, 0)
	game.world.add_child(rune)
	var t := game.get_tree().create_timer(1.0)
	t.timeout.connect(func():
		if is_instance_valid(rune):
			game.burst(at, Color("9333ea"), 3.5)
			if is_instance_valid(game.hero) and not game.hero.dead and game.hero.global_position.distance_to(at) < 2.5:
				game.hero.hurt(damage * 1.5, self)
			rune.queue_free()
	)

func follow_point(point: Vector3, _dt: float, stop: float) -> void:
	var offset := point - global_position
	if offset.length() <= stop:
		velocity.x = 0
		velocity.z = 0
		return
	agent.target_position = point
	var step := point
	if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) > 0 and not agent.is_navigation_finished():
		step = agent.get_next_path_position()
	var direction := (step - global_position).normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

func resolve_attack() -> void:
	attack_time = 0.7
	play("Attack", 1.2)
	if not is_instance_valid(target):
		return
	if kind in ["imp", "ghoul", "hound", "archer", "magus"]:
		game.audio(kind)
	elif kind == "warden":
		game.audio("warden_slam")
	if kind == "hound":
		leap_direction = (target.global_position - global_position) * Vector3(1, 0, 1)
		leap_direction = leap_direction.normalized()
		leap_time = 0.5
		leap_hit = false
		return
	var reach := 2.1
	if boss:
		reach = 4.2
		if pending_attack == 1:
			var direction := (target.global_position - global_position).normalized()
			global_position += direction * minf(4.0, global_position.distance_to(target.global_position) - 1.0)
		if pending_attack == 2:
			game.burst(global_position, Color("ef6e38"), 3.5)
	if ranged:
		game.projectile(self, target)
	elif global_position.distance_to(target.global_position) < reach:
		target.hurt(damage, self)
	if kind == "vharok" and phase == 2:
		game.burst(global_position, Color("e74926"), 4.0)
		if global_position.distance_to(game.hero.global_position) < 4.0:
			game.hero.hurt(damage * 0.25, self)

func strike(multiplier: float, reach := 2.8, omnidirectional := false, clip := "Attack") -> void:
	if dead:
		return
	play_action(clip, 0.65 if clip == "Heavy" else 0.8 if clip == "Rend" else 0.15 if clip == "Flurry" else 0.45)
	if kind == "hero":
		var facing: Vector3 = visual.basis.z
		game.slash_trail(global_position, facing, game.weapon_color(), reach * 0.8, clip in ["Rend", "Heavy"] or omnidirectional)
		if clip == "Step":
			game.smoke_burst(global_position, Color("7a3cf0"), 1.6)
		if clip == "Rend":
			game.slash_trail(global_position, facing.rotated(Vector3.UP, 0.9), Color("b387ff"), reach * 0.8, true)
	game.burst(global_position + visual.basis.z, Color("ae77ee"), reach * 0.45)
	for enemy in game.enemies.duplicate():
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var offset: Vector3 = enemy.global_position - global_position
		if offset.length() < reach and (omnidirectional or visual.basis.z.dot(offset.normalized()) > -0.1):
			var critical: bool = game.rng.randf() < game.crit_chance()
			var amount: float = damage * multiplier * (1.8 if critical else 1.0)
			enemy.hurt(amount, self, critical)
			game.fury = minf(100, game.fury + 5)
			if game.weapon == 1:
				hp = minf(max_hp, hp + amount * 0.1)
			if game.weapon == 2 and critical:
				game.bleed(enemy, amount * 0.2)
	game.audio("dagger_swing")

func hurt(amount: float, attacker: Node3D, critical := false) -> void:
	if dead or invulnerable > 0:
		return
	hp = maxf(0, hp - amount)
	damaged_time = 4.0
	game.damage_number(global_position + Vector3(0, 2, 0), int(amount), critical)
	game.hit_sparks(global_position + Vector3(0, 1.2, 0), critical)
	if attacker == game.hero and not has_meta("test_run") and not game.has_meta("test_run"):
		var heavy: bool = critical or amount > game.hero.damage * 1.4
		Engine.time_scale = 0.05 if heavy else 0.15
		get_tree().create_timer(0.07 if heavy else 0.04, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
		if heavy:
			game.shake = maxf(game.shake, 0.22 if critical else 0.14)
	if kind == "hero":
		game.shake = 0.12
	if hp <= 0:
		dead = true
		velocity = Vector3.ZERO
		play("Death")
		health_bar.visible = false
		warning.visible = false
		badge.text = title + ("  [G] Bind" if kind not in ["hero", "shadow", "vharok"] else "")
		if kind == "shadow":
			respawn_time = 20
		elif kind == "hero":
			game.defeat()
		else:
			corpse_time = 6
			game.enemy_killed(self, attacker)
