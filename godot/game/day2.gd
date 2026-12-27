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
	await see_ledger(["d2_me1", "d2_me13"])
	await leave_villa("밖에 나가 일자리 찾기", "d2_me2")

# ================= 골목 =================
func d2_town(_first: bool) -> void:
	await out_front()
	var jn := add("JobNote", Transform3D(Basis(), JOB + Vector3(0, 0, -0.03)), 1)
	jn.name = "JobNote_"
	taeo = await g.bring("taeo", g.place.sole(Vector3(5.05, 0.13, 4.6)), PI / 2)
	taeo.eyes_on = Vector3(6.6, 1.0, 4.7)
	taeo.follow = false
	taeo.feel({"mouth_down": 0.3})
	g.free = true
	await fade(0.0, 1.0)
	await enter_by("laundry", Vector3(4.3, 1.2, 4.1), "laundry", "골목 빨래방에 일자리 있는지 보기")
	taeo.follow = true
	taeo.eyes_on = me
	taeo.feel({"smile": 0.6, "eye_joy": 0.2})
	await wait(0.4)
	await line("d2_t1", taeo)
	await line("d2_n1")
	taeo.feel({"brow_sad": 0.35, "mouth_down": 0.3})
	await line("d2_t5", taeo)
	await line("d2_n7")
	await line("d2_t6", taeo)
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
	await entry("무상빌라로 돌아가기")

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
	await line("d2_i2", isul, 0.4)
	await line("d2_n5")
	isul.feel({"brow_sad": 0.35, "mouth_down": 0.2})
	await line("d2_i3", isul, 0.9)
	isul.feel({})
	isul.follow = false
	isul.eyes_on = Vector3(2.2, 1.35, 6.6)
	await do_("parcel", SHELF + Vector3(0, 0.12, -0.1), "소포 들기", "택배함에 온 소포 보기", "", 0.24, 1.8)
	say("d2_me4")
	await heave(box, 0.0)
	g.lit(null)
	room_door()
	_light_loop()
	_wall205(box)
	await go_home_("402호로 올라가기")
	g.unspot("w205")
	g.send_off(isul)
	g.layers(box, 4)
	await unpack_food(box)
	g.save["food"] = true
	await lie_down("d2_me10")
	await minded()

# 2층을 지날 때, 205호 문이 있던 벽 안에서 누가 두드린다. 다가가서 귀를 대 볼 수 있다 (안 가도 된다)
const W205 := Vector3(5.80, 4.15, 6.62)
func _wall205(box: Node3D) -> void:
	await until(func(): return g.feet.y > 1.9 and g.feet.y < 3.4 and g.zone_at(g.feet) == "villa")
	if g.zone_at(g.feet) != "villa":
		return
	g.spot("w205", W205, "벽에 귀 대 보기", 1.75, 0.35, 9.0)
	var told := false
	var n := 0
	while g.spots.has("w205"):
		if g.feet.y > 4.6:                       # 그냥 올라가면 두드리는 소리도 그친다
			g.unspot("w205")
			return
		if not did.has("w205") and lines_on == 0 and fmod(hud.clock, 4.2) < g.dt:
			_bang(2 + n % 2, 0.42, -9.0)
			n += 1
			if n == 1:
				hear("벽을 두드리는 소리", 2.4)
				if not told:
					told = true
					g.save["knock205"] = true          # 밤에 내려다볼 때 떠올린다
					say("d2_me11")
		if did.has("w205"):
			g.unspot("w205")
			await _ear(box)
			return
		await tick()

func _bang(n: int, gap: float, db: float, p := 0.72) -> void:
	for i in n:
		sfx.play("put_hard", db + randf_range(-1.5, 1.0), W205 + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.2), 0.1), "Wall", p * randf_range(0.95, 1.05))
		await wait(gap)

# 귀를 댄다. 205호가 안에서 말을 걸다가, 저 말고 누가 또 있다고 하고는 소리가 끊긴다
func _ear(box: Node3D) -> void:
	g.free = false
	var from := me()
	var down := Transform3D(Basis(Vector3.UP, 0.4), Vector3(g.feet.x - 0.62, g.feet.y, g.feet.z + 0.02))
	if g.box != null:                            # 소포를 옆에 내려놓는다
		g.box = null
		g.arms.release(box)
		await glide(box, down, 0.55)
		sfx.play("put_hard", -13.0, down.origin, "Hall")
	var to := Vector3(W205.x - 0.22, from.y - 0.04, W205.z - 0.30)
	g.seat = {"at": from}
	g.lead(W205 + Vector3(0.9, -0.06, 0.0), 0.9)          # 벽에 귀를 붙이면 벽이 비스듬히 보인다
	sfx.play("cloth", -16.0)
	await slide(0.0, 1.0, 1.2, func(k): g.seat["at"] = from.lerp(to, k))
	sfx.cut_air(true, 1.0)
	await wait(1.4)
	await _bang(2, 0.5, -6.0)
	await wait(0.7)
	await aside("d2_w1", W205, 0.6)
	await line("d2_n6", null, 0.5)
	await aside("d2_w2", W205, 1.0)
	await wait(0.8)
	sfx.play("keys", -8.0, W205 + Vector3(0.6, -0.4, 1.4), "Wall")
	hear("벽 안에서 나는 열쇠 꾸러미 소리", 2.4)
	await wait(1.8)
	await aside("d2_w3", W205, 0.2)
	# 마구 두드리다가 뚝 끊긴다
	var soft: bool = hud.soft
	for i in 9:
		sfx.play("put_hard", (-6.0 + i * 0.6) if not soft else -14.0, W205 + Vector3(randf_range(-0.35, 0.35), randf_range(-0.3, 0.3), 0.1), "Wall", randf_range(0.66, 0.78))
		g.shake = 0.06 if soft else 0.12 + 0.02 * i
		await wait(0.24 - 0.012 * i)
	sfx.play("coats", -7.0 if not soft else -14.0, W205 + Vector3(0, -0.2, 0.8), "Wall", 0.9)
	await wait(2.6)
	g.lead(W205, 0.8)
	await slide(0.0, 1.0, 1.0, func(k): g.seat["at"] = to.lerp(from, k))
	g.unlead()
	g.seat = null
	sfx.cut_air(false, 4.0)
	say("d2_me12")
	await wait(0.8)
	await heave(box, 0.6)
	g.free = true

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
	# 아빠 제사 이야기에 가족사진을 다시 본다. 오늘 밤 이 사진에서 아빠가 없어진다
	await said("d2_me6", 0.2)
	await at_item("photo", "가족사진 보기", "가족사진 보기")
	await hold_photo(["d2_me7", "d2_me8", "d2_me9"], false)
	await move_item("photo", "가족사진 숨길 곳 고르기")
