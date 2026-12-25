# 내 손. 카메라에 붙은 두 팔이다. 어깨는 화면 밖에 있고, 손목을 둘 자리와 손끝 방향, 손바닥이 볼 쪽, 손가락을 굽힌 만큼을
# 정해 주면 팔이 따라간다. 물건을 들면 쥔 자세로, 무엇을 누르면 그쪽으로 뻗었다가 돌아온다 (모델: art/people/se_hand.py)
class_name Hands
extends Node3D

const B := "J_Bip_"
const F := ["Thumb", "Index", "Middle", "Ring", "Little"]
const Y := Quaternion(0, 1, 0, 0)                          # 모델은 +z를, 카메라는 -z를 본다
const SHO := Vector3(0.17, -0.25, 0.07)                    # 오른쪽 어깨 (카메라 기준)
const REACH := 0.80                                         # 어깨에서 손목까지 뻗을 수 있는 거리
const AWAY := Vector3(0.26, -0.62, -0.06)                  # 안 쓸 때 손목이 있는 곳
const BEND := [1.25, 1.55, 1.0]                            # 끝까지 굽혔을 때 마디마다의 각도

var g                                                      # game.gd (없으면 혼자 선다)
var sk: Skeleton3D
var bone := {}
var rest := {}                                             # 뼈 → 처음 자세 (모델 기준)
var len_ := {}                                             # 쪽 → [위팔, 아래팔]
var now := {}                                              # 쪽 → {p, q, c, t}: 지금 자세 (카메라 기준)
var grip := {}                                             # 쪽 → 쥔 자세 (든 물건 기준)
var held: Node3D                                           # 쥔 물건
var held_name := ""
var let := 0.0                                             # 놓은 물건을 손이 따라가는 남은 시간
var let_node: Node3D
var gest := {}                                             # 쪽 → 하는 짓 {kind, at, t}
var pin := {}                                              # 쪽 → 장면이 정한 자세 (Callable 또는 자세)
var rate := {"L": 11.0, "R": 11.0}
var tt := 0.0
var jog := 0.0                                             # 뛰는 만큼 (0~1)
var step_ph := 0.0                                         # 걸음의 박자
var lean := 0.0                                            # 손이 닿게 몸을 기울여야 하는 만큼 (m)
var sho := SHO                                             # 지금 어깨 자리 (오른쪽 기준)

func setup(n: Node3D) -> Hands:
	name = "Hands"
	add_child(n)
	n.rotation.y = PI
	sk = n.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		bone[sk.get_bone_name(i)] = i
		rest[sk.get_bone_name(i)] = sk.get_bone_global_rest(i)
	for s in ["L", "R"]:
		var a: Vector3 = rest[B + s + "_UpperArm"].origin
		var e: Vector3 = rest[B + s + "_LowerArm"].origin
		var h: Vector3 = rest[B + s + "_Hand"].origin
		len_[s] = [a.distance_to(e), e.distance_to(h)]
		now[s] = away(s)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
	visible = false
	return self

# 장소를 떠날 때 하던 것을 모두 잊는다
func clear() -> void:
	gest.clear()
	pin.clear()
	let = 0.0
	if held == null:
		for s in ["L", "R"]:
			now[s] = away(s)

func set_shoulder(p: Vector3) -> void:
	sho = p

# 손가락 끝이 있는 자리 (카메라 기준)
func tip(s: String, f: String) -> Vector3:
	return Y * sk.get_bone_global_pose(bone[B + s + "_" + f + "3_end"]).origin

func layer(l: int) -> void:
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		mi.layers = l

# ---------- 자세 ----------
# 오른손 기준으로 적는다. 왼손은 좌우를 뒤집는다. p 손목, f 손끝이 가리키는 쪽, n 손바닥이 보는 쪽
# c 굽힘 [엄지, 검지, 중지, 약지, 새끼], th 엄지 [맞섬, 모음]
static func pose(s: String, p: Vector3, f: Vector3, n: Vector3, c: Array, th := Vector2(0.5, 0.2)) -> Dictionary:
	if s == "L":
		p.x = -p.x
		f.x = -f.x
		n.x = -n.x
	return {"p": p, "q": turn(s, f, n), "c": c.duplicate(), "th": th}

