extends RefCounted

const TILE := 4.0
var game: Node3D
var cells := {}
var rooms: Array[Dictionary] = []
var batches := {}
var cache := {}
var stone: Material
var mirror := 1

func rect(x: int, z: int, width: int, depth: int) -> void:
	for ix in range(x, x + width):
		for iz in range(z, z + depth):
			cells[Vector2i(ix * mirror, iz)] = true

func point(x: float, z: float) -> Vector3:
	return Vector3(x * TILE * mirror, 0, z * TILE)

func room(title: String, x: int, z: int, width: int, depth: int, foes: int) -> void:
	rect(x, z, width, depth)
	rooms.append({"title":title, "center":point(x + (width - 1) * 0.5, z + (depth - 1) * 0.5), "foes":foes, "width":width, "depth":depth})

func collision(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	game.world.add_child(body)

func piece(id: String, at: Vector3, rotation_y := 0.0) -> void:
	if not cache.has(id):
		cache[id] = load(game.KIT + id + ".gltf").instantiate()
	var model: Node3D = cache[id]
	var placement := Transform3D(Basis(Vector3.UP, rotation_y), at)
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var chunk := Vector3(floorf(at.x / 32.0) * 32.0, 0, floorf(at.z / 32.0) * 32.0)
		var key := str(child.mesh.get_instance_id()) + str(chunk)
		if not batches.has(key):
			batches[key] = {"mesh":child.mesh, "poses":[], "origin":chunk}
		var local: Transform3D = child.transform
		var parent: Node = child.get_parent()
		while parent != model:
			local = parent.transform * local
			parent = parent.get_parent()
		var pose := placement * local
		pose.origin -= chunk
		batches[key].poses.append(pose)

func flush() -> void:
	for data in batches.values():
		var instance := MultiMeshInstance3D.new()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = data.mesh
		multi.instance_count = data.poses.size()
		for index in range(data.poses.size()):
			multi.set_instance_transform(index, data.poses[index])
		instance.position = data.origin
		instance.visibility_range_end = 65.0
		instance.multimesh = multi
		instance.material_override = stone
		game.world.add_child(instance)
	for model in cache.values():
		model.free()

func build(owner_game: Node3D) -> void:
	game = owner_game
	stone = game.castle_material()
	mirror = 1 if game.stage == 1 else -1
	room("Gatehouse" if game.stage == 1 else "Chapel Narthex", -2, -2, 5, 7, 0)
	rect(-1, -8, 3, 6)
	room("The Lower Halls" if game.stage == 1 else "Processional Nave", -3, -14, 7, 6, 5)
	rect(4, -12, 5, 3)
	room("Ashen Barracks" if game.stage == 1 else "Choir of Cinders", 9, -15, 6, 8, 5)
	rect(11, -22, 3, 7)
	room("The Furnace" if game.stage == 1 else "Reliquary of Flame", 8, -29, 8, 7, 6)
	rect(0, -27, 8, 3)
	room("Ossuary" if game.stage == 1 else "Martyrs' Transept", -7, -30, 7, 8, 5)
	rect(-5, -38, 3, 8)
	room("Soul Sanctuary", -7, -44, 7, 6, 0)
	rect(0, -43, 7, 3)
	room("Warden's Antechamber" if game.stage == 1 else "Burning Vestry", 7, -46, 6, 8, 5)
	rect(9, -54, 3, 8)
	room("Great Hall" if game.stage == 1 else "Ember Throne", 5, -101, 12, 12, 0)
	# Branch rooms have a single doorway and do not shorten the critical route.
	rect(-9, -12, 6, 2)
	room("Forgotten Treasury", -13, -14, 4, 5, 2)
	rect(16, -26, 4, 2)
	room("Sealed Armoury", 20, -28, 4, 5, 2)
	room("Gaoler's Court" if game.stage == 1 else "Hall of Confessors", 7, -61, 7, 7, 5)
	rect(-1, -59, 8, 3)
	room("Sunken Archive" if game.stage == 1 else "Cinder Library", -9, -63, 8, 10, 5)
	rect(-7, -70, 3, 7)
	room("Charnel Gallery" if game.stage == 1 else "Choir Ambulatory", -10, -77, 8, 7, 5)
	rect(-2, -75, 10, 3)
	room("Last Watch" if game.stage == 1 else "Sanctum of Embers", 8, -80, 7, 10, 5)
	rect(10, -89, 3, 9)
	game.set_meta("floor_cells", cells)
	game.set_meta("floor_rooms", rooms)
	game.set_meta("floor_mirror", mirror)
	for cell in cells:
		var at := Vector3(cell.x * TILE, 0, cell.y * TILE)
		piece("floor_tile_large", at - Vector3(0, 0.05, 0))
		collision(at - Vector3(0, 0.22, 0), Vector3(4, 0.44, 4))
		for edge in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
			if cells.has(cell + edge):
				continue
			var wall_at := at + Vector3(edge.x * 1.95, 0, edge.y * 1.95)
			var facing := PI / 2 if edge.x != 0 else 0.0
			piece("wall_pillar" if (cell.x + cell.y) % 5 == 0 else "wall_cracked", wall_at, facing)
			collision(wall_at + Vector3(0, 2, 0), Vector3(0.75, 4, 4) if edge.x != 0 else Vector3(4, 4, 0.75))
	flush()
	for index in range(rooms.size()):
		var data: Dictionary = rooms[index]
		var center: Vector3 = data.center
		for sign_x in [-1, 1]:
			for sign_z in [-1, 1]:
				var corner := center + Vector3(sign_x * (data.width * 2.0 - 4.0), 0, sign_z * (data.depth * 2.0 - 4.0))
				game.kit("column", corner, 2.8)
				game.light_at(corner + Vector3(0, 2.2, 0), Color("ff8f42") if game.stage == 1 else Color("ff5c20"), 5.0)
		game.brazier(center + Vector3(data.width * 2.0 - 5.0, 0, -(data.depth * 2.0 - 5.0)))
		if game.stage == 2:
			game.particles(center + Vector3(0, 0.15, 0), Color("ff5a1a"), Vector3(data.width * 1.6, 0, data.depth * 1.6), Vector3(0, 0.9, 0), 18)
		game.light_shaft(center + Vector3(2, 0, 0), 1.3, Color("8a6bff") if game.stage == 1 else Color("ff8a4a"))
		if index in [1, 3, 6]:
			for side in [-1, 1]:
				game.kit("column", center + Vector3(side * 5.5, 0, 6), 3.2)
		decorate_room(index, center, data)
		if data.foes > 0:
			for i in range(data.foes):
				var kind: String
				if game.stage == 1:
					# Magus appears in room 2 (Ashen Barracks), room 6 (Warden's Antechamber) and room 7 (Great Hall)
					if index in [2, 6, 7] and i == 0:
						kind = "magus"
					else:
						kind = ["imp", "imp", "ghoul", "imp", "ghoul"][i % 5]
				else:
					# Stage 2: more magi supporting other foes
					if (index % 2 == 1 and i == 0) or (index == 6 and i == 1):
						kind = "magus"
					else:
						kind = ["hound", "imp", "archer", "ghoul", "archer", "imp"][i % 6]
				game.spawn_enemy(kind, center + Vector3((i % 3 - 1) * 3, 0.1, (i / 3) * 3))
		if index in [2, 3, 4]:
			for i in range(3):
				game.kit("bed_decorated" if game.stage == 1 and index == 2 else "barrel_large", center + Vector3(data.width * 1.5, 0, i * 3 - 3), 1.0, PI / 2)
		if game.stage == 2 and index in [1, 3, 7]:
			balcony(center, data.width)
			game.particles(center + Vector3(0, 0.3, 0), Color("ff702d"), Vector3(data.width, 0, 4), Vector3(0, 0.8, 0), 24)
	game.chest_positions.assign([rooms[8].center, rooms[9].center, rooms[4].center + Vector3(-8, 0, 5)])
	for at in game.chest_positions:
		game.kit("chest", at)
		game.light_at(at + Vector3.UP * 1.6, Color("d8ad60"), 1.0)
	game.merchant_position = rooms[5].center
	game.kit("altar", game.merchant_position, 1.6)
	game.light_at(game.merchant_position + Vector3.UP * 2.6, Color("b77dff"), 4.5)
	var merchant := Label3D.new()
	merchant.text = "SOUL MERCHANT  /  [E]\nCheckpoint & Supplies"
	merchant.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	merchant.position = game.merchant_position + Vector3.UP * 3
	merchant.font_size = 28
	game.world.add_child(merchant)
	var arena: Vector3 = rooms[7].center
	game.spawn_enemy("warden" if game.stage == 1 else "vharok", arena + Vector3(0, 0.1, -4))
	game.exit_position = arena + Vector3(0, 0, -15)
	game.kit("stairs", game.exit_position, 1.0)
	game.set_meta("arena_center", arena)
	game.bake_navigation()

func balcony(center: Vector3, width: int) -> void:
	for side in [-1, 1]:
		var at := center + Vector3(side * (width * 2.0 - 2), 3.5, 0)
		game.block(at, Vector3(3, 0.5, 14), Color("1a1619"))
		for z in [-6, -2, 2, 6]:
			var rail: Node3D = game.kit("barrier", at + Vector3(-side * 1.35, 0.25, z), 1.0, PI / 2)
			if rail:
				for mesh in rail.find_children("*", "GeometryInstance3D", true, false):
					mesh.material_override = game.obsidian_material()
		var stairs: Node3D = game.kit("stairs", at + Vector3(0, -3.5, 6), 0.7)
		stairs.scale.z *= 2
		var ramp := StaticBody3D.new()
		ramp.position = at + Vector3(0, -1.85, 8.8)
		ramp.rotation.x = atan(3.5 / 5.6)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.0, 0.2, 6.6)
		shape.shape = box
		ramp.add_child(shape)
		game.world.add_child(ramp)

