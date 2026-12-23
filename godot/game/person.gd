# 사람 하나. 걸음은 걸은 거리에 맞춰 돌리고(발이 미끄러지지 않게), 고개는 볼 것을 따르고, 말할 때 입이 움직인다.
# 머리카락은 거의 머리에 붙어 움직인다. 이동은 place.gd의 길 찾기를 쓴다
class_name Person
extends Node3D

const B := "J_Bip_"
const LOOK := {"C_Chest": 0.10, "C_UpperChest": 0.16, "C_Neck": 0.32, "C_Head": 0.42}

const GRIP := Transform3D(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(-0.078, -0.052, -0.055))   # 오른손에 캔이나 병을 쥔 자리

signal arrived
signal foot(at: Vector3)

var g                                # game.gd
var key := ""
var sk: Skeleton3D
var face: MeshInstance3D
var an := {}                         # 이름 → Animation
var tr := {}                         # 이름 → {뼈: 회전 트랙}
var hipt := {}                       # 이름 → 골반 위치 트랙
var hip := -1
var bone := {}
var hair: Array = []
var stride := 1.4
var shapes := {}                     # 있는 표정

var at := Vector3.ZERO               # 선 자리
var yaw := 0.0                       # 몸이 향한 쪽 (0 = -z)
var pose := "idle"                   # idle | sit
var lift := 0.0                      # 앉았을 때 높이 맞춤
var sit_k := 0.0                     # 0 섰다 1 앉았다
var way := PackedVector3Array()
var speed := 1.0
var eyes_on: Variant = null          # 볼 자리 (Vector3) 또는 Callable
var turn_to: Variant = null          # 서서 몸을 돌릴 쪽 (각도)
var follow := true                   # 볼 것이 옆으로 가면 몸도 따라 돈다
var step_snd := ""                   # 발소리
var step_db := -12.0
var solid := true

var phase := 0.0
var wk := 0.0
var tt := randf() * 5.0
var _v := 0.0
var _dy := 0.0
var _pt := 0.0
var _turning := false
var talk := 0.0                      # 말하는 남은 시간
var _mouth := 0.0
var mood := {}                       # 표정 목표 {모양: 세기}
var _now := {}
var _bk := 0.0
var blink_in := 2.0
# 팔: 오른손 또는 왼손을 자리로 뻗는다
var arm := {"L": [0.0, 0.0, Vector3.ZERO], "R": [0.0, 0.0, Vector3.ZERO]}   # [지금, 목표, 자리(몸 기준)]
var wave := 0.0
var held: Node3D                     # 손에 든 것
var blob: MeshInstance3D             # 발밑 그늘
var held_side := "R"
var held_xf := Transform3D()

func setup(game, k: String, n: Node3D, layer: int) -> void:
	g = game
	key = k
	name = k
	add_child(n)
	sk = n.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	ap.active = false
	for i in sk.get_bone_count():
		bone[sk.get_bone_name(i)] = i
	hip = bone[B + "C_Hips"]
	for a in ["walk", "idle", "sit"]:
		var x := ap.get_animation(a)
		an[a] = x
		tr[a] = {}
		for t in x.get_track_count():
			var nm := String(x.track_get_path(t)).get_slice(":", 1)
			if not bone.has(nm):
				continue
			if x.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				tr[a][bone[nm]] = t
			elif x.track_get_type(t) == Animation.TYPE_POSITION_3D and bone[nm] == hip:
				hipt[a] = t
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.layers = layer
		if String(mi.name).ends_with("_FACE"):
			face = mi
			for i in (mi.mesh as ArrayMesh).get_blend_shape_count():
				shapes[String((mi.mesh as ArrayMesh).get_blend_shape_name(i))] = true
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).begins_with("HR"):
			var ch := sk.get_bone_children(i)
			var tip: Vector3 = sk.get_bone_rest(ch[0]).origin if ch.size() else sk.get_bone_rest(i).origin.normalized() * 0.05
			hair.append([i, tip, Vector3.INF, Vector3.ZERO, Vector3.ZERO])
	stride = _measure()
	blob = MeshInstance3D.new()
	blob.mesh = _blob()
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blob)
	if key == "isul":
		mood = {"mouth_down": 0.35}

