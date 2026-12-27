# 다섯째 날, 지하 보관실. 컵과 신발과 이름표 → 유리 안의 403호(놀람 3) → 부엌 → 일곱 밤 상자 아홉 개 → 관리인 → 불이 꺼지며 쫓아온다 [초안]
extends Night

const STEPS := ["deep", "deep_403", "deep_in", "deep_box", "deep_run"]
const TAEO_SEAT := Vector3(5.0, 0.30, -26.17)
const TAEO_LIFT := -0.10
const GLASS := Vector3(4.55, 1.45, -24.92)
const MOM := Vector3(9.55, 0.30, -26.30)
const MINE_ := Vector3(14.70, 0.0, -23.63)
var mom_: Person

func down(at_: Vector3, yaw: float, isul_at: Vector3) -> void:
	hud.black = 1.0
	g._want(["taeo", "mom", "bae"].map(func(p): return "res://se/people/%s.glb" % p))
	await g.enter("basement")
	if not g.gray:
		g.place.find("COLORJAR").visible = false
	var mom: bool = not paid("color")
	g.place.find("TAG_MOM").visible = mom
	g.place.find("TAG_RESERVED__hide").visible = not mom
	g.keep_color = null if mom else [g.place.find("COLORJAR").global_position + Vector3(0, 0.095, 0), 0.062, 0.082]
	g.place.find("MOONTAG").visible = not paid("moontag")
	for i in 12:
		_bulb(i, true)
	g.place.dim("boxkit", 1.0)
	g.place.dim("box403", 1.0)
	g.feet = g.place.ground(at_)
	g.eye_y = g.feet.y
	g.yaw = yaw
	g.pitch = -0.05
	g._mood(true)
	isul = await g.bring("isul", g.place.sole(isul_at), yaw)
	isul.step_snd = "step_floor"
	isul.step_db = -15.0
	sfx.bed({"wind": -13.0}, 1.5)

# ================= 컵, 신발, 이름표, 유리문 =================
func deep(_first: bool) -> void:
	await down(Vector3(0.0, 1.33, 2.15), 0.0, Vector3(0.05, 1.33, 2.85))
	day_ = 5
	var c := add("Cup", Transform3D(Basis(Vector3.UP, 2.4), Vector3(0.80, 1.02, -1.62)), 1)
	add("Tag", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0.755, 1.005, -1.62)), 1)
	g.free = true
	tail(isul)
	await fade(0.0, 1.4)
	await do_("tag", c.global_position + Vector3(-0.02, 0.0, 0), "꼬리표 읽기", "컵에 달린 꼬리표 읽어 보기", "", 0.2, 1.6)
	await read(["첫날. 402호.", my_name() + ".", "파란 컵."], "tag", 1.2)
	var t: Node3D = g.place.find("MOONTAG")
	await do_("moontag", t.global_position, "이름표 떼기", "안쪽에 걸린 이름표 살펴보기", "", 0.16, 1.5)
	await said("d5_me2", 0.2)
	sfx.play("paper", -9.0)
	t.visible = false
	g.save["moontag"] = true
	await do_("morning", g.place.find("MORNINGDOOR").global_position + Vector3(-0.05, 1.05, 0.0), "문 열어 보기", "벽에 기대어 있는 유리문 열어 보기", "", 0.4, 1.8)
	sfx.play("steel_lock", -9.0, Vector3(0.9, 1.0, -19.2))
	await said("d5_me3", 0.3)
	isul.eyes_on = me
	await line("d5_i19", isul, 0.5)

