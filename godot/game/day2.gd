# 둘째 날. 장부에 '영수함.' → 골목 빨래방에서 일자리와 태오 → 우편함 앞 이설, 엄마가 보낸 반찬 [초안]
extends Night

const STEPS := ["d2", "d2_town", "d2_home"]

func d2(_first: bool) -> void:
	hud.black = 1.0
	await card("line", "둘째 날", 2.6)
	await house(2, 8, 20, 1.0)
	past_rows(2)
	ledger_book = add("Ledger", LEDGER_ON, 1)
	door402.leaves.append([ledger_book, LEDGER_ON])
	g.place.find("MY_SHOES").visible = true
	in_bed()
	sfx.bed({"indoor": -8.0, "city": -16.0, "wind": -18.0}, 1.5)
	g.free = true
	await fade(0.0, 1.6)
	room_door()
	await go_out("문고리에 걸어 둔 장부 보기")
	sfx.bed({"indoor": -4.0, "city": -20.0, "wind": -16.0}, 1.2)
	await do_("book", func(): return ledger_book.global_position, "장부 보기", "문고리에 걸어 둔 장부 보기", "", 0.14, 1.7)
	await see_ledger("d2_me1")
	await do_("exit", Vector3(10.2, 1.15, 3.3), "나가기", "밖에 나가 일자리 찾기", "d2_me2", 0.3, 1.9)
	sfx.play("glass_open", -6.0, Vector3(10.3, 1.1, 3.3), "Hall")
	g.free = false
	await fade(1.0, 0.8)
	await minded()
	clear_made()

# ================= 골목 =================
const LAUNDRY := Vector3(2.97, 0.13, 3.61)      # 빨래방 문의 경첩

func d2_town(_first: bool) -> void:
	hud.black = 1.0
	await g.enter("alley_day")
	g.feet = g.place.ground(Vector3(0.45, 2.1, -13.6))
	g.eye_y = g.feet.y
	g.yaw = PI
	g.pitch = -0.05
	sfx.bed({"city": -2.0, "wind": -12.0}, 1.2)
	sfx.near("dryer", "cooler", Vector3(6.4, 1.0, 3.9), 3.0, 1.6)
	var jn := add("JobNote", Transform3D(Basis(), JOB + Vector3(0, 0, -0.03)), 1)
	jn.name = "JobNote_"
	taeo = await g.bring("taeo", g.place.sole(Vector3(5.05, 0.13, 4.6)), PI / 2)
	taeo.eyes_on = Vector3(6.6, 1.0, 4.7)
	taeo.follow = false
	taeo.feel({"mouth_down": 0.3})
	var d: Door = g.door("laundry", ["DOOR_LAUNDRY"], LAUNDRY, Vector3(0, 0, 0.94), 1.4)
	d.snd_open = "glass_open"
	d.snd_shut = "glass_shut"
	d.db = -10.0
	d.sec = 0.8
	g.free = true
	await fade(0.0, 1.0)
	g.spot("laundry", func(): return d.mid() + Vector3(0, 1.1, 0), "문 열기", 1.7, 0.3, 24.0)
	_door_loop(d, "laundry")
	await enter_by("laundry", Vector3(4.3, 1.2, 4.1), "laundry", "골목 빨래방에 일자리 있는지 보기")
	sfx.bed({"city": -14.0, "indoor": -4.0}, 1.0)
	taeo.follow = true
	taeo.eyes_on = me
	taeo.feel({"smile": 0.6, "eye_joy": 0.2})
	await wait(0.4)
	await line("d2_t1", taeo)
	await line("d2_n1")
	taeo.feel({"brow_sad": 0.35, "mouth_down": 0.3})
	await line("d2_t2", taeo)
	await line("d2_n2")
	taeo.feel({"brow_up": 0.3, "wide": 0.2})
	await line("d2_t3", taeo)
	await line("d2_n3")
	taeo.feel({"smile": 0.35})
	aside("d2_t4", taeo)
	await do_("job", JOB, "구인 쪽지 보기", "벽에 붙은 구인 쪽지 보기", "", 0.2, 1.8)
	await read([["사람 구함", "#1c1c1c", 1], ["빨래방 청소, 하루 두 시간", "#1c1c1c", 1], ["한 달 삼십만 원", "#1c1c1c", 1], ["구했습니다", "#a02018"]], "job")
	say("d2_me3")
	await do_("entry", Vector3(0.45, 3.22, -15.0), "들어가기", "무상빌라로 돌아가기", "", 0.4, 2.0)
	g.free = false
	sfx.play("glass_open", -5.0, Vector3(0, 3.2, -15.0))
	await fade(1.0, 0.9)
	await minded()
	clear_made()

const JOB := Vector3(4.72, 1.72, 1.40)

# ================= 우편함과 소포 =================
const SHELF := Vector3(5.35, 0.76, 6.36)

