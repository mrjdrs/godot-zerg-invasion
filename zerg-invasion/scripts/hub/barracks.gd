extends Control

var _status: Label
var _log: Label
var _dialogue: CanvasLayer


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
	_status.size = Vector2(700, 220)
	add_child(_status)

	_log = Label.new()
	_log.position = Vector2(40, 300)
	_log.size = Vector2(760, 80)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.text = "营地发电机还在转。今晚有灯。"
	add_child(_log)

	_build_buttons()
	_dialogue = load("res://scripts/ui/dialogue.gd").new()
	add_child(_dialogue)
	_dialogue.finished.connect(_on_dialogue_finished)
	_refresh()
	GameState.state_changed.connect(_refresh)


func _build_buttons() -> void:
	var specs := [
		["对话：队长", _talk_captain],
		["对话：军需官", _talk_quartermaster],
		["对话：老兵", _talk_veteran],
		["派遣：沦陷粮仓", _dispatch_silo],
		["派遣：居民区废墟", _dispatch_ruins],
		["紧急搜寻（试炼）", _dispatch_trial],
		["炼体：体能", func() -> void: _set_log(GameState.train("hp"))],
		["炼体：负重", func() -> void: _set_log(GameState.train("carry"))],
		["炼体：敏捷", func() -> void: _set_log(GameState.train("speed"))],
		["休息", func() -> void: _set_log(GameState.rest())],
		["补给弹药 10信用/8发", func() -> void: _set_log("补弹完成。" if GameState.buy_ammo() else "信用或条件不足。")],
		["补给医药 18信用/份", func() -> void: _set_log("拿到医药。" if GameState.buy_medkit() else "信用不足。")],
	]
	for i in specs.size():
		var btn := Button.new()
		btn.text = specs[i][0]
		btn.position = Vector2(840, 72 + i * 42)
		btn.size = Vector2(400, 38)
		btn.pressed.connect(specs[i][1])
		add_child(btn)

	var reset := Button.new()
	reset.text = "新开档（清除存档）"
	reset.position = Vector2(40, 660)
	reset.size = Vector2(220, 32)
	reset.pressed.connect(func() -> void:
		GameState.reset_campaign()
		get_tree().change_scene_to_file("res://scenes/boot/boot.tscn")
	)
	add_child(reset)


func _refresh() -> void:
	var id_name := {"civilian": "平民", "logistics": "后勤保障员", "fireteam": "火力组新兵"}
	var trial := "已解锁" if GameState.is_trial_unlocked() else "未解锁"
	if GameState.trial_completed:
		trial = "已完成 · 332小队有异常"
	_status.text = "身份：%s    第 %d 周 · 第 %d 日\n信用 %d    弹药 %d    医药 %d\n生命上限 %d    移速 %.0f    负重 %d\n炼体 体能%d/5  负重%d/5  敏捷%d/5\n成功撤离 %d    累计物资 %d    击倒 %d\n表现 %d    试炼：%s" % [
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
	]


func _set_log(text: String) -> void:
	_log.text = text
	_refresh()


func _talk_captain() -> void:
	if GameState.trial_completed:
		_play(["队长：火力组的编制已经批下来了。", "前线 332 小队失联。别高兴太早——下一票可能就是你们去找人。"])
		return
	if GameState.is_trial_unlocked():
		_play(["队长：你这几次搜寻很干净。今晚有紧急任务。", "去灯还亮着的撤离点断后。活着回来，我把你推进火力组。"])
		return
	_play(["队长：九区缺人。你现在是后勤。", "沦陷区里只带你拿得动的东西。灯在哪，路就在哪。", "表现出色，我再考虑火力组的事。"])


func _talk_quartermaster() -> void:
	_play(["军需官：底薪四十，带回的东西抽四成。", "弹药和医药在我这儿换。别把信用花光，虫不等人。"])


func _talk_veteran() -> void:
	_play(["老兵：身体垮了，枪也救不了你。", "体能、负重、敏捷，一次只炼一样。炼完就去睡觉。"])


func _play(lines: Array) -> void:
	_set_buttons_enabled(false)
	var typed: Array[String] = []
	for line in lines:
		typed.append(str(line))
	_dialogue.play(typed)


func _on_dialogue_finished() -> void:
	_set_buttons_enabled(true)


func _set_buttons_enabled(enabled: bool) -> void:
	for child in get_children():
		var btn := child as Button
		if btn:
			btn.disabled = not enabled
			if not enabled:
				btn.release_focus()


func _dispatch_silo() -> void:
	get_tree().change_scene_to_file("res://scenes/missions/silo.tscn")


func _dispatch_ruins() -> void:
	if not GameState.ruins_unlocked:
		_set_log("队长还没批废墟线。先把粮仓跑通一次。")
		return
	get_tree().change_scene_to_file("res://scenes/missions/ruins.tscn")


func _dispatch_trial() -> void:
	if GameState.trial_completed:
		_set_log("试炼已经完成。等二章任务。")
		return
	if not GameState.is_trial_unlocked():
		_set_log("表现还不够。再出几次任务。")
		return
	GameState.start_trial_loadout()
	get_tree().change_scene_to_file("res://scenes/story/fireteam_trial.tscn")
