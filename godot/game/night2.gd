# 둘째 밤, 사진. 찍찍거리는 운동화가 섞여 있다 → 방 안에서 누가 문구멍에 눈을 댄다 → 사진에서 아빠가 없다 [초안]
extends Night

const STEPS := ["n2", "n2_ledger"]

func n2(_first: bool) -> void:
	hud.black = 1.0
	if skip == 0:
		await card("line", "둘째 밤", 2.4)
	await wake(2)
	taeo.feel({"mouth_down": 0.2, "brow_sad": 0.2})
	_missing()
	await to_stand()
	await wait(0.6)
	if skip == 0:
		beat = "isul"
		await line("n2_i1", isul, 0.3)
		beat = "door"
		await wait(2.6)
	await three()
	if skip < 2:
		await _visit2()
	# 사진에서 가져간 사람의 목소리가 등 뒤에서 나를 부른다. 여기서 붙잡히면 그것이 방에서 나오는 데부터 다시 한다
	back_to = 2
	g.seat["lim"] = NARROW
	await leave_mine(func(): await lure("아빠", ["n2_d1", "n2_d2", "n2_d3"], "n2_me11"))
	await wait(1.6)
	things(3)
	await four_([[isul, "401", 2.35, 0.0], [taeo, "403", 9.25, 0.7]])

# 계단을 올라와 내 방에 들어가고, 안에서 문구멍에 눈을 댄다
func _visit2() -> void:
	await up_stairs()
	await lord.steps([Vector3(2.4, 8.1, HALL)], 0.84)
	say("n2_me1")
	await lord.steps([Vector3(5.3, 8.1, HALL)], 0.84)
	at_back = true
	sfx.play("coats", -15.0, Vector3(5.3, 9.0, HALL), "Hall")
	await wait(2.2)
	await go_into_mine()
	# 불이 켜지고 문구멍이 노랗게 빛난다. 오늘은 아무 소리도 나지 않는다
	under(true)
	sfx.play("switch", -4.0, Vector3(4.9, 9.4, -0.3), "Wall")
	beat = ""
	cue = {"look": PEEP}
	await wait(1.0)
	shadow(5.95, 5.70, 1.6)
	lord.bus = "Wall"
	lord.db = 0.0
	lord.at = Vector3(5.9, 8.22, -0.7)
	# 오늘은 물도 마시지 않는다. 내가 사진을 숨긴 데로 바로 간다
	await rummage(spot_of("photo"))
	say("hide_me1")
	await wait(8.5)
	# 그 빛이 꺼진다. 안에서 누가 문구멍에 눈을 댔다. 문 밑은 아직 환하다
	feet_in(true)
	sfx.cut_air(true, 0.35)
	await slide(1.0, 0.0, 0.35, func(k): glow("GLOW_PEEP_402", k))
	g.note("문구멍이 꺼짐")
	slide(0.0, 0.42, 9.0, func(k): _dread(k))
	await wait(3.4)
	say("n2_me2")
	await wait(9.0)
	# 눈을 깜빡인다
	await slide(0.0, 0.9, 0.10, func(k): glow("GLOW_PEEP_402", k))
	await slide(0.9, 0.0, 0.10, func(k): glow("GLOW_PEEP_402", k))
	await wait(8.0)
	feet_in(false)
	sfx.cut_air(false, 4.0)
	sfx.play("switch", -4.0, Vector3(4.9, 9.4, -0.3), "Wall")
	under(false)
	slide(0.42, 0.0, 3.0, func(k): _dread(k))
	await wait(1.4)

# 난간에서 내려다보면 어제 서 있던 사람과 그 문이 없다
func _missing() -> void:
	var on := 0.0
	while beat == "hall":
		on = on + g.dt if g.feet.z > 1.15 and in_view(Vector3(5.8, 3.7, 6.3), 0.30) else 0.0
		if on > 0.7:
			say("n2_me12" if paid("knock205") else "n2_me6")
			return
		await tick()

const PEEP := Vector3(5.80, 9.60, 0.02)

func _dread(k: float) -> void:
	g.dread = k
	g._apply_mood()

# 문 안쪽에 바짝 붙어 선 두 발의 그림자
func feet_in(on: bool) -> void:
	for i in 2:
		shade[i].visible = on
		shade[i].position.x = 5.80 + (0.10 if i else -0.10)

func see_note() -> void:
	await read(note_text(1))
	await said("n2_me8", 0.2)

func see_photo() -> void:
	await hold_photo(["n2_me4", "n2_me9", "n2_me10"])

func n2_ledger(first: bool) -> void:
	if first:
		past_rows(2)
		await after_four(2)
		things(3)
	shift("clock", ["table1", "table2", "drawer1", "drawer2"])
	left_open(spot_of("photo"))
	await take_book()
	await go_inside()
	var it := same_items(["photo"])
	it.append({"id": "photo", "at": put_at("photo")[0], "spot": spot_of("photo"), "label": "가족사진 보기", "say": ["@see_photo"], "opts": [["사진의 빈자리 적기", "아빠", "dad"]]})
	it.append({"id": "note", "at": NOTE_AT, "label": "쪽지 보기", "say": ["@see_note"]})
	plan = ["it:plant", "it:plant", "it:note", "it:photo"]
	after = ["n2_me5", "n2_me7"]
	var v := await look_for("없어진 것 하나를 찾아 장부에 적기", it, "n2_me3")
	await finish_night(v, "dad")
