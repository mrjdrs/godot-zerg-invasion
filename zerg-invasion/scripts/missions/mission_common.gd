extends Node2D

const MapKitLib := preload("res://scripts/world/map_kit.gd")
const LOOT_SCRIPT := preload("res://scripts/world/loot_crate.gd")
const EXTRACT_SCRIPT := preload("res://scripts/world/extract_zone.gd")
const PICKUP_SCRIPT := preload("res://scripts/world/weapon_pickup.gd")
const INTERACT_SCRIPT := preload("res://scripts/world/interact_zone.gd")
const HUD_SCRIPT := preload("res://scripts/ui/mission_hud.gd")
const DIALOGUE_SCRIPT := preload("res://scripts/ui/dialogue.gd")

var player: Node
var hud: CanvasLayer
var dialogue: CanvasLayer
var _ended := false


func setup_world(half: Vector2, dark: Color, ground_tex: Texture2D = null) -> void:
	MapKitLib.add_ground(self, half * 2.0, ground_tex)
	MapKitLib.add_bounds(self, half)
	MapKitLib.add_modulate(self, dark)


func spawn_player(pos: Vector2) -> void:
	player = MapKitLib.add_player(self, pos)
	hud = HUD_SCRIPT.new()
	add_child(hud)
	dialogue = DIALOGUE_SCRIPT.new()
	add_child(dialogue)
	player.health_changed.connect(hud.set_health)
	player.ammo_changed.connect(hud.set_ammo)
	hud.set_health(player.health, player.max_health)
	hud.set_ammo(GameState.ammo)
	player.died.connect(_on_player_died)
	hud.result_continue.connect(_on_result_continue)
	RunSession.loot_changed.connect(func(count: int, value: int, carry: int) -> void:
		hud.set_loot(count, RunSession.quota, value, carry)
	)


func add_crate(pos: Vector2, value: int, text: String) -> Area2D:
	var crate: Area2D = LOOT_SCRIPT.new()
	crate.loot_value = value
	crate.label_text = text
	add_child(crate)
	crate.global_position = pos
	return crate


func play_lines(lines: Variant) -> void:
	var typed: Array[String] = []
	if lines is Array:
		for line in lines:
			typed.append(str(line))
	elif str(lines) != "":
		typed.append(str(lines))
	if typed.is_empty():
		return
	dialogue.play(typed)


func add_extract(pos: Vector2) -> Area2D:
	var zone: Area2D = EXTRACT_SCRIPT.new()
	add_child(zone)
	zone.global_position = pos
	MapKitLib.add_lamp(self, pos, 1.4, 3.6)
	zone.extracted.connect(_on_extracted)
	return zone


func add_pickup(pos: Vector2) -> Area2D:
	var pickup: Area2D = PICKUP_SCRIPT.new()
	add_child(pickup)
	pickup.global_position = pos
	return pickup


func add_npc(pos: Vector2, prompt: String, tex: Texture2D = null) -> Area2D:
	var npc: Area2D = INTERACT_SCRIPT.new()
	npc.prompt = prompt
	add_child(npc)
	npc.global_position = pos
	var sprite := Sprite2D.new()
	sprite.texture = tex if tex != null else preload("res://assets/generated/npc_ally.png")
	sprite.scale = Vector2(0.12, 0.12)
	npc.add_child(sprite)
	return npc


func go_hub() -> void:
	get_tree().change_scene_to_file("res://scenes/hub/barracks.tscn")


func _on_player_died() -> void:
	if _ended:
		return
	_ended = true
	if dialogue and dialogue.has_method("close"):
		dialogue.close()
	if RunSession.active:
		RunSession.fail_downed()
	hud.show_result("搜寻失败，物资丢失\n按 E 回营")


func _on_extracted() -> void:
	if _ended:
		return
	_ended = true
	if dialogue and dialogue.has_method("close"):
		dialogue.close()
	RunSession.succeed()
	hud.show_result("撤离成功\n按 E 回营")


func _on_result_continue() -> void:
	go_hub()
