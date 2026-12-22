# 「1」 방 장면: 정해진 지점 사이를 클릭으로 이동하고, 지점에서는 마우스로 조금 둘러본다.
# 방, 거리, 빛은 art/export.mjs가 만든 assets/를 그대로 쓴다.
extends Node3D

# ---------- 상태 ----------
# light: on | off (방의 스위치). 창밖 하늘은 게임 시계를 따라 이어서 바뀐다(sky_at).
# 확인용으로 light=blue|dawn|morning을 주면 불을 끄고 하늘을 그 단계에 고정한다.
var state := {
	"light": "on", "latch": "off", "door": "closed", "car": "none", "police": "off",
	"intercom": "0", "closet": "closed", "phone": "desk", "drawer_side": "front", "at": "V2",
}

const DRAWER_OFS := Vector3(100, 0, 0)   # 서랍 클로즈업은 따로 지은 작은 장면이라 멀리 둔다
const LOOK_YAW := 25.0                   # 둘러보기: 좌우 최대 각도
const LOOK_PITCH := 12.0                 #           위아래
const MOVE_TIME := 0.75

# 지점별 클릭 자리: [세계 좌표, 반지름(m), 갈 곳, 이름]
const HOTSPOTS := {
	"V1": [
		[Vector3(2.75, 1.32, 6.93), 0.13, "C2", "도어락"],
		[Vector3(2.3, -0.06, 6.62), 0.3, "C1", "신발"],
		[Vector3(1.42, 1.5, 6.45), 0.12, "C3", "인터폰"],
		[Vector3(3.05, 1.0, 5.1), 0.2, "V3", "부엌"],
		[Vector3(1.42, 1.1, 5.45), 0.25, "V6", "욕실"],
		[Vector3(2.3, 1.05, 6.95), 0.32, "!door", "문"],
		[Vector3(2.82, 1.72, 6.9), 0.07, "!latch", "걸쇠"],
		[Vector3(1.41, 1.2, 6.86), 0.06, "!light", "불 스위치"],
	],
	"V2": [
		[Vector3(3.0, 0.85, 1.0), 0.35, "V4", "책상"],
		[Vector3(1.65, 1.45, 0.02), 0.45, "V5", "창"],
		[Vector3(0.55, 0.6, 2.0), 0.45, "V7", "침대"],
		[Vector3(3.05, 1.05, 4.7), 0.22, "V3", "부엌"],
	],
	"V3": [
		[Vector3(2.97, 0.95, 4.93), 0.1, "C4", "컵라면"],
		[Vector3(2.7, 1.07, 5.82), 0.1, "C5", "냉장고 사진"],
	],
	"V4": [
		[Vector3(3.0, 0.76, 0.95), 0.2, "C9", "책상 위"],
		[Vector3(3.29, 1.38, 1.22), 0.2, "C7", "달력"],
		[Vector3(2.69, 0.6, 0.5), 0.12, "C6", "서랍"],
		[Vector3(2.3, 1.6, 0.02), 0.3, "V5", "창"],
	],
	"C6": [
		[Vector3(0, 0, 0), 0.07, "!flip", "사진 뒤집기"],
	],
	"V6": [
		[Vector3(0.02, 1.7, 5.61), 0.06, "C8", "포스트잇"],
	],
	"V7": [
		[Vector3(0.62, 1.2, 3.05), 0.45, "V7G", "옷장 안에 숨기"],
	],
}
# 아래쪽 화살표(또는 오른쪽 클릭)로 돌아가는 곳
const BACK := {
	"V1": "V2", "V2": "V1", "V3": "V2", "V4": "V2", "V5": "V2", "V6": "V1", "V7": "V2", "V7G": "V7",
	"C1": "V1", "C2": "V1", "C3": "V1", "C4": "V3", "C5": "V3", "C6": "V4", "C7": "V4", "C8": "V6", "C9": "V4",
}

var views := {}
var lights_data := {}
var view := "V2"
var room: Node3D
var streets := {}            # time → Node3D
var drawer: Node3D
var light_root: Node3D       # 상태에 따라 다시 만드는 빛
var phone_light: OmniLight3D
var desk_phone_light: OmniLight3D
var cam: Camera3D
var mats := {}               # 재질 이름 → [ShaderMaterial]
var tex := {}
var police_t := 0.0

# 하늘: 0 밤 · 1 푸른빛 · 2 새벽 · 3 아침. 단계 사이는 섞는다
const SKY := ["off", "blue", "dawn", "morning"]
const STREET := ["night", "blue", "dawn", "morning"]
var sky := 0.0
var sky_force := -1.0          # 확인용: 하늘을 이 단계로 고정
var sky_lights := []           # [Light3D, [[색, 세기] × 4]]
var sky_hemi := []             # 단계별 [하늘, 땅]
var room_hemi := [Vector3.ZERO, Vector3.ZERO]   # 불을 켰을 때 더하는 반구광
var street_i := -1
const SfxScript := preload("res://scripts/sound.gd")
var sfx

# 이동/둘러보기
var base_pos := Vector3.ZERO
var base_basis := Basis()
var base_fov := 60.0
var look := Vector2.ZERO     # -1..1
var moving := false
var post: ColorRect
var label: Label
var back_label: Label
var hover := -1

# 이야기와 휴대폰
var story: Story
var ui: PhoneUI
var hotspots := {}
var time_scale := 6.0        # 현실 1초 = 게임 6초 (게임 1분 = 10초)