static var _bm: PlaneMesh

static func _blob() -> PlaneMesh:
	if _bm == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(0, 0, 0, 0.62))
		gr.set_color(1, Color(0, 0, 0, 0.0))
		gr.add_point(0.45, Color(0, 0, 0, 0.36))
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.98, 0.5)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = t
		_bm = PlaneMesh.new()
		_bm.size = Vector2(0.80, 0.68)
		_bm.material = m
	return _bm

func set_layer(l: int) -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mi.layers = l

# 걷기 동작 한 바퀴에 나아가는 거리: 땅을 디딘 발이 뒤로 밀리는 빠르기로 잰다
func _measure() -> float:
	var lf: int = bone[B + "L_Foot"]
	var rf: int = bone[B + "R_Foot"]
	var n := 48
	var lz: Array = []
	wk = 1.0
	for i in n + 1:
		phase = fmod(float(i) / n, 1.0)
		_pose()
		var a := sk.get_bone_global_pose(lf).origin
		var b := sk.get_bone_global_pose(rf).origin
		lz.append([a, b])
	var sum := 0.0
	var cnt := 0
	for i in n:
		var a: Vector3 = lz[i][0]
		var b: Vector3 = lz[i][1]
		var j := 0 if a.y < b.y else 1
		var d: float = lz[i][j].z - lz[i + 1][j].z
		if d > 0.0:
			sum += d
			cnt += 1
	wk = 0.0
	phase = 0.0
	return clampf(sum / maxi(1, cnt) * n * sk.global_basis.get_scale().z if is_inside_tree() else sum / maxi(1, cnt) * n, 0.8, 1.9)

# ---------- 시키는 것 ----------
func put(p: Vector3, y: float) -> void:
	at = p
	yaw = y
	way = PackedVector3Array()
	turn_to = null
	_dy = 0.0
	_pt = 0.0
	wk = 0.0
	sit_k = 1.0 if pose == "sit" else 0.0
	for h in hair:
		h[2] = Vector3.INF
	_place()

# 자리까지 걷는다. await p.go(...)로 기다린다
func go(p: Vector3, sp := 1.0, end_yaw: Variant = null) -> void:
	way = g.place.path(at, p)
	for i in way.size():
		way[i].y -= Place.SINK
	speed = sp
	turn_to = null
	if way.size() < 2:
		way = PackedVector3Array()
	if not way.is_empty():
		await arrived
	turn_to = end_yaw

func stop() -> void:
	if not way.is_empty():
		way = PackedVector3Array()
		arrived.emit()

func walking() -> bool:
	return not way.is_empty()

func reach(side: String, k: float, p := Vector3.INF) -> void:
	arm[side][1] = k
	if p != Vector3.INF:
		arm[side][2] = p

func feel(d: Dictionary) -> void:
	mood = d

func hold(n: Node3D, side: String, xf: Transform3D) -> void:
	held = n
	held_side = side
	held_xf = xf

func eye_pos() -> Vector3:
	return sk.global_transform * ((sk.get_bone_global_pose(bone["J_Adj_L_FaceEye"]).origin + sk.get_bone_global_pose(bone["J_Adj_R_FaceEye"]).origin) * 0.5)

func hand_pos(side: String) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(bone[B + side + "_Hand"]).origin

