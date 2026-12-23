# 「1」 방 장면: WASD와 마우스로 방 안을 걸어다닌다. 물건을 누르면 다가가서 멈춘 화면으로 자세히 본다.
# 방, 거리, 빛은 art/export.mjs가 만든 assets/를 그대로 쓴다.
extends Node3D

# ---------- 상태 ----------
# light: on | off (방의 스위치). 창밖 하늘은 게임 시계를 따라 이어서 바뀐다(sky_at).
# 확인용으로 light=blue|dawn|morning을 주면 불을 끄고 하늘을 그 단계에 고정한다.
var state := {
	"light": "on", "latch": "off", "door": "closed", "car": "none", "police": "off",
	"intercom": "0", "closet": "closed", "phone": "desk", "drawer_side": "front", "at": "W",
}

const DRAWER_OFS := Vector3(100, 0, 0)   # 서랍 클로즈업은 따로 지은 작은 장면이라 멀리 둔다
const MOVE_TIME := 0.6

# ---------- 걷기 ----------
# view가 "W"면 걸어다니는 중이고, 나머지(C1~C9, V5, V6, V7G)는 다가가서 멈춘 화면이다.
const EYE := 1.5                          # 눈높이 (m)
const STEP_DOWN := 0.12                   # 현관 타일은 방바닥보다 한 단 낮다
const BODY := 0.2                         # 몸 반지름
const WALK_SPEED := 1.7
const WALK_FOV := 62.0
const REACH := 2.1                        # 이 안에 있어야 누를 수 있다
const FAR_MARK := 5.5                     # 아직 안 본 곳은 이만큼 멀어도 '1'이 보인다
# 부딪히고 시야를 가리는 것: [x0, x1, z0, z1, 아래, 위] (m, art/scene/room.js의 배치와 같다)
const SOLID := [
	[0.0, 1.4, 4.35, 7.0, 0.0, 2.4],      # 욕실
	[0.0, 1.12, 0.0, 2.08, 0.0, 0.5],     # 침대
	[0.0, 0.62, 2.35, 3.75, 0.0, 2.3],    # 옷장
	[1.4, 2.2, 2.4, 2.92, 0.0, 0.3],      # 좌식 테이블
	[1.0, 1.26, 3.03, 3.27, 0.0, 0.3],    # 가방
	[2.7, 3.3, 0.3, 1.55, 0.0, 0.73],     # 책상
	[2.22, 2.68, 0.76, 1.2, 0.0, 0.5],    # 의자
	[2.96, 3.2, 1.63, 1.87, 0.0, 0.3],    # 휴지통
	[2.7, 3.3, 4.4, 5.5, 0.0, 0.88],      # 싱크대
	[2.95, 3.3, 4.4, 5.5, 1.5, 2.3],      # 싱크대 위 찬장
	[2.7, 3.3, 5.5, 6.0, 0.0, 1.28],      # 냉장고
	[2.96, 3.3, 6.14, 7.0, 0.0, 2.1],     # 신발장
]
# 클릭 자리: [세계 좌표, 반지름(m), 갈 곳, 이름]
const HOTSPOTS := {
	"W": [
		[Vector3(3.0, 0.8, 0.95), 0.2, "C9", "책상 위"],
		[Vector3(3.27, 1.38, 1.22), 0.16, "C7", "달력"],
		[Vector3(2.68, 0.6, 0.5), 0.12, "C6", "서랍"],
		[Vector3(1.65, 1.45, 0.02), 0.4, "V5", "창"],
		[Vector3(0.66, 1.2, 3.05), 0.35, "V7G", "옷장에 숨기"],
		[Vector3(2.97, 0.95, 4.93), 0.1, "C4", "컵라면"],
		[Vector3(2.67, 1.07, 5.82), 0.1, "C5", "냉장고 사진"],
		[Vector3(1.43, 1.1, 5.45), 0.3, "V6", "욕실"],
		[Vector3(2.35, -0.04, 6.55), 0.22, "C1", "신발"],
		[Vector3(2.75, 1.32, 6.93), 0.1, "C2", "도어락"],
		[Vector3(1.42, 1.5, 6.45), 0.12, "C3", "인터폰"],
		[Vector3(2.3, 1.05, 6.95), 0.3, "!door", "문"],
		[Vector3(2.82, 1.72, 6.9), 0.07, "!latch", "걸쇠"],
		[Vector3(1.41, 1.2, 6.86), 0.06, "!light", "불 스위치"],
	],
	# 프롤로그: 4층 복도와 버스 (좌표는 art/scene/hall.js, bus.js)
	"WH": [
		[Vector3(2.735, 1.25, 7.04), 0.1, "HL", "도어락"],
		[Vector3(1.62, 1.32, 7.12), 0.08, "!bell", "초인종"],
		[Vector3(-1.2, 1.45, 7.12), 0.3, "!s:H401", "401호"],
		[Vector3(-3.9, 0.3, 8.85), 0.35, "!s:HST", "계단"],
		[Vector3(5.28, 1.45, 7.95), 0.35, "!s:HW", "창"],
	],
	"WB": [
		[Vector3(1.24, 1.16, -0.42), 0.22, "!s:B1", "창밖"],
	],
	"C6": [
		[Vector3(0, 0, 0), 0.07, "!flip", "사진 뒤집기"],
	],
	"V6": [
		[Vector3(0.02, 1.7, 5.61), 0.06, "C8", "포스트잇"],
	],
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
var hall: Node3D
var bus: Node3D
var dogyeom: Node3D          # 문 앞의 윤도겸
var yeom: Node3D             # 문 앞의 염기준 형사
var juwon: Node3D            # 문 앞의 석주원
var hall_root: Node3D        # 복도의 빛
var sens: Array = []         # [등, 켜져 있을 남은 시간]
var bus_lamp: Light3D
var bus_t := 0.0
var door_a := 0.0            # 현관문이 열린 각도 (복도 쪽으로)
var pro: Prologue
var dread: Dread            # 문밖의 기척 (문 밑 빛, 그림자, 센서등, 정전)
var power_out := false       # 이 집만 전기가 나갔다 (dread.gd)
var jar := 0.0               # 철문을 맞는 울림에 화면이 떨리는 정도
var door_to := 0.0           # 현관문이 가려는 각도와 지금 각도, 빠르기
var door_now := 0.0
var door_v := 0.0
var title_t := 0.0
var _title_lit := false
var _cine_p := -1
var views := {}
var lights_data := {}
var view := "W"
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
var look := Vector2.ZERO     # 확인용 (--look): 멈춘 화면을 이만큼 돌려 찍는다
var pp := Vector3(2.2, EYE - STEP_DOWN, 6.4)   # 서 있는 자리 (눈 위치)
var yaw := 0.08              # 0 = 창 쪽(-z)
var pitch := -0.12
var vel := Vector2.ZERO
var walked := 0.0            # 걸은 거리 (처음 조작 안내를 언제 거둘지)
var turned := 0.0
var moving := false
var post: ColorRect
var label := {"visible": false, "text": "", "position": Vector2.ZERO, "key": false}   # 가리킨 것의 이름 (그리는 건 phone_ui.gd)
var cam_feed := false          # 문 앞 카메라를 보는 중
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
	for k in ["empty", "tall", "suit", "police", "det", "dark"]:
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
	dogyeom = _load_glb("res://assets/dogyeom.glb", 0.16, true)
	dg_eyes = _set_person(dogyeom, "DG_")
	yeom = _load_glb("res://assets/yeom.glb", 0.16, true)
	yg_eyes = _set_person(yeom, "YG_")
	for m in mats["YG_FACE"]:
		m.set_shader_parameter("roughness", 0.72)
	add_child(yeom)
	juwon = _load_glb("res://assets/juwon.glb", 0.16, true)
	mj_eyes = _set_person(juwon, "MJ_")
	for m in mats["MJ_FACE"]:
		m.set_shader_parameter("roughness", 0.72)
	add_child(juwon)
	# 문 카메라에 달린 작은 등: 신분증을 든 형사의 얼굴을 비춘다
	cam_light = _wide_spot(2.4, 1.0)
	cam_light.position = DOOR_CAM
	cam_light.basis = Basis.looking_at(DG_AT + Vector3(0, 1.5, 0) - DOOR_CAM)
	cam_light.spot_angle = 50.0
	cam_light.light_cull_mask = 2
	cam_light.visible = false
	add_child(cam_light)
	dg_lens = ShaderMaterial.new()
	dg_lens.shader = load("res://shaders/lens.gdshader")
	dg_lens.render_priority = 1
	for mi in dogyeom.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			if (mi as MeshInstance3D).get_surface_override_material(i).resource_name == "DG_LENS":
				(mi as MeshInstance3D).set_surface_override_material(i, dg_lens)
	for m in mats["DG_FACE"]:
		m.set_shader_parameter("roughness", 0.72)
	add_child(dogyeom)
	# 문을 열었을 때 방에서 복도로 새어 나가는 빛
	peek_light = _wide_spot(2.6, 1.4)
	peek_light.light_color = Color.html("#fff6ea")
	peek_light.position = Vector3(2.3, 1.75, 6.5)
	peek_light.basis = Basis.looking_at(PEEK_MAN + Vector3(0, 1.45, 0) - peek_light.position)
	peek_light.spot_angle = 40.0
	peek_light.visible = false
	add_child(peek_light)
	bus = _load_glb("res://assets/bus.glb")
	bus.position = BUS_OFS
	add_child(bus)
	_build_places()
	# 도어락 번호판 앞 (복도 쪽)과 시작 화면의 자리
	views["HL"] = {"pos": Vector3(2.65, 1.28, 7.5), "look": Vector3(2.683, 1.253, 7.03), "fov": 22.0}
	views["TT"] = {"pos": Vector3(1.95, 1.12, 1.85), "look": Vector3(2.72, 0.86, 0.62), "fov": 50.0}
	hotspots_lock()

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

	hotspots.merge(HOTSPOTS.duplicate(true))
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
	story.rang.connect(func(): time_scale = 6.0)
	story.voiced.connect(func(_t, snd):
		if snd != "":
			sfx.play(snd, {"hangup": -10.0, "breath": -2.0}.get(snd, -5.0)))
	story.chapter.connect(func(_n): sfx.play("boom", -15.0))
	story.notified.connect(func(ph, chat, _w, _t): sfx.notify(ph, String(chat)))
	_build_ui()
	dread = Dread.new()
	add_child(dread)
	dread.setup(self)
	_parse_args()
	if _savedir != "" or _shot_path != "" or _play != "" or _ui_cmds != "" or _ff != "":
		Save.dir = _savedir
	get_viewport().size_changed.connect(_fit_room)
	_fit_room()
	# 시작 화면: 확인용으로 찍을 때는 건너뛴다 (--title로 볼 수 있다)
	ui.title = _force_title or (_shot_path == "" and _ui_cmds == "" and _ff == "")
	pro = Prologue.new()
	add_child(pro)
	pro.setup(self)
	ui.started.connect(_on_start)
	ui.skipped.connect(pro.skip)
	ui.loading.connect(_on_load)
	ui.saving.connect(func(): save_now("auto"))
	ui.clock = ui_clock
	if ui.title:
		state["light"] = "off"
		view = "TT"
	else:
		story.flags["go_first"] = story.minute()   # 찍을 때는 첫 메시지를 기다리지 않는다
	if _place != "":
		place = _place
	if _ff != "":
		var target := Story.sec(_ff)
		while story.t < target:
			story.tick(1.0)
			if not story.voice.is_empty():
				Voice.hangup(story)   # 건너뛰는 동안 온 전화는 받지 않은 것으로 친다
		ui.cine = {}
	apply_state()
	door_now = door_to
	_jump(view)
	if _shot_path != "":
		_take_shot()
	elif _play == "":
		_fit_window()
	ui.load_settings()
	# 클릭 점검: '처음부터 다시'로 장면이 새로 떠도 이어지게 바깥에 둔다
	if _play != "":
		ui.seen_pro = true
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

# 문 앞에 서는 사람: 숨겨 두고, 눈을 머리에 붙인다. 눈 둘을 돌려준다
func _set_person(n: Node3D, pre: String) -> Array[Node3D]:
	n.visible = false
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = 2   # 방 안의 등은 닿지 않는다 (문틀 그림자가 얼굴에 얼룩진다). 대신 peek_light
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			(mi as MeshInstance3D).get_surface_override_material(i).set_shader_parameter("vcol", 1.0)
	var eyes: Array[Node3D] = []
	var hd := _find(n, pre + "HEAD")
	for e in ["EYE_L", "EYE_R"]:
		var en := _find(n, pre + e)
		var at := en.position - hd.position
		en.get_parent().remove_child(en)
		en.owner = null
		hd.add_child(en)
		en.position = at
		eyes.append(en)
	return eyes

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
	if tt > 12.0 * 3600.0:
		return 0.0   # 프롤로그의 버스는 전날 밤 22:40이다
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
	return state["light"] == "on" and not power_out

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
	_glow("GLOW_LAMP", lit)
	_screen("SCREEN_PHONE", state["phone"] == "desk" and not lit, null)
	var ic: String = state["intercom"]
	_screen("SCREEN_INTERCOM", ic != "0" and not power_out, tex.get("intercom_" + ic, null))
	_find(room, "DeskPhone").visible = state["phone"] == "desk"
	desk_phone_light.visible = state["phone"] == "desk" and not lit
	var dp := _find(room, "DeskPhone")
	desk_phone_light.global_position = dp.global_position + Vector3(0, 0.12, 0)
	for m in mats.get("PHOTO_DOG", []):
		m.set_shader_parameter("albedo_tex", tex["dog_" + state["drawer_side"]])

	# 문, 걸쇠, 옷장
	var pivot := _find(room, "DoorPivot")
	door_to = (-0.62 if story != null and story.talk.get("id", "") in ["dg", "det", "mj"] else -0.24) if state["door"] == "crack" else 0.0
	if door_a > 0.0:
		pivot.rotation.y = -door_a
	var arm := _find(room, "GuardArm")
	if state["latch"] == "on":
		var stud: Vector3 = (arm.get_parent() as Node3D).to_local((_find(room, "GuardStud") as Node3D).global_position)
		arm.rotation = Vector3(0, atan2(-(stud.z - 0.1), stud.x + 0.47), 0)
	else:
		arm.rotation = Vector3(0, 0, -PI / 2 + 0.12)
	var cd := _find(room, "ClosetDoorR")
	cd.rotation.y = 1.1 if state["closet"] == "open" else (0.17 if view == "V7G" else 0.0)
	_update_phone_light()
	_update_place()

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
	# 불 끈 방에서 초아의 손에 든 휴대폰 빛: 카메라 조금 앞, 가슴 높이
	var on := place == "room" and not ui.title and not room_lit() and not view.begins_with("C") and view != "V5" and view != "V7G"
	phone_light.visible = on
	phone_light.light_energy = _e(lerpf(0.75, 0.45, clampf(sky, 0.0, 1.0)))

# ---------- 이동 ----------
func walking() -> bool:
	return view == "W" and not moving

func _walk_basis() -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)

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
	var inp := Vector2.ZERO
	if place == "bus":
		# 앉아 있다: 고개만 돌린다. 길이 울퉁불퉁한 만큼 아주 조금 흔들린다
		base_pos = pp + Vector3(0, 0.0022 * sin(bus_t * 11.0) * sin(bus_t * 1.7), 0)
		base_basis = _walk_basis()
		base_fov = WALK_FOV
		return
	if not ui.blocking():
		inp.x = float(_key(KEY_D, KEY_RIGHT)) - float(_key(KEY_A, KEY_LEFT))
		inp.y = float(_key(KEY_S, KEY_DOWN)) - float(_key(KEY_W, KEY_UP))
	vel = vel.lerp(inp.limit_length(1.0).rotated(-yaw) * WALK_SPEED, 1.0 - exp(-delta * 10.0))
	if vel.length() > 0.01:
		var from := Vector2(pp.x, pp.z)
		var to := from
		# 한 번에 멀리 가면 얇은 물건을 뚫으니 나눠서 간다
		var n := ceili(vel.length() * delta / 0.05)
		for i in n:
			to = push_out(to + vel * delta / n)
		pp.x = to.x
		pp.z = to.y
		walked += from.distance_to(to)
		if int(walked / 0.62) != int((walked - from.distance_to(to)) / 0.62):
			# 초아의 맨발 소리: 이야기에 나오는 복도 발소리와 헷갈리지 않게 아주 작고 낮게
			sfx.play("step%d" % (int(walked / 0.62) % 3), -30.0, 0.68 if pp.z < 6.13 else 0.85)
	pp.y = lerpf(pp.y, EYE - (STEP_DOWN if pp.z > 6.13 else 0.0), 1.0 - exp(-delta * 9.0))
	base_pos = pp
	base_basis = _walk_basis()
	base_fov = WALK_FOV

