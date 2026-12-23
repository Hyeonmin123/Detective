# 「1」 세계: 402호, 4층 복도, 막차. 걷고 둘러보고, 물건에 다가가서 본다.
# 방, 거리, 빛은 art/export.mjs가 만든 assets/를 그대로 쓴다. 이야기는 tale.gd와 장마다의 코드(ch7.gd, ch6.gd)가 이끈다.
extends Node3D

# ---------- 상태 ----------
# light: dim 싱크대 등과 책상 스탠드만 (천장등은 나갔다) | off | on. 창밖 하늘은 이야기의 시각을 따라 바뀐다(sky_at).
# 확인용으로 light=blue|dawn|morning을 주면 불을 끄고 하늘을 그 단계에 고정한다.
var state := {"light": "dim", "latch": "off", "door": "closed", "car": "none", "police": "off", "phone": "desk", "drawer_side": "front"}

const DRAWER_OFS := Vector3(100, 0, 0)   # 서랍 클로즈업은 따로 지은 작은 장면이라 멀리 둔다
const MOVE_TIME := 0.6

# ---------- 걷기 ----------
# view가 "W"면 걸어다니는 중이고, 나머지(C3, C5~C8, V5, V6, HL)는 다가가서 멈춘 화면이다.
const EYE := 1.5                          # 눈높이 (m)
const STEP_DOWN := 0.12                   # 현관 타일은 방바닥보다 한 단 낮다
const BODY := 0.2                         # 몸 반지름
const WALK_SPEED := 1.38
const WALK_FOV := 62.0
const REACH := 2.0                        # 이 안에 있어야 누를 수 있다
const FAR_MARK := 5.5                     # 할 일이 있는 자리는 이만큼 멀어도 보인다
# 부딪히고 시야를 가리는 것: [x0, x1, z0, z1, 아래, 위] (m, art/scene/room.js의 배치와 같다)
const SOLID := [
	[0.0, 1.4, 4.35, 7.0, 0.0, 2.4],      # 욕실
	[0.0, 1.12, 0.0, 2.08, 0.0, 0.5],     # 침대
	[0.0, 0.62, 2.35, 3.75, 0.0, 2.3],    # 옷장
	[1.4, 2.2, 2.4, 2.92, 0.0, 0.3],      # 좌식 테이블
	[2.7, 3.3, 0.3, 1.55, 0.0, 0.73],     # 책상
	[2.22, 2.68, 0.76, 1.2, 0.0, 0.5],    # 의자
	[2.96, 3.2, 1.63, 1.87, 0.0, 0.3],    # 휴지통
	[2.7, 3.3, 4.4, 5.5, 0.0, 0.88],      # 싱크대
	[2.95, 3.3, 4.4, 5.5, 1.5, 2.3],      # 싱크대 위 찬장
	[2.7, 3.3, 5.5, 6.0, 0.0, 1.28],      # 냉장고
	[2.96, 3.3, 6.14, 7.0, 0.0, 2.1],     # 신발장
]
# 클릭 자리: [세계 좌표, 반지름(m), 갈 곳, 이름]. "!"로 시작하면 장의 코드가 받는다 (chapter.gd의 act)
const HOTSPOTS := {
	"W": [
		[Vector3(3.0, 0.8, 0.95), 0.1, "!phone", "언니 폰"],
		[Vector3(2.98, 0.9, 0.6), 0.14, "!laptop", "노트북"],
		[Vector3(3.27, 1.38, 1.22), 0.16, "C7", "달력"],
		[Vector3(2.68, 0.6, 0.5), 0.12, "C6", "서랍"],
		[Vector3(1.65, 1.45, 0.02), 0.4, "V5", "창"],
		[Vector3(0.66, 1.2, 3.05), 0.35, "!closet", "옷장"],
		[Vector3(0.6, 0.55, 1.25), 0.4, "!bed", "침대"],
		[Vector3(2.97, 0.95, 4.93), 0.12, "!ramen", "컵라면"],
		[Vector3(2.67, 1.07, 5.82), 0.1, "C5", "냉장고 사진"],
		[Vector3(1.43, 1.1, 5.45), 0.3, "V6", "욕실"],
		[Vector3(2.35, -0.04, 6.55), 0.22, "!shoes", "신발"],
		[Vector3(1.42, 1.5, 6.45), 0.12, "C3", "인터폰"],
		[Vector3(2.3, 1.05, 6.95), 0.3, "!door", "문"],
		[Vector3(2.82, 1.72, 6.9), 0.07, "!latch", "걸쇠"],
		[Vector3(1.41, 1.2, 6.86), 0.06, "!light", "불 스위치"],
	],
	# 4층 복도와 버스 (좌표는 art/scene/hall.js, bus.js)
	"WH": [
		[Vector3(2.735, 1.25, 7.04), 0.1, "HL", "도어락"],
		[Vector3(1.62, 1.32, 7.12), 0.08, "!bell", "초인종"],
		[Vector3(-1.2, 1.45, 7.12), 0.3, "!H401", "401호"],
		[Vector3(-3.9, 0.3, 8.85), 0.35, "!HST", "계단"],
		[Vector3(5.28, 1.45, 7.95), 0.35, "!HW", "창"],
	],
	"WB": [
		[Vector3(1.24, 1.16, -0.42), 0.22, "!B1", "창밖"],
	],
	"C6": [[Vector3(0, 0, 0), 0.07, "!flip", "사진 뒤집기"]],
	"V6": [[Vector3(0.02, 1.7, 5.61), 0.06, "C8", "포스트잇"]],
}

# 복도의 물건 (SOLID와 같은 꼴)
const SOLID_HALL := [
	[4.3, 4.82, 7.1, 7.62, 0.0, 0.5], [-0.53, -0.17, 7.1, 7.5, 0.0, 0.1], [4.5, 5.0, 8.28, 8.8, 0.0, 0.4],
	[1.18, 1.46, 8.46, 8.8, 0.0, 0.8], [4.9, 5.2, 7.1, 7.55, 0.0, 0.3],
]
const HALL_RECT := Rect2(-4.6, 7.1, 9.9, 1.7)
const BUS_OFS := Vector3(0, 0, 300)       # 버스는 멀리 따로 둔다
const SENS_X := [-3.0, 0.3, 2.9]          # 복도 센서등

var place := "room"          # room | hall | bus
var room: Node3D
var hall: Node3D
var bus: Node3D
var drawer: Node3D
var streets := {}            # time → Node3D
var man: Doorman             # 문밖에 선 윤도겸
var closet: Closet
var hall_root: Node3D        # 복도의 빛
var sens: Array = []         # [등, 켜져 있을 남은 시간]
var bus_lamp: Light3D
var bus_reading: Light3D     # 옆자리 독서등
var bus_t := 0.0
var bus_run := 1.0           # 버스가 달리는 정도 (정류장에 서면 0)
var dread: Dread             # 문밖의 기척 (문 밑 빛, 그림자, 문고리, 겁)
var tale: Tale
var jar := 0.0               # 철문을 맞는 울림에 화면이 떨리는 정도
var door_a := 0.0            # 현관문이 열린 각도 (복도 쪽으로)
var title_t := 0.0
var _title_lit := false
var views := {}
var lights_data := {}
var view := "W"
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
var sfx: Sfx

