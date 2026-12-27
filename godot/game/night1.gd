# 첫째 밤, 컵. 2시 50분에 깬다 → 복도에 다들 나와 서 있다 → 세 시부터 네 시까지 문을 보고 선다 → 없어진 컵을 장부에 적는다
extends Night

const STEPS := ["night1", "hour", "ledger"]
const TAEO_DOOR := Vector3(9.25, 9.45, 0.0)

func time_now() -> Array:
	return [2, 50] if g.save.get("at", "") != "ledger" else [4, 0]

func set_up() -> void:
	hud.black = 1.0
	await g.enter("villa")
	await neighbours()
	villa_ready()
	hang_door()
	place_all()
	var beer: Node3D = add("Beer", Transform3D(Basis(Vector3.UP, 0.7), Vector3(5.86, 8.942, -5.42)), 4)
	beer.name = "BeerLeft"
	moon()

func night1(_first: bool) -> void:
	await set_up()
	await neighbours()
	await wake_lord()
	await alarm_()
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

func corridor() -> void:
	beat = "corridor"
	g.place.find("MY_SHOES").visible = false          # 신고 나왔다
	sfx.bed({"indoor": -3.0, "wind": -16.0}, 1.2)
	_all_out()
	await until(func(): return seen_out or did.has("stand"), 6.0)
	if seen_out:                                     # 태오는 제 문을 보고 섰다가 내가 나오면 한 번 돌아보고 만다
		taeo.eyes_on = me
		await wait(1.8)
		taeo.eyes_on = TAEO_DOOR
		await wait(0.7)
	await to_stand()

func hour(first: bool) -> void:
	if first:
		await set_up()
		await neighbours()
		await wake_lord()
		set_stand()
		g.yaw = 0.0
		g.pitch = 0.0
		g._mood(true)
		sfx.bed({"indoor": -3.0, "wind": -16.0}, 1.0)
		await fade(0.0, 1.0)
	g.free = true
	g._want(["res://se/people/lord.glb"])
	if first:
		lord = Lord.new(self)
		door402.open_a = 1.42                          # 이 한 시간 동안은 안으로 열린다
	_push_loop()
	if taken:                                          # 붙잡혔다가 되돌아왔다
		taken = false
		say("again_me1")
	if skip == 0:
		beat = "isul"
		await wait(1.4)
		await line("night1_i1", isul, 0.3)
		await line("night1_i2", isul, 0.3)
		beat = "door"
		await wait(2.6)
	# 세 시. 아래층부터 불이 꺼진다
	for n in [1, 2, 3, 4]:
		await floor_off(n)
		await wait(1.2 if n < 4 and skip == 0 else 0.0)
	set_room(false)
	sensor_auto = false
	sensor(false)
	sfx.bed({"wind": -21.0}, 1.2)
	slide(0.0, 1.0, 5.0, func(k):
		for q in night_lamps:
			q[0].light_energy = q[1] * k)
	await wait(3.0)
	var parts := [below, climb, my_room, come_out, four]
	if skip > 2:
		g.seat["lim"] = NARROW
	for i in range(maxi(0, skip - 1), parts.size()):
		await (parts[i] as Callable).call()

