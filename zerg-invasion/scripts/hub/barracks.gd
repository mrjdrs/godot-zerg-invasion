extends Node2D

const MapKitLib := preload("res://scripts/world/map_kit.gd")
const INTERACT_SCRIPT := preload("res://scripts/world/interact_zone.gd")
const DIALOGUE_SCRIPT := preload("res://scripts/ui/dialogue.gd")

const TEX_SERGEANT := preload("res://assets/generated/npc_sergeant.png")
const TEX_CAPTAIN := preload("res://assets/generated/npc_captain.png")
const TEX_QUARTER := preload("res://assets/generated/npc_quartermaster.png")
const TEX_VETERAN := preload("res://assets/generated/npc_veteran.png")
const TEX_TENT := preload("res://assets/generated/prop_tent.png")
const TEX_GATE := preload("res://assets/generated/prop_gate.png")
const TEX_POST := preload("res://assets/generated/prop_train_post.png")
const TEX_BED := preload("res://assets/generated/prop_bed.png")
const TEX_BOARD := preload("res://assets/generated/prop_board.png")

var _status: Label
var _toast: Label
var _dialogue: CanvasLayer
var _awaiting_debrief := false
var _busy := false
var _player: Node


func _ready() -> void:
	var half := Vector2(640, 520)
	MapKitLib.add_ground(self, half * 2.0, MapKitLib.GROUND_CAMP)
	MapKitLib.add_bounds(self, half)
	MapKitLib.add_modulate(self, Color(1.0, 1.0, 1.0))

	var deco_spots: Array[Vector2] = [
		Vector2(-440, -280), Vector2(-160, -280),
		Vector2(-450, 60), Vector2(-200, 250),
		Vector2(0, -340), Vector2(240, -340),
		Vector2(460, -40), Vector2(460, 150),
		Vector2(160, 340), Vector2(400, 340),
	]
	for p in deco_spots:
		MapKitLib.add_deco(self, p, MapKitLib.SANDBAG_TEX, 0.065)

	MapKitLib.add_blocker(self, Vector2(-40, 100), MapKitLib.SANDBAG_TEX, 0.07, Vector2(48, 28))
	MapKitLib.add_blocker(self, Vector2(120, -20), MapKitLib.WALL_TEX, 0.14, Vector2(90, 40))
	MapKitLib.add_blocker(self, Vector2(-160, 280), MapKitLib.SANDBAG_TEX, 0.07, Vector2(48, 28))

	MapKitLib.add_lamp(self, Vector2(-180, -100), 0.35, 3.2)
	MapKitLib.add_lamp(self, Vector2(160, 80), 0.3, 3.0)
	MapKitLib.add_lamp(self, Vector2(0, 200), 0.4, 3.4)
	MapKitLib.add_lamp(self, Vector2(80, -200), 0.28, 2.6)

	MapKitLib.add_sprite(self, TEX_TENT, Vector2(-400, 200), 0.12)
	MapKitLib.add_sprite(self, TEX_GATE, Vector2(0, 380), 0.14)
	MapKitLib.add_sprite(self, TEX_BED, Vector2(280, 260), 0.14)
	MapKitLib.add_sprite(self, TEX_BOARD, Vector2(-380, 300), 0.5)
	MapKitLib.add_sprite(self, TEX_POST, Vector2(280, 0), 0.12)
	MapKitLib.add_sprite(self, TEX_POST, Vector2(340, 20), 0.12)
	MapKitLib.add_sprite(self, TEX_POST, Vector2(390, 0), 0.12)

	_add_hotspot(Vector2(-300, -180), "班长 · 按 E", TEX_SERGEANT, _talk_sergeant)
	_add_hotspot(Vector2(-320, 160), "队长 · 按 E", TEX_CAPTAIN, _talk_captain)
	_add_hotspot(Vector2(100, -240), "军需官 · 按 E", TEX_QUARTER, _talk_quartermaster)
	_add_hotspot(Vector2(320, 40), "老兵 · 按 E", TEX_VETERAN, _talk_veteran)
	_add_hotspot(Vector2(280, 0), "炼体：体能 · 按 E", null, func() -> void: _set_toast(GameState.train("hp")))
	_add_hotspot(Vector2(340, 20), "炼体：负重 · 按 E", null, func() -> void: _set_toast(GameState.train("carry")))
	_add_hotspot(Vector2(390, 0), "炼体：敏捷 · 按 E", null, func() -> void: _set_toast(GameState.train("speed")))
	_add_hotspot(Vector2(280, 260), "休息 · 按 E", null, func() -> void: _set_toast(GameState.rest()))
	_add_hotspot(Vector2(0, 380), "营门出动 · 按 E", null, _deploy)
	_add_hotspot(Vector2(-380, 300), "新开档 · 按 E", null, _reset_campaign)

	_player = MapKitLib.add_player(self, Vector2(0, 40), true)
	_build_hud()
	_dialogue = DIALOGUE_SCRIPT.new()
	add_child(_dialogue)
	_dialogue.finished.connect(_on_dialogue_finished)
	_refresh()
	GameState.state_changed.connect(_refresh)
	if GameState.pending_debrief:
		_start_debrief()
	else:
		_set_toast("营地发电机还在转。今日军令听班长的。WASD 移动，E 交互。")


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	var panel := ColorRect.new()
	panel.color = Color(0.05, 0.07, 0.05, 0.72)
	panel.position = Vector2(16, 12)
	panel.size = Vector2(460, 96)
	layer.add_child(panel)

	var title := Label.new()
	title.text = "抗虫联盟 · 九区营地"
	title.position = Vector2(28, 16)
	title.add_theme_font_size_override("font_size", 18)
	layer.add_child(title)

	_status = Label.new()
	_status.position = Vector2(28, 40)
	_status.size = Vector2(440, 64)
	_status.add_theme_font_size_override("font_size", 12)
	layer.add_child(_status)

	_toast = Label.new()
	_toast.position = Vector2(16, 640)
	_toast.size = Vector2(900, 50)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_theme_font_size_override("font_size", 14)
	layer.add_child(_toast)


