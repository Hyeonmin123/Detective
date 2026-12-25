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
var cloth := -12.0                   # 걸을 때 옷이 스치는 크기
var keys := false                    # 허리춤에 열쇠 꾸러미를 찼다
var _nth := 0
var solid := true
var gap := 0.42          # 이보다 가까이 있으면 내가 비켜선다

var phase := 0.0
var wk := 0.0
var tt := randf() * 5.0
var _v := 0.0
var _dy := 0.0
var _pt := 0.0
var _turning := false
var talk := 0.0                      # 말하는 남은 시간
var voice: Array = []                # 목소리의 크기 (한 칸에 0.05초). 입이 이대로 벌어진다
var voice_t := 0.0
var _mouth := 0.0
var mood := {}                       # 표정 목표 {모양: 세기}
var _now := {}
var _bk := 0.0
var blink_in := 2.0
# 팔: 오른손 또는 왼손을 자리로 뻗는다
var arm := {"L": [0.0, 0.0, Vector3.ZERO], "R": [0.0, 0.0, Vector3.ZERO]}   # [지금, 목표, 자리(몸 기준)]
var wave := 0.0
var palm := 0.0                 # 1이면 손끝을 위로 세우고 손바닥을 앞으로 편다 (유리 짚기)
var stoop := 0.0                     # 허리를 앞으로 굽힌 각도
var held: Node3D                     # 손에 든 것
# 계단 걸음: 발마다 디딜 단을 정해 거기에 붙여 두고, 골반은 디딘 발을 따라 오르내린다
var st_k := 0.0                      # 0 평지 걸음 1 계단 걸음
var st_dir := 0.0                    # 오르면 1, 내려가면 -1
var stair_speed := 0.46
var rail := false                    # 난간을 짚는다
var ph0 := 0.0                       # 걷기 동작에서 왼발을 떼는 때
var soles := {"L": {}, "R": {}}      # {at, from, to, k, up, yaw}
var _by := 0.0
var _drop := 0.0
var _railed := ""
var ankle0 := Vector3.ZERO           # 바로 섰을 때 발목과 발가락 관절 자리
var ball0 := Vector3.ZERO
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
	ankle0 = sk.get_bone_global_rest(bone[B + "L_Foot"]).origin
	ball0 = sk.get_bone_global_rest(bone[B + "L_ToeBase"]).origin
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

var auto_layer := false              # 방을 드나들면 그 방의 빛을 받게 겹을 바꾼다
var _layer := 0

func layer_to(l: int) -> void:
	if l != _layer:
		set_layer(l)

func set_layer(l: int) -> void:
	_layer = l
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
	var back := 1e9
	for i in n:
		if (lz[i][0] as Vector3).z < back:
			back = (lz[i][0] as Vector3).z
			ph0 = float(i) / n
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
	st_k = 0.0
	_drop = 0.0
	soles = {"L": {}, "R": {}}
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

var hand_to := {}                    # 손 → [손끝 방향, 손바닥 방향, 구부린 만큼]. 팔을 뻗은 만큼만 듣는다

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

# 발을 디딜 때 나는 소리. 네 걸음에 한 번 옷이 스치고, 열쇠를 찬 사람은 짤랑거린다
func _step(p: Vector3) -> void:
	if step_snd == "":
		return
	var out := "Hall" if g.place.key in ["villa", "basement"] else ("Room" if g.place.key in ["home", "bus"] else "Out")
	g.sfx.play(step_snd, step_db, p, out)
	_nth += 1
	if _nth % 4 == 2:
		g.sfx.play("rustle", cloth, p + Vector3(0, 1.0, 0), out)
	if keys and _nth % 2 == 0:
		g.sfx.play("pocket", -11.0, p + Vector3(0, 0.95, 0), out)