# 이동/둘러보기
var base_pos := Vector3.ZERO
var base_basis := Basis()
var base_fov := 60.0
var pp := Vector3(2.2, EYE - STEP_DOWN, 6.4)   # 서 있는 자리 (눈 위치)
var yaw := 0.08              # 0 = 창 쪽(-z)
var pitch := -0.12
var vel := Vector2.ZERO
var walked := 0.0            # 걸은 거리
var turned := 0.0            # 고개를 돌린 양
var bob := 0.0
var sway_t := 0.0
var fov_k := 0.0             # 물건을 볼 때 눈을 좁힌다
var glance_at := Vector3.INF
var glance_t := 0.0
var glance_k := 5.0           # 시선이 끌리는 세기
var moving := false
var led := false             # 장면이 초아를 움직인다 (steer)
var frozen := false          # 걷지 못하고 고개만 돌린다
var tilt := 0.0              # 옆으로 기운 고개 (졸 때, 누웠을 때)
var post: ColorRect
var label := {"visible": false, "text": "", "position": Vector2.ZERO, "key": false}   # 가리킨 것의 이름 (그리는 건 phone_ui.gd)
var cam_feed := false        # 문 앞 카메라를 보는 중
var hover := -1

# 이야기와 휴대폰
var story: Story
var ui: PhoneUI
var hotspots := {}

static var at_done := false  # 확인용으로 고른 장면은 한 번만 (처음 화면으로 돌아온 뒤에는 쓰지 않는다)
static var boot := {}        # 처음 화면을 거치지 않고 바로 시작할 것 {slot} (장면을 새로 열 때 넘긴다)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := FileAccess.open("res://assets/lights.json", FileAccess.READ)
	lights_data = JSON.parse_string(f.get_as_text())
	for k in lights_data["views"]:
		var v: Dictionary = lights_data["views"][k]
		views[k] = {"pos": _v3(v["pos"]), "look": _v3(v["look"]), "fov": float(v["fov"])}
	for k in ["empty", "suit", "dark"]:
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
	hall = _load_glb("res://assets/hall.glb", 0.16)
	add_child(hall)
	bus = _load_glb("res://assets/bus.glb")
	bus.position = BUS_OFS
	add_child(bus)
	for mt in mats["BUS_CLOCK"]:
		mt.set_shader_parameter("emission_color", Color.WHITE)      # 불러올 때 검정이 된다
	man = Doorman.new()
	add_child(man)
	man.setup(self)
	closet = Closet.new()
	add_child(closet)
	closet.setup(self)
	_build_places()
	# 도어락 번호판 앞 (복도 쪽)과 처음 화면의 자리
	views["HL"] = {"pos": Vector3(2.65, 1.28, 7.5), "look": Vector3(2.683, 1.253, 7.03), "fov": 22.0}
	views["TT"] = {"pos": Vector3(1.95, 1.12, 1.85), "look": Vector3(2.72, 0.86, 0.62), "fov": 50.0}
	hotspots.merge(HOTSPOTS.duplicate(true))
	hotspots["W"][0][0] = _find(room, "DeskPhone").global_position + Vector3(0, 0.02, 0)
	hotspots["W"][1][0] = (_find(room, "DeskPhone").get_parent() as Node3D).to_global(Vector3(0.02, 0.84, 0.34))
	_hotspots_lock()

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

	story = Story.new()
	sfx = Sfx.new()
	sfx.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sfx)
	_build_ui()
	dread = Dread.new()
	dread.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(dread)
	dread.setup(self)
	tale = Tale.new()
	tale.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(tale)
	tale.setup(self)
	_parse_args()
	if _savedir != "" or _shot_path != "" or _play != "":
		Save.dir = _savedir
	get_viewport().size_changed.connect(_fit_room)
	_fit_room()
	ui.load_settings()
	ui.started.connect(tale.start)
	ui.clock = ui_clock
	ui.title = _force_title or (_shot_path == "" and _at == "" and boot.is_empty() and _proto == "")
	if ui.title:
		state["light"] = "off"
		view = "TT"
	if _place != "":
		place = _place
	apply_state()
	_jump(view)
	if _shot_path != "" and _at == "":
		_take_shot()
	elif _play == "" and _shot_path == "":
		_fit_window()
	if not boot.is_empty():
		var b := boot
		boot = {}
		tale.start.call_deferred(b["slot"])
	elif _at != "":
		at_done = true
		tale.start_at.call_deferred(_at)
		if _shot_path != "":
			get_tree().create_timer(_wait).timeout.connect(_take_shot)
	# 자동 놀이: 장면을 새로 열어도 이어지게 바깥에 둔다
	if _play != "" and not get_tree().root.has_node("Playtest"):
		var pt: Node = load("res://scripts/playtest.gd").new()
		pt.name = "Playtest"
		pt.path = _play
		pt.out_dir = _play_out
		get_tree().root.add_child.call_deferred(pt)
	# 시제품 장면 (proto/, 실행 파일에는 넣지 않는다)
	if _proto != "" and ResourceLoader.exists("res://proto/%s.gd" % _proto):
		var pn: Node3D = load("res://proto/%s.gd" % _proto).new()
		add_child(pn)
		pn.setup(self)

# 창을 화면에 들어가는 가장 큰 정수 배로 (작은 노트북에서 넘치지 않게, 큰 화면에서 작지 않게)
func _fit_window() -> void:
	var w := get_window()
	if w.mode != Window.MODE_WINDOWED or DisplayServer.get_name() == "headless":
		return
	var r := DisplayServer.screen_get_usable_rect(w.current_screen)
	var k := maxi(1, mini(r.size.x / 320, (r.size.y - 40) / 240))   # 40: 창 제목 줄
	w.min_size = Vector2i(640, 480)
	w.size = Vector2i(320, 240) * k
	w.position = r.position + Vector2i((r.size.x - w.size.x) / 2, maxi(32, (r.size.y - w.size.y) / 2))

# 방(3D)은 세로 480줄로 그려서 창 크기에 맞춰 늘린다. 글씨와 휴대폰은 320×240 도트 그대로다.
func _fit_room() -> void:
	var vp := get_viewport()
	var k := maxi(1, mini(get_window().size.x / 320, get_window().size.y / 240))
	vp.scaling_3d_scale = clampf(_room_lines / (240.0 * k), 0.25, 2.0)