func _add_hotspot(pos: Vector2, prompt: String, tex: Texture2D, callback: Callable) -> void:
	var zone: Area2D = INTERACT_SCRIPT.new()
	zone.prompt = prompt
	zone.position = pos
	add_child(zone)
	if tex != null:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.scale = Vector2(0.12, 0.12)
		zone.add_child(sprite)
	var name_label := Label.new()
	name_label.text = prompt.replace(" · 按 E", "")
	name_label.position = Vector2(-28, -52)
	name_label.add_theme_font_size_override("font_size", 12)
	zone.add_child(name_label)
	zone.interacted.connect(func() -> void:
		if _busy:
			return
		callback.call()
	)


func _refresh() -> void:
	var id_name := {"civilian": "平民", "logistics": "后勤保障员", "fireteam": "火力组新兵"}
	var trial := "已解锁" if GameState.is_trial_unlocked() else "未解锁"
	if GameState.trial_completed:
		trial = "已完成"
	_status.text = "身份 %s · 第%d周 第%d日 · 信用%d  5.56×%d发  医药%d\n生命%d 移速%.0f 负重%d · 炼体 体%d/5 负%d/5 敏%d/5\n撤离%d 物资%d 击倒%d · 表现%d · 试炼%s\n今日军令：%s" % [
		id_name.get(GameState.identity, GameState.identity),
		GameState.week,
		GameState.day_in_week,
		GameState.credits,
		GameState.ammo,
		GameState.medkits,
		GameState.get_max_health(),
		GameState.get_speed(),
		GameState.get_carry(),
		GameState.train_hp,
		GameState.train_carry,
		GameState.train_speed,
		GameState.extracts_success,
		GameState.total_loot_value,
		GameState.downs,
		GameState.get_performance(),
		trial,
		GameState.get_order_label(),
	]


func _set_toast(text: String) -> void:
	_toast.text = text
	_refresh()


