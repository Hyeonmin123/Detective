# 첫째 밤, 컵. 2시 50분에 깬다 → 복도에 다들 나와 서 있다 → 세 시부터 네 시까지 문을 보고 선다 → 없어진 컵을 장부에 적는다
extends Home

const STEPS := ["night1", "hour", "ledger"]
const STAND := Vector3(5.46, 8.1, 0.80)        # 402호 문 앞. 문간의 왼쪽이라 오른쪽으로 지나갈 자리가 있다
const DOOR := Vector3(5.80, 9.45, 0.0)
const KNOB := Vector3(6.175, 9.10, 0.055)      # 바깥 문고리

var isul: Person
var others: Array[Person] = []                 # 아래층에 서 있는 사람들
var lord: Lord
var skip := 0                                  # 확인용: hour.2라고 하면 한 시간의 둘째 토막부터 시작한다
var beat := ""                                 # 지금 벌어지는 일 (자동 놀이가 볼 곳을 고를 때 쓴다)
var made: Array[Node] = []                     # 이 밤에만 있는 것
var night_lamps: Array = []                    # 불이 꺼진 복도에 드는 창밖 빛 [등, 세기]

func time_now() -> Array:
	return [2, 50] if g.save.get("at", "") != "ledger" else [4, 0]

func run(from: String) -> void:
	var at := maxi(0, STEPS.find(from.get_slice(".", 0)))
	skip = int(from.get_slice(".", 1)) if from.contains(".") else 0
	for i in range(at, STEPS.size()):
		g.store(STEPS[i])
		g.note("== " + STEPS[i])
		await call(STEPS[i], i == at)
	await ending()

# ---------- 차리기 ----------
func set_up() -> void:
	hud.black = 1.0
	await g.enter("villa")
	villa_ready()
	hang_door()
	place_all()
	var beer: Node3D = add("Beer", Transform3D(Basis(Vector3.UP, 0.7), Vector3(5.86, 8.942, -5.42)), 4)
	beer.name = "BeerLeft"
	moon()
	fridge_near()

func add(n: String, xf: Transform3D, layer: int) -> Node3D:
	var o: Node3D = g.prop(n)
	g.add_child(o)
	g.layers(o, layer)
	o.global_transform = xf
	made.append(o)
	return o

func lamp(d: Dictionary, mask: int) -> Light3D:
	var l := Lamps.make(d)
	l.light_cull_mask = mask
	l.light_specular = 0.0
	g.place.add_child(l)
	made.append(l)
	return l

# 창으로 드는 바깥 빛. 방의 것은 늘 있고, 복도의 것은 불이 꺼지면 눈에 들어온다
func moon() -> void:
	lamp({"type": "spot", "color": "#93a9d6", "energy": 7.0, "pos": [5.10, 10.35, -6.95], "target": [5.05, 8.22, -4.6], "shadow": false, "range": 5.5, "decay": 1.1, "angle": 0.85, "penumbra": 1.0}, 4 | LIT)
	for p in [[2.5, 9.7, 6.2], [7.0, 9.7, 6.2]]:
		var l := lamp({"type": "omni", "color": "#8ea6d4", "energy": 4.4, "pos": p, "shadow": false, "range": 9.0, "decay": 0.8}, 1 | 8)
		night_lamps.append([l, l.light_energy])
		l.light_energy = 0.0

func glow(prefix: String, k: float) -> void:
	for m in g.place.mats(prefix):
		if not m.has_meta("e0"):
			m.set_meta("e0", m.get_shader_parameter("emission_energy"))
		m.set_shader_parameter("emission_energy", float(m.get_meta("e0")) * k)

var far_lamps: Array = []                      # [빛, 밝기, 층]

func far_dim(n: int, k: float) -> void:
	for q in far_lamps:
		if q[2] == n:
			q[0].light_energy = q[1] * k

# 복도에 나와 선 사람들. 아래층 사람은 멀리서 까만 뒷모습으로만 보인다
func neighbours() -> void:
	isul = await g.bring("isul", g.place.sole(Vector3(2.35, 8.1, 0.64)), 0.0)
	isul.follow = false
	isul.eyes_on = Vector3(2.35, 9.45, 0.0)
	isul.feel({"mouth_down": 0.25})
	isul.reach("L", 1.0, Vector3(0.025, 0.95, 0.13))
	isul.reach("R", 1.0, Vector3(-0.030, 0.97, 0.155))
	taeo = await g.bring("taeo", g.place.sole(Vector3(9.25, 8.1, 0.64)), 0.45)
	taeo.follow = false
	taeo.eyes_on = me
	taeo.reach("L", 0.0)
	taeo.reach("R", 0.0)
	taeo.held = null
	taeo.feel({"smile": 0.7, "eye_joy": 0.3})
	var moon_: Person = await g.bring("moon", g.place.sole(Vector3(5.8, 5.4, 0.64)), 0.0)
	moon_.follow = false
	others = [moon_]
	for q in [["bae", Vector3(2.35, 5.4, 5.96)], ["clerk", Vector3(9.25, 5.4, 5.96)], ["han", Vector3(5.8, 2.7, 5.96)]]:
		var p: Person = await g.bring(q[0], g.place.sole(q[1]), PI)
		p.set_layer(g.DARK)
		p.follow = false
		p.solid = false
		p.wave = 0.0
		p.reach("R", 0.0)
		p.reach("L", 0.0)
		p.feel({})
		others.append(p)
		# 그 사람이 마주 선 문 위의 불. 문과 벽이 밝아서 까만 뒷모습이 드러난다
		var n := int(round((q[1] as Vector3).y / 2.7)) + 1
		var at: Vector3 = (q[1] as Vector3) + Vector3(0.0, 2.15, 0.25)
		var l := lamp({"type": "omni", "color": "#cfe0b4", "energy": 9.0, "pos": [at.x, at.y, at.z], "shadow": false, "range": 3.0, "decay": 1.0}, 1)
		far_lamps.append([l, l.light_energy, n])

