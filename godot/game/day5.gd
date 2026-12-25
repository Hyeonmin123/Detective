# 다섯째 날. 401호 벽에서 내 이름을 아홉 번 찾는다 → 관리실 서랍의 장부와 열쇠 → 지하로 내려간다 [초안]
extends Night

const STEPS := ["d5", "d5_office"]
const BLOT := Vector3(0.02, 9.50, -3.75)

func d5(_first: bool) -> void:
	hud.black = 1.0
	await card("line", "다섯째 날", 2.6)
	await house(5, 13, 10, 1.0, ["401"])
	past_rows(5)
	ledger_book = add("Ledger", LEDGER_ON, 1)
	door402.leaves.append([ledger_book, LEDGER_ON])
	g.place.find("MY_SHOES").visible = true
	my_rows()
	in_bed()
	sfx.bed({"indoor": -8.0, "city": -20.0, "wind": -16.0}, 1.5)
	isul = await g.bring("isul", g.place.sole(Vector3(4.55, 8.1, 0.95)), -PI / 2)
	isul.eyes_on = me
	isul.auto_layer = true
	var d1 := unit_door("401", 2.35, 8.1)
	g.free = true
	await fade(0.0, 1.6)
	room_door()
	await go_out("복도에 나가 보기")
	sfx.bed({"indoor": -4.0, "wind": -14.0}, 1.2)
	await until(func(): return near(isul.at, 2.4))
	g.lit(isul, 0.4)
	await line("d5_i1", isul, 0.3)
	g.lit(null)
	d1.open()
	isul.solid = false
	isul.step_snd = "step_floor"
	isul.step_db = -14.0
	isul.eyes_on = null
	isul.speed = 1.0
	isul.go(g.place.ground(Vector3(2.77, 8.1, 0.95)), 1.0)
	_isul_in()
	await enter_by("401", Vector3(2.2, 9.4, -2.6), "room401", "이설을 따라 401호에 들어가기")
	sfx.bed({"indoor": -12.0, "wind": -14.0}, 1.0)
	await until(func(): return near(isul.at, 2.7) and not isul.walking())
	isul.solid = true
	isul.eyes_on = me
	g.lit(isul, 0.35)
	await line("d5_i2", isul, 0.4)
	await line("d5_i3", isul, 0.4)
	g.lit(null)
	isul.eyes_on = NAMES
	await do_("names", NAMES, "벽에 적힌 글씨 읽기", "내 이름이 적힌 데를 찾아 읽기", "", 0.5, 1.9)
	await read(wall_lines(), "wall", 3.0)
	isul.eyes_on = me
	sfx.cut_air(true, 0.05)
	await wait(0.6)
	await line("d5_i4", isul, 1.2)
	await line("d5_n1", null, 1.6)
	sfx.cut_air(false, 5.0)
	await line("d5_n6", null, 0.4)
	await line("d5_i18", isul, 0.6)
	# 새까맣게 덧칠한 자리. 이설이 손으로 가린다
	g.spot("blot", BLOT, "덧칠한 자리 보기", 1.9, 0.35, 12.0)
	task("벽에 새까맣게 덧칠한 자리 보기", ["blot"])
	await press("blot")
	g.unspot("blot")
	done()
	isul.eyes_on = null
	isul.solid = false
	await isul.go(g.place.ground(Vector3(0.45, 8.22, -3.72)), 1.6, -PI / 2)
	isul.eyes_on = me
	isul.feel({"brow_sad": 0.45, "mouth_down": 0.2})
	g.lit(isul, 0.4)
	await wait(0.7)
	await line("d5_i5", isul, 0.9)
	isul.turn_to = null
	isul.follow = true
	isul.feel({})
	isul.solid = true
	await line("d5_i6", isul, 0.4)
	await line("d5_i7", isul, 0.3)
	g.lit(null)

func _isul_in() -> void:
	await isul.arrived
	isul.way = PackedVector3Array([isul.at, Vector3(2.42, 8.14, 0.30), Vector3(2.35, 8.22, -0.62), Vector3(1.75, 8.22, -2.6), Vector3(1.55, 8.22, -4.1)])
	isul.speed = 0.95
	await until(func(): return not isul.walking(), 14.0)
	isul.turn_to = null

# ================= 관리실 =================
const DESK := Vector3(8.05, 0.71, -3.25)