# 말을 꺼낼 때 몸을 움직이는 소리
func stir() -> void:
	if walking():
		return
	g.sfx.play("rustle", cloth - 3.0, global_position + Vector3(0, 1.1, 0))
	if keys and randi() % 3 == 0:
		g.sfx.play("pocket", -15.0, global_position + Vector3(0, 0.95, 0))

# 하던 말을 멈춘다
func hush() -> void:
	voice = []
	talk = 0.0

func mouth_pos() -> Vector3:
	return eye_pos() - Vector3(0, 0.07, 0)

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
		late = _lag() if st_k > 0.3 else 0.0
		sp = lerpf(speed, minf(speed, stair_speed), st_k) * clampf(left / 0.45, 0.25, 1.0) * (0.3 if late > 0.0 else 1.0)
		_v = lerpf(_v, sp, 1.0 - exp(-delta * 6.0))
		var go_ := _v * delta
		while go_ > 0.0 and not way.is_empty():
			var d := way[0] - at
			var l := maxf(Vector2(d.x, d.z).length(), 0.0001)        # 계단에서도 빠르기가 고르게 평면 거리로 잰다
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
		elif follow and tgt != null and pose != "sit" and st_k < 0.5:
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
	_on_stairs(delta)
	phase = fposmod(phase + maxf((moved + spin * 0.16 * (1.0 - st_k)) / lerpf(stride, 0.56, st_k), stair_speed * delta / 0.56 if late > 0.0 and not way.is_empty() else 0.0), 1.0)
	if wk > 0.3 and st_k < 0.5 and int(p0 * 2.0 + 0.55) != int(phase * 2.0 + 0.55):
		foot.emit(at)
		_step(at)
	_place()
	_pose()
	if stoop != 0.0:
		for q in [["C_Spine", 0.45], ["C_Chest", 0.35], ["C_UpperChest", 0.20]]:
			_turn(bone[B + q[0]], Quaternion(Vector3.RIGHT, stoop * q[1]))
	if st_k > 0.001:
		_climb(delta)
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
	elif st_k > 0.0 and st_dir < 0.0 and not way.is_empty():
		pt = -0.42 * st_k                 # 디딜 단을 내려다본다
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
			if hand_to.has(s):
				var t: Array = hand_to[s]
				_hand_to(s, smoothstep(0.0, 1.0, q[0]), t[0], t[1], t[2])
	_hair(delta)
	_face(delta)
	if held != null and not is_instance_valid(held):
		held = null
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
	if st_k > 0.0:
		position.y = lerpf(position.y, _by, st_k)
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
	var ww := wk * lerpf(1.0, 0.5, st_k)          # 계단에서는 팔을 덜 흔든다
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
			if ww > 0.002 and wts.has(b):
				q = q.slerp(wa.rotation_track_interpolate(wts[b], tb), ww)
			sk.set_bone_pose_rotation(b, q)
		h += ia.position_track_interpolate(hipt[st], ti).lerp(ia.position_track_interpolate(hipt[st], 0.0), kk) * w
	sk.set_bone_pose_position(hip, h.lerp(wa.position_track_interpolate(hipt["walk"], tb), ww))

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
	if palm > 0.0:
		var sg := 1.0 if s == "L" else -1.0
		var up_ := Vector3(sg * 0.22, 1.0, 0.0).normalized()
		_turn(hn, Quaternion().slerp(Quaternion(_hand_dir(s, hn), up_), palm * k))
		var i1 := sk.get_bone_global_pose(bone[B + s + "_Index1"]).origin
		var l1_ := sk.get_bone_global_pose(bone[B + s + "_Little1"]).origin
		var side := (i1 - l1_)
		side = (side - up_ * side.dot(up_)).normalized()
		var want := Vector3(-sg, 0, 0)          # 손바닥이 앞을 보면 검지는 몸 안쪽
		want = (want - up_ * want.dot(up_)).normalized()
		_turn(hn, Quaternion(up_, side.signed_angle_to(want, up_) * palm * k))