# ================= 알람 =================
const BED := Vector3(4.50, 9.32, -5.25)

func night1(_first: bool) -> void:
	await set_up()
	await neighbours()
	g.place.find("MY_SHOES").visible = true
	var ck: Node3D = g.place.find("IT_CLOCK")
	var at := ck.global_position + Vector3(0, 0.07, 0)
	g.sit(BED, Vector3(5.05, 8.22, -5.0), -PI / 2, 2.2)
	g.feet = g.place.ground(Vector3(5.05, 8.22, -5.0))
	g.eye_y = g.feet.y
	g.yaw = -PI / 2 + 0.25
	g.pitch = -0.12
	g._mood(true)
	sfx.bed({"indoor": -12.0, "wind": -16.0}, 1.5)
	sfx.near("alarm", "alarm", at, 0.0, 1.4)
	hear("알람 소리", 2.6)
	g.free = true
	beat = "alarm"
	_light_loop()
	await wait(0.9)
	fade(0.0, 1.4)
	await wait(0.6)
	g.spot("alarm", at, "알람 끄기", 1.7, 0.12)
	task("알람 끄기", ["alarm"])
	await press("alarm")
	g.unspot("alarm")
	done()
	sfx.hush_near("alarm")
	sfx.play("put_hard", -14.0, at)
	await wait(0.9)
	_door_loop(door402, "402")
	g.spot("402", Vector3(6.17, 9.1, -0.02), "문 열기", 1.6, 0.16, 9.0)
	task("복도로 나가기", ["402"], "night1_me1")
	await until(func(): return door402.want > 0.0)
	sfx.play("cloth", -14.0)
	g.spot("out", Vector3(5.9, 9.2, 1.0), "", 0.0, 0.1, 9.0)
	g.goals = ["out"]
	await until(func(): return g.zone_at(g.feet) == "villa")
	done()
	g.unspot("out")
	await corridor()

# 방의 불은 켜도 되고 안 켜도 된다
var room_on := false

func _light_loop() -> void:
	g.spot("light", SWITCH, "불 켜기", 1.5, 0.1, 6.0)
	g.spots["light"]["in"] = "room402"
	while g.spots.has("light"):
		if did.has("light"):
			did.erase("light")
			set_room(not room_on)
			sfx.play("switch", -12.0, SWITCH)
		await tick()

func set_room(on: bool) -> void:
	room_on = on
	room_light(on)
	glow("GLOW_PEEP_402", 1.0 if on else 0.0)
	if g.spots.has("light"):
		g.spots["light"]["label"] = "불 끄기" if on else "불 켜기"

# ================= 복도 =================
func corridor() -> void:
	beat = "corridor"
	g.place.find("MY_SHOES").visible = false          # 신고 나왔다
	door402.auto = true
	g.place.gate("down", true, Vector3(-0.08, 8.1, 1.3), Vector3(-0.08, 8.1, 5.3))
	sfx.bed({"indoor": -3.0, "wind": -16.0}, 1.2)
	_all_out()
	await until(func(): return seen_out or did.has("stand"), 6.0)
	await wait(2.5 if seen_out else 0.0)
	g.spot("stand", DOOR, "문 앞에 서기", 1.7, 0.2, 12.0)
	task("402호 문 앞에 서기", ["stand"])
	var told := false
	did.erase("stand")
	while not did.has("stand"):
		if not told and g.feet.x < 0.45 and g.feet.y > 7.9:
			told = true
			say("night1_me3")
		await tick()
	done()
	g.unspot("stand")
	g.unspot("402")
	g.unspot("light")
	door402.auto = false
	door402.shut()
	await stand()

# 사람이 정말 눈에 들어온 다음에 말한다. 옆집은 문밖에 나서야, 아래층은 난간 앞에 서야 보인다
var seen_out := false

