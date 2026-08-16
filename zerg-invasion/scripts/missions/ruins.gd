extends "res://scripts/missions/mission_common.gd"


func _ready() -> void:
	var brief := GameState.get_briefing()
	var half := Vector2(920, 820)
	setup_world(half, Color(0.12, 0.12, 0.15))
	for pos in [Vector2(-260, -220), Vector2(300, -80), Vector2(-40, 80), Vector2(160, 320), Vector2(-380, 280), Vector2(420, 160)]:
		MapKitLib.add_ruin(self, pos)
	MapKitLib.add_lamp(self, Vector2(0, -40), 0.45, 2.2)
	MapKitLib.add_lamp(self, Vector2(-180, 260), 0.4, 2.0)

	RunSession.begin("ruins", 3)
	spawn_player(Vector2(-620, 0))
	hud.set_title(str(brief.get("title", "居民区废墟")))
	hud.set_objective(str(brief.get("objective", "用手电探路，带回 3 份药品或零件，东侧撤离。")))
	hud.set_loot(0, 3, 0, GameState.get_carry())

	var crate_name := str(brief.get("crate", "零件"))
	add_crate(Vector2(-200, -280), 18, crate_name)
	add_crate(Vector2(40, 40), 15, crate_name)
	add_crate(Vector2(220, -180), 18, crate_name)
	add_crate(Vector2(-80, 300), 15, crate_name)
	add_crate(Vector2(360, 240), 18, crate_name)
	add_extract(Vector2(700, 0))

	MapKitLib.add_zerg(self, Vector2(-120, -80), true, false)
	MapKitLib.add_zerg(self, Vector2(80, 180), true, false)
	MapKitLib.add_zerg(self, Vector2(280, -40), true, false)
	MapKitLib.add_zerg(self, Vector2(140, 360), true, false)
	MapKitLib.add_zerg(self, Vector2(500, 120), true, false)

	play_lines(brief.get("field_lines", ["废墟比粮仓更黑。", "别清图。探路、装上、跑。"]))
