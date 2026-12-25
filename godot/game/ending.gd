# 결말. 열 번째(end1), 관리인(end2), 빈방(end3)과, '방 빼' 다음에 오는 '그리고, 오후'(pm) [초안]
# 한 번에 하나만 튼다. 끝나면 고르기 앞(식탁이나, 안 적고 건 그날 밤)으로 저장 자리를 되돌려 둔다
extends Night

const STEPS := ["pm", "end1", "end2", "end3"]
const OFFICE_SEAT := Vector3(8.75, 1.16, -1.02)
const OFFICE_STAND := Vector3(9.35, 0.0, -0.75)
const BAE_SEAT := Vector3(8.75, 0.0, -2.41)
const PAPER := Vector3(8.75, 0.73, -1.61)
const BUS_BELL := Vector3(0.60, 1.30, 0.047)

func run(from: String) -> void:
	var st := from.get_slice(".", 0)
	if not st in STEPS:
		st = "pm"
	skip = int(from.get_slice(".", 1)) if from.contains(".") else 0
	g.store(st)
	g.note("== " + st)
	cue = {}
	whole = st != "end3"
	if whole:
		g.gray = false
	await call(st, true)
	Keep.see_end(st)
	if String(g.save.get("retry", "")) in ["", "pm", "end1", "end2", "end3"]:
		g.save["retry"] = "n7_table"
	g.store(g.save["retry"])
	await ending()

func tag_card(t: String) -> void:
	hud.black = 1.0
	await wait(0.9)
	await card("line", t, 3.6)
	await wait(0.6)

# ================= 1. 열 번째 =================
func end1(_first: bool) -> void:
	var isul_: Person
	if skip < 1:
		hud.black = 1.0
		sfx.bed({"bus_run": -9.0, "radio": -22.0}, 1.6)
		await wait(1.8)
		await g.enter("bus")
		var ride := BusRide.new()
		add_child(ride)
		ride.setup(g)
		g.sit(BusRide.SEAT, BusRide.UP, 0.0, 2.2)
		g.yaw = 0.12
		g.pitch = -0.04
		g._mood(true)
		g.free = true
		await fade(0.0, 2.0)
		await wait(2.4)
		await said("e1_me1", 1.6)
		ride.sign_on("LED_B")
		await line("bus_ann", BusRide.SPEAKER, 0.3)
		await do_("bell", BUS_BELL, "벨 누르기", "내리는 벨 누르기", "", 0.06, 1.9)
		ride.rang()
		sfx.play("bus_bell", -4.0, BUS_BELL)
		await wait(0.18)
		sfx.play("bus_bell", -4.0, BUS_BELL)
		await wait(1.4)
		g.free = false
		sfx.bed({}, 1.6)
		await fade(1.0, 1.4)
		await minded()
		ride.queue_free()
		clear_made()
	if skip < 2:
		await _tenth_paper()
	# 계단
	await house(1, 23, 54, 0.0)
	g._mood(true)
	isul_ = await g.bring("isul", g.place.sole(Vector3(-2.75, 1.35, 2.3)), PI)
	isul_.step_snd = "step_floor"
	isul_.step_db = -9.0
	isul_.rail = true
	isul_.solid = true
	g.feet = g.place.ground(Vector3(1.35, 0.0, 4.25))
	g.eye_y = g.feet.y
	g.yaw = PI / 2
	g.pitch = 0.10
	sfx.bed({"indoor": -6.0, "wind": -14.0}, 1.0)
	g.free = true
	await fade(0.0, 1.2)
	g.spot("up", Vector3(-2.6, 1.95, 4.2), "", 0.0, 0.1, 20.0)
	task("203호로 올라가기", ["up"])
	await wait(0.5)
	hear("위층에서 내려오는 발소리", 2.4)
	var met := [false]
	var come := func():
		await isul_.go(g.place.ground(Vector3(-2.72, 1.35, 3.98)), 0.8)
		if not met[0]:
			await isul_.go(g.place.ground(Vector3(0.45, 0.0, 4.02)), 0.8)
	come.call()
	g.lit(isul_, 0.5)
	await until(func(): return absf(g.feet.y - isul_.at.y) < 1.5 and me().distance_to(isul_.eye_pos()) < 2.1 and isul_.at.z > 3.6)
	met[0] = true
	isul_.stop()
	isul_.eyes_on = me
	g.unspot("up")
	done()
	g.lit(isul_, 0.85)
	cue = {"look": func(): return isul_.eye_pos()}
	sfx.play("rail", -16.0, isul_.hand_pos("L"), "Hall")          # 처음 만났을 때와 똑같이 들린다
	await wait(0.35)
	breath("isul_in", isul_)
	await wait(0.75)
	sfx.cut_air(true, 0.05)
	await wait(0.6)
	await line("e1_i1", isul_, 1.9)
	sfx.bed({}, 0.3)
	g.free = false
	hud.black = 1.0
	g.lit(null)
	clear_made()
	await tag_card("열 번째")