# ---------- 프레임마다 ----------
func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	tt += delta
	sit_k = move_toward(sit_k, 1.0 if pose == "sit" else 0.0, delta / 0.85)
	var tgt: Variant = eyes_on.call() if eyes_on is Callable else eyes_on
	var here := at
	var want := yaw
	var sp := 0.0
	if not way.is_empty():
		var left := _left()
		sp = speed * clampf(left / 0.45, 0.25, 1.0)
		_v = lerpf(_v, sp, 1.0 - exp(-delta * 6.0))
		var go_ := _v * delta
		while go_ > 0.0 and not way.is_empty():
			var d := way[0] - at
			var l := d.length()
			if l <= go_:
				at = way[0]
				go_ -= l
				way.remove_at(0)
			else:
				at += d / l * go_
				go_ = 0.0
		# 몸은 조금 앞을 향해 돈다
		var ah := _ahead(0.35) - at
		if Vector2(ah.x, ah.z).length() > 0.02:
			want = atan2(-ah.x, -ah.z)
		if way.is_empty():
			arrived.emit()
			if not is_inside_tree():
				return
	else:
		_v = lerpf(_v, 0.0, 1.0 - exp(-delta * 9.0))
		if turn_to != null:
			want = float(turn_to)
		elif follow and tgt != null and pose != "sit":
			var d2: Vector3 = tgt - at
			var w2 := atan2(-d2.x, -d2.z)
			var df := absf(wrapf(w2 - yaw, -PI, PI))
			if df > 0.75: _turning = true
			elif df < 0.12: _turning = false
			if _turning:
				want = w2
	var y0 := yaw
	yaw = wrapf(yaw + wrapf(want - yaw, -PI, PI) * (1.0 - exp(-delta * 4.6)), -PI, PI)
	var spin := absf(wrapf(yaw - y0, -PI, PI))
	var moved := Vector2(at.x - here.x, at.z - here.z).length()
	wk = lerpf(wk, clampf(maxf(moved / delta / 0.55, spin / delta / 2.6 * 0.55), 0.0, 1.0) if pose != "sit" else 0.0, 1.0 - exp(-delta * 8.0))
	var p0 := phase
	phase = fposmod(phase + (moved + spin * 0.16) / stride, 1.0)
	if wk > 0.3 and int(p0 * 2.0 + 0.55) != int(phase * 2.0 + 0.55):
		foot.emit(at)
		if step_snd != "":
			g.sfx.play(step_snd, step_db, at, "Hall" if g.place.key == "villa" else "Out")
	_place()
	_pose()
	# 고개
	var dy := 0.0
	var pt := 0.0
	if tgt != null:
		var to: Vector3 = tgt - (global_position + Vector3(0, 1.45 if pose != "sit" else 1.1, 0))
		dy = wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI)
		pt = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.7, 0.55)
		if absf(dy) > 1.9:
			dy = 0.0
			pt = 0.0
		dy = clampf(dy, -1.15, 1.15)
	_dy = lerpf(_dy, dy, 1.0 - exp(-delta * 5.0))
	_pt = lerpf(_pt, pt, 1.0 - exp(-delta * 5.0))
	_look(_dy, _pt)
	for s in ["L", "R"]:
		var q: Array = arm[s]
		q[0] = move_toward(q[0], q[1], delta * 2.4)
		if q[0] > 0.001:
			var p: Vector3 = q[2]
			if s == "R" and wave > 0.0:
				p.x += sin(tt * 9.0) * 0.07 * wave
			_arm(s, smoothstep(0.0, 1.0, q[0]), p)
	_hair(delta)
	_face(delta)
	if held:
		# 팔을 옆으로 편 기본 자세의 축으로 잡은 자리
		var hb: int = bone[B + held_side + "_Hand"]
		var hp := sk.get_bone_global_pose(hb)
		held.global_transform = sk.global_transform.orthonormalized() * Transform3D((hp.basis * sk.get_bone_global_rest(hb).basis.inverse()).orthonormalized(), hp.origin) * held_xf

func _left() -> float:
	var s := 0.0
	var a := at
	for p in way:
		s += a.distance_to(p)
		a = p
	return s

func _ahead(d: float) -> Vector3:
	var a := at
	for p in way:
		var l := a.distance_to(p)
		if l >= d:
			return a.lerp(p, d / l)
		d -= l
		a = p
	return a