func _all_out() -> void:
	var on := 0.0
	while beat == "corridor" and on < 0.6:
		var z: float = g.feet.z
		var yes := z > 0.45 and [isul, taeo].any(func(p): return in_view(p.at + Vector3.UP * 1.2, 0.5))
		yes = yes or (z > 1.2 and others.slice(1).any(func(p): return in_view(p.at + Vector3.UP, 0.4)))
		on = on + 1.0 / 30.0 if yes else 0.0
		await wait(1.0 / 30.0)
	if on >= 0.6:
		seen_out = true
		say("night1_me2")

func in_view(p: Vector3, a: float) -> bool:
	return (-g.cam.global_basis.z).angle_to(p - g.cam.global_position) < a

# 자리에 선다. 고개는 돌릴 수 있어도 뒤로 돌아설 수는 없다
func stand() -> void:
	var from := me()
	var to: Vector3 = g.place.ground(STAND) + Vector3(0, g.EYE, 0)
	g.seat = {"at": from}
	g.lead(DOOR, 0.6)
	sfx.play("step_shoe", -21.0, null, "Hall")
	await slide(0.0, 1.0, 1.1, func(k): g.seat["at"] = from.lerp(to, k))
	set_stand()
	await wait(0.4)
	g.unlead()

func set_stand() -> void:
	g.feet = g.place.ground(STAND)
	g.eye_y = g.feet.y
	g.seat = {"at": g.feet + Vector3(0, g.EYE, 0), "yaw": 0.0, "lim": LOOK, "lo": -1.25, "hi": 0.6, "hold": true}

const LOOK := 1.36                             # 옆 사람까지는 보인다
const NARROW := 0.62                           # 발소리가 우리 층에 올라온 뒤

# ================= 세 시에서 네 시 =================
const HALL := 1.22                             # 내 등 뒤로 지나가는 길 (z)

func hour(first: bool) -> void:
	if first:
		await set_up()
		await neighbours()
		set_stand()
		g.yaw = 0.0
		g.pitch = 0.0
		g._mood(true)
		sfx.bed({"indoor": -3.0, "wind": -16.0}, 1.0)
		await fade(0.0, 1.0)
	g.free = true
	g._want(["res://se/people/lord.glb"])
	sfx.hush_near("fridge")
	lord = Lord.new(self)
	door402.open_a = 1.42                          # 이 한 시간 동안은 안으로 열린다
	_push_loop()
	if skip == 0:
		beat = "isul"
		await wait(1.4)
		await line("night1_i1", isul, 0.3)
		beat = "door"
		await wait(4.5)
	# 세 시. 아래층부터 불이 꺼진다
	for n in [1, 2, 3, 4]:
		await floor_off(n)
		await wait(1.5 if n < 4 and skip == 0 else 0.0)
	set_room(false)
	sensor_auto = false
	sensor(false)
	sfx.bed({"wind": -21.0}, 1.2)
	slide(0.0, 1.0, 5.0, func(k):
		for q in night_lamps:
			q[0].light_energy = q[1] * k)
	await wait(4.0)
	var parts := [below, climb, my_room, come_out, four]
	if skip > 2:
		g.seat["lim"] = NARROW
	for i in range(maxi(0, skip - 1), parts.size()):
		await (parts[i] as Callable).call()

func floor_off(n: int) -> void:
	var tag := "f%d" % n
	sfx.play("lamp_off", -12.0 + n * 1.5, Vector3(5.8, (n - 1) * 2.7 + 2.4, 2.2), "Hall" if n == 4 else "Deep", 0.92)
	if n == 1:
		hear("아래층에서 불이 꺼지는 소리", 2.4)
	g.place.dim(tag, 0.22)
	far_dim(n, 0.22)
	glow("GLOW_" + tag, 0.25)
	await wait(0.09)
	g.place.dim(tag, 0.0)
	far_dim(n, 0.0)
	glow("GLOW_" + tag, 0.0)
	glow("GLOW_PEEP_%d" % n, 0.0)
	if n == 4:
		g.hall_dark = 1.0
	else:
		g.hall_dark = 0.12 * n
	g._mood(true)

func floor_on(n: int) -> void:
	var tag := "f%d" % n
	sfx.play("lamp_off", -13.0 + n * 1.5, Vector3(5.8, (n - 1) * 2.7 + 2.4, 2.2), "Hall" if n == 4 else "Deep")
	g.place.dim(tag, 1.0)
	far_dim(n, 1.0)
	glow("GLOW_" + tag, 1.0)
	glow("GLOW_PEEP_%d" % n, 1.0)
	glow("GLOW_PEEP_402", 0.0)

# 뒤를 보려고 하면 한 번 말한다
func _push_loop() -> void:
	var here: Variant = g.seat
	while g.seat == here and here != null:
		if float(here.get("push", 0.0)) > 2.4:
			say("hour_me2")
			return
		await tick()

func shut_door(at: Vector3, bus: String, db: float) -> void:
	sfx.play("steel_shut", db, at, bus)