# 손끝이 f, 손바닥이 n을 보게 하는 회전 (카메라 기준)
static func turn(s: String, f: Vector3, n: Vector3) -> Quaternion:
	f = f.normalized()
	n = (n - f * n.dot(f)).normalized()
	var sg := 1.0 if s == "R" else -1.0
	var m := Basis(f, n, f.cross(n) * sg)
	var m0 := Basis(Vector3(sg, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, -1))
	return (m * m0.transposed()).get_rotation_quaternion()

static func away(s: String) -> Dictionary:
	return pose(s, AWAY, Vector3(-0.15, 0.2, -1), Vector3(-0.8, -0.6, 0), [0.3, 0.3, 0.35, 0.4, 0.45])

static func mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var c := []
	for i in 5:
		c.append(lerpf(a["c"][i], b["c"][i], k))
	return {"p": (a["p"] as Vector3).lerp(b["p"], k), "q": (a["q"] as Quaternion).slerp(b["q"], k), "c": c, "th": (a["th"] as Vector2).lerp(b["th"], k)}

# ---------- 물건 쥐기 ----------
# 물건마다 쥐는 법: can 옆에서 감싼다, two 두 손으로 양옆을 받친다, edge 한쪽 모서리를 집는다, palm 손바닥에 얹는다, book 왼손에 받쳐 든다
const HOW := {"WaterBottle": "can", "Beer": "can", "Rice": "can", "Ledger": "book", "Keyring": "keys", "BoxFood": "two", "BoxParcel": "two", "HOLD_cups": "cups", "HOLD_plant": "two", "HOLD_blanket": "two",
	"HOLD_clock": "can", "HOLD_books": "two", "HOLD_photo": "edge"}

static func bounds(n: Node3D) -> AABB:
	var r := AABB()
	var first := true
	for m in ([n] as Array) + n.find_children("*", "MeshInstance3D", true, false):
		if m is MeshInstance3D and m.mesh and m.visible:
			var x := Transform3D()
			var q: Node = m
			while q != n:
				x = (q as Node3D).transform * x
				q = q.get_parent()
			var a: AABB = x * (m.mesh as Mesh).get_aabb()
			r = a if first else r.merge(a)
			first = false
	return r

