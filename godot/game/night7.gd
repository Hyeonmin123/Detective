# 일곱째 밤, 세. 불도 꺼지지 않고 발소리도 없이 내 문이 안에서 열린다 → 다 돌아와 있는 방, 식탁 맞은편의 집주인 → 무엇을 낼지 적는다
#   일곱 밤 → 열 번째(end1), 다른 사람의 이름 → 관리인(end2), 안 적는다 → 빈방(end3), 직접 쓰기 '세 시' → 방 빼(e4 …) [초안]
extends Night

const STEPS := ["n7", "n7_table", "e4", "e4_roof", "e4_down", "e4_out"]
const FLOOR := 8.22
const MY_SEAT := Vector3(6.05, 9.36, -4.38)    # 식탁 앞에 앉은 내 눈
const LORD_AT := Vector3(6.07, 8.22, -6.24)
const CUP_ME := Vector3(5.80, 8.942, -5.03)
const CUP_LORD := Vector3(6.34, 8.942, -5.66)
const BOOK0 := Vector3(6.06, 8.943, -5.52)
const BOOK1 := Vector3(6.05, 8.943, -5.10)
const PILE := Vector3(6.06, 8.946, -5.46)      # 떼어 낸 얼굴을 쌓는 데
const BIG := 1.06
const LIFT := -0.40
const THREE := ["세시", "3시", "새벽세시", "새벽3시", "03시", "세시부터네시", "3시부터4시", "세시를", "새벽세시부터네시"]
var it_: Person                                # 집주인
var cup_l: Node3D
var cup_m: Node3D
var bk: Node3D
var pen: Node3D
var clock_at := Vector3.ZERO

func n7(_first: bool) -> void:
	hud.black = 1.0
	await card("line", "일곱째 밤", 2.4)
	g._want(["taeo", "isul", "bae", "moon", "han"].map(func(p): return "res://se/people/%s.glb" % p))
	await wake(7, _others7, ["403"])
	await to_stand()
	await _restore()
	under(false)
	beat = "stand"
	cue = {"look": DOOR}
	task("문 앞에 서서 문 보기")
	await wait(3.0)
	if isul and isul in g.cast:
		g.lit(isul, 0.35)
		await line("n7_i1", isul, 0.4)
		g.lit(null)
	await wait(4.4)
	g.clocks(CLOCKS, 3, 0)
	await said("n7_me1", 1.8)
	# 발소리도 없다. 문 밑이 환해진다
	sfx.bed({"wind": -24.0}, 1.6)
	await wait(2.4)
	sfx.play("switch", -9.0, SWITCH, "Wall")
	under(true)
	set_room(true)
	await wait(3.0)
	beat = "open"
	door402.sec = 6.0
	door402.db = -6.0
	door402.open()
	cue = {"look": Vector3(5.95, 9.35, -3.2)}
	await until(func(): return door402.k > 0.96)
	under(false)
	await wait(1.0)
	cue = {}
	beat = ""
	g.seat = null
	g.spot("in", Vector3(5.5, 9.2, -3.3), "", 0.0, 0.1, 9.0)
	task("방으로 들어가기", ["in"])
	await until(func(): return g.zone_at(g.feet) == "room402" and g.feet.z < -1.5)
	g.unspot("in")
	done()
	g.place.find("MY_SHOES").visible = true
	door402.sec = 3.2
	door402.shut()
	sfx.bed({"indoor": -15.0}, 1.5)
	await said("n7_me2", 0.3)

# 문 씨가 앉던 의자. 이설이 남아 있으면 이설이 가까이 와 선다
func _others7() -> void:
	add("Chair", Transform3D(Basis(Vector3.UP, 0.0), Vector3(6.86, 8.1, 0.36)), 1)
	if isul and isul in g.cast:
		isul.put(g.place.sole(Vector3(4.42, 8.1, 0.74)), 0.0)
		isul.eyes_on = Vector3(4.60, 9.45, 0.0)

# 방에 모든 것이 돌아와 있다. 집주인이 식탁에 앉아 있다
func _restore() -> void:
	whole = true
	g.gray = false
	clear_table()
	photo(3)
	food(false)
	note_on(0)
	for n in ["IT_CUP1", "IT_CUP2"]:
		g.place.find(n).visible = false
	cup_m = add("CupWater", Transform3D(Basis(Vector3.UP, 0.5), CUP_ME), 4 | LIT)
	cup_l = add("CupWater", Transform3D(Basis(Vector3.UP, 2.6), CUP_LORD), 4 | LIT)
	bk = add("LedgerOpen", Transform3D(Basis(Vector3.UP, PI), BOOK0), 4)
	pen = add("Pen", Transform3D(Basis(Vector3.UP, 0.4), BOOK0 + Vector3(-0.27, 0.004, 0.02)), 4)
	add("NameTag", Transform3D(Basis(Vector3.UP, 0.3), Vector3(6.37, 8.943, -5.05)), 4)
	for n in made:
		if String(n.name).begins_with("BeerLeft"):
			(n as Node3D).global_transform = Transform3D(Basis(Vector3.UP, 0.7), Vector3(6.46, 8.942, -5.28))
	g._want(["res://se/people/lord.glb"])
	if lord == null:
		lord = Lord.new(self)
	lord.day = 7
	await _lord_in()
	_flutter()

