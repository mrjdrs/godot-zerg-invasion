extends "res://scripts/missions/mission_common.gd"


func _ready() -> void:
	var brief := GameState.get_briefing()
	var half := Vector2(920, 820)
	setup_world(half, Color(0.12, 0.12, 0.15), MapKitLib.GROUND_RUINS)

	# West entry hall -> north clinic / south workshop / east extract street.
	MapKitLib.add_wall_run(self, Vector2(-700, -140), Vector2(-420, -140), [], 100.0)
	MapKitLib.add_wall_run(self, Vector2(-700, 140), Vector2(-420, 140), [], 100.0)
	MapKitLib.add_room(self, Vector2(-520, 0), Vector2(150, 130), ["e"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(-200, -320), Vector2(170, 140), ["s", "e"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(-180, 320), Vector2(170, 140), ["n", "e"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(120, 0), Vector2(180, 150), ["w", "e", "n"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(420, -280), Vector2(150, 120), ["s", "w"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(400, 280), Vector2(160, 130), ["n", "w"], MapKitLib.WALL_TEX)
	MapKitLib.add_wall_run(self, Vector2(560, -80), Vector2(560, 80), [Vector2(560, 0)], 120.0)

	MapKitLib.add_blocker(self, Vector2(-40, -80), MapKitLib.WALL_TEX, 0.18, Vector2(120, 48))
	MapKitLib.add_blocker(self, Vector2(60, 120), MapKitLib.WALL_TEX, 0.18, Vector2(120, 48))
	MapKitLib.add_blocker(self, Vector2(280, 40), MapKitLib.WALL_TEX, 0.18, Vector2(120, 48))
	MapKitLib.add_ruin(self, Vector2(-360, -200))
	MapKitLib.add_ruin(self, Vector2(240, -160))
	MapKitLib.add_ruin(self, Vector2(200, 200))

	MapKitLib.add_lamp(self, Vector2(0, -40), 0.45, 2.2)
	MapKitLib.add_lamp(self, Vector2(-180, 260), 0.4, 2.0)
	MapKitLib.add_lamp(self, Vector2(-200, -300), 0.4, 2.0)
	MapKitLib.add_lamp(self, Vector2(400, 280), 0.35, 2.0)

	RunSession.begin("ruins", 3)
	spawn_player(Vector2(-620, 0))
	hud.set_title(str(brief.get("title", "居民区废墟")))
	hud.set_objective(str(brief.get("objective", "用手电探路，带回 3 份药品或零件，东侧撤离。")))
	hud.set_loot(0, 3, 0, GameState.get_carry())

	var crate_name := str(brief.get("crate", "零件"))
	add_crate(Vector2(-200, -320), 18, crate_name)
	add_crate(Vector2(-180, 320), 15, crate_name)
	add_crate(Vector2(120, 0), 15, crate_name)
	add_crate(Vector2(420, -280), 18, crate_name)
	add_crate(Vector2(400, 280), 18, crate_name)
	add_extract(Vector2(720, 0))

	MapKitLib.add_zerg(self, Vector2(-120, -80), true, false)
	MapKitLib.add_zerg(self, Vector2(-180, 280), true, false)
	MapKitLib.add_zerg(self, Vector2(120, 0), true, false)
	MapKitLib.add_zerg(self, Vector2(400, -240), true, false)
	MapKitLib.add_zerg(self, Vector2(380, 260), true, false)
	MapKitLib.add_zerg(self, Vector2(560, 40), true, false)

	play_lines(brief.get("field_lines", ["废墟比粮仓更黑。", "别清图。探路、装上、跑。"]))
