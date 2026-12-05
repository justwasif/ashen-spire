extends Node3D

const CLIPS = ["Idle", "Run", "Attack", "Death"]
var players: Array[AnimationPlayer] = []
var paused := false

func _ready() -> void:
	for actor in get_tree().get_nodes_in_group("gallery_actor"):
		var player := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player == null:
			push_error("AnimationPlayer missing: " + actor.name)
			continue
		var clip: String = actor.get_meta("clip")
		if not player.has_animation(clip):
			push_error("Missing animation: " + clip)
			continue
		var animation := player.get_animation(clip)
		animation.loop_mode = Animation.LOOP_LINEAR
		player.play(clip)
		players.append(player)
		print("GALLERY: ", actor.name, " playing ", clip, " duration=", animation.length, " tracks=", animation.get_track_count())

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			paused = not paused
			for player in players:
				player.speed_scale = 0.0 if paused else 1.0
		elif event.keycode == KEY_R:
			for player in players:
				player.seek(0.0, true)
		elif event.keycode == KEY_ESCAPE:
			get_tree().quit()
