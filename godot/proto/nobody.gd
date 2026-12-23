# 시제품 '아무도 없네': 6장의 빈방을 걸은 그대로, 4장에서 옷장 속의 내가 지켜본다.
#   godot --path . -- --proto=nobody            화면으로 보기
#   godot --path . --write-movie x.avi --fixed-fps 30 -- --proto=nobody     영상으로 뽑기
#   ... --fixed-fps 30 -- --proto=nobody --shots=12,40.5 --dir=폴더          그 시각의 화면만 찍기
# 확정 전이라 게임 이야기와는 이어지지 않는다 (export_presets.cfg에서 뺀다)
extends Node3D

const Trace := preload("res://proto/trace.gd")
const Choa := preload("res://proto/choa.gd")
const EYE := 1.5
const AJAR := 0.17                                  # 옷장 문이 다 닫히지 않는다
const WIDE := 1.42
const STAND := Vector2(1.06, 3.22)                  # 옷장을 여는 자리
const LEAN := Vector2(1.01, 2.85)                   # 열고 나서 한 발 들어선 자리
const BACK := Vector2(1.21, 3.09)                   # 문을 닫으려고 물러선 자리 (문이 도는 범위 밖)
const SLIT := Vector3(0.69, 1.42, 3.05)            # 문틈
const HID := Vector3(0.33, 1.41, 2.83)              # 숨은 눈의 자리
const RAMEN := Vector3(2.97, 0.95, 4.93)

var m: Node                  # main.gd
var cam: Camera3D
var sfx: Node
var tr := Trace.new()
var choa: Node3D
var over: Control
var cl: Array = []           # 옷: [노드, 흔들림, 빠르기, 비틀림, 빠르기, 제자리 z]
var door: Node3D
var door_a := AJAR
var door_goal := AJAR
var door_t := 1.0            # 여닫는 데 걸리는 시간
var closet_fill: OmniLight3D
var fill_k := 1.0            # 옷장 속에 숨어 있을 때는 끈다 (초아의 얼굴이 밝아진다)
var face_light: OmniLight3D
var lights: Array = []
var t := 0.0
var shots: Array = []
var shot_dir := ""

# 걷는 사람
var pp := Vector3(2.3, EYE - 0.12, 6.42)
var yaw := 0.0
var pitch := -0.06
var vy := 0.0
var vp := 0.0
var look_at_p := Vector3(2.0, 1.2, 3.0)
var look_t := 0.34
var vel := Vector2.ZERO
var walked := 0.0
var bob := 0.0
var recording := false
var scripted_cam := false    # 옷장 속: 자리를 직접 움직인다
var free_from := Vector3.ZERO
var jitter := 0.0

func setup(main: Node) -> void:
	m = main
	cam = m.cam
	sfx = m.sfx
	m.ui.title = false
	m.ui.visible = false
	m.place = "room"
	m.view = "W"
	m.set_process(false)
	m.set_process_input(false)
	m.set_process_unhandled_input(false)
	m.dread.set_process(false)
	m.pro.set_process(false)
	m.state["light"] = "off"
	m.state["phone"] = "desk"
	m.apply_state()
	m._apply_sky()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			for s in a.substr(8).split(","):
				shots.append(float(s))
		elif a.begins_with("--seg="):
			seg = [float(a.substr(6).split(",")[0]), float(a.substr(6).split(",")[1])]
		elif a == "--mute-picture":
			RenderingServer.render_loop_enabled = false        # 소리만 뽑을 때
		elif a.begins_with("--dir="):
			shot_dir = a.substr(6)
	for f in DirAccess.get_files_at("res://proto/snd"):
		if f.ends_with(".wav") or f.ends_with(".wav.import"):
			var n := f.get_slice(".", 0)
			if not sfx.bank.has("n_" + n):
				sfx.bank["n_" + n] = load("res://proto/snd/%s.wav" % n)
	sfx.place = "room"
	sfx.sky = 0.0
	sfx.fridge = true
	_lights()
	_closet()
	choa = Choa.new()
	add_child(choa)
	choa.setup(m)
	for mi in choa.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = 1 | 8
	choa.visible = false
	_loop("air", -37.0)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	over = Over.new()
	layer.add_child(over)
	over.black = 1.0
	if shots.size():
		RenderingServer.render_loop_enabled = false
	run()