# ================= 403호 =================
func deep_403(first: bool) -> void:
	if first:
		await down(Vector3(-0.1, 0, -19.6), 0.2, Vector3(0.3, 0, -18.6))
		g.free = true
		tail(isul)
		await fade(0.0, 1.0)
	taeo = await g.bring("taeo", TAEO_SEAT, PI)
	sit_on(taeo, TAEO_SEAT, PI, TAEO_LIFT)
	taeo.solid = false
	taeo.eyes_on = Vector3(4.6, 0.9, -24.0)
	await reach_to("box", GLASS, func(): return near(GLASS * Vector3(1, 0, 1), 2.0), "모퉁이를 돌아 불 켜진 방 보기")
	untail(isul)
	taeo.eyes_on = me
	taeo.feel({"smile": 0.5, "brow_up": 0.2})
	cue = {"look": func(): return taeo.eye_pos()}
	await line("d5_t1", taeo, 0.4)
	await line("d5_n2")
	await do_("glass", GLASS, "손 뻗기", "태오에게 손 뻗기", "", 0.4, 1.8)
	g.arms.do("palm", GLASS + Vector3(0.05, 0.02, 0), "R", 2.6)
	sfx.play("glass_hit", -14.0, GLASS)
	hear("손이 유리에 막힌다", 2.2)
	await wait(1.2)
	taeo.eyes_on = Vector3(3.2, 0.9, -26.0)
	taeo.feel({})
	await wait(2.0)
	taeo.eyes_on = me
	taeo.feel({"smile": 0.5, "brow_up": 0.2})
	await line("d5_t1", taeo, 0.6)
	# 이설이 부르는 쪽을 돌아본다
	var side := 1.0 if g.feet.x > 4.4 else -1.0
	var x := clampf(g.feet.x, 3.3, 5.4)
	isul.eyes_on = null
	isul.solid = false
	isul.go(g.place.ground(Vector3(clampf(g.feet.x + side * 2.3, 1.0, 7.6), 0, -23.35)), 1.5, side * PI / 2)
	await wait(1.7)
	isul.eyes_on = me
	g.still = true
	g.spot("i_", func(): return isul.eye_pos(), "", 0.0, 0.2, 8.0)
	g.goals = ["i_"]
	cue = {"look": func(): return isul.eye_pos()}
	aside("d5_i10", isul)
	var t := 0.0
	while t < 0.8:
		t = t + g.dt if in_view(isul.eye_pos(), 0.5) and not in_view(Vector3(x, 1.6, -25.2), 0.95) else 0.0
		await tick()
	g.unspot("i_")
	g.goals = []
	await quiet()
	# 놀람 3. 다시 앞을 보면 유리에 두 손을 붙이고 코앞에 서 있다
	taeo.pose = "idle"
	taeo.lift = 0.0
	taeo.put(Vector3(x, 0.30, -25.22), PI)
	taeo.eyes_on = null
	taeo.follow = false
	taeo.palm = 1.0
	taeo.reach("L", 1.0, Vector3(0.27, 1.40, 0.262))
	taeo.reach("R", 1.0, Vector3(-0.26, 1.47, 0.262))
	for s in ["L", "R"]:
		taeo.arm[s][0] = 1.0
	taeo.feel({"wide": 0.5, "brow_sad": 0.6})
	taeo.eyes_on = me
	cue = {"look": func(): return Vector3(x, 1.7, -25.1)}
	if not await until(func(): return in_view(taeo.eye_pos(), 0.75), 5.0):
		sfx.play("glass_hit", -18.0, GLASS)
		await until(func(): return in_view(taeo.eye_pos(), 0.75))
	sfx.play("glass_hit", -1.0 if not hud.soft else -14.0, Vector3(x, 1.6, -24.95))
	hear("유리를 두 손으로 짚는 소리", 2.4)
	g.shake = 0.9 if not hud.soft else 0.15
	g.lit(taeo, 0.55, Color(0.80, 0.90, 0.92))
	slide(0.0, 0.5, 0.25, func(k): _dread(k))
	await wait(1.5)
	taeo.feel({"wide": 0.2, "brow_sad": 0.9, "mouth_down": 0.4})
	await line("d5_t2", taeo, 1.5)
	# 눈을 한 번 깜빡이면 다시 침대에 앉아 있다
	await slide(0.0, 1.0, 0.09, func(k): hud.black = k)
	for s in ["L", "R"]:
		taeo.reach(s, 0.0)
		taeo.arm[s][0] = 0.0
	taeo.palm = 0.0
	sit_on(taeo, TAEO_SEAT, PI, TAEO_LIFT)
	taeo.feel({"smile": 0.5, "brow_up": 0.2})
	g.lit(null)
	g._mood(true)
	_dread(0.0)
	cue = {}
	await wait(0.12)
	await slide(1.0, 0.0, 0.14, func(k): hud.black = k)
	await wait(0.9)
	await line("d5_t1", taeo, 0.8)
	g.still = false
	isul.solid = true

func _dread(k: float) -> void:
	g.dread = k
	g._apply_mood()

