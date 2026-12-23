# 초아의 몸: 기록(trace.gd)을 받아 그대로 걷고, 멈추고, 고개를 돌린다.
# 걸음은 걸은 거리에 맞춰 돌리고(발이 미끄러지지 않게), 고개는 적힌 시선을 따르며, 머리카락은 늦게 따라온다
extends Node3D

const B := "J_Bip_"
const STRIDE := 1.39                 # 걷기 동작 한 바퀴에 나아가는 거리 (m)
const LOOK := {"C_Chest": 0.10, "C_UpperChest": 0.16, "C_Neck": 0.32, "C_Head": 0.42}

var sk: Skeleton3D
var face: MeshInstance3D
var walk: Animation
var idle: Animation
var tw := {}                         # 뼈 번호 → [걷기 트랙, 서기 트랙]
var hip_w := -1
var hip_i := -1
var hip := -1
var bone := {}
var hair: Array = []                 # [뼈, 끝점, 벗어난 만큼, 빠르기, 지난 끝점]
var mats := {}

var yaw := 0.0                       # 몸통이 향한 쪽 (기록과 같은 셈: 0 = -z)
var turning := false
var phase := 0.0
var wk := 0.0                        # 걷는 정도
var tt := 0.0
var last := Vector3.INF
var floor_y := 0.0
var moved := 0.0
var stepped := false                 # 이번에 발을 디뎠다
var reach := 0.0                     # 손을 뻗은 정도
var reach_at := Vector3.ZERO         # 손이 갈 자리 (월드)
var gaze: Variant = null             # 눈이 볼 자리. 없으면 고개를 따른다
var gaze_k := 0.0
var blink_in := 2.0
var no_blink := false
var _bk := 0.0

func setup(main: Node) -> void:
	var n: Node3D = main._load_glb("res://proto/choa.glb", 1.0, true)
	add_child(n)
	sk = n.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	walk = ap.get_animation("walk")
	idle = ap.get_animation("idle")
	ap.active = false
	face = n.find_child("CH_FACE", true, false)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.extra_cull_margin = 1.0
		for i in m.mesh.get_surface_count():
			var sm := m.get_surface_override_material(i) as ShaderMaterial
			mats[sm.resource_name] = sm
	for i in sk.get_bone_count():
		bone[sk.get_bone_name(i)] = i
	hip = bone[B + "C_Hips"]
	for a in 2:
		var an: Animation = [walk, idle][a]
		for k in an.get_track_count():
			var nm := String(an.track_get_path(k)).get_slice(":", 1)
			if not bone.has(nm):
				continue
			var b: int = bone[nm]
			if an.track_get_type(k) == Animation.TYPE_ROTATION_3D:
				if not tw.has(b):
					tw[b] = [-1, -1]
				tw[b][a] = k
			elif an.track_get_type(k) == Animation.TYPE_POSITION_3D and b == hip:
				if a == 0: hip_w = k
				else: hip_i = k
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).begins_with("HR"):
			var ch := sk.get_bone_children(i)
			var tip: Vector3 = sk.get_bone_rest(ch[0]).origin if ch.size() else sk.get_bone_rest(i).origin.normalized() * 0.05
			hair.append([i, tip, Vector3.INF, Vector3.ZERO, Vector3.ZERO])
	set_eyes(0.0)
	shape("mouth_down", 0.35)

# 눈: 어두운 데서 흰자와 눈동자가 스스로 조금 보이는 정도
func set_eyes(k: float) -> void:
	for n in ["CH_WHITE", "CH_IRIS", "CH_HL"]:
		var m: ShaderMaterial = mats[n]
		m.set_shader_parameter("emission_tex", m.get_shader_parameter("albedo_tex"))
		m.set_shader_parameter("emission_color", Color.WHITE)
		m.set_shader_parameter("emission_energy", k * {"CH_WHITE": 1.0, "CH_IRIS": 1.3, "CH_HL": 3.0}[n])

func shape(n: String, v: float) -> void:
	face.set("blend_shapes/" + n, v)

func start(tr) -> void:
	var s: Dictionary = tr.at(0.0)
	yaw = s["yaw"]
	last = s["pos"]
	phase = 0.0
	for h in hair:
		h[2] = Vector3.INF