# ---------- 빛: 천장등은 꺼져 있고 싱크대 등과 책상 스탠드만 켜져 있다 ----------
func _lights() -> void:
	RenderingServer.global_shader_parameter_set("hemi_sky", Vector3(0.050, 0.060, 0.085))
	RenderingServer.global_shader_parameter_set("hemi_ground", Vector3(0.040, 0.036, 0.034))
	for d in m.lights_data["states"]["on"]:
		if d["tag"] == "lamp":
			var l: Light3D = m._make_light(d, Vector3.ZERO)
			l.light_energy *= 1.5
			add_child(l)
			lights.append(l)
	m._glow("GLOW_LAMP", true)
	var s: SpotLight3D = m._wide_spot(6.0, 1.3)
	s.position = Vector3(2.99, 1.47, 4.93)
	s.rotation = Vector3(-PI / 2, 0, 0)
	s.rotate_z(0.42)                                 # 방 안쪽으로 조금 퍼진다
	s.light_color = Color.html("#ffe0b4")
	s.light_energy = m._e(6.5)
	s.shadow_enabled = true
	s.shadow_bias = 0.03
	add_child(s)
	var o := OmniLight3D.new()
	o.position = Vector3(2.55, 1.25, 4.93)
	o.light_color = Color.html("#ffe0b4")
	o.light_energy = m._e(1.05)
	o.omni_range = 4.6
	o.omni_attenuation = 1.5
	add_child(o)
	var strip := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.05, 0.012, 0.62)
	strip.mesh = bx
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color.html("#fff0d2")
	strip.material_override = sm
	strip.position = Vector3(3.0, 1.492, 4.93)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
	# 옷에만 닿는 옅은 빛, 그리고 숨은 사람 눈에만 어둠이 익어 얼굴이 보이는 만큼의 빛
	closet_fill = OmniLight3D.new()
	closet_fill.position = Vector3(0.60, 1.70, 2.86)
	closet_fill.omni_range = 1.7
	closet_fill.light_color = Color.html("#ffdcb0")
	closet_fill.light_cull_mask = 4
	add_child(closet_fill)
	face_light = OmniLight3D.new()
	face_light.position = HID + Vector3(0.05, 0.10, 0.16)
	face_light.omni_range = 1.6
	face_light.light_color = Color.html("#b9c6e6")
	face_light.light_cull_mask = 8
	face_light.light_energy = 0.0
	add_child(face_light)

# ---------- 옷장 ----------
func _closet() -> void:
	door = m._find(m.room, "ClosetDoorR")
	for mi in m.room.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		var bb: AABB = g.global_transform * g.get_aabb()
		var c := bb.get_center()
		if c.x > 0.04 and c.x < 0.59 and c.z > 2.38 and c.z < 3.72 and c.y > 0.85 and c.y < 1.80 and bb.size.z < 0.14:
			g.visible = false
		# 초아의 가방은 아직 어깨에 있다
		if c.x > 0.95 and c.x < 1.32 and c.z > 2.96 and c.z < 3.36 and c.y > 0.03 and c.y < 0.6 and bb.size.x < 0.5:
			g.visible = false
	var n: Node3D = m._load_glb("res://proto/clothes.glb")
	add_child(n)
	var zs := {"G8": 2.425, "G0": 2.50, "G4": 2.585, "G1": 2.665, "G9": 3.035, "G3": 3.115, "G2": 3.21, "G7": 3.31, "G5": 3.43, "G6": 3.55}   # 가운데가 한 사람만큼 비어 있다
	for k in zs:
		var g: Node3D = n.find_child(k, true, false)
		g.position = Vector3(0.315, 1.782, zs[k])
		for mi in ([g] if g is MeshInstance3D else []) + g.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = 1 | 4
		cl.append([g, 0.0, 0.0, 0.0, 0.0, zs[k]])
	_door(0.0)

# 옷을 건드린다: 가까운 옷일수록 크게
func brush(z: float, k: float) -> void:
	for c in cl:
		var d: float = c[5] - z
		var w := exp(-d * d / 0.06) * k
		c[2] += signf(d if absf(d) > 0.001 else 1.0) * w * randf_range(0.8, 1.2)
		c[4] += w * randf_range(-2.2, 2.2)

func _sway(delta: float) -> void:
	for i in cl.size():
		var c: Array = cl[i]
		var h := minf(delta, 0.04) / 2.0
		for j in 2:
			c[2] += (-c[1] * (19.0 + i * 0.7) - c[2] * 0.42) * h
			c[1] += c[2] * h
			c[4] += (-c[3] * 9.0 - c[4] * 0.5) * h
			c[3] += c[4] * h
		(c[0] as Node3D).rotation = Vector3(-c[1], c[3], c[1] * 0.25)

