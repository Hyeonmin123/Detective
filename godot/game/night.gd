# 빌라의 밤과 낮에 함께 쓰는 것: 그날까지 없어진 것에 맞춘 집, 문 앞에 서는 한 시간, 장부에 적고 거는 일, 철문의 비침
class_name Night
extends Home

const DAYS := ["첫날", "둘째 날", "셋째 날", "넷째 날", "다섯째 날", "여섯째 날", "일곱째 날"]
const STAND := Vector3(5.46, 8.1, 0.80)        # 402호 문 앞. 문간의 왼쪽이라 오른쪽으로 지나갈 자리가 있다
const DOOR := Vector3(5.80, 9.45, 0.0)
const KNOB := Vector3(6.175, 9.10, 0.055)      # 바깥 문고리
const HALL := 1.22                             # 내 등 뒤로 지나가는 길 (z)
const LOOK := 1.36                             # 옆 사람까지는 보인다
const NARROW := 0.62                           # 발소리가 우리 층에 올라온 뒤
const BED := Vector3(4.50, 9.32, -5.25)
static var LEDGER_ON := Transform3D(Basis(Vector3.RIGHT, PI / 2), KNOB + Vector3(0, -0.185, 0.0))
static var LEDGER_IN := Transform3D(Basis.from_euler(Vector3(1.05, 0.22, 0.0)), Vector3(-0.265, -0.275, -0.46))
const WASHED := Vector3(6.36, 9.093, -2.30)     # 씻어서 엎어 둔 컵
var isul: Person
var others: Array[Person] = []                 # 아래층에 서 있는 사람들
var lord: Lord
var beat := ""                                 # 지금 벌어지는 일 (자동 놀이가 볼 곳을 고를 때 쓴다)
var made: Array[Node] = []                     # 이 밤에만 있는 것
var night_lamps: Array = []                    # 불이 꺼진 복도에 드는 창밖 빛 [등, 세기]
var far_lamps: Array = []                      # [빛, 밝기, 층]
var ledger_book: Node3D
var rows: Array = []
# 방의 불은 켜도 되고 안 켜도 된다
var room_on := false
# 사람이 정말 눈에 들어온 다음에 말한다. 옆집은 문밖에 나서야, 아래층은 난간 앞에 서야 보인다
var seen_out := false
var strip: MeshInstance3D
var strip_lamp: Light3D
var shade: Array[MeshInstance3D] = []

# ================= 장면 잇기 =================
var skip := 0                                  # 확인용: hour.2라고 하면 한 시간의 둘째 토막부터 시작한다
var plan: Array = []                           # 자동 놀이가 찾으면서 누를 차례
var cue := {}                                  # 자동 놀이가 볼 곳 {look: 자리나 Callable, walk: 자리}

func run(from: String) -> void:
	var st: Array = get_script().get_script_constant_map()["STEPS"]
	var at := maxi(0, st.find(from.get_slice(".", 0)))
	skip = int(from.get_slice(".", 1)) if from.contains(".") else 0
	looked = 0
	for i in range(at, st.size()):
		if i > at:
			skip = 0
		g.store(st[i])
		g.note("== " + st[i])
		cue = {}
		await call(st[i], i == at)
		if g.jump != "":
			break
	await ending()

func paid(k: String) -> bool:
	return bool(g.save.get(k, false))

# ================= 그날의 집 =================
# day 날 아침의 모습. 그 전날 밤까지 없어진 것이 없다. sun: 0 밤, 1 한낮
var day_ := 1

# 창밖의 골목을 읽어 붙인다
func outdoors(t: String) -> void:
	if not g.place.outside.have(t):
		g.place.outside.add(t, await g.fetch(Outside.file(t)))
	g.place.outside.set_time(t)

func house(day: int, h: int, m: int, sun := 0.0, rooms := []) -> void:
	day_ = day
	when = [h, m]
	hud.black = 1.0
	await g.enter("villa")
	for no in rooms + ["401"] + (["403"] if day < 4 else []):         # 문이 열릴 옆집은 미리 붙여 둔다
		g.place.join(no, await g.fetch("res://se/place/room%s.glb" % no))
	await outdoors(sky_of(sun))
	for no in Place.ROOMS:
		if g.place.parts.has("room" + no):
			(g.place.parts["room" + no] as Node3D).visible = no in rooms
			(g.place.parts["room" + no] as Node3D).set_meta("always", no in rooms)
	g.place.use_floor("villa_all")
	if g.place.outside:
		g.place.outside.sink(0.0)            # 넷째 날 1층 창밖을 되돌린다
	for i in 4:
		hall_window(i + 1, false, 0.0)
	for q in ["down", "parcel"]:             # 앞 장면에서 막아 둔 길을 튼다
		g.place.gate(q, false)
	for q in [["401", 2.35, 8.1], ["302", 5.8, 5.4], ["403", 9.25, 8.1]]:
		g.place.gate(q[0], q[0] != "403" or not "403" in rooms, Vector3(q[1] - 0.5, q[2], -0.03), Vector3(q[1] + 0.5, q[2], -0.03))
	g.hall_dark = 0.0
	villa_ready()
	hang_door()
	locked("office", Vector3(9.55, 1.0, 0.02), Vector3(8.83, 0, -0.03), Vector3(9.67, 0, -0.03), "latch")
	locked("roof", Vector3(1.38, 11.82, 2.55))
	locked("b1", Vector3(-0.92, 1.0, 2.25))
	if day < 4 and sun > 0.0:
		_front_loop()
	place_all()
	things(day)
	add("Beer", Transform3D(Basis(Vector3.UP, 0.7), Vector3(5.86, 8.942, -5.42)), 4).name = "BeerLeft"
	doors_gone(day)
	daylight(sun)
	if sun <= 0.0:
		moon()

var when := [2, 58]
func time_now() -> Array:
	return when

# 방 안의 것: 컵, 사진, 엄마의 반찬과 쪽지, 태오가 준 맥주
func things(day: int) -> void:
	var c1: Node3D = g.place.find("IT_CUP1")
	c1.visible = day < 2
	photo(3 if day < 3 else (1 if day >= 5 and paid("mom") else 2))
	if day >= 3 or (day == 2 and g.save.get("food", false)):
		food(day >= 5 and paid("mom"))
		note_on(2 if day >= 5 and paid("mom") else (1 if day >= 3 else 0))

# 의자에 앉힌다
func sit_on(p: Person, at_: Vector3, yaw: float, lift: float, now := true) -> void:
	p.pose = "sit"
	p.lift = lift
	if now:
		p.put(at_, yaw)
	else:
		p.at = at_

# 사진에 남은 사람 수
func photo(n: int) -> void:
	for x in g.place.find("IT_PHOTO").find_children("PHOTO_*", "", true, false):
		x.visible = String(x.name).begins_with("PHOTO_%d" % n)

# 엄마의 반찬. bare면 깨끗이 씻겨 싱크대 옆에 크기 순서로 쌓였고, 뚜껑의 글씨가 없다
const STACK := Vector3(6.40, 9.093, -2.30)
func food(bare: bool) -> void:
	g.place.find("BANCHAN").visible = true
	for i in 3:
		var b: Node3D = g.place.find("BAN%d" % i)
		b.visible = true
		if not b.has_meta("at0"):
			b.set_meta("at0", b.global_transform)
		b.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2 + 0.05 * i), STACK + Vector3(0, [0.0, 0.075, 0.144][i], 0)) if bare else b.get_meta("at0")
		var ms := b.find_children("*", "MeshInstance3D", true, false)
		for x: MeshInstance3D in ms:
			if x.mesh.surface_get_array_len(0) <= 6:          # 뚜껑의 이름표
				x.visible = not bare
		if ms.size() > 3:                                     # 담긴 반찬
			(ms[0] as MeshInstance3D).visible = not bare

# 냉장고 문에 붙인 엄마의 쪽지. 0 처음, 1 아빠가 빠진 것, 2 백지
const NOTE_AT := Vector3(6.146, 9.42, -1.32)
var note_: Node3D
func note_on(n: int) -> void:
	if is_instance_valid(note_):
		made.erase(note_)
		note_.queue_free()
	note_ = add("MomNote%d" % n, Transform3D(Basis(Vector3.UP, -PI / 2), NOTE_AT), 4)

const NOTE := ["밥 잘 챙겨 먹어.", "다음 달 아빠 제사에는 오고.", "통은 올 때 꼭 가져와.", "엄마가."]
func note_text(n: int) -> Array:
	if n == 2:
		return []
	return NOTE if n == 0 else [NOTE[0], "다음 달                    에는 오고.", NOTE[2], NOTE[3]]

# 문이 있던 자리에 오래된 벽이 있다
func wall(no: String, on := true) -> void:
	g.place.find("UNIT_" + no).visible = not on
	g.place.find("WALL_%s__hide" % no).visible = on

const GONE := {2: ["205"], 3: ["205", "306"], 4: ["205", "306", "201", "403"], 5: ["205", "306", "201", "403", "104", "303"],
	6: ["205", "306", "201", "403", "303", "102", "204", "202", "305", "301"], 7: ["205", "306", "201", "403", "303", "102", "204", "202", "305", "301", "101", "103", "203", "206", "302", "304"]}

func doors_gone(day: int) -> void:
	var all := []
	for f in [1, 2, 3, 4]:
		for i in range(1, 7):
			var no := "%d0%d" % [f, i]
			if g.place.has("UNIT_" + no):
				all.append(no)
	var out: Array = GONE.get(day, [])
	for no in all:
		wall(no, no in out or (no == "401" and day >= 7 and paid("isul")))
	front(day < 4)