func step(delta: float, tr, now: float) -> void:
	if delta <= 0.0:
		return
	tt += delta
	stepped = false
	var s: Dictionary = tr.at(now)
	var soon: Dictionary = tr.at(now + 0.22)
	var p: Vector3 = s["pos"]
	var mv := Vector2(soon["pos"].x - p.x, soon["pos"].z - p.z) / 0.22
	var d := Vector2(p.x - last.x, p.z - last.z).length()
	last = p
	var sp := d / delta
	# 몸통: 걸을 때는 가는 쪽으로, 서 있을 때는 고개를 따라 늦게
	var want: float = s["yaw"]
	if mv.length() > 0.22:
		var go := atan2(-mv.x, -mv.y)
		var df := wrapf(go - want, -PI, PI)
		if absf(df) < 1.75:
			want = want + df
		turning = true
	else:
		var df2 := absf(wrapf(want - yaw, -PI, PI))
		if df2 > 0.62: turning = true
		elif df2 < 0.06: turning = false
		if not turning:
			want = yaw
	var y0 := yaw
	yaw += wrapf(want - yaw, -PI, PI) * (1.0 - exp(-delta * 4.6))
	var spin := absf(yaw - y0) / delta
	wk = lerpf(wk, clampf(maxf(sp / 0.55, spin / 2.6 * 0.55), 0.0, 1.0), 1.0 - exp(-delta * 8.0))
	var ph0 := phase
	# 보는 쪽과 반대로 움직이면 뒷걸음이다: 걸음을 거꾸로 돌린다
	var fwd := -1.0 if Vector2(-sin(yaw), -cos(yaw)).dot(mv) < -0.05 else 1.0
	phase = fposmod(phase + (d * fwd + absf(yaw - y0) * 0.16) / STRIDE, 1.0)
	if wk > 0.3 and (int(ph0 * 2.0 + 0.55) != int(phase * 2.0 + 0.55)):
		stepped = true
	floor_y = lerpf(floor_y, -0.12 if p.z > 6.13 else 0.0, 1.0 - exp(-delta * 10.0))
	position = Vector3(p.x, floor_y, p.z)
	rotation.y = yaw + PI
	_pose()
	_look(wrapf(s["yaw"] - yaw, -PI, PI), s["pitch"], wrapf(tr.at(now + 0.13)["yaw"] - s["yaw"], -PI, PI))
	if reach > 0.001:
		_arm(smoothstep(0.0, 1.0, reach))
	_hair(delta)
	_face(delta)

func _pose() -> void:
	var tb := phase * walk.length
	var ti := fposmod(tt, idle.length)
	# 서 있기 동작의 처음과 끝이 이어지게 끝을 처음과 섞는다
	var kk := clampf((ti - (idle.length - 0.8)) / 0.8, 0.0, 1.0)
	for b in tw:
		var q := sk.get_bone_rest(b).basis.get_rotation_quaternion()
		var qi := q
		var qw := q
		if tw[b][1] >= 0:
			qi = idle.rotation_track_interpolate(tw[b][1], ti)
			if kk > 0.0:
				qi = qi.slerp(idle.rotation_track_interpolate(tw[b][1], 0.0), smoothstep(0.0, 1.0, kk))
		if tw[b][0] >= 0:
			qw = walk.rotation_track_interpolate(tw[b][0], tb)
		sk.set_bone_pose_rotation(b, qi.slerp(qw, wk))
	var hi := idle.position_track_interpolate(hip_i, ti).lerp(idle.position_track_interpolate(hip_i, 0.0), kk)
	sk.set_bone_pose_position(hip, hi.lerp(walk.position_track_interpolate(hip_w, tb), wk))

# 뼈를 (뼈대 공간의) 회전 q만큼 더 돌린다
func _turn(b: int, q: Quaternion) -> void:
	var g := sk.get_bone_global_pose(b)
	var pr := sk.get_bone_parent(b)
	var pg := sk.get_bone_global_pose(pr).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, (pg.inverse() * q * g.basis.get_rotation_quaternion()).normalized())

func _look(dy: float, pt: float, ahead: float) -> void:
	dy = clampf(dy, -1.45, 1.45)
	for n in LOOK:
		var k: float = LOOK[n]
		var q := Quaternion(Vector3.UP, dy * k)
		# 고개를 숙이고 드는 축: 지금 고개가 향한 쪽의 옆
		var side := Vector3.RIGHT.rotated(Vector3.UP, dy)
		_turn(bone[B + n], Quaternion(side, -pt * k * (1.0 if n in ["C_Neck", "C_Head"] else 0.45)) * q)
	# 서 있는 동작에 섞인 고갯짓을 걷어 내고, 적힌 시선과 맞춘다 (목이 절반, 머리가 나머지)
	var goal := Vector3(sin(dy) * cos(pt), sin(pt), cos(dy) * cos(pt))
	_turn(bone[B + "C_Neck"], Quaternion().slerp(Quaternion(_head_fwd(), goal), 0.5))
	_turn(bone[B + "C_Head"], Quaternion().slerp(Quaternion(_head_fwd(), goal), 0.92))
	var hd := sk.get_bone_global_pose(bone[B + "C_Head"])
	for s in ["L", "R"]:
		var b: int = bone["J_Adj_%s_FaceEye" % s]
		sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion())
		var ey := clampf(ahead * 0.5, -0.13, 0.13)
		var ep := 0.0
		if gaze != null and gaze_k > 0.0:
			var at := sk.global_transform * (hd * sk.get_bone_rest(b).origin)
			var rest_fwd := (sk.global_basis * _head_fwd()).normalized()
			var to := ((gaze as Vector3) - at).normalized()
			var l := (sk.global_basis.inverse() * to).normalized()
			var f := (sk.global_basis.inverse() * rest_fwd).normalized()
			ey = lerpf(ey, clampf(atan2(l.x, l.z) - atan2(f.x, f.z), -0.15, 0.15), gaze_k)
			ep = lerpf(ep, clampf(asin(l.y) - asin(f.y), -0.12, 0.12), gaze_k)
		_turn(b, Quaternion(Vector3.UP, ey) * Quaternion(Vector3.RIGHT, -ep))

