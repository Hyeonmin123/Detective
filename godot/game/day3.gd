# 셋째 날. 편의점 점원이 저번 주에도 봤다고 한다 → 방망이를 든 태오 → 문틈으로 내다보는 이설 [초안]
extends Night

const STEPS := ["d3", "d3_home"]
const COUNTER := Vector3(-5.99, 0.97, 10.04)

func d3(_first: bool) -> void:
	hud.black = 1.0
	await card("line", "셋째 날", 2.6)
	await g.enter("alley_day")
	g.pocket = true
	g.feet = g.place.ground(Vector3(0.3, 1.0, 1.5))
	g.eye_y = g.feet.y
	g.yaw = PI
	g.pitch = -0.04
	sfx.bed({"city": -2.0, "wind": -12.0}, 1.2)
	var clerk: Person = await g.bring("clerk", Vector3(-5.95, 0.05, 9.35), PI)
	clerk.solid = false
	clerk.eyes_on = func(): return me() if me().distance_to(clerk.position) < 5.0 else clerk.position + Vector3(-0.1, 0.9, 1.0)
	var d: Door = g.door("store", ["DOOR_STORE"], Vector3(-2.97, 0.0, 11.79), Vector3(0, 0, -0.94), -1.45)
	d.snd_open = "store_bell"
	d.snd_shut = "glass_shut"
	d.db = -8.0
	d.sec = 0.7
	g.place.gate("counter", true, Vector3(-7.9, 0, 10.55), Vector3(-6.9, 0, 10.55))
	g.free = true
	await fade(0.0, 1.0)
	g.spot("store", func(): return d.mid() + Vector3(0, 1.1, 0), "문 열기", 1.7, 0.3, 24.0)
	_door_loop(d, "store")
	await enter_by("store", Vector3(-4.0, 1.2, 11.4), "store", "편의점에서 즉석밥 사기", "d3_me1")
	sfx.bed({"city": -16.0, "indoor": 0.0}, 1.0)
	await do_("rice", Vector3(-4.52, 1.0, 12.35), "즉석밥 집기", "편의점에서 즉석밥 사기", "", 0.24, 1.9)
	sfx.play("put_cup", -12.0)
	var rice: Node3D = g.prop("Rice")
	g.add_child(rice)
	made.append(rice)
	g.layers(rice, 1)
	g.take(rice, IN_HAND)
	await do_("counter", Vector3(-6.0, 1.06, 10.42), "계산하기", "계산하기", "", 0.2, 1.7)
	g.drop()
	await glide(rice, Transform3D(Basis(Vector3.UP, 0.3), COUNTER), 0.45)
	sfx.play("put_cup", -10.0, COUNTER)
	await wait(0.4)
	sfx.play("barcode", -2.0, COUNTER)
	await wait(0.4)
	clerk.feel({"smile": 0.3})
	await line("d3_c1", clerk, 0.4)
	await line("d3_n1")
	clerk.feel({"brow_up": 0.5, "wide": 0.15})
	await wait(0.5)
	await line("d3_c2", clerk, 0.6)
	await line("d3_n2")
	clerk.feel({})
	await do_("pick", COUNTER + Vector3(0, 0.08, 0), "즉석밥 챙기기", "즉석밥 챙기기", "", 0.16, 1.8)
	sfx.play("put_cup", -14.0)
	await glide(rice, g.cam.global_transform * Transform3D(Basis(), Vector3(0.05, -0.55, -0.35)), 0.4)
	rice.visible = false
	g.spot("entry", Vector3(0.45, 3.22, -15.0), "들어가기", 2.0, 0.4, 60.0)
	task("무상빌라로 돌아가기", ["entry"])
	await until(func(): return g.zone_at(g.feet) != "store")
	sfx.bed({"city": -2.0, "wind": -12.0}, 1.0)
	await press("entry")
	done()
	g.free = false
	sfx.play("glass_open", -5.0, Vector3(0, 3.2, -15.0))
	await fade(1.0, 0.9)
	await minded()
	clear_made()

static var IN_HAND := Transform3D(Basis.from_euler(Vector3(0.35, 0.3, -0.08)), Vector3(0.18, -0.27, -0.46))

