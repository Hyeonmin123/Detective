# 여섯째 날. 문 씨가 의자를 들고 올라온다 → 이름표를 돌려준다 → 집주인이 어디 사는지 듣는다 → 방 안에서 세 시를 기다린다 [초안]
extends Night

const STEPS := ["d6"]
const CHAIR := Vector3(6.86, 8.1, 0.36)
var moon_: Person

func d6(_first: bool) -> void:
	hud.black = 1.0
	await card("line", "여섯째 날", 2.6)
	await house(6, 16, 20, 0.8, [])
	past_rows(6)
	ledger_book = add("Ledger", LEDGER_ON, 1)
	door402.leaves.append([ledger_book, LEDGER_ON])
	g.place.find("MY_SHOES").visible = true
	in_bed()
	sfx.bed({"indoor": -8.0, "wind": -15.0}, 1.5)
	add("Chair", Transform3D(Basis(Vector3.UP, 0.0), CHAIR), 1)
	moon_ = await g.bring("moon", g.place.sole(Vector3(5.95, 8.1, 1.10)), 0.0)
	moon_.eyes_on = Vector3(5.8, 9.5, 0.0)
	moon_.solid = true
	g.free = true
	await fade(0.0, 1.6)
	await wait(2.2)
	line("d6_m0", Vector3(5.8, 9.5, 0.3))
	room_door()
	cue = {"look": func(): return moon_.eye_pos()}
	task("문 열어 보기", ["402"])
	await until(func(): return door402.want > 0.0)
	moon_.eyes_on = me
	moon_.follow = true
	moon_.go(g.place.ground(Vector3(6.45, 8.1, 1.22)), 0.8)
	done()
	await reach_to("moon", Vector3(5.95, 9.3, 0.95), func(): return g.zone_at(g.feet) == "villa" or near(moon_.at, 1.5), "밖으로 나가 문 씨 만나기")
	g.lit(moon_, 0.4)
	# 지하에서 가져온 이름표를 돌려준다
	await do_("give", func(): return moon_.at + Vector3(0, 1.10, 0), "이름표 건네기", "지하에서 가져온 이름표 돌려주기", "", 0.35, 1.9)
	aside("d6_n1")
	var t := add("NameTag", Transform3D(), 1 | 8)
	g.save["moontag"] = true
	moon_.reach("R", 1.0, Vector3(-0.06, 1.27, 0.33))
	moon_.hold(t, "R", Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(-0.09, 0.02, 0.01)))
	sfx.play("paper", -12.0)
	await wait(0.8)
	moon_.eyes_on = func(): return moon_.hand_pos("R")
	moon_.follow = false
	# 이름을 오래 읽는다
	await wait(4.4)
	moon_.feel({"smile": 0.25, "brow_sad": 0.35})
	await line("d6_m1", moon_, 1.6)
	moon_.eyes_on = me
	moon_.feel({"brow_sad": 0.5})
	await line("d6_m2", moon_, 1.0)
	moon_.feel({})
	await line("d6_n2", null, 0.7)
	await line("d6_m3", moon_, 0.5)
	await line("d6_n3", null, 0.8)
	await line("d6_m4", moon_, 2.2)
	moon_.reach("R", 0.0)
	moon_.follow = true
	moon_.feel({"smile": 0.2})
	await line("d6_m5", moon_, 0.7)
	await line("d6_m6", moon_, 0.7)
	moon_.feel({})
	await line("d6_m7", moon_, 0.6)
	g.lit(null)
	cue = {}
	moon_.eyes_on = null
	_moon_sits()
	await go_home_("방으로 들어가기")
	_light_loop()
	if not room_on:
		task("불 켜기", ["light"])
		await until(func(): return room_on)
		done()
	await do_("sit", Vector3(4.40, 8.85, -5.20), "침대 끝에 앉기", "침대 끝에 앉아 밤을 기다리기", "", 0.3, 1.9)
	g.free = false
	g.unspot("402")
	sfx.play("bed", -10.0, Vector3(4.2, 8.7, -5.3))
	await fade(1.0, 1.1)
	await minded()
	clear_made()

func _moon_sits() -> void:
	await moon_.go(g.place.ground(Vector3(6.86, 8.1, 0.92)), 0.7, PI)
	await wait(0.7)
	var from := moon_.at
	sit_on(moon_, from, PI, -0.40, false)
	await slide(0.0, 1.0, 0.9, func(k): moon_.at = from.lerp(Vector3(CHAIR.x, from.y, CHAIR.z), k))