# 카메라 앞 xf 자리에 든 물건을 쥔다
func hold(n: Node3D, xf: Transform3D, how := "") -> void:
	gest.clear()
	held = n
	held_name = String(n.name).rstrip("0123456789@")
	let = 0.0
	if how == "":
		how = HOW.get(held_name, "can")
	var a := bounds(n)
	var c := xf * a.get_center()
	var b := AABB(xf * a.position, Vector3.ZERO)
	for i in 8:
		b = b.expand(xf * a.get_endpoint(i))
	var hs := b.size * 0.5
	grip = {}
	match how:
		"can":                                              # 옆에서 감싸 쥔다. 손은 물건의 오른쪽 조금 앞
			var r := minf(minf(a.size.x, a.size.z) * 0.5, 0.055)
			var up := xf.basis.y.normalized()
			var d := (Vector3(0.86, 0, 0.50) - up * Vector3(0.86, 0, 0.50).dot(up)).normalized()
			var f := up.cross(d).normalized()
			f = f if f.z < 0.0 else -f
			var at := c - up * minf(a.size.y * 0.12, 0.03)
			var k := clampf(0.86 - r * 6.0, 0.42, 0.9)
			grip["R"] = pose("R", at + d * (r + 0.020) - f * 0.082, f, -d, [0.35, k, k, k + 0.03, k + 0.06], Vector2(1.05, 0.10))
		"cups":
			grip["R"] = pose("R", c + Vector3(0.075, -0.015, 0.085), Vector3(-0.15, 0.22, -1), Vector3(-1, 0.1, -0.1), [0.3, 0.45, 0.48, 0.5, 0.5], Vector2(0.95, 0.1))
			grip["L"] = pose("L", Vector3(-c.x, c.y, c.z) + Vector3(0.075, -0.015, 0.085), Vector3(-0.15, 0.22, -1), Vector3(-1, 0.1, -0.1), [0.3, 0.45, 0.48, 0.5, 0.5], Vector2(0.95, 0.1))
		"two":                                              # 두 손으로 앞쪽 아래 모서리를 받친다
			for s in ["L", "R"]:
				var x := (c.x if s == "R" else -c.x) + hs.x
				grip[s] = pose(s, Vector3(x + 0.026, b.position.y + minf(hs.y * 1.2, 0.135), b.end.z + 0.012), Vector3(-0.16, 0.10, -1), Vector3(-1, 0.30, 0.1), [0.25, 0.20, 0.24, 0.30, 0.36], Vector2(0.10, 0.45))
		"edge":                                             # 오른쪽 모서리를 엄지와 네 손가락으로 집는다
			grip["R"] = pose("R", c + Vector3(hs.x + 0.045, -hs.y - 0.015, 0.045), Vector3(-0.62, 0.62, -0.48), Vector3(-0.35, 0.25, 0.9), [0.25, 0.22, 0.25, 0.3, 0.38], Vector2(0.75, 0.15))
		"book", "keys":                                     # 왼손바닥에 얹는다. 책은 엄지로 앞을 누른다
			var nn := xf.basis.y.normalized()
			if nn.z < 0.0:
				nn = -nn
			var ff := (Vector3(0.10, 1, 0) - nn * nn.dot(Vector3(0.10, 1, 0))).normalized()
			var bk := how == "book"
			var p := c - ff * (0.115 if bk else 0.085) - nn * (a.size.y * 0.5 + (0.030 if bk else 0.026)) + Vector3(-0.062 if bk else 0.0, 0, 0)
			grip["L"] = pose("L", Vector3(-p.x, p.y, p.z), Vector3(-ff.x, ff.y, ff.z), Vector3(-nn.x, nn.y, nn.z), [0.55, 0.10, 0.08, 0.08, 0.12] if bk else [0.42, 0.40, 0.44, 0.48, 0.54], Vector2(1.15, 0.30) if bk else Vector2(0.75, 0.25))
	# 물건 기준으로 바꿔 둔다. 놓을 때 물건을 따라간다
	for s in grip:
		grip[s]["at"] = xf.affine_inverse() * (grip[s]["p"] as Vector3)
		grip[s]["rq"] = xf.basis.get_rotation_quaternion().inverse() * (grip[s]["q"] as Quaternion)

# 놓는다. 물건이 제자리로 가는 동안 손이 잠깐 따라간다
func release(n: Node3D, sec := 0.42) -> void:
	if n == null or n != held:
		held = null
		return
	let_node = held
	held = null
	let = sec

# ---------- 하는 짓 ----------
const TIMES := {"touch": [0.24, 0.24, 0.36], "pull": [0.26, 0.90, 0.42], "key": [0.34, 1.05, 0.40], "grab": [0.24, 0.20, 0.36], "knock": [0.26, 0.62, 0.36], "palm": [0.26, 0.40, 0.40], "give": [0.40, 1.10, 0.45]}

