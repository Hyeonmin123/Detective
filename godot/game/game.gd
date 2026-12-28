# 「세」 본체: 장소를 불러오고, 걷고 둘러보고, 가까이 간 것을 누른다. 이야기는 day0.gd 같은 장면 코드가 이끈다.
class_name Game
extends Node3D

const EYE := 1.5
const SIT_EYE := 1.13
const WALK_SPEED := 1.7             # 걷기 (m/s)
const RUN_SPEED := 2.9              # Shift를 누르고 달리기. 쫓기는 장면(speed_k)과 같은 빠르기다
const FOV := 62.0
const REACH := 1.75
const DARK := 32                      # 등이 닿지 않아 까맣게만 보이는 것의 겹
const MIRROR := 16384                 # 철문에 비친 모습에만 나오는 것의 겹 (mirror.gd)

signal ticked
var dt := 0.0

var cam: Camera3D
var post: ColorRect
var hud: Hud
var sfx: Snd
var place: Place
var places := {}                      # 읽어 둔 장소
var folk := {}                        # 이름 → Person
var cast: Array[Person] = []          # 지금 장소에 있는 사람
var props: Node3D
var eye_light: OmniLight3D
var key_light: OmniLight3D            # 말하는 사람의 얼굴에만 닿는 약한 빛
var key_on: Person
var key_e := 0.0
var act: Act

# 나
var feet := Vector3.ZERO
var eye_y := 0.0
var yaw := 0.0
var pitch := 0.0
var vel := Vector2.ZERO
var bob := 0.0
var walked := 0.0
var sway := 0.0
var free := false                     # 걷고 누를 수 있다
var still := false                    # 고개만 돌린다
var seat: Variant = null              # 앉은 자리: {at, yaw, lim}
var led := false                      # 장면이 고개를 돌린다
var led_look: Variant = null
var led_sec := 0.5
var _lv := Vector2.ZERO
var fov_to := FOV
var fov := FOV
var shake := 0.0
var crouch := 0.0
var doors := {}                       # 이름 → Door

var spots := {}                       # 이름 → {at, r, label, reach, far, on}
var goals: Array = []
var goal_at := 0.0
var hover := ""
var carry: Node3D                     # 손에 든 것
var carry_xf := Transform3D()
var carry_k := 0.0
var box: Node3D:                      # 두 팔로 안은 상자
	set(v):
		if box and v != box and arms:
			arms.release(box, 0.6)
		box = v
		if box and arms:
			arms.hold(box, Transform3D(Basis(), BOX_OFF), "two")
var lifting: Node3D                   # 바닥에서 들어 올리는 중인 상자. 두 손이 내 쪽 모서리를 잡고 따라간다
const BOX_OFF := Vector3(0, -0.60, -0.40)
var arms: Hands                       # 내 손 (hands.gd)
var _arm_l := -1

var mood_now := {}
var _zone_k := -1.0
var _zone := ""
var air: Air                         # 장소 소리
var pocket := false                  # 주머니에 열쇠가 있다. 걸을 때 짤랑거린다
var _nth := 0
var log_on := false
var logs: Array = []
var steps_on := true
var player_name := ""
var save := {}

static var boot := ""                 # 처음 화면을 거치지 않고 시작할 자리

# ---------- 켜기 ----------
var _args := {}
var _th: Thread
var _todo: Array = []
var tod := 0.0                       # 시계가 가리키는 때 (자정부터 초)
var hands: Array = []                # [바늘, 한 바퀴 도는 초]
var _done := {}                       # 경로 → Node3D
var _mx := Mutex.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	log_on = _args.has("auto") or _args.has("log")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.BLACK
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	add_child(env)
	cam = Camera3D.new()
	cam.near = 0.03
	cam.far = 160.0
	cam.fov = FOV
	cam.cull_mask = 0xFFFFF & ~MIRROR
	add_child(cam)
	arms = Hands.new().setup(Place.read("res://se/people/me.glb", true))
	arms.g = self
	add_child(arms)
	eye_light = OmniLight3D.new()
	eye_light.light_color = Color(0.86, 0.95, 1.0)
	eye_light.omni_range = 4.0
	eye_light.omni_attenuation = 1.0
	eye_light.light_specular = 0.0
	eye_light.light_cull_mask = 0xFFFFF & ~DARK
	add_child(eye_light)
	key_light = OmniLight3D.new()
	key_light.omni_range = 2.6
	key_light.omni_attenuation = 1.0
	key_light.light_specular = 0.0
	key_light.light_energy = 0.0
	key_light.visible = false
	key_light.light_cull_mask = 8 | 16 | 128 | 512 | 2048
	add_child(key_light)
	sfx = Snd.new()
	sfx.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sfx)
	air = Air.new()
	air.g = self
	add_child(air)
	var cl := CanvasLayer.new()
	add_child(cl)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/post.gdshader")
	post.material = pm
	cl.add_child(post)
	hud = Hud.new()
	hud.setup(_font("Regular"), _font("Medium"), _font("SemiBold"))
	if _args.has("auto") or _args.has("shots") or _args.has("pages") or _args.has("keys"):
		hud.settings = ""
	hud.load_settings()
	hud.black = 1.0
	cl.add_child(hud)
	hud.pen_hand = PenHand.new().setup(self)
	add_child(hud.pen_hand)
	hud.started.connect(start)
	hud.changed.connect(_settings)
	_settings()
	hud.to_title.connect(func(): boot = ""; get_tree().paused = false; get_tree().reload_current_scene())
	get_viewport().size_changed.connect(_fit)
	_fit()
	if _args.has("savedir") or _args.has("auto") or _args.has("shots") or _args.has("pages") or _args.has("keys"):
		Keep.dir = _args.get("savedir", "")
	else:
		_fit_window()
	var back := boot.begins_with("again:")          # 붙잡혀서 그 시각으로 되돌아가는 참이다
	hud.busy_t = "다시 세 시" if back else "불러오는 중"
	await get_tree().process_frame
	await get_tree().process_frame
	# 셰이더는 여기서 먼저 만들어 둔다 (읽는 일꾼과 겹치지 않게)
	PS1.convert(StandardMaterial3D.new())
	PS1.convert(StandardMaterial3D.new(), true)
	_want(["res://se/place/props.glb"])
	if not back:                              # 복도로 바로 돌아갈 때는 골목과 버스를 기다리지 않는다
		_want(Place.files("alley") + Place.files("bus"))
	for p in ["isul", "taeo", "lord"] if back else ["clerk", "bae", "isul", "taeo"]:
		_want(["res://se/people/%s.glb" % p])
	_want(Place.files("villa") + [Outside.file("night")])
	_act(0)
	props = await fetch("res://se/place/props.glb")
	if _args.has("auto"):
		var au: Node = load("res://game/dev/auto.gd").new()
		add_child(au)
		au.setup(self, _args)
	if _args.has("keys"):
		var ky: Node = load("res://game/dev/keys.gd").new()
		ky.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(ky)
		ky.setup(self, _args)
	if _args.has("pages"):
		var pg: Node = load("res://game/dev/pages.gd").new()
		add_child(pg)
		pg.setup(self, _args)
	if _args.has("shots"):
		var sh: Node = load("res://game/dev/shots.gd").new()
		add_child(sh)
		sh.setup(self, _args)
		return
	if back:
		var b1 := boot
		boot = ""
		start(b1)
		return
	if boot != "" or _args.has("at"):
		var b: String = boot if boot != "" else _args["at"]
		boot = ""
		hud.busy_t = ""
		start("at:" + b)
		return
	await enter("alley")
	title_on()