func _lord_in() -> void:
	await lord.seen(LORD_AT, PI, LIT)
	it_ = lord.body
	it_.scale = Vector3.ONE * BIG
	sit_on(it_, LORD_AT, PI, LIFT)
	it_.sit_k = 1.0
	it_.eyes_on = func(): return me() if g.zone_at(g.feet) == "room402" else BOOK0
	it_.reach("L", 1.0, Vector3(0.20, 0.80, 0.40))
	it_.reach("R", 1.0, Vector3(-0.20, 0.80, 0.40))
	lord.paper_k = 0.8

func _flutter() -> void:
	while it_ and it_ in g.cast and g.place and g.place.key == "villa":
		lord.papers(await tick())

# 탁자와 의자에 놓았던 물건은 다른 데로 옮겨 둔다
func clear_table() -> void:
	all_back = true
	var put := {}
	var bad := ["table1", "table2", "chair"]
	for k in PUT0:
		put[k] = spot_of(k)
	put["cups"] = "table1"
	for it in ITEMS:
		var id: String = it[0]
		if id == "cups":
			continue
		var others := put.keys().filter(func(k): return k != id).map(func(k): return put[k])
		if put[id] in bad or put[id] in others or (id in ["photo", "clock"] and behind_door(put[id]) != ""):          # 사진과 시계는 보이는 데 있다
			for s in [PUT0[id]] + (it[3] as Array):
				if not s in bad and not s in others and behind_door(s) == "":
					put[id] = s
					break
	for it in ITEMS:
		var ns := nodes_of(it)
		for i in ns.size():
			(ns[i] as Node3D).visible = true
			(ns[i] as Node3D).global_transform = rest_at(it, i, put[it[0]])
	clock_at = PUTS[put["clock"]][0] + Vector3(0, 0.07, 0)
	photo_at = PUTS[put["photo"]][0] + Vector3(0, 0.09, 0)
var photo_at := Vector3.ZERO

# ================= 식탁 =================
func n7_table(first: bool) -> void:
	if first:
		await house(7, 3, 5, 0.0, ["403"])
		past_rows(7)
		add("Chair", Transform3D(Basis(Vector3.UP, 0.0), Vector3(6.86, 8.1, 0.36)), 1)
		g._want(["taeo", "isul", "bae", "moon", "han"].map(func(p): return "res://se/people/%s.glb" % p))
		if not paid("isul"):
			isul = await g.bring("isul", g.place.sole(Vector3(4.42, 8.1, 0.74)), 0.0)
			isul.follow = false
		await _restore()
		set_room(true)
		g.feet = g.place.ground(Vector3(5.45, FLOOR, -3.0))
		g.eye_y = g.feet.y
		g.yaw = -0.2
		g.pitch = -0.08
		g._mood(true)
		sfx.bed({"indoor": -15.0}, 1.0)
		g.free = true
		await fade(0.0, 1.0)
	sensor_auto = true
	await do_("seat", Vector3(6.05, 8.80, -4.50), "의자에 앉기", "집주인 맞은편에 앉기", "", 0.35, 1.9)
	await _sit_down()
	if skip < 1:
		await _hand_over()
	else:
		bk.global_transform = Transform3D(Basis(), BOOK1)
	var v := "three" if skip >= 2 else ""        # 점검용: 2면 얼굴을 다 뗀 데서부터
	var out := ""
	while v == "":
		await do_("open", func(): return bk.global_position + Vector3(0, 0.02, 0), "장부에 적기", "오늘 낼 것을 장부에 적기", "", 0.3, 1.7)
		v = await _choose()
		if v == "down":
			out = await _pen_down()
			v = "" if out == "again" else "none"
	g.note("[정함] " + v)
	g.free = false
	if v == "seven":
		await _seven()
		g.save["retry"] = "n7_table"
		g.jump = "end1"
	elif v.begins_with("name"):
		await _name()
		g.save["retry"] = "n7_table"
		g.jump = "end2"
	elif v == "none":
		await _none()
		g.save["retry"] = "n7_table"
		g.save["hung"] = 7
		g.jump = "end3"
	else:
		await _three()

func _sit_down() -> void:
	sfx.play("chair", -8.0, Vector3(6.05, 8.6, -4.4))
	var from := me()
	g.seat = {"at": from}
	g.lead(func(): return it_.eye_pos() + Vector3(0, -0.10, 0), 0.9)
	await slide(0.0, 1.0, 1.2, func(k): g.seat["at"] = from.lerp(MY_SEAT, k) + Vector3(0, 0.05 * sin(k * PI), 0))
	g.feet = g.place.ground(Vector3(5.45, FLOOR, -4.4))
	g.eye_y = g.feet.y
	g.seat = {"at": MY_SEAT, "yaw": 0.0, "lim": 1.9, "lo": -1.1, "hi": 0.7, "hold": true}
	await wait(0.8)
	g.unlead()
	g.free = true

