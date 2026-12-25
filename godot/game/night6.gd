# 여섯째 밤, 집주인. 방 안에 앉아 움직이지 못하고 그것이 사는 것을 본다 → 내 옆에 앉아 손을 잡는다 → 나간 줄 알았던 얼굴이 문틈에 있다(놀람 4) → 문 씨가 없다 [초안]
extends Night

const STEPS := ["n6", "n6_ledger"]
const SEAT := Vector3(4.55, 9.33, -5.02)       # 침대 끝에 앉은 내 눈
const SEE := -2.26                             # 방의 절반만 보인다
const CHAIR := Vector3(6.86, 8.1, 0.36)
const FLOOR := 8.22
var moon_: Person
var it_: Person                                # 집주인

func n6(_first: bool) -> void:
	hud.black = 1.0
	await card("line", "여섯째 밤", 2.4)
	await house(6, 2, 50 if skip == 0 else 58, 0.0, [])
	past_rows(6)
	g._want(["res://se/people/lord.glb"])
	lord = Lord.new(self)
	lord.day = 6
	add("Chair", Transform3D(Basis(Vector3.UP, 0.0), CHAIR), 1)
	moon_ = await g.bring("moon", g.place.sole(STAND + Vector3(0.10, 0, 0.12)), 0.0)
	if skip == 0:
		await _before()
	set_room(true)
	sensor_auto = false
	sensor(false)
	hang_door(1.42)
	door402.sec = 2.4
	moon_.set_layer(g.DARK)
	moon_.follow = false
	moon_.solid = false
	moon_.eyes_on = null
	g.feet = g.place.ground(Vector3(5.05, FLOOR, -4.9))
	g.eye_y = g.feet.y
	g.yaw = SEE
	g.pitch = -0.06
	g.seat = {"at": SEAT, "yaw": SEE, "lim": 1.2, "lo": -0.9, "hi": 0.5, "hold": true}
	g._mood(true)
	sfx.bed({"indoor": -9.0, "wind": -16.0}, 1.0)
	_flutter()
	if skip == 0:
		g.free = true
		beat = "sit"
		task("물건처럼 가만히 있기")
		if hud.black > 0.0:
			await fade(0.0, 1.4)
		await wait(3.0)
		await _three()
	else:
		g.hall_dark = 1.0
		for n in [1, 2, 3, 4]:
			floor_off(n)
		_freeze()
		await fade(0.0, 0.4)
	if skip < 2:
		await _come_in()
		await _live()
	if skip < 3:
		if skip == 2:
			await lord.seen(Vector3(5.6, FLOOR, -4.2), PI / 2, LIT)
			it_ = lord.body
			it_.scale = Vector3.ONE * BIG
		await _beside()
	if skip >= 3:
		await lord.seen(Vector3(5.6, FLOOR, -4.2), PI / 2, LIT)
		it_ = lord.body
		it_.scale = Vector3.ONE * BIG
	if skip == 4:
		set_room(false)
		it_.visible = false
	else:
		await _leave_()
	await _gap()
	await _four()

const BIG := 1.06

# 알람에 깨서 나가 보면 문 씨가 내 자리에 서 있다. 방으로 돌아와 불을 켜고 침대 끝에 앉는다
func _before() -> void:
	moon_.auto_layer = true
	moon_.solid = true
	moon_.eyes_on = Vector3(5.8, 9.5, 0.0)
	moon_.at = g.place.sole(STAND + Vector3(0.10, 0, 0.42))
	await alarm_()
	room_door()
	task("문 열어 보기", ["402"])
	await until(func(): return door402.want > 0.0)
	done()
	moon_.eyes_on = me
	cue = {"look": func(): return moon_.eye_pos()}
	await wait(1.1)
	g.lit(moon_, 0.30)
	await line("n6_m1", moon_, 0.5)
	await line("n6_m2", moon_, 0.5)
	g.lit(null)
	cue = {}
	await close_up()
	if not room_on:
		task("불 켜기", ["light"])
		await until(func(): return room_on)
		done()
	await do_("sit", Vector3(4.40, 8.85, -5.20), "침대 끝에 앉기", "침대 끝에 앉기", "", 0.3, 1.9)
	g.free = false
	g.unspot("402")
	g.unspot("light")
	var from := me()
	g.seat = {"at": from}
	g.lead(Vector3(5.75, 9.2, -0.4), 1.0)
	sfx.play("bed", -10.0, Vector3(4.2, 8.7, -5.3))
	await slide(0.0, 1.0, 1.3, func(k): g.seat["at"] = from.lerp(SEAT, k))
	g.unlead()
	await until(func(): return door402.k == 0.0, 3.0)
	moon_.at = g.place.sole(STAND + Vector3(0.10, 0, 0.12))
	when = [2, 58]
	g.clocks(CLOCKS, 2, 58)