static func _font(w: String) -> FontFile:
	var f := load("res://fonts/IBMPlexSansKR-%s.ttf" % w) as FontFile
	f.generate_mipmaps = false
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
	return f

# 처음 화면: 골목 끝 무상빌라를 올려다본다
func title_on() -> void:
	hud.busy_t = ""
	hud.slots = {"auto": true} if not Keep.read("auto").is_empty() else {}
	hud.title = true
	hud.page = 0
	feet = Vector3(0.2, 0.0, 5.5)
	feet = place.ground(feet)
	eye_y = feet.y
	yaw = 0.035
	pitch = 0.157
	still = true
	fov_to = 44.0
	fov = 44.0
	sfx.bed({"night": -8.0, "wind": -10.0}, 3.0)
	var tw := create_tween()
	tw.tween_property(hud, "black", 0.0, 1.6)

func start(slot: String) -> void:
	hud.title = false
	fov_to = FOV
	fov = FOV
	still = false
	hud.black = 1.0
	var from := ""
	if slot == "auto":
		save = Keep.read("auto")
		from = save.get("at", "")
		player_name = save.get("name", "")
	elif slot.begins_with("again:"):
		from = slot.substr(6)
		save = kept
		player_name = save.get("name", "")
	elif slot.begins_with("at:"):
		from = slot.substr(3)
	else:
		save = {}
	if save.is_empty() and from != "" and _args.has("put"):          # 확인용: 앞에서 고른 것을 정해 두고 시작한다 --put=mom,isul
		for k in String(_args["put"]).split(","):
			save[k] = true
	if save.get("put", {}).is_empty() and from != "":          # 확인용: 물건 자리와 잃은 것 --spots=clock:bath1,photo:closet2 --lost=clock
		if _args.has("spots"):
			save["put"] = {}
			for q in String(_args["spots"]).split(","):
				save["put"][q.get_slice(":", 0)] = q.get_slice(":", 1)
		if _args.has("lost"):
			save["lost"] = Array(String(_args["lost"]).split(","))
	gray = save.get("color", false)
	gray_k = 0.0
	while _args.has("auto") and _todo.size():          # 찍을 때마다 때가 같게
		await get_tree().process_frame
	_play(from)

# 이야기의 차례. 저장한 자리(STEPS)가 있는 장면부터 끝까지 잇는다
static var ACTS: Array = ["day0", "night1", "day2", "night2", "day3", "night3", "day4", "night4", "day5", "deep", "night5", "day6", "night6", "day7", "night7", "ending"].filter(func(a): return ResourceLoader.exists("res://game/%s.gd" % a))
var _acts := {}
var jump := ""

func _act(i: int) -> void:
	if not _acts.has(i):
		var a: Act = load("res://game/%s.gd" % ACTS[i]).new()
		a.process_mode = Node.PROCESS_MODE_PAUSABLE
		a.name = ACTS[i]
		add_child(a)
		a.setup(self)
		_acts[i] = a
	act = _acts[i]

# 붙잡혔다. 이 밤에 있던 일을 모두 지우고 at에서 다시 시작한다. 부른 쪽은 여기서 끝난다
static var kept := {}
func again(at: String) -> void:
	note("== 다시 " + at)
	kept = save.duplicate(true)
	boot = "again:" + at
	get_tree().reload_current_scene.call_deferred()

func _play(from: String) -> void:
	var i := 0
	for k in ACTS.size():
		if from.get_slice(".", 0) in load("res://game/%s.gd" % ACTS[k]).STEPS:
			i = k
	while i < ACTS.size():
		_act(i)
		await act.run(from)
		from = jump                     # 다른 장면으로 건너뛴다 (장부를 비워 두면 '빈방')
		jump = ""
		i += 1
		if from != "":
			for k in ACTS.size():
				if from.get_slice(".", 0) in load("res://game/%s.gd" % ACTS[k]).STEPS:
					i = k
	finish()

