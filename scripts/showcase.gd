extends Node3D

var page := 0
var actors: Node3D
var heading: Label
var paused := false

func _ready() -> void:
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("10101c")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("aaa0c7")
	settings.ambient_light_energy = .7
	environment.environment = settings
	add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, -25, 0)
	light.light_energy = 2
	add_child(light)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(3, 11, 22)
	camera.look_at(Vector3(0, 1, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 18
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(40, 30)
	ground.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("242131")
	ground.material_override = mat
	add_child(ground)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	heading = Label.new()
	heading.position = Vector2(28, 20)
	heading.add_theme_font_size_override("font_size", 24)
	canvas.add_child(heading)
	var help := Label.new()
	help.position = Vector2(28, 675)
	help.text = "TAB  demons / combat motions     SPACE  pause     R  restart     ESC  main menu"
	canvas.add_child(help)
	show_page(0)

func show_page(number: int) -> void:
	page = number
	if is_instance_valid(actors):
		remove_child(actors)
		actors.queue_free()
	actors = Node3D.new()
	add_child(actors)
	heading.text = "ASHEN SPIRE / DEMON BESTIARY" if page == 0 else "KAEL VOSS / COMBAT MOTION STUDIES"
	var entries := ["imp", "ghoul", "archer", "hound", "warden", "vharok"] if page == 0 else ["Attack", "Dodge", "Heavy", "Flurry", "Throw", "Rend", "Step", "Hit"]
	var columns := 3 if page == 0 else 4
	for i in range(entries.size()):
		var model: Node3D = load("res://assets/models/" + (entries[i] if page == 0 else "kaela") + ".glb").instantiate()
		actors.add_child(model)
		model.position = Vector3((i % columns - (columns - 1) * .5) * 5.2, 0, -3.5 if i < columns else 3.5)
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var clip: String = "Idle" if page == 0 else entries[i]
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		player.play(clip)
		player.speed_scale = 0 if paused else 1
		var label := Label3D.new()
		label.text = entries[i].to_upper()
		label.position = model.position + Vector3(0, .08, 1.7)
		label.rotation_degrees.x = -65
		label.font_size = 48
		label.pixel_size = .007
		label.modulate = Color("c0a0ed")
		actors.add_child(label)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_TAB: show_page(1 - page)
		KEY_ESCAPE: get_tree().change_scene_to_file("res://scenes/game.tscn")
		KEY_SPACE:
			paused = not paused
			for player in actors.find_children("*", "AnimationPlayer", true, false):
				player.speed_scale = 0 if paused else 1
		KEY_R:
			for player in actors.find_children("*", "AnimationPlayer", true, false):
				player.seek(0, true)