func _toggle_full() -> void:
	var w := get_window()
	if w.mode == Window.MODE_FULLSCREEN:
		w.mode = Window.MODE_WINDOWED
		_fit_window()
	else:
		w.mode = Window.MODE_FULLSCREEN

# ---------- 불러오기 ----------
func _load_glb(path: String, hemi_k := 1.0, person := false) -> Node3D:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i)
			var pm := PS1.convert(src, person)
			if pm == null:
				continue
			m.set_surface_override_material(i, pm)
			if hemi_k != 1.0:
				pm.set_shader_parameter("hemi_k", hemi_k)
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

func room_lit() -> bool:
	return state["light"] == "on"

func apply_state() -> void:
	if state["light"] in ["blue", "dawn", "morning"]:
		sky_force = float(SKY.find(state["light"]))
		state["light"] = "off"
	var lit := room_lit()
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
	elif state["light"] == "dim":
		_dim_lights()
	var on_h := _hemi_of(lights_data["states"]["on"].filter(func(d): return d["type"] == "hemi"))
	var off_h := _hemi_of(lights_data["states"]["off"].filter(func(d): return d["type"] == "hemi"))
	# 불을 켜면 흰 벽에 튕긴 빛이 그늘(냉장고와 찬장 옆면)까지 어둑하게 비춘다
	room_hemi = [on_h[0] - off_h[0] + Vector3(0.5, 0.5, 0.52), on_h[1] - off_h[1] + Vector3(0.5, 0.47, 0.42)] if lit else [Vector3.ZERO, Vector3.ZERO]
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
				if tag == "hall":   # 복도 빛은 _build_places의 센서등이 맡는다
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
	_glow("GLOW_LAMP", lit or state["light"] == "dim")
	_screen("SCREEN_PHONE", state["phone"] == "desk" and not lit, null)
	_screen("SCREEN_INTERCOM", false, null)
	var dp := _find(room, "DeskPhone")
	dp.visible = state["phone"] == "desk"
	desk_phone_light.visible = state["phone"] == "desk" and not lit
	desk_phone_light.global_position = dp.global_position + Vector3(0, 0.12, 0)
	for m in mats.get("PHOTO_DOG", []):
		m.set_shader_parameter("albedo_tex", tex["dog_" + state["drawer_side"]])

	# 문, 걸쇠
	_find(room, "DoorPivot").rotation.y = -door_a
	var arm := _find(room, "GuardArm")
	if state["latch"] == "on":
		var stud: Vector3 = (arm.get_parent() as Node3D).to_local((_find(room, "GuardStud") as Node3D).global_position)
		arm.rotation = Vector3(0, atan2(-(stud.z - 0.1), stud.x + 0.47), 0)
	else:
		arm.rotation = Vector3(0, 0, -PI / 2 + 0.12)
	_update_phone_light()
	_update_place()

# 천장등이 나간 방: 싱크대 찬장 밑의 등과 책상 스탠드만 켜져 있다 [확정: '아무도 없네' 장면의 빛]
func _dim_lights() -> void:
	for d in lights_data["states"]["on"]:
		if d["tag"] == "lamp":
			var l := _make_light(d, Vector3.ZERO)
			l.light_energy *= 1.5
			light_root.add_child(l)
	var s := _wide_spot(6.0, 1.3)
	s.position = Vector3(2.99, 1.47, 4.93)
	s.rotation = Vector3(-PI / 2, 0, 0)
	s.rotate_z(0.42)                                 # 방 안쪽으로 조금 퍼진다
	s.light_color = Color.html("#ffe0b4")
	s.light_energy = _e(6.5)
	s.shadow_enabled = true
	s.shadow_bias = 0.03
	light_root.add_child(s)
	var o := OmniLight3D.new()
	o.position = Vector3(2.55, 1.25, 4.93)
	o.light_color = Color.html("#ffe0b4")
	o.light_energy = _e(1.05)
	o.omni_range = 4.6
	o.omni_attenuation = 1.5
	light_root.add_child(o)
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
	light_root.add_child(strip)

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
	if place == "bus":
		RenderingServer.global_shader_parameter_set("hemi_sky", Vector3(0.42, 0.5, 0.8))
		RenderingServer.global_shader_parameter_set("hemi_ground", Vector3(0.24, 0.24, 0.32))
	elif place == "hall":
		# 센서등이 꺼진 복도: 창에서 드는 밤빛으로 벽과 문의 윤곽만 보인다
		RenderingServer.global_shader_parameter_set("hemi_sky", Vector3(0.26, 0.32, 0.50))
		RenderingServer.global_shader_parameter_set("hemi_ground", Vector3(0.17, 0.18, 0.23))
	elif state["light"] == "dim" and view != "C6":
		RenderingServer.global_shader_parameter_set("hemi_sky", Vector3(0.050, 0.060, 0.085))
		RenderingServer.global_shader_parameter_set("hemi_ground", Vector3(0.040, 0.036, 0.034))
	elif view != "C6":
		RenderingServer.global_shader_parameter_set("hemi_sky", (ha[0] as Vector3).lerp(hb[0], k) + room_hemi[0])
		RenderingServer.global_shader_parameter_set("hemi_ground", (ha[1] as Vector3).lerp(hb[1], k) + room_hemi[1])
	# 창밖 거리 모형은 가까운 단계의 것을 보인다
	var si := clampi(int(round(sky)), 0, 3)
	if si != street_i:
		street_i = si
		var time: String = STREET[si]
		for t in streets:
			streets[t].visible = t == time and place == "room"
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

# 그림자를 드리우는 전구: 아래로 넓게 비추는 스포트라이트로 대신한다.
# 호환 렌더러(Godot 4.3)는 omni 그림자와 spot 그림자가 같은 저장 칸을 돌려쓸 때 뒤섞여서, 불을 켜고 끈
# 차례에 따라 천장 등이 엉뚱한 그림자를 썼다. 그래서 이 게임에는 그림자 있는 OmniLight3D를 두지 않는다.
static func _wide_spot(rng: float, decay: float) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.spot_range = rng
	s.spot_attenuation = decay
	s.spot_angle = 80.0
	s.spot_angle_attenuation = 0.6
	s.rotation.x = -PI / 2
	return s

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
		_ when d["shadow"]:
			l = _wide_spot(rng, d.get("decay", 2.0))
		_:
			var o := OmniLight3D.new()
			o.omni_range = rng
			o.omni_attenuation = d.get("decay", 2.0)
			l = o
	l.light_color = Color.html(d["color"])
	l.light_energy = _e(d["energy"])
	l.light_specular = 0.5
	l.shadow_enabled = d["shadow"]
	l.light_cull_mask &= ~2   # 문 밖의 사람
	l.shadow_bias = 0.03
	l.position = pos
	if d.has("target"):
		var t := _v3(d["target"]) + ofs
		var up := Vector3.UP if absf((t - pos).normalized().y) < 0.99 else Vector3.FORWARD
		l.transform = Transform3D(Basis.looking_at(t - pos, up), pos)
	return l