# 누른 것의 이름표로 어떤 짓인지 고른다. 손을 쓰지 않는 것이면 ""
static func kind_of(label: String) -> String:
	for q in [["냉장고", ""], ["이삿짐 들", ""], ["상자 들", ""], ["소포 들", ""], ["열쇠로", "key"], ["두드리기", "knock"], ["건네기", "give"], ["붙이기", "palm"], ["손 뻗기", ""], ["손 흔들기", ""], ["앉기", ""], ["서기", ""], ["눕기", ""], ["먹기", ""], ["쓰기", ""], ["적기", ""], ["올라가기", ""], ["내려가기", ""],
			["나가기", ""], ["내리기", ""], ["꼬리표 읽기", "touch"], ["덧칠한", "touch"], ["읽기", ""], ["문 열어 보기", "grab"], ["보기", ""], ["누르기", "touch"], ["켜기", "touch"], ["끄기", "touch"],
			["놓기", ""], ["걸기", ""], ["계산", ""], ["열", "grab"], ["닫", "grab"], ["테이프", ""], ["꺼내", "grab"], ["챙기", "grab"], ["받기", "grab"], ["들기", "grab"], ["집기", "grab"], ["넣기", "grab"], ["담기", "grab"], ["틀기", "grab"], ["뒤집기", "grab"], ["떼기", "grab"], ["들어가기", "grab"]]:
		if label.contains(q[0]):
			return q[1]
	return ""

func free_side() -> String:
	for s in ["R", "L"]:
		if not pin.has(s) and not (held and grip.has(s)) and not (let > 0.0 and grip.has(s)):
			return s
	return ""

# 세상의 자리 at으로 손을 뻗었다가 거둔다
func do(kind: String, at: Variant, side := "", hold_ := 0.0) -> void:
	var s := side if side != "" else free_side()
	if s == "" or kind == "":
		return
	var tm: Array = TIMES[kind].duplicate()
	if hold_ > 0.0:
		tm[1] = hold_
	gest[s] = {"kind": kind, "at": at, "t": 0.0, "tm": tm}

func busy(s: String) -> bool:
	return gest.has(s) or pin.has(s) or (held != null and grip.has(s))

func _gesture(s: String, q: Dictionary, cam: Transform3D) -> Dictionary:
	var w: Vector3 = q["at"].call() if q["at"] is Callable else q["at"]
	var c := cam.affine_inverse() * w
	if s == "L":
		c.x = -c.x
	var kind: String = q["kind"]
	var tm: Array = q["tm"]
	var t: float = q["t"]
	if kind == "pull" and t > float(tm[0]) + 0.3 and c.distance_to(SHO) > 0.92 and t < float(tm[0]) + float(tm[1]):      # 문이 팔 길이보다 멀어지면 놓는다
		q["t"] = float(tm[0]) + float(tm[1])
	var u := t - float(tm[0])                              # 닿은 뒤 지난 시간
	var d := c - SHO
	var tip: float = {"touch": 0.165, "grab": 0.105, "knock": 0.09, "palm": 0.045, "give": 0.12, "pull": 0.100, "key": 0.150}[kind]
	var dir := d.normalized()
	var far := minf(d.length() - tip, REACH)               # 팔이 모자라면 몸을 기울인다
	if t < float(tm[0]) + float(tm[1]) and kind != "give":
		lean = maxf(lean, minf(d.length() - tip - REACH, 0.50))
	var p := SHO + dir * far
	var close := clampf(u / 0.10, 0.0, 1.0)
	match kind:
		"touch":
			p += dir * 0.018 * sin(clampf(u / float(tm[1]), 0.0, 1.0) * PI)
			return pose(s, p, dir + Vector3(0, 0.10, 0), Vector3(-0.45, -0.9, 0), [0.75, 0.03, 0.72, 0.85, 0.92], Vector2(0.85, 0.35))
		"knock":
			var k := absf(sin(clampf(u / float(tm[1]), 0.0, 1.0) * TAU))
			p += dir * (-0.055 + 0.055 * k)
			return pose(s, p, Vector3(-0.35, 0.65, -0.70), Vector3(-0.75, -0.15, 0.35), [0.8, 0.95, 0.95, 0.95, 0.95], Vector2(1.0, 0.3))
		"pull":                                              # 손잡이를 감아쥐고 돌린 다음, 문이 움직이는 대로 따라간다
			var tw := smoothstep(0.06, 0.30, u) * 0.62 * (1.0 - smoothstep(float(tm[1]) - 0.22, float(tm[1]), u))
			var c0 := lerpf(0.20, 0.74, close) - 0.45 * smoothstep(float(tm[1]) - 0.10, float(tm[1]), u)
			return pose(s, p, dir + Vector3(-0.06, 0.10, 0), Vector3(-0.72, -0.68, 0).rotated(dir, tw), [lerpf(0.1, 0.55, close), c0, c0 + 0.03, c0 + 0.06, c0 + 0.09], Vector2(lerpf(0.35, 1.0, close), 0.1))
		"key":                                               # 열쇠를 밀어 넣고 손목을 돌린다
			var inn := smoothstep(-0.05, 0.18, u)
			var rl := smoothstep(0.30, 0.62, u) * 1.15 - smoothstep(0.80, 1.0, u) * 0.6
			p += dir * (-0.035 + 0.035 * inn)
			return pose(s, p, dir + Vector3(0, 0.05, 0), Vector3(-0.98, -0.15, 0).rotated(dir, rl), [0.42, 0.62, 0.72, 0.80, 0.86], Vector2(0.95, 0.30))
		"palm":
			return pose(s, p, Vector3(-0.10, 0.75, -0.55), dir, [0.05, 0.02, 0.0, 0.02, 0.05], Vector2(0.0, 0.0))
		"give":
			return pose(s, SHO + dir * minf(far, 0.44), dir + Vector3(0, 0.25, 0), Vector3(-0.35, 1, 0), [0.45, 0.30, 0.34, 0.38, 0.42], Vector2(0.55, 0.3))
	var o := lerpf(0.16, 0.72, close)
	return pose(s, p, dir + Vector3(-0.10, 0.12, 0), Vector3(-0.72, -0.68, 0), [lerpf(0.1, 0.5, close), o, o + 0.02, o + 0.05, o + 0.08], Vector2(lerpf(0.35, 0.95, close), 0.1))

