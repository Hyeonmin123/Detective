# 다섯째 밤, 이설. 지하에서 뛰어 올라온다 → 문에 비친 이설을 코트가 덮는다 → 슬리퍼 소리가 섞여 멀어진다 → 401호 벽이 하얗다 [초안]
extends Night

const STEPS := ["n5", "n5_ledger"]
const HERE := Vector3(5.95, 8.1, 0.80)         # 이설이 선 쪽이 문에 비치는 자리
const HERS := Vector3(2.35, 8.1, 0.64)

func n5(_first: bool) -> void:
	hud.black = 1.0
	await house(5, 2, 57, 0.0, ["401"])
	past_rows(5)
	await neighbours()
	g.send_off(taeo)
	g._want(["res://se/people/lord.glb"])
	lord = Lord.new(self)
	lord.day = 5
	sfx.hush_near("fridge")
	g.feet = g.place.ground(Vector3(-0.15, 0, 2.35))
	g.eye_y = g.feet.y
	g.yaw = -PI / 2
	g.pitch = 0.0
	g.seat = null
	g._mood(true)
	if skip == 0:
		await _run_up()
	else:
		for n in [1, 2, 3]:
			floor_off(n)
		g.free = true
		set_stand(HERE)
		await fade(0.0, 0.5)
	# 숨이 가라앉지 않는다
	for i in 3:
		sfx.play("breath0", -6.0 - i, null, "", 1.12 - 0.04 * i)
		await wait(0.75 + 0.2 * i)
		sfx.play("breath1", -6.0 - i, null, "", 1.12 - 0.04 * i)
		await wait(0.7 + 0.25 * i)
	g.clocks(CLOCKS, 3, 0)
	await three(0.9, 4)
	cue = {"look": func(): return isul.eye_pos()}
	await line("n5_i1", isul, 0.7)
	await line("n5_n1", null, 0.6)
	await line("n5_i2", isul, 1.6)
	cue = {}
	beat = "climb"
	await up_stairs()
	await lord.steps([Vector3(2.4, 8.1, 1.25)], 0.84)
	await wait(2.6)
	await _covered()
	# 다시 걷기 시작한다. 걸음마다 신발이 다르고, 이제 슬리퍼가 섞인다
	lord.day = 6
	lord.n = 0
	lord.db = -9.0
	lord.at = Vector3(2.4, 8.1, 1.25)
	await lord.steps([Vector3(0.5, 8.1, HALL + 0.1)], 0.80, 0.42)
	say("n5_me1")
	await wait(0.4)
	lord.bus = "Deep"
	lord.db = -5.0
	await lord.steps([Vector3(-2.3, 6.75, 2.3), Vector3(1.0, 5.4, 4.2)], 0.76, 0.6)
	await wait(2.6)
	slide(0.6, 0.0, 1.5, func(k): _dread(k))
	cue = {}
	await four_([])

func _run_up() -> void:
	# 이설이 앞서 뛰어 올라간다
	for s in ["L", "R"]:
		isul.reach(s, 0.0)
		isul.arm[s][0] = 0.0
	isul.put(g.place.sole(Vector3(0.75, 0, 2.75)), 0.0)
	isul.eyes_on = null
	isul.solid = false
	isul.step_snd = "step_slip"
	isul.step_db = -12.0
	isul.stair_speed = 1.5
	sfx.bed({"indoor": -3.0, "wind": -16.0}, 0.6)
	g.speed_k = 1.9
	g.free = true
	_ahead()
	_chase()
	await fade(0.0, 0.5)
	await reach_to("here", HERE + Vector3(0, 1.0, 0), func(): return g.feet.y > 7.6 and near_(g.feet, HERE, 1.1), "4층 문 앞까지 뛰기")
	g.speed_k = 1.0
	beat = "door"
	await stand(HERE)
	await until(func(): return isul.at.y > 7.6 and near_(isul.at, HERS, 0.3), 6.0)
	_pose()