func _key(a: Key, b: Key) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) or Input.is_key_pressed(a)

# 마우스: 걷는 동안에는 시선, 그 밖에는 커서
func _update_mouse() -> void:
	if _shot_path != "":
		return
	var want := Input.MOUSE_MODE_CAPTURED if (view == "W" and not ui.blocking()) or ui.cards.size() or not ui.cine.is_empty() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want

func _notification(what: int) -> void:
	# 다른 창으로 가면 멈춘다 (마우스를 놓아 주고 시간도 세운다)
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and ui and ui.cards.is_empty() and ui.cine.is_empty() and _play == "" and _shot_path == "" and not ui.title and S_running():
		save_now("auto")
		ui.pause = true
		ui.queue_redraw()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and ui:
		save_now("auto")

# ---------- 저장 ----------
const SAVE_EVERY := 20.0      # 현실 초
var save_in := SAVE_EVERY

# 이야기가 한창인 때(문 앞 대화, 첫 메시지 장면, 프롤로그, 엔딩)는 저장하지 않는다. 바로 앞의 저장이 남는다
func can_save() -> bool:
	return Save.dir != "" and ui != null and not ui.title and story.pro == "" and place == "room" and story.ending.is_empty() \
		and not story.flags.has("end") and not ui.talking() and ui.cards.is_empty() and ui.cine.is_empty() \
		and door_a <= 0.0 and not pro.step in ["wait", "r_first"] and story.voice.is_empty()