func open_closet(a: float, sec: float, near := 0.0) -> void:
	door_goal = a
	door_t = sec
	var at := Vector3(0.66, 1.1, 2.9)
	var db := (-9.0 if sec > 0.7 else -8.0) + near
	if a < door_a and sec > 0.7:
		# 닫히는 소리(0.86초에 쿵)가 문이 다 닫히는 순간과 맞게
		sfx.later("n_closet_close", maxf(0.0, sec * 0.92 - 0.86), db, at)
	else:
		sfx.play("n_closet_open" if a > door_a else "n_closet_close", db, 1.0 if sec > 0.7 else 1.12, at)

var _dk := 1.0
var _d0 := AJAR
var _dg := AJAR
func _door(delta: float) -> void:
	if door_goal != _dg:
		_d0 = door_a
		_dg = door_goal
		_dk = 0.0
	_dk = minf(1.0, _dk + delta / maxf(door_t, 0.05))
	door_a = lerpf(_d0, _dg, _dk * _dk * (3.0 - 2.0 * _dk))
	door.rotation.y = door_a
	closet_fill.light_energy = m._e(1.5) * fill_k * smoothstep(0.25, 1.2, door_a)

# ---------- 매 프레임 ----------
func _process(delta: float) -> void:
	if m == null:
		return
	t += delta
	_door(delta)
	_sway(delta)
	if not scripted_cam:
		_body(delta)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	jitter += delta
	var sway := Vector3(sin(jitter * 0.9) * 0.0035, sin(jitter * 1.7) * 0.003 + sin(bob * TAU) * 0.010 * clampf(vel.length() / 0.9, 0.0, 1.0), 0)
	cam.transform = Transform3D(b * Basis(Vector3.BACK, sin(bob * PI) * 0.004 * vel.length()), pp + b * sway)
	cam.fov = lerpf(cam.fov, fov_to, 1.0 - exp(-delta * 2.2))
	sfx.ear.global_transform = Transform3D(b, pp)
	if recording:
		tr.rec(delta, pp, yaw, pitch)
	if shots.size() or _shooting:
		_shoot()
	if seg.size():
		_dump()

var seg: Array = []          # --seg=시작,끝 (초): 그 사이의 화면을 모두 저장한다
func _dump() -> void:
	RenderingServer.render_loop_enabled = t >= seg[0] - 0.1 and t < seg[1] + 0.1
	if t < seg[0] or t >= seg[1]:
		if t >= seg[1] + 0.2:
			get_tree().quit()
		return
	var n := Engine.get_process_frames()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(shot_dir.path_join("f_%05d.jpg" % n), 0.96)

var fov_to := 62.0
var _shooting := false
func _shoot() -> void:
	if _shooting or shots.is_empty() or t < shots[0]:
		return
	_shooting = true
	var at: float = shots.pop_front()
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join("s_%06.2f.png" % at))
	RenderingServer.render_loop_enabled = false
	_shooting = false
	if shots.is_empty():
		get_tree().quit()

# 걷는 사람의 몸: 고개는 볼 곳으로 부드럽게 돌고, 몸은 가구에 부딪히지 않는다
func _body(delta: float) -> void:
	var d := look_at_p - pp
	var wy := atan2(-d.x, -d.z)
	var wp := atan2(d.y, Vector2(d.x, d.z).length())
	var o := 2.0 / look_t
	var n := 4
	for i in n:
		var h := delta / n
		var ey := wrapf(wy - yaw, -PI, PI)
		vy += (o * o * ey - 1.78 * o * vy) * h
		vy = clampf(vy, -3.4, 3.4)
		yaw += vy * h
		vp += (o * o * (wp - pitch) - 1.9 * o * vp) * h
		pitch += vp * h
	var from := Vector2(pp.x, pp.z)
	var to := _push(from + vel * delta)
	if vel.length() < 0.01:
		to = from
	pp.x = to.x
	pp.z = to.y
	var dd := from.distance_to(to)
	var w0 := walked
	walked += dd
	bob += dd / 0.60
	if int(walked / 0.56) != int(w0 / 0.56):
		sfx.play("n_sock%d" % (int(walked / 0.56) % 4), -17.0, randf_range(0.94, 1.05))
	pp.y = lerpf(pp.y, EYE - (0.12 if pp.z > 6.13 else 0.0), 1.0 - exp(-delta * 9.0))