# ================= 방망이를 든 태오 =================
func d3_home(_first: bool) -> void:
	await house(3, 18, 10, 0.5)
	past_rows(3)
	g.feet = g.place.ground(Vector3(0.7, 5.4, 4.1))
	g.eye_y = g.feet.y
	g.yaw = PI / 2
	g.pitch = 0.08
	g._mood(true)
	sfx.bed({"indoor": -3.0, "wind": -16.0}, 1.0)
	taeo = await g.bring("taeo", g.place.sole(Vector3(7.7, 8.1, 0.95)), PI / 2)
	taeo.eyes_on = me
	taeo.follow = false
	var bat := bat_in_hand()
	isul = await g.bring("isul", Vector3(2.47, 8.12, -0.02), -PI * 0.72)
	isul.visible = false
	isul.solid = false
	var d1 := unit_door("401", 2.35, 8.1)
	d1.open_a = -0.80
	g.free = true
	await fade(0.0, 1.0)
	room_door()
	g.spots["402"]["lock"] = true
	await reach_to("t_", Vector3(6.6, 9.2, 0.95), func(): return near(taeo.at, 2.9), "방으로 올라가기")
	taeo.follow = true
	taeo.feel({"smile": 0.45, "brow_up": 0.2})
	g.lit(taeo, 0.5)
	await line("d3_t1", taeo, 0.4)
	var i: int = await choose(["그냥 나와 있는 게 낫지 않아요?", "저도 같이 있을까요?"])
	await line("d3_n3a" if i == 0 else "d3_n3b")
	if i == 1:
		taeo.feel({"smile": 0.3, "brow_sad": 0.3})
		await line("d3_t2b", taeo, 0.4)
	taeo.feel({"smile": 0.35, "brow_angry": 0.25})
	await line("d3_t2", taeo, 0.6)
	# 401호 문이 조금 열린다
	isul.visible = true
	isul.eyes_on = func(): return taeo.eye_pos() if hud.line_c.get("who", "") != "" else me()
	isul.feel({"mouth_down": 0.3, "brow_sad": 0.4})
	d1.open()
	hear("401호 문이 열리는 소리", 2.2)
	cue = {"look": func(): return isul.eye_pos()}
	await wait(1.1)
	taeo.eyes_on = func(): return isul.eye_pos()
	taeo.feel({"brow_up": 0.3})
	g.lit(isul, 0.55)
	await line("d3_i1", isul, 0.5)
	await line("d3_t3", taeo, 0.9)
	isul.feel({"brow_up": 0.45, "wide": 0.15})
	sfx.cut_air(true, 0.05)
	await wait(0.7)
	await line("d3_i2", isul, 0.6)
	g.spots["402"]["lock"] = false          # 말이 끝나면 바로 들어갈 수 있다
	d1.shut()
	await until(func(): return d1.k == 0.0)
	cue = {}
	g.lit(null)
	g.send_off(isul)
	sfx.cut_air(false, 5.0)
	taeo.feel({"mouth_down": 0.25, "brow_up": 0.25})
	taeo.eyes_on = me
	say("d3_me2")
	await wait(0.8)
	taeo.follow = false
	taeo.eyes_on = null
	_taeo_in(bat)
	await go_home_("402호로 들어가기")
	_light_loop()
	fridge_near()
	await lie_down()
	await minded()

# 자기 방으로 들어간다
func _taeo_in(bat: Node3D) -> void:
	var w := taeo
	await go_in(w, "403", 9.25 - 0.44, 9.25, 0.6)
	if is_instance_valid(bat):
		made.erase(bat)
		bat.queue_free()

# 방망이를 오른손에 늘어뜨려 쥔다
static var BAT_GRIP := _bat_grip()
static func _bat_grip() -> Transform3D:
	var x := Vector3(-0.62, -0.10, 0.78).normalized()          # 손끝 쪽에서 앞으로 기운 쪽이 방망이 끝
	var z := x.cross(Vector3.UP).normalized()
	var y := z.cross(x).normalized()
	var b := Basis(x, y, z)
	return Transform3D(b, Vector3(-0.085, -0.030, 0.0) - b * Vector3(-0.31, 0.033, 0.0))

func bat_in_hand() -> Node3D:
	var b := add("Bat", Transform3D(), 1 | 8)
	b.name = "BatHeld"
	taeo.hold(b, "R", BAT_GRIP)
	taeo.reach("R", 0.55, Vector3(-0.24, 0.88, 0.10))
	taeo.arm["R"][0] = 0.55
	return b