# 관리실. 눌린 글씨가 이번에는 읽힌다. 모두 내 이름이다
func _tenth_paper() -> void:
	await house(1, 23, 50, 0.0)
	office_door(false)
	var bae: Person = await g.bring("bae", g.place.sole(BAE_SEAT), PI)
	sit_on(bae, BAE_SEAT, PI, -0.38)
	bae.sit_k = 1.0
	bae.follow = false
	bae.eyes_on = me
	bae.feel({"smile": 0.4})
	g.feet = g.place.ground(OFFICE_STAND)
	g.eye_y = g.feet.y
	g.seat = {"at": OFFICE_SEAT, "yaw": 0.0, "lim": 2.2, "lo": -1.2, "hi": 0.8, "hold": true}
	g.yaw = 0.0
	g.pitch = -0.12
	g._mood(true)
	sfx.bed({"indoor": -7.0}, 1.0)
	g.free = true
	await fade(0.0, 1.4)
	await wait(0.6)
	await do_("paper_", PAPER, "계약서 읽기", "계약서에 이름 쓰기", "", 0.14, 1.9)
	sfx.play("paper", -4.0)
	hud.paper = {"a": 0.0, "zoom": 0.0, "name": "", "write": false, "room": "203호", "press": my_name()}
	await slide(0.0, 1.0, 0.45, func(k): hud.paper["a"] = k)
	await wait(1.4)
	await slide(0.0, 1.0, 1.0, func(k): hud.paper["zoom"] = k)
	hear("종이에 같은 이름이 아홉 번 눌려 있다", 3.4)
	await wait(3.6)
	var n := my_name()
	for i in n.length():
		sfx.play("pen", -6.0)
		hud.paper["name"] = n.left(i + 1)
		await wait(0.42)
	await wait(2.2)
	g.free = false
	await fade(1.0, 1.0)
	hud.paper = {}
	clear_made()
	g.leave()

func office_door(open: bool) -> Door:
	g.unspot("office")
	var od: Door = g.door("office", ["DOOR_OFFICE"], Vector3(8.83, 0, -0.03), Vector3(0.84, 0, 0), -1.75)
	if open:
		od.open(true)
		od.k = 1.0
		od._turn()
	return od