# 이야기가 끝났다. 처음 화면으로 돌아간다
func finish() -> void:
	note("== 끝")
	if _args.has("auto"):
		get_tree().quit()
		return
	boot = ""
	get_tree().reload_current_scene()

func store(at: String) -> void:
	save["at"] = at
	save["name"] = player_name
	Keep.write("auto", save)
	if _args.has("keepall"):               # 점검용: 저장한 자리마다 따로 남긴다
		Keep.write("s%02d_%s" % [logs.size(), at], save)

func note(t: String) -> void:
	if log_on:
		print("[%6.1f] %s" % [hud.clock, t])
	logs.append(t)

# ---------- 창 ----------
func _fit_window() -> void:
	var w := get_window()
	if w.mode != Window.MODE_WINDOWED or DisplayServer.get_name() == "headless":
		return
	var r := DisplayServer.screen_get_usable_rect(w.current_screen)
	var k := maxi(1, mini(r.size.x / 320, (r.size.y - 40) / 240))
	w.min_size = Vector2i(640, 480)
	w.size = Vector2i(320, 240) * k
	w.position = r.position + Vector2i((r.size.x - w.size.x) / 2, maxi(32, (r.size.y - w.size.y) / 2))

# 3D는 세로 480줄로 그려서 창에 맞춰 늘린다
func _fit() -> void:
	var k := maxi(1, mini(get_window().size.x / 320, get_window().size.y / 240))
	get_viewport().scaling_3d_scale = clampf(float(_args.get("rl", "480")) / (240.0 * k), 0.25, 2.0)

func _toggle_full() -> void:
	var w := get_window()
	if w.mode == Window.MODE_FULLSCREEN:
		w.mode = Window.MODE_WINDOWED
		_fit_window()
	else:
		w.mode = Window.MODE_FULLSCREEN

# ---------- 읽기: 일꾼 하나가 차례대로 읽는다 ----------
func _want(paths: Array) -> void:
	_mx.lock()
	for p in paths:
		if not p in _todo and not _done.has(p):
			_todo.append(p)
	_mx.unlock()
	if _th == null or not _th.is_alive():
		if _th:
			_th.wait_to_finish()
		_th = Thread.new()
		_th.start(_work)

func _work() -> void:
	while true:
		_mx.lock()
		var p: String = _todo[0] if _todo.size() else ""
		_mx.unlock()
		if p == "":
			return
		var t0 := Time.get_ticks_msec()
		var n := Place.read(p, p.contains("/people/"))
		_mx.lock()
		_todo.erase(p)
		_done[p] = n
		_mx.unlock()
		if log_on:
			print("[읽기] %s %d ms" % [p.get_file(), Time.get_ticks_msec() - t0])

func fetch(p: String) -> Node3D:
	if not _done.has(p):
		_want([p])
	while true:
		_mx.lock()
		var ok := _done.has(p)
		_mx.unlock()
		if ok:
			return _done[p]
		await get_tree().process_frame
	return null

func _exit_tree() -> void:
	_mx.lock()
	_todo.clear()
	_mx.unlock()
	if _th:
		_th.wait_to_finish()
	for n in _done.values() + places.values() + folk.values():
		if is_instance_valid(n) and not (n as Node).is_inside_tree() and (n as Node).get_parent() == null:
			(n as Node).free()

# ---------- 장소 ----------
func enter(k: String) -> void:
	if place and place.key == k:
		return
	leave()
	if not places.has(k):
		var ms := []
		for f in Place.files(k):
			ms.append(await fetch(f))
		var pl := Place.new()
		pl.build(k, ms)
		places[k] = pl
		if pl.outside:
			pl.outside.add("night", await fetch(Outside.file("night")))
			pl.outside.set_time("night")
	place = places[k]
	add_child(place)
	air.enter(place)
	_zone = ""
	_mood(true)

# 시계들을 한 시각에 맞춘다. 그 뒤로는 실제 시간만큼 바늘이 간다
func clocks(names: Array, h: int, m: int) -> void:
	tod = h * 3600.0 + m * 60.0 + 14.0
	hands.clear()
	for n in names:
		for e in [["HAND_H*", 43200.0], ["HAND_M*", 3600.0], ["HAND_S*", 60.0]]:
			for o in place.find(n).find_children(e[0], "", true, false):
				hands.append([o, e[1]])
	_hands()

func _hands() -> void:
	var s := floorf(tod)
	for e in hands:
		(e[0] as Node3D).rotation = Vector3(0, 0, -fmod(s, e[1]) / e[1] * TAU)

func leave() -> void:
	hands.clear()
	arms.clear()
	for p in cast:
		remove_child(p)
	cast.clear()
	spots.clear()
	for d in doors.values():
		d.reset()
	doors.clear()
	goals = []
	crouch = 0.0
	lifting = null
	sfx.hush_near()
	air.leave()
	sfx.cut_air(false, 0.5)
	seat = null
	bus_run = 0.0
	if place:
		remove_child(place)
		place = null

# 앉는다. to는 일어서면 설 자리 (걷는 키를 누르면 일어선다)
func sit(at: Vector3, to: Vector3, y: float, lim: float) -> void:
	seat = {"at": at, "to": to, "yaw": y, "lim": lim, "k": 0.0}

func door(id: String, nodes: Array, hinge: Vector3, width: Vector3, ang: float) -> Door:
	doors[id] = Door.new().setup(self, id, nodes, hinge, width, ang)
	return doors[id]