# 장부를 이쪽으로 돌려놓고 펜을 내민다
func _hand_over() -> void:
	cue = {"look": BOOK1}
	await wait(1.4)
	it_.eyes_on = BOOK0
	it_.reach("L", 1.0, local(BOOK0 + Vector3(0.14, 0.06, 0)))
	it_.reach("R", 1.0, local(BOOK0 + Vector3(-0.14, 0.06, 0)))
	await wait(0.8)
	sfx.play("paper", -6.0, BOOK0)
	await slide(0.0, 1.0, 1.8, func(k):
		bk.global_transform = Transform3D(Basis(Vector3.UP, PI * (1.0 - k)), BOOK0.lerp(BOOK1, k))
		it_.reach("L", 1.0, local(BOOK0.lerp(BOOK1, k * 0.7) + Vector3(0.14, 0.06, 0)))
		it_.reach("R", 1.0, local(BOOK0.lerp(BOOK1, k * 0.7) + Vector3(-0.14, 0.06, 0))))
	it_.reach("L", 1.0, Vector3(0.20, 0.80, 0.40))
	await wait(0.4)
	var p0 := pen.global_transform
	it_.reach("R", 1.0, local(p0.origin + Vector3(0, 0.05, -0.05)))
	await wait(0.6)
	var p1 := Transform3D(Basis(Vector3.UP, -0.35), BOOK1 + Vector3(0.24, 0.004, 0.03))
	await slide(0.0, 1.0, 1.1, func(k):
		pen.global_transform = p0.interpolate_with(p1, k).translated(Vector3(0, 0.05 * sin(k * PI), 0))
		it_.reach("R", 1.0, local(pen.global_position + Vector3(0, 0.06, -0.06))))
	sfx.play("put_hard", -20.0, p1.origin)
	it_.reach("R", 1.0, Vector3(-0.20, 0.80, 0.40))
	it_.eyes_on = me
	cue = {}
	await wait(0.6)

func local(p: Vector3) -> Vector3:
	return it_.sk.global_transform.affine_inverse() * p

# 무엇을 낼지 적는다. 직접 쓰기는 알려 주지 않는다
func _choose() -> String:
	var main := [["일곱 밤 적기", "일곱 밤", "seven"], ["다른 사람 이름 적기", "", "names"]]
	var names := [["강태오 적기", "강태오", "name:강태오"], ["이설 적기", "이설", "name:이설"], ["문정훈 적기", "문정훈", "name:문정훈"]]
	sfx.play("paper", -5.0)
	hud.paper = {"kind": "ledger", "a": 0.0, "rows": rows, "opts": main, "choose": false, "own": true, "lit": g.save.get("lit", false) or Keep.ends_seen() > 0, "quit": "펜 내려놓기"}
	await slide(0.0, 1.0, 0.4, func(k): hud.paper["a"] = k)
	var v := ""
	while v == "":
		hud.paper["choose"] = true
		hud.paper.erase("typing")
		g.note("[장부] " + " / ".join((hud.paper["opts"] as Array).map(func(o): return o[0])))
		var i: Variant = await hud.chose
		hud.paper["choose"] = false
		if i is String:
			v = await _own(i)
		elif i == -1:
			if hud.paper["opts"] == names:
				hud.paper["opts"] = main
				hud.paper["quit"] = "펜 내려놓기"
			else:
				v = "down"
		else:
			var o: Array = hud.paper["opts"][i]
			if o[2] == "names":
				hud.paper["opts"] = names
				hud.paper["quit"] = "다시 고르기"
			else:
				await put_down(o[1], true)
				v = o[2]
	if v == "seven" or v.begins_with("name"):
		await wait(0.6)
		sfx.play("stamp", -4.0)
		rows[-1]["s"] = "영수함."
		rows[-1]["sk"] = 1.0
		g.note("[도장] 영수함.")
		await wait(1.8)
	elif v == "three":
		await wait(1.0)
	sfx.play("paper", -8.0)
	await slide(1.0, 0.0, 0.4, func(k): hud.paper["a"] = k)
	hud.paper = {}
	return v

# 맨 아랫줄에 쓴 글
func _own(t: String) -> String:
	hud.paper["own_t"] = t
	hud.paper["own_k"] = 0.0
	hud.paper["own_sk"] = 0.0
	sfx.play("pen", -5.0)
	await slide(0.0, 1.0, 0.3 + 0.16 * t.length(), func(k): hud.paper["own_k"] = k)
	g.note("[직접 씀] " + t)
	await wait(0.8)
	var s := t.replace(" ", "").replace(".", "").replace(",", "")
	if s in THREE:
		return "three"
	var v := ""
	if s in ["일곱밤", "7일", "일주일", "기억", "일주일기억"]:
		v = "seven"
	for q in [["태오", "강태오"], ["이설", "이설"], ["문정훈", "문정훈"], ["문씨", "문정훈"], ["배상호", "배상호"], ["관리인", "관리인"]]:
		if s.contains(q[0]):
			v = "name:" + q[1]
	if v != "":
		rows.append({"d": "일곱째 날", "t": t, "k": 1.0, "s": "영수함.", "sk": 0.0})
		hud.paper.erase("own_t")
		return v
	sfx.play("stamp", -6.0)
	hud.paper["own_sk"] = 1.0
	g.note("[도장] 모자람.")
	await wait(1.5)
	hud.paper.erase("own_t")
	return ""

# 펜을 내려놓았다. 집주인은 기다린다. 다시 들 수도 있다
func _pen_down() -> String:
	did.erase("open")
	sfx.play("put_hard", -18.0, pen.global_position)
	it_.eyes_on = me
	g.spot("open", func(): return bk.global_position + Vector3(0, 0.02, 0), "펜 다시 들기", 1.7, 0.3, 12.0)
	var t := 0.0
	while t < 14.0:
		t += await tick()
		if did.has("open"):
			did.erase("open")
			return "again"
	g.unspot("open")
	return "out"

# ---------- 고른 다음 ----------
func _nod() -> void:
	for i in 2:
		await slide(0.0, 0.16, 0.45, func(k): it_.stoop = k)
		await slide(0.16, 0.0, 0.55, func(k): it_.stoop = k)