# 손끝이 f를, 손바닥이 n을 보게 돌리고 손가락을 c만큼 구부린다 (세상 기준 방향)
func _hand_to(s: String, k: float, f: Vector3, n: Vector3, c: float) -> void:
	var hn: int = bone[B + s + "_Hand"]
	var inv := sk.global_basis.inverse()
	f = (inv * f).normalized()
	n = inv * n
	n = (n - f * n.dot(f)).normalized()
	var sd := n.cross(f) if s == "L" else f.cross(n)
	var f0 := _hand_dir(s, hn)
	var s0 := sk.get_bone_global_pose(bone[B + s + "_Index1"]).origin - sk.get_bone_global_pose(bone[B + s + "_Little1"]).origin
	s0 = (s0 - f0 * s0.dot(f0)).normalized()
	var q := (Basis(f, sd, f.cross(sd)) * Basis(f0, s0, f0.cross(s0)).inverse()).get_rotation_quaternion()
	_turn(hn, Quaternion().slerp(q, k))
	var ax := f.cross(n)
	for fi in ["Index", "Middle", "Ring", "Little"]:
		for j in 3:
			_turn(bone[B + s + "_" + fi + str(j + 1)], Quaternion(ax, c * k * [0.75, 0.9, 0.6][j]))

func _hand_dir(s: String, hn: int) -> Vector3:
	return (sk.get_bone_global_pose(bone[B + s + "_Middle1"]).origin - sk.get_bone_global_pose(hn).origin).normalized()

# ---------- 계단 ----------
const SWING := 0.42                   # 한 바퀴에서 발이 떠 있는 동안

# 계단 위의 몸 높이: 단 가운데에 섰을 때 그 단의 높이가 되는 곧은 선
static func _line(f: Array, u: float) -> float:
	return f[4] + clampf(u + 0.5, 0.0, f[5]) * f[7]

func _on_stairs(delta: float) -> void:
	var s: Array = g.place.stair(at, 0.9) if g.place and pose != "sit" else []
	st_k = move_toward(st_k, 1.0 if s.size() else 0.0, delta / 0.28)
	if s.is_empty():
		_by = lerpf(_by, at.y, 1.0 - exp(-delta * 9.0))
		if st_k <= 0.0:
			soles = {"L": {}, "R": {}}
		return
	var y := _line(s[0], s[1])
	if soles["L"].is_empty():
		_by = at.y
	_by = lerpf(_by, y, 1.0 - exp(-delta * 16.0))
	if not way.is_empty():
		var a := _ahead(0.5)
		if absf(a.x - at.x) > 0.02:
			st_dir = signf((a.x - at.x) * float(s[0][1]))
		# 몸이 단 가운데를 조금 지날 때 그 단을 디딘 다리가 곧게 서도록 걸음의 때를 맞춘다
		var w: float = s[1] * st_dir
		var want := 0.71 + (w - floorf(w) - 0.5 - (0.26 if st_dir < 0.0 else 0.10)) * 0.5
		var e := wrapf(want - (phase - ph0), -0.25, 0.25)
		phase = fposmod(phase + e * (1.0 - exp(-delta * 5.0)) * st_k * wk * (1.0 - late), 1.0)

# 디딘 발이 몸보다 얼마나 뒤처졌는지 (1이면 한 단). 뒤처지면 몸이 기다리고 발만 먼저 내려간다
var late := 0.0
func _lag() -> float:
	var f := _ahead(0.3) - at
	f.y = 0.0
	if f.length() < 0.02:
		return 0.0
	var m := INF
	for side in ["L", "R"]:
		var o: Dictionary = soles[side]
		if o.is_empty() or o["up"]:
			continue
		var c := fposmod(phase - ph0 - (0.0 if side == "L" else 0.5), 1.0)
		m = minf(m, (0.71 - c) * 0.56 - (0.26 if st_dir < 0.0 else 0.10) * 0.28 - 0.055 - (o["at"] - at).dot(f.normalized()))
	if m == INF:
		return late
	return 1.0 if m > (0.02 if late > 0.0 else 0.10) else 0.0