# 얼굴이 어둠에 묻히지 않게 약한 빛을 비춘다 (벽에는 닿지 않는다)
func lit(p: Person, e := 0.35, c := Color(0.86, 0.92, 0.80)) -> void:
	key_on = p
	key_e = e
	key_light.light_color = c

# 사람을 세운다. k가 "clerk#2"처럼 번호가 붙으면 같은 모델을 하나 더 만든다
func bring(k: String, at: Vector3, y: float) -> Person:
	if not folk.has(k):
		var n := await fetch("res://se/people/%s.glb" % k.get_slice("#", 0)) if not k.contains("#") else Place.read("res://se/people/%s.glb" % k.get_slice("#", 0), true)
		var p := Person.new()
		p.setup(self, k, n, 8)
		folk[k] = p
	var q: Person = folk[k]
	if not q in cast:
		cast.append(q)
		add_child(q)
	q.pose = "idle"
	q.lift = 0.0
	q.eyes_on = null
	q.solid = true
	q.gap = 0.42
	q.visible = true
	q.follow = true
	q.scale = Vector3.ONE
	q.step_snd = ""
	q.cloth = -12.0 if k != "lord" else -60.0
	q.keys = k.begins_with("bae")
	q.rail = false
	q.held = null
	q.auto_layer = false
	for sd in ["L", "R"]:
		q.arm[sd] = [0.0, 0.0, Vector3.ZERO]
	q.hand_to.clear()
	q.wave = 0.0
	q.palm = 0.0
	q.stoop = 0.0
	q.talk = 0.0
	q.set_layer(8)
	q.put(at, y)
	return q

func send_off(p: Person) -> void:
	if p in cast:
		cast.erase(p)
		remove_child(p)

func prop(n: String) -> Node3D:
	var o: Node3D = (props.find_child(n, true, false) as Node3D).duplicate()
	o.transform = Transform3D()
	return o

static func layers(n: Node, l: int) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).layers = l
	for x in n.find_children("*", "MeshInstance3D", true, false):
		(x as MeshInstance3D).layers = l

# 여기가 어디인가: 분위기와 발소리가 달라진다
func zone_at(p: Vector3) -> String:
	if place == null:
		return ""
	if place.key == "bus":
		return "bus"
	if place.key.begins_with("alley"):
		if p.x < -2.95 and p.z > 8.6 and p.z < 15.6:
			return "store"
		if place.key == "alley":
			return "alley_night"
		return "laundry" if p.x > 2.98 and p.z > 1.3 and p.z < 7.1 else place.key
	if place.key == "basement" and p.z < -24.97 and p.x > 2.6 and p.x < 6.1 and place.parts.has("room402"):
		return "room402"
	if place.key != "villa":
		return place.key
	if p.y > 7.9 and p.z < -0.02 and p.x > 3.4 and p.x < 6.8:
		return "room402"
	if p.y > 7.9 and p.z < -0.02 and p.z > -7.2:
		if p.x < 3.4 and place.parts.has("room401"):
			return "room401"
		if p.x > 6.8 and place.parts.has("room403"):
			return "room403"
	if p.y > 5.3 and p.y < 7.6 and p.z < -0.02 and p.x > 3.4 and p.x < 6.8 and place.parts.has("room302"):
		return "room302"
	if p.y < 1.0 and p.x > 6.8 and p.z < -0.05:
		return "office"
	return "villa"

const MOOD_OF := {"office": "villa"}
const PLAYER_LAYER := {"room402": 16, "room401": 128, "room403": 512, "room302": 2048}

func _mood(now := false) -> void:
	var z := zone_at(feet)
	if z == "":
		return
	if z != _zone or now:
		var m := Mood.of(MOOD_OF.get(z, z))
		var part: String = {"store": place.parts.keys()[0], "laundry": place.parts.keys()[0], "office": "villa"}.get(z, z)
		m["_hemi"] = place.hemis[part]
		if z in ["store", "laundry"] and place.key != "alley":      # 낮에는 가게 안의 사람까지 골목의 낮빛을 다 받지 않는다
			m["face"] = 0.62
		if z in dark_zones:
			m["_hemi"] = [m["_hemi"][0] * 0.16, m["_hemi"][1] * 0.12]
			m["eye"] = 0.10
		if z == "room402" and room_dark:
			m["_hemi"] = [m["_hemi"][0] * 0.16, m["_hemi"][1] * 0.12]
			m["eye"] = 0.10
		if z == "villa" and hall_dark > 0.0:
			m["_hemi"] = [(m["_hemi"][0] as Vector3).lerp(Vector3(0.095, 0.120, 0.160), hall_dark), (m["_hemi"][1] as Vector3).lerp(Vector3(0.040, 0.045, 0.055), hall_dark)]
			m["eye"] = lerpf(float(m["eye"]), 0.11, hall_dark)
		if sun > 0.0 and place.key == "villa":      # 창으로 낮빛이 든다
			var up: Vector3 = Vector3(0.50, 0.53, 0.54).lerp(Vector3(0.50, 0.40, 0.33), 1.0 if sun < 0.6 else 0.0) * (1.45 if z != "villa" else 1.35)
			m["_hemi"] = [(m["_hemi"][0] as Vector3) + up * sun, (m["_hemi"][1] as Vector3) + up * sun * 0.55]
			m["eye"] = float(m["eye"]) * (1.0 - 0.7 * sun)
		if z == "office":
			m["_hemi"] = [m["_hemi"][0] * Vector3(1.5, 1.25, 0.95), m["_hemi"][1] * Vector3(1.5, 1.25, 0.95)]
		mood_from = mood_now if not mood_now.is_empty() and not now else m
		mood_to = m
		mood_k = 1.0 if now else 0.0
		_zone = z
		_apply_mood()