# ================= 부엌 =================
func deep_in(first: bool) -> void:
	if first:
		await down(Vector3(5.2, 0, -23.8), -PI / 2, Vector3(3.9, 0, -23.5))
		g.free = true
		await fade(0.0, 1.0)
	tail(isul)
	sfx.near("gas", "gas", Vector3(8.6, 1.2, -26.7), -9.0, 1.6)
	var k := Vector3(9.10, 1.45, -24.92)
	if not paid("color"):
		mom_ = await g.bring("mom", MOM, 0.0)
		mom_.solid = false
		mom_.follow = false
		await reach_to("kitchen", k, func(): return near(k * Vector3(1, 0, 1), 1.8), "그 옆에 있는 부엌 보기")
		cue = {"look": func(): return mom_.eye_pos()}
		await wait(1.0)
		mom_.eyes_on = null
		mom_.turn_to = PI
		await wait(1.5)
		mom_.eyes_on = me
		mom_.feel({"brow_up": 0.25})
		g.lit(mom_, 0.3, Color(1.0, 0.86, 0.66))
		await wait(1.0)
		await line("d5_mo1", mom_, 0.8)
		await said("d5_me4", 0.8)
		cue = {}
		mom_.eyes_on = null
		mom_.feel({})
		mom_.turn_to = 0.0
		g.lit(null)
	else:
		await reach_to("kitchen", k, func(): return near(k * Vector3(1, 0, 1), 1.8), "그 옆에 있는 부엌 보기")
		await do_("tagm", Vector3(9.8, 2.35, -24.80), "꼬리표 읽기", "위에 달린 꼬리표 읽기", "", 0.4, 2.0)
		await read(["402호.", "", "예약."], "tag", 1.2)
		await do_("jar", g.place.find("COLORJAR").global_position + Vector3(0, 0.1, 0), "유리병 보기", "옆 선반에 있는 유리병 보기", "", 0.16, 1.6)
		await said("d5_me5", 0.6)

# ================= 일곱 밤 =================
func deep_box(first: bool) -> void:
	if first:
		await down(Vector3(12.8, 0, -23.7), -PI / 2, Vector3(12.0, 0, -23.3))
		g.free = true
		await fade(0.0, 1.0)
		tail(isul)
	var n := func(i: int): return g.place.find("MYBOX_%d" % i).global_position + Vector3(-0.17, 0.15, 0)
	await reach_to("mine", Vector3(14.6, 1.3, -23.63), func(): return near(MINE_, 1.7), "맨 안쪽 선반 보기")
	await said("d5_me6", 0.4)
	await do_("b1", n.call(1), "상자 열기", "201호 상자 열어 보기", "", 0.24, 1.8)
	await _remember(_first_week)
	await until(func(): return near(isul.at, 2.4), 5.0)
	g.spot("b5", n.call(5), "테이프 뜯기", 1.8, 0.24, 12.0)
	task("테이프로 감긴 206호 상자 뜯기", ["b5"])
	await wait(0.8)
	isul.feel({"brow_sad": 0.45})
	aside("d5_i12", isul)
	await press("b5")
	g.unspot("b5")
	done()
	await quiet()
	sfx.play("tape", -3.0)
	await wait(1.1)
	await _remember(_fifth_week)
	untail(isul)
	isul.eyes_on = me
	isul.feel({"brow_sad": 0.2})
	g.lit(isul, 0.4, Color(1.0, 0.84, 0.62))
	await wait(1.2)
	cue = {"look": func(): return isul.eye_pos()}
	await line("d5_n4", null, 0.6)
	await line("d5_i15", isul, 0.6)
	await line("d5_n5", null, 0.6)
	isul.feel({"brow_sad": 0.35, "smile": 0.12})
	await line("d5_i16", isul, 1.0)
	cue = {}
	g.lit(null)

# 상자를 열면 그때로 갔다가 돌아온다
func _remember(sc: Callable) -> void:
	var f: Vector3 = g.feet
	var y: float = g.yaw
	var p: float = g.pitch
	var q: Vector3 = isul.at
	g.free = false
	untail(isul)
	sfx.hush_near()
	sfx.play("box_open", -7.0)
	await wait(0.6)
	await fade(1.0, 0.6)
	await minded()
	await sc.call()
	await fade(1.0, 0.7)
	g.seat = null
	g.still = false
	clear_made()
	var keep: Variant = g.keep_color
	g.leave()
	await down(f, y, q)
	g.keep_color = keep
	g.pitch = p
	isul.eyes_on = me
	_dread(0.0)
	await wait(0.4)
	g.free = true
	await fade(0.0, 0.9)

