# 넷째 날. 짐을 싸서 내려갔더니 유리문 자리가 벽이다 → 문 씨와 302호의 빈방 → 옥상에서 이설과 보는 노을 [초안]
extends Night

const STEPS := ["d4", "d4_302", "d4_roof", "d4_back"]
const CHAIR_AT := Vector3(9.35, 0.0, 3.55)
const SEAT302 := Vector3(5.10, 5.52, -4.75)
const MOON_LIFT := -0.40
const HIGH := 8.1
var moon_: Person

func d4(_first: bool) -> void:
	hud.black = 1.0
	await card("line", "넷째 날", 2.6)
	await house(4, 16, 40, 0.8, ["302"])
	past_rows(4)
	ledger_book = add("Ledger", LEDGER_ON, 1)
	door402.leaves.append([ledger_book, LEDGER_ON])
	g.place.find("MY_SHOES").visible = true
	var bat := add("Bat", Transform3D(Basis(Vector3.UP, PI / 2 + 0.1), Vector3(6.30, 8.1, 0.95)), 1)
	await _moon_down()
	in_bed()
	sfx.bed({"indoor": -8.0, "city": -20.0, "wind": -16.0}, 1.5)
	g.free = true
	await fade(0.0, 1.6)
	room_door()
	await go_out("복도에 나가 보기")
	sfx.bed({"indoor": -4.0, "wind": -14.0}, 1.2)
	roll_a_bit(bat)
	await do_("bat", func(): return bat.global_position + Vector3(0, 0.05, 0), "방망이 보기", "복도에 굴러다니는 방망이 보기", "", 0.3, 2.1)
	await said("d4_me1", 0.3)
	await do_("crate", Vector3(8.2, 8.42, 0.46), "상자 보기", "옆에 놓인 상자 보기", "", 0.28, 2.1)
	await read(["403호", "강태오"], "tag", 1.0)
	await said("d4_me5", 0.3)
	# 장부에 내 글씨로 403호가 적혀 있다. 그 위에는 아빠라고 적혀 있다. 그래서 떠나기로 한다
	await do_("book", func(): return ledger_book.global_position, "장부 보기", "문고리에 걸린 장부 보기", "", 0.14, 1.7)
	await see_ledger(["d4_me6", "d4_me7"], 0.4)
	await said("d4_me2", 0.3)
	await go_home_("방에 가서 짐 싸기")
	await pack()
	await go_out("상자를 들고 건물 밖으로 나가기")
	g.spot("exit", Vector3(10.2, 1.15, 3.3), "", 0.0, 0.3, 14.0)
	task("상자를 들고 건물 밖으로 나가기", ["exit"])
	await until(func(): return g.feet.y < 1.0 and g.feet.x > 1.2 and g.feet.z < 5.2)
	g.unspot("exit")
	done()
	cue = {"look": Vector3(10.3, 1.4, 3.3)}
	await said("d4_me3", 0.5)
	cue = {}
	await do_("down", Vector3(9.75, 0.35, 1.05), "상자 내려놓기", "창가에 상자 내려놓기", "", 0.4, 2.0)
	var b: Node3D = g.box
	g.box = null
	g.layers(b, 1)
	await glide(b, Transform3D(Basis(Vector3.UP, 0.2), Vector3(9.55, 0.0, 1.0)), 0.5)
	sfx.play("put_hard", -10.0, Vector3(9.6, 0.1, 1.1), "Hall")
	await do_("win", Vector3(10.3, 1.45, 0.75), "창문 열기", "옆 창문 열어 보기", "", 0.3, 2.1)
	hall_window(1)
	await wait(0.12)
	g.place.outside.sink(HIGH)                     # 1층 창밖의 골목이 4층 높이만큼 아래에 있다
	sfx.bed({"indoor": -8.0, "wind": -3.0}, 0.8)
	await wait(1.4)
	cue = {"look": Vector3(10.3, 1.35, 0.55)}
	await said("d4_me4", 0.4)
	await said("d4_me10", 0.5)
	cue = {}
	moon_.eyes_on = me
	g.lit(moon_, 0.5)
	await line("d4_m1", moon_, 0.4)
	await line("d4_n1")
	moon_.feel({"brow_sad": 0.5, "mouth_down": 0.3})
	await line("d4_m2", moon_, 0.5)
	await line("d4_m7", moon_, 0.6)
	await line("d4_m3", moon_, 0.2)
	g.lit(null)

