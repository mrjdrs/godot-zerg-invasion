class_name MapKit
extends RefCounted

const RUIN_SCENE := preload("res://scenes/arena/ruin.tscn")
const ZERG_SCENE := preload("res://scenes/enemies/zergling.tscn")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const LIGHT_COOKIE := preload("res://assets/generated/light_cookie.png")
const GROUND_TEX := preload("res://assets/generated/ground.png")
const GROUND_CAMP := preload("res://assets/generated/ground_camp.png")
const GROUND_RUINS := preload("res://assets/generated/ground_ruins.png")
const WALL_TEX := preload("res://assets/generated/prop_wall.png")
const WALL_STUB_TEX := preload("res://assets/generated/prop_wall_stub.png")
const SANDBAG_TEX := preload("res://assets/generated/prop_sandbag.png")


static func add_ground(parent: Node, size: Vector2, tex: Texture2D = null) -> void:
	var ground := Sprite2D.new()
	ground.name = "Ground"
	ground.texture = tex if tex != null else GROUND_TEX
	ground.region_enabled = true
	ground.region_rect = Rect2(Vector2.ZERO, size)
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ground.centered = true
	parent.add_child(ground)


static func add_bounds(parent: Node, half: Vector2) -> void:
	_add_wall(parent, Vector2(0.0, -half.y - 20.0), Vector2(half.x * 2.0 + 80.0, 40.0))
	_add_wall(parent, Vector2(0.0, half.y + 20.0), Vector2(half.x * 2.0 + 80.0, 40.0))
	_add_wall(parent, Vector2(-half.x - 20.0, 0.0), Vector2(40.0, half.y * 2.0 + 80.0))
	_add_wall(parent, Vector2(half.x + 20.0, 0.0), Vector2(40.0, half.y * 2.0 + 80.0))