# ================= 2. 관리인 =================
func end2(_first: bool) -> void:
	hud.black = 1.0
	await wait(0.8)
	await card("line", "몇 해 뒤", 2.8)
	await house(1, 23, 48, 0.0)
	office_door(true)
	g.feet = g.place.ground(Vector3(9.35, 0.0, -2.0))
	g.eye_y = g.feet.y
	g.seat = {"at": Vector3(8.75, 1.18, -2.36), "yaw": PI, "lim": 2.6, "lo": -1.2, "hi": 0.8, "hold": true}
	g.yaw = PI
	g.pitch = -0.10
	g._mood(true)
	sfx.bed({"indoor": -6.0, "wind": -15.0}, 1.2)
	sfx.near("clocks_", "clock", Vector3(10.2, 1.7, -2.6), -14.0, 1.2)
	# 유리문이 열리고 처음 보는 사람이 들어와 선다. 등 뒤에 문 앞의 불빛이 있다
	lamp({"type": "omni", "color": "#d8e0c0", "energy": 3.0, "pos": [9.7, 2.2, 5.2], "shadow": false, "range": 5.0, "decay": 1.0}, 1 | 8)
	lamp({"type": "omni", "color": "#ffd9a0", "energy": 1.1, "pos": [9.3, 1.9, -0.9], "shadow": false, "range": 3.2, "decay": 1.0}, 8)
	var p: Person = await g.bring("new", Vector3(11.0, -Place.SINK, 3.35), PI / 2)
	p.follow = false
	p.solid = false
	p.wave = 0.0
	p.feel({})
	var gd: Door = g.door("glass", ["GLASS_R"], Vector3(10.39, 0, 4.375), Vector3(0, 0, -1.07), 1.25)
	gd.snd_open = "glass_open"
	gd.snd_shut = "glass_shut"
	gd.bus = "Hall"
	g.free = true
	await fade(0.0, 1.8)
	await wait(2.2)
	cue = {"look": Vector3(9.95, 1.35, 3.4)}
	g.fov_to = 50.0
	gd.open()
	hear("유리문이 열리는 소리", 2.2)
	await wait(0.9)
	p.step_snd = "step_floor"
	p.step_db = -9.0
	p.speed = 0.7
	p.way = PackedVector3Array([p.at, g.place.sole(Vector3(9.86, 0, 3.55))])
	await until(func(): return not p.walking(), 6.0)
	gd.shut()
	p.eyes_on = Vector3(5.0, 3.6, 3.3)
	await wait(1.8)
	p.eyes_on = null
	cue = {}
	await do_("wave", func(): return p.at + Vector3(0, 1.2, 0), "손 흔들기", "처음 보는 사람에게 손 흔들기", "", 0.5, 9.0)
	g.arms.wave_(1.9)
	sfx.play("cloth", -14.0)
	p.eyes_on = me
	await wait(1.1)
	g.fov_to = g.FOV
	p.eyes_on = null
	p.speed = 0.85
	p.way = PackedVector3Array([p.at, g.place.sole(Vector3(9.36, 0, 1.6)), g.place.sole(Vector3(9.24, 0, 0.55))])
	await until(func(): return not p.walking(), 9.0)
	p.eyes_on = me
	p.turn_to = 0.0
	cue = {"look": func(): return p.eye_pos()}
	await wait(0.8)
	await line("e2_n1", null, 0.7)
	await line("e2_x1", p, 0.6)
	await choose(["특약이 좀 있어요. 별거 아니에요."])
	await line("e2_n2", null, 1.6)
	g.free = false
	sfx.bed({}, 1.6)
	await fade(1.0, 1.6)
	clear_made()
	await tag_card("관리인")

# ================= 3. 빈방 =================
# 402호가 방째로 지하 선반에 들어왔다. 방 모델을 403호가 있던 자리에 옮겨 붙인다
const BOX := Vector3(2.70, 0.30, -32.02)
var off := BOX - Vector3(3.45, 8.22, -7.1)