func _update_phone_light() -> void:
	# 불이 다 꺼진 방에서 초아의 손에 든 휴대폰 빛: 카메라 조금 앞, 가슴 높이
	phone_light.visible = place == "room" and not ui.title and state["light"] == "off" and not view.begins_with("C") and view != "V5"
	phone_light.light_energy = _e(lerpf(0.75, 0.45, clampf(sky, 0.0, 1.0)))

# ---------- 이동 ----------
func walking() -> bool:
	return view == "W" and not moving and not led

func _walk_basis() -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, tilt)

# 몸(반지름 BODY)이 벽과 가구에 겹치지 않게 밀어낸다. 비스듬히 부딪히면 미끄러진다
func push_out(p: Vector2) -> Vector2:
	var rc := ground()
	var lo := rc.position + Vector2(BODY, BODY)
	var hi := rc.end - Vector2(BODY, BODY)
	var solid: Array = SOLID if place != "hall" else SOLID_HALL
	if place == "hall" and door_a > 0.9:
		# 열린 문: 문간으로 걸어 들어간다
		if p.y < 7.3 and p.x > 1.9 and p.x < 2.8:
			return Vector2(clampf(p.x, 2.13, 2.57), maxf(p.y, 6.4))
		solid = SOLID_HALL + [[1.84, 1.96, 7.1, 7.92, 0.0, 0.9]]
	for i in 3:
		p = p.clamp(lo, hi)
		for b in solid:
			if b[4] > 1.0:
				continue   # 찬장: 머리 위
			var near := Vector2(clampf(p.x, b[0], b[1]), clampf(p.y, b[2], b[3]))
			var d := p - near
			if d == Vector2.ZERO:
				# 안에 들어와 있으면 가장 가까운 면으로
				var outs := [Vector2(b[0] - BODY, p.y), Vector2(b[1] + BODY, p.y), Vector2(p.x, b[2] - BODY), Vector2(p.x, b[3] + BODY)]
				outs = outs.filter(func(o): return o.x >= lo.x and o.x <= hi.x and o.y >= lo.y and o.y <= hi.y)
				outs.sort_custom(func(u, v): return u.distance_to(p) < v.distance_to(p))
				p = outs[0]
			elif d.length() < BODY:
				p = near + d.normalized() * BODY
	return p

# a에서 b까지 가구나 벽이 가리지 않는가
func clear_sight(a: Vector3, b: Vector3) -> bool:
	if place == "bus":
		return true
	b = b.move_toward(a, 0.04)
	for s in (SOLID if place == "room" else SOLID_HALL):
		var box := AABB(Vector3(s[0], s[4] - (0.2 if s[4] == 0.0 else 0.0), s[2]), Vector3(s[1] - s[0], s[5] - s[4] + (0.2 if s[4] == 0.0 else 0.0), s[3] - s[2]))
		if box.intersects_segment(a, b):
			return false
	return true

func ground() -> Rect2:
	return HALL_RECT if place == "hall" else Rect2(0, 0, 3.3, 7.0)

func _walk(delta: float) -> void:
	sway_t += delta
	if place == "bus":
		# 앉아 있다: 고개만 돌린다. 길이 울퉁불퉁한 만큼 아주 조금 흔들린다
		base_pos = pp + Vector3(0, 0.0022 * sin(bus_t * 11.0) * sin(bus_t * 1.7) * bus_run, 0)
		base_basis = _walk_basis()
		base_fov = WALK_FOV
		return
	var inp := Vector2.ZERO
	if not ui.blocking() and not frozen:
		inp.x = float(_key(KEY_D, KEY_RIGHT)) - float(_key(KEY_A, KEY_LEFT))
		inp.y = float(_key(KEY_S, KEY_DOWN)) - float(_key(KEY_W, KEY_UP))
	vel = vel.lerp(inp.limit_length(1.0).rotated(-yaw) * WALK_SPEED, 1.0 - exp(-delta * 8.0))
	if not frozen:
		_step(delta, true)
	_stand_cam()

# vel만큼 옮긴다. 발소리와 몸의 흔들림도 여기서 맞춘다
func _step(delta: float, push: bool) -> void:
	if vel.length() > 0.01:
		var from := Vector2(pp.x, pp.z)
		var to := from
		# 한 번에 멀리 가면 얇은 물건을 뚫으니 나눠서 간다
		var n := ceili(vel.length() * delta / 0.05)
		for i in n:
			to = to + vel * delta / n
			if push:
				to = push_out(to)
		pp.x = to.x
		pp.z = to.y
		var d := from.distance_to(to)
		walked += d
		bob += d / 0.60
		if int(walked / 0.56) != int((walked - d) / 0.56):
			# 초아의 발소리: 방에서는 양말, 복도와 현관에서는 신발
			if place == "room" and pp.z < 6.13:
				sfx.play("n_sock%d" % (int(walked / 0.56) % 4), -17.0, randf_range(0.94, 1.05))
			else:
				sfx.play("step%d" % (int(walked / 0.56) % 3), -26.0, randf_range(0.82, 0.9))
	pp.y = lerpf(pp.y, EYE - (STEP_DOWN if pp.z > 6.13 else 0.0), 1.0 - exp(-delta * 9.0))

# 서 있는 눈: 숨 쉬는 만큼, 걷는 만큼 흔들린다
func _stand_cam() -> void:
	var b := _walk_basis()
	var k := clampf(vel.length() / 0.9, 0.0, 1.0)
	base_pos = pp + b * Vector3(sin(sway_t * 0.9) * 0.0035, sin(sway_t * 1.7) * 0.003 + sin(bob * TAU) * 0.010 * k, 0)
	base_basis = b * Basis(Vector3.BACK, sin(bob * PI) * 0.004 * vel.length())
	base_fov = WALK_FOV

# ---------- 장면이 초아를 움직일 때 ----------
# 고개는 볼 곳으로 부드럽게 돌고, 몸은 가려는 곳으로 천천히 걷는다 (chapter.gd의 lead, look, go)
var led_look := Vector3(2.0, 1.2, 3.0)
var led_sec := 0.34
var _lvy := 0.0
var _lvp := 0.0

func _steer(delta: float) -> void:
	sway_t += delta
	var d := led_look - pp
	var wy := atan2(-d.x, -d.z)
	var wp := atan2(d.y, Vector2(d.x, d.z).length())
	var o := 2.0 / led_sec
	var n := 4
	for i in n:
		var h := delta / n
		_lvy += (o * o * wrapf(wy - yaw, -PI, PI) - 1.78 * o * _lvy) * h
		_lvy = clampf(_lvy, -3.4, 3.4)
		yaw += _lvy * h
		_lvp += (o * o * (wp - pitch) - 1.9 * o * _lvp) * h
		pitch += _lvp * h
	yaw = wrapf(yaw, -PI, PI)
	if place != "bus":
		_step(delta, true)
	_stand_cam()