# 1층과 2층, 3층. 문이 열렸다 닫히고, 걸음마다 신발이 다른 발소리가 옮겨 간다
func below() -> void:
	beat = "below"
	lord.bus = "Deep"
	lord.db = 1.0
	lord.at = Vector3(8.9, 0.0, 0.8)
	sfx.play("steel_open", -1.0, Vector3(9.25, 1.0, 0.0), "Deep")
	hear("아래층에서 문이 열리는 소리", 2.2)
	await wait(2.2)
	shut_door(Vector3(9.25, 1.0, 0.0), "Deep", -2.0)
	await wait(1.2)
	hear("발소리", 1.8)
	await lord.steps([Vector3(5.8, 0.0, 0.8)])
	say("hour_me1")
	await lord.steps([Vector3(2.4, 0.0, 0.8)])
	sfx.play("steel_open", -1.0, Vector3(2.35, 1.0, 0.0), "Deep")
	await wait(1.9)
	shut_door(Vector3(2.35, 1.0, 0.0), "Deep", -2.0)
	await wait(0.8)
	lord.at = Vector3(-0.4, 0.4, 4.3)
	await lord.steps([Vector3(-2.4, 1.35, 4.2), Vector3(-0.2, 2.7, 2.3)], 0.80, 0.62)
	# 2층
	sfx.play("steel_open", -1.0, Vector3(5.8, 3.7, 6.6), "Deep")
	hear("2층에서 문이 열리는 소리", 2.2)
	await wait(2.2)
	shut_door(Vector3(5.8, 3.7, 6.6), "Deep", -2.0)
	await wait(0.6)
	lord.at = Vector3(1.0, 2.7, 4.0)
	await lord.steps([Vector3(-2.4, 4.05, 4.2), Vector3(-0.2, 5.4, 2.3)], 0.80, 0.62)
	# 3층
	beat = "taeo"
	taeo.eyes_on = TAEO_DOOR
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
	back_to = 2
	at_back = true
	sfx.play("coats", -15.0, Vector3(5.3, 9.0, HALL), "Hall")
	await wait(2.1)
	sfx.play("keys", -19.0, Vector3(5.4, 9.0, HALL), "Hall")
	await wait(1.4)
	await settled()
	await lord.steps([Vector3(7.4, 8.1, HALL)], 0.86)
	await wait(1.4)
	await lord.steps([Vector3(2.5, 8.1, HALL)], 0.80)
	sfx.play("steel_open", -11.0, Vector3(2.35, 9.1, 0.0), "Hall")
	hear("401호 문이 열리는 소리", 2.2)
	await wait(1.7)
	shut_door(Vector3(2.35, 9.1, 0.0), "Hall", -10.0)
	beat = "door"
	await wait(1.4)
	sfx.play("paper", -8.0, Vector3(2.35, 9.1, -2.0), "Wall")
	await wait(1.4)
	sfx.play("wood_open", -8.0, Vector3(2.0, 9.1, -3.0), "Wall")
	await wait(1.5)
	sfx.play("steel_open", -11.0, Vector3(2.35, 9.1, 0.0), "Hall")
	await wait(1.5)
	shut_door(Vector3(2.35, 9.1, 0.0), "Hall", -10.0)
	await wait(0.7)
	lord.at = Vector3(2.6, 8.1, HALL)
	await lord.steps([Vector3(5.7, 8.1, HALL + 0.05)], 0.88)
	back_to = 3
	at_back = true
	await wait(1.8)

func my_room() -> void:
	await settled()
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
	await walk_in()
	say("hour_me6")
	await wait(1.8)
	# 안에서 불이 켜진다. 문 밑으로 빛이 새고, 발 그림자가 지나간다
	beat = "listen"
	under(true)
	sfx.play("switch", -4.0, Vector3(4.9, 9.4, -0.3), "Wall")
	await wait(1.1)
	lord.bus = "Wall"
	lord.db = 2.0
	lord.at = Vector3(5.8, 8.22, -0.6)
	shadow(5.95, 5.60, 1.6)
	await rummage(spot_of("cups"))               # 컵을 둔 자리로 곧장 간다
	if behind_door(spot_of("cups")) != "":
		say("hide_me1")
	await lord.steps([Vector3(5.9, 8.22, -2.4)], 0.82)
	sfx.play("tap_run", 7.0, Vector3(6.5, 9.1, -2.8), "Wall")
	hear("방 안에서 수도꼭지를 트는 소리", 2.6)
	await wait(2.4)
	say("hour_me3")
	await wait(2.7)
	sfx.play("pour", -3.0, Vector3(6.4, 9.1, -2.6), "Wall")
	hear("컵에 물을 따르는 소리", 2.4)
	await wait(2.8)
	sfx.play("put_cup", -5.0, Vector3(6.4, 9.1, -2.6), "Wall")
	await wait(1.2)
	await lord.steps([Vector3(5.6, 8.22, -5.0)], 0.82)
	sfx.play("chair", 0.0, Vector3(6.0, 8.3, -6.0), "Wall")
	hear("의자를 끄는 소리", 2.2)
	await wait(2.6)
	await lord.steps([Vector3(4.7, 8.22, -5.6)], 0.86)
	sfx.play("bed", -1.0, Vector3(4.2, 8.7, -5.6), "Wall")
	hear("침대가 눌리는 소리", 2.4)
	await wait(3.0)
	sfx.play("bed", -4.0, Vector3(4.2, 8.7, -5.6), "Wall")
	await wait(1.8)
	await lord.steps([Vector3(5.7, 8.22, -1.0)], 0.70, 0.72)
	shadow(5.45, 5.72, 0.9)
	await wait(1.2)
	sfx.play("switch", -4.0, Vector3(4.9, 9.4, -0.3), "Wall")
	under(false)
	await wait(1.6)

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
	await wait(2.6)
	await chin(foot_lamp)
	sfx.play("keys", -24.0, Vector3(5.5, 9.0, 0.35), "Hall")
	await wait(2.4)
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
	say("hour_me7")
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