# 첫 주의 기억: 201호 앞에서 이설에게 이름을 두 번 묻는다
func _first_week() -> void:
	await g.enter("villa")
	g.place.use_floor("villa_all")
	villa_ready()
	doors_gone(1)
	daylight(0.0)
	g.feet = g.place.ground(Vector3(3.55, 2.7, 0.85))
	g.eye_y = g.feet.y
	g.yaw = PI / 2
	g.pitch = -0.02
	g._mood(true)
	_dread(0.3)
	var i: Person = await g.bring("isul", g.place.sole(Vector3(2.15, 2.7, 0.80)), -PI / 2)
	i.eyes_on = me
	i.feel({"smile": 0.35})
	sfx.bed({"indoor": -6.0}, 0.8)
	g.still = true
	g.free = true
	cue = {"look": func(): return i.eye_pos()}
	await fade(0.0, 1.0)
	await wait(0.6)
	await line("d5_n3", null, 0.5)
	i.feel({"smile": 0.15, "brow_sad": 0.35})
	await line("d5_i11", i, 1.4)
	cue = {}

# 다섯째 주의 기억: 열쇠를 쥔 내 손으로 장부에 '401호 이한'을 적는다
func _fifth_week() -> void:
	await g.enter("villa")
	g.place.use_floor("villa_all")
	villa_ready()
	doors_gone(1)
	daylight(0.0)
	g.hall_dark = 0.0
	for it in ITEMS:
		for o: Node3D in nodes_of(it):
			o.visible = false
	g.place.find("MINE").visible = true
	var ph: Node3D = g.place.find("IT_PHOTO")
	ph.visible = true
	photo(2)
	ph.global_transform = Transform3D(Basis(Vector3.UP, -0.45), Vector3(6.30, 8.942, -5.52))
	var bk := add("LedgerOpen", Transform3D(Basis(Vector3.UP, 0.0), Vector3(5.98, 8.944, -5.12)), 4)
	var pen := add("Pen", Transform3D(Basis(Vector3.UP, 0.5), Vector3(6.24, 8.946, -5.08)), 4)
	room_light(true)
	g.feet = g.place.ground(Vector3(5.98, 8.22, -4.2))
	g.eye_y = g.feet.y
	g.sit(Vector3(5.98, 9.40, -4.52), Vector3(5.3, 8.22, -4.3), 0.0, 1.0)
	g.seat.erase("to")
	g.yaw = 0.0
	g.pitch = -0.45
	g._mood(true)
	_dread(0.3)
	var ky := add("Keyring", Transform3D(), 4)
	g.take(ky, Transform3D(Basis.from_euler(Vector3(1.0, 0.5, 0.2)), Vector3(-0.13, -0.135, -0.36)))
	sfx.play("keys", -10.0)
	sfx.bed({"indoor": -9.0}, 0.8)
	var was := rows
	rows = []
	for r in [["첫날", "파란 컵"], ["둘째 날", "아빠"], ["셋째 날", "205호"]]:
		rows.append({"d": r[0], "t": r[1], "k": 1.0, "s": "영수함.", "sk": 1.0})
	g.free = true
	await fade(0.0, 1.0)
	# 엄마를 적지 않으려고 남의 것을 적은 밤이다
	await said("d5_me8", 0.2)
	await said("d5_me9", 0.2)
	await do_("ph", func(): return ph.global_position + Vector3(0, 0.08, 0), "사진 뒤집기", "엄마 사진 뒤집어 놓기", "", 0.16, 1.9)
	sfx.play("put_frame", -9.0, ph.global_position)
	await glide(ph, Transform3D(Basis(Vector3.UP, -0.45) * Basis(Vector3.RIGHT, -PI / 2 + 0.02), Vector3(6.28, 8.958, -5.42)), 0.6)
	await do_("pen", pen.global_position, "펜 들기", "펜 들기", "", 0.18, 1.9)
	pen.visible = false
	g.free = false
	var hall := Vector3(3.6, 9.6, 0.7)
	await _open_book()
	line("d5_h1", hall, 0.0)
	await wait(0.5)
	await _write_("넷째 날", "401호 이한", maxf(1.6, secs("d5_h1") - 0.7))
	sfx.hush_voice()
	sfx.play("stamp", -3.0)
	rows[-1]["sk"] = 1.0
	hud.line_c = {}
	voice_to = hud.clock
	await wait(2.4)
	await _shut_book()
	sfx.cut_air(true, 0.05)
	await line("d5_i13", hall, 1.8)
	await line("d5_i14", hall, 1.6)
	sfx.cut_air(false, 6.0)
	# 마지막 밤. 이번에는 아주 빨리 적는다
	rows = rows.slice(0, 4)
	for r in [["다섯째 날", "304호"], ["여섯째 날", "내 생일"]]:
		rows.append({"d": r[0], "t": r[1], "k": 1.0, "s": "영수함.", "sk": 1.0})
	await _open_book()
	await _write_("일곱째 날", "일곱 밤", 0.5)
	await wait(0.4)
	sfx.play("stamp", -3.0)
	rows[-1]["sk"] = 1.0
	await wait(1.5)
	await _shut_book()
	rows = was
	g.drop()
	bk.visible = false

