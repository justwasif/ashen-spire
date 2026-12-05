extends RefCounted

static func load_enemy(kind: String) -> Node3D:
	assert(kind in ["imp", "ghoul", "archer", "hound", "warden", "vharok", "magus"])
	return load("res://assets/models/" + kind + ".glb").instantiate()