func lead(on: bool) -> void:
	led = on
	_lvy = 0.0
	_lvp = 0.0
	vel = Vector2.ZERO
	if on:
		led_look = pp - _walk_basis().z * 2.0
		if view != "W":
			_jump("W")

# 물건을 잠깐 눈여겨본다: 고개가 그쪽으로 가고 시야가 조금 좁아진다
func glance(p: Vector3, sec := 1.7, pull := 5.0) -> void:
	glance_at = p
	glance_t = sec
	glance_k = pull

# 이미 그 언저리를 보고 있을 때만 시선이 천천히 끌린다. 마우스를 움직이면 이길 수 있다
func drift(p: Vector3, sec: float) -> void:
	if (p - pp).length() < 2.4 and facing(p, 75.0):
		glance(p, sec, 2.0)

# 폰을 내리고 그쪽을 보고 있나 (좌우로 deg도 안)
func facing(p: Vector3, deg: float) -> bool:
	var d := p - pp
	return ui.up == "" and walking() and absf(angle_difference(yaw, atan2(-d.x, -d.z))) < deg_to_rad(deg)

func _glance(delta: float) -> void:
	glance_t = maxf(0.0, glance_t - delta)
	fov_k = move_toward(fov_k, 1.0 if glance_t > 0.0 else 0.0, delta / 0.55)
	if glance_t > 0.0 and glance_at != Vector3.INF and walking() and not frozen:
		var d := glance_at - pp
		var k := 1.0 - exp(-delta * glance_k)
		yaw = lerp_angle(yaw, atan2(-d.x, -d.z), k)
		pitch = lerpf(pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)

func _key(a: Key, b: Key) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) or Input.is_key_pressed(a)

# 마우스: 걷는 동안에는 시선, 그 밖에는 커서
func _update_mouse() -> void:
	if _shot_path != "" or _proto != "":
		return
	var want := Input.MOUSE_MODE_CAPTURED if (view == "W" and not ui.blocking()) or (ui.black > 0.5 and not ui.pause and not ui.title) else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want

func _notification(what: int) -> void:
	# 다른 창으로 가면 멈춘다 (마우스를 놓아 주고 이야기도 세운다)
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and ui and tale and tale.running and _play == "" and _shot_path == "" and not ui.title:
		ui.pause = true

func _view_xform(k: String) -> Array:
	if k == "W":
		return [pp, _walk_basis(), WALK_FOV]
	var v: Dictionary = views[k]
	var pos: Vector3 = v["pos"]
	var lk: Vector3 = v["look"]
	if k == "C6":
		pos += DRAWER_OFS
		lk += DRAWER_OFS
	if k == "TT":
		# 시작 화면: 아주 천천히 다가갔다 물러난다
		pos = pos.lerp(lk, 0.05 + 0.05 * sin(title_t * 0.12))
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
	if k.begins_with("!"):
		tale.act(k.substr(1))
		return
	if moving or k == view or not (k == "W" or views.has(k)):
		return
	moving = true
	hover = -1
	label.visible = false
	glance_t = 0.0
	var from := view
	var x := _view_xform(k)
	var teleport := "C6" in [k, from] or "V6" in [k, from] and not "C8" in [k, from]
	var tw := tale.create_tween()
	if teleport:
		# 다른 장면으로 건너뛸 때는 검게 끊는다
		tw.tween_method(_set_fade, 0.0, 1.0, 0.25)
		tw.tween_callback(func(): _jump(k))
		tw.tween_method(_set_fade, 1.0, 0.0, 0.25)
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
	if "HL" in [k, from]:
		_update_place()
	tw.tween_callback(func():
		moving = false
		tale.saw(view)
	)

func _after_move() -> void:
	_update_phone_light()
	# 서랍 클로즈업에서는 서랍 장면의 은은한 반구광으로
	if view == "C6":
		_set_hemi(lights_data["drawer"].filter(func(d): return d["type"] == "hemi"))
	else:
		_apply_sky()

func _apply_cam() -> void:
	cam.transform = Transform3D(base_basis, base_pos)
	if cam_feed:
		cam.fov = 84.0
		cam.transform = Transform3D(Basis.looking_at((DOOR_LOOK - DOOR_CAM).normalized()), DOOR_CAM)
		return
	if jar > 0.0 and view == "W":
		cam.transform.basis = cam.transform.basis * Basis(Vector3.RIGHT, sin(Time.get_ticks_msec() * 0.11) * jar * 0.0022)
	cam.fov = base_fov
	if view == "W":
		cam.fov -= 3.5 * dread.fear + 17.0 * smoothstep(0.0, 1.0, fov_k)   # 겁이 나면 시야가 좁아진다
	if phone_light.visible:
		var fwd := -base_basis.z
		fwd.y = 0
		phone_light.global_position = base_pos + fwd.normalized() * 0.25 + Vector3(0, -0.3, 0)

# ---------- 화면 ----------
# 초아의 귀: 물건을 가까이 보거나 문 카메라를 봐도 몸은 서 있던 자리에 있다
func _ear() -> void:
	var b := _walk_basis() if view in ["W", "C6"] or cam_feed else cam.global_basis
	var p := pp if view in ["W", "C6"] or cam_feed else cam.global_position
	sfx.ear.global_transform = Transform3D(b.orthonormalized(), p)

# IBM Plex Sans KR: 창 픽셀에 맞는 크기로 떠서 1:1로 얹는다 (phone_ui.gd의 tx)
static func smooth_font(weight: String) -> FontFile:
	var f := load("res://fonts/IBMPlexSansKR-%s.ttf" % weight) as FontFile
	f.generate_mipmaps = false
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
	return f

# 다른 자리로 건너뛸 때의 어둠 (방만)
func _set_fade(f: float) -> void:
	post.material.set_shader_parameter("fade", f)

func _build_ui() -> void:
	var font_main := smooth_font("Medium")
	var font_small := smooth_font("Regular")
	var font_bold := smooth_font("SemiBold")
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
	# ui는 post 다음에 그린다: 방만 색 줄이기, 디더링을 거치고 글씨는 깨끗하게 남는다
	ui = PhoneUI.new()
	ui.setup(story, font_small, font_main, font_bold)
	ui.label = label
	cl.add_child(ui)