# 1층과 2층, 3층. 문이 열렸다 닫히고, 걸음마다 신발이 다른 발소리가 옮겨 간다
func below() -> void:
	beat = "below"
	lord.bus = "Deep"
	lord.db = 1.0
	lord.at = Vector3(8.9, 0.0, 0.8)
	sfx.play("steel_open", -1.0, Vector3(9.25, 1.0, 0.0), "Deep")
	hear("아래층에서 문이 열리는 소리", 2.2)
	await wait(2.6)
	shut_door(Vector3(9.25, 1.0, 0.0), "Deep", -2.0)
	await wait(1.2)
	hear("발소리", 1.8)
	await lord.steps([Vector3(5.8, 0.0, 0.8)])
	say("hour_me1")
	await lord.steps([Vector3(2.4, 0.0, 0.8)])
	sfx.play("steel_open", -1.0, Vector3(2.35, 1.0, 0.0), "Deep")
	await wait(2.4)
	shut_door(Vector3(2.35, 1.0, 0.0), "Deep", -2.0)
	await wait(0.8)
	lord.at = Vector3(-0.4, 0.4, 4.3)
	await lord.steps([Vector3(-2.4, 1.35, 4.2), Vector3(-0.2, 2.7, 2.3)], 0.80, 0.62)
	# 2층
	sfx.play("steel_open", -1.0, Vector3(5.8, 3.7, 6.6), "Deep")
	hear("2층에서 문이 열리는 소리", 2.2)
	await wait(2.8)
	shut_door(Vector3(5.8, 3.7, 6.6), "Deep", -2.0)
	await wait(0.6)
	lord.at = Vector3(1.0, 2.7, 4.0)
	await lord.steps([Vector3(-2.4, 4.05, 4.2), Vector3(-0.2, 5.4, 2.3)], 0.80, 0.62)
	# 3층
	beat = "taeo"
	taeo.eyes_on = Vector3(9.25, 9.45, 0.0)
	taeo.feel({"brow_sad": 0.45, "wide": 0.35, "mouth_down": 0.3})
	lord.db = -2.0
	hear("바로 아래층에서 나는 발소리", 2.4)
	await lord.steps([Vector3(5.4, 5.4, 0.8)])
	sfx.play("steel_open", -1.0, Vector3(5.8, 6.4, 0.0), "Deep")
	await wait(1.6)
	shut_door(Vector3(5.8, 6.4, 0.0), "Deep", -3.0)
	await wait(1.0)

# 계단을 올라와 내 등 뒤를 지난다. 돌아와서 401호에 들어간다
func climb() -> void:
	beat = "climb"
	slide(LOOK, NARROW, 7.0, func(k): g.seat["lim"] = k)
	lord.at = Vector3(1.0, 5.4, 4.0)
	lord.db = 2.0
	await lord.steps([Vector3(-2.3, 6.75, 4.2)], 0.84, 0.62)
	lord.bus = "Hall"
	lord.db = 0.0
	hear("계단을 올라오는 발소리", 2.4)
	await lord.steps([Vector3(-0.1, 8.1, 2.3)], 0.86, 0.62)
	await wait(1.1)
	lord.db = -11.0
	await lord.steps([Vector3(5.1, 8.1, HALL)], 0.86)
	sfx.play("coats", -15.0, Vector3(5.3, 9.0, HALL), "Hall")
	await wait(2.4)
	sfx.play("keys", -19.0, Vector3(5.4, 9.0, HALL), "Hall")
	await wait(1.4)
	await lord.steps([Vector3(7.4, 8.1, HALL)], 0.86)
	await wait(1.4)
	await lord.steps([Vector3(2.5, 8.1, HALL)], 0.80)
	sfx.play("steel_open", -11.0, Vector3(2.35, 9.1, 0.0), "Hall")
	hear("401호 문이 열리는 소리", 2.2)
	await wait(1.7)
	shut_door(Vector3(2.35, 9.1, 0.0), "Hall", -10.0)
	beat = "door"
	await wait(1.8)
	sfx.play("paper", -8.0, Vector3(2.35, 9.1, -2.0), "Wall")
	await wait(1.8)
	sfx.play("wood_open", -8.0, Vector3(2.0, 9.1, -3.0), "Wall")
	await wait(1.8)
	sfx.play("steel_open", -11.0, Vector3(2.35, 9.1, 0.0), "Hall")
	await wait(1.5)
	shut_door(Vector3(2.35, 9.1, 0.0), "Hall", -10.0)
	await wait(0.7)
	lord.at = Vector3(2.6, 8.1, HALL)
	await lord.steps([Vector3(5.7, 8.1, HALL + 0.05)], 0.88)
	await wait(1.8)

# ================= 내 방에서 나는 소리 =================
var strip: MeshInstance3D
var strip_lamp: Light3D
var shade: Array[MeshInstance3D] = []