func _ready() -> void:
	var f := FileAccess.open("res://assets/lights.json", FileAccess.READ)
	lights_data = JSON.parse_string(f.get_as_text())
	for k in lights_data["views"]:
		var v: Dictionary = lights_data["views"][k]
		views[k] = {"pos": _v3(v["pos"]), "look": _v3(v["look"]), "fov": float(v["fov"])}
	for k in ["empty", "tall", "suit", "police", "det"]:
		tex["intercom_" + k] = load("res://assets/tex/intercom_%s.png" % k)
	tex["dog_front"] = load("res://assets/tex/dog_front.png")
	tex["dog_back"] = load("res://assets/tex/dog_back.png")

	room = _load_glb("res://assets/room.glb")
	add_child(room)
	for t in ["night", "blue", "dawn", "morning"]:
		var s := _load_glb("res://assets/street_%s.glb" % t)
		s.visible = false
		_no_shadow(s)
		add_child(s)
		streets[t] = s
	drawer = _load_glb("res://assets/drawer.glb")
	drawer.position = DRAWER_OFS
	add_child(drawer)

	cam = Camera3D.new()
	cam.near = 0.03
	cam.far = 90.0
	add_child(cam)
	phone_light = OmniLight3D.new()
	phone_light.light_color = Color.html("#9ab8ff")
	phone_light.omni_attenuation = 2.0
	phone_light.omni_range = 12.0
	add_child(phone_light)
	desk_phone_light = OmniLight3D.new()
	desk_phone_light.light_color = Color.html("#c8d8ff")
	desk_phone_light.light_energy = _e(0.05)
	desk_phone_light.omni_range = 1.2
	desk_phone_light.omni_attenuation = 2.0
	add_child(desk_phone_light)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.BLACK
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	add_child(env)

	hotspots = HOTSPOTS.duplicate(true)
	# 책상 위 클로즈업에서 언니 휴대폰을 집는다
	hotspots["C9"] = [[_find(room, "DeskPhone").global_position + Vector3(0, 0.02, 0), 0.07, "!phone", "언니 휴대폰"]]
	# 노트북: 책상 묶음 안에서 휴대폰 옆 (art/scene/props_room.js의 desk()와 같은 자리)
	var desk_g: Node3D = _find(room, "DeskPhone").get_parent()
	hotspots["C9"].append([desk_g.to_global(Vector3(0.02, 0.75, 0.34)), 0.13, "!laptop", "노트북"])
	story = Story.new()
	story.world = state
	story.world_changed.connect(_on_world)
	sfx = SfxScript.new()
	add_child(sfx)
	story.sfx.connect(sfx.play_text)
	story.notified.connect(func(ph, chat, _w, _t): sfx.notify(ph, String(chat)))
	_build_ui()
	_parse_args()
	# 시작 화면: 확인용으로 찍을 때는 건너뛴다 (--title로 볼 수 있다)
	ui.title = _force_title or (_shot_path == "" and _ui_cmds == "" and _ff == "")
	if _ff != "":
		var target := Story.sec(_ff)
		while story.t < target:
			story.tick(1.0)
	apply_state()
	_jump(view)
	if _shot_path != "":
		_take_shot()
	elif _play == "":
		_fit_window()
	# 클릭 점검: '처음부터 다시'로 장면이 새로 떠도 이어지게 바깥에 둔다
	if _play != "" and not get_tree().root.has_node("Playtest"):
		var pt: Node = load("res://scripts/playtest.gd").new()
		pt.name = "Playtest"
		pt.path = _play
		pt.out_dir = _play_out
		get_tree().root.add_child.call_deferred(pt)

# 창을 화면에 들어가는 가장 큰 정수 배로 (작은 노트북에서 넘치지 않게, 큰 화면에서 작지 않게)
func _fit_window() -> void:
	var w := get_window()
	if w.mode != Window.MODE_WINDOWED or DisplayServer.get_name() == "headless":
		return
	var r := DisplayServer.screen_get_usable_rect(w.current_screen)
	var k := maxi(1, mini(r.size.x / 320, (r.size.y - 40) / 240))   # 40: 창 제목 줄
	w.min_size = Vector2i(320, 240)
	w.size = Vector2i(320, 240) * k
	w.position = r.position + Vector2i((r.size.x - w.size.x) / 2, maxi(32, (r.size.y - w.size.y) / 2))

func _toggle_full() -> void:
	var w := get_window()
	if w.mode == Window.MODE_FULLSCREEN:
		w.mode = Window.MODE_WINDOWED
		_fit_window()
	else:
		w.mode = Window.MODE_FULLSCREEN

