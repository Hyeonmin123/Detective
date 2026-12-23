# 언니 옷장. 옷 열 벌이 한 벌씩 흔들리고, 가운데가 한 사람만큼 비어 있다. 문은 끝까지 닫히지 않는다 [확정]
class_name Closet
extends Node3D

const AJAR := 0.17                                  # 다 닫히지 않은 틈
const WIDE := 1.42
const STAND := Vector2(1.06, 3.22)                  # 옷장을 여는 자리
const LEAN := Vector2(1.01, 2.85)                   # 열고 나서 한 발 들어선 자리
const BACK := Vector2(1.21, 3.09)                   # 문을 닫으려고 물러선 자리 (문이 도는 범위 밖)
const SLIT := Vector3(0.69, 1.42, 3.05)             # 문틈
const HID := Vector3(0.33, 1.41, 2.83)              # 옷 사이의 빈자리

var m
var door: Node3D
var a := AJAR                # 문이 열린 각도
var goal := AJAR
var sec := 1.0               # 여닫는 데 걸리는 시간
var fill: OmniLight3D
var cl: Array = []           # 옷: [노드, 흔들림, 빠르기, 비틀림, 빠르기, 제자리 z]
var _k := 1.0
var _from := AJAR
var _to := AJAR

func setup(main) -> void:
	m = main
	door = m._find(m.room, "ClosetDoorR")
	for g: MeshInstance3D in m.room.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = g.global_transform * g.get_aabb()
		var c := bb.get_center()
		# 방 모형에 붙어 있던 옷은 숨긴다. 초아의 가방도 숨긴다: 아직 어깨에 있다
		if c.x > 0.04 and c.x < 0.59 and c.z > 2.38 and c.z < 3.72 and c.y > 0.85 and c.y < 1.80 and bb.size.z < 0.14:
			g.visible = false
		if c.x > 0.95 and c.x < 1.32 and c.z > 2.96 and c.z < 3.36 and c.y > 0.03 and c.y < 0.6 and bb.size.x < 0.5:
			g.visible = false
	var n: Node3D = m._load_glb("res://assets/clothes.glb")
	add_child(n)
	var zs := {"G8": 2.425, "G0": 2.50, "G4": 2.585, "G1": 2.665, "G9": 3.035, "G3": 3.115, "G2": 3.21, "G7": 3.31, "G5": 3.43, "G6": 3.55}
	for k in zs:
		var g: Node3D = n.find_child(k, true, false)
		g.position = Vector3(0.315, 1.782, zs[k])
		for mi in ([g] if g is MeshInstance3D else []) + g.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = 1 | 4
		cl.append([g, 0.0, 0.0, 0.0, 0.0, zs[k]])
	# 옷에만 닿는 옅은 빛: 문이 열린 만큼
	fill = OmniLight3D.new()
	fill.position = Vector3(0.60, 1.70, 2.86)
	fill.omni_range = 1.7
	fill.light_color = Color.html("#ffdcb0")
	fill.light_cull_mask = 4
	add_child(fill)
	set_door(AJAR)

func set_door(x: float) -> void:
	a = x
	goal = x
	_from = x
	_to = x
	_k = 1.0
	door.rotation.y = x

# 옷을 건드린다: 가까운 옷일수록 크게
func brush(z: float, k: float) -> void:
	for c in cl:
		var d: float = c[5] - z
		var w := exp(-d * d / 0.06) * k
		c[2] += signf(d if absf(d) > 0.001 else 1.0) * w * randf_range(0.8, 1.2)
		c[4] += w * randf_range(-2.2, 2.2)

func swing(to: float, s: float, near := 0.0) -> void:
	goal = to
	sec = s
	var at := Vector3(0.66, 1.1, 2.9)
	var db := (-9.0 if s > 0.7 else -8.0) + near
	if to < a and s > 0.7:
		# 닫히는 소리(0.86초에 쿵)가 문이 다 닫히는 순간과 맞게
		m.sfx.later("n_closet_close", maxf(0.0, s * 0.92 - 0.86), db, at)
	else:
		m.sfx.play("n_closet_open" if to > a else "n_closet_close", db, 1.0 if s > 0.7 else 1.12, at)

func _process(delta: float) -> void:
	if m == null or m.ui.pause:
		return
	if goal != _to:
		_from = a
		_to = goal
		_k = 0.0
	if _k < 1.0:
		_k = minf(1.0, _k + delta / maxf(sec, 0.05))
		a = lerpf(_from, _to, _k * _k * (3.0 - 2.0 * _k))
		door.rotation.y = a
	fill.light_energy = m._e(1.5) * smoothstep(0.25, 1.2, a) * (1.0 if m.state["light"] != "off" else 0.1)
	for i in cl.size():
		var c: Array = cl[i]
		var h := minf(delta, 0.04) / 2.0
		for j in 2:
			c[2] += (-c[1] * (19.0 + i * 0.7) - c[2] * 0.42) * h
			c[1] += c[2] * h
			c[4] += (-c[3] * 9.0 - c[4] * 0.5) * h
			c[3] += c[4] * h
		(c[0] as Node3D).rotation = Vector3(-c[1], c[3], c[1] * 0.25)