# 세상의 자리 at에 손목을 둔다. b는 자세를 적은 쪽 (보통 내가 앉은 쪽). 고개를 돌려도 손은 제자리에 있다
func pin_at(s: String, at: Callable, b: Basis, f: Vector3, n: Vector3, c: Array, th := Vector2(0.5, 0.2)) -> void:
	pin[s] = func():
		var q := pose(s, Vector3.ZERO, f, n, c, th)
		q["p"] = transform.affine_inverse() * (at.call() as Vector3)
		q["q"] = transform.basis.get_rotation_quaternion().inverse() * b.get_rotation_quaternion() * (q["q"] as Quaternion)
		return q

func unpin(s := "") -> void:
	if s == "":
		pin.clear()
	else:
		pin.erase(s)

# 손을 들어 좌우로 흔든다
func wave_(sec := 1.7) -> void:
	var t0 := tt
	pin["R"] = func():
		var t := tt - t0
		if t > sec:
			unpin.call_deferred("R")
		var w := sin(t * 9.0) * smoothstep(0.15, 0.45, t) * (1.0 - smoothstep(sec - 0.3, sec, t))
		return pose("R", Vector3(0.20 + 0.025 * w, -0.075, -0.42), Vector3(-0.08 + 0.34 * w, 1, -0.12), Vector3(0.05, 0.05, -1), [0.10, 0.05, 0.04, 0.06, 0.10], Vector2(0.05, 0.05))