func end3(_first: bool) -> void:
	hud.black = 1.0
	await _box_room()
	g.feet = g.place.ground(Vector3(5.45, 8.22, -4.4) + off)
	g.eye_y = g.feet.y
	g.seat = {"at": Vector3(6.05, 9.36, -4.38) + off, "to": Vector3(5.42, 8.22, -4.38) + off, "yaw": 0.0, "lim": 3.1, "k": 0.0}
	g.yaw = 0.0
	g.pitch = -0.10
	g._mood(true)
	sfx.bed({"indoor": -14.0}, 1.6)
	var clk: Vector3 = (g.place.find("IT_CLOCK") as Node3D).global_position + Vector3(0, 0.07, 0)
	g.free = true
	await fade(0.0, 2.2)
	await wait(1.4)
	hear("네 시 종이 울리지 않는다", 3.2)
	await wait(2.6)
	g.spot("tap", Vector3(6.60, 9.16, -2.62) + off, "물 틀기", 1.7, 0.2, 9.0)
	g.spot("clock", clk, "시계 보기", 1.9, 0.2, 14.0)
	task("시계 보기", ["clock"])
	_extras()
	await press("clock")
	g.unspot("clock")
	done()
	g.lead(clk, 0.5)
	g.fov_to = 34.0
	await wait(3.2)
	g.fov_to = g.FOV
	g.unlead()
	# 문을 열면 복도 대신 긴 선반이다
	door402.snd_open = "steel_open"
	await do_("402", func(): return door402.mid() + Vector3(0.28, 1.05, 0), "문 열기", "복도에 나가 보기", "", 0.3, 1.8)
	door402.sec = 2.6
	door402.open()
	sfx.bed({"indoor": -16.0, "wind": -12.0}, 2.4)
	cue = {"look": Vector3(5.0, 1.4, -23.0)}
	await wait(2.8)
	cue = {}
	await reach_to("out", Vector3(5.0, 1.0, -23.6), func(): return g.feet.z > -24.5, "밖으로 나가 보기")
	await wait(1.6)
	var tg: Vector3 = (g.place.find("TAG_402") as Node3D).global_position
	door402.sec = 1.8
	door402.shut()
	await until(func(): return door402.k == 0.0, 3.0)
	await do_("tag402", func(): return door402.mid() + Vector3(-0.12, 1.42, 0.08), "꼬리표 읽기", "문에 달린 꼬리표 읽기", "", 0.22, 1.9)
	await read([DAYS[int(g.save.get("hung", 7)) - 1] + ".", "402호.", my_name() + "."], "tag", 1.6)
	await _lamp_man()
	clear_made()
	await tag_card("빈방")

