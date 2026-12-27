# 셋째 밤, 옆집. 태오가 방에서 기다린다 → 문이 닫히고 불빛이 가늘어진다 → 방망이가 굴러온다(놀람 2) → 403호 자리가 벽이다 [초안]
extends Night

const STEPS := ["n3", "n3_ledger"]
const X3 := 9.25                       # 403호 문

var line3: MeshInstance3D
var lamp3: Light3D

func n3(_first: bool) -> void:
	hud.black = 1.0
	if skip == 0:
		await card("line", "셋째 밤", 2.4)
	await wake(3, _others3)
	_knock()
	await to_stand()
	g.unspot("knock")
	if skip < 3:                                 # 확인용: n3.3이면 태오의 문이 열리는 데부터
		await _visits3()
	else:
		await three()
		await lord.show_(Vector3(8.95, 8.06, 0.98), 0.0)
	var in_ := Vector3(X3, 9.6, -0.9)
	# 문이 열린 만큼 방의 불빛이 복도 바닥으로 새어 나온다
	var d: Door = unit_door("403", X3, 8.1)
	d.sec = 1.8
	d.db = -10.0
	var spill := lamp({"type": "spot", "color": "#ffd9a6", "energy": 15.0, "pos": [X3 + 0.1, 10.1, -1.9], "target": [X3 - 0.1, 8.1, 1.3], "shadow": true, "range": 6.5, "decay": 0.8, "angle": 0.62, "penumbra": 0.5}, 1 | 8)
	mute_push = true
	d.open()
	hear("403호 문이 열리는 소리", 2.4)
	cue = {"look": Vector3(9.0, 8.3, 1.2)}
	slide(float(g.seat["lim"]), 1.12, 2.0, func(k): g.seat["lim"] = k)
	await wait(2.4)
	await march([Vector3(9.18, 8.06, 0.35), Vector3(X3, 8.12, -0.75)], 0.6)      # 불이 켜진 403호 안으로 걸어 들어간다
	lord.hide_()
	await wait(1.2)
	if skip < 3:
		await line("n3_t1", in_, 1.6)
		await line("n3_t2", in_, 0.7)
		sfx.play("bat_fall", -7.0, Vector3(9.0, 8.2, -0.5), "Hall")
		hear("방망이가 바닥에 떨어지는 소리", 2.4)
		sfx.cut_air(true, 0.8)
		await wait(6.5)
		await line("n3_t3", in_, 1.8)
	await _drawn(d, spill)
	await until(func(): return d.k == 0.0)
	spill.visible = false
	g.send_off(taeo)
	g.send_off(g.folk["lord#3"])
	await wait(1.6)
	# 문 밑의 불빛이 천천히 가늘어진다
	slide(0.0, 0.4, 14.0, func(k): _dread(k))
	slide(1.12, NARROW, 18.0, func(k): g.seat["lim"] = k)
	slide(1.0, 0.0, 14.0, func(k):
		line3.scale = Vector3(1.0, 1.0, maxf(k, 0.02))
		lamp3.light_energy = 1.1 * k)
	for i in 3:
		await wait(1.6)
		sfx.play("breath0", -9.0)
		await wait(2.3)
		sfx.play("breath1", -9.0)
	line3.visible = false
	lamp3.visible = false
	await wait(4.5)
	await _roll()
	await wait(3.0)
	lord.hide_()
	wall("403")
	_told_you()
	await four_([[isul, "401", 2.35, 0.0]])

# 불이 켜지면 이설이 벽을 보고 한마디 하고 들어간다
func _told_you() -> void:
	await until(func(): return beat == "home")
	await aside("n3_i1", isul)

# 401호와 내 방에 들렀다가 403호 앞에 선다
func _visits3() -> void:
	await wait(2.0)
	beat = "door"
	await three()
	await up_stairs(true)
	# 401호에 들어갔다 나온다
	await lord.steps([Vector3(2.4, 8.1, 1.0)], 0.84)
	await _visit("401", 2.35, 5.0)
	await lord.steps([Vector3(5.2, 8.1, HALL)], 0.84)
	at_back = true
	sfx.play("coats", -15.0, Vector3(5.3, 9.0, HALL), "Hall")
	await wait(1.9)
	await go_into_mine()
	lord.bus = "Wall"
	lord.db = 0.0
	lord.at = Vector3(5.9, 8.22, -0.7)
	# 침대에 누워 내 책을 읽는다
	await rummage("bed")
	if not lost("books"):
		for i in 3:
			sfx.play("page", 3.0, Vector3(4.2, 8.9, -6.0), "Wall")
			if i == 0:
				hear("책장을 넘기는 소리", 2.4)
			await wait([2.6, 3.1, 1.8][i])
	await lord.steps([Vector3(5.8, 8.22, -1.2)], 0.82)
	await wait(0.6)
	# 내 방에서 나와 옆으로 간다
	lord.hide_()
	await walk_out([Vector3(6.30, 8.06, 0.90), Vector3(8.95, 8.06, 0.98)])
	await until(func(): return not lord.body.walking(), 9.0)
	await wait(2.6)