func _talk_sergeant() -> void:
	if GameState.pending_debrief:
		_start_debrief()
		return
	if GameState.assigned_mission == "trial":
		_play(["班长：队长点你了。这不是我能改的令。", "去军需领步枪，然后从营门出动。"])
		return
	if GameState.assigned_mission != "":
		var brief := GameState.get_briefing()
		if GameState.kit_issued:
			_play(["班长：令还在。物资请领过了，去营门集合。", str(brief.get("objective", ""))])
		else:
			_play(["班长：先去军需请领定额，再出动。没有请领条，门岗不放人。"])
		return
	var assigned := GameState.assign_daily_order()
	_play(assigned.get("hub_lines", ["班长：今日有令。"]))


func _talk_captain() -> void:
	if GameState.pending_debrief:
		_play(["队长：先向班长复命。编制的事回来再说。"])
		return
	if GameState.trial_completed:
		_play(["队长：火力组的编制已经批下来了。", "前线 332 小队失联。别高兴太早——下一票可能就是你们去找人。"])
		return
	if GameState.assigned_mission == "trial":
		_play(["队长：令已经下了。去军需领步枪，然后从营门出动。"])
		return
	if GameState.assigned_mission != "":
		_play(["队长：班长的令还没销。先把今天的活干完。"])
		return
	if GameState.is_trial_unlocked():
		var brief := GameState.assign_trial_order()
		_play(brief.get("hub_lines", ["队长：今晚紧急任务。"]))
		return
	_play(["队长：九区缺人。你现在是后勤。日常听班长的。", "弹药医药由军需按令发放，信用是周薪，买不了子弹。", "表现出色，我再考虑火力组的事。"])


func _talk_quartermaster() -> void:
	var msg := GameState.issue_kit()
	if GameState.assigned_mission == "" and not GameState.pending_debrief:
		_play(["军需官：没有班长或队长的令，我不能发弹药。", "信用是你的周薪，买不了子弹，也买不了药。"])
		return
	_play(["军需官：%s" % msg, "用剩的带回，下次按定额补。别想着花钱加领。"])


func _talk_veteran() -> void:
	_play(["老兵：身体垮了，枪也救不了你。", "体能、负重、敏捷，一次只炼一样。有令的日子别偷懒去炼。", "训练桩就在右边，床铺可以休息。"])


func _deploy() -> void:
	if not GameState.can_sortie():
		_set_toast("没有出动许可。先听班长或队长的令，再去军需请领。")
		return
	match GameState.assigned_mission:
		"silo":
			get_tree().change_scene_to_file("res://scenes/missions/silo.tscn")
		"ruins":
			get_tree().change_scene_to_file("res://scenes/missions/ruins.tscn")
		"trial":
			get_tree().change_scene_to_file("res://scenes/story/fireteam_trial.tscn")
		_:
			_set_toast("军令无法识别。")


func _reset_campaign() -> void:
	_busy = true
	_awaiting_debrief = false
	if _dialogue.finished.is_connected(_on_dialogue_finished):
		_dialogue.finished.disconnect(_on_dialogue_finished)
	_dialogue.finished.connect(_on_reset_finished, CONNECT_ONE_SHOT)
	_dialogue.play(["告示：新开档将清除当前进度。", "已清除。返回序章。"])


func _on_reset_finished() -> void:
	GameState.reset_campaign()
	get_tree().change_scene_to_file("res://scenes/boot/boot.tscn")


func _start_debrief() -> void:
	_awaiting_debrief = true
	_play(GameState.get_debrief_lines())


func _play(lines: Variant) -> void:
	_busy = true
	var typed: Array[String] = []
	if lines is Array:
		for line in lines:
			typed.append(str(line))
	else:
		typed.append(str(lines))
	_dialogue.play(typed)


func _on_dialogue_finished() -> void:
	_busy = false
	if _awaiting_debrief:
		_awaiting_debrief = false
		var pay := GameState.finish_debrief()
		if pay > 0:
			_set_toast("令已销。本周发薪 %d 信用。" % pay)
		else:
			_set_toast("令已销。新的一天，听班长的。")
		_refresh()