func save_now(slot: String) -> bool:
	if not can_save():
		return false
	save_in = SAVE_EVERY
	var st := state.duplicate(true)
	st["at"] = "W"
	var ok := Save.write(slot, {"v": Save.VER, "hm": story.now(), "mode": story.mode, "day": Time.get_datetime_string_from_system(false, true).substr(0, 16),
		"story": story.snapshot(), "state": st, "pos": pp, "yaw": yaw, "pitch": pitch,
		"ui": {"have_unni": ui.have_unni, "unlocked": ui.unlocked},
		"pro": {"step": pro.step, "done": pro.done.duplicate()}})
	if ok:
		ui.saved_hm = story.now()
	return ok

func _autosave(delta: float) -> void:
	save_in -= delta
	if not can_save():
		return
	for k in Save.MARKS:
		if story.t >= Story.sec(Save.MARKS[k]) and not story.flags.has("mark_" + k):
			story.flags["mark_" + k] = story.minute()
			save_now(k)
			save_in = 0.0
	if save_in <= 0.0:
		save_now("auto")

func _on_load(slot: String) -> void:
	var d := Save.read(slot)
	if d.is_empty():
		ui.load_failed()
		return
	story.restore(d["story"])
	state.merge(d["state"], true)      # story.world와 같은 사전이라 새로 만들지 않는다
	pro.step = d["pro"]["step"]
	pro.done = d["pro"]["done"]
	pro.at = 0.0
	ui.restore(d["ui"])
	ui.title = false
	enter("room")
	pp = d["pos"]
	yaw = d["yaw"]
	pitch = d["pitch"]
	walked = 9.0
	turned = 9.0
	_jump("W")
	dread.restore()
	door_now = door_to
	door_v = 0.0
	_find(room, "DoorPivot").rotation.y = door_now
	_update_place()
	save_in = SAVE_EVERY
	ui.show_card([Story.spoken(story.t)], fade_in.bind(1.0))

func S_running() -> bool:
	return story != null and story.ending.is_empty()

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
	_update_place()

func go(k: String) -> void:
	if k == "!phone":
		pick_up_phone()
		return
	if k.begins_with("!"):
		_act(k)
		return
	if moving or k == view or not (k == "W" or views.has(k)):
		return
	moving = true
	hover = -1
	label.visible = false
	var from := view
	var x := _view_xform(k)
	var teleport := "C6" in [k, from] or "V7G" in [k, from] or "V6" in [k, from] and not "C8" in [k, from]
	var tw := create_tween()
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
		story.spot(view)
	)

func _after_move() -> void:
	state["at"] = view
	_update_phone_light()
	var cd := _find(room, "ClosetDoorR")
	if cd and state["closet"] != "open":
		cd.rotation.y = 0.17 if view == "V7G" else 0.0
	# 서랍 클로즈업에서는 서랍 장면의 은은한 반구광으로
	if view == "C6":
		_set_hemi(lights_data["drawer"].filter(func(d): return d["type"] == "hemi"))
	else:
		_apply_sky()

func _apply_cam() -> void:
	var b := Basis(Vector3.UP, -look.x * deg_to_rad(25.0)) * base_basis * Basis(Vector3.RIGHT, -look.y * deg_to_rad(12.0))
	cam.transform = Transform3D(b, base_pos)
	if cam_feed:
		# 위쪽 140줄에만 보이므로 그림의 가운데를 그만큼 올린다
		var near := 0.05
		var size := near * tan(deg_to_rad(41.0)) * 2.0 * 240.0 / 140.0
		cam.set_frustum(size, Vector2(0, -size * 50.0 / 240.0), near, 90.0)
		cam.transform = Transform3D(Basis.looking_at((DOOR_LOOK - DOOR_CAM).normalized()), DOOR_CAM)
		if cam_shot:
			cam.set_perspective(56.0, 0.05, 90.0)
			cam.transform = Transform3D(Basis.looking_at(Vector3(0.35, 0.0, 1.0)), Vector3(2.05, 1.4, 7.08))
		return
	if jar > 0.0 and view == "W":
		cam.transform.basis = cam.transform.basis * Basis(Vector3.RIGHT, sin(Time.get_ticks_msec() * 0.11) * jar * 0.0022)
	cam.fov = base_fov - (3.5 * dread.fear if view == "W" else 0.0)   # 겁이 나면 시야가 좁아진다
	if peek > 0.0:
		var pk := peek * peek * (3.0 - 2.0 * peek)
		cam.transform = cam.transform.interpolate_with(Transform3D(Basis.looking_at((PEEK_LOOK - PEEK_CAM).normalized()), PEEK_CAM), pk)
		cam.fov = lerpf(base_fov, 48.0, pk)
	if phone_light.visible:
		var fwd := -base_basis.z
		fwd.y = 0
		fwd = fwd.normalized()
		phone_light.global_position = base_pos + fwd * 0.25 + Vector3(0, -0.3, 0)