func _box_room() -> void:
	await g.enter("basement")
	day_ = 7
	g.place.find("COLORJAR").visible = false
	g.place.find("MOONTAG").visible = false
	g.place.dim("box403", 0.0)
	# 403호 상자의 것을 치우고
	var gone := AABB(Vector3(2.62, 0.2, -33.0), Vector3(3.46, 3.0, 8.02))
	for x in (g.place.parts["basement"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		if gone.has_point((x.global_transform * (x as MeshInstance3D).get_aabb()).get_center()):
			x.visible = false
	g.place.find("GLASS_403").visible = false
	# 402호를 넣는다
	var front_: Node3D = g.place.find("BOX402__hide")
	front_.visible = true
	if not g.place.parts.has("room402"):
		var path := "res://se/place/room402.glb"
		g._done.erase(path)
		g.place._part("room402", await g.fetch(path), BOX, 4, "")
	g.place.use_floor("basement_402")
	g.place.find("MINE").visible = false
	g.place.find("BANCHAN").visible = false
	bath_on = true
	bath_lamp(false)
	place_all()
	if lost("clock") or behind_door(spot_of("clock")) != "":          # 시계는 보이는 데 있다
		var it := item("clock")
		var s: String = free_spots("clock").filter(func(q): return behind_door(q) == "")[0]
		for n in nodes_of(it):
			(n as Node3D).visible = true
			(n as Node3D).global_transform = rest_at(it, 0, s)
	for it in ITEMS:
		for n in nodes_of(it):
			(n as Node3D).global_position += off
	g.place.find("IT_CUP1").visible = false
	photo(3 if not paid("dad") else 2)
	g.clocks(["IT_CLOCK"], 3, 0)
	g.hands.clear()
	room_light(true)
	room_on = true
	g.place.dim("sensor", 0.0)
	g.place.dim("entry", 0.0)
	door402 = g.door("402", ["DOOR_BOX", "LEAF"], Vector3(4.61, 0.30, -24.98), Vector3(0.88, 0, 0), -1.5)
	door402.snd_shut = "steel_shut"
	door402.bus = "Hall"
	for i in 12:
		g.place.dim("d%d" % i, 0.30)

# 물도 나온다
func _extras() -> void:
	while g.place and g.place.key == "basement":
		if did.has("tap"):
			did.erase("tap")
			sfx.play("tap_run", -8.0, Vector3(6.6, 9.1, -2.6) + off)
			hear("물이 나온다", 2.0)
			await wait(4.0)
		await tick()

# 멀리서 전등을 든 사람이 다가와 내 꼬리표를 읽는다
func _lamp_man() -> void:
	for i in 12:
		g.place.dim("d%d" % i, 0.10)
	sfx.play("switch", -14.0, Vector3(13.0, 2.0, -23.6), "Hall")
	hear("멀리서 다가오는 발소리", 2.6)
	var p: Person = await g.bring("seek", g.place.sole(Vector3(14.2, 0, -23.8)), PI / 2)
	p.follow = false
	p.solid = false
	p.wave = 0.0
	p.feel({})
	p.step_snd = "step_floor"
	p.step_db = -4.0
	p.reach("R", 1.0, Vector3(-0.16, 1.18, 0.34))
	var torch := add("Flash", Transform3D(), 1 | 8)
	var l := Lamps.make({"type": "spot", "color": "#fff2d0", "energy": 14.0, "pos": [0, 0, 0], "target": [0, 0, -1], "shadow": false, "range": 13.0, "decay": 0.7, "angle": 0.36, "penumbra": 0.7})
	g.add_child(l)
	made.append(l)
	var flare := _flare()
	var aim := {"at": Vector3(5.0, 0.6, -23.6)}
	var hold := func():
		while is_instance_valid(l) and p in g.cast:
			var h: Vector3 = p.hand_pos("R") + Vector3(0, 0.03, 0)
			var dir: Vector3 = (aim["at"] - h).normalized()
			l.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), h + dir * 0.16)
			torch.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), h + dir * 0.02)
			var k := clampf(dir.dot((me() - h).normalized()), 0.0, 1.0)          # 나를 비출수록 눈부시다
			flare.global_transform = Transform3D(Basis().scaled(Vector3.ONE * lerpf(0.10, 1.0, pow(k, 14.0))), h + dir * 0.17)
			await tick()
	hold.call()
	g.spot("who", func(): return p.eye_pos(), "", 0.0, 0.2, 20.0)
	g.goals = ["who"]
	p.go(g.place.ground(Vector3(6.55, 0, -23.75)), 0.85)
	await until(func(): return not p.walking() or p.at.distance_to(g.feet) < 1.9)
	p.stop()
	g.unspot("who")
	g.goals = []
	cue = {"look": func(): return p.eye_pos()}
	await wait(0.8)
	var to := door402.mid() + Vector3(-0.12, 1.42, 0.08)
	var from: Vector3 = aim["at"]
	await slide(0.0, 1.0, 1.2, func(k): aim["at"] = from.lerp(to, k))
	p.eyes_on = to
	await wait(2.6)
	p.eyes_on = me
	await slide(0.0, 1.0, 0.9, func(k): aim["at"] = to.lerp(me() + Vector3(0, -0.25, 0), k))
	await wait(0.9)
	await line("e3_n1", null, 1.4)
	g.free = false
	sfx.bed({}, 0.4)
	hud.black = 1.0

# 전등 불빛이 번져 보이는 것
func _flare() -> MeshInstance3D:
	var gr := Gradient.new()
	gr.offsets = [0.0, 0.10, 0.28, 1.0]
	gr.colors = [Color(1.0, 0.97, 0.88), Color(1.0, 0.93, 0.76), Color(0.30, 0.26, 0.18), Color(0, 0, 0)]
	var tx := GradientTexture2D.new()
	tx.gradient = gr
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = tx
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.3, 1.3)
	q.mesh = qm
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(q)
	made.append(q)
	return q