# 위에서 큰 손이 내려와 내 턱을 들어 올린다. 고개를 숙이고 버티면 놓아준다. 얼굴이 보일 만큼 들리면 붙잡힌다
const FACE := -0.12
func chin(foot_lamp: Light3D) -> void:
	beat = "chin"
	back_to = 4
	var q: Person = lord.body
	var soft: bool = hud.soft
	for s in [["L", 1.0], ["R", -1.0]]:
		q.hand_to[s[0]] = [Vector3(0, 0.35, 1), Vector3(0, 1, 0), 0.25]
	var put := func(k: float, up: float):
		for s in [["L", 1.0], ["R", -1.0]]:
			q.arm[s[0]] = [k, k, Vector3(0.15 * s[1], lerpf(1.52, 1.29, k) + 0.10 * up, 0.40 - 0.10 * up)]
	sfx.play("coats", -13.0, Vector3(5.5, 9.4, 0.5), "Hall")
	hear("소매가 스치는 소리", 2.2)
	await slide(0.0, 1.0, 2.2, func(k): put.call(k, 0.0))
	sfx.cut_air(true, 0.4)
	g.shake = 0.0 if soft else 0.25
	sfx.play("cloth", -12.0)
	task("고개를 숙이고 버티기", [], "chin_me1")
	slide(-1.02, 0.35, 0.5, func(k): g.seat["hi"] = k)
	var t := 0.0
	var full := false
	var e0 := foot_lamp.light_energy
	while t < 6.0:
		var dt := await tick()
		t += dt
		g.turn(Vector2(0, -dt * (0.26 + 0.05 * t) * (0.75 + 0.45 * sin(t * 2.6)) * smoothstep(0.0, 0.8, t)))
		put.call(1.0, clampf(g.pitch + 1.02, 0.0, 1.0))
		foot_lamp.light_energy = e0 * clampf(1.0 - (g.pitch + 1.02) / 0.05, 0.0, 1.0)          # 고개가 들리면 바짓단이 어둠에 묻힌다
		if g.pitch > -0.965 and not full:          # 옷자락 위쪽까지 보이게 되면 온몸을 까맣게 세운다
			full = true
			Lord.black(q)
		if g.pitch > FACE:
			await _seen_face(q)
	done()
	g.note("버팀")
	slide(g.pitch, -1.02, 1.0, func(k): g.seat["hi"] = k)
	var e1 := foot_lamp.light_energy
	slide(0.0, 1.0, 1.8, func(k): foot_lamp.light_energy = lerpf(e1, e0, k))
	sfx.play("cloth", -14.0)
	await slide(1.0, 0.0, 1.6, func(k): put.call(k, 0.0))
	sfx.cut_air(false, 4.0)
	if full:
		await until(func(): return g.pitch < -0.80, 3.0)
		Lord.black(q, true)
	beat = "feet"
	await wait(1.0)

# 얼굴 자리에 까만 종이가 겹겹이 붙어 있다. 그것이 허리를 굽혀 온다
func _seen_face(q: Person) -> void:
	g.note("얼굴을 봄")
	done()
	mind.clear()
	q.visible = false
	q.arm = {}
	g.seat = null
	g.free = false
	await loom(Vector3(5.66, g.feet.y, -0.10), Vector3(5.56, g.feet.y, 0.26), 0.7, "바로 앞")
	await wait(2.0)
	taken = true
	g.again("hour.4")
	await until(func(): return false)

func four() -> void:
	await wait(1.8)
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
	_stay_up()
	g.spot("book", ledger_book.global_position, "장부 챙기기", 1.7, 0.14)
	task("문고리에 걸린 장부 챙기기", ["book"])
	await press("book")
	g.unspot("book")
	done()
	sfx.play("paper", -6.0)
	g.take(ledger_book, LEDGER_IN)
	g.layers(ledger_book, 1 | 4)
	hang_door()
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
	if not room_on:
		task("불 켜기", ["light"])
		await until(func(): return room_on)
	done()
	var v := await search()
	await hang_up()
	await sleep_(v != "none")
	if v == "none":
		g.jump = "end3"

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
	left_open(spot_of("cups"))
	if spot_of("blanket") == "bed":
		var b: Node3D = g.place.find("IT_BLANKET")
		var x := b.global_transform
		b.global_transform = Transform3D(Basis(Vector3.UP, 0.38) * x.basis, x.origin + Vector3(0.10, 0, 0.22))

func search() -> String:
	var it := []
	for q in ITEMS:
		var id: String = q[0]
		var p := put_at(id)
		if id == "cups":
			it.append({"id": "cups", "at": p[0], "spot": spot_of(id), "label": "%s 보기" % p[1], "say": ["ledger_me2"], "opts": [["파란 컵 적기", "파란 컵", "cup"]]})
			it.append({"id": "cup", "at": WASHED + Vector3(0, 0.04, 0), "label": "컵 보기", "say": ["ledger_me2"], "opts": [["파란 컵 적기", "파란 컵", "cup"]]})
	it.append_array(same_items(["cups"]))
	after = ["ledger_me3"]
	rows = []
	plan = ["it:plant", "it:plant", "it:cup"]
	var v := await look_for("없어진 것 하나를 찾아 장부에 적기", it, "ledger_me1")
	if v != "none":
		keep_rows()
	return v