func _process(delta: float) -> void:
	if get_tree().paused != ui.pause:
		get_tree().paused = ui.pause
	if ui.pause:
		delta = 0.0
	var vp := get_viewport()
	_places(delta)
	if sky_force < 0.0:
		var s := sky_at(story.t)
		if absf(s - sky) > 0.0004:
			sky = s
			_apply_sky()
	sfx.sky = sky
	sfx.place = "title" if ui.title else place
	sfx.road_k = bus_run
	sfx.hush = ui.black > 0.9 and not ui.title
	ui.code_in = tale.code if place == "hall" and view == "HL" else null
	_ear()
	_update_mouse()
	if walking():
		_walk(delta)
	elif led and view == "W" and not moving:
		_steer(delta)
	_glance(delta)
	var free := not ui.blocking() and not moving and not led and not cam_feed and tale.free
	ui.back_hint = (free and view != "W") or cam_feed
	ui.dot = free and view == "W" and not frozen
	_door_cam()
	post.material.set_shader_parameter("blur", ui.blur())
	_apply_cam()
	if not free or frozen:
		label.visible = false
		hover = -1
	elif view == "W":
		_update_hover(MID)
	elif _shot_path == "":
		_update_hover(vp.get_mouse_position())
	if ui.blocking():
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if ui.over_button(vp.get_mouse_position()) else Input.CURSOR_ARROW)
	_find_marks(free and not frozen)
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

const MID := Vector2(160, 120)

func _hs_pos(h: Array) -> Vector3:
	return h[0] + (DRAWER_OFS if view == "C6" else (BUS_OFS if place == "bus" else Vector3.ZERO))

# 지금 누를 수 있는 자리들. 무엇이 되고 안 되는지는 장의 코드가 정한다
func spots() -> Array:
	if place == "hall" and door_a > 0.0:
		return []
	var hs: Array = hotspots.get({"hall": "WH", "bus": "WB"}.get(place, "W") if view == "W" else view, [])
	return hs.filter(func(h): return tale.can(h[2]))

# 지금 이 자리를 누를 수 있는가: 0 안 보임 · 1 멀리 보임 · 2 손이 닿음
func _hs_reach(h: Array) -> int:
	var p := _hs_pos(h)
	if cam.is_position_behind(p):
		return 0
	if view != "W" or place == "bus":
		return 2
	var d := pp.distance_to(p)
	if d > FAR_MARK or not clear_sight(pp, p):
		return 0
	return 2 if d < REACH else 1

func _update_hover(m: Vector2) -> void:
	hover = -1
	var hs := spots()
	var best := 1e9
	for i in hs.size():
		if _hs_reach(hs[i]) < 2:
			continue
		var p := _hs_pos(hs[i])
		var sp := cam.unproject_position(p)
		var edge := cam.unproject_position(p + cam.global_transform.basis.x * float(hs[i][1]))
		# 걸을 때는 가운데 점 가까이만 와도 집힌다
		var r := maxf(sp.distance_to(edge), 16.0 if view == "W" else 8.0)
		var dd := sp.distance_to(m)
		if dd < r and dd < best:
			best = dd
			hover = i
	var hn: String = ui.hud_name(m) if view != "W" else ""
	if hn != "":
		hover = -1
	if hover >= 0 or hn != "":
		label.text = hn if hn != "" else _hs_label(hs[hover])
		label.key = view == "W" and hn == ""
		var lw: float = ui.tw(label.text) * 0.68 + (10.0 if label.key else 0.0)
		label.position = m + Vector2(6, -14)
		if hn == "":
			# 표시 바로 아래 가운데에
			label.position = (MID if view == "W" else cam.unproject_position(_hs_pos(hs[hover]))) + Vector2(-lw / 2, 10)
		label.position = (label.position as Vector2).clamp(Vector2(8, 4), Vector2(312 - lw, 206))
		if view == "C6" and hn == "":
			label.position = Vector2(132, 171)   # 사진 뒷면의 글씨를 가리지 않게 사진 아래에
		label.visible = true
	else:
		label.visible = false
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover >= 0 or m.y > 220 or ui.over_button(m) else Input.CURSOR_ARROW)

func _hs_label(h: Array) -> String:
	match h[2]:
		"!latch": return "걸쇠 풀기" if state["latch"] == "on" else "걸쇠 걸기"
		"!bed": return "눕기" if tale.ch and tale.ch.get("nap_ok") and story.flags.has("sleepy") else "침대"
		"!flip": return "뒤집기" if state["drawer_side"] == "front" else "다시 뒤집기"
	return h[3]

# 볼 곳 표시. 할 일이 있는 자리는 노란 고리, 둘러볼 만한 곳은 가까이 갔을 때 작은 흰 점.
# 글과 겹치는 것은 phone_ui가 걸러 낸다
func _find_marks(free: bool) -> void:
	ui.marks = []
	ui.arrow = 0.0
	if not free or view == "HL":
		return
	var goals: Array = ui.task.get("goal", [])
	var hs := spots()
	var shown := false
	var lost := -1
	for i in hs.size():
		var k: String = hs[i][2]
		var rch := _hs_reach(hs[i])
		var goal := k in goals
		if goal and rch == 0:
			lost = i
		if rch == 0 or (rch == 1 and not goal) or (not goal and not tale.fresh(k)):
			continue
		var at := cam.unproject_position(_hs_pos(hs[i]))
		if not Rect2(6, 6, 308, 228).has_point(at):
			if goal:
				lost = i
			continue
		if view == "C6":
			at = Vector2(124, 178)
		shown = shown or goal
		ui.marks.append({"at": at, "far": rch == 1, "on": i == hover, "goal": goal})
	# 볼 곳이 등 뒤에 있으면 고개를 돌릴 쪽에 화살표. 할 일을 받고 한참 못 찾을 때만 뜬다
	if shown or lost < 0 or view != "W" or ui.clock - float(ui.task.get("at", 0.0)) < 14.0:
		return
	var q := cam.global_transform.affine_inverse() * _hs_pos(hs[lost])
	var at := cam.unproject_position(_hs_pos(hs[lost]))
	if q.z < -0.1 and Rect2(12, 12, 296, 210).has_point(at):
		ui.marks.append({"at": at, "far": true, "on": false, "goal": true})
	else:
		ui.arrow = 1.0 if q.x > 0.0 else -1.0

# ---------- 문 앞 카메라 ----------
# 인터폰 앞에 서면 화면이 켜지고, 초인종 자리의 카메라가 내다보는 복도가 보인다
const DOOR_CAM := Vector3(1.75, 1.42, 7.14)
const DOOR_LOOK := Vector3(2.75, 1.32, 8.4)

func _door_cam() -> void:
	var on: bool = view == "C3" and not moving and place == "room" and not ui.title and _shot_path == "" or cam_shot
	if on == cam_feed:
		return
	cam_feed = on
	ui.feed = on
	ui.feed_at = ui.clock
	sfx.play("click", -20.0, 1.3, "bell")
	_update_place()
	_jump(view)
	post.material.set_shader_parameter("cctv", 1.0 if on else 0.0)

