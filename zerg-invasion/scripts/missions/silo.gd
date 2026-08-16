extends "res://scripts/missions/mission_common.gd"


func _ready() -> void:
	var half := Vector2(980, 860)
	setup_world(half, Color(0.14, 0.14, 0.16))
	for pos in [Vector2(-340, -80), Vector2(280, 120), Vector2(-120, 340), Vector2(420, -280), Vector2(-480, -360), Vector2(80, -420)]:
		MapKitLib.add_ruin(self, pos)
	MapKitLib.add_lamp(self, Vector2(-200, 200), 0.6, 2.6)
	MapKitLib.add_lamp(self, Vector2(240, -160), 0.5, 2.4)

	RunSession.begin("silo", 3)
	spawn_player(Vector2(0, -680))
	hud.set_title("沦陷粮仓")
	hud.set_objective("搬出至少 3 箱物资，到南侧撤离灯按 E。")
	hud.set_loot(0, 3, 0, GameState.get_carry())

	var spots := [Vector2(-260, -200), Vector2(180, -40), Vector2(-80, 160), Vector2(320, 280), Vector2(-360, 400)]
	for i in spots.size():
		add_crate(spots[i], 12 + (i % 3) * 3, "粮箱")

	add_extract(Vector2(0, 640))
	MapKitLib.add_zerg(self, Vector2(-300, -40), true, false)
	MapKitLib.add_zerg(self, Vector2(260, 80), true, false)
	MapKitLib.add_zerg(self, Vector2(-40, 300), true, false)
	MapKitLib.add_zerg(self, Vector2(400, 420), true, false)
	MapKitLib.add_zerg(self, Vector2(-420, 200), true, true)

	dialogue.play(["粮仓已经黑了。", "只拿得动的带走。超重会跑不动。", "南边撤离灯亮着才算活着回来。"])