# ---------- 입력, 화면 ----------
# 초아의 귀: 물건을 가까이 보거나 문 카메라를 봐도 몸은 서 있던 자리에 있다
func _ear() -> void:
	var b := _walk_basis() if view == "W" or view == "C6" or cam_feed else cam.global_basis
	var p := pp if view in ["W", "C6"] or cam_feed else cam.global_position
	sfx.ear.global_transform = Transform3D(b.orthonormalized(), p)

func get_theme_default_font() -> Font:
	return ThemeDB.fallback_font

# IBM Plex Sans KR: 창 픽셀에 맞는 크기로 떠서 1:1로 얹는다 (phone_ui.gd의 tx)
static func smooth_font(weight: String) -> FontFile:
	var f := load("res://fonts/IBMPlexSansKR-%s.ttf" % weight) as FontFile
	f.generate_mipmaps = false
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
	return f

# 장면 전환의 어둠: 방은 셰이더로, 그 위의 글씨는 옅어지게
func _set_fade(f: float) -> void:
	post.material.set_shader_parameter("fade", f)
	ui.modulate.a = 1.0 - f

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
	var hand := load("res://fonts/HiMelody-Regular.ttf") as FontFile
	hand.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	hand.hinting = TextServer.HINTING_NONE
	ui.setup(story, font_small, font_main, font_bold, hand)
	ui.label = label
	cl.add_child(ui)

func _process(delta: float) -> void:
	var vp := get_viewport()
	if not ui.title and not ui.pause and story.pro == "" and ui.cards.is_empty() and ui.cine.is_empty() and place == "room":
		_story_time(delta)
	ui.speed = time_scale
	_autosave(delta)
	_places(delta)
	if ui.cine.get("p", -1) != _cine_p:
		_cine_p = ui.cine.get("p", -1)
		if _cine_p == 2:
			sfx.play("buzz", -6.0)
		elif _cine_p == 6:
			sfx.play("boom", -5.0)
	if sky_force < 0.0:
		var s := sky_at(story.t)
		if absf(s - sky) > 0.0004:
			sky = s
			_apply_sky()
	sfx.sky = sky
	sfx.place = "title" if ui.title else place
	ui.lock_code = pro.code if place == "hall" and view == "HL" else null
	sfx.hush = not ui.cards.is_empty() or not ui.cine.is_empty()
	sfx.car_idle = state["car"] == "juwon"
	_voice_sound(delta)
	_ear()
	_update_mouse()
	if walking():
		_walk(delta)
	var free := not ui.blocking() and not moving
	ui.back_hint = free and view != "W"
	ui.dot = free and view == "W"
	_door_swing(delta)
	_door_cam(delta)
	_det_man(delta)
	_door_man(delta)
	_mj_man(delta)
	post.material.set_shader_parameter("blur", ui.blur())
	_apply_cam()
	if not free:
		label.visible = false
		hover = -1
	elif view == "W":
		_update_hover(MID)
	elif _shot_path == "":
		_update_hover(vp.get_mouse_position())
	elif _fake_mouse.x >= 0:
		_update_hover(_fake_mouse)
	if ui.blocking():
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if ui.over_button(vp.get_mouse_position()) else Input.CURSOR_ARROW)
	_find_marks(free)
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

# 이야기의 시계. 전화가 이어지는 동안에는 멈추고, 꼭 해야 하는 일이 남았으면 그 자리에서 기다린다.
# T로 시간을 넘기면 기다리지 않는다. 기다리던 끝에 할 일이 생기면 제 빠르기로 돌아온다
func _story_time(delta: float) -> void:
	Voice.tick(story, delta)
	ui.held = false
	if not story.voice.is_empty():
		story.hold_tick(delta * 6.0)
	else:
		var dt := delta * time_scale
		var h := Guide.hold(story) if time_scale == 6.0 and story.talk.is_empty() else -1.0
		if h >= 0.0 and story.t + dt >= h:
			ui.held = true
			story.tick(maxf(0.0, h - story.t))
			story.hold_tick(dt)
			if not story.seen_think.has("held"):
				story.seen_think["held"] = true
				story.flashed.emit("할 일을 마칠 때까지 시계가 기다립니다")
		else:
			story.tick(dt)
	var was := String(story.guide.get("id", ""))
	Guide.tick(story)
	if was in ["wait", "dawn"] and not String(story.guide.get("id", "")) in ["wait", "dawn", ""]:
		time_scale = 6.0

# 전화 소리: 울리는 동안 진동이 되풀이되고, 이어지면 저쪽 방의 소리가 깔린다
var _ring_in := 0.0

func _voice_sound(delta: float) -> void:
	var v: Dictionary = story.voice
	var quiet: bool = ui.pause or ui.title
	sfx.line = "" if quiet or v.get("st", "") != "on" or v.get("mute", false) else String(story.D["voice"][v["id"]]["line"])
	if v.get("st", "") != "ring" or quiet:
		_ring_in = 0.0
		return
	_ring_in -= delta
	if _ring_in <= 0.0:
		_ring_in = 3.0
		sfx.play("ring", -8.0)

const MID := Vector2(160, 120)

func _hs_pos(h: Array) -> Vector3:
	return h[0] + (DRAWER_OFS if view == "C6" else (BUS_OFS if place == "bus" else Vector3.ZERO))

# 지금 누를 수 있는 자리들
func spots() -> Array:
	if place == "hall" and door_a > 0.0:
		return []   # 문이 열렸다: 들어가기만 하면 된다
	return hotspots.get({"hall": "WH", "bus": "WB"}.get(place, "W") if view == "W" else view, [])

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
		var r := maxf(sp.distance_to(edge), 18.0 if view == "W" else 8.0)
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
			var at := MID if view == "W" else cam.unproject_position(_hs_pos(hs[hover]))
			label.position = at + Vector2(-lw / 2, 10)
		label.position = (label.position as Vector2).clamp(Vector2(8, 4), Vector2(312 - lw, 206))
		if view == "C6" and hn == "":
			label.position = Vector2(132, 171)   # 사진 뒷면의 글씨를 가리지 않게 사진 아래에
		label.visible = true
	else:
		label.visible = false
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover >= 0 or m.y > 220 or ui.over_button(m) else Input.CURSOR_ARROW)

# 아직 안 본 곳인가 (안에 볼 것이 남은 곳도)
func _unread(k: String) -> bool:
	if k.begins_with("!s:"):
		return story.spot_new(k.substr(3))
	match k:
		"HL": return not pro.done.has("lock")
		"!bell": return not pro.done.has("bell")
		"!phone": return state["phone"] == "desk"
		"!laptop": return story.flags.has("act3") and not story.lap["open"]
		"!flip": return state["drawer_side"] == "front" and story.spot_new("C6B")
		"!door":
			return story.flags.has("det_waiting") or (story.flags.has("dg_door") and not story.flags.has("dg_gone") and not story.flags.has("dg_talked")) \
				or (story.flags.has("mj_door") and not story.flags.has("met_mj"))
		"C9": return story.spot_new(k) or _unread("!phone") or _unread("!laptop")
		"C6": return story.spot_new(k) or story.spot_new("C6B")
		"V6": return story.spot_new("C8")
	return story.spot_new(k)