# ---------- 불러오기 ----------
func _load_glb(path: String) -> Node3D:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i)
			var pm := PS1.convert(src)
			if pm == null:
				continue
			m.set_surface_override_material(i, pm)
			if pm.resource_name != "":
				if not mats.has(pm.resource_name):
					mats[pm.resource_name] = []
				if not mats[pm.resource_name].has(pm):
					mats[pm.resource_name].append(pm)
			# 그늘 데칼과 빛나는 면은 그림자를 드리우지 않는다
			var bm := src as BaseMaterial3D
			if bm and (bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.emission_enabled):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func _no_shadow(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _v3(a) -> Vector3:
	return Vector3(a[0], a[1], a[2])

# three.js의 빛 세기 → Godot. three.js는 확산광에 1/π가 붙는다
func _e(x: float) -> float:
	return x / PI

# ---------- 상태 적용 ----------
func set_state(changes: Dictionary) -> void:
	state.merge(changes, true)
	apply_state()

# 하늘 단계: 05:40부터 06:20까지 푸른빛, 06:35 새벽, 06:50 아침
static func sky_at(tt: float) -> float:
	var pts := [[Story.sec("05:40"), 0.0], [Story.sec("06:20"), 1.0], [Story.sec("06:35"), 2.0], [Story.sec("06:50"), 3.0]]
	if tt <= pts[0][0]:
		return 0.0
	for i in range(1, pts.size()):
		if tt <= pts[i][0]:
			return lerpf(pts[i - 1][1], pts[i][1], (tt - pts[i - 1][0]) / (pts[i][0] - pts[i - 1][0]))
	return 3.0

func _hemi_of(hs: Array) -> Array:
	var sk := Vector3.ZERO
	var gr := Vector3.ZERO
	for d in hs:
		var c := Color.html(d["color"]).srgb_to_linear()
		var g := Color.html(d["ground"]).srgb_to_linear()
		sk += Vector3(c.r, c.g, c.b) * float(d["energy"])
		gr += Vector3(g.r, g.g, g.b) * float(d["energy"])
	return [sk, gr]

func apply_state() -> void:
	if state["light"] in ["blue", "dawn", "morning"]:
		sky_force = float(SKY.find(state["light"]))
		state["light"] = "off"
	var lit: bool = state["light"] == "on"
	sky = sky_force if sky_force >= 0.0 else sky_at(story.t)

	# 빛 다시 만들기
	if light_root:
		light_root.queue_free()
	light_root = Node3D.new()
	add_child(light_root)
	sky_lights.clear()
	# 방의 불(천장, 스탠드)은 스위치를 따른다
	if lit:
		for d in lights_data["states"]["on"]:
			if d["tag"] in ["ceil", "fill", "lamp"]:
				light_root.add_child(_make_light(d, Vector3.ZERO))
	var on_h := _hemi_of(lights_data["states"]["on"].filter(func(d): return d["type"] == "hemi"))
	var off_h := _hemi_of(lights_data["states"]["off"].filter(func(d): return d["type"] == "hemi"))
	room_hemi = [on_h[0] - off_h[0], on_h[1] - off_h[1]] if lit else [Vector3.ZERO, Vector3.ZERO]
	# 하늘을 따라 바뀌는 빛: 단계마다 같은 자리의 빛을 짝지어 세기와 색을 섞는다
	var groups := {}
	var order := []
	sky_hemi.clear()
	for si in 4:
		var lists := [["s", lights_data["states"][SKY[si]]], ["t", lights_data["street"][STREET[si]]]]
		var seen := {}
		for pair in lists:
			for d in pair[1]:
				if d["type"] == "hemi":
					continue
				var tag: String = d["tag"]
				if tag == "hall" and state["door"] != "crack":
					continue
				if tag == "window_street" and lit:
					continue   # 불 켠 방에서는 창밖 가로등 빛이 묻힌다
				if tag == "juwon" and state["car"] != "juwon":
					continue
				if tag.begins_with("police") and state["police"] != "on":
					continue
				var base := "%s:%s:%s" % [pair[0], d["type"], tag]
				var key := "%s:%d" % [base, int(seen.get(base, 0))]
				seen[base] = int(seen.get(base, 0)) + 1
				if not groups.has(key):
					groups[key] = {"d": d, "st": [null, null, null, null]}
					order.append(key)
				groups[key]["st"][si] = [Color.html(d["color"]), float(d["energy"])]
		sky_hemi.append(_hemi_of(lights_data["states"][SKY[si]].filter(func(d): return d["type"] == "hemi")))
	for key in order:
		var g: Dictionary = groups[key]
		var st: Array = g["st"]
		# 빠진 단계는 세기 0, 색은 가까운 단계의 것
		for si in 4:
			if st[si] == null:
				for dd in [1, -1, 2, -2, 3, -3]:
					var j: int = si + dd
					if j >= 0 and j < 4 and st[j] != null:
						st[si] = [st[j][0], 0.0]
						break
		var l := _make_light(g["d"], Vector3.ZERO)
		if String(g["d"]["tag"]) != "":
			l.set_meta("tag", g["d"]["tag"])
		light_root.add_child(l)
		sky_lights.append([l, st])
	for d in lights_data["drawer"]:
		if d["type"] != "hemi":
			light_root.add_child(_make_light(d, DRAWER_OFS))
	street_i = -1
	_apply_sky()

	# 빛나는 면
	_glow("GLOW_CEIL", lit)
	_glow("GLOW_LAMP", lit)
	_screen("SCREEN_PHONE", state["phone"] == "desk" and not lit, null)
	var ic: String = state["intercom"]
	_screen("SCREEN_INTERCOM", ic != "0", tex.get("intercom_" + ic, null))
	_find(room, "DeskPhone").visible = state["phone"] == "desk"
	desk_phone_light.visible = state["phone"] == "desk" and not lit
	var dp := _find(room, "DeskPhone")
	desk_phone_light.global_position = dp.global_position + Vector3(0, 0.12, 0)
	for m in mats.get("PHOTO_DOG", []):
		m.set_shader_parameter("albedo_tex", tex["dog_" + state["drawer_side"]])

	# 문, 걸쇠, 옷장
	var pivot := _find(room, "DoorPivot")
	pivot.rotation.y = -0.12 if state["door"] == "crack" else 0.0
	var arm := _find(room, "GuardArm")
	if state["latch"] == "on":
		var stud: Vector3 = (arm.get_parent() as Node3D).to_local((_find(room, "GuardStud") as Node3D).global_position)
		arm.rotation = Vector3(0, atan2(-(stud.z - 0.1), stud.x + 0.47), 0)
	else:
		arm.rotation = Vector3(0, 0, -PI / 2 + 0.12)
	var cd := _find(room, "ClosetDoorR")
	cd.rotation.y = 1.1 if state["closet"] == "open" else (0.17 if view == "V7G" else 0.0)
	_update_phone_light()

func _find(root: Node, n: String) -> Node3D:
	return root.find_child(n, true, false) as Node3D

func _glow(name: String, on: bool) -> void:
	for m in mats.get(name, []):
		if not m.has_meta("e0"):
			m.set_meta("e0", m.get_shader_parameter("emission_energy"))
		m.set_shader_parameter("emission_energy", m.get_meta("e0") if on else 0.0)
		m.set_shader_parameter("albedo_color", Color.BLACK if on else Color(0.87, 0.87, 0.87))

func _screen(name: String, on: bool, t: Texture2D) -> void:
	for m in mats.get(name, []):
		if not m.has_meta("e0"):
			m.set_meta("e0", m.get_shader_parameter("emission_energy"))
		m.set_shader_parameter("emission_energy", m.get_meta("e0") if on else 0.0)
		m.set_shader_parameter("albedo_color", Color.BLACK if on else Color(0.05, 0.055, 0.06))
		m.set_shader_parameter("emission_color", Color.WHITE)
		if t:
			m.set_shader_parameter("emission_tex", t)

# 하늘 단계를 빛에 옮긴다 (매 프레임 조금씩)
func _apply_sky() -> void:
	var i0 := clampi(int(floor(sky)), 0, 2)
	var k := clampf(sky - i0, 0.0, 1.0)
	for e in sky_lights:
		var l: Light3D = e[0]
		var a: Array = e[1][i0]
		var b: Array = e[1][i0 + 1]
		var en := lerpf(a[1], b[1], k)
		l.light_color = (a[0] as Color).lerp(b[0], k)
		l.light_energy = _e(en)
		if en <= 0.001:
			l.visible = false
		elif not String(l.get_meta("tag", "")).begins_with("police"):
			l.visible = true
	var ha: Array = sky_hemi[i0]
	var hb: Array = sky_hemi[i0 + 1]
	if view != "C6":
		RenderingServer.global_shader_parameter_set("hemi_sky", (ha[0] as Vector3).lerp(hb[0], k) + room_hemi[0])
		RenderingServer.global_shader_parameter_set("hemi_ground", (ha[1] as Vector3).lerp(hb[1], k) + room_hemi[1])
	# 창밖 거리 모형은 가까운 단계의 것을 보인다
	var si := clampi(int(round(sky)), 0, 3)
	if si != street_i:
		street_i = si
		var time: String = STREET[si]
		for t in streets:
			streets[t].visible = t == time
		var st: Node3D = streets[time]
		_find(st, "CarJuwon").visible = state["car"] == "juwon"
		_find(st, "CarPolice").visible = state["police"] == "on"
	if phone_light:
		phone_light.light_energy = _e(lerpf(0.75, 0.45, clampf(sky, 0.0, 1.0)))

func _set_hemi(hs: Array) -> void:
	var sky := Vector3.ZERO
	var gr := Vector3.ZERO
	for d in hs:
		var c := Color.html(d["color"]).srgb_to_linear()
		var g := Color.html(d["ground"]).srgb_to_linear()
		sky += Vector3(c.r, c.g, c.b) * float(d["energy"])
		gr += Vector3(g.r, g.g, g.b) * float(d["energy"])
	RenderingServer.global_shader_parameter_set("hemi_sky", sky)
	RenderingServer.global_shader_parameter_set("hemi_ground", gr)

func _make_light(d: Dictionary, ofs: Vector3) -> Light3D:
	var l: Light3D
	var pos := _v3(d["pos"]) + ofs
	var rng: float = d.get("range", 0.0)
	if rng <= 0.0:
		rng = 40.0
	match d["type"]:
		"spot":
			var s := SpotLight3D.new()
			s.spot_range = rng
			s.spot_attenuation = d.get("decay", 2.0)
			s.spot_angle = rad_to_deg(d["angle"])
			s.spot_angle_attenuation = lerp(6.0, 0.9, float(d.get("penumbra", 0.0)))
			l = s
		"dir":
			var dl := DirectionalLight3D.new()
			dl.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			dl.directional_shadow_max_distance = 30.0
			l = dl
		_:
			var o := OmniLight3D.new()
			o.omni_range = rng
			o.omni_attenuation = d.get("decay", 2.0)
			l = o
	l.light_color = Color.html(d["color"])
	l.light_energy = _e(d["energy"])
	l.light_specular = 0.5
	l.shadow_enabled = d["shadow"]
	l.shadow_bias = 0.03
	l.position = pos
	if d.has("target"):
		var t := _v3(d["target"]) + ofs
		var up := Vector3.UP if absf((t - pos).normalized().y) < 0.99 else Vector3.FORWARD
		l.transform = Transform3D(Basis.looking_at(t - pos, up), pos)
	return l

func _update_phone_light() -> void:
	# 불 끈 방에서 초아의 손에 든 휴대폰 빛: 카메라 조금 앞, 가슴 높이
	var light: String = state["light"]
	var on := light != "on" and not view.begins_with("C") and view != "V5" and view != "V7G"
	phone_light.visible = on
	phone_light.light_energy = _e(lerpf(0.75, 0.45, clampf(sky, 0.0, 1.0)))

# ---------- 이동 ----------
func _view_xform(k: String) -> Array:
	var v: Dictionary = views[k]
	var pos: Vector3 = v["pos"]
	var lk: Vector3 = v["look"]
	if k == "C6":
		pos += DRAWER_OFS
		lk += DRAWER_OFS
	var dir := (lk - pos).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.BACK
	return [pos, Basis.looking_at(dir, up), v["fov"]]

func _jump(k: String) -> void:
	view = k
	var x := _view_xform(k)
	base_pos = x[0]
	base_basis = x[1]
	base_fov = x[2]
	_apply_cam()
	_after_move()

func go(k: String) -> void:
	if k == "!phone":
		pick_up_phone()
		return
	if k.begins_with("!"):
		_act(k)
		return
	if moving or k == view or not views.has(k):
		return
	moving = true
	hover = -1
	label.visible = false
	var from := view
	var x := _view_xform(k)
	var teleport := k == "C6" or from == "C6" or k == "V7G" or from == "V7G" or from == "V6" or k == "V6"
	var tw := create_tween()
	if teleport:
		# 다른 장면으로 건너뛸 때는 검게 끊는다
		tw.tween_method(func(f): post.material.set_shader_parameter("fade", f), 0.0, 1.0, 0.25)
		tw.tween_callback(func(): _jump(k))
		tw.tween_method(func(f): post.material.set_shader_parameter("fade", f), 1.0, 0.0, 0.25)
	else:
		var p0 := base_pos
		var q0 := Quaternion(base_basis)
		var f0 := base_fov
		var q1 := Quaternion(x[1] as Basis)
		view = k
		_after_move()
		tw.tween_method(func(t):
			var e: float = t * t * (3.0 - 2.0 * t)
			base_pos = p0.lerp(x[0], e)
			base_basis = Basis(q0.slerp(q1, e))
			base_fov = lerp(f0, float(x[2]), e)
		, 0.0, 1.0, MOVE_TIME)
	tw.tween_callback(func():
		moving = false
		story.spot(view)
	)

func _after_move() -> void:
	state["at"] = view
	_update_phone_light()
	var cd := _find(room, "ClosetDoorR")
	if cd and state["closet"] != "open":
		cd.rotation.y = 0.17 if view == "V7G" else 0.0
	back_label.text = "▼ 돌아가기" if view.begins_with("C") else "▼ 돌아서기"
	# 서랍 클로즈업에서는 서랍 장면의 은은한 반구광으로
	if view == "C6":
		_set_hemi(lights_data["drawer"].filter(func(d): return d["type"] == "hemi"))
	else:
		_apply_sky()

func _apply_cam() -> void:
	var yaw := -look.x * deg_to_rad(LOOK_YAW) * (0.3 if view.begins_with("C") else 1.0)
	var pitch := -look.y * deg_to_rad(LOOK_PITCH) * (0.3 if view.begins_with("C") else 1.0)
	var b := Basis(Vector3.UP, yaw) * base_basis
	b = b * Basis(Vector3.RIGHT, pitch)
	cam.transform = Transform3D(b, base_pos)
	cam.fov = base_fov
	if phone_light.visible:
		var fwd := -base_basis.z
		fwd.y = 0
		fwd = fwd.normalized()
		phone_light.global_position = base_pos + fwd * 0.25 + Vector3(0, -0.3, 0)

# ---------- 입력, 화면 ----------
func get_theme_default_font() -> Font:
	return ThemeDB.fallback_font

# 갈무리(Galmuri) 픽셀 글꼴: 만든 크기(11은 12px, 9는 10px) 그대로, 번지지 않게
const FONT_MAIN := "res://fonts/Galmuri11.ttf"
const FONT_SMALL := "res://fonts/Galmuri9.ttf"

static func pixel_font(path: String) -> FontFile:
	var f := load(path) as FontFile
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.generate_mipmaps = false
	f.multichannel_signed_distance_field = false
	return f

func _build_ui() -> void:
	var font_main := pixel_font(FONT_MAIN)
	var font_small := pixel_font(FONT_SMALL)
	ThemeDB.fallback_font = font_main
	ThemeDB.fallback_font_size = 12
	var cl := CanvasLayer.new()
	add_child(cl)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/post.gdshader")
	post.material = pm
	cl.add_child(post)
	var cl2 := CanvasLayer.new()
	cl2.layer = 2
	add_child(cl2)
	ui = PhoneUI.new()
	ui.setup(story, pixel_font("res://fonts/Galmuri7.ttf"), font_small, font_main, pixel_font("res://fonts/Galmuri11-Bold.ttf"))
	cl.add_child(ui)
	cl.move_child(ui, 0)   # 휴대폰 화면도 방과 같은 색 줄이기, 디더링을 거친다
	label = Label.new()
	label.add_theme_font_override("font", font_main)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.visible = false
	cl2.add_child(label)
	back_label = Label.new()
	back_label.add_theme_font_override("font", font_small)
	back_label.add_theme_font_size_override("font_size", 10)
	back_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	back_label.add_theme_color_override("font_outline_color", Color.BLACK)
	back_label.add_theme_constant_override("outline_size", 2)
	back_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back_label.position = Vector2(0, 226)
	back_label.size = Vector2(320, 12)
	back_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl2.add_child(back_label)

func _process(delta: float) -> void:
	var vp := get_viewport()
	var size := vp.get_visible_rect().size
	if not ui.title:
		story.tick(delta * time_scale)
	if sky_force < 0.0:
		var s := sky_at(story.t)
		if absf(s - sky) > 0.0004:
			sky = s
			_apply_sky()
	sfx.sky = sky
	sfx.car_idle = state["car"] == "juwon"
	back_label.visible = not ui.blocking()
	if ui.blocking():
		label.visible = false
		hover = -1
		look = look.lerp(Vector2.ZERO, 1.0 - exp(-delta * 4.0))
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if ui.over_button(vp.get_mouse_position()) else Input.CURSOR_ARROW)
	elif _shot_path == "":
		var m := vp.get_mouse_position()
		var target := Vector2(clampf(m.x / size.x * 2.0 - 1.0, -1, 1), clampf(m.y / size.y * 2.0 - 1.0, -1, 1))
		# 가운데 근처는 움직이지 않게 (가만히 볼 때 화면이 흔들리지 않도록)
		target = target.sign() * (target.abs() - Vector2(0.2, 0.2)).max(Vector2.ZERO) / 0.8
		look = look.lerp(target, 1.0 - exp(-delta * 4.0))
		_update_hover(m)
	elif _fake_mouse.x >= 0:
		_update_hover(_fake_mouse)
	_apply_cam()
	# 경찰차 경광등: 붉은빛과 푸른빛이 번갈아
	if state["police"] == "on":
		police_t += delta
		var ph := fmod(police_t * 2.2, 1.0) < 0.5
		for l in light_root.get_children():
			if l.has_meta("tag"):
				var tg: String = l.get_meta("tag")
				if tg == "police_red":
					l.visible = ph
				elif tg == "police_blue":
					l.visible = not ph