# main.gd의 push_out과 같다. 가방은 아직 초아의 어깨에 있으니 뺀다
func _push(p: Vector2) -> Vector2:
	p = p.clamp(Vector2(0.2, 0.2), Vector2(3.1, 6.8))
	for b in m.SOLID:
		if b[4] > 1.0 or b[0] == 1.0:
			continue
		var near := Vector2(clampf(p.x, b[0], b[1]), clampf(p.y, b[2], b[3]))
		var d := p - near
		if d.length() < 0.2 and d != Vector2.ZERO:
			p = near + d.normalized() * 0.2
	return p

# ---------- 연기 ----------
func tick() -> float:
	await get_tree().process_frame
	return get_process_delta_time()

func wait(s: float) -> void:
	while s > 0.0:
		s -= await tick()

func look(p: Vector3, tm := 0.34) -> void:
	look_at_p = p
	look_t = tm

# 길을 따라 걷는다. 마지막에서 천천히 선다
func go(path: Array, sp := 0.95) -> void:
	for i in path.size():
		var g: Vector2 = path[i]
		var end := i == path.size() - 1
		var tmo := 8.0
		while tmo > 0.0:
			var dt: float = await tick()
			tmo -= dt
			var d := g - Vector2(pp.x, pp.z)
			if d.length() < (0.035 if end else 0.22):
				break
			var v := sp * (clampf(d.length() / 0.38, 0.16, 1.0) if end else 1.0)
			vel = vel.lerp(d.normalized() * v, 1.0 - exp(-dt * 5.5))
	var k := 1.0
	while k > 0.0:
		var dt2: float = await tick()
		k -= dt2 * 5.0
		vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-dt2 * 9.0))
	vel = Vector2.ZERO

func say(s: String, sec := 2.6) -> void:
	over.say(s, sec)
	if recording:
		tr.mark("say:" + s)

func fade(to: float, sec: float) -> void:
	var a: float = over.black
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + (await tick()) / sec)
		over.black = lerpf(a, to, k)

func run() -> void:
	seed(7)
	await tick()
	cam.fov = 62.0
	print("장면 6 ", "%.2f" % t, " 틀 ", Engine.get_process_frames())
	await _six()
	print("장면 4 ", "%.2f" % t, " 기록 ", "%.2f" % tr.length(), " ", tr.events)
	await _four()
	print("끝 ", "%.2f" % t)
	await wait(0.6)
	get_tree().quit()

# 6장. 01:00 빈방
func _six() -> void:
	over.digit = "6"
	await wait(2.4)
	over.digit = ""
	await wait(0.8)
	for i in 4:
		sfx.play("beep", -13.0, 1.0, "lever", "Out")
		await wait(0.62)
	sfx.play("unlock", -11.0, 1.0, "lever")
	await wait(1.5)
	pp = Vector3(2.3, EYE - 0.12, 6.42)
	look_at_p = Vector3(2.1, 1.25, 3.0)
	yaw = 0.05
	pitch = -0.03
	recording = true
	tr.clear()
	sfx.play("door", -9.0, 1.0, "door")
	fade(0.0, 1.6)
	await wait(1.1)
	sfx.play("relock", -15.0, 1.0, "lever")
	await wait(1.3)
	look(Vector3(1.2, 0.6, 1.2), 0.5)
	await wait(0.8)
	say("언니 자?", 2.2)
	await wait(1.7)
	look(Vector3(2.5, 1.0, 4.4), 0.45)
	await go([Vector2(2.2, 5.75), Vector2(2.14, 5.02)], 0.85)
	look(RAMEN, 0.4)
	await wait(1.5)
	say("라면도 그대로네.", 2.4)
	await wait(2.0)
	look(Vector3(2.2, 1.15, 2.4), 0.42)
	await wait(0.35)
	await go([Vector2(2.06, 4.02)], 0.8)
	# 버릇: 가다 말고 라면을 한 번 더 돌아본다
	await wait(0.25)
	look(RAMEN + Vector3(0, 0.05, -0.1), 0.40)
	await wait(1.75)
	look(Vector3(2.5, 1.1, 1.6), 0.40)
	await wait(0.45)
	look(SLIT, 0.42)                                 # 지나가면서 옷장을 힐끗 본다
	await go([Vector2(2.20, 3.80)], 0.7)
	await wait(1.25)
	look(Vector3(3.0, 0.8, 0.95), 0.42)
	await go([Vector2(2.46, 2.9), Vector2(2.44, 2.3), Vector2(2.34, 1.76)], 0.85)
	await wait(0.9)
	say("폰은 왜 두고 갔지.", 2.4)
	await wait(2.7)
	# 옷장에서 소리가 난다
	tr.mark("clink")
	sfx.play("n_hanger", -9.0, 1.0, Vector3(0.35, 1.7, 2.9))
	over.say("(옷걸이 부딪히는 소리)", 2.0)
	brush(2.8, 0.22)
	await wait(1.15)
	look(SLIT + Vector3(0, 0.0, -0.05), 0.36)
	await wait(1.7)
	say("언니?", 1.8)
	await wait(1.5)
	await go([Vector2(1.75, 2.10), Vector2(1.22, 2.24), Vector2(1.12, 2.80), STAND], 0.60)
	look(SLIT, 0.4)
	await wait(3.3)
	tr.mark("open")
	open_closet(WIDE, 1.5)
	brush(2.8, 0.34)
	sfx.play("n_hanger_swing", -20.0, 1.0, Vector3(0.35, 1.7, 2.8))
	await wait(1.0)
	look(Vector3(0.33, 1.28, 3.10), 0.42)
	await go([LEAN], 0.34)
	await wait(0.9)
	look(Vector3(0.36, 1.20, 2.50), 0.55)
	await wait(1.5)
	tr.mark("meet")
	look(HID, 0.42)
	await wait(3.3)
	say("아무도 없네.", 2.6)
	await wait(2.0)
	await go([BACK], 0.40)
	await wait(0.35)
	tr.mark("close")
	open_closet(AJAR, 1.35)
	await wait(1.6)
	look(Vector3(1.9, 1.2, 4.6), 0.4)
	await wait(0.5)
	fade(1.0, 0.9)
	await go([Vector2(1.55, 3.85), Vector2(1.9, 4.6)], 0.8)
	recording = false
	vel = Vector2.ZERO
	await wait(0.8)