# 볼 곳 표시. 노란 '1'은 지금 할 일을 하는 자리에만 뜬다(메신저의 안 읽음 표시와 같다). 나머지는 작은 흰 점.
# 프롤로그에서는 아직 할 일이 하나뿐이라 안 본 곳마다 '1'이 뜬다. 글과 겹치는 것은 phone_ui가 걸러 낸다
func _find_marks(free: bool) -> void:
	ui.marks = []
	ui.arrow = 0.0
	ui.back_glow = false
	if not free:
		return
	var led: bool = story.pro == "" and story.task_force.is_empty()
	var goals: Array = []
	for w in story.guide.get("at", []) if led else []:
		goals.append_array(w.get("view", []))
	if state["phone"] != "desk":
		goals.erase("!phone")
	var hs := spots()
	var shown := false
	var lost := -1
	for i in hs.size():
		if view == "HL":
			break   # 번호판: 숫자가 빛나고 있어 표시가 필요 없다
		var k: String = hs[i][2]
		var rch := _hs_reach(hs[i])
		var goal := k in goals
		var fresh := goal if led else _unread(k)
		if goal and rch == 0:
			lost = i
		if rch == 0 or (rch == 1 and not fresh and not (led and _unread(k))):
			continue
		var at := cam.unproject_position(_hs_pos(hs[i]))
		if not Rect2(6, 6, 308, 228).has_point(at) or (view == "C6" and not fresh):
			if goal:
				lost = i
			continue
		if view == "C6":
			at = Vector2(124, 178)
		shown = shown or goal
		ui.marks.append({"at": at, "k": 1.0 if rch == 2 else 0.75, "fresh": fresh, "on": i == hover, "goal": goal})
	if goals.is_empty() or shown:
		return
	if lost < 0:
		ui.back_glow = view != "W"
		return
	# 지금 볼 곳이 안 보인다: 앞쪽이면 가려진 자리에 옅게, 옆이나 뒤면 고개를 돌릴 쪽에 화살표
	var p := _hs_pos(hs[lost])
	var q := cam.global_transform.affine_inverse() * p
	var at := cam.unproject_position(p)
	if q.z < -0.1 and Rect2(12, 12, 296, 210).has_point(at):
		ui.marks.append({"at": at, "k": 0.75, "fresh": true, "on": false, "goal": true, "far": true})
	else:
		ui.arrow = 1.0 if q.x > 0.0 else -1.0

# 문 앞 카메라: 문이 닫힌 채 문 앞 사람과 이야기하는 동안 방 대신 복도를 보여 준다.
# 초인종 자리에 달린 카메라가 복도를 내다보는 그림. 사람 모델이 정해지면 여기에 세운다(지금은 빈 복도).
# 걸쇠 걸린 문: 용수철처럼 움직인다. 걸쇠에 걸리면 조금 되튄다
func _door_swing(delta: float) -> void:
	if door_a > 0.0:
		door_now = 0.0
		return
	if absf(door_now - door_to) < 0.001 and absf(door_v) < 0.01:
		return
	var h := minf(delta, 0.04) / 4.0
	var damp := 15.0 if door_to < -0.1 else 26.0
	for i in 4:
		door_v += ((door_to - door_now) * 150.0 - door_v * damp) * h
		door_now = minf(0.0, door_now + door_v * h)
	if absf(door_now - door_to) < 0.002 and absf(door_v) < 0.03:
		door_now = door_to
		door_v = 0.0
	_find(room, "DoorPivot").rotation.y = door_now
	if door_now == door_to:
		_update_place()

const DOOR_CAM := Vector3(1.75, 1.42, 7.14)
const DOOR_LOOK := Vector3(2.75, 1.36, 8.4)

func _door_cam(delta: float) -> void:
	var on: bool = (ui.cam_on() or cam_shot) and place == "room"
	if on != cam_feed:
		cam_feed = on
		ui.cam_t = 0.0
		_update_place()
		if not on:
			cam.set_perspective(base_fov, 0.03, 90.0)
	if on:
		ui.cam_t += delta
	post.material.set_shader_parameter("cctv", 1.0 if on else 0.0)

# 문 앞의 도겸: 05:30에 와서 떠날 때까지 서 있다. 문 카메라나 문틈으로만 보인다
const DG_AT := Vector3(2.5, -0.12, 7.95)
const YG_NEAR := Vector3(2.36, -0.12, 7.72)
var dg_left := -1.0             # 떠나기 시작한 뒤 흐른 시간 (-1: 아직 서 있다)
var dg_t := 0.0
var cam_shot := false
var dg_hold := false            # 확인용: 떠나는 모습을 멈춰 놓는다
# 걸쇠를 건 채 문틈으로 내다보는 자리
const PEEK_CAM := Vector3(2.2, 1.4, 6.5)
const PEEK_LOOK := Vector3(2.72, 1.34, 7.1)
const PEEK_E := 5.5
const PEEK_MAN := Vector3(3.05, -0.12, 7.62)
var peek := 0.0
var dg_last := ""
var peek_light: SpotLight3D
var dg_lens: ShaderMaterial
var dg_mood := {"fog": 0.0, "tilt": 0.0}   # 안경에 비친 빛, 기울인 고개
var dg_eyes: Array[Node3D] = []
var yg_eyes: Array[Node3D] = []
var mj_eyes: Array[Node3D] = []
var yg_t := 0.0
var mj_t := 0.0
var yg_near := 0.0              # 신분증을 렌즈 가까이 댄 정도
var cam_light: SpotLight3D

# 떠나는 발소리가 나는 대사
func _dg_leaving() -> bool:
	if story.flags.has("dg_gone"):
		return true
	var cur: Dictionary = story.talk.get("cur", {})
	if story.talk.get("id", "") != "dg" or cur.get("say", "") != "소리":
		return false
	return String(cur["t"]).contains("멀어진다") or String(cur["t"]).contains("내려가는")

# 문 앞의 염기준 형사: 문이 닫혀 있으면 렌즈를 보며 신분증을 들고, 문이 열리면 손을 내린 채 이야기한다
func _det_man(delta: float) -> void:
	yeom.visible = story.flags.has("det_waiting") and hall.visible and place == "room"
	cam_light.visible = yeom.visible and cam_feed
	if not yeom.visible:
		return
	yg_t += delta
	var open: bool = state["door"] == "crack"
	yg_near = move_toward(yg_near, 1.0 if String(story.talk.get("cur", {}).get("t", "")).contains("렌즈 가까이") else 0.0, delta / 0.8)
	var pos := PEEK_MAN if open else DG_AT.lerp(YG_NEAR, smoothstep(0.0, 1.0, yg_near))
	_stand(yeom, "YG_", yg_eyes, pos, open, yg_t, 0.0)

# 문 앞의 석주원: 문이 닫혀 있으면 휴대폰을 가슴께에 들고 서 있고, 걸쇠 걸린 틈이 열리면 들여다본다
func _mj_man(delta: float) -> void:
	juwon.visible = story.flags.has("mj_door") and hall.visible and place == "room" and not yeom.visible
	if not juwon.visible:
		return
	mj_t += delta
	var open: bool = state["door"] == "crack"
	_stand(juwon, "MJ_", mj_eyes, PEEK_MAN if open else DG_AT, open, mj_t, 0.10 if open else 0.04)