func _update_hover(m: Vector2) -> void:
	hover = -1
	if moving:
		label.visible = false
		return
	var hs: Array = hotspots.get(view, [])
	var best := 1e9
	for i in hs.size():
		var h: Array = hs[i]
		var p: Vector3 = h[0]
		if view == "C6":
			p += DRAWER_OFS
		if cam.is_position_behind(p):
			continue
		var sp := cam.unproject_position(p)
		var edge := cam.unproject_position(p + cam.global_transform.basis.x * float(h[1]))
		var r := maxf(sp.distance_to(edge), 6.0)
		var dd := sp.distance_to(m)
		if dd < r and dd < best:
			best = dd
			hover = i
	var hn: String = ui.hud_name(m)
	if hn != "":
		hover = -1
	if hover >= 0 or hn != "":
		label.text = hn if hn != "" else _hs_label(hs[hover])
		label.position = (m + Vector2(6, -14)).floor().clamp(Vector2.ZERO, Vector2(316 - label.get_minimum_size().x, 222))
		if view == "C6" and hn == "":
			label.position = Vector2(132, 171)   # 사진 뒷면의 글씨를 가리지 않게 사진 아래에
		label.visible = true
	else:
		label.visible = false
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover >= 0 or m.y > 220 or ui.over_button(m) else Input.CURSOR_ARROW)