func _open_book() -> void:
	sfx.play("paper", -5.0)
	hud.paper = {"kind": "ledger", "a": 0.0, "rows": rows, "opts": [], "choose": false}
	await slide(0.0, 1.0, 0.35, func(k): hud.paper["a"] = k)

func _shut_book() -> void:
	sfx.play("paper", -8.0)
	await slide(1.0, 0.0, 0.3, func(k): hud.paper["a"] = k)
	hud.paper = {}

func _write_(d: String, t: String, sec: float) -> void:
	var r := {"d": d, "t": t, "k": 0.0, "s": "영수함.", "sk": 0.0}
	rows.append(r)
	hud.paper["rows"] = rows
	g.note("[장부에 쓴다] %s %s" % [d, t])
	sfx.play("pen", -4.0)
	await slide(0.0, 1.0, sec, func(k): r["k"] = k)

# ================= 관리인, 그리고 꺼지는 전구 =================
func deep_run(first: bool) -> void:
	if first:
		await down(Vector3(13.6, 0, -23.7), -PI / 2, Vector3(13.2, 0, -22.95))
		isul.eyes_on = me
		if skip >= 2:                             # 확인용: 문 앞에서 시작한다
			g.feet = g.place.ground(Vector3(-0.1, 1.33, 2.35))
			g.eye_y = g.feet.y
			g.yaw = PI
			isul.put(g.place.sole(Vector3(0.42, 1.33, 2.62)), PI)
		g.free = true
		await fade(0.0, 1.0)
	if skip >= 2:
		await _chase(true)
		return
	var bae: Person = await g.bring("bae", g.place.sole(Vector3(8.6, 0, -23.7)), -PI / 2)
	bae.solid = false
	bae.follow = false
	bae.eyes_on = me
	var look := func(): return bae.eye_pos()
	cue = {"look": look}
	isul.eyes_on = look
	await line("d5_b1", bae, 0.5)
	await line("d5_b2", bae, 0.8)
	g.spot("bae", look, "", 0.0, 0.2, 14.0)
	g.goals = ["bae"]
	await until(func(): return in_view(bae.eye_pos(), 0.6), 6.0)
	# 수첩을 꺼내 적으면서 이설을 한 번 본다
	var nb := add("Notebook", Transform3D(), 1 | 8)
	bae.hold(nb, "L", Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(0.09, 0.035, 0.0)))
	bae.reach("L", 1.0, Vector3(0.10, 1.12, 0.30))
	bae.reach("R", 1.0, Vector3(-0.02, 1.18, 0.30))
	bae.eyes_on = Vector3(9.0, 1.05, -23.7)
	await wait(1.3)
	sfx.play("pen", -9.0, Vector3(8.9, 1.1, -23.7))
	hear("수첩에 적는 소리", 2.2)
	await wait(1.6)
	bae.eyes_on = func(): return isul.eye_pos()
	await wait(0.6)
	await line("d5_b3", bae, 0.9)
	bae.eyes_on = Vector3(9.0, 1.05, -23.7)
	sfx.play("pen", -11.0, Vector3(8.9, 1.1, -23.7))
	await wait(1.5)
	bae.reach("L", 0.0)
	bae.reach("R", 0.0)
	bae.held = null
	nb.visible = false
	bae.eyes_on = null
	bae.step_snd = "step_floor"
	bae.step_db = -10.0
	g.unspot("bae")
	g.goals = []
	_bae_out(bae)
	await wait(2.6)
	cue = {}
	isul.eyes_on = me
	await line("d5_i17", isul, 0.6)
	await until(func(): return not bae in g.cast or bae.at.z > -21.5, 12.0)
	# 시계를 본다
	var ck := add("WallClock0", Transform3D(Basis(Vector3.UP, -PI / 2).scaled(Vector3.ONE * 1.25), Vector3(14.98, 2.40, -23.63)), 1)
	set_clock(ck, 2, 57)
	await do_("clock", ck.global_position, "시계 보기", "벽에 걸린 시계 보기", "", 0.3, 2.6)
	await said("d5_me7", 0.0)
	if bae in g.cast and not in_view(bae.eye_pos(), 0.9):     # 벌써 모퉁이를 돌아 보이지 않는다
		g.send_off(bae)
		_shut_up()
		await wait(1.6)
	await _chase(false)