# 태오가 문밖으로 뛰어나와 나를 본다. 열린 문 뒤에서 긴 소매 둘이 나와 태오를 감싸고 천천히 도로 데려간다. 다치게 하는 모습도 비명도 없다
func _drawn(d: Door, spill: Light3D) -> void:
	var q := await big("lord#3")
	q.scale = Vector3.ONE * 1.04
	q.stoop = 0.55
	q.put(Vector3(X3 + 0.24, 8.18 - Place.SINK, -3.0), PI)
	taeo = await g.bring("taeo", Vector3(X3 - 0.02, 8.18 - Place.SINK, -1.7), PI)
	taeo.follow = false
	taeo.solid = false
	taeo.step_snd = "step_squeak"
	taeo.step_db = -8.0
	taeo.feel({"brow_sad": 0.6, "wide": 0.7})
	taeo.speed = 2.5
	taeo.way = PackedVector3Array([taeo.at, Vector3(X3 - 0.02, 8.10 - Place.SINK, 0.30), Vector3(X3 - 0.04, 8.10 - Place.SINK, 1.24)])      # 바깥으로 열린 문에 가리지 않게 난간까지 나온다
	slide(float(g.seat["lim"]), 1.50, 0.6, func(k): g.seat["lim"] = k)
	var look := func(): return taeo.eye_pos()
	cue = {"look": look}
	g.lead(look, 0.55 if not hud.soft else 1.0)
	await until(func(): return not taeo.walking(), 4.0)
	sfx.play("put_hard", -13.0 if not hud.soft else -20.0, Vector3(X3 - 0.1, 9.1, 1.5), "Hall")
	taeo.eyes_on = me
	taeo.turn_to = atan2(X3 - g.feet.x, 1.24 - g.feet.z)
	g.lit(taeo, 0.62)
	g.unlead()
	g.fov_to = 38.0
	Lord.rim(2.4)
	var e := spill.light_energy
	slide(0.0, 1.0, 2.6, func(k):
		q.at.z = lerpf(-3.0, 0.60, k)
		spill.light_energy = e * (1.0 - 0.45 * k))
	await wait(0.35)
	await aside("n3_t4", taeo, 0.2)
	# 소매가 어깨 위로 넘어온다
	q.stoop = 0.62
	for s in [["L", 1.0], ["R", -1.0]]:
		q.hand_to[s[0]] = [Vector3(-s[1], 0, 0.2), Vector3(0, 0, -1), 0.35]
	slide(0.0, 1.0, 1.7, func(k):
		for s in [["L", 1.0], ["R", -1.0]]:
			q.arm[s[0]] = [k, k, Vector3(0.20 * s[1] - 0.20, 1.34, 0.66)])
	sfx.play("coats", -9.0, Vector3(X3, 9.4, 0.1), "Hall")
	hear("옷자락이 스치는 소리", 2.4)
	await wait(0.8)
	taeo.eyes_on = me
	taeo.reach("R", 1.0, Vector3(-0.10, 1.32, 0.38))
	await wait(1.3)
	say("n3_me9")
	await wait(1.0)
	# 도로 들어간다. 발은 움직이지 않고 운동화 밑창만 바닥에 끌린다
	var a := taeo.at
	var b := q.at
	hear("운동화가 바닥에 끌리는 소리", 2.6)
	_drag()
	taeo.turn_to = null
	d.sec = 2.4
	d.db = -13.0
	slide(0.0, 1.0, 2.0, func(k): g.lit(taeo, 0.62 * (1.0 - k)))
	await slide(0.0, 1.0, 3.4, func(k):
		taeo.at = a.lerp(a + Vector3(0.03, 0.08, -2.1), k)
		q.at = b.lerp(b + Vector3(0, 0, -2.1), k)
		spill.light_energy = e * 0.55 * (1.0 - 0.85 * k)
		if k > 0.08 and taeo.arm["R"][1] > 0.0:
			taeo.reach("R", 0.0)
		if k > 0.45 and d.want > 0.0:
			d.shut())
	g.lit(null)
	Lord.rim(1.0)
	g.fov_to = g.FOV
	cue = {"look": Vector3(9.0, 8.3, 1.2)}
	slide(1.50, 1.12, 2.0, func(k): g.seat["lim"] = k)

func _drag() -> void:
	for i in 4:
		sfx.play("step_squeak", -9.0 - i * 2.0, Vector3(X3, 8.2, 1.2 - 0.5 * i), "Hall", 0.62)
		await wait(0.72)

# 태오는 복도에 없다. 문 밑으로 불빛이 샌다
func _others3() -> void:
	line3 = _slab(Vector3(X3, 8.117, 0.012), Vector2(0.84, 0.05), Color(1.0, 0.80, 0.50))
	lamp3 = lamp({"type": "omni", "color": "#ffcf96", "energy": 1.1, "pos": [X3, 8.17, 0.14], "shadow": false, "range": 1.3, "decay": 1.1}, 1 | 8)