# 벽 앞에 의자를 놓고 앉은 문 씨
func _moon_down() -> void:
	add("Chair", Transform3D(Basis(Vector3.UP, -PI / 2), CHAIR_AT), 1)
	moon_ = await g.bring("moon", CHAIR_AT, PI / 2)
	sit_on(moon_, CHAIR_AT, PI / 2, MOON_LIFT)
	moon_.eyes_on = Vector3(8.4, 0.2, 3.4)
	moon_.feel({"mouth_down": 0.3, "brow_sad": 0.35})

# 바람도 없는데 조금 굴러갔다 돌아온다
func roll_a_bit(b: Node3D) -> void:
	var o := b.global_transform
	await wait(0.6)
	sfx.play("bat_roll", -20.0, o.origin, "Hall", 1.1)
	for q in [[0.0, -0.32, 1.5], [-0.32, -0.20, 1.2], [-0.20, -0.24, 0.9]]:
		if not is_instance_valid(b):
			return
		await slide(q[0], q[1], q[2], func(x):
			if is_instance_valid(b):
				b.global_transform = Transform3D(Basis(), o.origin + Vector3(x, 0.033, 0)) * Transform3D(o.basis * Basis(Vector3.RIGHT, -x / 0.033), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -0.033, 0)))

# 물건이 하나씩 상자로 들어간다
const PACK := Vector3(5.10, 8.222, -3.75)
func pack() -> void:
	var op := add("BoxOpen", Transform3D(Basis(Vector3.UP, 0.3), PACK), 4)
	await do_("pack", PACK + Vector3(0, 0.25, 0), "짐 담기", "방에 가서 짐 싸기", "", 0.3, 2.0)
	await _open_all()
	for it in ITEMS:
		for n: Node3D in nodes_of(it):
			if not n.visible:
				continue
			var from := n.global_transform
			sfx.play(it[4], -13.0, from.origin)
			_fly(n, from, Transform3D(from.basis, PACK + Vector3(0, 0.16, 0)), 0.42, behind_door(spot_of(it[0])) == "bath")
			await wait(0.24)
	await wait(0.4)
	g.place.find("MINE").visible = false
	op.visible = false
	var b := add("BoxClosed", Transform3D(Basis(Vector3.UP, 0.3), PACK), 4 | 1)
	sfx.play("tape", -5.0, PACK)
	hear("테이프 붙이는 소리", 1.8)
	await wait(1.3)
	await do_("lift", PACK + Vector3(0, 0.2, 0), "상자 들기", "상자 들기", "", 0.3, 2.0)
	await heave(b)

# 물건을 넣어 둔 옷장과 욕실의 문을 먼저 연다
func _open_all() -> void:
	var w := ITEMS.filter(func(it): return not lost(it[0])).map(func(it): return behind_door(spot_of(it[0])))
	if "closet" in w and closet[0].want == 0.0:
		closet_open(true)
		await wait(0.6)
	if "bath" in w and bath.want == 0.0:
		bath.open()
		await wait(0.7)

# 물건 하나가 옮겨 간다. 욕실에서는 벽이 아니라 문으로 드나든다
const BATH_WAY := Vector3(4.80, 9.15, -1.66)
func _fly(n: Node3D, from: Transform3D, to: Transform3D, sec: float, bath_ := false) -> void:
	var by := Transform3D(from.basis.slerp(to.basis.orthonormalized(), 0.5) if from.basis.is_equal_approx(from.basis.orthonormalized()) else from.basis, BATH_WAY)
	if bath_:
		await slide(0.0, 1.0, sec * 0.8, func(k): n.global_transform = from.interpolate_with(by, k))
		await slide(0.0, 1.0, sec * 0.8, func(k): n.global_transform = by.interpolate_with(to, k))
	else:
		await slide(0.0, 1.0, sec, func(k): n.global_transform = from.interpolate_with(to, k).translated(Vector3(0, 0.33 * sin(k * PI), 0)))
	n.global_transform = to

