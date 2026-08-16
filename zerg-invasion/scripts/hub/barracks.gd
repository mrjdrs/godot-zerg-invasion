extends Control

var _status: Label
var _log: Label
var _dialogue: CanvasLayer
var _awaiting_debrief := false
var _buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.07, 0.08, 0.07)
	add_child(bg)

	var title := Label.new()
	title.text = "抗虫联盟 · 九区营地"
	title.position = Vector2(40, 24)
	title.add_theme_font_size_override("font_size", 28)
	add_child(title)

	_status = Label.new()
	_status.position = Vector2(40, 72)
	_status.size = Vector2(760, 260)
	add_child(_status)

	_log = Label.new()
	_log.position = Vector2(40, 340)
	_log.size = Vector2(760, 90)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.text = "营地发电机还在转。今日军令听班长的。"
	add_child(_log)

	_build_buttons()
	_dialogue = load("res://scripts/ui/dialogue.gd").new()
	add_child(_dialogue)
	_dialogue.finished.connect(_on_dialogue_finished)
	_refresh()
	GameState.state_changed.connect(_refresh)
	if GameState.pending_debrief:
		_start_debrief()


func _build_buttons() -> void:
	var specs := [
		["班长：听令 / 复命", _talk_sergeant],
		["队长", _talk_captain],
		["军需官：请领", _talk_quartermaster],
		["老兵", _talk_veteran],
		["出动", _deploy],
		["炼体：体能", func() -> void: _set_log(GameState.train("hp"))],
		["炼体：负重", func() -> void: _set_log(GameState.train("carry"))],
		["炼体：敏捷", func() -> void: _set_log(GameState.train("speed"))],
		["休息", func() -> void: _set_log(GameState.rest())],
	]
	for i in specs.size():
		var btn := Button.new()
		btn.text = specs[i][0]
		btn.position = Vector2(840, 72 + i * 42)
		btn.size = Vector2(400, 38)
		btn.pressed.connect(specs[i][1])
		add_child(btn)
		_buttons.append(btn)

	var reset := Button.new()
	reset.text = "新开档（清除存档）"
	reset.position = Vector2(40, 660)
	reset.size = Vector2(220, 32)
	reset.pressed.connect(func() -> void:
		GameState.reset_campaign()
		get_tree().change_scene_to_file("res://scenes/boot/boot.tscn")
	)
	add_child(reset)
	_buttons.append(reset)


func _refresh() -> void:
	var id_name := {"civilian": "平民", "logistics": "后勤保障员", "fireteam": "火力组新兵"}
	var trial := "已解锁" if GameState.is_trial_unlocked() else "未解锁"
	if GameState.trial_completed:
		trial = "已完成 · 332小队有异常"
	_status.text = "身份：%s    第 %d 周 · 第 %d 日\n信用 %d    弹药 %d    医药 %d\n生命上限 %d    移速 %.0f    负重 %d\n炼体 体能%d/5  负重%d/5  敏捷%d/5\n成功撤离 %d    累计物资 %d    击倒 %d\n表现 %d    试炼：%s\n今日军令：%s" % [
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


func _set_log(text: String) -> void:
	_log.text = text
	_refresh()


func _talk_sergeant() -> void:
	if GameState.pending_debrief:
		_start_debrief()
		return
	if GameState.assigned_mission == "trial":
		_play(["班长：队长点你了。这不是我能改的令。", "去军需领步枪，然后出动。"])
		return
	if GameState.assigned_mission != "":
		var brief := GameState.get_briefing()
		if GameState.kit_issued:
			_play(["班长：令还在。物资请领过了，去大门集合。", str(brief.get("objective", ""))])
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
		_play(["队长：令已经下了。去军需领步枪，然后出动。"])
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
	_play(["老兵：身体垮了，枪也救不了你。", "体能、负重、敏捷，一次只炼一样。有令的日子别偷懒去炼。"])


func _deploy() -> void:
	if not GameState.can_sortie():
		_set_log("没有出动许可。先听班长或队长的令，再去军需请领。")
		return
	match GameState.assigned_mission:
		"silo":
			get_tree().change_scene_to_file("res://scenes/missions/silo.tscn")
		"ruins":
			get_tree().change_scene_to_file("res://scenes/missions/ruins.tscn")
		"trial":
			get_tree().change_scene_to_file("res://scenes/story/fireteam_trial.tscn")
		_:
			_set_log("军令无法识别。")


func _start_debrief() -> void:
	_awaiting_debrief = true
	_play(GameState.get_debrief_lines())


func _play(lines: Variant) -> void:
	_set_buttons_enabled(false)
	var typed: Array[String] = []
	if lines is Array:
		for line in lines:
			typed.append(str(line))
	else:
		typed.append(str(lines))
	_dialogue.play(typed)


func _on_dialogue_finished() -> void:
	_set_buttons_enabled(true)
	if _awaiting_debrief:
		_awaiting_debrief = false
		var pay := GameState.finish_debrief()
		if pay > 0:
			_set_log("令已销。本周发薪 %d 信用。" % pay)
		else:
			_set_log("令已销。新的一天，听班长的。")
		_refresh()


func _set_buttons_enabled(enabled: bool) -> void:
	for btn in _buttons:
		btn.disabled = not enabled
		if not enabled:
			btn.release_focus()