func _flutter() -> void:
	while beat != "bell" and g.place and g.place.key == "villa":
		lord.papers(await tick())

# 일어설 수 없다. 고개만 조금 돌아간다
const NECK := 0.36
func _freeze() -> void:
	g.free = false
	g.seat["lim"] = NECK
	g.seat["lo"] = -0.30
	g.seat["hi"] = 0.18
	hud.task = {}
	g.note("앉은 채로 굳음")

func _three() -> void:
	g.lead(Vector3(5.9, 9.12, -3.2), 1.2)
	for n in [1, 2, 3, 4]:
		await floor_off(n)
		await wait(0.6)
	g.unlead()
	_freeze()
	await wait(1.2)
	lord.bus = "Deep"
	lord.db = -2.0
	lord.at = Vector3(-1.2, 7.4, 2.4)
	await lord.steps([Vector3(-0.1, 8.1, 2.3)], 0.80, 0.66)
	lord.bus = "Wall"
	lord.db = 2.0
	await lord.steps([Vector3(2.0, 8.1, 1.2), Vector3(5.6, 8.1, 1.3)], 0.92, 0.66)
	await wait(1.0)

# 키가 문보다 커서 몸을 숙이고 들어온다
func _come_in() -> void:
	beat = "enter"
	door402.open()
	await wait(1.6)
	lord.bus = "Room"
	lord.db = -9.0
	await lord.seen(Vector3(5.95, 8.1, 1.15), 0.0, LIT)
	it_ = lord.body
	it_.scale = Vector3.ONE * BIG
	it_.stoop = 0.75
	sfx.play("coats_by", -10.0, Vector3(5.9, 9.4, 0.3))
	await _walk([Vector3(5.92, FLOOR - 0.04, 0.0), Vector3(5.72, FLOOR, -1.3)], 0.5)
	slide(0.75, 0.0, 1.8, func(k): it_.stoop = k)
	sfx.play("keys", -16.0, Vector3(5.7, 9.2, -1.3))
	door402.shut()
	await _walk([Vector3(5.66, FLOOR, -1.75)], 0.5)
	it_.turn_to = 0.33
	it_.eyes_on = me
	lord.paper_k = 1.0
	g.lit(it_, 0.5, Color(1.0, 0.88, 0.70))
	await wait(1.8)
	await said("n6_me1", 0.6)
	it_.eyes_on = null
	g.lit(null)

func _walk(to: Array, sp: float) -> void:
	var w := PackedVector3Array([it_.at])
	for p in to:
		w.append(Vector3(p.x, p.y - Place.SINK, p.z))
	it_.turn_to = null
	it_.speed = sp
	it_.way = w
	await until(func(): return not it_.walking())