var breath := 0.0           # 숨의 세기 (0 = 참는다)
var breath_gap := 2.3
var _br := 0.4
func _breathe(delta: float) -> void:
	if breath <= 0.0:
		_br = 0.25
		return
	_br -= delta
	if _br <= 0.0:
		_br = breath_gap * randf_range(0.92, 1.1)
		sfx.play("n_me_breath%d" % (1 + randi() % 3), linear_to_db(breath) - 13.0, randf_range(0.96, 1.05))

# 옷장 속의 눈: 자리와 볼 곳을 부드럽게 옮긴다
var eye_p := HID
var eye_l := Vector3(2.2, 1.2, 4.9)
var eye_to := HID
var look_to := Vector3(2.2, 1.2, 4.9)
var eye_k := 1.6
var look_k := 3.0
func _hidden(delta: float) -> void:
	eye_p = eye_p.lerp(eye_to, 1.0 - exp(-delta * eye_k))
	eye_l = eye_l.lerp(look_to, 1.0 - exp(-delta * look_k))
	pp = eye_p
	var d := eye_l - eye_p
	yaw = atan2(-d.x, -d.z)
	pitch = atan2(d.y, Vector2(d.x, d.z).length())

# 문틈 너머의 p가 보이도록 눈을 옮긴다: p와 틈을 잇는 선 위로
func _peek(p: Vector3, k: float) -> void:
	var d := Vector2(p.x - SLIT.x, p.z - SLIT.z).normalized()
	var e := Vector2(SLIT.x, SLIT.z) - d * 0.27
	eye_to = HID.lerp(Vector3(clampf(e.x, 0.40, 0.54), 1.43, clampf(e.y, 2.80, 2.935)), k)
	look_to = Vector3(p.x, 1.30, p.z) if p.z > 3.0 else Vector3(1.9, 1.25, 4.0)