# 고개가 향한 쪽 (뼈대 공간)
func _head_fwd() -> Vector3:
	var h: int = bone[B + "C_Head"]
	return (sk.get_bone_global_pose(h).basis * sk.get_bone_global_rest(h).basis.inverse() * Vector3(0, 0, 1)).normalized()

func eye_pos() -> Vector3:
	return sk.global_transform * ((sk.get_bone_global_pose(bone["J_Adj_L_FaceEye"]).origin + sk.get_bone_global_pose(bone["J_Adj_R_FaceEye"]).origin) * 0.5)

# 오른손을 문손잡이로: 위팔과 아래팔 두 마디를 맞춘다
func _arm(k: float) -> void:
	var up: int = bone[B + "R_UpperArm"]
	var lo: int = bone[B + "R_LowerArm"]
	var hn: int = bone[B + "R_Hand"]
	var a := sk.get_bone_global_pose(up).origin
	var e := sk.get_bone_global_pose(lo).origin
	var w := sk.get_bone_global_pose(hn).origin
	var goal := w.lerp(sk.global_transform.affine_inverse() * reach_at, k)
	var l1 := a.distance_to(e)
	var l2 := e.distance_to(w)
	var dir := goal - a
	var r := clampf(dir.length(), 0.05, (l1 + l2) * 0.995)
	dir = dir.normalized()
	var pole := (Vector3(-0.55, -1.0, -0.25) - dir * Vector3(-0.55, -1.0, -0.25).dot(dir)).normalized()
	var ca := clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0)
	var el := a + dir * l1 * ca + pole * l1 * sqrt(1.0 - ca * ca)
	_turn(up, Quaternion((e - a).normalized(), (el - a).normalized()))
	e = sk.get_bone_global_pose(lo).origin
	w = sk.get_bone_global_pose(hn).origin
	_turn(lo, Quaternion((w - e).normalized(), (a + dir * r - e).normalized()))
	# 손끝은 앞으로 조금 세운다
	var hb := sk.get_bone_global_pose(hn)
	var mid := sk.get_bone_global_pose(bone[B + "R_Middle1"]).origin
	_turn(hn, Quaternion().slerp(Quaternion((mid - hb.origin).normalized(), Vector3(0.12, 0.10, 1.0).normalized()), k))

# 머리카락: 단발이라 거의 머리에 붙어 움직이고, 끝만 살짝 늦게 따라온다
const HAIR_FOLLOW := 0.80            # 머리가 움직인 만큼 바로 따라가는 정도
const HAIR_MAX := 0.075              # 마디 하나가 제자리에서 벗어나는 한계 (라디안)
var hair_off := 0.0                  # 확인용: 가장 크게 벗어난 마디
func _hair(delta: float) -> void:
	var g := sk.global_transform
	hair_off = 0.0
	for h in hair:
		var b: int = h[0]
		var pr := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(pr)
		var base := pg * sk.get_bone_rest(b)
		var o := g * base.origin
		var tip0: Vector3 = g * (base * h[1])
		var ln := o.distance_to(tip0)
		if (h[2] as Vector3) == Vector3.INF:
			h[2] = Vector3.ZERO      # 벗어난 만큼
			h[3] = Vector3.ZERO      # 그 빠르기
			h[4] = tip0
		var off: Vector3 = h[2] - (tip0 - h[4]) * (1.0 - HAIR_FOLLOW)
		h[4] = tip0
		# 감쇠를 넉넉히 준 용수철: 한 번 따라오고 멈춘다. 출렁이지 않는다
		var sub := 4
		var v: Vector3 = h[3]
		for i in sub:
			var dt := delta / sub
			v += (-off * 190.0 - v * 27.0) * dt
			off += v * dt
		off = off.limit_length(ln * HAIR_MAX)
		h[2] = off
		h[3] = v
		var d0 := (g.basis.inverse() * (tip0 - o)).normalized()
		var d1 := (g.basis.inverse() * (tip0 + off - o)).normalized()
		hair_off = maxf(hair_off, d0.angle_to(d1))
		sk.set_bone_pose_rotation(b, (pg.basis.get_rotation_quaternion().inverse() * Quaternion(d0, d1) * base.basis.get_rotation_quaternion()).normalized())

func _face(delta: float) -> void:
	blink_in -= delta
	if blink_in <= 0.0 and not no_blink:
		_bk = 0.001
		blink_in = randf_range(2.4, 5.2)
	if _bk > 0.0:
		_bk += delta
		shape("blink", smoothstep(0.0, 0.07, _bk) * (1.0 - smoothstep(0.10, 0.24, _bk)))
		if _bk > 0.26:
			_bk = 0.0
			shape("blink", 0.0)