# 서 있는 사람: 몸 둘(물건을 든 몸, 손을 내린 몸) 가운데 하나를 보이고, 숨 쉬고 눈을 깜빡이며 이쪽을 본다
func _stand(n: Node3D, pre: String, eyes: Array[Node3D], pos: Vector3, open: bool, tt: float, bow: float) -> void:
	_find(n, pre + "BODY").visible = not open
	_find(n, pre + "BODY2").visible = open
	var eye: Vector3 = PEEK_CAM if open else DOOR_CAM
	n.transform = Transform3D(Basis(Vector3.UP, atan2(eye.x - pos.x, eye.z - pos.z)).scaled(Vector3(1.0, 1.0 + sin(tt * 1.4) * 0.0012, 1.0)), pos)
	var head := _find(n, pre + "HEAD")
	head.rotation = Vector3(bow + sin(tt * 0.41) * 0.02, sin(tt * 0.27) * 0.05, sin(tt * 0.35 + 1.0) * 0.015)
	_blink(head, tt)
	_look(head, eyes, cam.global_position if open else DOOR_CAM)

func _look(head: Node3D, eyes: Array[Node3D], to: Vector3) -> void:
	for e in eyes:
		var d: Vector3 = (head.global_basis.inverse() * (to - e.global_position)).normalized()
		e.rotation = Vector3(clampf(-asin(d.y), -0.2, 0.3), clampf(atan2(d.x, d.z), -0.4, 0.4), 0.0)

# 눈 깜빡임: 3~5초에 한 번
func _blink(head: Node3D, tt: float) -> void:
	var k := fposmod(tt + sin(floorf(tt / 4.1) * 7.3) * 0.7 + 1.0, 4.1)
	(head as MeshInstance3D).set("blend_shapes/blink", smoothstep(0.0, 0.07, k) * (1.0 - smoothstep(0.11, 0.24, k)))

func _door_man(delta: float) -> void:
	var look_out: bool = place == "room" and state["door"] == "crack" and story.talk.get("id", "") in ["dg", "det", "mj"]
	peek = move_toward(peek, 1.0 if look_out else 0.0, delta / 0.7)
	peek_light.visible = place == "room" and state["door"] == "crack" and room_lit() and (dogyeom.visible or yeom.visible or juwon.visible)
	peek_light.light_energy = _e(PEEK_E * 1.1 if yeom.visible or juwon.visible else lerpf(PEEK_E * 1.7, PEEK_E, dg_mood["fog"]))   # 처음에는 방 불빛이 얼굴을 환하게 비춘다
	if peek > 0.0:
		# 머리 위 센서등은 얼굴에 얼룩을 만든다: 문틈에서는 복도만 비춘다
		(sens[2][0] as Light3D).light_energy = _e(lerpf(7.0, 3.5, peek))
	(sens[2][0] as Light3D).light_cull_mask = 1 if state["door"] == "crack" else 0xFFFFF
	dg_lens.set_shader_parameter("lit", 0.62 if peek_light.visible else (0.1 if state["door"] == "crack" else 0.3))
	if not story.flags.has("dg_door"):
		dogyeom.visible = false
		return
	if dg_left < 0.0 and _dg_leaving():
		dg_left = 0.0
	if dg_left >= 0.0 and not dg_hold:
		dg_left += minf(delta, 0.1)
	dogyeom.visible = hall.visible and place == "room" and dg_left < 1.9 and not yeom.visible
	if not dogyeom.visible:
		return
	dg_t += delta
	# 문을 본다. 숨을 쉬고, 고개를 아주 조금씩 움직인다
	var yw := PI - 0.12
	var pos := DG_AT
	if state["door"] == "crack":
		# 걸쇠 걸린 문틈 앞으로 다가선다
		pos = PEEK_MAN
		yw = atan2(PEEK_CAM.x - pos.x, PEEK_CAM.z - pos.z)
	if dg_left >= 0.0:
		# 몸을 돌려 계단 쪽으로 걸어 나간다
		var k := clampf(dg_left / 0.5, 0.0, 1.0)
		yw = lerp_angle(yw, -PI / 2.0, k * k * (3.0 - 2.0 * k))
		var go := maxf(0.0, dg_left - 0.25)
		pos += Vector3(-go * 1.35, absf(sin(go * 5.5)) * 0.025, 0.12 * minf(go, 1.0))
	dogyeom.transform = Transform3D(Basis(Vector3.UP, yw).scaled(Vector3(1.0, 1.0 + sin(dg_t * 1.5) * 0.0012, 1.0)), pos)
	var head: Node3D = _find(dogyeom, "DG_HEAD")
	# 표정은 늘 같다 [확정]. 대사의 mood를 따라 안경과 고개만 바뀐다: 처음에는 안경이 맑고, 휴대폰을 달라고 할 때 빛이 비쳐 눈이 흐려진다
	var want := {"fog": 0.0, "tilt": 0.0}
	var md := String(story.talk.get("cur", {}).get("mood", dg_last))
	dg_last = md
	if md == "fog":
		want = {"fog": 1.0, "tilt": 1.0}
	elif md == "flat":
		want = {"fog": 1.0, "tilt": 0.0}
	for k in want:
		dg_mood[k] = move_toward(dg_mood[k], want[k], delta / 0.9)
	dg_lens.set_shader_parameter("opacity", lerpf(0.06, 0.7, smoothstep(0.0, 1.0, dg_mood["fog"])) if state["door"] == "crack" else 0.5)
	_blink(head, dg_t)
	head.rotation = Vector3((0.02 if state["door"] == "crack" else 0.08) + sin(dg_t * 0.43) * 0.02, sin(dg_t * 0.29) * 0.05, sin(dg_t * 0.37 + 1.0) * 0.02 + smoothstep(0.0, 1.0, dg_mood["tilt"]) * 0.10)
	# 눈: 문틈에서는 초아를, 밖에서는 문을 본다. 이따금 깜빡이듯 아래를 본다
	var to: Vector3 = cam.global_position if state["door"] == "crack" else Vector3(2.35, 1.3, 7.0)
	for e in dg_eyes:
		var d: Vector3 = (head.global_basis.inverse() * (to - e.global_position)).normalized()
		d = d.rotated(Vector3.RIGHT, 0.0 if state["door"] == "crack" else 0.12).normalized()
		e.rotation = Vector3(clampf(-asin(d.y), -0.2, 0.3), clampf(atan2(d.x, d.z), -0.4, 0.4), 0.0)

func _unhandled_input(ev: InputEvent) -> void:
	var mp := get_viewport().get_mouse_position()
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_F11 or (ev.keycode == KEY_ENTER and ev.alt_pressed)):
		_toggle_full()
		return
	var foot := view == "W" and not ui.blocking()   # 걷는 중: 커서가 없다
	if foot and ev is InputEventMouseMotion:
		if not moving:
			var d: Vector2 = ev.screen_relative * 0.0022 * ui.sens
			yaw = wrapf(yaw - d.x, -PI, PI)
			pitch = clampf(pitch - d.y, -1.3, 1.2)
			if place == "bus":
				yaw = clampf(yaw, -2.0, 1.4)
				pitch = clampf(pitch, -0.8, 0.6)
			turned += d.length()
		return
	# 휴대폰, 수첩, 화면 위 버튼이 먼저 받는다
	if ev is InputEventMouseButton and ev.pressed and not foot:
		if ui.cards.size() or not ui.cine.is_empty():
			mp = Vector2(160, 120)   # 커서가 없다: 어디를 눌러도 넘어간다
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
		if ui.talking():
			ui.talk_key(ev)
		if ui.title or ui.pause or ui.cards.size() or not ui.cine.is_empty() or ui.talking() or ui.laptop or not story.ending.is_empty():
			return   # 시작 화면, 문 앞 대화, 노트북, 엔딩에서는 휴대폰·수첩·시간 키가 듣지 않는다
		if ev.keycode == KEY_TAB:
			if ui.up != "":
				ui.down()
			else:
				ui.open("unni" if ui.have_unni else "choa")
			return
		if ev.keycode == KEY_Q:
			if ui.up == "choa":
				ui.down()
			else:
				ui.open("choa")
			return
		if ev.keycode == KEY_N:
			ui.book = not ui.book
			return
		if ev.keycode == KEY_T:
			if not story.voice.is_empty():
				return           # 통화 중에는 시간을 넘길 수 없다
			if time_scale == 6.0 and not String(story.guide.get("id", "")) in ["wait", "dawn", ""] and story.pro == "":
				story.flashed.emit("할 일이 남은 채로 시간을 빨리 돌립니다")
			if String(story.guide.get("id", "")) in ["wait", "dawn"]:
				time_scale = 120.0 if time_scale == 6.0 else 6.0   # 할 일이 없으면 한 번에 다음 일까지
				return
			time_scale = {6.0: 30.0, 30.0: 120.0, 120.0: 6.0}[time_scale]
			return
	if ui.blocking():
		return
	if moving:
		return
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if hover >= 0:
				go(spots()[hover][2])
			elif not foot and mp.y > 220:
				go_back()
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			go_back()
	elif ev is InputEventKey and ev.pressed and not ev.echo and view == "HL" and ev.unicode >= 48 and ev.unicode <= 57:
		pro.press(String.chr(ev.unicode))
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_E:
		if hover >= 0:
			go(spots()[hover][2])
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		if foot:
			save_now("auto")
			ui.pause = true
			ui.queue_redraw()
		else:
			go_back()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.ctrl_pressed and OS.is_debug_build():
		# 내보낸 게임에서는 꺼진다. 개발용 단축키 (Ctrl과 함께): 1~5 빛, D 문틈, G 걸쇠, C 차, I 인터폰, O 옷장, F 서랍 사진 뒤집기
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