# 무엇을 찾거나 훔치지 않는다. 내 컵으로 물을 마시고, 내 의자에 앉아 있다가, 나를 본다
func _live() -> void:
	beat = "live"
	await _walk([Vector3(5.98, FLOOR, -2.30)], 0.6)
	it_.turn_to = -PI / 2
	await wait(0.6)
	var cup := add("CupWater", Transform3D(), 4 | LIT)
	_in_hand(cup)
	it_.reach("R", 1.0, Vector3(-0.10, 1.18, 0.34))
	it_.eyes_on = Vector3(6.6, 9.2, -2.3)
	sfx.play("tap_run", -8.0, Vector3(6.6, 9.1, -2.3))
	hear("컵에 물을 받는 소리", 2.4)
	await wait(2.6)
	it_.eyes_on = null
	it_.turn_to = -PI / 2 - 0.9
	it_.reach("R", 1.0, Vector3(-0.05, 1.60, 0.24))
	await wait(2.2)
	g.clocks(CLOCKS, 3, 21)
	it_.turn_to = -PI / 2
	it_.reach("R", 1.0, Vector3(-0.02, 1.02, 0.42))
	await wait(0.8)
	it_.held = null
	cup.visible = false
	cup_ = add("CupDown", Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.10), WASHED + Vector3(0, 0.006, 0)), 4)      # 조금 비뚤게 엎어 둔다
	sfx.play("put_cup", -9.0, WASHED)
	it_.reach("R", 0.0)
	await _walk([Vector3(5.52, FLOOR, -4.10)], 0.6)
	it_.turn_to = 0.0
	await wait(0.6)
	sfx.play("chair", -12.0, Vector3(6.05, 8.6, -4.4))
	var from := it_.at
	sit_on(it_, from, 0.0, SIT_LIFT, false)
	await slide(0.0, 1.0, 1.0, func(k): it_.at = from.lerp(Vector3(6.05, from.y, -4.52), k))
	sfx.play("coats", -14.0, Vector3(6.05, 9.0, -4.4))
	hear("의자에 앉는 소리", 2.4)
	g.clocks(CLOCKS, 3, 38)
	await wait(3.6)
	# 천천히 나를 본다
	it_.eyes_on = me
	await wait(2.8)
	it_.pose = "idle"
	sfx.play("chair", -14.0, Vector3(6.05, 8.6, -4.4))
	from = it_.at
	await slide(0.0, 1.0, 1.0, func(k): it_.at = from.lerp(Vector3(5.52, from.y, -4.25), k))
	it_.eyes_on = null

const SIT_LIFT := -0.40

func _in_hand(o: Node3D) -> void:
	it_.hold(o, "R", Person.GRIP)