# ================= 302호 =================
func d4_302(first: bool) -> void:
	if first:
		await house(4, 16, 55, 0.8, ["302"])
		past_rows(4)
		g.place.find("MINE").visible = false
		g.place.outside.sink(HIGH)
		hall_window(1, true, 0.0)
		add("BoxClosed", Transform3D(Basis(Vector3.UP, 0.2), Vector3(9.55, 0.0, 1.0)), 1)
		await _moon_down()
		g.feet = g.place.ground(Vector3(7.6, 0, 3.2))
		g.eye_y = g.feet.y
		g.yaw = -PI / 2
		g._mood(true)
		sfx.bed({"indoor": -8.0, "wind": -8.0}, 1.0)
		g.free = true
		await fade(0.0, 1.0)
	g.box = null
	var m := moon_
	var c := unit_door("302", 5.8, 5.4)
	m.pose = "idle"
	m.solid = true
	m.follow = false
	m.auto_layer = true
	await wait(0.9)
	m.step_snd = "step_dress"
	m.step_db = -13.0
	m.eyes_on = null
	g.spot("m_", func(): return m.at + Vector3(0, 1.2, 0), "", 0.0, 0.1, 14.0)
	task("문 씨 따라가기", ["m_"])
	_wait_for_me(m)
	await m.go(g.place.ground(Vector3(6.35, 5.4, 0.95)), PACE)
	c.open()
	await wait(1.1)
	m.solid = false
	m.speed = 1.15
	m.way = PackedVector3Array([m.at, Vector3(5.85, 5.42, 0.35), Vector3(5.80, 5.52, -0.70), Vector3(5.45, 5.52, -2.4), SEAT302 + Vector3(0.05, 0, 0.62)])
	await until(func(): return not m.walking(), 14.0)
	m.turn_to = PI
	await wait(0.9)
	var a := m.at
	await slide(0.0, 1.0, 0.5, func(k): m.at = a.lerp(SEAT302, k))
	sit_on(m, SEAT302, PI, MOON_LIFT, false)
	sfx.play("chair", -14.0, SEAT302)
	g.unspot("m_")
	await enter_by("302", Vector3(5.3, 6.7, -3.0), "room302", "302호에 들어가 보기")
	sfx.bed({"indoor": -12.0, "wind": -12.0}, 1.0)
	m.eyes_on = me
	g.lit(m, 0.55)
	await until(func(): return near(m.at, 2.9))
	await wait(0.6)
	await line("d4_m4", m, 1.0)
	m.eyes_on = Vector3(3.6, 6.9, -4.6)
	await wait(1.2)
	m.eyes_on = me
	m.feel({"brow_sad": 0.55, "brow_up": 0.2})
	await line("d4_m5", m, 0.6)
	await line("d4_n2")
	m.feel({"mouth_down": 0.35, "brow_sad": 0.4})
	await wait(1.0)
	await line("d4_m6", m, 0.3)
	g.lit(null)
	m.eyes_on = Vector3(5.1, 5.6, -3.4)
	g._want(Place.files("roof_sunset"))
	await to_roof("계단을 끝까지 올라가 옥상 문 열기")
	await minded()
	clear_made()

const PACE := 1.65                             # 문 씨의 걸음

# 따라오는 사람을 기다리며 앞서 걷는다
func _wait_for_me(p: Person) -> void:
	await tick()
	while p in g.cast and p.walking():
		var d: float = g.feet.distance_to(p.at)
		p.speed = PACE if d < 6.0 else (0.8 if d < 9.0 else 0.0001)
		await tick()

# ================= 옥상 =================
const RAIL := Vector3(-0.6, 0, -0.62)