func _seven() -> void:
	it_.eyes_on = me
	await wait(0.8)
	await _nod()
	await wait(0.5)
	g.lead(photo_at, 1.1)
	await wait(2.6)
	g.unlead()
	sfx.bed({}, 3.0)
	await fade(1.0, 2.6)

# 두 번째라서 손이 떨리지 않는다. 어깨를 한 번 두드리고 나간다
func _name() -> void:
	it_.eyes_on = null
	await wait(0.8)
	it_.reach("L", 0.0)
	it_.reach("R", 0.0)
	it_.pose = "idle"
	sfx.play("chair", -12.0, LORD_AT)
	await slide(0.0, 1.0, 1.0, func(k): it_.at = Vector3(lerpf(LORD_AT.x, 5.45, k), LORD_AT.y - 0.04, LORD_AT.z))
	lord.bus = "Room"
	lord.db = -9.0
	await _walk([Vector3(5.28, FLOOR, -5.6), Vector3(5.32, FLOOR, -4.3), Vector3(5.72, FLOOR, -3.92)], 0.6)
	it_.turn_to = -0.5
	await wait(1.1)
	sfx.play("cloth", -4.0, MY_SEAT + Vector3(-0.1, -0.2, 0.2))
	hear("어깨를 두드리는 소리", 2.4)
	g.shake = 0.12
	await slide(0.0, 1.0, 0.16, func(k): g.seat["at"] = MY_SEAT + Vector3(0, -0.018 * k, 0))
	await slide(1.0, 0.0, 0.5, func(k): g.seat["at"] = MY_SEAT + Vector3(0, -0.018 * k, 0))
	await wait(1.4)
	_walk([Vector3(5.62, FLOOR, -1.6)], 0.62)
	await wait(2.2)
	await fade(1.0, 1.6)

func _none() -> void:
	it_.eyes_on = BOOK1
	await wait(0.8)
	it_.reach("L", 1.0, local(BOOK1 + Vector3(0.12, 0.05, -0.05)))
	sfx.play("paper", -8.0, BOOK1)
	hear("장부를 덮는 소리", 2.2)
	bk.visible = false
	add("Ledger", Transform3D(Basis(), BOOK1), 4)
	await wait(1.6)
	it_.reach("L", 1.0, Vector3(0.20, 0.80, 0.40))
	it_.eyes_on = me
	await wait(3.0)
	sfx.bed({}, 2.0)
	await fade(1.0, 1.8)

func _walk(to: Array, sp: float) -> void:
	var w := PackedVector3Array([it_.at])
	for p in to:
		w.append(Vector3(p.x, p.y - Place.SINK, p.z))
	it_.turn_to = null
	it_.speed = sp
	it_.way = w
	await until(func(): return not it_.walking())

# ================= 방 빼 =================
func _three() -> void:
	# 처음으로 오래 읽는다
	g.seat = {"at": MY_SEAT, "yaw": 0.0, "lim": 3.1, "lo": -1.1, "hi": 0.7, "hold": true}
	g.free = true
	g.fov_to = g.FOV + 5.0
	if skip >= 2:
		for i in 9:
			(it_.find_child("LORD_PAPER%d" % i, true, false) as Node3D).visible = false
		lord.paper_k = 0.0
		if skip == 2:
			await _wash()
		await _fall()
		await _hands_back()
		return
	cue = {"look": func(): return it_.eye_pos() + Vector3(0, -0.34, 0)}
	it_.eyes_on = BOOK1
	g.lit(it_, 0.30)
	await wait(6.0)
	await line("e4_n1", null, 1.6)
	it_.eyes_on = me
	await wait(2.6)
	it_.eyes_on = null
	lord.paper_k = 0.25
	await _faces()
	await _drink()
	await _wash()
	await _fall()
	await _hands_back()

# 얼굴을 하나씩 떼어 식탁에 쌓는다. 마지막 얼굴 밑에는 아무것도 없다
func _faces() -> void:
	cue = {"look": func(): return it_.eye_pos() + Vector3(0, -0.42, 0)}
	it_.reach("L", 1.0, local(PILE + Vector3(0.10, 0.06, -0.04)))
	bk.visible = false
	add("Ledger", Transform3D(Basis(Vector3.UP, 0.1), BOOK1), 4)
	for i in 9:
		var q: MeshInstance3D = it_.find_child("LORD_PAPER%d" % i, true, false)
		if q == null:
			continue
		var fw := Basis(Vector3.UP, it_.yaw) * Vector3(0, 0, -1)
		var head := it_.eye_pos() + fw * 0.16
		it_.reach("R", 1.0, local(head + Vector3(0, -0.06, 0)))
		await wait(0.55 if i else 1.0)
		sfx.play("page" if i % 2 else "paper", -6.0, head)
		if i == 0:
			hear("종이를 떼는 소리", 2.4)
		q.visible = false
		var c := loose(q)
		var off: Transform3D = c.get_meta("off")
		c.global_transform = Transform3D(Basis(Vector3.UP, it_.yaw + PI), head) * off
		var to := Transform3D(Basis(Vector3.UP, 0.9 * sin(i * 2.4)) * Basis(Vector3.RIGHT, -PI / 2), PILE + Vector3(0.03 * sin(i * 1.7), 0.004 * i, 0.03 * cos(i * 2.1))) * off
		var from := c.global_transform
		it_.reach("R", 1.0, local(PILE + Vector3(-0.02, 0.10, -0.06)))
		await slide(0.0, 1.0, 0.7, func(k): c.global_transform = from.interpolate_with(to, k))
	await wait(0.5)
	it_.reach("R", 0.0)
	await wait(2.4)