# ================= 그리고, 오후 =================
const TABLE := Vector3(2.05, 0.31, 2.15)
const MOM_AT := Vector3(2.05, 0.0, 1.40)
const EYE := Vector3(2.05, 0.90, 2.90)
const BOX_IN := Transform3D(Basis(), Vector3(0.02, -0.38, -0.56))
const HOMEWIN := Vector3(0.0, 1.35, 1.95)
var mom: Person
var hd: Door

func pm(_first: bool) -> void:
	hud.black = 1.0
	sfx.bed({"bus_run": -10.0}, 1.4)
	await card("line", "그리고, 오후", 3.2)
	sfx.play("bus_door", -12.0)
	sfx.bed({}, 1.2)
	g._want(["mom", "halme", "harab", "ajeo", "ajum", "chung", "worker", "boy", "girl2"].map(func(p): return "res://se/people/%s.glb" % p))
	await g.enter("home")
	g.feet = g.place.ground(Vector3(-1.75, -0.32, 3.75))
	g.eye_y = g.feet.y
	g.yaw = -PI / 2 + 0.5
	g.pitch = 0.0
	g._mood(true)
	g.clocks(["HOMECLOCK"], 2, 40)
	hd = g.door("home", ["HOMEDOOR"], Vector3(-0.10, 0, 2.91), Vector3(0, 0, 0.90), 1.35)
	hd.snd_open = "wood_open"
	hd.snd_shut = "wood_shut"
	hd.db = -8.0
	sfx.bed({"city": -9.0, "wind": -16.0, "kids": -17.0}, 1.6)
	sfx.near("stew", "gas", Vector3(2.7, 0.95, 0.3), -14.0, 0.8)
	mom = await g.bring("mom", g.place.sole(Vector3(1.15, 0, 3.35)), PI / 2)
	mom.follow = false
	mom.solid = false
	mom.feel({"smile": 0.5, "eye_joy": 0.2})
	var bx: Node3D = add("BoxFood", Transform3D(), 1)
	g.take(bx, BOX_IN)
	if skip < 1:
		g.free = true
		await fade(0.0, 2.0)
		await do_("home", func(): return hd.mid() + Vector3(-0.05, 1.05, 0.0), "문 두드리기", "엄마 집 문 두드리기", "", 0.45, 1.9)
		sfx.play("put_hard", -8.0, hd.mid() + Vector3(0, 1.2, 0))
		await wait(0.3)
		sfx.play("put_hard", -9.0, hd.mid() + Vector3(0, 1.2, 0))
		await wait(1.3)
		hd.open()
		mom.eyes_on = me
		await wait(0.9)
		cue = {"look": func(): return mom.eye_pos()}
		await line("e4_mo1", mom, 0.6)
		cue = {}
		mom.eyes_on = null
		_mom_in()
		await reach_to("in", Vector3(1.0, 1.0, 3.3), func(): return g.feet.x > 0.35, "안으로 들어가기")
		sfx.bed({"city": -20.0, "indoor": -14.0, "kids": -13.0}, 1.0)
		hd.shut()
		await do_("put", Vector3(3.55, 0.05, 3.30), "반찬통 내려놓기", "씻은 반찬통 내려놓기", "", 0.4, 1.9)
	else:
		g.feet = g.place.ground(Vector3(2.9, 0, 3.0))
		g.eye_y = g.feet.y
		sfx.bed({"city": -20.0, "indoor": -14.0, "kids": -13.0}, 1.0)
		_mom_in()
		g.free = true
		await fade(0.0, 0.6)
	g.drop()
	bx.global_transform = Transform3D(Basis(Vector3.UP, 0.3), Vector3(3.65, 0.0, 3.40))
	sfx.play("box", -10.0, bx.global_position)
	await wait(0.3)
	await do_("sit", Vector3(2.05, 0.15, 2.88), "밥상 앞에 앉기", "엄마 맞은편에 앉기", "", 0.35, 2.0)
	await _lunch()
	await _three_pm()