func d4_roof(_first: bool) -> void:
	hud.black = 1.0
	await g.enter("roof_sunset")
	on_roof()
	isul = await g.bring("isul", g.place.sole(RAIL), PI)
	isul.follow = false
	isul.eyes_on = Vector3(-1.5, 3.2, 30.0)
	isul.feel({"mouth_down": 0.1})
	sfx.bed({"city": -10.0, "wind": -2.0}, 1.2)
	g.free = true
	sfx.play("steel_shut", -14.0, Vector3(-3.4, 1.0, -5.97))
	await fade(0.0, 0.9)
	await reach_to("i_", RAIL + Vector3(0, 1.2, 0), func(): return near(isul.at, 2.3), "난간에 선 이설에게 가기")
	g.lit(isul, 0.18, Color(1.0, 0.72, 0.52))
	await wait(0.8)
	await line("d4_n7", null, 0.5)
	await line("d4_i7", isul, 1.0)
	await line("d4_i1", isul, 0.4)
	await line("d4_n3", null, 0.5)
	await line("d4_i2", isul, 0.6)
	await line("d4_n4", null, 0.4)
	await line("d4_i3", isul, 0.5)
	await line("d4_i8", isul, 0.7)
	await line("d4_i4", isul, 0.6)
	await line("d4_n5", null, 0.6)
	await line("d4_i5", isul, 0.6)
	await line("d4_n6", null, 0.2)
	# 나를 한참 본다. 그러고는 다시 하늘을 본다
	isul.follow = true
	isul.eyes_on = me
	isul.feel({"brow_sad": 0.3})
	g.lit(isul, 0.5, Color(1.0, 0.72, 0.52))
	await wait(4.2)
	g.lit(isul, 0.18, Color(1.0, 0.72, 0.52))
	isul.eyes_on = Vector3(-1.5, 3.2, 30.0)
	isul.turn_to = PI
	isul.follow = false
	isul.feel({"mouth_down": 0.1})
	await wait(1.6)
	await line("d4_i6", isul, 1.4)
	# 있고 싶은 만큼 있는다
	g.spot("sit", Vector3(2.6, 0.45, -1.55), "평상에 앉기", 2.0, 0.4, 9.0)
	g.spot("hut", Vector3(-3.45, 1.0, -5.95), "문 열기", 1.9, 0.35, 14.0)
	task("충분히 보고 내려가기", ["hut"])
	while not did.has("hut"):
		if did.has("sit"):
			did.erase("sit")
			g.sit(Vector3(2.6, 1.16, -1.62), Vector3(2.6, 0.0, -0.85), PI, 2.4)
		g.spots["sit"]["on"] = g.seat == null
		await tick()
	did.erase("hut")
	g.unspot("sit")
	g.unspot("hut")
	done()
	g.free = false
	sfx.play("steel_open", -10.0)
	await fade(1.0, 0.7)
	clear_made()

# 옥상에서 제 발로 내려온다. 1층에 두고 온 상자가 문 앞에 올라와 있다
func d4_back(_first: bool) -> void:
	await house(4, 19, 40, 0.0)
	past_rows(4)
	g.place.find("MINE").visible = false
	on_top()
	g.unspot("roof")
	room_door()
	free_book()
	_light_loop()
	set_room(false)
	var b := add("BoxClosed", Transform3D(Basis(Vector3.UP, 0.15), Vector3(5.02, 8.1, 0.66)), 1)
	sfx.bed({"indoor": -4.0, "wind": -14.0}, 1.0)
	g.free = true
	await fade(0.0, 0.9)
	await do_("lift", Vector3(5.02, 8.32, 0.70), "상자 들기", "402호로 돌아가기", "", 0.3, 2.0)
	say("d4_me8")
	await heave(b, 0.55)
	await go_home_("상자를 들고 방으로 들어가기")
	g.layers(b, 4 | 1)
	if not room_on:
		task("불 켜기", ["light"])
		await until(func(): return room_on)
		done()
	await unpack(b)
	await said("d4_me9", 0.3)
	await lie_down()
	await minded()

# 담았던 것을 도로 꺼내 제자리에 놓는다
func unpack(b: Node3D) -> void:
	await do_("down", PACK + Vector3(0, 0.1, 0), "상자 내려놓기", "상자 내려놓기", "", 0.35, 2.0)
	g.box = null
	await glide(b, Transform3D(Basis(Vector3.UP, 0.3), PACK), 0.5)
	sfx.play("put_hard", -11.0, PACK)
	await do_("open", PACK + Vector3(0, 0.25, 0), "짐 풀기", "짐 도로 풀기", "", 0.3, 2.0)
	sfx.play("tape", -5.0, PACK)
	hear("테이프 뜯는 소리", 1.6)
	await wait(0.9)
	b.visible = false
	var op := add("BoxOpen", Transform3D(Basis(Vector3.UP, 0.3), PACK), 4)
	op.name = "BoxEmpty"
	g.place.find("MINE").visible = true
	var all := []
	for it in ITEMS:
		for n: Node3D in nodes_of(it):
			if n.visible:
				all.append([n, n.global_transform, it[4]])
				n.global_transform = Transform3D(n.global_basis, PACK + Vector3(0, 0.14, 0))
	await _open_all()
	for q in all:
		var to: Transform3D = q[1]
		_fly(q[0], (q[0] as Node3D).global_transform, to, 0.46, in_bath(to.origin))
		await wait(0.40)
		sfx.play(q[2], -13.0, to.origin)
	await wait(0.3)
