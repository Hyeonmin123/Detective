# 여닫는 문. 문짝을 경첩 둘레로 돌리고, 닫혀 있으면 지나갈 수 없다. auto면 지나간 뒤 저절로 닫힌다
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
var auto := true
var snd_open := ""
var snd_shut := ""
var bus := ""
var db := -10.0
var _side := 0.0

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
	_side = side()
	g.place.gate(id, false)
	if snd_open != "" and not quiet:
		g.sfx.play(snd_open, db, mid() + Vector3.UP, bus)

# 내가 선 쪽
func side() -> float:
	return signf((b0.x - a0.x) * (g.feet.z - a0.z) - (b0.z - a0.z) * (g.feet.x - a0.x))

func shut(quiet := false) -> void:
	if want == 0.0:
		return
	want = 0.0
	if quiet:
		k = 0.0
		_turn()
	g.place.gate(id, true, a0, b0)

func tick(dt: float) -> void:
	if auto and want > 0.0 and k >= 1.0:
		var d := Vector2(g.feet.x - mid().x, g.feet.z - mid().z).length()
		if d > (1.5 if side() != _side else 2.6):          # 지나갔으면 곧 닫히고, 열어 놓고 서 있으면 멀어져야 닫힌다
			shut()
	if k == want:
		return
	var was := k
	k = move_toward(k, want, dt / sec)
	if k == 0.0 and was > 0.0 and snd_shut != "":
		g.sfx.play(snd_shut, db, mid() + Vector3.UP, bus)
	_turn()

func _turn() -> void:
	var e := smoothstep(0.0, 1.0, k)
	var r := Transform3D(Basis(), hinge) * Transform3D(Basis(Vector3.UP, open_a * e), Vector3.ZERO) * Transform3D(Basis(), -hinge)
	for l in leaves:
		(l[0] as Node3D).global_transform = r * (l[1] as Transform3D)