func _mom_in() -> void:
	await mom.go(g.place.ground(Vector3(1.10, 0, 2.05)), 0.95)
	await mom.go(g.place.ground(Vector3(1.75, 0, 1.18)), 0.95)
	mom.turn_to = PI
	await wait(0.5)
	sit_on(mom, MOM_AT, PI, -0.72, false)
	mom.turn_to = PI
	mom.eyes_on = me

func _lunch() -> void:
	var from := me()
	g.seat = {"at": from}
	g.lead(TABLE + Vector3(0, 0.25, -0.35), 0.9)
	sfx.play("cloth", -14.0)
	await slide(0.0, 1.0, 1.3, func(k): g.seat["at"] = from.lerp(EYE, k))
	g.feet = g.place.ground(Vector3(2.05, 0, 3.10))
	g.eye_y = g.feet.y
	g.seat = {"at": EYE, "yaw": 0.0, "lim": 2.7, "lo": -1.1, "hi": 0.8, "hold": true}
	await wait(0.4)
	g.unlead()
	g.free = true
	await until(func(): return mom.pose == "sit", 6.0)
	await wait(1.4)
	# 엄마가 반찬을 밀어 준다
	var bc := add("Banchan1", Transform3D(Basis(Vector3.UP, 0.3), TABLE + Vector3(0.24, 0.002, -0.20)), 1)
	mom.eyes_on = func(): return bc.global_position
	mom.reach("R", 1.0, mom.sk.global_transform.affine_inverse() * (bc.global_position + Vector3(0, 0.06, -0.05)))
	await wait(0.8)
	var a := bc.global_position
	sfx.play("put_cup", -18.0, a)
	await slide(0.0, 1.0, 0.9, func(k):
		bc.global_position = a + Vector3(-0.06 * k, 0, 0.26 * k)
		mom.reach("R", 1.0, mom.sk.global_transform.affine_inverse() * (bc.global_position + Vector3(0, 0.06, -0.05))))
	mom.reach("R", 0.0)
	mom.eyes_on = me
	mom.feel({"smile": 0.65, "eye_joy": 0.3})
	await wait(0.4)
	await line("e4_mo2", mom, 0.4)
	await do_("eat", TABLE + Vector3(-0.05, 0.05, 0.16), "밥 먹기", "밥 먹기", "", 0.3, 1.9)
	for i in 2:
		sfx.play("spoon", -8.0, TABLE)
		await wait(1.9)
	mom.feel({"smile": 0.45})
	await wait(2.4)

func _three_pm() -> void:
	# 벽시계. 2시 59분, 초침이 돈다
	var ck: Vector3 = (g.place.find("HOMECLOCK") as Node3D).global_position
	g.clocks(["HOMECLOCK"], 2, 59)
	g.tod += 30.0
	g._hands()
	sfx.near("clock_", "clock", ck, -10.0, 1.0)
	hear("벽시계의 초침 소리", 2.6)
	g.lead(ck, 1.3)
	g.fov_to = 40.0
	await wait(3.4)
	g.fov_to = g.FOV
	g.unlead()
	sfx.play("spoon", -12.0, TABLE)
	await until(func(): return g.tod >= 15.0 * 3600.0 or g.tod >= 3.0 * 3600.0)
	# 오후 세 시. 아이들 소리가 뚝 끊긴다
	sfx.bed({"indoor": -20.0}, 0.05)
	sfx.hush_near()
	g.hands.clear()
	mom.feel({})
	mom.eyes_on = null
	await wait(1.6)
	sfx.play("spoon", -6.0, TABLE + Vector3(0, 0, -0.3))
	hear("숟가락을 내려놓는 소리", 2.2)
	await wait(1.8)
	mom.pose = "idle"
	mom.turn_to = PI / 2
	await wait(1.1)
	mom.turn_to = null
	mom.step_snd = "step_bare"
	mom.step_db = -8.0
	_mom_out()
	cue = {"look": func(): return mom.eye_pos()}
	await until(func(): return not mom in g.cast or mom.at.x < -0.4, 14.0)
	cue = {}
	await _street()