# 벽이던 자리에 문이 모두 돌아온다
func doors_back() -> void:
	for f in [1, 2, 3, 4]:
		for i in range(1, 7):
			var no := "%d0%d" % [f, i]
			if g.place.has("UNIT_" + no):
				wall(no, false)
	front(true)

# 유리문. 문 씨가 낸 뒤로는 벽이다
func front(on: bool) -> void:
	for n in ["GLASSDOOR", "GLASS_L", "GLASS_R"]:
		if g.place.has(n):
			g.place.find(n).visible = on
	g.place.find("GLASSWALL__hide").visible = not on

# ================= 옥상으로 가는 계단 =================
# 4층에서 계단을 끝까지 걸어 올라가 문을 열면 옥상이다 [확정 2026-12-25]. c: 문밖의 하늘빛
const TOP := Vector3(0.75, 10.8, 2.25)         # 옥상 문 안쪽에 선 자리
func roof_door(c: Color) -> Door:
	var d: Door = g.door("roof", ["DOOR_ROOF"], Vector3(1.4, 10.8, 1.805), Vector3(0, 0, 0.89), 1.25)
	d.snd_open = "steel_open"
	d.snd_shut = "steel_shut"
	d.bus = "Hall"
	d.db = -10.0
	d.sec = 1.5
	var m := _slab(Vector3(1.60, 11.85, 2.25), Vector2(1.7, 2.7), c)          # 열린 문으로 보이는 하늘
	m.rotation = Vector3(0, 0, PI / 2)
	var l := lamp({"type": "spot", "color": "#" + c.to_html(false), "energy": 9.0, "pos": [2.3, 12.4, 2.25], "target": [-1.6, 10.2, 2.25], "shadow": false, "range": 7.0, "decay": 0.9, "angle": 0.55, "penumbra": 0.7}, 1 | 8)
	_roof_glow(d, l)
	return d

func _roof_glow(d: Door, l: Light3D) -> void:
	var e := l.light_energy
	while is_instance_valid(l) and g.doors.get("roof") == d:
		l.light_energy = e * d.k
		await tick()

func to_roof(t: String, c := Color("#c9714c")) -> void:
	var d := roof_door(c)
	g.spot("roof", Vector3(1.36, 11.82, 2.55), "옥상 문 열기", 1.7, 0.25, 40.0)
	task(t, ["roof"])
	await press("roof")
	g.unspot("roof")
	done()
	d.open()
	pull_door(d, Vector3(1.36, 11.78, 2.60))
	await wait(0.7)
	g.free = false
	await fade(1.0, 0.7)

# 옥상 문을 열고 나온 자리
func on_roof() -> void:
	g.feet = g.place.ground(Vector3(-2.85, 0, -6.0))
	g.eye_y = g.feet.y
	g.yaw = -PI * 0.60
	g.pitch = 0.0

# 옥상 문을 열고 계단실로 내려선 자리
func on_top() -> void:
	g.feet = g.place.ground(TOP)
	g.eye_y = g.feet.y
	g.yaw = PI / 2
	g.pitch = -0.12
	g._mood(true)
	sfx.play("steel_shut", -12.0, Vector3(1.4, 11.8, 2.25), "Hall")

# 1층 유리문으로 나간다
func leave_villa(t: String, guide := "") -> void:
	g.unspot("front")
	await do_("exit", Vector3(10.2, 1.15, 3.3), "나가기", t, guide, 0.3, 1.9)
	g.free = false
	sfx.play("glass_open", -6.0, Vector3(10.3, 1.1, 3.3), "Hall")
	_glass(0.0, 1.0, 0.7)
	await wait(0.35)
	await fade(1.0, 0.8)
	await minded()
	clear_made()

# 나갈 일이 없을 때의 유리문
func _front_loop() -> void:
	g.spot("front", Vector3(10.2, 1.15, 3.3), "나가기", 1.7, 0.3, 9.0)
	var q: Dictionary = g.spots["front"]
	while g.spots.get("front") == q:
		if did.has("front"):
			did.erase("front")
			if mind.is_empty() and lines_on == 0:
				say("villa_me1")
		await tick()

# 문고리에 걸린 장부. 낮에는 언제든 펴 볼 수 있다
func free_book() -> void:
	ledger_book = add("Ledger", LEDGER_ON, 1)
	door402.leaves.append([ledger_book, LEDGER_ON])
	g.spot("ledger", func(): return ledger_book.global_position, "장부 보기", 1.7, 0.14)
	var q: Dictionary = g.spots["ledger"]
	while g.spots.get("ledger") == q:
		if did.has("ledger"):
			did.erase("ledger")
			await see_ledger("", 0.2)
		await tick()

# 무상빌라 앞 골목에 나와 선다
func out_front() -> void:
	hud.black = 1.0
	await g.enter("alley_day")
	g.pocket = true
	g.feet = g.place.ground(Vector3(0.45, 2.1, -13.6))
	g.eye_y = g.feet.y
	g.yaw = PI
	g.pitch = -0.05
	sfx.bed(street, 1.2)
	await shops()
	entry("", false)

# 무상빌라 유리문. 볼일이 남았으면 들어가지 않는다
var _entry_on := false
func entry(t: String, on := true) -> void:
	g.spot("entry", Vector3(0.45, 3.22, -15.0), "들어가기", 2.0, 0.4, 60.0)
	_entry_on = on
	if not on:
		while not _entry_on and g.spots.has("entry"):
			if did.has("entry"):
				did.erase("entry")
				if lines_on == 0 and mind.is_empty():
					say("alley_me3")
			await tick()
		return
	did.erase("entry")
	task(t, ["entry"])
	await press("entry")
	g.unspot("entry")
	done()
	g.free = false
	sfx.play("glass_open", -5.0, Vector3(0, 3.2, -15.0))
	await fade(1.0, 0.9)
	await minded()
	clear_made()

# ================= 가족사진 =================
# 사진을 집어 들고 눈앞에서 들여다본다. ids: 보면서 드는 생각
func hold_photo(ids: Array, back := true) -> void:
	var n: Node3D = g.place.find("IT_PHOTO")
	var from := n.global_transform
	var xf := Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0.0, -0.070, -0.300))       # 액자의 밑이 기준점이다
	g.free = false
	sfx.play("put_frame", -16.0, from.origin)
	g.arms.hold(n, xf, "edge")
	await slide(0.0, 1.0, 0.55, func(k): n.global_transform = from.interpolate_with(g.cam.global_transform * xf, k))
	var on := [true]
	var keep := func():
		while on[0]:
			n.global_transform = g.cam.global_transform * xf
			await tick()
	keep.call()
	await wait(0.9)
	for id in ids:
		await said(id, 0.2)
	ask(["E"], "내려놓기" if back else "숨길 곳 찾기")
	did.erase("paper")
	hud.holding = true
	await until(func(): return did.has("paper"))
	hud.holding = false
	unask()
	on[0] = false
	g.arms.release(n)
	if not back:
		g.free = true
		return
	var at_ := n.global_transform
	await slide(0.0, 1.0, 0.45, func(k): n.global_transform = at_.interpolate_with(from, k))
	sfx.play("put_frame", -13.0, from.origin)
	g.free = true

# ================= 낮의 빛 =================
var day_lamps: Array = []

func daylight(k: float) -> void:
	g.sun = k
	for q in day_lamps:
		if is_instance_valid(q[0]):
			q[0].light_energy = q[1] * k
	outdoors(sky_of(k))
	for f in 4:
		g.place.dim("f%d" % (f + 1), lerpf(1.0, 0.45, k))
	if k > 0.0 and day_lamps.is_empty():
		var c := "#e4e6dc" if k > 0.5 else "#e8b890"
		for f in 4:
			var y := f * 2.7
			_sun(lamp({"type": "spot", "color": c, "energy": 20.0, "pos": [10.7, y + 2.1, 0.75], "target": [6.4, y, 0.8], "shadow": false, "range": 8.5, "decay": 1.0, "angle": 0.62, "penumbra": 1.0}, 1 | 8), k)
			_sun(lamp({"type": "omni", "color": c, "energy": 3.0, "pos": [-2.9, y + 2.3, 3.3], "shadow": false, "range": 5.0, "decay": 1.0}, 1 | 8), k)
		_sun(lamp({"type": "spot", "color": c, "energy": 21.0, "pos": [5.10, 10.75, -7.35], "target": [5.15, 8.22, -4.2], "shadow": false, "range": 7.0, "decay": 0.9, "angle": 0.78, "penumbra": 1.0}, 4 | LIT), k)
		_sun(lamp({"type": "omni", "color": c, "energy": 3.0, "pos": [5.10, 9.6, -5.9], "shadow": false, "range": 6.5, "decay": 0.8}, 4 | LIT), k)
	g._mood(true)

# 창밖에 보일 때
func sky_of(k: float) -> String:
	return "night" if k <= 0.0 else ("day" if k > 0.6 else "dusk")

func _sun(l: Light3D, k: float) -> void:
	day_lamps.append([l, l.light_energy])
	l.light_energy *= k

# ================= 문 =================
# 집의 문(401, 302 …). 안으로 열린다. label이 있으면 눌러서 연다
func unit_door(no: String, x: float, y: float, label := "") -> Door:
	var d: Door = g.door(no, leaf(no), Vector3(x - 0.44, y, -0.03), Vector3(0.88, 0, 0), -1.35)
	d.sec = 1.1
	d.snd_open = "steel_open"
	d.snd_shut = "steel_shut"
	d.bus = "Hall"
	d.db = -14.0
	behind_unit(no, d)
	if label != "":
		g.spot(no, Vector3(x + 0.37, y + 1.0, 0.0), label, 1.6, 0.16, 9.0)
		_door_loop(d, no)
	return d