func _unhandled_input(ev: InputEvent) -> void:
	var mp := get_viewport().get_mouse_position()
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_F11 or (ev.keycode == KEY_ENTER and ev.alt_pressed)):
		_toggle_full()
		return
	# 휴대폰, 수첩, 화면 위 버튼이 먼저 받는다
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_LEFT and ui.click(mp):
			return
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and ui.wheel(mp, -1.0 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0):
			return
		if ev.button_index == MOUSE_BUTTON_RIGHT and ui.blocking():
			ui.back()
			return
	if ev is InputEventKey and ev.pressed and ui.laptop and ui.lap_key(ev):
		return
	if ev is InputEventKey and ev.pressed and ui.up != "" and ui.pad_key(ev):
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE and ui.blocking():
			ui.back()
			return
		if ui.title or ui.talking() or ui.laptop or not story.ending.is_empty():
			return   # 시작 화면, 문 앞 대화, 노트북, 엔딩에서는 휴대폰·수첩·시간 키가 듣지 않는다
		if ev.keycode == KEY_TAB:
			if ui.up != "":
				ui.down()
			else:
				ui.open("unni" if ui.have_unni else "choa")
			return
		if ev.keycode == KEY_N:
			ui.book = not ui.book
			return
		if ev.keycode == KEY_T:
			time_scale = {6.0: 30.0, 30.0: 120.0, 120.0: 6.0}[time_scale]
			return
	if ui.blocking():
		return
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if hover >= 0:
				go(hotspots[view][hover][2])
			elif get_viewport().get_mouse_position().y > 220:
				go(BACK[view])
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			go(BACK[view])
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		go(BACK[view])
	elif ev is InputEventKey and ev.pressed and not ev.echo and OS.is_debug_build():
		# 내보낸 게임에서는 꺼진다. 개발용 단축키: 1~5 빛, D 문틈, G 걸쇠, C 차, I 인터폰, O 옷장, F 서랍 사진 뒤집기
		match ev.keycode:
			KEY_1: set_state({"light": "on"})
			KEY_2:
				sky_force = -1.0
				set_state({"light": "off"})
			KEY_3: set_state({"light": "blue"})
			KEY_4: set_state({"light": "dawn"})
			KEY_5: set_state({"light": "morning"})
			KEY_D: set_state({"door": "closed" if state["door"] == "crack" else "crack"})
			KEY_G: set_state({"latch": "off" if state["latch"] == "on" else "on"})
			KEY_C: set_state({"car": "none" if state["car"] == "juwon" else "juwon"})
			KEY_P: set_state({"police": "off" if state["police"] == "on" else "on"})
			KEY_I: set_state({"intercom": {"0": "empty", "empty": "tall", "tall": "suit", "suit": "police", "police": "det", "det": "0"}[state["intercom"]]})
			KEY_O: set_state({"closet": "closed" if state["closet"] == "open" else "open"})
			KEY_F: set_state({"drawer_side": "back" if state["drawer_side"] == "front" else "front"})