func my_room() -> void:
	beat = "enter"
	# 밖으로 열리던 문이 안으로 열린다. 까만 옷자락이 오른쪽을 스치고 들어간다
	door402.sec = 2.4
	door402.open()
	await wait(1.1)
	say("hour_me5")
	await wait(1.5)
	lord.bus = "Hall"
	lord.db = -14.0
	await lord.show_(Vector3(6.12, 8.1, 1.42), 0.0)
	sfx.play("coats_by", -13.0, Vector3(6.0, 9.2, 0.7), "Hall")
	hear("옷자락이 스치는 소리", 2.4)
	brush()
	await march([Vector3(6.02, 8.06, 0.35), Vector3(5.86, 8.18, -1.7)], 0.62)
	lord.hide_()
	await wait(0.5)
	door402.sec = 1.5
	door402.shut()
	await until(func(): return door402.k == 0.0)
	await wait(1.6)
	# 안에서 불이 켜진다. 문 밑으로 빛이 새고, 발 그림자가 지나간다
	beat = "listen"
	under(true)
	sfx.play("switch", -4.0, Vector3(4.9, 9.4, -0.3), "Wall")
	await wait(1.1)
	lord.bus = "Wall"
	lord.db = 2.0
	lord.at = Vector3(5.8, 8.22, -0.6)
	shadow(5.95, 5.60, 1.6)
	await lord.steps([Vector3(5.9, 8.22, -2.4)], 0.82)
	sfx.play("tap_run", 7.0, Vector3(6.5, 9.1, -2.8), "Wall")
	hear("방 안에서 수도꼭지를 트는 소리", 2.6)
	await wait(2.4)
	say("hour_me3")
	await wait(3.4)
	sfx.play("pour", -3.0, Vector3(6.4, 9.1, -2.6), "Wall")
	hear("컵에 물을 따르는 소리", 2.4)
	await wait(2.8)
	sfx.play("put_cup", -5.0, Vector3(6.4, 9.1, -2.6), "Wall")
	await wait(1.2)
	await lord.steps([Vector3(5.6, 8.22, -5.0)], 0.82)
	sfx.play("chair", 0.0, Vector3(6.0, 8.3, -6.0), "Wall")
	hear("의자를 끄는 소리", 2.2)
	await wait(3.2)
	await lord.steps([Vector3(4.7, 8.22, -5.6)], 0.86)
	sfx.play("bed", -1.0, Vector3(4.2, 8.7, -5.6), "Wall")
	hear("침대가 눌리는 소리", 2.4)
	await wait(4.0)
	sfx.play("bed", -4.0, Vector3(4.2, 8.7, -5.6), "Wall")
	await wait(1.8)
	await lord.steps([Vector3(5.7, 8.22, -1.0)], 0.70, 0.72)
	shadow(5.45, 5.72, 0.9)
	await wait(1.2)
	sfx.play("switch", -4.0, Vector3(4.9, 9.4, -0.3), "Wall")
	under(false)
	await wait(1.6)

# 옷자락에 밀려 몸이 조금 흔들린다
func brush() -> void:
	await wait(0.9)
	var a: Vector3 = g.seat["at"]
	await slide(0.0, 1.0, 0.7, func(k): g.seat["at"] = a + Vector3(-0.045 * k, -0.008 * k, 0))
	await slide(1.0, 0.0, 1.3, func(k): g.seat["at"] = a + Vector3(-0.045 * k, -0.008 * k, 0))

# 걷는 바닥이 없는 문간까지 곧게 걷는다
func march(to: Array, sp: float) -> void:
	var w := PackedVector3Array([lord.body.at])
	w.append_array(PackedVector3Array(to))
	lord.body.speed = sp
	lord.body.turn_to = null
	lord.body.way = w
	await until(func(): return lord.body == null or not lord.body.walking())

func under(on: bool) -> void:
	glow("GLOW_PEEP_402", 1.0 if on else 0.0)
	if strip == null:
		strip = _slab(Vector3(5.80, 8.117, 0.012), Vector2(0.84, 0.05), Color(1.0, 0.80, 0.50))
		strip_lamp = lamp({"type": "omni", "color": "#ffcf96", "energy": 0.85, "pos": [5.80, 8.15, 0.12], "shadow": false, "range": 0.95, "decay": 1.2}, 1 | 8)
		for i in 2:
			shade.append(_slab(Vector3(5.8, 8.1185, 0.014), Vector2(0.12, 0.06), Color(0.01, 0.008, 0.006)))
			shade[i].visible = false
	strip.visible = on
	strip_lamp.visible = on