func _place() -> void:
	position = at + Vector3(0, lift * smoothstep(0.0, 1.0, sit_k), 0)
	rotation.y = yaw + PI
	# 계단에서는 그늘을 지운다 (디딤판을 뚫고 나온다)
	if is_inside_tree() and g.place:
		var f := Vector3(sin(yaw), 0, cos(yaw)) * 0.3
		var a: Vector3 = g.place.ground(at + f)
		var b2: Vector3 = g.place.ground(at - f)
		blob.visible = absf(a.y - b2.y) < 0.07 and absf(a.y - at.y) < 0.2
		blob.position.y = at.y - position.y + 0.014

func _pose() -> void:
	var wa: Animation = an["walk"]
	var tb := phase * wa.length
	var wts: Dictionary = tr["walk"]
	var e := smoothstep(0.0, 1.0, sit_k)
	var h := Vector3.ZERO
	for st in ["idle", "sit"]:
		var w := (1.0 - e) if st == "idle" else e
		if w <= 0.0:
			continue
		var ia: Animation = an[st]
		var ti := fposmod(tt, ia.length)
		var kk := smoothstep(0.0, 1.0, clampf((ti - (ia.length - 0.8)) / 0.8, 0.0, 1.0))
		var its: Dictionary = tr[st]
		var over: bool = st == "sit" and w < 1.0
		for b in its:
			var q: Quaternion = ia.rotation_track_interpolate(its[b], ti)
			if kk > 0.0:
				q = q.slerp(ia.rotation_track_interpolate(its[b], 0.0), kk)
			if over:
				q = sk.get_bone_pose_rotation(b).slerp(q, e)
			if wk > 0.002 and wts.has(b):
				q = q.slerp(wa.rotation_track_interpolate(wts[b], tb), wk)
			sk.set_bone_pose_rotation(b, q)
		h += ia.position_track_interpolate(hipt[st], ti).lerp(ia.position_track_interpolate(hipt[st], 0.0), kk) * w
	sk.set_bone_pose_position(hip, h.lerp(wa.position_track_interpolate(hipt["walk"], tb), wk))

func _turn(b: int, q: Quaternion) -> void:
	var gp := sk.get_bone_global_pose(b)
	var pg := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, (pg.inverse() * q * gp.basis.get_rotation_quaternion()).normalized())

func _look(dy: float, pt: float) -> void:
	for n in LOOK:
		var k: float = LOOK[n]
		var side := Vector3.RIGHT.rotated(Vector3.UP, dy)
		_turn(bone[B + n], Quaternion(side, -pt * k * (1.0 if n in ["C_Neck", "C_Head"] else 0.45)) * Quaternion(Vector3.UP, dy * k))
	var goal := Vector3(sin(dy) * cos(pt), sin(pt), cos(dy) * cos(pt))
	_turn(bone[B + "C_Neck"], Quaternion().slerp(Quaternion(_head_fwd(), goal), 0.5))
	_turn(bone[B + "C_Head"], Quaternion().slerp(Quaternion(_head_fwd(), goal), 0.9))

func _head_fwd() -> Vector3:
	var h: int = bone[B + "C_Head"]
	return (sk.get_bone_global_pose(h).basis * sk.get_bone_global_rest(h).basis.inverse() * Vector3(0, 0, 1)).normalized()