var mood_from := {}
var mood_to := {}
var mood_k := 1.0

func _apply_mood() -> void:
	var o := {}
	for k in mood_to:
		var a: Variant = mood_from.get(k, mood_to[k])
		var b: Variant = mood_to[k]
		if k == "_hemi":
			o[k] = [(a[0] as Vector3).lerp(b[0], mood_k), (a[1] as Vector3).lerp(b[1], mood_k)]
		elif b is float and a is float:
			o[k] = lerpf(a, b, mood_k)
		elif k in ["fog", "lo", "hi"]:
			var r := []
			for i in (b as Array).size():
				r.append(lerpf(a[i], b[i], mood_k))
			o[k] = r
		else:
			o[k] = b
	mood_now = o
	Mood.apply(o, post.material)
	var pm := post.material as ShaderMaterial
	pm.set_shader_parameter("dread", dread)
	pm.set_shader_parameter("lift", hud.lift())
	var gk := 1.0 if gray else gray_k
	if gk > 0.0:                             # 색깔을 냈다: 끝까지 흑백이다
		pm.set_shader_parameter("film_sat", lerpf(float(pm.get_shader_parameter("film_sat")), 0.0, gk))
		pm.set_shader_parameter("film_lo", (pm.get_shader_parameter("film_lo") as Vector3).lerp(Vector3.ONE * 0.96, gk))
		pm.set_shader_parameter("film_hi", (pm.get_shader_parameter("film_hi") as Vector3).lerp(Vector3.ONE, gk))
		pm.set_shader_parameter("gray", 1.0 if gray else 0.0)
	else:
		pm.set_shader_parameter("gray", 0.0)
	RenderingServer.global_shader_parameter_set("hemi_sky", o["_hemi"][0])
	RenderingServer.global_shader_parameter_set("hemi_ground", o["_hemi"][1])
	eye_light.light_energy = float(o["eye"])
	eye_light.visible = eye_light.light_energy > 0.0

# 설정한 소리 크기와 밝기
func _settings() -> void:
	sfx.volumes(hud.vol["all"], hud.vol["voice"], hud.vol["fx"])
	(post.material as ShaderMaterial).set_shader_parameter("lift", hud.lift())

# ---------- 프레임 ----------
func _process(delta: float) -> void:
	if get_tree().paused != hud.pause:
		get_tree().paused = hud.pause
	_mouse()
	if hud.pause:
		return
	dt = minf(delta, 0.1)
	sway += dt
	if place:
		_move(dt)
	if place:
		_mood()
		if mood_k < 1.0:
			mood_k = minf(1.0, mood_k + dt / 0.7)
			_apply_mood()
		place.near(feet + Vector3(0, EYE, 0))
		if place.outside:
			place.outside.peek(cam, place)
		for d in doors.values():
			d.tick(dt)
		for p in cast:
			if p.auto_layer:
				p.layer_to(PLAYER_LAYER.get(zone_at(p.at + Vector3.UP * 0.2), 8))
			if p.visible:
				p.tick(dt)
	var was := int(tod)
	tod = fmod(tod + dt, 86400.0)
	if int(tod) != was:
		_hands()
	_camera(dt)
	_find()
	_jar()
	air.tick(dt)
	ticked.emit()

func _held(a: Key, b: Key) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)

var auto_in := Vector2.ZERO            # 자동 놀이가 대신 누르는 방향키
var speed_k := 1.0                   # 쫓기는 장면에서는 저절로 뛴다
var running := false
var auto_run := false                # 자동 놀이가 달리게 할 때
var keys_led := false                 # 고개는 장면이 돌리지만 누를 수는 있다
var led_on := ""                    # 시선이 고정된 동안 누를 수 있는 단 하나
var room_dark := false
var dark_zones: Array = []            # 불이 꺼진 방 (402호 말고)
var sun := 0.0                        # 빌라에 드는 낮빛 (0 밤 ~ 1 한낮)
var gray := false                     # 색깔을 낸 뒤
var gray_k := 0.0                     # 색이 빠지는 동안
var dread := 0.0                      # 가장자리가 어두워지는 정도
var keep_color: Variant = null        # 흑백 화면에서 색이 남는 것 [자리, 반지름]
var hall_dark := 0.0                  # 빌라의 불이 모두 꺼진 만큼

func can_walk() -> bool:
	return free and not still and not hud.blocking() and not led

func _move(delta: float) -> void:
	var inp := Vector2.ZERO
	if can_walk():
		inp.x = float(_held(KEY_D, KEY_RIGHT)) - float(_held(KEY_A, KEY_LEFT))
		inp.y = float(_held(KEY_S, KEY_DOWN if hud.picks.is_empty() else KEY_S)) - float(_held(KEY_W, KEY_UP if hud.picks.is_empty() else KEY_W))
		inp += auto_in
	running = (Input.is_physical_key_pressed(KEY_SHIFT) or auto_run) and inp.length() > 0.1
	var sp := RUN_SPEED if running else WALK_SPEED
	if speed_k > 1.0:
		sp = maxf(sp, 1.45 * speed_k)
	vel = vel.lerp(inp.limit_length(1.0).rotated(-yaw) * sp, 1.0 - exp(-delta * 8.0))
	if led:
		_steer(delta)
	if seat != null:
		if seat.get("hold", false) and not led:          # 고개가 도는 만큼이 서서히 좁아지는 때
			_within()
		_rise(inp, delta)
	if seat != null or place == null:
		vel = Vector2.ZERO
		return
	if vel.length() > 0.01:
		var from := feet
		feet = place.step(feet, Vector3(vel.x, 0, vel.y) * delta)
		_apart()
		var d := Vector2(feet.x - from.x, feet.z - from.z).length()
		walked += d
		var b0 := bob
		bob += d / lerpf(0.66, 0.98, clampf((d / maxf(delta, 0.001) - WALK_SPEED) / (RUN_SPEED - WALK_SPEED), 0.0, 1.0))
		if int(bob) != int(b0) and steps_on:
			_footstep()
	else:
		_back_off(delta)
	eye_y = lerpf(eye_y, feet.y, 1.0 - exp(-delta * 11.0))