# 4장. 이제 내가 언니다
func _four() -> void:
	over.digit = "4"
	door_a = 0.0; door_goal = 0.0; _dg = 0.0; _dk = 1.0
	for c in cl:
		c[1] = 0.0; c[2] = 0.0; c[3] = 0.0; c[4] = 0.0
	await wait(2.4)
	over.digit = ""
	pp = Vector3(1.95, EYE, 3.55)
	look_at_p = Vector3(2.9, 1.0, 4.9)
	yaw = PI + 0.55
	pitch = -0.1
	fade(0.0, 1.4)
	await wait(1.9)
	sfx.play("buzz2", -10.0)
	over.banner = ["초아", "언니 나 문 앞이야 ㅋㅋ"]
	await wait(1.6)
	look(Vector3(2.3, 1.15, 6.9), 0.45)
	await wait(1.7)
	over.banner = []
	# 0 9 1 7: 하나씩 천천히 누른다
	sfx.play("beep", -9.0, 1.0, "lever", "Out")
	over.task = "숨기"
	await wait(1.25)
	sfx.play("beep", -9.0, 1.0, "lever", "Out")
	look(Vector3(0.66, 1.2, 3.0), 0.24)
	_later_beeps()
	await wait(0.35)
	await go([STAND + Vector2(0.02, 0.0)], 1.25)
	open_closet(1.25, 0.45)
	await wait(0.40)
	# 옷 사이로 들어간다
	scripted_cam = true
	eye_p = pp
	eye_l = Vector3(0.1, 1.2, 2.75)
	eye_to = HID
	look_to = Vector3(0.05, 1.2, 2.72)
	eye_k = 3.6
	look_k = 5.0
	brush(2.8, 0.55)
	sfx.play("n_rustle1", -11.0)
	var k := 0.0
	while k < 0.75:
		var dt: float = await tick()
		k += dt
		_hidden(dt)
	look_k = 4.2
	look_to = Vector3(0.95, 1.3, 2.35)
	sfx.play("n_hanger", -16.0, 0.97, Vector3(0.35, 1.75, 2.7))
	while k < 1.15:
		var dt: float = await tick()
		k += dt
		_hidden(dt)
	look_to = Vector3(1.6, 1.25, 3.9)
	open_closet(AJAR, 0.6)
	fill_k = 0.0
	brush(2.8, 0.3)
	breath = 0.9
	breath_gap = 1.75
	choa.visible = true
	choa.start(tr)
	while k < 2.6:
		var dt: float = await tick()
		k += dt
		_hidden(dt)
		_breathe(dt)
	over.task = ""
	# 문이 열린다. 여기서부터는 적어 둔 움직임을 그대로 되살린다
	await _replay()

func _later_beeps() -> void:
	await wait(1.25)
	sfx.play("beep", -9.0, 1.0, "lever", "Out")
	await wait(1.25)
	sfx.play("beep", -9.0, 1.0, "lever", "Out")
	await wait(1.05)
	sfx.play("unlock", -9.0, 1.0, "lever")