# 손을 몸 기준 자리 p로 (앞 +z, 사람의 왼쪽 +x)
func _arm(s: String, k: float, p: Vector3) -> void:
	var up: int = bone[B + s + "_UpperArm"]
	var lo: int = bone[B + s + "_LowerArm"]
	var hn: int = bone[B + s + "_Hand"]
	var a := sk.get_bone_global_pose(up).origin
	var e := sk.get_bone_global_pose(lo).origin
	var w := sk.get_bone_global_pose(hn).origin
	var goal := w.lerp(p, k)
	var l1 := a.distance_to(e)
	var l2 := e.distance_to(w)
	var dir := goal - a
	var r := clampf(dir.length(), 0.05, (l1 + l2) * 0.985)
	dir = dir.normalized()
	var x := 0.55 if s == "L" else -0.55
	var pv := Vector3(x, -1.0, -0.25)
	var pole := (pv - dir * pv.dot(dir)).normalized()
	var ca := clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0)
	var el := a + dir * l1 * ca + pole * l1 * sqrt(1.0 - ca * ca)
	_turn(up, Quaternion((e - a).normalized(), (el - a).normalized()))
	e = sk.get_bone_global_pose(lo).origin
	w = sk.get_bone_global_pose(hn).origin
	_turn(lo, Quaternion((w - e).normalized(), (a + dir * r - e).normalized()))
	# 손목은 아래팔을 따라 곧게
	var hb := sk.get_bone_global_pose(hn).origin
	var mid := sk.get_bone_global_pose(bone[B + s + "_Middle1"]).origin
	_turn(hn, Quaternion().slerp(Quaternion((mid - hb).normalized(), (hb - e).normalized().lerp(Vector3(0, 1, 0) if wave > 0.0 and s == "R" else (hb - e).normalized(), 0.6).normalized()), k))

const HAIR_FOLLOW := 0.80
const HAIR_MAX := 0.075
func _hair(delta: float) -> void:
	var gx := sk.global_transform
	for h in hair:
		var b: int = h[0]
		var pg := sk.get_bone_global_pose(sk.get_bone_parent(b))
		var base := pg * sk.get_bone_rest(b)
		var o := gx * base.origin
		var tip0: Vector3 = gx * (base * h[1])
		if (h[2] as Vector3) == Vector3.INF:
			h[2] = Vector3.ZERO
			h[3] = Vector3.ZERO
			h[4] = tip0
		var off: Vector3 = h[2] - (tip0 - h[4]) * (1.0 - HAIR_FOLLOW)
		h[4] = tip0
		var v: Vector3 = h[3]
		for i in 4:
			var dt := delta / 4.0
			v += (-off * 190.0 - v * 27.0) * dt
			off += v * dt
		off = off.limit_length(o.distance_to(tip0) * HAIR_MAX)
		h[2] = off
		h[3] = v
		var inv := gx.basis.inverse()
		var d0 := (inv * (tip0 - o)).normalized()
		var d1 := (inv * (tip0 + off - o)).normalized()
		sk.set_bone_pose_rotation(b, (pg.basis.get_rotation_quaternion().inverse() * Quaternion(d0, d1) * base.basis.get_rotation_quaternion()).normalized())

func _face(delta: float) -> void:
	if face == null:
		return
	blink_in -= delta
	if blink_in <= 0.0:
		_bk = 0.001
		blink_in = randf_range(2.4, 5.2)
	var want := mood.duplicate()
	if _bk > 0.0:
		_bk += delta
		want["blink"] = smoothstep(0.0, 0.07, _bk) * (1.0 - smoothstep(0.10, 0.24, _bk))
		if _bk > 0.26:
			_bk = 0.0
	talk = maxf(0.0, talk - delta)
	if talk > 0.0:
		var m := absf(sin(tt * 8.3)) * (0.55 + 0.45 * sin(tt * 3.1)) * minf(1.0, talk * 5.0)
		want["mouth_a"] = clampf(m, 0.0, 1.0) * 0.42
		want["mouth_down"] = float(want.get("mouth_down", 0.0)) * 0.4
	for s in shapes:
		var a: float = _now.get(s, 0.0)
		var b2: float = want.get(s, 0.0)
		var v := b2 if s == "blink" else lerpf(a, b2, 1.0 - exp(-delta * (22.0 if s == "mouth_a" else 7.0)))
		if absf(v - a) > 0.0005 or (v == 0.0 and a != 0.0):
			_now[s] = v
			face.set("blend_shapes/" + s, v)