# 얼굴 사진 한 장을 떼어 낸 것
func loose(q: MeshInstance3D) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	c.mesh = q.mesh
	for i in q.mesh.get_surface_count():
		c.set_surface_override_material(i, q.get_surface_override_material(i))
	c.layers = 4 | LIT
	c.set_meta("off", Transform3D(Basis(), -q.mesh.get_aabb().get_center()))
	g.add_child(c)
	made.append(c)
	return c

func _drink() -> void:
	it_.reach("R", 1.0, local(CUP_LORD + Vector3(-0.04, 0.10, -0.04)))
	await wait(0.8)
	it_.hold(cup_l, "R", Person.GRIP)
	it_.reach("R", 1.0, local(it_.at + Vector3(0, 1.34 * BIG + LIFT, 0) + Vector3(0, 0, 0.26)))
	await wait(1.0)
	sfx.play("can_put", -30.0, LORD_AT)
	hear("물을 마시는 소리", 2.6)
	sfx.play("pour", -20.0, LORD_AT + Vector3(0, 1.1, 0), "", 0.8)
	await wait(3.4)
	it_.reach("R", 1.0, Vector3(-0.16, 1.00, 0.34))
	await wait(0.6)

# 컵을 씻어서 엎어 놓는다
func _wash() -> void:
	it_.reach("L", 0.0)
	it_.pose = "idle"
	sfx.play("chair", -12.0, LORD_AT)
	await slide(0.0, 1.0, 1.0, func(k): it_.at = Vector3(lerpf(LORD_AT.x, 5.45, k), LORD_AT.y - 0.04, LORD_AT.z))
	lord.bus = "Room"
	lord.db = -9.0
	cue = {"look": func(): return it_.eye_pos() + Vector3(0, -0.35, 0)}
	await _walk([Vector3(5.24, FLOOR, -5.6), Vector3(5.24, FLOOR, -4.0), Vector3(5.98, FLOOR, -2.35)], 0.66)
	it_.turn_to = -PI / 2
	await wait(0.8)
	it_.reach("R", 1.0, Vector3(-0.08, 1.02, 0.40))
	it_.reach("L", 1.0, Vector3(0.08, 1.02, 0.40))
	sfx.play("tap_run", -8.0, Vector3(6.6, 9.1, -2.3))
	hear("컵을 씻는 소리", 2.4)
	await wait(3.8)
	it_.held = null
	cup_l.visible = false
	add("CupDown", Transform3D(Basis(), WASHED), 4)
	sfx.play("put_cup", -7.0, WASHED)
	it_.reach("R", 0.0)
	it_.reach("L", 0.0)
	await wait(1.2)
	g.lit(null)
	await _walk([Vector3(5.24, FLOOR, -4.0), Vector3(5.24, FLOOR, -5.6), Vector3(5.45, FLOOR, -6.2)], 0.66)
	it_.turn_to = PI
	await wait(0.7)
	sfx.play("chair", -12.0, LORD_AT)
	var from := it_.at
	sit_on(it_, from, PI, LIFT, false)
	await slide(0.0, 1.0, 1.1, func(k): it_.at = from.lerp(LORD_AT, k))
	await wait(1.6)

# 코트가 의자 위로 천천히 무너진다
func _fall() -> void:
	cue = {"look": LORD_AT + Vector3(0, 0.95, 0)}
	sfx.play("coats", -3.0, LORD_AT + Vector3(0, 0.8, 0))
	hear("코트가 의자 위로 무너지는 소리", 2.8)
	var y := it_.at.y
	await slide(0.0, 1.0, 3.0, func(k):
		it_.scale = Vector3(lerpf(BIG, 1.05, k), lerpf(BIG, 0.44, k), lerpf(BIG, 0.80, k))
		it_.at.y = lerpf(y, 8.665, k)
		it_.at.z = lerpf(LORD_AT.z, LORD_AT.z + 0.06, k))
	sfx.play("cloth", -9.0, LORD_AT + Vector3(0, 0.5, 0))
	await wait(2.4)

# 시계가 2시 59분으로 돌아갔다가 곧바로 네 시가 된다
func _hands_back() -> void:
	g.lead(clock_at, 0.9)
	g.clocks(CLOCKS, 3, 41)
	await wait(1.5)
	sfx.play("dial", -14.0, clock_at, "", 0.7)
	g.fov_to = 34.0
	await wait(0.8)
	await slide(g.tod, 2.0 * 3600.0 + 59.0 * 60.0, 2.8, func(k): g.tod = k; g._hands())
	await wait(1.3)
	await slide(g.tod, 4.0 * 3600.0, 0.7, func(k): g.tod = k; g._hands())
	sfx.play("bell", 0.0, Vector3(6.72, 2.0, 0.3), "Wall")
	hear("아래층에서 종이 울린다", 3.0)
	g.fov_to = g.FOV
	await wait(3.2)
	g.unlead()
	cue = {}
	doors_back()
	_doors_sound()

# 1층부터 4층까지 문이 열린다
func _doors_sound() -> void:
	hear("1층부터 4층까지 문이 열리는 소리", 3.4)
	for i in 16:
		var f := mini(3, i / 4)
		sfx.play("steel_open" if i % 3 else "wood_open", -15.0 + f * 3.0, Vector3([2.35, 5.8, 9.25][i % 3], f * 2.7 + 1.0, 0.0 if i % 2 else 6.6), "Deep" if f < 2 else "Wall", randf_range(0.94, 1.06))
		await wait(randf_range(0.18, 0.55))
	sfx.bed({"indoor": -10.0, "crowd_steps": -20.0}, 3.0)

