extends Node

const SAVE_PATH := "user://chapter1.save"
const DAYS_PER_WEEK := 5
const BASE_PAY := 40
const LOOT_PAY_RATE := 0.4
const TRAIN_COST := 25
const TRAIN_CAP := 5
const BASE_HEALTH := 80
const ENLIST_HEALTH_BONUS := 20
const BASE_SPEED := 200.0
const BASE_CARRY := 4
const TRIAL_EXTRACTS := 3
const TRIAL_LOOT := 90

signal state_changed

var week: int = 1
var day_in_week: int = 1
var credits: int = 20
var ammo: int = 0
var medkits: int = 0
var week_loot_value: int = 0

var identity: String = "civilian"
var weapon_id: String = "none"
var joined_army: bool = false
var chapter_beat: String = "prologue"
var prologue_checkpoint: int = 0

var extracts_success: int = 0
var total_loot_value: int = 0
var downs: int = 0
var ruins_unlocked: bool = false
var trial_completed: bool = false

var train_hp: int = 0
var train_carry: int = 0
var train_speed: int = 0

var last_shot_pos: Vector2 = Vector2.ZERO
var last_shot_msec: int = 0


func _ready() -> void:
	load_game()


func get_max_health() -> int:
	var bonus := ENLIST_HEALTH_BONUS if identity != "civilian" else 0
	return BASE_HEALTH + bonus + train_hp * 8


func get_speed() -> float:
	return BASE_SPEED + float(train_speed) * 6.0


func get_carry() -> int:
	return BASE_CARRY + train_carry


func get_performance() -> int:
	return extracts_success * 20 + int(total_loot_value / 5.0) - downs * 10


func is_trial_unlocked() -> bool:
	return joined_army and extracts_success >= TRIAL_EXTRACTS and total_loot_value >= TRIAL_LOOT and not trial_completed


func report_shot(pos: Vector2) -> void:
	last_shot_pos = pos
	last_shot_msec = Time.get_ticks_msec()


func shot_recent(window_msec: int) -> bool:
	return last_shot_msec > 0 and Time.get_ticks_msec() - last_shot_msec <= window_msec


func join_army() -> void:
	joined_army = true
	identity = "logistics"
	weapon_id = "pistol"
	chapter_beat = "hub"
	ammo = maxi(ammo, 16)
	medkits = maxi(medkits, 1)
	credits = maxi(credits, 30)
	save_game()
	state_changed.emit()


func complete_trial() -> void:
	identity = "fireteam"
	weapon_id = "rifle"
	trial_completed = true
	chapter_beat = "chapter_complete"
	save_game()
	state_changed.emit()


func start_trial_loadout() -> void:
	weapon_id = "rifle"
	ammo = maxi(ammo, 48)
	save_game()


func spend_ammo(amount: int = 1) -> bool:
	if ammo < amount:
		return false
	ammo -= amount
	state_changed.emit()
	return true


func use_medkit() -> bool:
	if medkits <= 0:
		return false
	medkits -= 1
	state_changed.emit()
	return true


func buy_ammo() -> bool:
	if credits < 10:
		return false
	credits -= 10
	ammo += 8
	save_game()
	state_changed.emit()
	return true


func buy_medkit() -> bool:
	if credits < 18:
		return false
	credits -= 18
	medkits += 1
	save_game()
	state_changed.emit()
	return true


func train(stat: String) -> String:
	if credits < TRAIN_COST:
		return "信用不足。"
	var level := 0
	match stat:
		"hp":
			level = train_hp
		"carry":
			level = train_carry
		"speed":
			level = train_speed
		_:
			return "无法炼体。"
	if level >= TRAIN_CAP:
		return "这项已经到本章上限。"
	credits -= TRAIN_COST
	match stat:
		"hp":
			train_hp += 1
		"carry":
			train_carry += 1
		"speed":
			train_speed += 1
	var payday := _advance_day()
	save_game()
	state_changed.emit()
	if payday > 0:
		return "炼体完成。本周发薪 %d 信用。" % payday
	return "炼体完成。"


func rest() -> String:
	var payday := _advance_day()
	save_game()
	state_changed.emit()
	if payday > 0:
		return "休息结束。本周发薪 %d 信用。" % payday
	return "休息结束。新的一天。"


func apply_run_result(loot_value: int, extracted: bool, downed: bool) -> void:
	if extracted:
		extracts_success += 1
		total_loot_value += loot_value
		week_loot_value += loot_value
		if extracts_success >= 1:
			ruins_unlocked = true
	if downed:
		downs += 1
	_advance_day()
	save_game()
	state_changed.emit()


func _advance_day() -> int:
	day_in_week += 1
	var pay := 0
	if day_in_week > DAYS_PER_WEEK:
		pay = BASE_PAY + int(round(float(week_loot_value) * LOOT_PAY_RATE))
		credits += pay
		week += 1
		day_in_week = 1
		week_loot_value = 0
	return pay


func save_game() -> void:
	var data := {
		"week": week,
		"day_in_week": day_in_week,
		"credits": credits,
		"ammo": ammo,
		"medkits": medkits,
		"week_loot_value": week_loot_value,
		"identity": identity,
		"weapon_id": weapon_id,
		"joined_army": joined_army,
		"chapter_beat": chapter_beat,
		"prologue_checkpoint": prologue_checkpoint,
		"extracts_success": extracts_success,
		"total_loot_value": total_loot_value,
		"downs": downs,
		"ruins_unlocked": ruins_unlocked,
		"trial_completed": trial_completed,
		"train_hp": train_hp,
		"train_carry": train_carry,
		"train_speed": train_speed,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	week = int(data.get("week", 1))
	day_in_week = int(data.get("day_in_week", 1))
	credits = int(data.get("credits", 20))
	ammo = int(data.get("ammo", 0))
	medkits = int(data.get("medkits", 0))
	week_loot_value = int(data.get("week_loot_value", 0))
	identity = str(data.get("identity", "civilian"))
	weapon_id = str(data.get("weapon_id", "none"))
	joined_army = bool(data.get("joined_army", false))
	chapter_beat = str(data.get("chapter_beat", "prologue"))
	prologue_checkpoint = int(data.get("prologue_checkpoint", 0))
	extracts_success = int(data.get("extracts_success", 0))
	total_loot_value = int(data.get("total_loot_value", 0))
	downs = int(data.get("downs", 0))
	ruins_unlocked = bool(data.get("ruins_unlocked", false))
	trial_completed = bool(data.get("trial_completed", false))
	train_hp = int(data.get("train_hp", 0))
	train_carry = int(data.get("train_carry", 0))
	train_speed = int(data.get("train_speed", 0))


func reset_campaign() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	week = 1
	day_in_week = 1
	credits = 20
	ammo = 0
	medkits = 0
	week_loot_value = 0
	identity = "civilian"
	weapon_id = "none"
	joined_army = false
	chapter_beat = "prologue"
	prologue_checkpoint = 0
	extracts_success = 0
	total_loot_value = 0
	downs = 0
	ruins_unlocked = false
	trial_completed = false
	train_hp = 0
	train_carry = 0
	train_speed = 0
	state_changed.emit()