# ---------- 입력 ----------
func _unhandled_input(ev: InputEvent) -> void:
	var mp := get_viewport().get_mouse_position()
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_F11 or (ev.keycode == KEY_ENTER and ev.alt_pressed)):
		_toggle_full()
		return
	if _proto != "":
		return
	var foot := view == "W" and not ui.blocking()   # 걷는 중: 커서가 없다
	if foot and ev is InputEventMouseMotion:
		if not moving and not led and glance_t <= 0.0:
			var d: Vector2 = ev.screen_relative * 0.0022 * ui.sens * (0.35 if frozen else 1.0)
			yaw = wrapf(yaw - d.x, -PI, PI)
			pitch = clampf(pitch - d.y, -1.3, 1.2)
			if place == "bus":
				yaw = clampf(yaw, -2.0, 1.4)
				pitch = clampf(pitch, -0.8, 0.6)
			turned += d.length()
		return
	var esc: bool = ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE
	if ui.pause or ui.title:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			ui.click(mp)
		elif esc or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT):
			ui.back()
		return
	if esc and (foot or ui.black > 0.5):
		ui.pause = true
		return
	if tale.input(ev):
		return
	# 휴대폰과 화면 위 버튼이 먼저 받는다
	if ev is InputEventMouseButton and ev.pressed and not foot:
		if ev.button_index == MOUSE_BUTTON_LEFT and ui.click(mp):
			return
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and ui.wheel(-1.0 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0):
			return
		if ev.button_index == MOUSE_BUTTON_RIGHT and ui.blocking():
			ui.back()
			return
	if ev is InputEventKey and ev.pressed and not ev.echo and ui.black < 0.5 and not led:
		if esc and ui.blocking():
			ui.back()
			return
		if ev.keycode in [KEY_TAB, KEY_Q]:
			var ph := "unni" if ev.keycode == KEY_TAB and ui.have_unni else "choa"
			if ui.up == ph:
				ui.down()
			else:
				ui.open(ph)
			return
	if ui.blocking() or moving or led or frozen or not tale.free:
		return
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if cam_feed:
				if mp.y > 214:
					go_back()
			elif hover >= 0:
				go(spots()[hover][2])
			elif not foot and mp.y > 220:
				go_back()
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			go_back()
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if view == "HL" and ev.unicode >= 48 and ev.unicode <= 57:
			tale.act("k:" + String.chr(ev.unicode))
		elif ev.keycode == KEY_E and hover >= 0:
			go(spots()[hover][2])
		elif esc:
			go_back()

# 멈춘 화면에서 한 걸음 뒤로: 걷던 자리로 (포스트잇은 욕실로)
func go_back() -> void:
	if view != "W":
		go("V6" if view == "C8" else "W")

# ---------- 장소 ----------
func _hotspots_lock() -> void:
	# 도어락 번호판의 숫자 열둘 (art/scene/props.js의 lockKeys와 같은 자리)
	var ks := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]
	hotspots["HL"] = []
	for i in 12:
		hotspots["HL"].append([Vector3(2.735 + (i % 3 - 1) * 0.0207, 1.26 + (1.5 - i / 3) * 0.03, 7.038), 0.0095, "!k:" + ks[i], ks[i]])

func _build_places() -> void:
	hall_root = Node3D.new()
	add_child(hall_root)
	var lamp := func(pos: Vector3, col: String, e: float, rng: float, shadow: bool) -> Light3D:
		var l: Light3D
		if shadow:
			l = _wide_spot(rng, 1.6)
			l.shadow_enabled = true
			l.shadow_bias = 0.06
			l.shadow_normal_bias = 1.5
		else:
			var o := OmniLight3D.new()
			o.omni_range = rng
			o.omni_attenuation = 1.6
			l = o
		l.light_color = Color.html(col)
		l.light_energy = _e(e)
		l.position = pos
		return l
	for x in SENS_X:
		var o: Light3D = lamp.call(Vector3(x, 2.3, 7.95), "#ffe6c0", 7.0, 6.0, true)
		hall_root.add_child(o)
		o.add_child(lamp.call(Vector3(0, 0, 0.35), "#ffe6c0", 1.1, 3.0, false))   # 천장에 되비친 빛
		sens.append([o, 0.0])
	hall_root.add_child(lamp.call(Vector3(-1.85, 1.23, 8.5), "#ff3020", 0.55, 2.2, false))   # 소화전 불
	hall_root.add_child(lamp.call(Vector3(5.0, 1.5, 7.95), "#ffb880", 0.6, 4.0, false))        # 끝 창
	# 402호 문 밑으로 새는 불빛 (빛나는 틈은 dread.gd가 그린다)
	hall_root.add_child(lamp.call(Vector3(2.35, -0.05, 7.22), "#ffd8a0", 0.8, 1.9, false))
	# 버스: 짐칸 밑 푸른 띠등과 스쳐 가는 가로등
	bus.add_child(lamp.call(Vector3(0.0, 1.5, -2.2), "#6a88e0", 1.6, 5.0, false))
	bus_reading = lamp.call(Vector3(-1.0, 1.5, -1.5), "#ffd8a0", 2.2, 2.6, false)
	bus.add_child(bus_reading)
	bus.add_child(lamp.call(Vector3(0.7, 1.6, -3.2), "#8aa4f0", 1.4, 3.0, false))
	bus.add_child(lamp.call(Vector3(0.4, 1.6, -4.6), "#ff5030", 0.35, 1.8, false))
	bus_lamp = lamp.call(Vector3(3.4, 3.4, 0.0), "#ffc070", 26.0, 10.0, true)
	bus_lamp.basis = Basis.looking_at(Vector3(-3.0, -2.6, 0))
	bus.add_child(bus_lamp)

func enter(p: String) -> void:
	place = p
	view = "W"
	vel = Vector2.ZERO
	walked = 0.0
	turned = 0.0
	tilt = 0.0
	door_a = 0.0
	led = false
	frozen = false
	match p:
		"bus":
			pp = BUS_OFS + Vector3(0.84, 1.38, 0.04)       # 앞자리 머리받이 너머로 승객이 보이는 높이
			yaw = -0.12
			pitch = -0.06
		"hall":
			pp = Vector3(-3.7, EYE - STEP_DOWN, 8.0)
			yaw = -PI / 2
			pitch = -0.06
		_:
			pp = Vector3(2.3, EYE - STEP_DOWN, 6.42)
			yaw = 0.05
			pitch = -0.05
	# 복도에 서 있을 때는 복도도 밤빛을 다 받는다 (방에서 내다볼 때는 방의 빛이 새지 않게 조금만)
	for mi: MeshInstance3D in hall.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mt := mi.get_surface_override_material(i) as ShaderMaterial
			if mt:
				mt.set_shader_parameter("hemi_k", 1.0 if p == "hall" else 0.16)
	apply_state()
	_jump("W")