func d2_home(_first: bool) -> void:
	await house(2, 18, 40, 0.45)
	past_rows(2)
	g.feet = g.place.ground(Vector3(9.75, 0, 3.2))
	g.eye_y = g.feet.y
	g.yaw = PI / 2 - 0.25
	g.pitch = -0.02
	sfx.bed({"indoor": -3.0, "wind": -16.0}, 1.0)
	isul = await g.bring("isul", g.place.sole(Vector3(2.15, 0, 6.02)), PI)
	isul.follow = false
	isul.solid = true
	isul.eyes_on = Vector3(2.2, 1.35, 6.6)
	counting()
	var box: Node3D = parcel_()
	await wait(0.2)
	sfx.play("glass_shut", -13.0, Vector3(10.3, 1.1, 3.3), "Hall")
	g.free = true
	await fade(0.0, 1.0)
	g.spot("i_", Vector3(3.4, 1.0, 4.9), "", 0.0, 0.1, 12.0)
	task("방으로 올라가기", ["i_"])
	await until(func(): return near(isul.at, 3.1))
	g.unspot("i_")
	done()
	g.lit(isul, 0.3)
	await line("d2_i1", isul, 0.5)
	await line("d2_n4")
	count_on = false
	isul.follow = true
	isul.eyes_on = me
	isul.reach("R", 0.0)
	await wait(0.5)
	await line("d2_i2", isul, 0.6)
	isul.follow = false
	isul.eyes_on = Vector3(2.2, 1.35, 6.6)
	await do_("parcel", SHELF + Vector3(0, 0.12, -0.1), "소포 들기", "택배함에 온 소포 보기", "", 0.24, 1.8)
	say("d2_me4")
	sfx.play("box", -10.0, SHELF)
	var from := box.global_transform
	await slide(0.0, 1.0, 0.7, func(k): box.global_transform = from.interpolate_with(g.box_at(), k))
	g.box = box
	g.lit(null)
	room_door()
	_light_loop()
	await go_home_("402호로 올라가기")
	g.send_off(isul)
	g.layers(box, 4)
	fridge_near()
	await unpack_food(box)
	g.save["food"] = true
	await lie_down()
	await minded()

func parcel_() -> Node3D:
	var w := Node3D.new()
	g.add_child(w)
	made.append(w)
	var b: Node3D = g.prop("BoxFood")
	w.add_child(b)
	g.layers(w, 1)
	w.global_transform = Transform3D(Basis(Vector3.UP, 0.08), SHELF)
	return w

# 우편함 이름표를 손으로 하나씩 짚는다
var count_on := true
func counting() -> void:
	var i := 0
	while count_on and isul in g.cast:
		isul.reach("R", 1.0, Vector3(0.20 - 0.13 * (i % 4), 1.36 - 0.12 * int(i / 4.0), 0.42))
		i = (i + 1) % 12
		await wait(0.9)

func unpack_food(box: Node3D) -> void:
	var at := Vector3(5.05, 8.222, -3.65)
	await do_("down", at + Vector3(0, 0.1, 0), "소포 내려놓기", "소포 내려놓기", "", 0.3, 1.9)
	g.box = null
	await glide(box, Transform3D(Basis(Vector3.UP, 0.35), at), 0.5)
	sfx.play("put_hard", -10.0, at)
	await wait(0.4)
	sfx.play("tape", -5.0, at)
	hear("테이프 뜯는 소리", 1.6)
	await wait(1.0)
	box.visible = false
	var op: Node3D = add("BoxOpen", Transform3D(Basis(Vector3.UP, 0.35), at), 4)
	await do_("open", at + Vector3(0, 0.25, 0), "쪽지 보기", "소포 안의 쪽지 보기", "", 0.25, 1.8)
	await read(NOTE)
	say("d2_me5")
	await do_("fridge", Vector3(6.14, 8.85, -1.45), "냉장고 열기", "반찬을 냉장고에 넣기", "", 0.25, 1.6)
	await fridge(true)
	g.place.find("BANCHAN").visible = true
	for i in 3:
		g.place.find("BAN%d" % i).visible = false
	for i in 3:
		var b: Node3D = g.place.find("BAN%d" % i)
		var n: String = ["콩자반", "멸치볶음", "깻잎"][i]
		await do_("ban", b.global_position + Vector3(0, 0.05, 0), "%s 넣기" % n, "%s 넣기" % n, "", 0.22, 2.0)
		b.visible = true
		sfx.play("put_cup", -10.0, b.global_position)
	await do_("shut", Vector3(5.98, 8.85, -1.06), "냉장고 닫기", "냉장고 닫기", "", 0.3, 2.2)
	await fridge(false, 0.5)
	await do_("note", NOTE_AT, "쪽지 붙이기", "쪽지를 냉장고에 붙이기", "", 0.16, 1.8)
	note_on(0)
	sfx.play("paper", -10.0, NOTE_AT)
	op.queue_free()
	made.erase(op)