# 문 앞에 서기 전에 태오의 문을 두드려 볼 수 있다
func _knock() -> void:
	g.spot("knock", Vector3(X3, 9.35, 0.0), "문 두드리기", 1.7, 0.22, 9.0)
	var on := 0.0
	var told := false
	while beat == "hall" and g.spots.has("knock"):
		on = on + g.dt if g.zone_at(g.feet) == "villa" and in_view(Vector3(X3, 8.6, 0.0), 0.36) else 0.0
		if on > 0.6 and not told:
			told = true
			say("n3_me1")
		if did.has("knock"):
			g.unspot("knock")
			told = true
			for db in [-11.0, -12.0]:
				sfx.play("put_hard", db, Vector3(X3, 9.3, 0.0), "Hall")
				await wait(0.32)
			await wait(1.1)
			await line("n3_t0", Vector3(X3, 9.6, -0.6), 0.4)
			return
		await tick()

func _dread(k: float) -> void:
	g.dread = k
	g._apply_mood()

# 옆집에 들어갔다가 말없이 나온다
func _visit(_no: String, x: float, sec: float) -> void:
	sfx.play("steel_open", -13.0, Vector3(x, 9.2, 0.0), "Hall")
	await wait(1.5)
	lord.bus = "Wall"
	lord.db = -3.0
	await lord.steps([Vector3(x, 8.2, -1.6)], 0.9)
	await wait(sec)
	await lord.steps([Vector3(x, 8.2, -0.2)], 0.9)
	lord.bus = "Hall"
	lord.db = -11.0
	await lord.steps([Vector3(x + 0.2, 8.1, 1.0)], 0.9)
	sfx.play("steel_shut", -15.0, Vector3(x, 9.2, 0.0), "Hall")
	await wait(0.8)

# 놀람 2. 닫힌 문 쪽에서 방망이가 굴러와 내 발에 부딪친다
const FOOT := Vector3(5.70, 8.1, 0.74)

func _roll() -> void:
	var b := add("Bat", Transform3D(), 1 | 8)
	b.name = "BatRoll"
	var from := Vector3(8.75, FOOT.y, 0.60)
	var r := 0.033
	var sec := 2.3
	var put := func(k: float):
		var e := 1.0 - pow(1.0 - k, 1.35)
		var p := from.lerp(FOOT, e)
		var roll := (from.x - p.x) / r
		var b0 := Basis(Vector3.UP, PI / 2 + lerpf(0.30, 0.10, k)) * Basis(Vector3.RIGHT, roll)
		b.global_transform = Transform3D(b0, p + Vector3(0, r, 0)) * Transform3D(Basis(), Vector3(0, -r, 0))
	put.call(0.0)
	sfx.play("bat_roll", -13.0 if not hud.soft else -21.0, Vector3(7.4, 8.2, 0.6), "Hall", 1.25)
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + (await tick()) / sec)
		put.call(k)
	sfx.play("bat_tap", -7.0 if not hud.soft else -16.0, FOOT)
	hear("방망이가 발에 부딪친다", 2.4)
	g.shake = 0.12 if hud.soft else 0.45
	if not hud.soft:
		sfx.play("gasp", -20.0)
	g.lead(FOOT + Vector3(-0.05, 0, 0), 0.35)
	await wait(2.0)
	g.unlead()
	slide(0.4, 0.0, 3.0, func(q): _dread(q))
	cue = {"look": Vector3(5.72, 8.1, 0.25)}

func n3_ledger(first: bool) -> void:
	if first:
		past_rows(3)
		await after_four(3)
		var b := add("Bat", Transform3D(Basis(Vector3.UP, PI / 2 + 0.1), FOOT), 1 | 8)
		b.name = "BatRoll"
	wall("403")
	cue = {}
	shift("books", ["bed2", "bed", "table1", "table2"])
	await take_book()
	room_door()
	set_room(false)
	_light_loop()
	var it := [{"id": "wall", "at": Vector3(9.05, 9.35, 0.0), "label": "403호 자리의 벽 보기", "reach": 1.9, "in": "villa", "say": ["n3_me5", "n3_me8"], "opts": [["403호 적기", "403호", "x"]]}]
	it.append_array(same_items([], "room402"))
	plan = ["it:wall"]
	after = ["n3_me3", "n3_me6"]
	var v := await look_for("없어진 것 하나를 찾아 장부에 적기", it, "n3_me7")
	if v != "none":
		if g.zone_at(g.feet) != "room402":
			await go_home_("방으로 들어가기")
		if not room_on:
			task("불 켜기", ["light"])
			await until(func(): return room_on)
			done()
		await do_("beer", Vector3(5.86, 9.0, -5.42), "캔 맥주 보기", "탁자 위에 있는 캔 보기", "", 0.12, 1.9)
		await said("n3_me4")
	await finish_night(v, "")