# ================= 복도 =================
func e4(first: bool) -> void:
	if first:
		await house(7, 4, 1, 0.0, ["403"])
		past_rows(7)
		add("Chair", Transform3D(Basis(Vector3.UP, 0.0), Vector3(6.86, 8.1, 0.36)), 1)
		await _restore()
		for i in 9:
			(it_.find_child("LORD_PAPER%d" % i, true, false) as Node3D).visible = false
		it_.reach("L", 0.0)
		it_.reach("R", 0.0)
		it_.eyes_on = null
		cup_l.visible = false
		add("CupDown", Transform3D(Basis(), WASHED), 4)
		await wait(0.6)
		it_.scale = Vector3(1.12, 0.25, 0.95)
		it_.at.y = 8.665
		doors_back()
		set_room(true)
		g.feet = g.place.ground(Vector3(5.45, FLOOR, -4.4))
		g.eye_y = g.feet.y
		g.yaw = 0.0
		g._mood(true)
		sfx.bed({"indoor": -10.0, "crowd_steps": -20.0}, 1.0)
		if not paid("isul"):
			isul = await g.bring("isul", g.place.sole(Vector3(4.42, 8.1, 0.74)), 0.0)
		await fade(0.0, 1.0)
	hang_door()
	room_door()
	g.seat = {"at": MY_SEAT, "to": Vector3(5.40, FLOOR, -4.40), "yaw": 0.0, "lim": 1.9, "k": 0.0} if not first else null
	g.free = true
	beat = ""
	taeo = await g.bring("taeo", Vector3(9.25, 8.18, -1.0), PI)
	taeo.solid = false
	taeo.follow = false
	taeo.auto_layer = true
	var b := add("Bat", Transform3D(), 1 | 8 | 256 | 512)
	taeo.hold(b, "R", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.075, -0.045, 0.02)))
	var d := unit_door("403", 9.25, 8.1)
	if isul and isul in g.cast:
		isul.reach("L", 0.0)
		isul.reach("R", 0.0)
	else:
		isul = await g.bring("isul", g.place.sole(Vector3(2.77, 8.1, 0.95)), -PI / 2)
	isul.step_snd = "step_floor"
	isul.step_db = -14.0
	isul.eyes_on = me
	await go_out("복도에 나가 보기")
	isul.follow = true
	cue = {"look": Vector3(9.2, 9.5, 0.6)}
	await wait(0.5)
	d.open()
	await wait(1.1)
	taeo.eyes_on = null
	taeo.speed = 0.85
	taeo.way = PackedVector3Array([taeo.at, Vector3(9.27, 8.10, 0.20), g.place.sole(Vector3(9.05, 8.1, 0.95))])
	await until(func(): return not taeo.walking(), 8.0)
	taeo.solid = true
	taeo.follow = true
	taeo.eyes_on = me
	taeo.feel({"brow_up": 0.35, "wide": 0.15})
	g.lit(taeo, 0.45)
	cue = {"look": func(): return taeo.eye_pos()}
	await wait(0.6)
	await line("e4_t1", taeo, 0.7)
	await line("e4_n2", null, 0.5)
	await line("e4_t2", taeo, 0.4)
	taeo.feel({"smile": 0.7, "eye_joy": 0.3})
	await wait(1.8)
	g.lit(null)
	cue = {}
	# 이설은 옥상으로 올라간다
	isul.eyes_on = null
	isul.solid = false
	isul.stair_speed = 0.9
	g._want(Place.files("roof_dawn"))
	isul.go(g.place.ground(Vector3(0.15, 10.8, 3.05)), 1.25)
	await to_roof("이설을 따라 옥상에 올라가기", Color("#e8a070"))
	await minded()
	clear_made()

# ================= 해 뜨는 옥상 =================
const RAIL := Vector3(-0.6, 0, -0.62)

func e4_roof(_first: bool) -> void:
	whole = true
	g.gray = false
	hud.black = 1.0
	await g.enter("roof_dawn")
	on_roof()
	isul = await g.bring("isul", g.place.sole(RAIL), PI)
	isul.follow = false
	isul.eyes_on = Vector3(-4.0, 3.6, 30.0)
	isul.feel({"mouth_down": 0.0})
	var han: Person = await g.bring("han", g.place.sole(Vector3(1.05, 0, -0.62)), PI)
	han.follow = false
	han.eyes_on = Vector3(2.0, 2.6, 30.0)
	sfx.bed({"city": -8.0, "wind": -6.0}, 1.6)
	g.free = true
	await fade(0.0, 2.0)
	_yawn(han)
	await reach_to("i_", RAIL + Vector3(0, 1.2, 0), func(): return near(isul.at, 2.2), "난간에 선 이설에게 가기")
	g.lit(isul, 0.22, Color(1.0, 0.72, 0.52))
	await wait(1.4)
	await line("e4_i1", isul, 2.2)
	await line("e4_n3", null, 1.4)
	isul.follow = true
	isul.eyes_on = me
	isul.feel({"smile": 0.25, "brow_sad": 0.2})
	g.lit(isul, 0.5, Color(1.0, 0.76, 0.58))
	await line("e4_i2", isul, 2.4)
	isul.follow = false
	isul.turn_to = PI
	isul.eyes_on = Vector3(-4.0, 3.6, 30.0)
	g.lit(isul, 0.22, Color(1.0, 0.72, 0.52))
	g.spot("sit", Vector3(2.6, 0.45, -1.55), "평상에 앉기", 2.0, 0.4, 9.0)
	g.spot("hut", Vector3(-3.45, 1.0, -5.95), "문 열기", 1.9, 0.35, 14.0)
	task("해 뜨는 것을 보고 내려가기", ["hut"])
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
	g.lit(null)
	g.free = false
	sfx.play("steel_open", -10.0)
	await fade(1.0, 1.2)
	clear_made()