func room_door() -> void:
	g.spot("402", Vector3(6.17, 9.1, 0.0), "문 열기", 1.6, 0.16, 9.0)
	_door_loop(door402, "402")

# 방에서 복도로 나간다
func go_out(t: String, guide := "") -> void:
	if door402.want == 0.0:
		task(t, ["402"], guide)
		await until(func(): return door402.want > 0.0)
	else:
		task(t, [], guide)
	g.spot("out", Vector3(5.9, 9.2, 1.0), "", 0.0, 0.1, 9.0)
	await _through(door402, "402", "out", func(): return g.zone_at(g.feet) == "villa")
	g.unspot("out")
	done()
	g.place.find("MY_SHOES").visible = false

# 문을 지날 때까지. 그사이 문이 다시 닫히면 문부터 가리킨다
func _through(d: Door, id: String, inner: String, ok: Callable) -> void:
	while not ok.call():
		var to := [inner if d.want > 0.0 else id]
		if g.goals != to:
			g.goals = to
			g.goal_at = hud.clock
		await tick()

# 402호로 들어간다
func go_home_(t: String, guide := "") -> void:
	task(t, ["402"], guide)
	await until(func(): return door402.want > 0.0 and g.feet.y > 7.6)
	g.spot("in", Vector3(5.8, 9.2, -1.6), "", 0.0, 0.1, 9.0)
	await _through(door402, "402", "in", func(): return g.zone_at(g.feet) == "room402" and g.feet.z < -0.5)
	g.unspot("in")
	done()
	g.place.find("MY_SHOES").visible = true

# 문 id를 열고 zone에 들어갈 때까지. p는 문 안쪽 자리
func enter_by(id: String, p: Vector3, zone: String, t: String, guide := "") -> void:
	task(t, [id], guide)
	await until(func(): return g.doors[id].want > 0.0 or g.zone_at(g.feet) == zone)
	g.spot("in_", p, "", 0.0, 0.1, 12.0)
	await _through(g.doors[id], id, "in_", func(): return g.zone_at(g.feet) == zone)
	g.unspot("in_")
	done()

# id 자리에 갈 때까지
func reach_to(id: String, p: Vector3, ok: Callable, t: String, guide := "") -> void:
	g.spot(id, p, "", 0.0, 0.1, 12.0)
	task(t, [id], guide)
	await until(ok)
	g.unspot(id)
	done()

# 누를 것 하나를 시킨다
func do_(id: String, p: Variant, label: String, t: String, guide := "", r := 0.16, reach := 1.75) -> void:
	g.spot(id, p, label, reach, r, 12.0)
	task(t, [id], guide)
	await press(id)
	g.unspot(id)
	done()

# 글을 들어 읽는다. style: memo 쪽지, wall 벽, book 관리인의 장부, tag 꼬리표, job 구인 쪽지, page 책
func read(lines: Array, style := "memo", hold := 1.4) -> void:
	sfx.play("paper", -6.0)
	hud.paper = {"kind": "note", "a": 0.0, "lines": lines, "style": style}
	g.note("[글] " + " / ".join(lines.map(func(l): return l if l is String else l[0])))
	await slide(0.0, 1.0, 0.4, func(k): hud.paper["a"] = k)
	await wait(hold)
	ask(["E"], "내려놓기")
	did.erase("paper")
	await until(func(): return did.has("paper"))
	unask()
	sfx.play("paper", -9.0)
	await slide(1.0, 0.0, 0.3, func(k): hud.paper["a"] = k)
	hud.paper = {}

# 장부를 펴서 읽기만 한다
func see_ledger(id: Variant = "", more := 1.0) -> void:
	sfx.play("paper", -5.0)
	hud.paper = {"kind": "ledger", "a": 0.0, "rows": rows, "opts": [], "choose": false}
	await slide(0.0, 1.0, 0.4, func(k): hud.paper["a"] = k)
	g.note("[장부 보기] " + " / ".join(rows.map(func(r): return "%s %s" % [r["t"], r["s"]])))
	for t in (id if id is Array else [id]):
		if t != "":
			await said(t)
	await wait(more)
	ask(["E"], "덮기")
	did.erase("paper")
	await until(func(): return did.has("paper"))
	unask()
	sfx.play("paper", -8.0)
	await slide(1.0, 0.0, 0.3, func(k): hud.paper["a"] = k)
	hud.paper = {}

# 침대에서 일어나는 데서 시작한다
func in_bed() -> void:
	g.sit(BED, Vector3(5.05, 8.22, -5.0), -PI / 2, 2.2)
	g.feet = g.place.ground(Vector3(5.05, 8.22, -5.0))
	g.eye_y = g.feet.y
	g.yaw = -PI / 2 + 0.25
	g.pitch = -0.12
	g._mood(true)

# 불을 끄고 눕는다. 하루가 끝난다
func lie_down(guide := "") -> void:
	tidy()                                     # 자기 전까지 물건을 다른 데로 옮겨 놓을 수 있다
	await close_up()
	await do_("bed", Vector3(4.38, 8.85, -5.12), "눕기", "자기", guide, 0.26, 1.9)
	await tidied()
	g.free = false
	if g.room_dark == false and g.sun < 0.6:
		sfx.play("switch", -13.0, SWITCH)
		set_room(false)
	var from := me()
	g.seat = {"at": from}
	sfx.play("bed", -10.0, Vector3(4.2, 8.7, -5.6))
	g.lead(Vector3(6.4, 9.4, -5.0), 1.0)
	slide(0.0, 1.0, 1.4, func(k): g.seat["at"] = from.lerp(BED, k))
	await wait(0.7)
	await fade(1.0, 1.1)
	g.unlead()
	g.seat = null

# 할 말을 고른다. 움직이고 둘러보면서 고를 수 있다
func choose(t: Array) -> int:
	hud.offer(t)
	g.note("[고르기] " + " / ".join(t))
	var i: int = await hud.picked
	hud.offered(i)
	await wait(0.45)
	g.note("[고름] " + String(t[i]))
	return i

# 나를 따라다닌다. 멈추게 하려면 tailing에서 뺀다
var tailing := {}
var tail_fast := 1.7
func tail(p: Person, gap := 1.35) -> void:
	tailing[p] = true
	p.solid = true
	p.follow = true
	p.auto_layer = true
	while tailing.has(p) and p in g.cast and g.place:
		var d: float = Vector2(p.at.x - g.feet.x, p.at.z - g.feet.z).length() + absf(p.at.y - g.feet.y)
		if d > gap + 0.55 or (p.walking() and d > gap):
			p.eyes_on = null
			p.go(g.feet, clampf(0.75 + (d - gap) * 0.7, 0.8, tail_fast))
		else:
			if p.walking():
				p.stop()
			p.eyes_on = me
		await wait(0.3)

func untail(p: Person) -> void:
	tailing.erase(p)
	if p in g.cast and p.walking():
		p.stop()

# 벽시계 소품의 바늘을 맞춘다
func set_clock(n: Node3D, h: int, m: int) -> void:
	var s := h * 3600.0 + m * 60.0
	for e in [["HAND_H*", 43200.0], ["HAND_M*", 3600.0], ["HAND_S*", 60.0]]:
		for o: Node3D in n.find_children(e[0], "", true, false):
			o.rotation = Vector3(0, 0, -fmod(s, e[1]) / e[1] * TAU)

# ================= 이름 =================
var whole := false                             # 일곱째 밤부터: 낸 것이 모두 돌아와 있다
func my_name() -> String:
	return "" if paid("noname") and not whole else (g.player_name if g.player_name != "" else "(이름)")

# ================= 401호의 벽 =================
const TIMES := ["201호", "304호", "203호", "101호", "206호", "301호", "204호", "305호", "202호"]    # 앞선 아홉 주에 내가 살던 방
const NAMES := Vector3(3.28, 9.52, -4.90)      # 401호 벽에서 내 이름이 있는 데

# 벽의 이름 자리에 플레이어가 쓴 이름을 써 넣는다
func my_rows() -> void:
	for i in 10:
		var l := Label3D.new()
		l.text = my_name() + "." if my_name() != "" else ""
		l.font = hud.PEN
		l.font_size = 44
		l.outline_size = 0
		l.pixel_size = 0.00264
		l.modulate = Color("#1a1a22") if i < 9 else Color("#3a2ab0")
		l.layers = 64
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.place.find("401:WRITING").add_child(l)
		var v := 262.0 + 48.0 * i if i < 9 else 712.0
		l.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(3.286, 8.22 + 1.15 + (0.5 - v / 768.0) * 2.26, -7.1 + 2.32 + (652.0 / 1536.0 - 0.5) * 4.6))
		made.append(l)

func wall_lines() -> Array:
	var out := []
	for t in TIMES:
		out.append("%s. %s. 첫날 컵. 둘째 날 아빠." % [t, my_name() if my_name() != "" else "        "])
	out.append(["402호. %s. 첫날 컵." % (my_name() if my_name() != "" else "        "), Color("#3a2ab0")])
	return out