# ---------- 프레임마다 ----------
# sw: 걸을 때 흔들리는 만큼, up: 든 물건이 올라온 만큼 (카메라 기준)
func tick(dt: float, cam: Transform3D, thing: Transform3D) -> void:
	tt += dt
	transform = cam
	let = maxf(0.0, let - dt)
	var any := false
	lean = 0.0
	for s in ["L", "R"]:
		var to := away(s)
		var r: float = 9.0
		if pin.has(s):
			to = pin[s].call() if pin[s] is Callable else pin[s]
			r = rate[s]
			any = true
		elif gest.has(s):
			var q: Dictionary = gest[s]
			q["t"] += dt
			var tm: Array = q["tm"]
			if q["t"] < float(tm[0]) + float(tm[1]):
				to = _gesture(s, q, cam)
				r = 3.2 / float(tm[0])
			elif q["t"] > float(tm[0]) + float(tm[1]) + float(tm[2]):
				gest.erase(s)
			any = true
		elif held and is_instance_valid(held) and grip.has(s):
			to = grip[s].duplicate()
			to["p"] = thing * (to["at"] as Vector3)
			if g and held == g.lifting:
				lean = maxf(lean, minf((to["p"] as Vector3).distance_to(Vector3(-SHO.x if s == "L" else SHO.x, SHO.y, SHO.z)) - REACH, 0.50))
			to["q"] = thing.basis.get_rotation_quaternion() * (to["rq"] as Quaternion)
			r = 60.0 if (now[s]["p"] as Vector3).distance_to(to["p"]) < 0.03 else 16.0
			any = true
		elif let > 0.0 and is_instance_valid(let_node) and grip.has(s):
			to = grip[s].duplicate()
			var p := cam.affine_inverse() * (let_node.global_transform * (to["at"] as Vector3))
			var a := Vector3(SHO.x if s == "R" else -SHO.x, SHO.y, SHO.z)
			if p.distance_to(a) > 0.62:
				p = a + (p - a).normalized() * 0.62
			to["p"] = p
			r = 24.0
			any = true
		elif jog > 0.01:                                   # 뛸 때는 두 주먹이 화면 아래에서 번갈아 흔들린다
			var w := sin(step_ph + (0.0 if s == "R" else PI))
			to = mix(to, pose(s, Vector3(0.225 - 0.035 * w, -0.315 + 0.060 * w, -0.285 - 0.085 * w), Vector3(-0.42, 0.62 + 0.20 * w, -1), Vector3(-1, -0.12, 0.05), [0.55, 0.78, 0.80, 0.82, 0.84], Vector2(0.95, 0.15)), jog)
			r = 14.0
			any = true
		now[s] = mix(now[s], to, 1.0 - exp(-dt * r))
		any = any or (now[s]["p"] as Vector3).y > -0.52
	visible = any
	if any:
		for s in ["L", "R"]:
			_solve(s, now[s])
	_key_()

# 열쇠를 돌리는 동안 손끝에 열쇠가 있다
var key_: Node3D
func _key_() -> void:
	var s := ""
	for k in gest:
		if gest[k]["kind"] == "key":
			s = k
	if s == "":
		if key_:
			key_.visible = false
		return
	if key_ == null:
		key_ = Node3D.new()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.62, 0.55, 0.40)
		m.metallic = 0.5
		m.roughness = 0.45
		for q in [[Vector3(0, 0, -0.022), Vector3(0.004, 0.004, 0.044)], [Vector3(0, -0.004, -0.036), Vector3(0.002, 0.008, 0.010)], [Vector3(0, 0, 0.010), Vector3(0.003, 0.022, 0.022)]]:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = q[1]
			b.mesh = bm
			b.position = q[0]
			b.material_override = m
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			key_.add_child(b)
		add_child(key_)
	key_.visible = true
	for b in key_.get_children():
		(b as MeshInstance3D).layers = (sk.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).layers
	var i := tip(s, "Index")
	var t := tip(s, "Thumb")
	var z := -((Basis(now[s]["q"] as Quaternion) * Vector3(1.0 if s == "R" else -1.0, 0, 0)).normalized())
	var y := (i - t).normalized()
	y = (y - z * y.dot(z)).normalized()
	key_.transform = Transform3D(Basis(y.cross(z), y, z), (i + t) * 0.5 - z * 0.012)