# 이야기가 방을 바꾼다 (차, 인터폰, 문, 경찰차)
func _on_world(_w: Dictionary) -> void:
	apply_state()

func _hs_label(h: Array) -> String:
	match h[2]:
		"!latch": return "걸쇠 풀기" if state["latch"] == "on" else "걸쇠 걸기"
		"!flip": return "뒤집기" if state["drawer_side"] == "front" else "다시 뒤집기"
		"!light": return "불 켜기" if state["light"] == "off" else "불 끄기"
	return h[3]

# 현관에서 하는 일: 문 열기, 걸쇠, 불
func _act(k: String) -> void:
	match k:
		"!latch":
			var on: bool = state["latch"] != "on"
			set_state({"latch": "on" if on else "off"})
			story.hear("철컥. 걸쇠를 걸었다." if on else "걸쇠를 풀었다.")
		"!light":
			if state["light"] in ["on", "off"]:
				set_state({"light": "off" if state["light"] == "on" else "on"})
				story.hear("딸깍.")
		"!flip":
			var back: bool = state["drawer_side"] == "front"
			set_state({"drawer_side": "back" if back else "front"})
			if back:
				story.spot("C6B")   # 뒷면의 날짜: 노트북 비밀번호의 반쪽
		"!laptop":
			if story.flags.has("act3") or story.lap["open"]:
				ui.open_laptop()
			else:
				story.say("언니 노트북. 지금은 언니 휴대폰이 먼저야.")
		"!door":
			if story.flags.has("det_waiting"):
				ui.down()
				story.talk_start("det")
			elif story.flags.has("dg_door") and not story.flags.has("dg_gone"):
				if story.flags.has("dg_talked"):
					story.say("문 너머에서 기다리고 있어. 열면 안 돼.")
				else:
					ui.down()
					story.talk_start("dg")
			elif story.flags.has("mj_door") and not story.flags.has("met_mj"):
				ui.down()
				story.talk_start("mj")
			else:
				story.say("문 밖은 조용하다. 지금 열 이유는 없어.")
	ui.queue_redraw()