# ================= 밤: 문 앞의 한 시간 =================
# 밤마다 두 시 오십 분에 알람에 깨서, 일어나 문을 열고 나가, 제 발로 문 앞에 선다 [확정 2026-12-25]
# who: 복도의 사람들을 그 밤에 맞게 고치는 일
func wake(day: int, who := Callable(), rooms := []) -> void:
	await house(day, 2 if skip == 0 else 3, 50 if skip == 0 else 0, 0.0, rooms)
	past_rows(day)
	await neighbours()
	if who.is_valid():
		await who.call()
	await wake_lord()
	if skip > 0:                                 # 붙잡혔다가 그 세 시로 되돌아왔다. 벌써 문 앞에 서 있다
		g.place.find("MY_SHOES").visible = false
		set_stand()
		g.yaw = 0.0
		g.pitch = 0.0
		g._mood(true)
		g.free = true
		sfx.bed({"indoor": -3.0, "wind": -16.0}, 1.0)
		_come_lord()
		await fade(0.0, 1.2)
		say("again_me1")
		return
	await alarm_()
	room_door()
	await go_out("복도로 나가기")
	beat = "hall"
	sfx.bed({"indoor": -3.0, "wind": -16.0}, 1.2)

# 알람이 울리는 어두운 방에서 눈을 뜬다. 일어나 시계를 끈다
func alarm_() -> void:
	g.place.find("MY_SHOES").visible = true
	var at: Vector3 = (g.place.find("IT_CLOCK") as Node3D).global_position + Vector3(0, 0.07, 0)
	in_bed()
	sfx.bed({"indoor": -12.0, "wind": -16.0}, 1.5)
	if lost("clock"):                          # 시계를 장부에 적어 버렸다. 이웃들이 나가는 문소리에 겨우 깬다
		g.free = true
		beat = "alarm"
		_light_loop()
		for q in [[Vector3(2.35, 9.1, 0.0), 0.0], [Vector3(5.8, 6.4, 0.0), 1.1]]:
			await wait(q[1])
			sfx.play("steel_open", -5.0, q[0], "Wall")
		hear("이웃집 문이 열리는 소리", 2.6)
		fade(0.0, 1.4)
		await wait(1.6)
		say("alarm_me1")
		return
	sfx.near("alarm", "alarm", at, 0.0, 1.4)
	hear("알람 소리", 2.6)
	g.free = true
	beat = "alarm"
	_light_loop()
	await wait(0.9)
	fade(0.0, 1.4)
	await wait(0.6)
	g.spot("alarm", at, "알람 끄기", 1.7, 0.12)
	task("알람 끄기", ["alarm"])
	behind("alarm", spot_of("clock"))
	await press("alarm")
	g.unspot("alarm")
	done()
	sfx.hush_near("alarm")
	sfx.play("put_hard", -14.0, at)
	await wait(0.6)

# 내 문 앞에 선다. 문이 열려 있으면 닫고 선다
func to_stand() -> void:
	if skip > 0:
		return
	g.place.gate("down", true, Vector3(-0.08, 8.1, 1.3), Vector3(-0.08, 8.1, 5.3))
	g.spot("stand", DOOR, "문 앞에 서기", 1.7, 0.2, 12.0)
	g.spots["stand"]["in"] = "villa"
	task("402호 문 앞에 서기", ["stand"])
	var told := false
	did.erase("stand")
	while not did.has("stand"):
		if not told and g.feet.x < 0.45 and g.feet.y > 7.9:
			told = true
			say("night1_me3")
		await tick()
	done()
	g.unspot("stand")
	g.unspot("402")
	g.unspot("light")
	door402.shut()
	await stand()
	await until(func(): return door402.k == 0.0)
	_come_lord()

func _come_lord() -> void:
	door402.open_a = 1.42                          # 이 한 시간 동안은 안으로 열린다
	g._want(["res://se/people/lord.glb"])
	lord = Lord.new(self)
	lord.day = day_
	beat = "door"

# 세 시. 아래층부터 불이 꺼진다
func three(gap := 0.9, from := 1) -> void:
	_push_loop()
	for n in range(from, 5):
		await floor_off(n)
		await wait(gap if n < 4 and skip == 0 else 0.0)
	set_room(false)
	sensor_auto = false
	sensor(false)
	sfx.bed({"wind": -21.0}, 1.2)
	slide(0.0, 1.0, 5.0, func(k):
		for q in night_lamps:
			q[0].light_energy = q[1] * k)
	await wait(2.6)

# 네 시. 종이 울리고 불이 켜진다. 그사이 장부가 문고리에 걸려 있다
func four_(go := []) -> void:
	add("Ledger", LEDGER_ON, 1)
	made[-1].name = "LedgerProp"
	ledger_book = made[-1]
	beat = "bell"
	sfx.play("bell", -2.0, Vector3(6.72, 2.0, 0.3), "Deep")
	hear("아래층에서 종이 울린다", 3.0)
	await wait(3.2)
	await lights_on()
	await slide(float(g.seat["lim"]), LOOK, 1.0, func(k): g.seat["lim"] = k)
	beat = "home"
	g.seat = null
	for i in range(go.size()):
		var q: Array = go[i]
		if i < go.size() - 1:
			go_in(q[0], q[1], q[2] - 0.44, q[2], q[3])
		else:
			await go_in(q[0], q[1], q[2] - 0.44, q[2], q[3])
	for p in others:
		g.send_off(p)
	others.clear()

func lights_on() -> void:
	g.clocks(CLOCKS, 4, 0)
	for q in night_lamps:
		q[0].light_energy = 0.0
	g.hall_dark = 0.0
	g._mood(true)
	for n in [1, 2, 3, 4]:
		floor_on(n)
		await wait(0.16)
	sfx.bed({"indoor": -4.0, "wind": -16.0}, 1.5)
	sfx.cut_air(false, 3.0)

# 아래에서 4층까지 올라오는 발소리. 갈수록 짧게 쓴다
func up_stairs(quick := false) -> void:
	beat = "climb"
	slide(LOOK, NARROW, 6.0, func(k): g.seat["lim"] = k)
	lord.bus = "Deep"
	lord.db = 0.0
	if not quick:
		lord.at = Vector3(1.0, 2.7, 4.0)
		await lord.steps([Vector3(-2.4, 4.05, 4.2), Vector3(-0.2, 5.4, 2.3)], 0.78, 0.62)
		await wait(1.4)
	lord.at = Vector3(1.0, 5.4, 4.0)
	lord.db = 2.0
	await lord.steps([Vector3(-2.3, 6.75, 4.2)], 0.82, 0.62)
	lord.bus = "Hall"
	lord.db = 0.0
	hear("계단을 올라오는 발소리", 2.4)
	await lord.steps([Vector3(-0.1, 8.1, 2.3)], 0.84, 0.62)
	await wait(0.9)
	lord.db = -11.0

# 내 방으로 들어간다. 옷자락이 스친다
func go_into_mine() -> void:
	await settled()
	beat = "enter"
	door402.sec = 2.2
	door402.open()
	await wait(2.4)
	lord.bus = "Hall"
	lord.db = -14.0
	await lord.show_(Vector3(6.12, 8.1, 1.42), 0.0)
	sfx.play("coats_by", -13.0, Vector3(6.0, 9.2, 0.7), "Hall")
	hear("옷자락이 스치는 소리", 2.4)
	brush()
	await walk_in()
	await wait(1.4)

# 문턱을 넘어 방 안쪽으로 계속 걸어 들어가고, 그 등 뒤에서 문이 닫힌다. 모습은 문이 다 닫힌 다음에 치운다
func walk_in() -> void:
	march([Vector3(6.02, 8.06, 0.35), Vector3(5.86, 8.18, -1.2), Vector3(5.70, 8.18, -3.0), Vector3(5.62, 8.18, -4.0)], 0.62)
	await until(func(): return lord.body == null or lord.body.at.z < -1.40, 9.0)
	door402.sec = 1.5
	door402.shut()
	await until(func(): return door402.k == 0.0)
	lord.hide_()

# 방에서 나온다. 문이 열리면 어두운 문간에 벌써 서 있다가 걸어 나온다. 얼굴을 올려다보면 멈춰 서서 내가 바닥을 볼 때까지 기다린다
const OUT := [Vector3(5.92, 8.18, -0.60), Vector3(6.12, 8.06, 0.34)]
func walk_out(to: Array) -> void:
	beat = "out"
	lord.bus = "Hall"
	lord.db = -13.0
	await lord.show_(Vector3(5.80, 8.18, -1.75), PI)
	door402.sec = 1.8
	door402.open()
	await wait(2.6)
	march([OUT[0]], 0.6)
	await until(func(): return lord.body.at.z > -0.75, 6.0)
	await _stare()
	await march([OUT[1]], 0.6)
	sfx.play("coats", -15.0, Vector3(6.0, 9.0, 0.9), "Hall")
	brush()
	march(to, 0.62)
	await until(func(): return lord.body.at.z > 0.62, 4.0)
	door402.sec = 1.4
	door402.shut()

const DOWN := -0.60                            # 이만큼 숙이면 바닥을 보는 것이다

# 나올 때 얼굴을 보고 있으면 그 자리에 멈춘다
func _stare() -> void:
	if g.pitch < DOWN or not in_view(lord.body.at + Vector3.UP * 1.6, 0.75):
		return
	g.note("집주인이 멈춤")
	lord.body.stop()
	sfx.cut_air(true, 0.4)
	var t := 0.0
	var told := false
	while g.pitch > DOWN and t < 14.0:
		t += await tick()
		if not told and t > 2.6:
			told = true
			say("hour_me4")
	sfx.cut_air(false, 3.0)
	await wait(0.9)

