extends Node

signal loot_changed(count: int, value: int, carry: int)
signal quota_changed(count: int, quota: int)

var active: bool = false
var mission_id: String = ""
var quota: int = 3
var loot_count: int = 0
var loot_value: int = 0
var extracted: bool = false
var downed: bool = false


func begin(id: String, need: int) -> void:
	active = true
	mission_id = id
	quota = need
	loot_count = 0
	loot_value = 0
	extracted = false
	downed = false
	loot_changed.emit(loot_count, loot_value, GameState.get_carry())
	quota_changed.emit(loot_count, quota)


func add_loot(value: int) -> void:
	loot_count += 1
	loot_value += value
	loot_changed.emit(loot_count, loot_value, GameState.get_carry())
	quota_changed.emit(loot_count, quota)


func is_overweight() -> bool:
	return loot_count > GameState.get_carry()


func can_extract() -> bool:
	return active and loot_count >= quota


func succeed() -> void:
	extracted = true
	downed = false
	active = false
	GameState.apply_run_result(loot_value, true, false)


func fail_downed() -> void:
	extracted = false
	downed = true
	active = false
	GameState.apply_run_result(0, false, true)


func abort_to_hub() -> void:
	active = false
