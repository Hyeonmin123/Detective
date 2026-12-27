# 넷째 밤, 반찬. 발소리가 없다 → 문에 비친 내 뒤에 누가 서 있다 → 엄마 반찬을 먹는 소리 → 처음으로 고른다 [초안]
extends Night

const STEPS := ["n4", "n4_ledger"]

func n4(_first: bool) -> void:
	hud.black = 1.0
	if skip == 0:
		await card("line", "넷째 밤", 2.4)
	await wake(4)
	await to_stand()
	await wait(2.0)
	beat = "door"
	await three()
	if skip < 2:
		await _visit4()
	_eaten()
	back_to = 2                                    # 여기서 붙잡히면 그것이 방에서 나오는 데부터 다시 한다
	g.seat["lim"] = NARROW
	await leave_mine(func(): await lure("엄마", ["n4_mo1", "n4_mo2", "n4_mo3"]))
	await wait(1.6)
	await four_([[isul, "401", 2.35, 0.0]])
	slide(g.dread, 0.0, 1.0, func(k): _dread(k))

# 문에 비친 그것이 내 얼굴을 재고, 방에 들어가 엄마 반찬을 먹는다
func _visit4() -> void:
	# 오늘은 아무 소리도 올라오지 않는다
	await wait(7.0)
	say("n4_me1")
	slide(LOOK, 0.42, 8.0, func(k): g.seat["lim"] = k)
	cue = {"look": Vector3(5.80, 9.50, 0.0)}
	await wait(6.0)
	# 문에 내가 비친다. 그 뒤에 그것이 서 있다
	var mine_: Person = await ghost("clerk#2", g.place.sole(STAND), 0.0)
	Mirror.mark(mine_)
	var its: Person = await ghost("lord#2", g.place.sole(Vector3(5.72, 8.1, 1.62)), 0.0)
	its.scale = Vector3.ONE * 1.12
	shine()
	mirror.strength(0.0)
	its.visible = false
	slide(0.0, 1.0, 7.0, func(k): _shine(k))
	await wait(8.0)
	its.visible = true
	sfx.cut_air(true, 1.5)
	at_back = true
	say("n4_me2")
	slide(0.0, 0.5, 9.0, func(k): _dread(k))
	# 내가 숨을 쉬면 그것도 숨을 쉰다
	for i in 4:
		sfx.play("breath0", -8.0)
		_breathe(its, 1.0)
		await wait(1.9)
		sfx.play("breath1", -8.0)
		if i > 0:
			sfx.play("breath1", -19.0, Vector3(5.7, 10.4, 1.5), "Hall", 0.72)
		await wait(2.6 + 0.5 * i)
	await until(func(): return not turning)
	await _hold_face(its)
	await settled()
	slide(1.0, 0.0, 2.5, func(k): _shine(k))
	sfx.cut_air(false, 4.0)
	slide(0.5, 0.15, 4.0, func(k): _dread(k))
	await wait(2.0)
	g.send_off(its)
	cue = {}
	lord.db = -11.0
	lord.at = Vector3(5.7, 8.1, 1.6)
	await go_into_mine()
	g.send_off(mine_)
	under(true)
	sfx.play("switch", -4.0, Vector3(4.9, 9.4, -0.3), "Wall")
	beat = "listen"
	lord.bus = "Wall"
	lord.db = 0.0
	lord.at = Vector3(5.9, 8.22, -0.7)
	await lord.steps([Vector3(5.8, 8.22, -1.5)], 0.9)
	await wait(1.0)
	await _eat()
	if not lost("plant"):                          # 화분에 물도 준다
		sfx.play("pour", -2.0, PUTS[spot_of("plant")][0], "Wall")
		hear("화분에 물을 주는 소리", 2.4)
		await wait(2.8)
	await rummage(spot_of("photo"))
	beat = "door"
	sfx.play("switch", -4.0, Vector3(4.9, 9.4, -0.3), "Wall")
	under(false)
	await wait(1.2)

# 비친 그것이 바짝 다가와 두 손을 내 얼굴 양옆으로 내민다. 진짜 손도 눈 옆으로 들어온다. 닿지는 않고 얼굴 크기를 잰다
func _hold_face(its: Person) -> void:
	var from := its.at
	var to: Vector3 = g.place.sole(STAND) + Vector3(0, 0, 0.36)
	sfx.play("coats", -13.0, Vector3(5.5, 9.4, 1.2), "Hall")
	slide(0.0, 0.3, 3.0, func(k): its.stoop = k)
	await slide(0.0, 1.0, 3.0, func(k): its.at = from.lerp(to, k))
	await until(func(): return not turning)
	slide(0.3, 1.0, 2.6, func(k): cup(its, k))
	await hands_on(true, 2.6)
	hear("바로 귀 옆에서 옷자락이 스치는 소리", 2.4)
	sfx.play("cloth", -13.0, Vector3(5.3, 9.6, 0.7), "Hall")
	await wait(3.4)
	say("n4_me10")
	await wait(3.6)
	slide(1.0, 0.0, 1.4, func(k): cup(its, k))
	await hands_on(false, 1.6)