# 방에서 나와 내 등 뒤를 지나 계단으로 멀어진다. 등 뒤로 간 다음은 발소리만 들린다
# stop: 등 뒤에 왔을 때 벌어지는 일
func leave_mine(stop := Callable(), to := Vector3(-2.3, 6.75, 2.3)) -> void:
	await walk_out([Vector3(6.28, 8.06, 0.95), Vector3(5.80, 8.06, 1.42), Vector3(4.2, 8.06, 1.34)])
	await until(func(): return lord.body.at.x < 4.7 or not lord.body.walking(), 9.0)
	var p: Vector3 = lord.body.at
	lord.hide_()
	lord.at = p
	beat = "door"
	if stop.is_valid():
		await stop.call()
	await lord.steps([Vector3(0.6, 8.1, HALL + 0.1)], 0.64, 0.66)
	lord.bus = "Deep"
	lord.db = -7.0
	await lord.steps([to], 0.66, 0.66)

# ================= 장부 =================
# 네 시가 지난 복도. 이 자리에서 바로 시작할 때 차린다
func after_four(day: int, rooms := []) -> void:
	await house(day, 4, 1, 0.0, rooms)
	g.feet = g.place.ground(STAND)
	g.eye_y = g.feet.y
	g.yaw = 0.0
	g.pitch = -0.1
	g._mood(true)
	ledger_book = add("Ledger", LEDGER_ON, 1)
	sfx.bed({"indoor": -4.0, "wind": -16.0}, 1.0)
	sensor_auto = true
	await fade(0.0, 1.0)

func take_book() -> void:
	sensor_auto = true
	sensor_loop()
	g.place.gate("down", true, Vector3(-0.08, 8.1, 1.3), Vector3(-0.08, 8.1, 5.3))
	g.free = true
	beat = "ledger"
	_stay_up()
	await do_("book", ledger_book.global_position, "장부 챙기기", "문고리에 걸린 장부 챙기기", "", 0.14, 1.7)
	sfx.play("paper", -6.0)
	g.take(ledger_book, LEDGER_IN)
	g.layers(ledger_book, 1 | 4)
	hang_door()
	g.place.find("MY_SHOES").visible = false

# 장부를 적기 전에 내려가려 하면 까닭을 한 번 말한다
func _stay_up() -> void:
	while beat == "ledger" and g.zone_at(g.feet) == "villa":
		if g.feet.x < 0.35 and g.feet.y > 7.9 and g.feet.z > 1.2:
			say("ledger_me0")
			return
		await tick()

# 방으로 들어가 불을 켠다
func go_inside() -> void:
	set_room(false)
	room_door()
	_light_loop()
	task("방으로 들어가기", ["402"])
	await until(func(): return door402.want > 0.0)
	g.spot("in", Vector3(5.8, 9.2, -1.6), "", 0.0, 0.1, 9.0)
	await _through(door402, "402", "in", func(): return g.zone_at(g.feet) == "room402" and g.feet.z < -0.5)
	g.unspot("in")
	g.place.find("MY_SHOES").visible = true
	sfx.bed({"indoor": -10.0, "wind": -18.0}, 1.0)
	if not room_on:
		task("불 켜기", ["light"])
		await until(func(): return room_on)
	done()

func put_at(id: String) -> Array:
	var s := spot_of(id)
	return [PUTS[s][0] + Vector3(0, 0.05, 0), PUTS[s][2]]

# 방에 놓은 물건 하나를 가까이 가서 본다. 옷장이나 욕실에 있으면 문부터 연다
func at_item(id: String, label: String, t: String) -> void:
	g.spot(id, put_at(id)[0], label, 1.9, 0.16, 12.0)
	task(t, [id])
	behind(id, spot_of(id))
	await press(id)
	g.unspot(id)
	done()

# ================= 집주인이 방 안에서 하는 일 =================
# 자리 → [서는 데, 소리, 세기, 들리는 것]. 문밖에서는 소리로만 어디로 갔는지 알 수 있다
const BY := {
	"table": [Vector3(5.60, 8.22, -4.70), "put_hard", 1.0, "탁자에서 달그락거리는 소리"],
	"drawer": [Vector3(6.05, 8.22, -3.60), "put_hard", 1.0, "서랍장에서 달그락거리는 소리"],
	"shelf": [Vector3(6.05, 8.22, -3.55), "put_book", 1.0, "선반에서 달그락거리는 소리"],
	"sink": [Vector3(5.98, 8.22, -2.60), "put_cup", 0.0, "싱크대에서 달그락거리는 소리"],
	"sill": [Vector3(5.12, 8.22, -6.40), "put_pot", 0.0, "창가에서 달그락거리는 소리"],
	"bed": [Vector3(4.80, 8.22, -5.60), "bed", -1.0, "침대가 눌리는 소리"],
	"chair": [Vector3(5.60, 8.22, -4.50), "chair", 0.0, "의자를 끄는 소리"],
	"closet": [Vector3(4.75, 8.22, -4.00), "wood_open", -1.0, "옷장 문이 열리는 소리"],
	"bath": [Vector3(5.05, 8.22, -1.70), "wood_open", 0.0, "욕실 문이 열리는 소리"],
}
# 내가 물건을 둔 자리로 곧장 간다
func rummage(spot: String) -> void:
	var k := spot.rstrip("12")
	var q: Array = BY[k]
	await lord.steps([q[0]], 0.82)
	await wait(0.7)
	if k == "closet":
		sfx.play("latch", 0.0, q[0] + Vector3(-0.6, 1.0, 0), "Wall")
		await wait(0.4)
	sfx.play(q[1], q[2], q[0] + Vector3(0, 0.9, 0), "Wall")
	hear(q[3], 2.6)
	await wait(1.3)
	if k == "closet":
		sfx.play("coats", -3.0, q[0] + Vector3(-0.8, 1.1, 0), "Wall")
	elif k == "bath":
		await lord.steps([Vector3(4.2, 8.22, -1.5)], 0.86)
	await wait(1.3)

# 열어 본 문은 닫지 않고 간다. 욕실은 불까지 켜져 있다
func left_open(spot: String) -> void:
	match behind_door(spot):
		"closet": closet_open(true, true)
		"bath": bath.open(true)

# 집주인이 쓰고 다른 데 두고 간 물건. 내가 어디에 뒀는지 기억해야 알아차린다
var shifted := {}                              # {id, was}
func shift(id: String, to: Array) -> void:
	if lost(id):
		return
	var was := spot_of(id)
	var free_ := free_spots(id).filter(func(s): return s != was)
	for s in to + free_:
		if s in free_ and behind_door(s) == "":
			shifted = {"id": id, "was": was}
			put_to(id, s)
			var it := item(id)
			var ns := nodes_of(it)
			for i in ns.size():
				(ns[i] as Node3D).global_transform = rest_at(it, i, s)
			g.note("[옮겨짐] %s: %s → %s" % [it[1], PUTS[was][2], PUTS[s][2]])
			return

# 있는 것을 적으면 그것도 정말 없어진다. 없어진 다음에는 나도 그것을 잊는다
func lose(id: String) -> void:
	if lost(id):
		return
	var l: Array = g.save.get("lost", []).duplicate()
	l.append(id)
	g.save["lost"] = l
	for n in nodes_of(item(id)):
		(n as Node3D).visible = false
	g.unspot("it:" + id)
	if shifted.get("id", "") == id:
		g.unspot("it:gap")
	g.note("[잃음] " + String(item(id)[1]))
	await said("lose_me1" if l.size() == 1 else "lose_me2", 0.2)

# 적을 것: {id, at, label, say 누르면 하는 생각, opts [[단추, 적히는 글, 값]]}. 값이 ""이면 모자람
# same이 있으면 그대로 있는 물건이다. 처음 볼 때는 그대로라고 말하고, 그래도 다시 누르면 장부를 편다 [확정 2026-12-25]
# 끝나면 고른 값을 돌려준다. 아무것도 적지 않고 걸면 "none"
var found := {}

func look_for(t: String, it: Array, guide := "", keep := "") -> String:
	beat = "search"
	for q in it:
		g.spot("it:" + q["id"], q["at"], q["label"], q.get("reach", 1.9), 0.13)
		if q.has("in"):
			g.spots["it:" + q["id"]]["in"] = q["in"]
		if q.has("spot"):
			behind("it:" + q["id"], q["spot"])
	g.spot("skip", hang_at, "안 적고 장부 걸기", 1.7, 0.14)
	g.spots["skip"]["in"] = "room402"
	task(t, [], guide)
	var t0: float = hud.clock
	var asked := false
	var out := ""
	var had := rows.size()          # 앞선 밤에 적은 줄은 세지 않는다
	var miss := had
	while out == "":
		await tick()
		if g.goals.is_empty() and hud.clock - t0 > 40.0:          # 한참 못 찾으면 없어진 데를 알려 준다
			g.goals = it.filter(func(q): return q.get("opts", []).any(func(o): return o[2] != "")).map(func(q): return "it:" + q["id"])
			g.goal_at = hud.clock
		if did.has("skip"):
			did.erase("skip")
			if asked:
				out = "none"
				break
			asked = true
			await said("hang_me1", 0.2)
			continue
		for q in it:
			var id: String = "it:" + q["id"]
			if not did.has(id):
				continue
			did.erase(id)
			if q.has("same") and not found.has(id):
				found[id] = true
				await said(q["same"], 0.15)
				if g.spots.has(id) and q["id"] != "photo":
					g.spots[id]["label"] = q["opts"][0][0]
				if q["id"] == shifted.get("id", ""):          # 옮겨 둔 것을 찾았다. 빈자리는 이제 볼 일이 없다
					g.unspot("it:gap")
				break
			if q["id"] == "photo" and q.has("same"):          # 가족사진은 적지 않는다
				await said("same_photo_no", 0.15)
				break
			for s in q.get("say", []):
				if not found.has(s):
					found[s] = true
					if String(s).begins_with("@"):          # @이면 글을 읽는다
						await call(String(s).substr(1))
					else:
						await said(s, 0.15)
			if not q.get("opts", []).is_empty():
				out = await write_(q["opts"])
				if out == "" and rows.size() > miss:            # 있는 것을 적었다. 그것도 없어진다
					miss = rows.size()
					if q.has("lose"):
						await lose(q["lose"])
					if miss - had >= 2 and g.zone_at(g.feet) == "room402":
						outside(miss - had)
			break
	for q in it:
		g.unspot("it:" + q["id"])
	g.unspot("skip")
	beat = "written"
	done()
	g.note("[적음] " + out)
	return out