func pick_up_phone() -> void:
	if state["phone"] != "desk":
		return
	set_state({"phone": "hand"})
	ui.have_unni = true
	story.clue("phone")
	story.say("주원 오빠가 아홉 통? 무슨 일이야.")
	ui.open("unni")

# ---------- 자동 확인용: godot -- --view=V2 --light=off --shot=out.png ----------
var _shot_path := ""
var _go_to := ""
var _show_hs := false
var _fake_mouse := Vector2(-1, -1)   # 확인용: 이 자리에 마우스가 있는 것처럼
var _ff := ""                        # 확인용: 이 시각까지 이야기를 빨리 돌린다
var _ui_cmds := ""                   # 확인용: 휴대폰 조작 순서 (README 참고)
var _force_title := false            # 확인용: 찍을 때도 시작 화면을 보인다
var _play := ""                      # 클릭 점검 대본 (playtest.gd)
var _play_out := ""

func _run_ui(cmds: String) -> void:
	for c in cmds.split(";", false):
		var kv := c.strip_edges().split(":", true, 1)
		var a: String = kv[1] if kv.size() > 1 else ""
		match kv[0]:
			"phone": pick_up_phone()
			"up": ui.open(a)
			"unlock": ui._unlock(ui.up)
			"go": ui._go(ui.up, a)
			"chat": ui._goto_chat(ui.up, a)
			"cmp": ui._open_cmp(ui.up)
			"intent": ui._pick_intent(ui.nav[ui.up]["cmp"], a)
			"card": ui._pick_card(ui.nav[ui.up]["cmp"], a)
			"slot":
				var sv := a.split("=")
				ui._pick_slot(ui.nav[ui.up]["cmp"], sv[0], sv[1])
			"step": ui._pick_step(ui.nav[ui.up]["cmp"], int(a))
			"send":
				var cm: Dictionary = ui.nav[ui.up]["cmp"]
				ui._send(ui.up, ui.nav[ui.up]["chat"], story.card(cm["card"]), cm)
			"choose": ui._choose(ui.up, ui.nav[ui.up]["chat"], int(a))
			"gotall":
				for id in story.D["exprs"]:
					story.got[id] = 0
			"collect": story.collect(a)
			"book":
				ui.book = true
				ui.book_tab = int(a)
			"wait":
				var target := story.t + float(a)
				while story.t < target and story.talk.is_empty():
					story.tick(1.0)
			"scroll": ui.nav[ui.up]["scroll"] = float(a)
			"sleep": await get_tree().create_timer(float(a)).timeout
			"cscroll":
				await RenderingServer.frame_post_draw
				var cm: Dictionary = ui.nav[ui.up]["cmp"]
				cm["scroll"] = minf(float(a), cm.get("max", 0.0))
			"click":
				ui.queue_redraw()
				await RenderingServer.frame_post_draw
				var p := a.split(",")
				if not ui.click(Vector2(float(p[0]), float(p[1]))):
					_unhandled_input_click(Vector2(float(p[0]), float(p[1])))
			"back": ui.back()
			"down": ui.down()
			"spot": story.spot(a)
			"act": _act("!" + a)
			"talk": story.talk_start(a)
			"tnext": story.talk_next()
			"topt": story.talk_opt(int(a))
			"tshow": story.talk_show(a)
			"tshowdone": story.talk_show_done()
			"tpick": story.talk_pick(a)
			"tpickdone": story.talk_pick_done()
			"report":
				var rp := a.split(":")
				story.do_report(rp[0], Array(rp[1].split(",", false)) if rp.size() > 1 else [], rp.size() > 2 and rp[2] == "quiet")
			"ded":
				var dp := a.split(":")
				story.deduce(dp[0], int(dp[1]), Array(dp[2].split(",", false)))
			"clue": story.clue(a)
			"smsth": ui._goto_sms(ui.up, a)
			"spick":
				# 문자 대화: 지금 보이는 답 가운데 n번째 (0부터)
				var sp := a.split(":")
				var os: Array = story.sms_opts(sp[0])
				if int(sp[1]) < os.size():
					story.sms_pick(sp[0], int(os[int(sp[1])]))
				else:
					print("[ui] spick 없음 ", a, " 보이는 답 ", os)
			"pad":
				for ch in a:
					ui._pad_digit(ch)
			"padopen": ui._pad_open(a)
			"logout": ui._logout_do()
			"laptop": ui.open_laptop()
			"pw":
				ui.lap_in = a
				ui._lap_enter()
			"lapfile": ui._lap_pick(a)
			"lapsend": ui._lap_send_on()
			"mail": ui._lap_mail(a)
			"memo": ui._goto_memo(ui.up, int(a))
			"flag": story.flags[a] = story.minute()
			"bm": story._bm(int(a), "(확인용)")
			"enext": story.ending_next()
			"ending": story.start_ending(a)
			"photo": story.photo_tap(int(a))
			"world":
				var wv := a.split("=")
				set_state({wv[0]: wv[1]})
		await get_tree().process_frame
	if ui.up != "":
		ui.rise = 1.0