func _mom_out() -> void:
	await mom.go(g.place.ground(Vector3(1.05, 0, 1.9)), 0.8)
	await mom.go(g.place.ground(Vector3(0.75, 0, 3.32)), 0.8)
	hd.open()
	await wait(0.9)
	mom.way = PackedVector3Array([mom.at, Vector3(-0.30, -0.01, 3.36), Vector3(-0.85, -0.27, 3.36), Vector3(-1.45, -0.32, 3.36)])
	await until(func(): return not mom.walking(), 6.0)
	mom.turn_to = -PI / 2          # 자기 집 문을 보고 선다
	hd.shut()

# 창밖 골목. 양쪽으로 집집마다 사람들이 나와 자기 집 문을 보고 서 있다
func _street() -> void:
	var y := -0.27 - Place.SINK
	for q in [["ajum", Vector3(-4.35, y, 3.6), PI / 2], ["harab", Vector3(-4.35, y, -0.4), PI / 2], ["girl2", Vector3(-1.35, y, -2.6), -PI / 2], ["worker", Vector3(-4.35, y, -5.2), PI / 2], ["halme", Vector3(-1.35, y, -7.0), -PI / 2], ["boy", Vector3(-4.35, y, -9.8), PI / 2], ["chung", Vector3(-1.35, y, 7.6), -PI / 2], ["ajeo", Vector3(-4.35, y, 8.6), PI / 2]]:
		var p: Person = await g.bring(q[0], q[1], q[2])
		p.follow = false
		p.solid = false
		p.wave = 0.0
		p.reach("R", 0.0)
		p.reach("L", 0.0)
		p.held = null
		p.feel({})
	for z in [-8.0, -3.0, 2.5, 8.0]:             # 환한 대낮
		lamp({"type": "omni", "color": "#fff0d0", "energy": 3.4, "pos": [-2.9, 3.4, z], "shadow": false, "range": 8.0, "decay": 0.8}, 1 | 8)
	g.seat = {"at": EYE, "to": Vector3(1.35, 0, 2.95), "yaw": 0.0, "lim": 2.7, "k": 0.0}
	g.spot("win", HOMEWIN, "창밖 보기", 1.5, 0.4, 14.0)
	task("창밖 보기", ["win"])
	await press("win")
	g.unspot("win")
	done()
	var from := me()
	g.seat = {"at": from}
	g.lead(Vector3(-4.0, 0.9, -0.6), 0.9)
	await slide(0.0, 1.0, 1.1, func(k): g.seat["at"] = from.lerp(Vector3(0.14, 1.36, 2.32), k))
	g.feet = g.place.ground(Vector3(0.45, 0, 2.32))
	g.eye_y = g.feet.y
	g.seat = {"at": Vector3(0.14, 1.36, 2.32), "yaw": PI / 2, "lim": 1.15, "lo": -0.8, "hi": 0.6, "hold": true}
	g.unlead()
	g.free = true
	cue = {"look": Vector3(-4.2, 0.9, 6.5)}
	await wait(4.6)
	cue = {"look": Vector3(-2.6, 0.9, -7.0)}
	await wait(4.6)
	cue = {"look": Vector3(-3.6, 0.9, 1.0)}
	# 등 뒤에서
	sfx.play("chair", -9.0, MOM_AT + Vector3(0, 0.3, 0))
	hear("등 뒤에서 밥상 당기는 소리", 2.6)
	await wait(3.2)
	sfx.play("coats", -10.0, MOM_AT + Vector3(0, 0.5, 0))
	hear("누가 엄마 자리에 앉는 소리", 2.8)
	await wait(4.2)
	cue = {}
	sfx.play("spoon", -2.0, TABLE)
	hear("숟가락이 그릇에 닿는 소리", 2.4)
	await slide(0.0, 1.0, 3.4, func(k): hud.white = k)
	g.free = false
	sfx.bed({}, 1.0)
	await wait(1.6)
	await card("title", "세", 7.0)
	await wait(0.8)
	hud.black = 1.0
	hud.white = 0.0
	clear_made()