# 오늘 그대로 있는 물건들. skip은 따로 다루는 것
func same_items(skip: Array, in_ := "") -> Array:
	var out := []
	for q in ITEMS:
		if q[0] in skip or lost(q[0]):
			continue
		var n: String = "컵" if q[0] == "cups" else q[1]
		var d := {"id": q[0], "at": put_at(q[0])[0], "spot": spot_of(q[0]), "label": n + " 보기", "same": "same_" + q[0], "opts": [[n + " 적기", n, ""]], "lose": q[0]}
		if q[0] == shifted.get("id", ""):          # 내가 둔 데가 아닌 데 있다. 원래 둔 자리는 비어 있다
			d["same"] = "moved_" + q[0]
			var e := {"id": "gap", "at": PUTS[shifted["was"]][0] + Vector3(0, 0.05, 0), "spot": shifted["was"], "label": "빈자리 보기", "same": "gap_" + q[0], "opts": d["opts"], "lose": q[0]}
			if in_ != "":
				e["in"] = in_
			out.append(e)
		if q[0] == "photo":
			d["same"] = "same_photo3" if day_ < 2 else ("same_photo1" if paid("mom") else "same_photo")
		if in_ != "":
			d["in"] = in_
		out.append(d)
	return out

# 틀린 것을 자꾸 적으면 문밖에 누가 와서 섰다가 간다. 겁만 준다. 적을수록 가까이 온다
var _out_on := false
func outside(n: int) -> void:
	if _out_on:
		return
	_out_on = true
	await wait(1.6)
	hear("복도에서 나는 발소리", 2.4)
	var to := 5.8 if n >= 3 else 4.2
	var x := 0.2
	while x < to:
		sfx.play("step_shoe", -8.0 + 3.0 * x / to, Vector3(x, 8.1, 1.1), "Wall")
		x += 0.62
		await wait(0.74)
	if n >= 3:
		await wait(1.2)
		hear("문밖에서 멈춘 발소리", 2.4)
		if n >= 4:
			sfx.play("steel_lock", -13.0, KNOB, "Wall")          # 문고리를 한 번 건드린다
	await wait(3.4)
	while x > 0.2:
		sfx.play("step_shoe", -8.0 + 3.0 * x / to, Vector3(x, 8.1, 1.1), "Wall")
		x -= 0.62
		await wait(0.70)
	_out_on = false

# 장부를 펴서 고른 것을 적는다
func write_(opts: Array) -> String:
	sfx.play("paper", -5.0)
	hud.paper = {"kind": "ledger", "a": 0.0, "rows": rows, "opts": opts, "choose": false}
	await slide(0.0, 1.0, 0.4, func(k): hud.paper["a"] = k)
	hud.paper["choose"] = true
	g.note("[장부] " + " / ".join(opts.map(func(o): return o[0])))
	var i: Variant = await hud.chose
	hud.paper["choose"] = false
	var v := ""
	if i is int and i >= 0:
		v = opts[i][2]
		await put_down(opts[i][1], v != "")
		if v != "" and after_do.is_valid():
			await after_do.call(v)
			after_do = Callable()
		if v != "" and hud.paper.has("rows"):
			for s in after:
				await said(s, 0.3)
			after = []
	sfx.play("paper", -8.0)
	await slide(1.0, 0.0, 0.3, func(k): hud.paper["a"] = k)
	hud.paper = {}
	return v

var after: Array = []                          # 적고 나서 드는 생각
var after_do := Callable()                     # 적은 장부가 펼쳐져 있는 동안 벌어지는 일. 적은 값을 받는다

func put_down(t: String, right: bool, stamp := "모자람.") -> void:
	var today: String = DAYS[day_ - 1]
	var r := {"d": "" if rows.any(func(q): return q["d"] == today) else today, "t": t, "k": 0.0, "s": stamp, "sk": 0.0}
	rows.append(r)
	sfx.play("pen", -5.0)
	await slide(0.0, 1.0, 0.25 + 0.16 * t.length(), func(k): r["k"] = k)
	await wait(0.6)
	if not right:
		sfx.play("stamp", -6.0)
		r["sk"] = 1.0
		g.note("[도장] " + stamp)
		await wait(1.4)

# 오늘 적은 것을 저장한다. 도장은 밤사이 찍힌다
func keep_rows(stamp := "영수함.") -> void:
	var out := []
	for r in rows:
		var q: Dictionary = r.duplicate()
		q["k"] = 1.0
		if float(q["sk"]) < 1.0:
			q["s"] = stamp
			q["sk"] = 1.0
		out.append(q)
	g.save["ledger"] = out

func load_rows() -> void:
	rows = []
	for q in g.save.get("ledger", []):
		rows.append(q.duplicate() if q is Dictionary else {"d": q[0], "t": q[1], "k": 1.0, "s": "영수함.", "sk": 1.0})

# 확인하려고 중간부터 시작하면 앞날의 줄을 채워 둔다
func past_rows(day: int) -> void:
	load_rows()
	var t := ["파란 컵", "아빠", "403호", "색깔" if paid("color") else "엄마", "" if paid("noname") else "이설", "문정훈"]
	for i in range(rows.filter(func(q): return q["d"] != "").size(), day - 1):
		rows.append({"d": DAYS[i], "t": t[i], "k": 1.0, "s": "감사합니다." if i == 5 else "영수함.", "sk": 1.0})
	g.save["ledger"] = rows.map(func(q): return q.duplicate())

func finish_night(v: String, out: String) -> void:
	if v == "none":                                # 아무것도 적지 않고 걸었다: 빈방
		g.note("[안 적고 걸었다]")
		g.save["retry"] = g.save.get("at", "")
		g.save["hung"] = day_
		await hang_up()
		await sleep_(false)
		g.jump = "end3"
		return
	keep_rows()
	await hang_up()
	await sleep_()
	if out != "":
		g.save[out] = true

# ================= 집주인이 비친 철문 =================
var mirror: Mirror

func shine(x := 5.80) -> void:
	mirror = Mirror.new()
	made.append(mirror)
	mirror.setup(g, Vector3(x, 9.13, 0.034), Vector2(0.86, 1.98))

func ghost(k: String, p: Vector3, yaw: float) -> Person:
	var q: Person = await g.bring(k, p, yaw)
	q.solid = false
	q.follow = false
	q.set_layer(g.MIRROR)
	return q


func add(n: String, xf: Transform3D, layer: int) -> Node3D:
	var o: Node3D = g.prop(n)
	g.add_child(o)
	g.layers(o, layer)
	o.global_transform = xf
	made.append(o)
	return o

func lamp(d: Dictionary, mask: int) -> Light3D:
	var l := Lamps.make(d)
	l.light_cull_mask = mask
	l.light_specular = 0.0
	g.place.add_child(l)
	made.append(l)
	return l

# 창으로 드는 바깥 빛. 방의 것은 늘 있고, 복도의 것은 불이 꺼지면 눈에 들어온다
func moon() -> void:
	lamp({"type": "spot", "color": "#93a9d6", "energy": 7.0, "pos": [5.10, 10.35, -6.95], "target": [5.05, 8.22, -4.6], "shadow": false, "range": 5.5, "decay": 1.1, "angle": 0.85, "penumbra": 1.0}, 4 | LIT)
	for p in [[2.5, 9.7, 6.2], [7.0, 9.7, 6.2]]:
		var l := lamp({"type": "omni", "color": "#8ea6d4", "energy": 4.4, "pos": p, "shadow": false, "range": 9.0, "decay": 0.8}, 1 | 8)
		night_lamps.append([l, l.light_energy])
		l.light_energy = 0.0

func glow(prefix: String, k: float) -> void:
	for m in g.place.mats(prefix):
		if not m.has_meta("e0"):
			m.set_meta("e0", m.get_shader_parameter("emission_energy"))
		m.set_shader_parameter("emission_energy", float(m.get_meta("e0")) * k)

func far_dim(n: int, k: float) -> void:
	for q in far_lamps:
		if q[2] == n:
			q[0].light_energy = q[1] * k