# 가만히 서 있어도, 바짝 다가오는 사람에게서는 물러선다 (gap을 넓혀 둔 사람만)
func _back_off(delta: float) -> void:
	for p in cast:
		if p.gap > 0.5 and p.visible and absf(p.at.y - feet.y) < 1.0:
			var d := Vector3(feet.x - p.at.x, 0, feet.z - p.at.z)
			if d.length() < p.gap and d.length() > 0.001:
				var from := feet
				# 복도를 따라 물러선다
				feet = place.step(feet, Vector3(signf(d.x) * minf(p.gap - d.length(), delta * 1.6), 0, (0.98 - feet.z) * minf(1.0, delta * 2.0)))
				var w := Vector2(feet.x - from.x, feet.z - from.z).length()
				walked += w
				var b0 := bob
				bob += w / 0.62
				if int(bob) != int(b0) and steps_on:
					_footstep()

# 앉아 있다가 걷는 키를 누르면 일어선다
func _rise(inp: Vector2, delta: float) -> void:
	if not seat.has("to") or (seat["k"] == 0.0 and inp.length() < 0.5):
		return
	if seat["k"] == 0.0:
		seat["from"] = seat["at"]
		seat.erase("lim")
		sfx.play("cloth", -18.0)
	seat["k"] = minf(1.0, seat["k"] + delta / 0.8)
	var k := smoothstep(0.0, 1.0, seat["k"])
	seat["at"] = (seat["from"] as Vector3).lerp(seat["to"] + Vector3(0, EYE, 0), k) + Vector3(0, 0.03 * sin(k * PI), 0)
	if seat["k"] >= 1.0:
		feet = place.ground(seat["to"])
		eye_y = feet.y
		seat = null

# 사람과 겹치지 않는다
func _apart() -> void:
	for p in cast:
		if p.solid and p.visible and absf(p.at.y - feet.y) < 1.0:
			var d := Vector3(feet.x - p.at.x, 0, feet.z - p.at.z)
			if d.length() < p.gap and d.length() > 0.001:
				feet = place.step(feet, d.normalized() * (p.gap - d.length()))

func _footstep() -> void:
	match zone_at(feet):
		"alley_night": sfx.play("step_road", -15.0, null, "Out")
		"store": sfx.play("step_floor", -14.0)
		"bus": sfx.play("step_floor", -17.0, null, "", 0.92)
		"room402", "room401", "room403", "room302", "home": sfx.play("step_floor", -18.0, null, "", 0.9)
		"alley_day", "alley_morning", "roof_sunset", "roof_dawn": sfx.play("step_road", -15.0, null, "Out")
		"laundry": sfx.play("step_floor", -14.0)
		"basement": sfx.play("step_road", -14.0, null, "Hall", 0.92)
		"office": sfx.play("step_floor", -14.0)
		_:
			sfx.play("step_stair" if feet.x < -0.1 else "step_shoe", -12.0 if feet.x < -0.1 else -13.0, null, "Hall")
	_nth += 1
	sfx.play("rustle", -17.0 if _nth % 2 else -21.0)
	if pocket and _nth % 3 == 0 and not zone_at(feet).begins_with("room"):
		sfx.play("pocket", -23.0)

func _basis() -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, 0))

func eye() -> Vector3:
	if seat != null:
		return seat["at"]
	return Vector3(feet.x, eye_y + EYE - crouch, feet.z)

func _camera(delta: float) -> void:
	var b := _basis()
	var k := clampf(vel.length() / 1.0, 0.0, 1.0)
	var p := eye() + b * Vector3(sin(sway * 0.9) * 0.003, sin(sway * 1.6) * 0.003 + sin(bob * TAU) * 0.011 * k, 0)
	if bus_run > 0.0:
		p += Vector3(0, 0.0026 * sin(sway * 11.0) * sin(sway * 1.7), 0) * bus_run
	b = b * Basis(Vector3.BACK, sin(bob * PI) * 0.004 * k)
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 1.6)
		b = b * Basis(Vector3.RIGHT, sin(sway * 41.0) * 0.012 * shake * shake)
	if act and hover_free():
		lean_k = lerpf(lean_k, arms.lean, 1.0 - exp(-delta * (9.0 if arms.lean > lean_k else 5.0)))
	else:
		lean_k = 0.0
	p += b * Vector3(0, 0, -1) * lean_k
	cam.transform = Transform3D(b, p)
	fov = lerpf(fov, fov_to, 1.0 - exp(-delta * 4.0))
	cam.fov = fov
	eye_light.position = p + Vector3(0, -0.15, 0)
	var ke := key_e if key_on and key_on in cast else 0.0
	key_light.light_energy = lerpf(key_light.light_energy, ke, 1.0 - exp(-delta * 3.0))
	key_light.visible = key_light.light_energy > 0.004
	if ke > 0.0:
		var ky := key_on.eye_pos()
		var kd := (p - ky).normalized()
		key_light.position = ky + kd * 0.75 + kd.cross(Vector3.UP).normalized() * 0.45 + Vector3(0, 0.35, 0)
	sfx.ear.global_transform = Transform3D(b.orthonormalized(), p)
	if carry:
		carry_k = move_toward(carry_k, 1.0, delta / 0.35)
		var e := 1.0 - pow(1.0 - carry_k, 3.0)
		var sw := Vector3(sin(bob * PI) * 0.006, absf(sin(bob * PI)) * 0.007, 0) * k + Vector3(0, sin(sway * 1.3) * 0.002, 0)
		carry.global_transform = cam.transform * Transform3D(Basis(), Vector3(0, -0.22 * (1.0 - e), 0) + sw) * carry_xf
	if box:
		box.global_transform = box_at()
	var th: Node3D = carry if carry else (box if box else lifting)
	arms.jog = move_toward(arms.jog, 1.0 if (running or speed_k > 1.0) and vel.length() > 1.6 and act and hud.paper.is_empty() else 0.0, delta / 0.35)
	arms.step_ph = bob * PI
	arms.tick(delta, cam.transform, cam.transform.affine_inverse() * (Transform3D(Basis(Vector3.UP, yaw), th.global_position) if th == lifting else th.global_transform) if th else Transform3D())
	if arms.visible:
		var al: int = PLAYER_LAYER.get(zone_at(feet), 8)
		if al != _arm_l:
			_arm_l = al
			arms.layer(al)