func _shine(k: float) -> void:
	if is_instance_valid(mirror):
		mirror.strength(k)

func _dread(k: float) -> void:
	g.dread = k
	g._apply_mood()

func _breathe(p: Person, k: float) -> void:
	var s := p.scale.y
	await slide(0.0, PI, 3.8, func(a):
		if is_instance_valid(p):
			p.scale.y = s * (1.0 + 0.016 * k * sin(a)))

# 냉장고를 열고 반찬통을 하나씩 비운다. 천천히, 아껴서
const FR := Vector3(6.3, 9.0, -1.4)
const TB := Vector3(5.98, 9.0, -1.9)
func _eat() -> void:
	sfx.play("fridge_open", 1.0, FR, "Wall")
	hear("냉장고 여는 소리", 2.4)
	await wait(2.6)
	for i in 3:
		sfx.play("lid_open", 2.0, TB, "Wall")
		if i == 0:
			hear("반찬통 뚜껑이 열리는 소리", 2.4)
		await wait(1.9)
	for i in 5:
		sfx.play("spoon", 6.0, TB, "Wall")
		if i == 0:
			hear("숟가락이 그릇에 닿는 소리", 2.6)
		if i == 1:
			say("n4_me3")
		await wait([2.6, 3.2, 2.4, 3.8, 1.2][i])
	# 먹다가 멈추고 한숨을 쉰다. 다시 먹는다
	await wait(1.6)
	sfx.play("breath1", 7.0, TB, "Wall", 0.72)
	hear("한숨 소리", 2.4)
	await wait(4.4)
	for i in 3:
		sfx.play("spoon", 6.0, TB, "Wall")
		await wait([2.8, 3.4, 2.4][i])
	sfx.play("tap_run", -1.0, Vector3(6.6, 9.1, -2.4), "Wall")
	hear("설거지하는 소리", 2.6)
	await wait(4.5)
	for i in 3:
		sfx.play("put_cup", 0.0, Vector3(6.5, 9.1, -2.3), "Wall")
		await wait(0.8)
	sfx.play("fridge_shut", 0.0, FR, "Wall")
	await wait(1.6)

func _eaten() -> void:
	photo(1)
	food(true)
	note_on(2)

func see_note() -> void:
	await read(note_text(2))

func see_photo() -> void:
	await hold_photo(["n4_me8"])

func n4_ledger(first: bool) -> void:
	if first:
		past_rows(4)
		await after_four(4)
		_eaten()
	cue = {}
	shift("plant", ["sink", "table1", "table2", "drawer1", "drawer2"])
	left_open(spot_of("photo"))
	await take_book()
	await go_inside()
	var pick := [["엄마 적기", "엄마", "mom"], ["색깔 적기", "색깔", "color"]]
	var it := same_items(["photo"])
	it.append({"id": "photo", "at": put_at("photo")[0], "spot": spot_of("photo"), "label": "가족사진 보기", "say": ["@see_photo", "n4_me5"], "opts": pick})
	it.append({"id": "note", "at": NOTE_AT, "label": "쪽지 보기", "say": ["@see_note"]})
	it.append({"id": "ban", "at": STACK + Vector3(0, 0.12, 0), "label": "반찬통 보기", "say": ["n4_me4", "n4_me5"], "opts": pick})
	plan = ["it:note", "it:ban", "it:photo"]
	after = []
	var v := await look_for("없어진 것 하나를 찾아 장부에 적기", it)
	if v == "mom":
		await said("n4_me9", 0.3)
		await said("n4_me6", 0.6)
	elif v == "color":
		await _color()
	await finish_night(v, v if v != "none" else "")

# 색깔을 냈다. 엄마가 돌아오고, 화면에서 색이 빠진다
func _color() -> void:
	g.save["color"] = true
	await wait(0.5)
	sfx.play("stamp", -14.0, KNOB, "Wall")
	await slide(0.0, 1.0, 4.0, func(k):
		g.gray_k = k
		g._apply_mood())
	g.gray = true
	g._apply_mood()
	photo(2)
	food(false)
	note_on(1)
	await wait(1.0)
	await do_("win", Vector3(5.10, 9.75, -7.0), "창밖 보기", "창밖 보기", "", 0.4, 2.4)
	await said("n4_me7", 0.8)