# 내 옆에 앉아 내 손을 잡는다
func _beside() -> void:
	beat = "beside"
	await _walk([Vector3(5.20, FLOOR, -4.75)], 0.45)
	it_.turn_to = PI / 2
	await wait(0.8)
	# 침대가 깊이 꺼진다
	slide(0.0, 0.7, 6.0, func(k): _dread(k))
	sfx.play("bed", -5.0, Vector3(4.4, 8.8, -5.5))
	sfx.play("coats", -8.0, Vector3(4.7, 9.2, -5.5))
	hear("침대가 꺼지는 소리", 2.4)
	var a: Vector3 = g.seat["at"]
	slide(0.0, 1.0, 0.9, func(k): g.seat["at"] = a + Vector3(0.02, -0.065, -0.02) * k)
	it_.visible = false
	await wait(1.8)
	# 아빠의 웃는 얼굴이 한 뼘 앞에 있다
	it_.pose = "sit"
	it_.sit_k = 1.0
	it_.lift = 0.0
	it_.visible = true
	it_.follow = false
	var b := Basis(Vector3.UP, SEE)
	var near_ := a + b * Vector3(-0.05, -0.12, -0.50)
	var far := a + b * Vector3(-0.95, -0.05, -0.20)
	it_.put(far, 0.0)
	await tick()
	await tick()
	var off: Vector3 = it_.at - it_.eye_pos()
	var put := func(p: Vector3):
		var d := a - p
		it_.at = p + off
		it_.yaw = atan2(-d.x, -d.z)
	it_.eyes_on = me
	lord.paper_k = 1.6
	await slide(0.0, 1.0, 3.6, func(k): put.call(far.lerp(near_, k)))
	await wait(1.4)
	# 내 손을 들어 무게를 재 보고, 내려놓지 않는다. 내 손목은 그것의 두 손 사이에 있다
	var lay := {"y": 0.0}
	var hold_ := func(k: float):                       # 두 손은 내 가슴 앞, 눈에 보이는 높이에 온다
		lay["y"] = k
		var inv: Transform3D = it_.sk.global_transform.affine_inverse()
		var y := -0.235 + 0.085 * k
		it_.reach("L", 1.0, inv * (a + b * Vector3(0.165, y + 0.062, -0.355)))
		it_.reach("R", 1.0, inv * (a + b * Vector3(-0.150, y - 0.045, -0.365)))
	hold_.call(0.0)
	it_.hand_to["L"] = [b * Vector3(-1, -0.10, 0.02), b * Vector3(0, -1, 0.1), 0.42]       # 위에서 덮고
	it_.hand_to["R"] = [b * Vector3(1, -0.05, 0.12), b * Vector3(0, 1, 0), 0.30]           # 아래에서 받친다
	g.arms.pin_at("R", func(): return a + b * Vector3(0.030, -0.222 + 0.085 * float(lay["y"]), -0.255), b, Vector3(-0.30, 0.02, -1), Vector3(-0.05, -1, 0.02), [0.22, 0.12, 0.14, 0.20, 0.26], Vector2(0.35, 0.2))
	g.arms.rate["R"] = 3.0
	sfx.play("cloth", -12.0)
	hear("내 손을 들어 올리는 소리", 2.4)
	await slide(0.0, 1.0, 1.6, func(k): g.seat["at"] = a + Vector3(0.02, -0.065 + 0.012 * k, -0.02))
	g.arms.rate["R"] = 11.0
	for i in 2:
		sfx.play("breath1", -15.0, near_, "", 0.72)
		if i == 0:                                         # 두 번 들었다 놓으며 무게를 잰다
			for q in [1.0, 0.25, 1.0]:
				await slide(lay["y"], q, 1.15, hold_)
			await wait(0.5)
		else:
			await wait(2.4)
	g.clocks(CLOCKS, 3, 58)
	# 손을 제자리에 돌려놓는다
	g.arms.rate["R"] = 2.6
	g.arms.unpin("R")
	it_.reach("L", 0.0)
	it_.reach("R", 0.0)
	sfx.play("cloth", -15.0)
	await wait(0.9)
	await slide(1.0, 0.0, 2.2, func(k): put.call(far.lerp(near_, k)))
	it_.visible = false
	sfx.play("bed", -9.0, Vector3(4.4, 8.8, -5.5))
	slide(1.0, 0.0, 0.8, func(k): g.seat["at"] = a + Vector3(0.02, -0.065, -0.02) * k)
	slide(0.7, 0.25, 4.0, func(k): _dread(k))
	it_.pose = "idle"
	it_.sit_k = 0.0
	it_.put(g.place.sole(Vector3(5.10, FLOOR, -5.55)), PI / 2)

func _dread(k: float) -> void:
	g.dread = k
	g._apply_mood()

# 이불을 반듯하게 펴고, 불을 끄고 나간다
func _leave_() -> void:
	beat = "leave"
	await wait(0.6)
	sfx.play("cloth", -8.0, Vector3(4.0, 8.8, -6.2))
	hear("이불을 펴는 소리", 2.2)
	await wait(1.8)
	it_.visible = true
	it_.eyes_on = null
	await _walk([Vector3(5.10, FLOOR, -4.7), Vector3(5.45, FLOOR, -4.0), Vector3(5.45, FLOOR, -0.95)], 0.85)
	it_.turn_to = PI / 2 + 0.5
	await wait(0.4)
	sfx.play("switch", -8.0, SWITCH)
	set_room(false)
	sfx.bed({"wind": -20.0}, 1.0)
	await wait(0.8)
	door402.sec = 1.4
	door402.open()
	await wait(1.0)
	slide(0.0, 0.75, 1.0, func(k): it_.stoop = k)
	await _out_door(0.68)
	lord.bus = "Wall"
	lord.db = -2.0
	lord.at = Vector3(5.6, 8.1, 1.2)
	g.note("집주인이 나감")
	await lord.steps([Vector3(3.6, 8.1, 1.2)], 0.8, 0.6)

