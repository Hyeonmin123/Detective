# 여닫는 문. 문짝을 경첩 둘레로 돌리고, 닫혀 있으면 지나갈 수 없다. 내가 연 문은 내가 닫는다 (home.gd의 _door_loop)
class_name Door
extends RefCounted

var g                                 # game.gd
var id := ""
var leaves: Array = []                # [Node3D, 원래 자리]
var hinge := Vector3.ZERO
var a0 := Vector3.ZERO                # 문간의 두 끝
var b0 := Vector3.ZERO
var open_a := 1.4                     # 다 열렸을 때 각도
var k := 0.0
var want := 0.0
var sec := 0.9
var snd_open := ""
var snd_shut := ""
var bus := ""
var db := -10.0

func setup(game, name: String, nodes: Array, h: Vector3, width: Vector3, ang: float) -> Door:
	g = game
	id = name
	hinge = h
	a0 = h
	b0 = h + width
	open_a = ang
	for n in nodes:
		var x: Node3D = g.place.find(n)
		leaves.append([x, x.global_transform])
	g.place.gate(id, true, a0, b0)
	return self

func mid() -> Vector3:
	return (a0 + b0) * 0.5

func open(quiet := false) -> void:
	if want > 0.0:
		return
	want = 1.0
	g.place.gate(id, false)
	if snd_open != "" and not quiet:
		g.sfx.play(snd_open, db, mid() + Vector3.UP, bus)

func shut(quiet := false) -> void:
	if want == 0.0:
		return
	want = 0.0
	if quiet:
		k = 0.0
		_turn()
	g.place.gate(id, true, a0, b0)

func tick(dt: float) -> void:
	_shove(dt)
	if k == want:
		return
	var was := k
	k = move_toward(k, want, dt / sec)
	if k == 0.0 and was > 0.0 and snd_shut != "":
		g.sfx.play(snd_shut, db, mid() + Vector3.UP, bus)
	_turn()

func turned() -> Transform3D:
	var e := smoothstep(0.0, 1.0, k)
	return Transform3D(Basis(), hinge) * Transform3D(Basis(Vector3.UP, open_a * e), Vector3.ZERO) * Transform3D(Basis(), -hinge)

# 닫혔을 때 p에 있던 것이 지금 있는 자리
func on_leaf(p: Vector3) -> Vector3:
	return turned() * p

# 열린 문짝은 뚫고 지나갈 수 없고, 문이 움직이면 나를 밀어낸다
const GAP := 0.25
func _shove(dt: float) -> void:
	if k < 0.03 or g.seat != null or absf(g.feet.y - a0.y) > 1.2:
		return
	var h := Vector2(hinge.x, hinge.z)
	var t3 := turned() * b0
	var t := Vector2(t3.x, t3.z)
	var p := Vector2(g.feet.x, g.feet.z)
	var r := p - h
	var w := h.distance_to(t)
	if want < k and r.length() < w + GAP:                  # 닫히는 문이 쓸고 갈 자리에 서 있으면 문 끝 밖으로 비켜선다
		var full := (Vector2(b0.x, b0.z) - h).angle_to(t - h)
		var mine := (Vector2(b0.x, b0.z) - h).angle_to(r)
		if mine * full > 0.0 and absf(mine) < absf(full) + 0.2:
			_push(r.normalized() * minf(w + GAP - r.length(), dt * 2.4))
			return
	var c := Geometry2D.get_closest_point_to_segment(p, h, t)
	var off := p - c
	if off.length() < GAP and off.length() > 0.001:
		_push(off.normalized() * (GAP - off.length()))

func _push(v: Vector2) -> void:
	g.feet = g.place.step(g.feet, Vector3(v.x, 0, v.y))

# 내가 문간에 서 있어서 닫을 수 없다
func blocked() -> bool:
	var c := Geometry2D.get_closest_point_to_segment(Vector2(g.feet.x, g.feet.z), Vector2(a0.x, a0.z), Vector2(b0.x, b0.z))
	return absf(g.feet.y - a0.y) < 1.2 and c.distance_to(Vector2(g.feet.x, g.feet.z)) < 0.30

func _turn() -> void:
	var r := turned()
	for l in leaves:
		(l[0] as Node3D).global_transform = r * (l[1] as Transform3D)