# side 발이 다음에 디딜 자리: 그 발로 설 때 몸이 지나갈 곳에서 가장 가까운 단의 가운데
func _foothold(side: String, c: float) -> Dictionary:
	var d := ((0.71 - c) * 2.0 - (0.26 if st_dir < 0.0 else 0.10)) * 0.28
	var b := _ahead(d)
	var v := b - _ahead(maxf(0.0, d - 0.12))
	v.y = 0.0
	var fwd := v.normalized() if v.length() > 0.01 else Vector3(-sin(yaw), 0, -cos(yaw))
	var lat := fwd.cross(Vector3.UP) * (-0.085 if side == "L" else 0.085)
	var p := b + lat
	var s: Array = g.place.stair(b, 3.0)
	if s.size():
		var f: Array = s[0]
		var n := int(f[5])
		var i := floori(s[1])
		var o: Dictionary = soles["R" if side == "L" else "L"]
		var way_ := 1 if fwd.x * f[1] > 0.0 else -1
		if o.has("tread") and o["tread"] != null:
			# 두 발이 한 단씩 번갈아 디딘다
			var j: int = o["tread"]
			i = clampi(i, j, j + 1) if way_ > 0 else clampi(i, j - 1, j)
		if i >= 0 and i < n:
			p.x = f[0] + f[1] * (i + 0.5) * f[6] - fwd.x * 0.055
			p.y = f[4] + (i + 1) * f[7]
		elif i < 0:
			p.y = f[4]
			if i == -1:
				p.x = f[0] - f[1] * 0.5 * f[6]
		else:
			p.y = f[4] + n * f[7]
			if i == n:
				p.x = f[0] + f[1] * (n + 0.5) * f[6]
		return {"p": p, "tread": i, "yaw": atan2(-fwd.x, -fwd.z)}
	p.y = at.y
	return {"p": p, "tread": null, "yaw": atan2(-fwd.x, -fwd.z)}

