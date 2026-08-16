extends "res://scripts/missions/mission_common.gd"


func _ready() -> void:
	var brief := GameState.get_briefing()
	var half := Vector2(980, 860)
	setup_world(half, Color(0.14, 0.14, 0.16), MapKitLib.GROUND_TEX)

	# North corridor -> fork into west store / east silo / south extract spine.
	MapKitLib.add_wall_run(self, Vector2(-160, -700), Vector2(-160, -420), [], 100.0)
	MapKitLib.add_wall_run(self, Vector2(160, -700), Vector2(160, -420), [], 100.0)
	MapKitLib.add_room(self, Vector2(-360, -280), Vector2(170, 140), ["e"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(360, -260), Vector2(170, 150), ["w"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(-40, 40), Vector2(200, 160), ["n", "s", "e"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(420, 120), Vector2(160, 130), ["w", "s"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(-320, 360), Vector2(180, 140), ["e", "n"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(200, 420), Vector2(170, 130), ["n", "w"], MapKitLib.WALL_TEX)

	MapKitLib.add_wall_run(self, Vector2(-220, 200), Vector2(-220, 520), [Vector2(-220, 360)], 110.0)
	MapKitLib.add_wall_run(self, Vector2(220, 200), Vector2(220, 560), [Vector2(220, 420)], 110.0)
	MapKitLib.add_blocker(self, Vector2(0, -200), MapKitLib.WALL_TEX, 0.18, Vector2(120, 48))
	MapKitLib.add_blocker(self, Vector2(-140, 120), MapKitLib.WALL_TEX, 0.18, Vector2(120, 48))
	MapKitLib.add_blocker(self, Vector2(160, 280), MapKitLib.WALL_TEX, 0.18, Vector2(120, 48))
	MapKitLib.add_ruin(self, Vector2(-480, -40))
	MapKitLib.add_ruin(self, Vector2(520, -40))
	MapKitLib.add_ruin(self, Vector2(80, -480))

	MapKitLib.add_lamp(self, Vector2(-200, 200), 0.6, 2.6)
	MapKitLib.add_lamp(self, Vector2(240, -160), 0.5, 2.4)
	MapKitLib.add_lamp(self, Vector2(-320, 360), 0.45, 2.2)
	MapKitLib.add_lamp(self, Vector2(200, 420), 0.45, 2.2)

	RunSession.begin("silo", 3)
	spawn_player(Vector2(0, -680))
	hud.set_title(str(brief.get("title", "沦陷粮仓")))
	hud.set_objective(str(brief.get("objective", "搬出至少 3 箱物资，到南侧撤离灯按 E。")))
	hud.set_loot(0, 3, 0, GameState.get_carry())

	var crate_name := str(brief.get("crate", "粮箱"))
	add_crate(Vector2(-360, -280), 12, crate_name)
	add_crate(Vector2(360, -260), 15, crate_name)
	add_crate(Vector2(420, 120), 12, crate_name)
	add_crate(Vector2(-320, 360), 15, crate_name)
	add_crate(Vector2(200, 420), 18, crate_name)

	add_extract(Vector2(0, 700))
	MapKitLib.add_zerg(self, Vector2(-300, -40), true, false)
	MapKitLib.add_zerg(self, Vector2(300, -40), true, false)
	MapKitLib.add_zerg(self, Vector2(40, 40), true, false)
	MapKitLib.add_zerg(self, Vector2(420, 120), true, false)
	MapKitLib.add_zerg(self, Vector2(-320, 360), true, true)
	MapKitLib.add_zerg(self, Vector2(160, 500), true, false)

	play_lines(brief.get("field_lines", ["粮仓已经黑了。", "只拿得动的带走。"]))