func _chase(at_door: bool) -> void:          # at_door: 문 앞까지 갔다가 잡혔으면 문 앞에서 다시 한다
	g.speed_k = 2.0
	g.send_off(await big("lord#3"))
	Lord.tint(Vector3(0.40, 0.31, 0.19))          # 누런 전구 밑이라 테두리도 누렇다
	lord = Lord.new(self)
	lord.day = 5
	untail(isul)
	did.erase("up")
	while true:
		caught = false
		beat = "run"
		if not at_door:
			_hunt(36.6)
			isul.solid = false
			isul.eyes_on = null
			isul.go(g.place.ground(Vector3(0.42, 1.33, 2.62)), 3.0, 0.0)
			g.spot("up", DOOR_UP, "문 열기", 1.35, 0.5, 40.0)
			task("계단까지 뛰기", ["up"])
			await until(func(): return did.has("up") or caught)
			g.unspot("up")
			done()
			at_door = not caught
		else:
			_hunt(10.5)
		if not caught:
			await _keys()
		if not caught:
			break
		await _caught(at_door)
	hunting = false
	g.note("문이 열림 집주인 %s" % lord.body.at.snapped(Vector3.ONE * 0.1))
	isul.eyes_on = me
	g.send_off(lord.body)
	lord.body = null
	Lord.tint()
	beat = ""
	g.free = false
	untail(isul)
	g.speed_k = 1.0
	sfx.play("steel_open", -6.0)
	await fade(1.0, 0.35)
	g.keep_color = null
	clear_made()

# 관리인이 복도를 되돌아가 모퉁이를 돌고 계단을 올라 문을 닫는다
func _bae_out(b: Person) -> void:
	await b.go(g.place.ground(Vector3(0.05, 1.33, 2.55)), 1.35)
	if not b in g.cast:
		return
	_shut_up()
	g.send_off(b)

func _shut_up() -> void:
	sfx.play("steel_shut", -4.0, Vector3(0, 2.4, 2.9), "Hall")
	hear("멀리서 철문이 닫히는 소리", 2.4)
	g.note("위층 문 닫힘")

const DOOR_UP := Vector3(0.0, 2.45, 2.95)

# 문은 닫히면 저절로 잠긴다. 꾸러미의 열쇠를 하나씩 끼워 보는 동안 그것이 긴 통로를 걸어온다
func _keys() -> void:
	beat = "lock"
	g.spot("lock", DOOR_UP, "열쇠 끼워 보기", 1.5, 0.55, 12.0)
	sfx.play("steel_lock", -9.0, DOOR_UP, "Hall")
	isul.eyes_on = me
	aside("d5_i21", isul)
	_glimpse()
	for i in 3:
		task("맞는 열쇠 찾기", ["lock"])
		did.erase("lock")
		await until(func(): return did.has("lock") or caught)
		g.note("열쇠 %d 나 %s 집주인 %s" % [i, g.feet.snapped(Vector3.ONE * 0.1), lord.body.at.snapped(Vector3.ONE * 0.1)])
		if caught:
			break
		g.spots["lock"]["on"] = false
		sfx.play("keys", -6.0, DOOR_UP + Vector3(0.2, -0.4, -0.1), "Hall")
		if i == 0:
			hear("열쇠를 고르는 소리", 1.8)
		await until(func(): return caught, 1.15)
		if caught:
			break
		sfx.play("steel_lock", -10.0 if i < 2 else -2.0, DOOR_UP, "Hall", 1.1 if i < 2 else 1.0)
		await until(func(): return caught, 0.45)
		if caught:
			break
		if i == 1:
			near_now = true
		if i == 0:
			say("d5_me10")
		if i < 2:
			g.spots["lock"]["on"] = true
			g.spots["lock"]["label"] = "다른 열쇠 끼워 보기"
	g.unspot("lock")
	done()