var bus_run := 0.0

# 흑백 화면에서 유리병 안에만 색이 남는다
func _jar() -> void:
	var pm := post.material as ShaderMaterial
	var r := Vector4.ZERO
	if gray and keep_color != null and not cam.is_position_behind(keep_color[0]):
		var c: Vector3 = keep_color[0]
		var sz := Vector2(320, 240)
		var a := cam.unproject_position(c) / sz
		var b := cam.unproject_position(c + cam.global_basis.x * float(keep_color[1])) / sz
		var u := cam.unproject_position(c + cam.global_basis.y * float(keep_color[2])) / sz
		r = Vector4(a.x, a.y, absf(b.x - a.x), absf(u.y - a.y))
	pm.set_shader_parameter("keep", r)

# 몸을 기울여도 되는 때: 앉아 있거나 머리가 어딘가에 붙은 장면이 아니다
var lean_k := 0.0
func hover_free() -> bool:
	return seat == null and speed_k <= 1.0

# 두 팔로 안은 상자의 자리
func box_at() -> Transform3D:
	var yb := Basis(Vector3.UP, yaw)
	return Transform3D(yb, cam.position + yb * (BOX_OFF + Vector3(0, absf(sin(bob * PI)) * 0.006 * clampf(vel.length(), 0.0, 1.0), 0)))

# 고개를 볼 곳으로 부드럽게
func _steer(delta: float) -> void:
	if led_look == null:
		return
	var t: Vector3 = led_look.call() if led_look is Callable else led_look
	var d := t - eye()
	var wy := atan2(-d.x, -d.z)
	var wp := atan2(d.y, Vector2(d.x, d.z).length())
	var o := 2.0 / led_sec
	for i in 4:
		var h := delta / 4.0
		_lv.x = clampf(_lv.x + (o * o * wrapf(wy - yaw, -PI, PI) - 1.8 * o * _lv.x) * h, -3.2, 3.2)
		yaw += _lv.x * h
		_lv.y += (o * o * (wp - pitch) - 1.9 * o * _lv.y) * h
		pitch += _lv.y * h
	yaw = wrapf(yaw, -PI, PI)

func lead(look: Variant, sec := 0.6) -> void:
	if not led:
		_lv = Vector2.ZERO
	led = true
	led_look = look
	led_sec = sec

func unlead() -> void:
	led = false

func turn(d: Vector2) -> void:
	yaw = wrapf(yaw - d.x, -PI, PI)
	pitch = clampf(pitch - d.y, -1.35, 1.25)
	if seat != null and seat.has("lim"):
		var off := wrapf(yaw - float(seat["yaw"]), -PI, PI)
		var over := absf(off) - float(seat["lim"]) - float(seat.get("give", 0.0))
		if over > 0.0:
			seat["push"] = float(seat.get("push", 0.0)) + over
			seat["side"] = signf(off)
		_within()

# 앉거나 문 앞에 섰을 때 고개가 도는 만큼. lo와 hi는 아래와 위로 보는 끝
func _within() -> void:
	var c: float = seat["yaw"]
	var lim := float(seat["lim"]) + float(seat.get("give", 0.0))
	yaw = wrapf(c + clampf(wrapf(yaw - c, -PI, PI), -lim, lim), -PI, PI)
	pitch = clampf(pitch, float(seat.get("lo", -1.0)), float(seat.get("hi", 0.7)))

# ---------- 누를 것 ----------
# at: 자리(Vector3), Node3D, 또는 Callable. far: 할 일일 때 보이는 거리
func spot(id: String, at: Variant, label: String, reach := REACH, r := 0.12, far := 8.0) -> void:
	spots[id] = {"at": at, "label": label, "reach": reach, "r": r, "far": far, "on": true}

func unspot(id: String) -> void:
	spots.erase(id)

func spot_at(id: String) -> Vector3:
	var a: Variant = spots[id]["at"]
	if a is Callable:
		return a.call()
	if a is Node3D:
		return (a as Node3D).global_position
	return a