# 복도에 나와 선 사람들. 아래층 사람은 멀리서 뒷모습으로 보인다
func neighbours() -> void:
	isul = await g.bring("isul", g.place.sole(Vector3(2.35, 8.1, 0.64)), 0.0)
	isul.follow = false
	isul.eyes_on = Vector3(2.35, 9.45, 0.0)
	isul.feel({"mouth_down": 0.25})
	isul.reach("L", 1.0, Vector3(0.025, 0.95, 0.13))
	isul.reach("R", 1.0, Vector3(-0.030, 0.97, 0.155))
	taeo = await g.bring("taeo", g.place.sole(Vector3(9.25, 8.1, 0.64)), 0.45)
	taeo.follow = false
	taeo.eyes_on = Vector3(9.25, 9.45, 0.0)      # 저마다 제 문을 본다
	taeo.reach("L", 0.0)
	taeo.reach("R", 0.0)
	taeo.held = null
	taeo.feel({"smile": 0.7, "eye_joy": 0.3})
	if day_ >= 3:                                # 셋째 밤부터 복도에 태오가 없다
		g.send_off(taeo)
	others = []
	if day_ < 6:
		var moon_: Person = await g.bring("moon", g.place.sole(Vector3(5.8, 5.4, 0.64)), 0.0)
		moon_.follow = false
		others = [moon_]
	for q in [["halme", Vector3(2.35, 5.4, 5.96), "304"], ["ajeo", Vector3(9.25, 5.4, 5.96), "306"], ["chung", Vector3(5.8, 2.7, 5.96), "205"]]:
		if q[2] in GONE.get(day_, []):           # 문이 없어진 집에서는 아무도 나오지 않는다
			continue
		var p: Person = await g.bring(q[0], g.place.sole(q[1]), PI)
		p.follow = false
		p.solid = false
		p.wave = 0.0
		p.reach("R", 0.0)
		p.reach("L", 0.0)
		p.feel({})
		others.append(p)
		# 그 사람이 마주 선 문 위의 불. 문과 벽이 밝아서 뒷모습이 드러난다
		var n := int(round((q[1] as Vector3).y / 2.7)) + 1
		var at: Vector3 = (q[1] as Vector3) + Vector3(0.0, 2.15, 0.25)
		var l := lamp({"type": "omni", "color": "#cfe0b4", "energy": 9.0, "pos": [at.x, at.y, at.z], "shadow": false, "range": 3.0, "decay": 1.0}, 1 | 8)
		far_lamps.append([l, l.light_energy, n])

func _light_loop() -> void:
	g.spot("light", SWITCH, "불 켜기", 1.5, 0.1, 6.0)
	g.spots["light"]["in"] = "room402"
	while g.spots.has("light"):
		if did.has("light"):
			did.erase("light")
			set_room(not room_on)
			sfx.play("switch", -12.0, SWITCH)
		await tick()

func set_room(on: bool) -> void:
	room_on = on
	room_light(on)
	glow("GLOW_PEEP_402", 1.0 if on else 0.0)
	if g.spots.has("light"):
		g.spots["light"]["label"] = "불 끄기" if on else "불 켜기"

func _all_out() -> void:
	var on := 0.0
	while beat == "corridor" and on < 0.6:
		var z: float = g.feet.z
		var yes := z > 0.45 and [isul, taeo].any(func(p): return in_view(p.at + Vector3.UP * 1.2, 0.5))
		yes = yes or (z > 1.2 and others.slice(1).any(func(p): return in_view(p.at + Vector3.UP, 0.4)))
		on = on + 1.0 / 30.0 if yes else 0.0
		await wait(1.0 / 30.0)
	if on >= 0.6:
		seen_out = true
		say("night1_me2")

func in_view(p: Vector3, a: float) -> bool:
	return (-g.cam.global_basis.z).angle_to(p - g.cam.global_position) < a

# 자리에 선다. 고개는 돌릴 수 있어도 뒤로 돌아설 수는 없다
func stand(at_ := STAND) -> void:
	var from := me()
	var to: Vector3 = g.place.ground(at_) + Vector3(0, g.EYE, 0)
	g.seat = {"at": from}
	g.lead(DOOR, 0.6)
	sfx.play("step_shoe", -21.0, null, "Hall")
	await slide(0.0, 1.0, 1.1, func(k): g.seat["at"] = from.lerp(to, k))
	set_stand(at_)
	await wait(0.4)
	g.unlead()

func set_stand(at_ := STAND) -> void:
	g.feet = g.place.ground(at_)
	g.eye_y = g.feet.y
	g.seat = {"at": g.feet + Vector3(0, g.EYE, 0), "yaw": 0.0, "lim": LOOK, "lo": -1.25, "hi": 0.6, "hold": true}

func floor_off(n: int) -> void:
	var tag := "f%d" % n
	sfx.play("lamp_off", -12.0 + n * 1.5, Vector3(5.8, (n - 1) * 2.7 + 2.4, 2.2), "Hall" if n == 4 else "Deep", 0.92)
	if n == 1:
		hear("아래층에서 불이 꺼지는 소리", 2.4)
	g.place.dim(tag, 0.22)
	far_dim(n, 0.22)
	glow("GLOW_" + tag, 0.25)
	await wait(0.09)
	g.place.dim(tag, 0.0)
	far_dim(n, 0.0)
	glow("GLOW_" + tag, 0.0)
	glow("GLOW_PEEP_%d" % n, 0.0)
	if n == 4:
		g.hall_dark = 1.0
	else:
		g.hall_dark = 0.12 * n
	g._mood(true)

func floor_on(n: int) -> void:
	var tag := "f%d" % n
	sfx.play("lamp_off", -13.0 + n * 1.5, Vector3(5.8, (n - 1) * 2.7 + 2.4, 2.2), "Hall" if n == 4 else "Deep")
	g.place.dim(tag, 1.0)
	far_dim(n, 1.0)
	glow("GLOW_" + tag, 1.0)
	glow("GLOW_PEEP_%d" % n, 1.0)
	glow("GLOW_PEEP_402", 0.0)

# 뒤를 보려고 하면 한 번 말한다
var mute_push := false                         # 옆을 보라고 이끄는 동안에는 말하지 않는다
func _push_loop() -> void:
	var here: Variant = g.seat
	var told := false
	while g.seat == here and here != null and beat != "bell":
		var p := float(here.get("push", 0.0))
		if at_back and not turning and p > 1.5:
			here["push"] = 0.0
			here["give"] = 0.0
			await turned(float(here.get("side", 1.0)))
			continue
		if not at_back and not told and not mute_push and p > 1.6:
			told = true
			p = 0.0
			say("hour_me2")
		here["push"] = maxf(0.0, p - g.dt * 0.25)
		here["give"] = move_toward(float(here.get("give", 0.0)), 0.45 * minf(1.0, p / 1.5) if at_back and not turning else 0.0, g.dt * 0.6)
		await tick()

# ================= 돌아보면 =================
# 계약서에 돌아보지 않는다고 적혀 있다. 그것이 내 등 뒤에 와 있는 동안(at_back) 고개를 끝까지 돌리면 정말로 돌아본다.
# 처음에는 큰 손이 내 고개를 문 쪽으로 돌려 놓는다. 같은 밤에 또 돌아보면 붙잡혀서 그 세 시로 되돌아간다
var at_back := false
var turning := false
static var looked := 0                         # 이 밤에 돌아본 횟수
var back_to := 1                               # 붙잡히면 되돌아가는 토막

# 돌아보는 동안에는 이야기가 기다린다
func settled() -> void:
	at_back = false
	await until(func(): return not turning)

func turned(side: float) -> void:
	turning = true
	looked += 1
	var first := looked < 2
	g.note("돌아봄 %d" % looked)
	mind.clear()
	hud.line_c = {}                            # 부르던 목소리도 뚝 끊긴다
	await loom(g.feet + Vector3(-0.46 * side, 0, 0.88), g.feet + Vector3(-0.24 * side, 0, 0.56), 0.55 if first else 1.0)
	if not first:
		await wait(0.5)
		sfx.play("keys", -14.0, g.feet + Vector3(0, 1.0, 0.6), "Hall")
		hear("열쇠 꾸러미 소리", 2.0)
		await wait(2.4)
		taken = true
		g.again("%s.%d" % [g.save.get("at", ""), back_to])
		await until(func(): return false)
	g.lead(DOOR, 0.2)
	await wait(0.9)
	g.unlead()
	# 눈앞이 다시 밝아지면 큰 두 손이 아직 내 얼굴 양옆에 있다
	hands_on(true)
	await fade(0.0, 0.7)
	await wait(1.5)
	say("back_me1")
	await hands_on(false)
	sfx.cut_air(false, 4.0)
	turning = false

# from에 선 까만 덩어리를 보게 되고, 그것이 두 손을 들고 near_까지 다가와 눈앞을 덮는다
func loom(from: Vector3, near_: Vector3, hold: float, where := "바로 뒤") -> void:
	var soft: bool = hud.soft
	var q := await big("lord#3")
	Lord.rim(1.75)
	q.put(from, atan2(from.x - g.feet.x, from.z - g.feet.z))
	q.stoop = 0.35
	q.eyes_on = me
	q.reach("L", 1.0, Vector3(0.34, 1.30, 0.40))
	q.reach("R", 1.0, Vector3(-0.34, 1.30, 0.40))
	sfx.cut_air(true, 0.05)
	sfx.play("coats", -9.0 if not soft else -17.0, from + Vector3(0, 1.5, 0), "Hall")
	g.lead(func(): return q.at + Vector3(0, 1.86, 0), 0.34 if not soft else 0.8)
	await wait(0.42)
	hear(where + "에서 옷자락이 스치는 소리", 2.4)
	if not soft:
		sfx.play("gasp", -13.0)
		g.shake = 0.5
	await wait(hold)
	# 두 손을 들고 허리를 굽혀 다가온다
	q.reach("L", 1.0, Vector3(0.28, 1.58, 0.62))
	q.reach("R", 1.0, Vector3(-0.28, 1.58, 0.62))
	slide(0.35, 0.80, 0.9, func(k): q.stoop = k)
	slide(0.0, 1.0, 0.9, func(k): q.at = from.lerp(near_, k))
	await wait(0.45)
	sfx.play("coats_by", -8.0 if not soft else -16.0, near_ + Vector3(0, 1.5, 0), "Hall")
	await fade(1.0, 0.42)
	g.send_off(q)
	Lord.rim(1.0)