func _solve(s: String, q: Dictionary) -> void:
	var sg := 1.0 if s == "L" else -1.0                    # 모델의 왼팔은 +x
	var a := Y * Vector3(-sg * sho.x, sho.y, sho.z)
	var w: Vector3 = Y * (q["p"] as Vector3)
	var hq: Quaternion = Y * (q["q"] as Quaternion) * Y.inverse()
	var l1: float = len_[s][0]
	var l2: float = len_[s][1]
	var d := w - a
	var over := d.length() - (l1 + l2) * 0.985
	var k1 := 1.0
	var k2 := 1.0
	if over > 0.0:                                         # 멀면 어깨가 조금 따라 나가고, 화면 밖의 위팔이 늘어난다. 어깨만 나가면 소매의 끝이 보인다
		var mv := minf(over, 0.09)
		over -= mv
		k2 = 1.0 + minf(over * 0.35 / l2, 0.16)
		k1 = 1.0 + minf((over - l2 * (k2 - 1.0)) / l1, 1.5)
		mv += maxf(0.0, over - l2 * (k2 - 1.0) - l1 * (k1 - 1.0))
		l1 *= k1
		l2 *= k2
		a += d.normalized() * mv
		d = w - a
	var r := d.length()
	var dir := d / r
	var pv := Vector3(sg * 0.42, -1.0, -0.30)
	var pole := (pv - dir * pv.dot(dir)).normalized()
	var ca := clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0)
	var el := a + dir * l1 * ca + pole * l1 * sqrt(1.0 - ca * ca)
	var f0 := Vector3(sg, 0, 0)
	var qu := Quaternion(f0, (el - a).normalized())
	var ql := Quaternion(f0, (w - el).normalized())
	# 손목이 비틀린 만큼을 아래팔이 나누어 갖는다
	var rel := ql.inverse() * hq
	var tw := Quaternion(rel.x, 0, 0, rel.w)
	tw = tw.normalized() if tw.length() > 0.001 else Quaternion()
	var sh: int = bone[B + s + "_Shoulder"]
	var up: int = bone[B + s + "_UpperArm"]
	var lo: int = bone[B + s + "_LowerArm"]
	var hn: int = bone[B + s + "_Hand"]
	sk.set_bone_pose_position(up, sk.get_bone_global_rest(sh).affine_inverse() * a)
	sk.set_bone_pose_position(lo, sk.get_bone_rest(lo).origin * k1)
	sk.set_bone_pose_position(hn, sk.get_bone_rest(hn).origin * k2)
	_aim(up, sh, qu * Quaternion().slerp(tw, 0.25))
	_aim(lo, up, ql * Quaternion().slerp(tw, 0.75))
	_aim(hn, lo, hq)
	# 손가락
	var n0 := Vector3(0, -1, 0)
	var ax := f0.cross(n0)
	var c: Array = q["c"]
	for i in range(1, 5):
		for j in 3:
			var b := B + s + "_" + String(F[i]) + str(j + 1)
			var x := Quaternion(ax, float(c[i]) * BEND[j])
			if j == 0:
				x = Quaternion(n0, (2.35 - i) * 0.055 * sg * (1.0 - float(c[i]))) * x
			_bend(b, x)
	var th: Vector2 = q["th"]
	var t0 := Vector3(0, 0, 1)
	_bend(B + s + "_Thumb1", Quaternion(t0.cross(n0), th.x) * Quaternion(t0.cross(f0), th.y))
	var td: Vector3 = (rest[B + s + "_Thumb3"].origin - rest[B + s + "_Thumb1"].origin).normalized()
	var fx := td.cross((-t0 + n0 * 0.35).normalized()).normalized()
	_bend(B + s + "_Thumb2", Quaternion(fx, float(c[0]) * 0.8))
	_bend(B + s + "_Thumb3", Quaternion(fx, float(c[0]) * 1.1))

# 뼈의 회전을 모델 기준 q만큼 돌린 자세로
func _aim(b: int, parent: int, q: Quaternion) -> void:
	var gp := sk.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, (gp.inverse() * q * sk.get_bone_global_rest(b).basis.get_rotation_quaternion()).normalized())

func _bend(n: String, q: Quaternion) -> void:
	var b: int = bone[n]
	var gr: Quaternion = (rest[n] as Transform3D).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, (sk.get_bone_rest(b).basis.get_rotation_quaternion() * (gr.inverse() * q * gr)).normalized())