func _find() -> void:
	hover = ""
	hud.marks = []
	hud.arrow = 0.0
	hud.label["visible"] = false
	var ok: bool = free and not hud.blocking() and (not led or keys_led)
	hud.dot = ok and not led
	if not ok:
		return
	var e := cam.global_position
	var best := 1e9
	var mid := Vector2(160, 120)
	var seen := {}
	for id in spots:
		var s: Dictionary = spots[id]
		if not s["on"]:
			continue
		if s.has("in") and zone_at(feet) != s["in"]:
			continue
		var p := spot_at(id)
		var d := e.distance_to(p)
		var goal: bool = id in goals
		var behind := cam.is_position_behind(p)
		var level := absf(p.y - e.y) < 2.4 or goal and d < 4.0
		if behind or not level:
			continue
		var sp := cam.unproject_position(p)
		var inside := Rect2(8, 8, 304, 224).has_point(sp)
		if (":" in id or s.has("behind")) and act.has_method("in_sight") and not act.in_sight(p):          # 벽 너머의 물건은 누를 수 없다
			if inside and goal and d < float(s["far"]):
				seen[id] = {"at": sp, "far": true, "goal": true}
			continue
		if d < float(s["reach"]):
			var rr := maxf(sp.distance_to(cam.unproject_position(p + cam.global_basis.x * float(s["r"]))), 15.0)
			var dd := sp.distance_to(mid)
			if dd < rr and dd < best:
				best = dd
				hover = id
		if inside and (d < float(s["reach"]) + 0.3 or (goal and d < float(s["far"]))):
			seen[id] = {"at": sp, "far": d >= float(s["reach"]), "goal": goal}
	for id in seen:
		seen[id]["on"] = id == hover
		hud.marks.append(seen[id])
	if led:
		hover = led_on if spots.has(led_on) else ""
		hud.marks = []
	elif hover != "":
		hud.label["visible"] = true
		hud.label["text"] = spots[hover]["label"]
	# 할 일이 등 뒤에 있으면 고개를 돌릴 쪽을 알려 준다 (한참 못 찾을 때만)
	if goals.size() and hud.clock - goal_at > 16.0 and not goals.any(func(q): return seen.has(q)):
		for q in goals:
			if spots.has(q) and spots[q]["on"]:
				var l := cam.global_transform.affine_inverse() * spot_at(q)
				if absf(l.x) > absf(l.z) * 0.5 or l.z > 0.0:
					hud.arrow = 1.0 if l.x > 0.0 else -1.0
				break

func press() -> void:
	if hover != "":
		var id := hover
		note("[누름] " + id + " (" + String(spots[id]["label"]) + ")")
		var lb := String(spots[id]["label"])
		if doors.has(id) and lb != "열쇠로 열기":               # 손잡이를 잡고 문이 움직이는 대로 따라간다
			var d: Door = doors[id]
			var p0: Vector3 = d.turned().affine_inverse() * spot_at(id)
			arms.do("pull", func(): return d.on_leaf(p0), "", d.sec * 0.86)
		else:
			arms.do(Hands.kind_of(lb), spot_at(id))
		act.act(id)

# ---------- 손 ----------
func take(n: Node3D, xf: Transform3D) -> void:
	carry = n
	carry_xf = xf
	carry_k = 0.0
	_cast(n, false)
	arms.hold(n, xf)

func drop() -> Node3D:
	var n := carry
	carry = null
	if n:
		_cast(n, true)
		arms.release(n)
	return n

# 손에 든 것은 그림자를 드리우지 않는다 (몸이 없어서 물건의 그림자만 바닥에 뜬다)
func _cast(n: Node3D, on: bool) -> void:
	for o in ([n] as Array) + n.find_children("*", "GeometryInstance3D", true, false):
		if o is GeometryInstance3D:
			if not on:
				if not o.has_meta("cast"):
					o.set_meta("cast", o.cast_shadow)
				o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif o.has_meta("cast"):
				o.cast_shadow = o.get_meta("cast")

# ---------- 입력 ----------
func _mouse() -> void:
	if _args.has("auto") or _args.has("shots"):
		return
	var want := Input.MOUSE_MODE_VISIBLE if hud.title or hud.pause or hud.picking() else Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != want:
		Input.mouse_mode = want

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and hud and not hud.title and hud.busy_t == "" and not _args.has("auto") and not _args.has("shots"):
		hud.pause = true

func _unhandled_input(ev: InputEvent) -> void:
	var key: bool = ev is InputEventKey and ev.pressed and not ev.echo
	if key and (ev.keycode == KEY_F11 or (ev.keycode == KEY_ENTER and ev.alt_pressed)):
		_toggle_full()
		return
	var esc: bool = key and ev.keycode == KEY_ESCAPE
	var lmb: bool = ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT
	if hud.title or hud.pause:
		if lmb:
			hud.click(get_viewport().get_mouse_position())
		elif esc:
			hud.back()
		return
	if esc:
		hud.pause = true
		return
	if hud.picks.size() and hud.paper.is_empty() and not act.waiting():
		if key:
			var n: int = ev.keycode - KEY_1 if ev.keycode < KEY_KP_0 else ev.keycode - KEY_KP_1
			if n >= 0 and n < hud.picks.size():
				hud.picked.emit(n)
				return
			if ev.keycode in [KEY_UP, KEY_DOWN]:
				hud.move_pick(-1 if ev.keycode == KEY_UP else 1)
				return
		if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			hud.move_pick(-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return
		if lmb or (key and (ev.physical_keycode == KEY_E or ev.keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE])):
			if hud.can_pick():
				hud.picked.emit(hud.pick_i)
			return
	if hud.picking():
		if lmb:
			hud.click(get_viewport().get_mouse_position())
		return
	if ev is InputEventMouseMotion and not led and hud.black < 0.9 and hud.paper.is_empty() and (free or still or seat != null):
		turn(ev.screen_relative * 0.0022 * hud.sens)
		return
	if key and ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		act.next()
		return
	if lmb or (key and (ev.physical_keycode == KEY_E or ev.keycode == KEY_E)):
		if act.next():                  # 하던 말을 넘긴다
			return
		if not hud.paper.is_empty() or hud.holding:
			act.act("paper")
		else:
			press()