func _slab(p: Vector3, size: Vector2, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = size
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = c
	q.material = mt
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.place.add_child(m)
	m.global_position = p
	made.append(m)
	return m

# 문 밑으로 보이는 두 발의 그림자가 a에서 b로 옮겨 가 사라진다
func shadow(a: float, b: float, sec: float) -> void:
	for i in 2:
		shade[i].visible = true
	await slide(0.0, 1.0, sec, func(k):
		for i in 2:
			shade[i].position.x = lerpf(a, b, k) + (0.11 if i else -0.11) + 0.03 * sin(k * 9.0 + i * PI))
	for i in 2:
		shade[i].visible = false

# ================= 내 발 앞에 멈춘 두 발 =================
func come_out() -> void:
	beat = "down"
	task("바닥 보기", [], "hour_me4")
	var t0: float = hud.clock
	await until(func(): return g.pitch < -0.80, 7.0)
	if g.pitch >= -0.80:                     # 한참 안 보면 고개가 저절로 내려간다
		g.lead(Vector3(5.6, 8.1, 0.12), 1.4)
		await wait(1.6)
		g.unlead()
	g.note("바닥을 봄 %.1f초" % (hud.clock - t0))
	done()
	var p0: float = g.pitch
	g.fov_to = 50.0
	slide(p0, -1.02, 0.8, func(k): g.seat["hi"] = k)
	slide(-1.25, -1.30, 0.8, func(k): g.seat["lo"] = k)
	var foot_lamp := lamp({"type": "omni", "color": "#a9bcd2", "energy": 3.4, "pos": [5.44, 8.62, 0.72], "shadow": false, "range": 1.6, "decay": 1.1}, 1 | 8)
	var e0 := foot_lamp.light_energy
	slide(0.0, 1.0, 2.5, func(k): foot_lamp.light_energy = e0 * k)
	await wait(0.8)
	door402.sec = 2.2
	door402.open()
	await wait(2.4)
	lord.bus = "Hall"
	lord.db = -13.0
	await lord.show_(Vector3(5.80, 8.1, -1.1), PI, true)
	beat = "feet"
	await march([Vector3(5.62, 8.06, -0.35), Vector3(5.54, 8.06, 0.34)], 0.5)
	lord.shoe("L", "DRESS")
	lord.shoe("R", "KID")
	lord.body.turn_to = PI
	g.note("발 앞에 멈춤")
	sfx.play("coats", -20.0, Vector3(5.5, 9.2, 0.4), "Hall")
	await wait(4.2)
	sfx.play("keys", -24.0, Vector3(5.5, 9.0, 0.35), "Hall")
	await wait(4.6)
	# 403호로 간다
	lord.body.turn_to = null
	march([Vector3(5.95, 8.06, 0.52), Vector3(6.9, 8.06, 0.85), Vector3(9.05, 8.06, 0.95)], 0.72)
	await wait(1.0)
	door402.sec = 1.5
	door402.shut()
	await until(func(): return lord.body == null or lord.body.at.x > 8.3)
	lord.hide_()
	slide(e0, 0.0, 2.0, func(k): foot_lamp.light_energy = k)
	sfx.play("steel_open", -12.0, Vector3(9.25, 9.1, 0.0), "Hall")
	hear("403호 문이 열리는 소리", 2.2)
	g.fov_to = g.FOV
	slide(-1.02, 0.5, 2.5, func(k): g.seat["hi"] = k)
	await wait(1.6)
	shut_door(Vector3(9.25, 9.1, 0.0), "Hall", -11.0)
	beat = "door"
	await wait(2.0)
	sfx.play("steel_open", -12.0, Vector3(9.25, 9.1, 0.0), "Hall")
	await wait(1.5)
	shut_door(Vector3(9.25, 9.1, 0.0), "Hall", -11.0)
	lord.at = Vector3(9.0, 8.1, HALL)
	lord.db = -14.0
	await lord.steps([Vector3(0.6, 8.1, HALL + 0.1)], 0.62, 0.66)
	lord.bus = "Deep"
	lord.db = -8.0
	await lord.steps([Vector3(-2.3, 6.75, 2.3)], 0.66, 0.66)

# ================= 네 시 =================
func four() -> void:
	await wait(2.4)
	add("Ledger", LEDGER_ON, 1)
	made[-1].name = "LedgerProp"
	ledger_book = made[-1]
	beat = "bell"
	sfx.play("bell", -2.0, Vector3(6.72, 2.0, 0.3), "Deep")
	hear("아래층에서 종이 울린다", 3.0)
	await wait(3.6)
	g.clocks(CLOCKS, 4, 0)
	for q in night_lamps:
		q[0].light_energy = 0.0
	g.hall_dark = 0.0
	g._mood(true)
	for n in [1, 2, 3, 4]:
		floor_on(n)
		await wait(0.16)
	sfx.bed({"indoor": -4.0, "wind": -16.0}, 1.5)
	await slide(NARROW, LOOK, 1.4, func(k): g.seat["lim"] = k)
	beat = "home"
	g.seat = null
	go_in(isul, "401", 1.91, 2.35, 0.0)
	await go_in(taeo, "403", 8.81, 9.25, 0.7)
	for p in others:
		g.send_off(p)
	others.clear()

# 자기 문을 열고 말없이 들어간다
func go_in(p: Person, no: String, hinge: float, x: float, late: float) -> void:
	await wait(late)
	for s in ["L", "R"]:
		p.reach(s, 0.0)
	p.eyes_on = null
	p.solid = false
	var d: Door = g.door(no, ["DOOR_" + no], Vector3(hinge, 8.1, -0.03), Vector3(0.88, 0, 0), -1.35)
	d.auto = false
	d.sec = 1.1
	d.snd_open = "steel_open"
	d.snd_shut = "steel_shut"
	d.bus = "Hall"
	d.db = -15.0
	await p.go(g.place.ground(Vector3(x + 0.42, 8.1, 0.98)), 0.7, 0.5)
	d.open()
	await wait(1.0)
	p.way = PackedVector3Array([p.at, Vector3(x + 0.05, p.at.y, 0.35), Vector3(x, p.at.y, -0.62)])
	p.speed = 0.75
	await until(func(): return not p.walking() or not p in g.cast, 6.0)
	if p in g.cast:
		g.send_off(p)
	d.shut()
	await wait(1.2)

# ================= 없어진 것 =================
static var LEDGER_ON := Transform3D(Basis(Vector3.RIGHT, PI / 2), KNOB + Vector3(0, -0.185, 0.0))
static var LEDGER_IN := Transform3D(Basis.from_euler(Vector3(1.05, 0.22, 0.0)), Vector3(-0.265, -0.275, -0.46))
const WASHED := Vector3(6.36, 9.093, -2.30)     # 씻어서 엎어 둔 컵
var ledger_book: Node3D
var rows: Array = []

func ledger(first: bool) -> void:
	if first:
		await set_up()
		g.feet = g.place.ground(STAND)
		g.eye_y = g.feet.y
		g.yaw = 0.0
		g.pitch = -0.1
		g._mood(true)
		ledger_book = add("Ledger", LEDGER_ON, 1)
		sfx.bed({"indoor": -4.0, "wind": -16.0}, 1.0)
		await fade(0.0, 1.0)
	set_room(false)
	sensor_auto = true
	if not first:
		sensor_loop()
	g.place.gate("down", true, Vector3(-0.08, 8.1, 1.3), Vector3(-0.08, 8.1, 5.3))
	g.free = true
	traces()
	beat = "ledger"
	g.spot("book", ledger_book.global_position, "장부 챙기기", 1.7, 0.14)
	task("문고리에 걸린 장부 챙기기", ["book"])
	await press("book")
	g.unspot("book")
	done()
	sfx.play("paper", -6.0)
	g.take(ledger_book, LEDGER_IN)
	g.layers(ledger_book, 1 | 4)
	hang_door()
	door402.auto = true
	_door_loop(door402, "402")
	_light_loop()
	g.spot("402", Vector3(6.17, 9.1, 0.0), "문 열기", 1.6, 0.16, 8.0)
	task("방으로 들어가기", ["402"])
	await until(func(): return door402.want > 0.0)
	g.spot("in", Vector3(5.8, 9.2, -1.6), "", 0.0, 0.1, 9.0)
	g.goals = ["in"]
	await until(func(): return g.zone_at(g.feet) == "room402" and g.feet.z < -0.5)
	g.unspot("in")
	g.place.find("MY_SHOES").visible = true
	sfx.bed({"indoor": -10.0, "wind": -18.0}, 1.0)
	fridge_near()
	if not room_on:
		task("불 켜기", ["light"])
		await until(func(): return room_on)
	done()
	await search()
	await hang_up()
	await sleep_()

# 누가 방에서 지낸 자국: 컵 하나가 없고, 하나는 씻겨 엎어져 있다. 의자가 나와 있고 담요가 비뚤어졌다
func traces() -> void:
	for n in ["IT_CUP1", "IT_CUP2"]:
		g.place.find(n).visible = false
	add("CupDown", Transform3D(Basis(Vector3.UP, 2.2), WASHED), 4)
	var c: Node3D = g.place.find("CHAIR_B")
	if not c.has_meta("at0"):
		c.set_meta("at0", c.global_transform)
	var mid := Vector3(6.07, 0, -6.15)
	c.global_transform = Transform3D(Basis(), mid + Vector3(-0.30, 0, -0.06)) * Transform3D(Basis(Vector3.UP, 0.62), Vector3.ZERO) * Transform3D(Basis(), -mid) * (c.get_meta("at0") as Transform3D)
	if g.save.get("put", {}).get("blanket", "bed") == "bed":
		var b: Node3D = g.place.find("IT_BLANKET")
		var x := b.global_transform
		b.global_transform = Transform3D(Basis(Vector3.UP, 0.38) * x.basis, x.origin + Vector3(0.10, 0, 0.22))

func search() -> void:
	beat = "search"
	var put: Dictionary = g.save.get("put", {})
	var def := {"cups": "table1", "plant": "sill", "clock": "drawer1", "blanket": "bed", "books": "shelf1", "photo": "drawer2"}
	var ids := []
	for it in ITEMS:
		var id: String = it[0]
		var s: String = put.get(id, def[id])
		var p: Vector3 = PUTS[s][0] + Vector3(0, 0.05, 0)
		ids.append("it:" + id)
		if id == "cups":
			g.spot("it:cups", p, "%s 보기" % PUTS[s][2], 1.8, 0.14)
			g.spot("it:cup", WASHED + Vector3(0, 0.04, 0), "컵 보기", 1.8, 0.10)
			ids.append("it:cup")
		else:
			g.spot("it:" + id, p, "%s 보기" % it[1], 1.8, 0.12)
	task("없어진 것 하나를 찾아 장부에 적기", [], "ledger_me1")
	var t0: float = hud.clock
	var known := false
	while true:
		await tick()
		if g.goals.is_empty() and hud.clock - t0 > 45.0:          # 한참 못 찾으면 볼 곳을 알려 준다
			g.goals = ids
			g.goal_at = hud.clock
		var got := ""
		for id in ids:
			if did.has(id):
				did.erase(id)
				got = String(id).trim_prefix("it:")
		if got == "":
			continue
		var cup := got in ["cups", "cup"]
		if cup and not known:
			known = true
			await said("ledger_me2", 0.1)
		var name_: String = "파란 컵" if cup else String(ITEMS.filter(func(q): return q[0] == got)[0][1])
		if await write_in(name_, cup):
			break
	for id in ids:
		g.unspot(id)
	done()
	g.save["ledger"] = [["첫날", "파란 컵"]]

# 장부를 펴서 적는다. 맞으면 true
func write_in(name_: String, right: bool) -> bool:
	sfx.play("paper", -5.0)
	hud.paper = {"kind": "ledger", "a": 0.0, "rows": rows, "item": name_, "choose": false}
	await slide(0.0, 1.0, 0.4, func(k): hud.paper["a"] = k)
	hud.paper["choose"] = true
	g.note("[장부] " + name_)
	var yes: bool = await hud.chose
	hud.paper["choose"] = false
	if yes:
		var r := {"d": "첫날" if rows.is_empty() else "", "t": name_, "k": 0.0, "s": "모자람.", "sk": 0.0}
		rows.append(r)
		sfx.play("pen", -5.0)
		await slide(0.0, 1.0, 0.25 + 0.16 * name_.length(), func(k): r["k"] = k)
		await wait(0.7)
		if not right:
			sfx.play("stamp", -6.0)
			r["sk"] = 1.0
			g.note("[도장] 모자람.")
			await wait(1.5)
		else:
			await said("ledger_me3", 0.3)
	sfx.play("paper", -8.0)
	await slide(1.0, 0.0, 0.3, func(k): hud.paper["a"] = k)
	hud.paper = {}
	return yes and right

# 문을 조금 열고 바깥 문고리에 건다
func hang_up() -> void:
	beat = "hang"
	g.unspot("402")
	door402.auto = false
	door402.shut()
	g.spot("hang", Vector3(6.17, 9.1, -0.06), "장부 걸기", 1.6, 0.16, 9.0)
	task("장부를 바깥 문고리에 걸기", ["hang"])
	await press("hang")
	g.unspot("hang")
	done()
	door402.sec = 1.8
	door402.open()
	await wait(0.8)
	g.drop()
	g.layers(ledger_book, 1)
	var on := Transform3D(Basis(), Vector3(5.36, 8.1, -0.03)) * Transform3D(Basis(Vector3.UP, door402.open_a), Vector3.ZERO) * Transform3D(Basis(), -Vector3(5.36, 8.1, -0.03)) * LEDGER_ON
	await glide(ledger_book, on, 0.5)
	sfx.play("paper", -12.0)
	await wait(0.3)
	door402.leaves.append([ledger_book, LEDGER_ON])
	door402.shut()
	await until(func(): return door402.k == 0.0)
	await wait(0.4)

func sleep_() -> void:
	beat = "sleep"
	task("불 끄고 자기", ["light"])
	await until(func(): return not room_on)
	done()
	g.unspot("light")
	sensor_auto = false
	sensor(false)
	sfx.bed({"wind": -20.0}, 2.0)
	sfx.hush_near()
	await wait(3.4)
	# 문밖에서 장부에 도장을 찍는다. 아침에 보면 '영수함.'이다
	sfx.play("stamp", -9.0, KNOB + Vector3(0, -0.2, 0.2), "Wall")
	hear("문밖에서 도장 찍는 소리", 2.4)
	await wait(2.2)
	g.free = false

func ending() -> void:
	await fade(1.0, 1.2)
	await minded()
	for n in made:
		if is_instance_valid(n):
			n.queue_free()
	made.clear()
	var c: Node3D = g.place.find("CHAIR_B")
	if c.has_meta("at0"):
		c.global_transform = c.get_meta("at0")
	g.leave()
	sfx.bed({}, 2.0)
	await wait(1.2)