func _unhandled_input_click(p: Vector2) -> void:
	_update_hover(p)
	if hover >= 0:
		go(hotspots[view][hover][2])

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--") or not a.contains("="):
			continue
		var kv := a.substr(2).split("=", true, 1)
		match kv[0]:
			"view": view = kv[1]
			"shot": _shot_path = kv[1]
			"go": _go_to = kv[1]
			"hs": _show_hs = true
			"title": _force_title = true
			"sfxdump": sfx.dump(kv[1])
			"mouse":
				var mp := kv[1].split(",")
				_fake_mouse = Vector2(float(mp[0]), float(mp[1]))
			"t": _ff = kv[1]
			"mode": story.mode = kv[1]
			"ui": _ui_cmds = kv[1]
			"play": _play = kv[1]
			"playout": _play_out = kv[1]
			"look":
				var p := kv[1].split(",")
				look = Vector2(float(p[0]), float(p[1]))
			_: state[kv[0]] = kv[1]

func _take_shot() -> void:
	for i in 4:
		await get_tree().process_frame
	if _go_to != "":
		go(_go_to)
		await get_tree().create_timer(MOVE_TIME * 0.5).timeout
	if _ui_cmds != "":
		await _run_ui(_ui_cmds)
		ui.clock += 0.0
		for i in 3:
			await get_tree().process_frame
	if _show_hs:
		# 클릭 자리를 동그라미로 그려 본다 (확인용)
		var c := Control.new()
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		var cl := CanvasLayer.new()
		cl.layer = 3
		add_child(cl)
		cl.add_child(c)
		c.draw.connect(func():
			for h in hotspots.get(view, []):
				var p: Vector3 = h[0]
				if view == "C6":
					p += DRAWER_OFS
				if cam.is_position_behind(p):
					continue
				var sp := cam.unproject_position(p)
				var r := maxf(sp.distance_to(cam.unproject_position(p + cam.global_transform.basis.x * float(h[1]))), 6.0)
				c.draw_arc(sp, r, 0, TAU, 24, Color(1, 0.3, 0.2), 1.0)
				c.draw_string(get_theme_default_font(), sp + Vector2(-r, -r - 2), h[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		)
		c.queue_redraw()
		for i in 2:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_path)
	get_tree().quit()