func d5_office(first: bool) -> void:
	if first:
		await house(5, 13, 20, 1.0, ["401"])
		past_rows(5)
		my_rows()
		unit_door("401", 2.35, 8.1).open(true)
		g.feet = g.place.ground(Vector3(2.0, 8.22, -3.0))
		g.eye_y = g.feet.y
		g.yaw = PI
		isul = await g.bring("isul", g.place.sole(Vector3(1.0, 8.22, -3.6)), -PI / 2)
		g._mood(true)
		sfx.bed({"indoor": -6.0, "wind": -14.0}, 1.0)
		g.free = true
		await fade(0.0, 1.0)
	else:
		room_door()
	isul.step_snd = "step_floor"
	isul.step_db = -15.0
	isul.stair_speed = 1.05
	tail(isul)
	var od: Door = g.door("office", ["DOOR_OFFICE"], Vector3(8.83, 0, -0.03), Vector3(0.84, 0, 0), -1.75)
	od.snd_open = "wood_open"
	od.snd_shut = "wood_shut"
	od.bus = "Hall"
	g.spot("office", Vector3(9.55, 1.0, 0.02), "문 열기", 1.7, 0.2, 16.0)
	_door_loop(od, "office")
	await enter_by("office", Vector3(9.4, 1.2, -1.4), "office", "비어 있는 관리실에 들어가기")
	sfx.near("clock", "clock", Vector3(8.6, 2.0, -3.4), -16.0, 1.2)
	untail(isul)
	isul.solid = false
	isul.go(g.place.ground(Vector3(9.55, 0, -0.75)), 1.0, 0.5)
	await do_("drawer", DESK, "서랍 열기", "관리인의 서랍 열어 보기", "", 0.3, 1.8)
	var dr: Node3D = g.place.find("DRAWER")
	if not dr.has_meta("at0"):
		dr.set_meta("at0", dr.global_transform)
	var o: Transform3D = dr.get_meta("at0")
	dr.global_transform = o
	sfx.play("wood_open", -11.0, DESK)
	var bk := add("Ledger", Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, -PI / 2 * 0.0), DESK + Vector3(0, 0.03, -0.12)), 1)
	bk.visible = false
	await slide(0.0, 1.0, 0.6, func(k): dr.global_transform = o.translated(Vector3(0, 0, 0.24 * k)))
	await wait(0.3)
	await read(["302호 이름.", "201호 할머니.", "403호 강태오."], "book", 2.4)
	await said("d5_me1", 0.4)
	isul.eyes_on = me
	await line("d5_i8", isul, 0.4)
	aside("d5_i9", isul)
	isul.eyes_on = g.place.find("KEYRING").global_position
	await do_("keys", g.place.find("KEYRING").global_position + Vector3(0, 0.03, 0), "열쇠 꾸러미 챙기기", "식탁에 놓인 열쇠 꾸러미 챙기기", "", 0.2, 1.7)
	sfx.play("keys", -6.0)
	g.place.find("KEYRING").visible = false
	isul.eyes_on = me
	tail(isul)
	await quiet()
	await do_("b1", Vector3(-0.92, 1.0, 2.25), "지하 문 열기", "계단 밑 지하 문으로 가기", "", 0.35, 1.8)
	g.free = false
	untail(isul)
	sfx.hush_near()
	sfx.play("keys", -8.0, Vector3(-0.95, 1.0, 2.2), "Hall")
	await wait(0.9)
	sfx.play("steel_lock", -5.0, Vector3(-0.95, 1.0, 2.2), "Hall")
	await wait(0.7)
	sfx.play("steel_open", -7.0, Vector3(-0.95, 1.0, 2.2), "Hall")
	var from := me()
	g.seat = {"at": from}
	g.lead(Vector3(-2.6, 1.05, 2.15), 1.2)
	await slide(0.0, 1.0, 1.2, swing("DOOR_B1", Vector3(-0.98, 0, 2.68), -1.40))
	slide(0.0, 1.0, 1.7, func(k):
		if g.seat != null:
			g.seat["at"] = from.lerp(Vector3(-1.45, from.y - 0.10, 2.22), k))
	await wait(0.7)
	await fade(1.0, 1.0)
	g.unlead()
	g.seat = null
	swing("DOOR_B1", Vector3(-0.98, 0, 2.68), -1.40)
	dr.global_transform = o
	await minded()
	clear_made()