# 문을 나가 복도로 꺾어 들고, 그 뒤에서 문이 닫힌다. 모습은 문이 다 닫힌 다음에 치운다
func _out_door(sp: float) -> void:
	_walk([Vector3(5.92, FLOOR, -0.5), Vector3(5.92, 8.1, 0.85), Vector3(5.2, 8.1, 1.25), Vector3(3.9, 8.1, 1.25)], sp)
	await until(func(): return it_.at.z > 0.62, 8.0)
	door402.shut()
	await until(func(): return door402.k == 0.0)
	it_.stop()
	it_.visible = false

var cup_: Node3D

# 놀람 4. 참았던 숨을 내쉬고 문 쪽을 보면, 웃는 얼굴이 문틈에 있다
func _gap() -> void:
	beat = "gap"
	await wait(1.6)
	sfx.play("breath1", -3.0)
	hear("내쉬는 숨소리", 2.4)
	g.free = true
	g.seat = {"at": SEAT, "yaw": SEE, "lim": 1.1, "lo": -0.9, "hi": 0.6, "hold": true}
	_dread(0.0)
	g.send_off(moon_)
	# 보고 있지 않을 때 문이 소리 없이 열려 있다
	var face_ := Vector3(6.20, 9.72, 0.34)
	cue = {"look": Vector3(5.2, 9.3, -7.0)}
	await wait(1.6)
	await until(func(): return not in_view(Vector3(5.9, 9.4, 0.0), 0.42), 5.0)
	door402.open_a = -1.5                          # 복도 쪽으로 한 뼘 열려 있다
	door402.want = 0.44
	door402.k = 0.44
	door402._turn()
	it_.visible = true
	it_.stoop = 0.55
	it_.pose = "idle"
	it_.eyes_on = null
	it_.put(g.place.sole(Vector3(6.24, 8.1, 0.62)), 0.35)
	await tick()
	await tick()
	it_.at += face_ - it_.eye_pos()
	it_.eyes_on = me
	lord.paper_k = 0.5
	g.lit(it_, 1.1, Color(0.75, 0.86, 1.0))
	await wait(0.6)
	cue = {"look": face_}
	await until(func(): return in_view(it_.eye_pos(), 0.36))
	sfx.play("gasp", -11.0 if not hud.soft else -22.0)
	sfx.play("coats", -12.0 if not hud.soft else -22.0, face_, "Hall")
	g.shake = 0.55 if not hud.soft else 0.1
	g.fov_to = 38.0 if not hud.soft else 50.0
	slide(0.0, 0.6, 0.3, func(k): _dread(k))
	await wait(3.2)
	# 들어와서 비뚤어진 컵을 바로 놓고, 이번에는 정말로 나간다
	g.free = false
	g.lead(Vector3(6.05, 9.35, -1.6), 1.6)
	cue = {}
	door402.sec = 2.0
	door402.want = 1.0
	g.fov_to = g.FOV
	await wait(1.4)
	it_.put(g.place.sole(Vector3(5.95, 8.1, 0.9)), 0.0)
	it_.stoop = 1.0
	it_.eyes_on = null
	lord.bus = "Room"
	lord.db = -10.0
	await _walk([Vector3(5.92, FLOOR, -0.3), Vector3(5.85, FLOOR, -1.4), Vector3(5.98, FLOOR, -2.3)], 0.62)
	slide(1.0, 0.2, 1.0, func(k): it_.stoop = k)
	it_.turn_to = -PI / 2
	await wait(1.0)
	it_.reach("R", 1.0, Vector3(-0.05, 1.02, 0.42))
	await wait(0.9)
	if is_instance_valid(cup_):
		cup_.global_transform = Transform3D(Basis(Vector3.UP, 0.0), WASHED)
	sfx.play("put_cup", -8.0, WASHED)
	hear("컵을 바로 놓는 소리", 2.4)
	await wait(1.4)
	it_.reach("R", 0.0)
	slide(0.2, 1.0, 1.4, func(k): it_.stoop = k)
	await _walk([Vector3(5.85, FLOOR, -1.2)], 0.62)
	await _out_door(0.62)
	lord.hide_()
	g.lit(null)
	lord.bus = "Wall"
	lord.db = 0.0
	lord.at = Vector3(5.6, 8.1, 1.2)
	await lord.steps([Vector3(0.4, 8.1, 1.3)], 0.66, 0.66)
	lord.bus = "Deep"
	lord.db = -9.0
	await lord.steps([Vector3(-2.3, 6.75, 2.3)], 0.66, 0.66)
	slide(0.6, 0.0, 2.0, func(k): _dread(k))
	await wait(1.6)