static func _add_wall(parent: Node, pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.add_to_group("world")
	body.position = pos
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


static func add_ruin(parent: Node, pos: Vector2) -> Node:
	var ruin := RUIN_SCENE.instantiate()
	parent.add_child(ruin)
	ruin.global_position = pos
	return ruin


static func add_lamp(parent: Node, pos: Vector2, energy: float = 1.0, scale: float = 3.2) -> PointLight2D:
	var light := PointLight2D.new()
	light.position = pos
	light.texture = LIGHT_COOKIE
	light.energy = energy
	light.texture_scale = scale
	light.color = Color(1.0, 0.88, 0.7)
	light.shadow_enabled = true
	parent.add_child(light)
	return light


static func add_modulate(parent: Node, color: Color) -> CanvasModulate:
	var modulate := CanvasModulate.new()
	modulate.color = color
	parent.add_child(modulate)
	return modulate


static func add_player(parent: Node, pos: Vector2, hub_mode: bool = false) -> Node:
	var player := PLAYER_SCENE.instantiate()
	player.hub_mode = hub_mode
	parent.add_child(player)
	player.global_position = pos
	return player


static func add_zerg(parent: Node, pos: Vector2, alert_mode: bool = true, starts_alerted: bool = false) -> Node:
	var zerg := ZERG_SCENE.instantiate()
	parent.add_child(zerg)
	zerg.global_position = pos
	if zerg.has_method("configure_alert"):
		zerg.configure_alert(alert_mode, starts_alerted)
	return zerg


static func add_sprite(parent: Node, tex: Texture2D, pos: Vector2, scale: float = 0.14) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.scale = Vector2(scale, scale)
	sprite.position = pos
	parent.add_child(sprite)
	return sprite


## Visual-only prop (no collision) for hub decoration.
static func add_deco(
	parent: Node,
	pos: Vector2,
	tex: Texture2D = null,
	sprite_scale: float = 0.09,
) -> Sprite2D:
	return add_sprite(parent, tex if tex != null else SANDBAG_TEX, pos, sprite_scale)


## Collision barrier. Mission cover is low broken concrete — no light occluder so vision stays clear.
static func add_blocker(
	parent: Node,
	pos: Vector2,
	tex: Texture2D = null,
	sprite_scale: float = 0.2,
	col_size: Vector2 = Vector2(140, 48),
	occlude_light: bool = false,
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.add_to_group("world")
	body.position = pos
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = col_size
	col.shape = shape
	body.add_child(col)
	var sprite := Sprite2D.new()
	sprite.texture = tex if tex != null else WALL_TEX
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.z_index = 1
	body.add_child(sprite)
	if occlude_light:
		var occluder := LightOccluder2D.new()
		var poly := OccluderPolygon2D.new()
		var hx := col_size.x * 0.5
		var hy := col_size.y * 0.5
		poly.polygon = PackedVector2Array([
			Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy),
		])
		occluder.occluder = poly
		body.add_child(occluder)
	parent.add_child(body)
	return body


## Broken incomplete room-wall segments along a line (gaps keep sightlines open).
static func add_wall_run(
	parent: Node,
	from: Vector2,
	to: Vector2,
	door_centers: Array = [],
	door_width: float = 160.0,
	tex: Texture2D = null,
	step: float = 200.0,
	collide: bool = true,
) -> void:
	var delta := to - from
	var length := delta.length()
	if length < 1.0:
		return
	var dir := delta / length
	var along_x := absf(dir.x) >= absf(dir.y)
	var count := int(floor(length / step)) + 1
	for i in count:
		# Skip some segments so walls look ruined / incomplete, not sealed chambers.
		if count > 2 and (i % 3 == 1):
			continue
		var t := float(i) * step
		if t > length:
			t = length
		var pos := from + dir * t
		var blocked := false
		for door in door_centers:
			if pos.distance_to(door) < door_width * 0.5:
				blocked = true
				break
		if blocked:
			continue
		var use_stub := (i % 2 == 1)
		var piece: Texture2D = WALL_STUB_TEX if use_stub else (tex if tex != null else WALL_TEX)
		var col := Vector2(150, 44) if along_x else Vector2(44, 150)
		var sc := 0.2
		if use_stub:
			col = Vector2(72, 72)
			sc = 0.16
		if piece == SANDBAG_TEX:
			sc = 0.1
			col = Vector2(56, 32) if along_x else Vector2(32, 56)
		var body: Node2D
		if collide:
			body = add_blocker(parent, pos, piece, sc, col, false)
		else:
			body = add_deco(parent, pos, piece, sc)
		# Align long room-wall panels to the run axis.
		if not use_stub and piece != SANDBAG_TEX and not along_x and body != null:
			body.rotation = PI * 0.5


## Incomplete room outline: large room-wall remnants with sight gaps.
static func add_room(
	parent: Node,
	center: Vector2,
	half: Vector2,
	doors: Array = [],
	tex: Texture2D = null,
	collide: bool = true,
	door_width: float = 200.0,
) -> void:
	var n0 := center + Vector2(-half.x, -half.y)
	var n1 := center + Vector2(half.x, -half.y)
	var e0 := center + Vector2(half.x, -half.y)
	var e1 := center + Vector2(half.x, half.y)
	var s0 := center + Vector2(half.x, half.y)
	var s1 := center + Vector2(-half.x, half.y)
	var w0 := center + Vector2(-half.x, half.y)
	var w1 := center + Vector2(-half.x, -half.y)
	var door_n: Array = []
	var door_e: Array = []
	var door_s: Array = []
	var door_w: Array = []
	for d in doors:
		match str(d):
			"n":
				door_n.append(center + Vector2(0, -half.y))
			"e":
				door_e.append(center + Vector2(half.x, 0))
			"s":
				door_s.append(center + Vector2(0, half.y))
			"w":
				door_w.append(center + Vector2(-half.x, 0))
	add_wall_run(parent, n0, n1, door_n, door_width, tex, 200.0, collide)
	add_wall_run(parent, e0, e1, door_e, door_width, tex, 200.0, collide)
	add_wall_run(parent, s0, s1, door_s, door_width, tex, 200.0, collide)
	add_wall_run(parent, w0, w1, door_w, door_width, tex, 200.0, collide)
	for corner in [n0, n1, s0, s1]:
		if collide:
			add_blocker(parent, corner, WALL_STUB_TEX, 0.16, Vector2(72, 72), false)
		else:
			add_deco(parent, corner, WALL_STUB_TEX, 0.16)