# 멈춘 화면에서 한 걸음 뒤로: 걷던 자리로 (포스트잇은 욕실로)
func go_back() -> void:
	if view != "W":
		go("V6" if view == "C8" else "W")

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
	if k.begins_with("!s:"):
		story.spot(k.substr(3))
		return
	if k.begins_with("!k:"):
		pro.press(k.substr(3))
		return
	match k:
		"!bell":
			pro.bell()
		"!latch":
			var on: bool = state["latch"] != "on"
			set_state({"latch": "on" if on else "off"})
			story.hear("걸쇠 거는 소리" if on else "걸쇠 푸는 소리")
		"!light":
			if power_out:
				sfx.play("click", -8.0, 1.0, "switch")
				story.say("안 켜지네.")
			elif state["light"] in ["on", "off"]:
				set_state({"light": "off" if state["light"] == "on" else "on"})
				story.hear("딸깍")
		"!flip":
			var back: bool = state["drawer_side"] == "front"
			set_state({"drawer_side": "back" if back else "front"})
			if back:
				story.spot("C6B")   # 뒷면의 날짜: 노트북 비밀번호의 반쪽
		"!laptop":
			if story.flags.has("act3") or story.lap["open"]:
				ui.open_laptop()
			else:
				story.say("언니 노트북이네. 일단 폰부터 보자.")
		"!door":
			if story.flags.has("det_waiting"):
				ui.down()
				story.talk_start("det")
			elif story.flags.has("dg_door") and not story.flags.has("dg_gone"):
				if story.flags.has("dg_talked"):
					story.say("아직 문 앞에 서 있어. 열면 안 돼.")
				else:
					ui.down()
					story.talk_start("dg")
			elif story.flags.has("mj_door") and not story.flags.has("met_mj"):
				ui.down()
				story.talk_start("mj")
			elif dread.who != "":
				story.say("누가 서 있는데 벨도 안 눌러. 지금 열면 안 될 것 같아.")
			else:
				story.say("밖에 아무도 없는데 열 필요 없지.")
	ui.queue_redraw()

# ---------- 프롤로그의 장소 ----------
func hotspots_lock() -> void:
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
	# 402호 문 밑으로 새는 불빛
	var gap := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.86, 0.012, 0.01)
	gap.mesh = bm
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color.html("#ffe2b0")
	gap.material_override = gm
	gap.position = Vector3(2.35, -0.1, 6.998)
	hall_root.add_child(gap)
	hall_root.add_child(lamp.call(Vector3(2.35, -0.06, 7.2), "#ffd8a0", 0.35, 1.1, false))
	# 버스: 짐칸 밑 푸른 띠등과 스쳐 가는 가로등
	bus.add_child(lamp.call(Vector3(0.0, 1.5, -2.2), "#6a88e0", 1.6, 5.0, false))
	bus.add_child(lamp.call(Vector3(-1.0, 1.5, -1.5), "#ffd8a0", 2.2, 2.6, false))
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
	match p:
		"bus":
			pp = BUS_OFS + Vector3(0.84, 1.27, 0.02)
			yaw = -0.12
			pitch = -0.06
		"hall":
			pp = Vector3(-3.7, EYE - STEP_DOWN, 8.0)
			yaw = -PI / 2
			pitch = -0.06
		_:
			pp = Vector3(2.2, EYE - STEP_DOWN, 6.4)
			yaw = 0.08
			pitch = -0.12
	apply_state()
	_jump("W")
	fade_in(1.4)

func fade_in(t: float) -> void:
	_set_fade(1.0)
	create_tween().tween_method(_set_fade, 1.0, 0.0, t)

func fade_out(t: float, then: Callable) -> void:
	var tw := create_tween()
	tw.tween_method(_set_fade, 0.0, 1.0, t)
	tw.tween_callback(func():
		then.call()
		_set_fade(0.0))

# 장소마다 보이는 것
func _update_place() -> void:
	var open: bool = door_a > 0.0 or state["door"] == "crack" or door_now < -0.004 or cam_feed
	room.visible = place != "bus"
	hall.visible = place == "hall" or (place == "room" and open)
	hall_root.visible = place == "hall" or (place == "room" and open)
	# 걸쇠 걸린 문틈: 문 앞 센서등만 켜져 있다
	if place == "room":
		for l in hall_root.get_children():
			if l is Light3D:
				l.visible = open and l == sens[2][0]
		_glow("GLOW_SENS2", open)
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

func _on_start(skip: bool) -> void:
	state["light"] = "on"
	if skip:
		pro.skip()
	else:
		pro.begin()