func _replay() -> void:
	print("되살리기 ", "%.2f" % t)
	var now := 0.0
	var ei := 0
	var tl := tr.length()
	var t_clink: float = tr.when("clink")
	var t_open: float = tr.when("open")
	var t_close: float = tr.when("close")
	var t_meet: float = tr.when("meet")         # 옷 사이의 빈자리를 본 때: 내 눈이 있는 곳이다
	sfx.play("door", -7.0, 1.0, "door")
	sfx.later("relock", 1.1, -14.0, "lever")
	var hum_db := 0.0
	var ring: AudioStreamPlayer = null
	var low: AudioStreamPlayer = null
	eye_k = 1.3
	look_k = 2.6
	var ended := false
	var her := [t_open - 3.0, t_open + 4.4, t_open + 7.4]
	sfx.shut_in = true
	sfx._room_lp.cutoff_hz = 1500.0
	while not ended:
		var dt: float = await tick()
		now += dt
		choa.step(dt, tr, now)
		_hidden(dt)
		_breathe(dt)
		var at: Dictionary = tr.at(now)
		var p: Vector3 = at["pos"]
		if choa.stepped:
			var d := p.distance_to(pp)
			sfx.play("n_sock%d" % (randi() % 4), lerpf(-1.0, -15.0, clampf(d / 4.5, 0.0, 1.0)), randf_range(0.93, 1.03), Vector3(p.x, 0.1, p.z))
		sfx._room_lp.cutoff_hz = lerpf(1500.0, 9000.0, clampf((door_a - AJAR) / 0.8, 0.0, 1.0)) if now < t_close + 1.0 else 700.0
		if her.size() and now > her[0]:
			her.pop_front()
			sfx.play("n_her_breath", -12.0, 1.0, choa.eye_pos())       # 그 사람도 숨을 쉰다
		while ei < tr.events.size() and tr.events[ei][0] <= now:
			var e: String = tr.events[ei][1]
			ei += 1
			if e.begins_with("say:"):
				over.say("초아: " + e.substr(4), 2.6)
			elif e == "clink":
				# 내가 옷걸이를 건드렸다
				sfx.play("n_hanger", -5.0)
				over.say("(옷걸이 부딪히는 소리)", 2.0)
				brush(2.8, 0.22)
				breath = 0.0
				sfx.play("n_me_gasp", -11.0)
			elif e == "open":
				open_closet(WIDE, 1.5, 7.0)
				sfx.play("n_hanger_swing", -17.0, 1.0, Vector3(0.35, 1.7, 2.8))
				brush(2.8, 0.18)
			elif e == "close":
				open_closet(0.02, 1.35, 6.0)
		# --- 숨은 내 눈과 숨
		if now < t_clink - 0.2:
			var away := Vector2(p.x - SLIT.x, p.z - SLIT.z).length()
			_peek(p, 1.0)
			breath_gap = 2.5
			breath = 0.0 if away < 2.0 and p.z > 2.9 else 0.42     # 가까이 지나가는 동안은 참는다
		elif now < t_open - 0.1:
			eye_k = 1.1
			_peek(Vector3(STAND.x, p.y, STAND.y) if now > t_open - 4.5 else Vector3(1.75, p.y, 3.95), 0.8)
			breath = 0.0
			fov_to = 56.0
			sfx.fridge = now < t_clink + 6.0             # 냉장고마저 멎는다
			if low == null:
				low = _loop("low", -60.0)
			low.volume_db = move_toward(low.volume_db, -24.0, dt * 9.0)
		else:
			# 문이 열린다: 얼굴을 마주 본다
			eye_k = 1.0
			eye_to = HID
			look_k = 2.4
			look_to = choa.eye_pos() + Vector3(0, -0.03, 0)
			fov_to = 44.0
		# --- 초아의 손과 눈
		if t_open > 0.0:
			# 열 때는 손잡이, 닫을 때는 문 끝을 잡았다가 바깥 면을 민다
			var hand := door.global_transform * Vector3(-0.60, 1.13, 0.05)
			if now > t_open + 2.0:
				hand = door.global_transform * Vector3(lerpf(-0.60, -0.70, smoothstep(0.7, 1.2, door_a)), 1.16, lerpf(0.10, 0.02, smoothstep(0.7, 1.2, door_a)))
			choa.reach_at = hand
			var r_in := smoothstep(t_open - 0.75, t_open - 0.05, now)
			var r_out := 1.0 - smoothstep(t_open + 0.75, t_open + 1.35, now)
			if now > t_open + 2.0:
				r_in = smoothstep(t_close - 0.60, t_close + 0.05, now)
				r_out = 1.0 - smoothstep(t_close + 0.75, t_close + 1.25, now)
			choa.reach = r_in * r_out
			var g := smoothstep(t_meet + 0.45, t_meet + 0.95, now) * (1.0 - smoothstep(t_close + 0.9, t_close + 1.2, now))
			choa.gaze = pp
			choa.gaze_k = g
			choa.no_blink = now > t_open - 1.0
			choa.set_eyes(0.055 * smoothstep(t_open - 3.4, t_open - 2.4, now) + 0.035 * smoothstep(t_open + 0.4, t_open + 1.6, now))
			face_light.light_energy = m._e(0.42) * smoothstep(t_open + 3.6, t_open + 8.0, now) * (1.0 - smoothstep(t_close + 0.1, t_close + 0.9, now))   # 어둠에 눈이 익는다
			if g > 0.5 and ring == null:
				ring = _loop("ring_ear", -60.0)
			if ring:
				ring.volume_db = move_toward(ring.volume_db, -39.0 if now < t_close + 0.6 else -70.0, dt * 14.0)
			if now > t_close + 0.8 and low:
				low.volume_db = move_toward(low.volume_db, -60.0, dt * 14.0)
		_touch(now)
		if now > t_close + 3.6:
			ended = true
	print("문과 몸 사이 가장 가까울 때 %.3fm (%s, 되살리기 %.2f초), 머리카락 최대 %.1f도" % [near_min[0], near_min[1], near_min[2], rad_to_deg(hair_max)])
	# 문이 닫혔다
	sfx.play("n_me_let", -9.0)
	await wait(1.3)
	over.say("나 여기 있는데.", 2.8)
	await wait(3.4)
	await fade(1.0, 1.2)
	await wait(1.2)

# 확인용: 초아의 몸이 옷장 문에 얼마나 가까운가 (바닥에서 본 거리, 몸의 두께를 뺀다)
const BODY_R := {"C_Hips": 0.14, "C_Chest": 0.12, "C_UpperChest": 0.12, "C_Head": 0.13, "L_UpperArm": 0.06, "R_UpperArm": 0.06, "L_LowerArm": 0.05, "L_Hand": 0.05, "L_UpperLeg": 0.08, "R_UpperLeg": 0.08, "L_LowerLeg": 0.06, "R_LowerLeg": 0.06, "L_ToeBase": 0.06, "R_ToeBase": 0.06}
var near_min := [9.0, "", 0.0]
func _touch(now: float) -> void:
	var h := Vector2(door.global_position.x, door.global_position.z)
	var e3 := door.global_transform * Vector3(-0.68, 0, 0)
	var e := Vector2(e3.x, e3.z)
	for n in BODY_R:
		var q: Vector3 = choa.sk.global_transform * choa.sk.get_bone_global_pose(choa.bone["J_Bip_" + n]).origin
		if n == "C_Head":
			q += Vector3(0, 0.08, 0)
		var p2 := Vector2(q.x, q.z)
		var d: float = p2.distance_to(Geometry2D.get_closest_point_to_segment(p2, h, e)) - BODY_R[n]
		if d < near_min[0]:
			near_min = [d, n, now]
	hair_max = maxf(hair_max, choa.hair_off)