static var taken := false                      # 붙잡혔다가 되돌아온 참이다

# 갑자기 나타날 때 멈칫하지 않게 화면이 까만 동안 읽어 둔다
func wake_lord() -> void:
	for k in ["lord#3", "lord#4"]:
		g.send_off(await big(k))

# 까만 덩어리로만 보이는 집주인을 하나 더 세운다 (k: "lord#3")
func big(k: String) -> Person:
	var q: Person = await g.bring(k, g.place.sole(g.feet), 0.0)
	q.solid = false
	q.follow = false
	q.set_layer(g.DARK)
	Lord.black(q)
	Lord.shod(q)
	q.scale = Vector3.ONE * 1.12
	return q

# 등 뒤에 붙어 서서 두 손을 내 얼굴 양옆으로 내민다. 끄면 손을 거두고 물러난다
func hands_on(on: bool, sec := 1.0) -> void:
	if on:
		var q := await big("lord#4")
		q.put(g.feet + Vector3(0, 0, 0.36), 0.0)
		q.stoop = 0.3
		cup(q, 0.6)
		slide(0.6, 1.0, sec, func(k): cup(q, k))
		return
	var h: Person = g.folk.get("lord#4")
	if h == null or not h in g.cast:
		return
	for s in ["L", "R"]:
		h.reach(s, 0.0)
	var a := h.at
	await slide(0.0, 1.0, sec, func(k): h.at = a + Vector3(0, 0.04 * k, 0.30 * k))
	g.send_off(h)

# 두 손을 앞사람의 얼굴 양옆으로 내민다. k: 내민 만큼
func cup(q: Person, k: float) -> void:
	for s in [["L", 1.0], ["R", -1.0]]:
		q.hand_to[s[0]] = [Vector3(0, 1, -0.25), Vector3(s[1], 0, 0), 0.25]
		q.arm[s[0]] = [k, k, Vector3(0.17 * s[1], 1.30, 0.72)]

# 계단으로 가던 발소리가 내 등 바로 뒤에서 멈춘다. 방에서 가져간 사람의 목소리로 나를 부른다
func lure(who: String, ids: Array, thought := "") -> void:
	await lord.steps([Vector3(5.45, 8.1, HALL)], 0.80)
	at_back = true
	sfx.cut_air(true, 0.8)
	await wait(1.8)
	sfx.play("breath0", -15.0, Vector3(5.6, 9.9, 1.15), "Hall", 0.72)
	await wait(1.3)
	for i in ids.size():
		await until(func(): return not turning)
		sfx.play("breath1", -13.0, Vector3(5.6, 9.8, 1.10), "Hall", 0.80)
		await aside(ids[i], Vector3(5.6, 9.8, 1.10), 1.5)
		if i == 0 and thought != "":
			say(thought)
			await wait(2.6)
	g.note("부르는 소리 끝 " + who)
	await wait(2.4)
	await settled()
	sfx.play("coats", -14.0, Vector3(5.4, 9.2, 1.2), "Hall")
	sfx.cut_air(false, 4.0)
	await wait(1.0)

func shut_door(at: Vector3, bus: String, db: float) -> void:
	sfx.play("steel_shut", db, at, bus)

# 옷자락에 밀려 몸이 조금 흔들린다
func brush() -> void:
	await wait(0.9)
	var a: Vector3 = g.seat["at"]
	await slide(0.0, 1.0, 0.7, func(k): g.seat["at"] = a + Vector3(-0.045 * k, -0.008 * k, 0))
	await slide(1.0, 0.0, 1.3, func(k): g.seat["at"] = a + Vector3(-0.045 * k, -0.008 * k, 0))

# 걷는 바닥이 없는 문간까지 곧게 걷는다
func march(to: Array, sp: float) -> void:
	var w := PackedVector3Array([lord.body.at])
	w.append_array(PackedVector3Array(to))
	lord.body.speed = sp
	lord.body.turn_to = null
	lord.body.way = w
	await until(func(): return lord.body == null or not lord.body.walking())

func under(on: bool) -> void:
	glow("GLOW_PEEP_402", 1.0 if on else 0.0)
	if strip == null:
		strip = _slab(Vector3(5.80, 8.117, 0.012), Vector2(0.84, 0.05), Color(1.0, 0.80, 0.50))
		strip_lamp = lamp({"type": "omni", "color": "#ffcf96", "energy": 0.85, "pos": [5.80, 8.15, 0.12], "shadow": false, "range": 0.95, "decay": 1.2}, 1 | 8)
		for i in 2:
			shade.append(_slab(Vector3(5.8, 8.1185, 0.014), Vector2(0.12, 0.06), Color(0.01, 0.008, 0.006)))
			shade[i].visible = false
	strip.visible = on
	strip_lamp.visible = on

func _slab(p: Vector3, size: Vector2, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = size
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = c
	q.material = mt
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.place.add_child(m)
	m.global_position = p
	made.append(m)
	return m

# 문 밑으로 보이는 두 발의 그림자가 a에서 b로 옮겨 가 사라진다
func shadow(a: float, b: float, sec: float) -> void:
	for i in 2:
		shade[i].visible = true
	await slide(0.0, 1.0, sec, func(k):
		for i in 2:
			shade[i].position.x = lerpf(a, b, k) + (0.11 if i else -0.11) + 0.03 * sin(k * 9.0 + i * PI))
	for i in 2:
		shade[i].visible = false

# 장부를 거는 바깥 문고리. 방 안에서 문이 닫혀 있으면 안쪽 손잡이를 가리킨다
func hang_at() -> Vector3:
	return door402.on_leaf(KNOB) if door402.want > 0.0 or g.feet.z > 0.0 else Vector3(6.17, 9.1, -0.06)

# 바깥 문고리에 건다. 문을 닫고 방 안에 있으면 조금 열고 걸고 닫는다. 문이 열려 있거나 복도에 나와 있으면 그대로 건다
func hang_up() -> void:
	beat = "hang"
	if not g.spots.has("402"):
		room_door()
	g.spot("hang", hang_at, "장부 걸기", 1.8, 0.16, 9.0)
	task("장부를 바깥 문고리에 걸기", ["hang"])
	await press("hang")
	g.unspot("hang")
	done()
	g.spots["402"]["lock"] = true
	var inside: bool = door402.want == 0.0 and g.feet.z < 0.0
	if inside:
		door402.sec = 1.8
		door402.open()
		await wait(0.8)
	g.drop()
	g.layers(ledger_book, 1)
	var from := ledger_book.global_transform
	await slide(0.0, 1.0, 0.5, func(k): ledger_book.global_transform = from.interpolate_with(door402.turned() * LEDGER_ON, k))
	door402.leaves.append([ledger_book, LEDGER_ON])
	sfx.play("paper", -12.0)
	await wait(0.3)
	if inside:
		door402.shut()
		await until(func(): return door402.k == 0.0)
		door402.sec = 1.3
	g.spots["402"]["lock"] = false
	await wait(0.4)

# 방으로 들어가 문을 닫을 때까지
func close_up() -> void:
	var was := ""
	var in_ := false
	while true:
		# 스위치 앞은 문 바로 안쪽이다. 문이 닫혀 있으면 거기 서 있어도 방 안이고, 한번 들어왔으면 문턱을 넘어야 나간 것이다
		in_ = g.zone_at(g.feet) == "room402" and (in_ or g.feet.z < -0.5 or door402.k == 0.0)
		if in_ and door402.want == 0.0:
			break
		if not g.spots.has("402"):
			room_door()
		var now := "close" if in_ else ("in" if door402.want > 0.0 else "open")
		if now != was:
			was = now
			g.unspot("in")
			if now == "in":
				g.spot("in", Vector3(5.8, 9.2, -1.6), "", 0.0, 0.1, 9.0)
			task("문 닫기" if in_ else "방으로 들어가기", ["in" if now == "in" else "402"])
		await tick()
	g.unspot("in")
	if was != "":
		done()
	g.place.find("MY_SHOES").visible = true

func sleep_(stamp := true) -> void:
	beat = "sleep"
	# 문이 닫히고 불이 꺼져야 잔다. 그사이 문을 다시 열거나 불을 다시 켜도 된다
	while true:
		await close_up()
		if not room_on:
			break
		task("불 끄고 자기", ["light"])
		await until(func(): return not room_on or door402.want > 0.0)
	done()
	g.unspot("light")
	g.unspot("402")
	sensor_auto = false
	sensor(false)
	sfx.bed({"wind": -20.0}, 2.0)
	sfx.hush_near()
	await wait(3.4)
	if not stamp:
		await wait(1.0)
		g.free = false
		return
	# 문밖에서 장부에 도장을 찍는다. 아침에 보면 '영수함.'이다
	sfx.play("stamp", -9.0, KNOB + Vector3(0, -0.2, 0.2), "Wall")
	hear("문밖에서 도장 찍는 소리", 2.4)
	await wait(2.2)
	g.free = false

func ending() -> void:
	await fade(1.0, 1.2)
	await minded()
	clear_made()
	g.leave()
	sfx.bed({}, 1.5)
	await wait(0.8)

func clear_made() -> void:
	for p in g.cast:
		p.held = null
	for n in made:
		if is_instance_valid(n):
			n.queue_free()
	made.clear()
	day_lamps.clear()
	night_lamps.clear()
	far_lamps.clear()
	shade.clear()
	strip = null
	mirror = null
	note_ = null
	g.hall_dark = 0.0
	g.box = null
	if g.place and g.place.key == "villa":
		var c: Node3D = g.place.find("CHAIR_B")
		if c.has_meta("at0"):
			c.global_transform = c.get_meta("at0")