func open_door() -> void:
	sfx.play("unlock", -10.0, 1.0, "lever")
	go("W")
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func():
		sfx.play("creak", -13.0, 1.0, "door")
		door_a = 0.01
		_update_place())
	tw.tween_method(func(a):
		door_a = a
		_find(room, "DoorPivot").rotation.y = -a, 0.01, 1.45, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# 방에 들어섰다: 문이 등 뒤에서 닫히고 저절로 잠긴다
func close_door() -> void:
	place = "room"
	_update_place()
	if door_a <= 0.0:
		return
	var tw := create_tween()
	tw.tween_method(func(a):
		door_a = a
		_find(room, "DoorPivot").rotation.y = -a, door_a, 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		sfx.play("door", -7.0, 1.0, "door")
		sfx.later("relock", 0.5, -14.0, "lever")
		_update_place())

# 아무도 없는 계단 쪽 센서등이 켜진다
func sens_trip() -> void:
	sens[1][1] = 0.0
	sens[2][1] = 0.0
	sens[0][1] = 7.0
	sfx.play("click", -20.0, 1.0, "stair")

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
		bus_t += delta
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
				sens[i][1] = 5.0
			sens[i][1] = maxf(0.0, sens[i][1] - delta)
			if sens_force.size():
				sens[i][1] = 1.0 if sens_force[i] else 0.0
			var l: Light3D = sens[i][0]
			l.visible = sens[i][1] > 0.0
			_glow("GLOW_SENS%d" % i, l.visible)

func pick_up_phone() -> void:
	if state["phone"] != "desk":
		return
	set_state({"phone": "hand"})
	ui.have_unni = true
	story.clue("phone")
	story.say("주원 오빠가 아홉 개나 보냈네. 무슨 일이지?")
	ui.open("unni")

# ---------- 자동 확인용: godot -- --view=V2 --light=off --shot=out.png ----------
var _shot_path := ""
var _go_to := ""
var sens_force: Array = []             # 확인용: 센서등을 켜 둔다
var ui_clock := 0.0
var _proto := ""
var _place := ""                     # 확인용: room | hall | bus
var _room_lines := 480
var _sweep := ""                     # 확인용: 둘러보며 연속으로 찍을 지점들
var _show_hs := false
var _fake_mouse := Vector2(-1, -1)   # 확인용: 이 자리에 마우스가 있는 것처럼
var _ff := ""                        # 확인용: 이 시각까지 이야기를 빨리 돌린다
var _ui_cmds := ""                   # 확인용: 휴대폰 조작 순서 (README 참고)
var _force_title := false            # 확인용: 찍을 때도 시작 화면을 보인다
var _play := ""                      # 클릭 점검 대본 (playtest.gd)
var _play_out := ""
var _savedir := ""                   # 확인용: 저장을 이 폴더에 한다 (없으면 찍기와 점검에서는 저장하지 않는다)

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
				ui.book_tab = int(a.get_slice(":", 0))   # book:3:d4 = 추리 쪽에서 그 질문을 펼친다
				if a.contains(":"):
					ui.ded_at = a.get_slice(":", 1)
			"wait":
				var target := story.t + float(a)
				while story.t < target and story.talk.is_empty():
					story.tick(1.0)
			"scroll": ui.nav[ui.up]["scroll"] = float(a)
			"sleep": await get_tree().create_timer(float(a)).timeout
			"move": go(a)   # 녹화용: 가까이 보는 자리로 (C3 인터폰, W 걷는 화면)
			"glide":   # 녹화용: 걷는 화면을 천천히 옮긴다 (x,z,좌우,위아래,초)
				var gq := a.split(",")
				var g0 := [pp, yaw, pitch]
				var g1 := [Vector3(float(gq[0]), EYE - (STEP_DOWN if float(gq[1]) > 6.13 else 0.0), float(gq[1])), deg_to_rad(float(gq[2])), deg_to_rad(float(gq[3]))]
				var gt := create_tween()
				gt.tween_method(func(k: float):
					pp = (g0[0] as Vector3).lerp(g1[0], k)
					yaw = lerpf(g0[1], g1[1], k)
					pitch = lerpf(g0[2], g1[2], k), 0.0, 1.0, float(gq[4])).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				await gt.finished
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
			"start":
				ui._title_start(false)
				ui._card_next(true)
			"skip": pro.skip()
			"dgcam":   # 인터폰 그림 만들기 (dgcam:dark = 센서등이 꺼진 복도)
				cam_shot = true
				await get_tree().process_frame
				await get_tree().process_frame
				if a == "dark":
					sens[2][0].visible = false
					cam_light.visible = false
					_glow("GLOW_SENS2", false)
			"dgleft":
				dg_left = float(a)
				dg_hold = true
			"noui":   # 배경만 찍기 (UI 시안용)
				ui.visible = false
			"showui": ui.visible = true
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
			"ded": story.ded_pick(a.get_slice(":", 0), a.get_slice(":", 1))   # ded:d1:phone
			"dans": story.ded_answer(a.get_slice(":", 0), int(a.get_slice(":", 1)))
			"guide":   # guide:room = 그 단계 앞의 할 일을 모두 끝낸 것으로 친다
				for st in story.D["steps"]:
					if st["id"] == a:
						break
					story.guided[st["id"]] = story.t
					story.told[st["id"]] = story.t
				story.chap = int(Guide.find(story, a).get("ch", 1))
			"chapter": story.chapter.emit(int(a))
			"ring":
				story.t = maxf(story.t, Story.sec("03:34"))
				Voice.ring(story, a)
			"answer": ui._call_answer()
			"vpick": Voice.pick(story, int(a))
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
			"pause": ui.pause = true
			"save": save_now(a)
			"load": ui.loading.emit(a)
			"tmarks": ui.title_page = 2
			"tmode": ui.title_page = 1
			"ans": ui._ded_ans(ui.ded_at, int(a))
			"pick": ui._ded_clue(ui.ded_at, a)
			"dgo": ui._ded_go(ui.ded_at)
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
		go(spots()[hover][2])

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--") or not a.contains("="):
			continue
		var kv := a.substr(2).split("=", true, 1)
		match kv[0]:
			"view": view = kv[1]
			"proto": _proto = kv[1]
			"place": _place = kv[1]
			"sens":
				for i in 3:
					sens_force.append(kv[1].contains(str(i)))
			"bust": bus_t = float(kv[1])
			"tt": ui_clock = float(kv[1])
			"dooropen": door_a = float(kv[1])
			"pose":
				# 걷는 화면을 찍을 자리: x,z,좌우(도),위아래(도)
				var q := kv[1].split(",")
				pp = Vector3(float(q[0]), EYE - (STEP_DOWN if float(q[1]) > 6.13 else 0.0), float(q[1]))
				if _place == "bus":
					pp = BUS_OFS + Vector3(float(q[0]), 1.27, float(q[1]))
				yaw = deg_to_rad(float(q[2]))
				pitch = deg_to_rad(float(q[3]))
				walked = 9.0
				turned = 9.0
			"shot": _shot_path = kv[1]
			"go": _go_to = kv[1]
			"hs": _show_hs = true
			"title": _force_title = true
			"savedir": _savedir = kv[1]
			"sfxdump": sfx.dump(kv[1])
			"mouse":
				var mp := kv[1].split(",")
				_fake_mouse = Vector2(float(mp[0]), float(mp[1]))
			"t": _ff = kv[1]
			"mode": story.mode = kv[1]
			"ui": _ui_cmds = kv[1]
			"sweep": _sweep = kv[1]
			"rl": _room_lines = int(kv[1])
			"play": _play = kv[1]
			"playout": _play_out = kv[1]
			"look":
				var p := kv[1].split(",")
				look = Vector2(float(p[0]), float(p[1]))
			_: state[kv[0]] = kv[1]

# 둘러보기 점검: 지점마다 아주 조금씩(한 장에 0.25도) 돌리며 연속으로 찍는다
func _run_sweep() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_path)
	for v in _sweep.split(","):
		if v.begins_with("@"):
			# @x:z  그 자리에 서서 빙 둘러 찍는다 (눈높이 8장, 위 4장, 아래 4장)
			var q := v.substr(1).split(":")
			_jump("W")
			walked = 9.0
			turned = 9.0
			for i in 16:
				pp = Vector3(float(q[0]), EYE - (STEP_DOWN if float(q[1]) > 6.13 else 0.0), float(q[1]))
				yaw = TAU * (i / 8.0 if i < 8 else i / 4.0)
				pitch = 0.0 if i < 8 else (0.75 if i < 12 else -0.9)
				for w in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [_shot_path, v.replace(":", "_"), i])
			continue
		_jump(v)
		var n := 0
		for part in [[Vector2(-1, -1), Vector2(1, -1), 24], [Vector2(-1, 0.6), Vector2(1, 0.6), 12], [Vector2(0.3, -0.5), Vector2(0.4, -0.45), 11]]:
			for i in int(part[2]):
				look = (part[0] as Vector2).lerp(part[1], float(i) / (part[2] - 1))
				for w in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [_shot_path, v, n])
				n += 1
	get_tree().quit()

func _take_shot() -> void:
	if _sweep != "":
		await _run_sweep()
		return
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
			for h in spots():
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