func _climb(delta: float) -> void:
	var inv := sk.global_transform.affine_inverse()
	var goal := {}
	for side in ["L", "R"]:
		var ft: int = bone[B + side + "_Foot"]
		var clip := sk.get_bone_global_pose(ft).origin
		var c := fposmod(phase - ph0 - (0.0 if side == "L" else 0.5), 1.0)
		var o: Dictionary = soles[side]
		if o.is_empty():
			var w := sk.global_transform * clip
			var gs: Array = g.place.stair(at, 3.0)
			w.y = at.y
			var tr0: Variant = null
			if gs.size():
				var fl: Array = gs[0]
				var u: float = (w.x - fl[0]) * fl[1] / fl[6]
				tr0 = clampi(floori(u), -1, int(fl[5]))
				w.y = fl[4] + clampi(floori(u) + 1, 0, int(fl[5])) * fl[7]
			o.merge({"at": w, "from": w, "to": w, "k": 1.0, "up": false, "tread": tr0, "yaw": yaw, "to_yaw": yaw})
		if c < SWING and not way.is_empty() and not o["up"] and wk > 0.05:
			var h := _foothold(side, c)
			o["up"] = true
			o["from"] = o["at"]
			o["to"] = h["p"]
			o["tread"] = h["tread"]
			o["to_yaw"] = h["yaw"]
			o["k"] = 0.0
		if o["up"]:
			var want := c / SWING if c < SWING else 1.0
			if way.is_empty():
				want = 1.0
			o["k"] = move_toward(o["k"], maxf(o["k"], want), delta / 0.22)
			var k: float = o["k"]
			var a: Vector3 = o["from"]
			var b: Vector3 = o["to"]
			var dn := b.y < a.y - 0.02
			var x := smoothstep(0.0, 0.88, k) if dn else smoothstep(0.12, 1.0, k)
			var q := a.lerp(b, x)
			q.y = lerpf(a.y, b.y, smoothstep(0.34, 1.0, k) if dn else smoothstep(0.0, 0.62, k)) + sin(k * PI) * (0.045 if dn else 0.06)
			o["at"] = q
			o["yaw"] = lerp_angle(o["yaw"], o["to_yaw"], 1.0 - exp(-delta * 9.0))
			if k >= 1.0 and (c >= SWING or way.is_empty()):
				o["up"] = false
				o["at"] = b
				if st_k > 0.5:
					_step(b)
		# 발끝: 내려갈 때는 앞꿈치가 먼저 닿고, 뒤에 남은 발은 뒤꿈치부터 든다
		var tilt := 0.0
		var land := 0.36 if st_dir < 0.0 else 0.0
		var push := 0.62 if st_dir < 0.0 else 0.50
		if o["up"]:
			var k2: float = o["k"]
			tilt = lerpf(push, 0.18, smoothstep(0.0, 0.5, k2)) if k2 < 0.5 else lerpf(0.18, land, smoothstep(0.5, 1.0, k2))
		elif not way.is_empty() and c >= SWING:
			var t := (c - SWING) / (1.0 - SWING)
			tilt = land * (1.0 - smoothstep(0.0, 0.20, t)) + push * smoothstep(0.62, 1.0, t)
		o["tilt"] = lerpf(o.get("tilt", 0.0), tilt, 1.0 - exp(-delta * 26.0))
		var th: float = o["tilt"]
		var fw := Vector3(-sin(o["yaw"]), 0, -cos(o["yaw"]))
		var lb := ball0.z - ankle0.z
		var up := ankle0.y - ball0.y
		var an_: Vector3 = o["at"] + fw * lb + Vector3.UP * ball0.y - (fw * cos(th) - Vector3.UP * sin(th)) * lb + (Vector3.UP * cos(th) + fw * sin(th)) * up
		goal[side] = clip.lerp(inv * an_, st_k)
	# 골반: 두 다리가 닿는 높이까지 내린다
	var low := 0.03
	for side in goal:
		var a := sk.get_bone_global_pose(bone[B + side + "_UpperLeg"]).origin
		var e := sk.get_bone_global_pose(bone[B + side + "_LowerLeg"]).origin
		var w := sk.get_bone_global_pose(bone[B + side + "_Foot"]).origin
		var l := (a.distance_to(e) + e.distance_to(w)) * 0.985
		var q: Vector3 = goal[side]
		var hz := Vector2(a.x - q.x, a.z - q.z).length()
		low = maxf(low, a.y - (q.y + sqrt(maxf(0.01, l * l - hz * hz))))
	_drop = lerpf(_drop, minf(low, 0.24), 1.0 - exp(-delta * 18.0))
	var hp := sk.get_bone_pose_position(hip)
	var par := sk.get_bone_parent(hip)
	var up_l := Vector3.UP
	if par >= 0:
		up_l = sk.get_bone_global_pose(par).basis.inverse() * Vector3.UP
	var sway := Vector3.RIGHT * 0.014 * sin((phase - ph0 + 0.05) * TAU) * wk
	if par >= 0:
		sway = sk.get_bone_global_pose(par).basis.inverse() * sway
	sk.set_bone_pose_position(hip, hp - up_l * _drop * st_k - sway * st_k)
	# 내려갈 때는 몸을 조금 숙인다
	_turn(bone[B + "C_Spine"], Quaternion(Vector3.RIGHT, (0.05 if st_dir < 0.0 else 0.13) * st_k * wk))
	for side in goal:
		_leg(side, goal[side], soles[side], inv)
	_rail(delta)