func _four() -> void:
	beat = "bell"
	ledger_book = add("Ledger", LEDGER_ON, 1)
	made[-1].name = "LedgerProp"
	sfx.play("bell", -2.0, Vector3(6.72, 2.0, 0.3), "Wall")
	hear("아래층에서 종이 울린다", 3.0)
	await wait(3.0)
	await lights_on()
	sfx.bed({"indoor": -9.0, "wind": -16.0}, 1.0)
	hang_door()
	g.unlead()
	g.seat = {"at": SEAT, "to": Vector3(5.05, FLOOR, -4.7), "yaw": SEE, "lim": 1.6, "k": 0.0}
	g.free = true

# ================= 장부 =================
func n6_ledger(first: bool) -> void:
	if first:
		past_rows(6)
		await after_four(6)
		g.feet = g.place.ground(Vector3(5.6, FLOOR, -2.2))
		g.eye_y = g.feet.y
		g.yaw = PI
		add("Chair", Transform3D(Basis(Vector3.UP, 0.0), CHAIR), 1)
		cup_ = add("CupDown", Transform3D(Basis(), WASHED), 4)
		g.free = true
	var tag := add("NameTag", Transform3D(Basis(Vector3.UP, 0.25), CHAIR + Vector3(0.02, 0.470, 0.02)), 1)
	room_door()
	_light_loop()
	door402.leaves.append([ledger_book, LEDGER_ON])
	await go_out("문 열고 나가 보기")
	door402.leaves.pop_back()
	await take_book()
	room_door()
	_light_loop()
	var it := [{"id": "chair", "at": CHAIR + Vector3(0, 0.55, 0), "label": "문 씨가 앉던 의자 보기", "reach": 1.9, "in": "villa", "opts": [["문정훈 적기", "문정훈", "moonout"]]}]
	it.append_array(same_items([], "room402"))
	plan = ["it:chair"]
	after = []
	after_do = _thanks
	var v := await look_for("없어진 것 하나를 찾아 장부에 적기", it)
	if v != "none":
		await do_("tag", tag.global_position, "이름표 보기", "의자 위에 놓인 이름표 보기", "", 0.14, 1.9)
		await read(["302호", "문정훈"], "tag", 1.0)
		await said("n6_me2", 0.6)
		await said("n6_me3", 0.2)
		tag.visible = false
		sfx.play("paper", -12.0)
		if g.zone_at(g.feet) != "room402":
			await go_home_("방으로 들어가기")
		if not room_on:
			task("불 켜기", ["light"])
			await until(func(): return room_on)
			done()
	await finish_night(v, "")

# 처음 보는 도장이다
func _thanks(_v: String) -> void:
	var r: Dictionary = rows[-1]
	r["s"] = "감사합니다."
	await wait(0.8)
	sfx.play("stamp", -5.0)
	r["sk"] = 1.0
	g.note("[도장] 감사합니다.")
	await wait(2.0)