# 계단 밑까지 왔을 때 이설이 내 어깨 너머를 본다. 나도 한 번 돌아보게 된다. 윗부분은 천장에 가려 신발과 옷자락부터 보인다.
# 그것은 계단 밑에서 발소리를 멈추고 섰다가, 둘째 열쇠가 안 맞을 때나 내가 오래 머뭇거릴 때 올라온다
const FOOT_Z := -4.4          # 멈춰 서서 기다리는 자리
const SEE_Z := -3.1           # 돌아봤을 때 서 있는 자리. 마지막 전구 밑이라 옷자락이 보인다
var slow := 1.0
var near_now := false          # 둘째 열쇠까지 안 맞았다
var waited := 0.0              # 문 앞에서 열쇠를 찾은 시간
var at_foot := false              # 계단 밑까지 왔다. 그때부터 곧장 올라온다
var led_once := false             # 돌아보게 한 적이 있다. 다시 할 때는 화면을 이끌지 않는다
func _glimpse() -> void:
	slow = 1.0
	await until(func(): return caught or beat != "lock" or (lord.body.visible and (near_now or waited > 10.0 + 2.0 * fails or (lord.body.at.z > -3.3 and absf(lord.body.at.x) < 1.0))))
	if caught or beat != "lock":
		return
	var q := lord.body
	if q.at.z < SEE_Z and not in_view(q.at + Vector3(0, 0.8, 0), 0.9):
		q.at = Vector3(0, -Place.SINK, SEE_Z)
	q.way = _road(q.at)
	at_foot = true
	isul.eyes_on = func(): return lord.body.at + Vector3(0, 1.4, 0) if lord.body else me()
	g.note("돌아보게 됨 %s" % q.at.snapped(Vector3.ONE * 0.1))
	if led_once or in_view(q.at + Vector3(0, 0.8, 0), 0.75):
		return
	led_once = true
	Lord.rim(2.2)
	slow = 0.45
	g.lead(func(): return lord.body.at + Vector3(0, 0.95, 0), 0.32 if not hud.soft else 0.7)
	await until(func(): return caught, 1.75)
	Lord.rim(1.0)
	slow = 1.0
	if caught:
		return
	g.lead(DOOR_UP, 0.35)
	await until(func(): return caught, 0.5)
	if not caught:
		g.unlead()

# 붙잡혔다. 쫓기기 시작한 곳이나 문 앞에서 다시 한다
var caught := false
var fails := 0
func _caught(at_door: bool) -> void:
	fails += 1
	g.note("잡힘 %d" % fails)
	hunting = false
	g.free = false
	mind.clear()
	var d: Vector3 = lord.body.at - g.feet
	lord.body.visible = false
	lord.body.way = PackedVector3Array()
	d.y = 0.0
	d = d.normalized() if d.length() > 0.05 else Vector3(0, 0, -1)
	var y: float = lord.body.at.y - g.feet.y
	await loom(g.feet + d * 1.05 + Vector3(0, y, 0), g.feet + d * 0.62 + Vector3(0, y, 0), 0.4)
	g.unlead()
	sfx.play("keys", -14.0, g.feet + Vector3(0, 1.0, 0), "Hall")
	await wait(1.9)
	for i in 12:
		_bulb(i, not at_door or i < 8)
	if not at_door:
		g.place.dim("boxkit", 1.0)
		g.place.dim("box403", 1.0)
	g.feet = g.place.ground(Vector3(-0.1, 1.33, 2.35) if at_door else Vector3(13.6, 0, -23.7))
	g.eye_y = g.feet.y
	g.yaw = PI if at_door else PI / 2
	g.pitch = 0.0
	isul.put(g.place.sole(Vector3(0.42, 1.33, 2.62) if at_door else Vector3(12.6, 0, -22.95)), PI if at_door else PI / 2)
	sfx.cut_air(false, 1.5)
	await wait(0.3)
	g.free = true
	await fade(0.0, 0.5)

# 맨 안쪽 선반 앞에서 집주인이 걸어 나와 쫓아온다. 그것이 밑으로 지나가는 전구마다 꺼진다. 얼굴은 까맣다.
# from: 처음 서는 자리 (계단 밑에서 잰 길이)
const PACE := 1.62
const KEEP := 7.5              # 내가 앞만 보고 뛰는 동안에는 이만큼 뒤까지 따라와 있다. 돌아보면 언제나 걷고 있다
var hunting := false
static func _road(p: Vector3, foot := false) -> PackedVector3Array:      # foot: 계단 밑까지만
	var w := PackedVector3Array([p])
	if p.x > 1.0:
		w.append(Vector3(0.0, -Place.SINK, -23.6))
	if foot:
		w.append(Vector3(0.0, -Place.SINK, FOOT_Z))
		return w
	w.append(Vector3(0.0, -Place.SINK, 0.10))
	w.append(Vector3(0.0, 1.33 - Place.SINK, 1.95))
	w.append(Vector3(0.0, 1.33 - Place.SINK, 2.4))
	return w