# 남학생이 난간에 기대 하품을 한다
func _yawn(p: Person) -> void:
	await wait(3.0)
	while p in g.cast and g.place and g.place.key == "roof_dawn":
		p.reach("R", 1.0, Vector3(-0.03, 1.40, 0.17))
		await wait(0.5)
		p.talk = 1.6
		await wait(2.0)
		if p in g.cast:
			p.reach("R", 0.0)
		await wait(9.0)

# ================= 아침, 나가는 사람들 =================
func e4_down(_first: bool) -> void:
	whole = true
	g.gray = false
	await house(7, 7, 40, 1.0, ["302"])
	doors_back()
	add("Chair", Transform3D(Basis(Vector3.UP, 0.0), Vector3(6.86, 8.1, 0.36)), 1)
	on_top()
	g.unspot("roof")
	sfx.bed({"indoor": -9.0, "crowd_steps": -12.0, "city": -16.0}, 1.5)
	# 아침 볕이 천장 창으로 가득 들어온다
	for q in [[2.2, 10.2], [7.6, 10.2], [5.0, 6.6], [8.4, 2.2], [3.0, 2.2]]:
		lamp({"type": "omni", "color": "#ffe6c0", "energy": 3.2, "pos": [q[0], q[1], 3.3], "shadow": false, "range": 9.0, "decay": 0.9}, 1 | 8)
	# 302호: 문이 열려 있고 안에서 아이 웃음소리가 난다
	var d := unit_door("302", 5.8, 5.4)
	d.open(true)
	lamp({"type": "omni", "color": "#ffe2b0", "energy": 2.6, "pos": [5.6, 7.3, -1.8], "shadow": false, "range": 5.0, "decay": 1.2}, 1024 | 2048)
	lamp({"type": "omni", "color": "#ffdca8", "energy": 1.5, "pos": [5.9, 6.7, 0.5], "shadow": false, "range": 2.6, "decay": 1.2}, 1 | 8)
	sfx.near("kids", "kids", Vector3(5.4, 6.6, -3.4), -9.0, 1.6)
	var m: Person = await g.bring("moon", g.place.sole(Vector3(1.75, 5.4, 1.05)), PI / 2)
	m.eyes_on = me
	m.feel({"smile": 0.35})
	# 처음 보는 아내와 아이의 손을 잡고 서 있다
	var kid: Person = await g.bring("girl", g.place.sole(Vector3(1.80, 5.4, 0.60)), PI / 2)
	var wf: Person = await g.bring("wife", g.place.sole(Vector3(1.75, 5.4, 0.13)), PI / 2)
	for q in [kid, wf]:
		q.solid = false
		q.wave = 0.0
	kid.feel({"smile": 0.6, "eye_joy": 0.25})
	wf.feel({"smile": 0.45})
	kid.eyes_on = func(): return m.eye_pos()
	wf.eyes_on = me
	_hold_hands(m, kid, wf)
	# 태오가 먼저 내려간다
	taeo = await g.bring("taeo", g.place.sole(Vector3(6.4, 0.0, 3.3)), -PI / 2)
	taeo.solid = false
	taeo.follow = false
	var b := add("Bat", Transform3D(), 1 | 8)
	taeo.hold(b, "R", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.075, -0.045, 0.02)))
	taeo.step_snd = "step_squeak"
	taeo.step_db = -14.0
	var han: Person = await g.bring("han", g.place.sole(Vector3(4.4, 0.0, 2.6)), -PI / 2)
	han.solid = false
	han.follow = false
	han.step_snd = "step_floor"
	han.step_db = -14.0
	# 관리인은 살림 사이에 앉아 있다
	var od: Door = g.door("office", ["DOOR_OFFICE"], Vector3(8.83, 0, -0.03), Vector3(0.84, 0, 0), -1.75)
	od.open(true)
	g.unspot("office")
	var bae: Person = await g.bring("bae", g.place.sole(Vector3(8.75, 0, -2.41)), PI)
	sit_on(bae, Vector3(8.75, 0, -2.41), PI, -0.38)
	bae.sit_k = 1.0
	bae.follow = false
	bae.eyes_on = Vector3(8.75, 0.75, -1.7)
	bae.feel({"mouth_down": 0.35})
	# 관리실 문 앞에 사람들이 모여 있다
	for q in [["halme", Vector3(8.05, 0, 1.15), 0.35], ["ajeo", Vector3(9.75, 0, 1.05), -0.45], ["chung", Vector3(7.55, 0, 1.95), 0.55]]:
		var nb: Person = await g.bring(q[0], g.place.sole(q[1]), q[2] + PI)
		nb.follow = false
		nb.solid = false
		nb.wave = 0.0
		nb.eyes_on = func(): return bae.eye_pos()
		nb.feel({})
	g.free = true
	await fade(0.0, 1.6)
	g.spot("exit", Vector3(10.2, 1.15, 3.3), "나가기", 1.9, 0.3, 40.0)
	task("건물 밖으로 나가기", ["exit"])
	await until(func(): return near(m.at, 3.4) or did.has("exit"))
	g.lit(m, 0.16)
	m.eyes_on = me
	await line("e4_m1", m, 0.8)
	m.feel({"smile": 0.6})
	hear("302호에서 아이가 웃는 소리", 2.6)
	_moon_home(m)
	await until(func(): return g.feet.y < 1.45 or did.has("exit"))
	g.lit(null)
	_out(taeo, 0.6)
	_out(han, 2.6)
	await until(func(): return did.has("exit"))
	did.erase("exit")
	g.unspot("exit")
	done()
	g.free = false
	sfx.play("glass_open", -5.0, Vector3(10.3, 1.1, 3.3), "Hall")
	await fade(1.0, 1.2)
	await minded()
	clear_made()

