extends Node

## Spawns short-lived AI VFX sprites from res://assets/generated/fx/.

const FX := {
	"muzzle_flash": "res://assets/generated/fx/muzzle_flash.png",
	"melee_slash": "res://assets/generated/fx/melee_slash.png",
	"hit_impact": "res://assets/generated/fx/hit_impact.png",
	"zerg_death": "res://assets/generated/fx/zerg_death.png",
}

## Keep VFX well below character size so flashes never cover the body.
const DEFAULT_SCALE := 0.035


func spawn(id: String, at: Vector2, rot: float = 0.0, scale := DEFAULT_SCALE, lifetime := 0.14) -> void:
	if not FX.has(id):
		return
	var path: String = FX[id]
	if not ResourceLoader.exists(path):
		push_warning("CombatFx missing asset for id=%s" % id)
		return
	var parent := get_tree().current_scene
	if parent == null:
		parent = self
	var sprite := Sprite2D.new()
	sprite.texture = load(path) as Texture2D
	sprite.centered = true
	sprite.scale = Vector2(scale, scale)
	sprite.rotation = rot
	sprite.z_index = 8
	sprite.z_as_relative = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.global_position = at
	parent.add_child(sprite)
	var tw := sprite.create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(sprite.queue_free)