func decorate_room(index: int, center: Vector3, data: Dictionary) -> void:
	var half_x: float = data.width * 2.0
	var half_z: float = data.depth * 2.0
	var banner_ids := ["banner_patternA_red", "banner_thin_red", "banner_patternB_red", "banner_triple_red"]
	for side in [-1, 1]:
		for step in range(int(data.depth) - 1):
			var z := -half_z + 4.0 + step * 4.0
			if (step + index) % 2 == 0:
				game.kit(banner_ids[(step + index) % 4], center + Vector3(side * (half_x - 0.35), 3.0, z), 0.9, -side * PI / 2)
			else:
				game.kit("torch_mounted", center + Vector3(side * (half_x - 0.5), 2.2, z), 1.0, -side * PI / 2)
	var hash_seed: int = index * 7 + int(game.stage)
	for i in range(4):
		var wall_side: float = -1.0 if (hash_seed + i) % 2 == 0 else 1.0
		var rx: float = wall_side * (half_x - 2.6)
		var rz: float = (((hash_seed + i * 5) % 5) - 2) * half_z * 0.35
		game.kit("rubble_large" if i % 2 == 0 else "rubble_half", center + Vector3(rx, 0, rz), 0.35, i * 1.3)
	for side in [-1, 1]:
		game.kit("pillar_decorated", center + Vector3(side * (half_x - 1.4), 0, half_z - 1.2), 1.4)
		game.kit("pillar_decorated", center + Vector3(side * (half_x - 1.4), 0, -half_z + 1.2), 1.4)
	if game.stage == 2:
		for row in range(2):
			for side in [-1, 1]:
				game.kit("table_long_broken", center + Vector3(side * (half_x - 3.2), 0, row * 6.0 - 3.0), 0.8, PI / 2)
		game.kit("candle_triple", center + Vector3(3.2, 0, -2.2), 0.8)
		game.kit("candle_triple", center + Vector3(-3.2, 0, 2.2), 0.8)
	else:
		game.kit("crates_stacked", center + Vector3(-half_x + 2.0, 0, -half_z + 2.0), 0.9)
		game.kit("barrel_small_stack", center + Vector3(half_x - 2.0, 0, half_z - 2.0), 0.9)
	var lintel: MeshInstance3D = game.block(center + Vector3(0, 4.6, half_z - 0.4), Vector3(half_x * 1.1, 0.6, 0.7), Color("120f14"), false)
	lintel.visibility_range_end = 40.0