# 셋이 손을 잡는다: 아이의 두 손을 양옆 어른의 손에 맞춘다
var held_hands := false
var fam: Array[Person] = []

func _hold_hands(m: Person, kid: Person, wf: Person) -> void:
	held_hands = true
	fam = [kid, wf]
	m.reach("L", 1.0, Vector3(0.24, 0.72, 0.06))
	kid.reach("R", 1.0, Vector3(-0.21, 0.72, 0.05))
	kid.reach("L", 1.0, Vector3(0.21, 0.72, 0.05))
	wf.reach("R", 1.0, Vector3(-0.24, 0.72, 0.06))

func _family_home() -> void:
	for i in fam.size():
		var p := fam[i]
		if not p in g.cast:
			continue
		p.eyes_on = null
		p.auto_layer = true
		p.reach("L", 0.0)
		p.reach("R", 0.0)
		var at: Vector3 = p.at
		p.way = PackedVector3Array([at, g.place.sole(Vector3(4.9 - 0.5 * i, 5.4, 0.85)), Vector3(5.85, 5.42, 0.35), Vector3(5.80, 5.52, -0.70), Vector3(5.6 + 0.35 * i, 5.52, -2.7)])
		p.speed = 1.05 - 0.12 * i
	await wait(0.5)

func _moon_home(m: Person) -> void:
	await wait(1.6)
	m.eyes_on = null
	held_hands = false
	_family_home()
	m.auto_layer = true
	m.solid = false
	await m.go(g.place.ground(Vector3(6.2, 5.4, 0.95)), 1.0)
	m.way = PackedVector3Array([m.at, Vector3(5.85, 5.42, 0.35), Vector3(5.80, 5.52, -0.70), Vector3(5.3, 5.52, -3.0)])
	m.speed = 0.9

# 한 사람씩 유리문으로 나간다
func _out(p: Person, late: float) -> void:
	await wait(late)
	if not p in g.cast:
		return
	await p.go(g.place.ground(Vector3(9.75, 0.0, 3.3)), 1.05)
	if g.place == null or g.place.key != "villa" or not p in g.cast:
		return
	_door_n += 1
	if _door_n == 1:
		sfx.play("glass_open", -9.0, Vector3(10.3, 1.1, 3.3), "Hall")
		await _glass(0.0, 1.0, 0.7)
	else:
		await wait(0.4)
	if not p in g.cast:
		return
	p.speed = 1.05                                  # 문밖 골목으로 걸어 나간다
	var y := p.at.y - 0.02
	var lane := [p.at]
	for q in [[11.2, 0.0], [11.7, 0.0], [12.35, -0.5], [14.2, -0.52]]:       # 계단을 내려서 골목으로
		lane.append(Vector3(q[0], y + q[1], 3.62))
	for i in range(1, 9):
		var z := -11.2 + i * 2.0
		lane.append(Vector3(z + 25.43, y - 2.12 + _slope(z), 3.62 - 0.12 * i * (1 if p.held else -1)))
	p.way = PackedVector3Array(lane)
	await until(func(): return p.at.x > 12.0 or not p in g.cast, 6.0)
	_door_n -= 1
	if _door_n == 0 and g.place and g.place.key == "villa":
		sfx.play("glass_shut", -11.0, Vector3(10.3, 1.1, 3.3), "Hall")
		_glass(1.0, 0.0, 0.8)
	await until(func(): return not p.walking() or not p in g.cast, 40.0)     # 골목 저편까지 걸어간다
	if p in g.cast:
		if p.held:
			p.held.visible = false
		g.send_off(p)

# 골목 바닥의 높이 (alley.js의 gy와 같다)
func _slope(z: float) -> float:
	var t := clampf((6.0 - z) / 14.0, 0.0, 1.0)
	return 1.6 * t * t * (3.0 - 2.0 * t)

var _door_n := 0                               # 지금 유리문을 지나는 사람 수

# ================= 아침 골목 =================
func e4_out(_first: bool) -> void:
	whole = true
	g.gray = false
	hud.black = 1.0
	await g.enter("alley_morning")
	await shops()
	g.feet = g.place.ground(Vector3(0.45, 2.1, -13.6))
	g.eye_y = g.feet.y
	g.yaw = PI
	g.pitch = 0.0
	sfx.bed({"city": -1.0, "wind": -11.0}, 1.6)
	g.free = true
	await fade(0.0, 2.0)
	g.spot("away", Vector3(0.0, 1.2, 4.0), "", 0.0, 0.3, 40.0)
	task("골목으로 걸어 나가기", ["away"])
	await until(func(): return g.feet.z > 0.0)
	g.unspot("away")
	done()
	await wait(0.6)
	g.free = false
	await fade(1.0, 2.2)
	clear_made()