static func _at_way(w: float) -> Vector3:
	return Vector3(w - 22.5, 0, -23.6) if w > 23.6 else Vector3(0, 0, -minf(w, 23.6))

func _hunt(from: float) -> void:
	hunting = true
	near_now = false
	at_foot = false
	waited = 0.0
	var q := await big("lord#3")
	q.scale = Vector3.ONE
	q.visible = false
	lord.body = q
	lord.bus = "Hall"
	lord.db = -5.0
	if not q.foot.is_connected(lord._foot):
		q.foot.connect(lord._foot)
	var at_ := [1.4, 4.3, 7.2, 10.1, 13.0, 15.9, 18.8, 21.7, 23.9, 29.4, 34.1, 36.6]
	var i := 11
	var off := func(n: int):
		var p := Vector3(0, 2.1, -at_[n]) if n < 8 else Vector3(at_[n] - 22.5, 2.4, -23.6)
		sfx.play("lamp_off", -5.0, p, "Hall", 1.25)
		_bulb(n, false)
		if n == 10:
			g.place.dim("boxkit", 0.0)
			sfx.hush_near("gas")
		if n == 9:
			g.place.dim("box403", 0.0)
	if from > 30.0:
		off.call(11)
		i = 10
		hear("전구가 꺼지는 소리", 2.0)
		await wait(1.0)
		aside("d5_i20", isul)
		await until(func(): return _way(g.feet) < 33.2, 5.5)          # 내가 선반 앞을 떠나면 그 자리에 와 선다
	else:
		while at_[i] > from - 0.5:
			_bulb(i, false)
			i -= 1
	if not hunting or g.place == null or g.place.key != "basement":
		return
	q.put(_at_way(from) - Vector3(0, Place.SINK, 0), PI / 2 if from > 23.6 else 0.0)
	q.visible = true
	q.eyes_on = me
	g.note("집주인이 나타남 %s 나 %s" % [q.at.snapped(Vector3.ONE * 0.1), g.feet.snapped(Vector3.ONE * 0.1)])
	q.way = _road(q.at)
	sfx.play("coats", -6.0, q.at + Vector3(0, 1.5, 0), "Hall")
	var t := 0.0
	while hunting and g.place and g.place.key == "basement" and q in g.cast:
		t += g.dt
		var pos := _way(q.at) if q.at.z < 0.0 else 0.0
		if beat == "run":
			var gap := _way(q.at) - _way(g.feet) - KEEP - 1.5 * fails
			q.speed = lerpf(0.85, PACE, minf(1.0, t / 5.0)) * pow(0.9, fails)
			if gap > 0.0 and not in_view(q.at + Vector3(0, 1.2, 0), 0.9):
				q.speed = lerpf(q.speed, 3.3, minf(1.0, gap / 1.5))
		elif at_foot:
			q.speed = 0.75 * slow * pow(0.86, fails)
		else:
			if waited == 0.0 and q.at.z < FOOT_Z - 0.2:
				q.way = _road(q.at, true)
			waited += g.dt
			q.speed = 1.1
		q.stoop = clampf((1.6 - pos) / 1.6, 0.0, 1.0) * 0.55
		if i >= 0 and pos < at_[i] + 0.8:
			off.call(i)
			i -= 1
		if Vector2(q.at.x - g.feet.x, q.at.z - g.feet.z).length() < 1.30:
			g.note("따라잡힘 %s 나 %s" % [q.at.snapped(Vector3.ONE * 0.1), g.feet.snapped(Vector3.ONE * 0.1)])
			caught = true
			hunting = false
			return
		await tick()

# 계단 밑에서 잰 길이
func _way(p: Vector3) -> float:
	return 22.5 + p.x if p.x > 1.3 or p.z < -22.4 else -p.z

func _bulb(i: int, on: bool) -> void:
	g.place.dim("d%d" % i, 1.0 if on else 0.0)
	for m: ShaderMaterial in g.place._mats.get("GLOW_D%d" % i, []):
		if not m.has_meta("e0"):
			m.set_meta("e0", m.get_shader_parameter("emission_energy"))
		m.set_shader_parameter("emission_energy", float(m.get_meta("e0")) if on else 0.0)
