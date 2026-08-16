extends Node

## Plays AI-authored combat SFX from res://assets/sfx/ (no runtime synthesis).

const SFX := {
	"gunshot": "res://assets/sfx/gunshot.wav",
	"rifle": "res://assets/sfx/rifle.wav",
	"melee_swing": "res://assets/sfx/melee_swing.wav",
	"hit": "res://assets/sfx/hit.wav",
	"zerg_death": "res://assets/sfx/zerg_death.wav",
	"zerg_attack": "res://assets/sfx/zerg_attack.wav",
	"player_hurt": "res://assets/sfx/player_hurt.wav",
}

var _streams: Dictionary = {}


func play(id: String, at: Vector2 = Vector2.INF, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	var stream := _stream(id)
	if stream == null:
		push_warning("CombatSfx missing asset for id=%s" % id)
		return
	if at == Vector2.INF:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.pitch_scale = pitch_scale
		p.volume_db = volume_db
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
	else:
		var p2 := AudioStreamPlayer2D.new()
		p2.stream = stream
		p2.pitch_scale = pitch_scale
		p2.volume_db = volume_db
		p2.max_distance = 900.0
		add_child(p2)
		p2.global_position = at
		p2.finished.connect(p2.queue_free)
		p2.play()


func _stream(id: String) -> AudioStream:
	if _streams.has(id):
		return _streams[id] as AudioStream
	if not SFX.has(id):
		return null
	var path: String = SFX[id]
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream == null:
		return null
	_streams[id] = stream
	return stream