var hair_max := 0.0

func _loop(n: String, db: float) -> AudioStreamPlayer:
	var w: AudioStreamWAV = (sfx.bank["n_" + n] as AudioStreamWAV).duplicate()
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = w.data.size() / 2
	var p := AudioStreamPlayer.new()
	p.stream = w
	p.volume_db = db
	add_child(p)
	p.play()
	return p

# ---------- 글씨: 창 픽셀에 맞춰 또렷하게 ----------
class Over extends Control:
	var black := 0.0
	var digit := ""
	var task := ""
	var banner: Array = []
	var cap := ""
	var cap_t := 0.0
	var cap_len := 1.0
	var f_m: Font
	var f_b: Font
	var _task_k := 0.0
	var _ban_k := 0.0
	var _dig_k := 0.0
	var _d := ""
	var _ban: Array = []
	var _tk := ""

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var M: Script = load("res://scripts/main.gd")
		f_m = M.smooth_font("Medium")
		f_b = M.smooth_font("SemiBold")

	func say(s: String, sec: float) -> void:
		cap = s
		cap_t = 0.0
		cap_len = sec

	func _process(delta: float) -> void:
		cap_t += delta
		if digit != "": _d = digit
		if banner.size(): _ban = banner
		if task != "": _tk = task
		_dig_k = move_toward(_dig_k, 1.0 if digit != "" else 0.0, delta / 0.7)
		_ban_k = move_toward(_ban_k, 1.0 if banner.size() else 0.0, delta / 0.22)
		_task_k = move_toward(_task_k, 1.0 if task != "" else 0.0, delta / 0.4)
		queue_redraw()

	func _w(f: Font, s: String, px: float) -> float:
		var k := get_window().size.y / 240.0
		return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * k)).x / k

	func _t(f: Font, x: float, y: float, s: String, px: float, c: Color, edge := 0.0) -> void:
		var k := get_window().size.y / 240.0
		draw_set_transform(Vector2(round(x * k), round(y * k)) / k, 0.0, Vector2.ONE / k)
		if edge > 0.0:
			draw_string_outline(f, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * k), int(edge * k), Color(0, 0, 0, c.a * 0.55))
		draw_string(f, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * k), c)
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		draw_rect(Rect2(-40, -40, 480, 360), Color(0, 0, 0, black))
		if _dig_k > 0.0:
			var w := _w(f_m, _d, 40)
			_t(f_m, 160 - w / 2, 134, _d, 40, Color(0.93, 0.91, 0.86, _dig_k))
		if _task_k > 0.0:
			_t(f_m, 14, 22, _tk, 9, Color(0.96, 0.94, 0.88, _task_k), 1.6)
		if _ban_k > 0.0:
			var e := _ban_k * _ban_k * (3.0 - 2.0 * _ban_k)
			var y := lerpf(-34.0, 9.0, e)
			var bw := maxf(150.0, _w(f_m, _ban[1], 9.5) + 26.0)
			var r := Rect2(160 - bw / 2, y, bw, 30)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.96, 0.955, 0.94, 0.95)
			sb.set_corner_radius_all(7)
			sb.corner_detail = 8
			draw_style_box(sb, r)
			_t(f_b, r.position.x + 13, y + 12, _ban[0], 7.5, Color(0.36, 0.33, 0.30))
			_t(f_m, r.position.x + 13, y + 23.5, _ban[1], 9.5, Color(0.12, 0.11, 0.10))
		var a := smoothstep(0.0, 0.25, cap_t) * (1.0 - smoothstep(cap_len - 0.35, cap_len, cap_t))
		if cap != "" and a > 0.0:
			var w2 := _w(f_m, cap, 10.5)
			_t(f_m, 160 - w2 / 2, 212, cap, 10.5, Color(0.97, 0.955, 0.92, a), 2.2)