func near_(a: Vector3, b: Vector3, r: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() < r

func _dread(k: float) -> void:
	g.dread = k
	g._apply_mood()

func _ahead() -> void:
	await isul.go(g.place.sole(HERS), 2.5, 0.0)

func _pose() -> void:
	isul.follow = false
	isul.eyes_on = Vector3(2.35, 9.45, 0.0)
	isul.reach("L", 1.0, Vector3(0.025, 0.95, 0.13))
	isul.reach("R", 1.0, Vector3(-0.030, 0.97, 0.155))

# 지나온 층의 불이 뒤에서 꺼진다
func _chase() -> void:
	for n in [1, 2, 3]:
		await until(func(): return g.feet.y > n * 2.7 - 1.0, 12.0)
		if g.place == null or g.place.key != "villa":
			return
		floor_off(n)

# 철문에 흐리게 비친 이설을 큰 코트가 천천히 덮는다. 이설은 소리를 내지 않는다
func _covered() -> void:
	var a: Person = await ghost("isul#2", g.place.sole(Vector3(5.21, 8.1, 1.00)), 0.0)
	var b: Person = await ghost("lord#2", g.place.sole(Vector3(3.10, 8.1, 1.45)), 0.0)
	b.scale = Vector3.ONE * 1.12
	a.reach("L", 1.0, Vector3(0.025, 0.95, 0.13))
	a.reach("R", 1.0, Vector3(-0.030, 0.97, 0.155))
	shine()
	mirror.strength(0.0)
	var glass := Vector3(5.62, 9.45, 0.0)
	cue = {"look": glass}
	slide(float(g.seat["lim"]), 0.50, 3.0, func(k): g.seat["lim"] = k)
	await slide(0.0, 1.0, 3.5, func(k): mirror.strength(k))
	await until(func(): return in_view(glass, 0.75), 6.0)
	await wait(2.6)
	sfx.play("coats", -10.0, Vector3(2.4, 9.3, 1.1), "Hall")
	hear("옷자락이 스치는 소리", 2.4)
	g.send_off(isul)
	slide(0.0, 0.6, 7.0, func(k): _dread(k))
	var p := b.at
	await slide(0.0, 1.0, 6.5, func(k): b.put(p.lerp(Vector3(5.06, p.y, 1.26), k), 0.0))
	a.visible = false
	sfx.play("coats", -14.0, Vector3(2.4, 9.3, 1.1), "Hall", 0.9)
	await wait(3.2)
	await slide(1.0, 0.0, 2.8, func(k): mirror.strength(k))
	g.send_off(a)
	g.send_off(b)

# ================= 장부 =================
func n5_ledger(first: bool) -> void:
	if first:
		past_rows(5)
		await after_four(5, ["401"])
	my_rows()
	var wr: Node3D = g.place.find("401:WRITING")
	wr.visible = false
	cue = {}
	await take_book()
	room_door()
	set_room(false)
	_light_loop()
	fridge_near()
	var d1 := unit_door("401", 2.35, 8.1, "문 열기")
	await enter_by("401", Vector3(2.2, 9.4, -2.6), "room401", "401호 문 열어 보기")
	sfx.bed({"indoor": -12.0, "wind": -14.0}, 1.0)
	await wait(1.2)
	await said("n5_me2", 0.4)
	var it := [{"id": "white", "at": NAMES, "label": "하얀 벽 보기", "reach": 2.2, "in": "room401", "opts": [["이설 적기", "이설", "isul"], ["내 이름 적기", my_name(), "noname"]]}]
	for q in ITEMS:
		var p := put_at(q[0])
		it.append({"id": q[0], "at": p[0], "in": "room402", "label": "%s 보기" % ("컵" if q[0] == "cups" else q[1]), "opts": [["%s 적기" % ("컵" if q[0] == "cups" else q[1]), "컵" if q[0] == "cups" else q[1], ""]]})
	plan = ["it:white"]
	after = ""
	var v := await look_for("없어진 것 하나를 찾아 장부에 적기", it)
	if v == "isul":
		await said("n5_me3", 0.5)
		await said("n5_me4", 0.6)
	elif v == "noname":
		await _noname(wr, d1)
	if v != "none" and g.zone_at(g.feet) != "room402":
		await go_home_("방으로 돌아가기")
	await finish_night(v, "" if v == "none" else v)

# 내 이름을 냈다. 장부에 쓴 이름이 지워지고, 벽 글씨와 이설이 돌아온다
func _noname(wr: Node3D, d1: Door) -> void:
	var r: Dictionary = rows[-1]
	sfx.play("paper", -6.0)
	hud.paper = {"kind": "ledger", "a": 0.0, "rows": rows, "opts": [], "choose": false}
	await slide(0.0, 1.0, 0.4, func(k): hud.paper["a"] = k)
	await wait(0.6)
	await slide(1.0, 0.0, 2.6, func(k): r["k"] = k)
	r["t"] = ""
	r["k"] = 1.0
	await wait(1.4)
	sfx.play("paper", -8.0)
	await slide(1.0, 0.0, 0.3, func(k): hud.paper["a"] = k)
	hud.paper = {}
	g.save["noname"] = true
	for l in wr.get_children():
		if l is Label3D:
			l.text = ""
	wr.visible = true
	await wait(1.6)
	d1.open()
	isul = await g.bring("isul", g.place.sole(Vector3(2.62, 8.1, 0.95)), PI)
	isul.auto_layer = true
	isul.solid = false
	isul.eyes_on = me
	isul.feel({"brow_up": 0.25})
	cue = {"look": func(): return isul.eye_pos()}
	g.lit(isul, 0.35)
	await line("n5_i3", isul, 1.4)
	g.lit(null)
	cue = {}
	isul.go(g.place.ground(Vector3(1.05, 8.1, 1.05)), 0.9, -PI / 2)