func _leg(s: String, goal: Vector3, o: Dictionary, inv: Transform3D) -> void:
	var up: int = bone[B + s + "_UpperLeg"]
	var lo: int = bone[B + s + "_LowerLeg"]
	var ft: int = bone[B + s + "_Foot"]
	var a := sk.get_bone_global_pose(up).origin
	var e := sk.get_bone_global_pose(lo).origin
	var w := sk.get_bone_global_pose(ft).origin
	var l1 := a.distance_to(e)
	var l2 := e.distance_to(w)
	var dir := goal - a
	var r := clampf(dir.length(), 0.1, (l1 + l2) * 0.997)
	dir = dir.normalized()
	var pv := Vector3(0.10 if s == "L" else -0.10, 0.0, 1.0)
	var pole := (pv - dir * pv.dot(dir)).normalized()
	var ca := clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0)
	var kn := a + dir * l1 * ca + pole * l1 * sqrt(1.0 - ca * ca)
	_turn(up, Quaternion((e - a).normalized(), (kn - a).normalized()))
	e = sk.get_bone_global_pose(lo).origin
	w = sk.get_bone_global_pose(ft).origin
	_turn(lo, Quaternion((w - e).normalized(), (a + dir * r - e).normalized()))
	# 발은 디딘 단에 평평하게, 발가락은 굽힌다
	var yl := wrapf(float(o["yaw"]) - yaw, -PI, PI)
	var flat := Quaternion(Vector3.UP, yl)
	_set_rot(ft, flat * Quaternion(Vector3.RIGHT, o["tilt"]) * sk.get_bone_global_rest(ft).basis.get_rotation_quaternion(), st_k)
	var toe: int = bone[B + s + "_ToeBase"]
	_set_rot(toe, flat * Quaternion(Vector3.RIGHT, float(o["tilt"]) * 0.35) * sk.get_bone_global_rest(toe).basis.get_rotation_quaternion(), st_k)

# 뼈의 방향(골격 기준)을 q로 k만큼 맞춘다
func _set_rot(b: int, q: Quaternion, k: float) -> void:
	var pg := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
	var now := sk.get_bone_pose_rotation(b)
	sk.set_bone_pose_rotation(b, now.slerp((pg.inverse() * q).normalized(), k))

# 난간에 손을 얹고 미끄러뜨리며 걷는다
func _rail(_delta: float) -> void:
	var s: Array = g.place.stair(at, 0.0) if rail else []
	var side := ""
	if s.size() and st_k > 0.6:
		var f: Array = s[0]
		var rz: float = f[2] + 0.03 if f[1] < 0.0 else f[3] - 0.03
		var fw := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := fw.cross(Vector3.UP)
		var dz := rz - at.z
		if absf(dz) < 0.62 and absf(fw.x) > 0.8:
			side = "R" if right.z * dz > 0.0 else "L"
			var hx := at.x + fw.x * 0.20
			var u: float = (hx - f[0]) * f[1] / f[6]
			if u < -0.4 or u > f[5] + 0.2:
				side = ""
			else:
				arm[side][2] = sk.global_transform.affine_inverse() * Vector3(hx, f[4] + 0.94 + f[7] * 0.4 + u * f[7] + 0.055, rz)
	if side != _railed:
		if _railed != "":
			arm[_railed][1] = 0.0
		if side != "":
			arm[side][1] = 1.0
		_railed = side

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
	if not voice.is_empty():
		voice_t += delta
		var i := voice_t / 0.05
		if int(i) >= voice.size():
			voice = []
		else:
			var a := float(voice[int(i)]) / 9.0
			want["mouth_a"] = smoothstep(0.12, 0.95, a) * 0.52
			want["mouth_o"] = maxf(float(want.get("mouth_o", 0.0)), a * 0.20 * maxf(0.0, sin(voice_t * 9.0)))
			want["mouth_down"] = float(want.get("mouth_down", 0.0)) * 0.4
	elif talk > 0.0:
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