# 버스 앞의 빨간 시계. 휴대폰과 같은 시각을 그린다
const GLYPH := {"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [7, 1, 7, 4, 7], "3": [7, 1, 7, 1, 7], "4": [5, 5, 7, 1, 1], "5": [7, 4, 7, 1, 7], "6": [7, 4, 7, 5, 7], "7": [7, 1, 1, 1, 1], "8": [7, 5, 7, 5, 7], "9": [7, 5, 7, 1, 7], ":": [0, 1, 0, 1, 0]}
var _bus_hm := ""

static func _clock_tex(hm: String) -> ImageTexture:
	var im := Image.create(96, 24, false, Image.FORMAT_RGB8)
	im.fill(Color("#080204"))
	var x := 11
	for ch in hm:
		if ch == ":":
			x -= 8
		for j in 5:
			for i in 3:
				if int(GLYPH[ch][j]) & (4 >> i):
					im.fill_rect(Rect2i(x + i * 4, 2 + j * 4, 4, 4), Color("#ff3a20"))
		x += 16
	im.flip_y()          # 모델의 그림 좌표는 아래가 0이다
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

# 장소마다 보이는 것
func _update_place() -> void:
	var open: bool = door_a > 0.0 or cam_feed
	room.visible = place != "bus"
	closet.visible = place != "bus"
	hall.visible = place == "hall" or (place == "room" and open)
	hall_root.visible = hall.visible
	# 문 앞 카메라: 문 앞 센서등만 켜고 끈다 (dread.gd)
	if place == "room":
		for l in hall_root.get_children():
			if l is Light3D:
				l.visible = open and l == sens[2][0]
	elif place == "hall":
		for l in hall_root.get_children():
			if l is Light3D:
				l.visible = true
	bus.visible = place == "bus"
	light_root.visible = place == "room" or door_a > 0.0
	for t in streets:
		streets[t].visible = t == STREET[clampi(street_i, 0, 3)] and place == "room"
	_screen("SCREEN_LOCK", place == "hall" and view == "HL", null)
	if place != "room":
		desk_phone_light.visible = false

# 현관문: 각도 a까지 sec초 동안
func swing_door(a: float, sec: float) -> void:
	var from := door_a
	if a > 0.0 and from <= 0.0:
		door_a = 0.001
		_update_place()
	var tw := tale.create_tween()
	tw.tween_method(func(x):
		door_a = x
		_find(room, "DoorPivot").rotation.y = -x, from, a, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_update_place)

func _places(delta: float) -> void:
	if ui.title:
		title_t += delta
		var x := _view_xform("TT")
		base_pos = x[0]
		base_basis = x[1]
		# 책상 위 언니 휴대폰이 이따금 켜진다
		var glow := ui.title_glow()
		if glow > 0.0 and not _title_lit:
			sfx.play("buzz2", -16.0)
		_title_lit = glow > 0.0
		for mt in mats.get("SCREEN_PHONE", []):
			mt.set_shader_parameter("emission_energy", 1.1 * glow)
		desk_phone_light.visible = glow > 0.01
		desk_phone_light.light_energy = _e(0.35 * glow)
		return
	if place == "bus":
		bus_t += delta * bus_run
		if story.now() != _bus_hm:
			_bus_hm = story.now()
			for mt in mats["BUS_CLOCK"]:
				mt.set_shader_parameter("emission_tex", _clock_tex(_bus_hm))
		var z := fmod(bus_t * 7.0, 24.0)
		(_find(bus, "Road") as Node3D).position.z = z
		(_find(bus, "Far") as Node3D).position.z = fmod(bus_t * 3.0, 40.0)
		bus_lamp.position.z = z - 24.0 if z > 12.0 else z
	elif place == "hall":
		# 센서등: 움직이면 켜지고, 가만히 있으면 하나씩 꺼진다
		for i in 3:
			if absf(pp.x - SENS_X[i]) < 1.7 and (vel.length() > 0.3 or (i == 0 and turned < 0.02)):
				if sens[i][1] <= 0.0:
					sfx.play("click", -24.0, 1.2, Vector3(SENS_X[i], 2.3, 7.95))
				sens[i][1] = 7.0
			sens[i][1] = maxf(0.0, sens[i][1] - delta)
			var l: Light3D = sens[i][0]
			l.visible = sens[i][1] > 0.0 or i in sens_force
			_glow("GLOW_SENS%d" % i, l.visible)

# ---------- 확인용: godot -- --view=C7 --light=dim --shot=out.png ----------
var _shot_path := ""
var sens_force: Array = []             # 센서등을 켜 둔다
var ui_clock := 0.0
var cam_shot := false
var _proto := ""
var _place := ""                     # room | hall | bus
var _room_lines := 480
var _force_title := false            # 찍을 때도 처음 화면을 보인다
var _at := ""                        # 이 장면부터 시작한다 (ch6.unni)
var _wait := 1.0                     # 시작하고 이만큼 뒤에 찍는다
var _play := ""                      # 자동 놀이 대본 (playtest.gd)
var _play_out := ""
var _savedir := ""                   # 저장을 이 폴더에 한다 (없으면 찍기와 자동 놀이에서는 저장하지 않는다)

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--") or not a.contains("="):
			continue
		var kv := a.substr(2).split("=", true, 1)
		match kv[0]:
			"view": view = kv[1]
			"proto": _proto = kv[1]
			"place": _place = kv[1]
			"at": _at = kv[1] if not at_done else ""
			"wait": _wait = float(kv[1])
			"feed": cam_shot = true
			"sens":
				for i in 3:
					if kv[1].contains(str(i)):
						sens_force.append(i)
			"bust": bus_t = float(kv[1])
			"tt": ui_clock = float(kv[1])
			"dooropen": door_a = float(kv[1])
			"pose":
				# 걷는 화면을 찍을 자리: x,z,좌우(도),위아래(도)
				var q := kv[1].split(",")
				pp = Vector3(float(q[0]), EYE - (STEP_DOWN if float(q[1]) > 6.13 else 0.0), float(q[1]))
				if _place == "bus":
					pp = BUS_OFS + Vector3(float(q[0]), 1.38, float(q[1]))
				yaw = deg_to_rad(float(q[2]))
				pitch = deg_to_rad(float(q[3]))
			"shot": _shot_path = kv[1]
			"title": _force_title = true
			"savedir": _savedir = kv[1]
			"sfxdump": sfx.dump(kv[1])
			"rl": _room_lines = int(kv[1])
			"play": _play = kv[1]
			"playout": _play_out = kv[1]
			"t": story.t = Story.sec(kv[1])
			_:
				if state.has(kv[0]):
					state[kv[0]] = kv[1]

func _take_shot() -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_path)
	get_tree().quit()
