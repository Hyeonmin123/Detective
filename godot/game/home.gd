# 무상빌라의 살림: 402호의 불과 문, 방에 놓은 물건. 빌라에서 벌어지는 장면은 모두 이것을 바탕으로 한다
class_name Home
extends Act

const LIT := 16                       # 402호 안의 사람과 물건 (place.gd의 겹)
const CLOCKS := ["CLOCK0", "CLOCK1", "CLOCK2", "CLOCK3", "CLOCK4", "CLOCK5", "IT_CLOCK"]
var taeo: Person
var door402: Door

# 이 장면이 벌어지는 시각 [시, 분]
func time_now() -> Array:
	return [23, 52]

func me() -> Vector3:
	return g.eye()

func near(p: Vector3, d: float) -> bool:
	return Vector2(g.feet.x - p.x, g.feet.z - p.z).length() < d and absf(g.feet.y - p.y) < 1.2

# 눌러서 여닫는 문. 열려 있으면 손잡이를 눌러 닫는다. 장면이 잠깐 못 쓰게 하려면 spots[id]["lock"]을 켠다
func _door_loop(d: Door, id: String) -> void:
	while g.doors.has(d.id) and g.doors[d.id] == d:
		if g.spots.has(id):
			var q: Dictionary = g.spots[id]
			if not q.has("home"):                       # 닫혀 있을 때의 손잡이 자리와 이름
				q["home"] = [g.spot_at(id), q["label"], q["reach"]]
			var is_open := d.want > 0.0
			if did.has(id):
				did.erase(id)
				if is_open:
					d.shut()
				else:
					d.open()
				is_open = not is_open
			var at_: Vector3 = q["home"][0]
			if id == "402" and (g.spots.has("hang") or g.spots.has("skip")):      # 장부 거는 자리와 겹치지 않게
				at_.x = 5.62
			q["at"] = d.on_leaf(at_)
			q["label"] = "문 닫기" if is_open else q["home"][1]
			q["reach"] = maxf(float(q["home"][2]), 1.95) if is_open else q["home"][2]
			q["on"] = not q.get("lock", false) and not (is_open and d.blocked())
		await tick()

# 지금은 열 일이 없는 문. 지나갈 수 없고, 잡아당기면 덜컥거리기만 한다. 같은 이름으로 문이나 자리를 달면 저절로 물러난다
func locked(id: String, p: Vector3, a := Vector3.INF, b := Vector3.INF, snd := "steel_lock") -> void:
	if a != Vector3.INF:
		g.place.gate(id, true, a, b)
	g.spot(id, p, "문 열기", 1.6, 0.18, 9.0)
	_locked_loop(id, g.spots[id], snd)

func _locked_loop(id: String, q: Dictionary, snd: String) -> void:
	while g.spots.get(id) == q:
		if did.has(id):
			did.erase(id)
			sfx.play(snd, -12.0, q["at"], "Hall" if g.place.key == "villa" else "")
			hear("문이 잠겨 있다", 2.0)
		await tick()

# ================= 집집의 문 =================
func leaf(no: String) -> Array:                # 바깥에서 보이는 문짝과 방 안에서 보이는 문짝
	return ["DOOR_" + no] + ([no + ":LEAF"] if g.place.has(no + ":LEAF") else [])

# 자기 문을 열고 말없이 들어간다
func go_in(p: Person, no: String, hinge: float, x: float, late: float) -> void:
	await wait(late)
	for s in ["L", "R"]:
		p.reach(s, 0.0)
	p.eyes_on = null
	p.solid = false
	var d: Door = g.door(no, leaf(no), Vector3(hinge, 8.1, -0.03), Vector3(0.88, 0, 0), -1.35)
	d.sec = 1.1
	d.snd_open = "steel_open"
	d.snd_shut = "steel_shut"
	d.bus = "Hall"
	d.db = -15.0
	behind(no, d)
	await p.go(g.place.ground(Vector3(x + 0.42, 8.1, 0.98)), 0.7, 0.5)
	d.open()
	await wait(1.0)
	p.way = PackedVector3Array([p.at, Vector3(x + 0.05, p.at.y, 0.35), Vector3(x, p.at.y, -0.62)])
	p.speed = 0.75
	await until(func(): return not p.walking() or not p in g.cast, 6.0)
	d.shut()
	await until(func(): return d.k == 0.0, 3.0)       # 문이 다 닫힌 다음에 치운다
	if p in g.cast:
		g.send_off(p)
	await wait(0.3)

# 문이 열릴 옆집의 방을 화면이 까말 때 미리 붙여 둔다
func neighbours() -> void:
	for no in ["401", "403"]:
		if not g.place.parts.has("room" + no):
			g.place.join(no, await g.fetch("res://se/place/room%s.glb" % no))
			(g.place.parts["room" + no] as Node3D).visible = false

# 옆집 문이 열려 있는 동안 그 집의 방을 보인다. 방이 없으면 문틈으로 바깥이 비친다
func behind(no: String, d: Door) -> void:
	if not Place.ROOMS.has(no):
		return
	var pl: Place = g.place
	if not pl.parts.has("room" + no):
		var n: Node3D = await g.fetch("res://se/place/room%s.glb" % no)
		if g.place != pl:
			return
		pl.join(no, n)
		(pl.parts["room" + no] as Node3D).visible = false
	var r: Node3D = pl.parts["room" + no]
	while g.place == pl and g.doors.get(no) == d and not r.get_meta("always", false):      # always: 이 장면에서 늘 보이는 방
		var on := d.k > 0.0 or d.want > 0.0
		if on != r.visible:
			r.visible = on
			g.note("[옆집] %s %s" % [no, "보임" if on else "가림"])
		await tick()
	if is_instance_valid(r) and not r.get_meta("always", false) and (g.place != pl or not g.doors.has(no)):
		r.visible = false

# 관리인이 계단을 다 내려가 관리실로 들어가고 문이 닫힌다. 멀리 있거나 등지고 있어도 똑같이 한다
func bae_home(b: Person) -> void:
	b.eyes_on = null
	b.solid = false
	b.speed = 1.05
	await b.go(g.place.ground(Vector3(9.30, 0.0, 0.95)), 1.05, 0.0)
	if not b in g.cast:
		return
	var lf := swing("DOOR_OFFICE", Vector3(8.83, 0, -0.03), -1.75)
	sfx.play("wood_open", -12.0, Vector3(9.3, 1.0, 0.0), "Hall")
	await slide(0.0, 1.0, 0.9, lf)
	b.way = PackedVector3Array([b.at, Vector3(9.28, b.at.y, 0.30), Vector3(9.25, b.at.y, -0.95)])
	b.speed = 0.85
	await until(func(): return not b.walking() or not b in g.cast, 6.0)
	await slide(1.0, 0.0, 0.9, lf)
	sfx.play("wood_shut", -11.0, Vector3(9.3, 1.0, 0.0), "Hall")
	if b in g.cast:
		g.send_off(b)

# 지나갈 수는 없는 문짝만 돌린다 (다른 사람이 드나들 때)
func swing(leaf_: String, h: Vector3, ang: float) -> Callable:
	var n: Node3D = g.place.find(leaf_)
	if not n.has_meta("shut"):
		n.set_meta("shut", n.transform)
	n.transform = n.get_meta("shut")
	var o := n.global_transform
	return func(k: float):
		if is_instance_valid(n):
			n.global_transform = Transform3D(Basis(), h) * Transform3D(Basis(Vector3.UP, ang * k), Vector3.ZERO) * Transform3D(Basis(), -h) * o

# 복도 끝의 미닫이 창을 옆으로 밀어 연다 (층)
func hall_window(floor_: int, on := true, sec := 0.9) -> void:
	var n: Node3D = g.place.find("WIN_%d" % floor_)
	if not n.has_meta("pane"):
		n.set_meta("pane", n.position)
	var a: Vector3 = n.position
	var b: Vector3 = n.get_meta("pane") + (Vector3(0.0, 0.0, 0.41) if on else Vector3.ZERO)
	if sec <= 0.0:
		n.position = b
		return
	sfx.play("window_up", -5.0, Vector3(10.3, 1.4 + 2.7 * (floor_ - 1), 0.75), "Hall")
	await slide(0.0, 1.0, sec, func(k):
		if is_instance_valid(n):
			n.position = a.lerp(b, k))

# 1층 유리문 한 짝을 밖으로 여닫는다
func _glass(a: float, b: float, sec: float) -> void:
	var l: Node3D = g.place.find("GLASS_L")
	if l == null:
		return
	if not l.has_meta("b0"):
		l.set_meta("b0", l.transform.basis)
	var b0: Basis = l.get_meta("b0")
	await slide(a, b, sec, func(k):
		if is_instance_valid(l):
			l.transform.basis = b0 * Basis(Vector3.UP, 1.3 * k))

# ================= 골목의 가게 =================
# 골목에 나가면 언제나 두 가게의 문을 다 단다. 볼일이 없는 가게에도 들어갔다 나올 수 있다 [확정 2026-12-25]
const STORE := Vector3(-2.97, 0.0, 11.79)       # 문의 경첩
const LAUNDRY := Vector3(2.97, 0.13, 3.61)
var clerk: Person
var to_store := false                           # 편의점에 볼일이 있는 날은 점원이 먼저 인사하지 않는다

func shops(laundry := true) -> void:
	clerk = await g.bring("clerk", Vector3(-5.95, 0.05, 9.35), PI)
	clerk.solid = false
	clerk.eyes_on = func(): return me() if me().distance_to(clerk.position) < 5.0 else clerk.position + Vector3(-0.1, 0.9, 1.0)
	var d: Door = g.door("store", ["DOOR_STORE"], STORE, Vector3(0, 0, -0.94), -1.45)
	d.snd_open = "store_bell"
	d.snd_shut = "glass_shut"
	d.db = -8.0
	d.sec = 0.7
	g.spot("store", func(): return d.mid() + Vector3(0, 1.1, 0), "문 열기", 1.7, 0.3, 24.0)
	_door_loop(d, "store")
	g.place.gate("counter", true, Vector3(-7.9, 0, 10.55), Vector3(-6.9, 0, 10.55))      # 계산대 안쪽은 점원 자리
	var l: Door = g.door("laundry", ["DOOR_LAUNDRY"], LAUNDRY, Vector3(0, 0, 0.94), 1.4)
	l.snd_open = "glass_open"
	l.snd_shut = "glass_shut"
	l.db = -10.0
	l.sec = 0.8
	if laundry:
		g.spot("laundry", func(): return l.mid() + Vector3(0, 1.1, 0), "문 열기", 1.7, 0.3, 24.0)
		_door_loop(l, "laundry")
	else:
		locked("laundry", l.mid() + Vector3(0, 1.1, 0), Vector3.INF, Vector3.INF, "glass_shut")
	_shop_loop()

# 가게를 드나들면 들리는 공기가 바뀐다
var street := {"city": -2.0, "wind": -12.0}
func _shop_loop() -> void:
	var here: Place = g.place
	var was := ""
	var met := false
	while g.place == here:
		var z: String = g.zone_at(g.feet)
		if z != was:
			var from := was
			was = z
			if z == "store":
				sfx.bed({"night" if street.has("night") else "city": -15.0, "indoor": 0.0}, 1.0)
				if not to_store and not met:
					met = true
					aside("store_c0", clerk)
			elif z == "laundry":
				sfx.bed({"city": -14.0, "indoor": -4.0}, 1.0)
			elif from != "":
				sfx.bed(street, 1.0)
		await tick()

# 상자를 두 손으로 잡아 안아 든다. 바닥에 있으면 무릎을 굽혔다 편다
func heave(b: Node3D, bend := 0.72) -> void:
	g.arms.hold(b, Transform3D(Basis(), g.BOX_OFF), "two")
	g.lifting = b
	var c0: float = g.crouch
	await slide(0.0, 1.0, 0.42, func(k): g.crouch = lerpf(c0, bend, k))
	sfx.play("box", -10.0, b.global_position)
	var from := b.global_transform
	await slide(0.0, 1.0, 0.75, func(k):
		g.crouch = lerpf(bend, 0.0, k)
		b.global_transform = from.interpolate_with(g.box_at(), k))
	g.box = b
	g.lifting = null

# 손잡이를 잡고 문이 움직이는 대로 따라간다
func pull_door(d: Door, knob: Vector3) -> void:
	g.arms.do("pull", func(): return d.on_leaf(knob), "", d.sec * 0.86)

func villa_ready() -> void:
	var t := time_now()
	g.clocks(CLOCKS, t[0], t[1])
	g.pocket = t[0] >= 5 and t[0] < 23          # 낮에는 열쇠를 주머니에 넣고 다닌다. 밤에는 두고 나온다
	g.place.find("MINE").visible = false
	g.place.find("BANCHAN").visible = false
	g.place.find("MY_SHOES").visible = false
	g.place.find("KEYRING").visible = true
	room_light(false)
	sensor(false)
	sensor_loop()

# 402호 문. 복도 쪽으로 열린다. ang을 바꾸면 안으로도 열린다
func hang_door(ang := -1.5) -> void:
	door402 = g.door("402", ["DOOR_402", "LEAF"], Vector3(5.36, 8.1, -0.03), Vector3(0.88, 0, 0), ang)
	door402.snd_open = "steel_open"
	door402.snd_shut = "steel_shut"
	door402.bus = "Hall"
	door402.sec = 1.3

const ROOM := Vector3(3.45, 8.22, -7.1)
const SWITCH := Vector3(4.88, 9.42, -0.24)

func room_light(on: bool) -> void:
	g.place.dim("room", 1.0 if on else 0.0, "room402")
	for m in g.place.mats("GLOW_"):
		var n: String = m.resource_name
		if n.contains("PEEP") or n.contains("TUBE") or n.contains("STRIP") or not n.contains("CEIL") and not n.contains("ROOM"):
			continue
		if not m.has_meta("e0"):
			m.set_meta("e0", m.get_shader_parameter("emission_energy"))
		m.set_shader_parameter("emission_energy", m.get_meta("e0") if on else 0.0)
	g.room_dark = not on
	if g.place:
		g._mood(true)

# 현관 센서등: 신발 벗는 자리에 사람이 있으면 켜지고 잠시 뒤 꺼진다
var sensor_is := true
var sensor_auto := true

func sensor(on: bool) -> void:
	if on == sensor_is:
		return
	sensor_is = on
	g.place.dim("sensor", 0.72 if on else 0.0, "room402")
	for m in g.place.mats("GLOW_SENSOR"):
		if not m.has_meta("e0"):
			m.set_meta("e0", m.get_shader_parameter("emission_energy"))
		m.set_shader_parameter("emission_energy", m.get_meta("e0") if on else 0.0)

func sensor_loop() -> void:
	var here: Place = g.place
	var left := 0.0
	while g.place == here:
		var t := await tick()
		if g.place != here or not sensor_auto:
			continue
		var on: bool = g.zone_at(g.feet) == "room402" and g.feet.z > -1.35
		if taeo and taeo in g.cast and taeo.visible and taeo.at.y > 7.9 and taeo.at.z > -1.35 and taeo.at.z < 0.15:
			on = true
		left = 4.0 if on else left - t
		sensor(left > 0.0)

func fridge_glow(on: bool) -> void:
	for m in g.place.mats("GLOW_FRIDGE"):
		if not m.has_meta("e0"):
			m.set_meta("e0", m.get_shader_parameter("emission_energy"))
		m.set_shader_parameter("emission_energy", m.get_meta("e0") if on else 0.0)
	if on and fridge_lamp == null:
		fridge_lamp = Lamps.make({"type": "omni", "color": "#f4f0d8", "energy": 1.6, "pos": [6.36, 8.98, -1.30], "shadow": false, "range": 1.6, "decay": 1.4})
		fridge_lamp.light_cull_mask = 4 | LIT
		g.place.add_child(fridge_lamp)
	if fridge_lamp:
		fridge_lamp.visible = on

var fridge_lamp: Light3D

# 냉장고 문을 여닫는다
const FRIDGE_A := 1.75
func fridge(on: bool, sec := 0.75) -> void:
	var fd: Node3D = g.place.find("FRIDGE_DOOR")
	if not fd.has_meta("shut"):
		fd.set_meta("shut", fd.transform)
	var r0: Transform3D = fd.get_meta("shut")
	sfx.play("fridge_open" if on else "fridge_shut", -8.0, Vector3(6.2, 8.8, -1.3))
	if on:
		fridge_glow(true)
	await slide(0.0 if on else 1.0, 1.0 if on else 0.0, sec, func(k): fd.transform = r0 * Transform3D(Basis(Vector3.UP, FRIDGE_A * k), Vector3.ZERO))
	if not on:
		fridge_glow(false)

func in_room(first: bool) -> void:
	if not first:
		return
	hud.black = 1.0
	await g.enter("villa")
	await neighbours()
	villa_ready()
	g.feet = g.place.ground(Vector3(5.7, 8.22, -2.0))
	g.eye_y = g.feet.y
	g.yaw = 0.1
	g.pitch = -0.1
	room_light(true)
	hang_door()
	door402.open(true)
	sfx.bed({"indoor": -3.0, "wind": -14.0}, 1.0)
	g.place.find("MY_SHOES").visible = true
	place_all()

# 물건: [이름, 부르는 이름, 노드들, 놓을 수 있는 곳, 놓는 소리]. 놓고 떠올리는 말이 있으면 lines.json의 item_*
const ITEMS := [
	["cups", "파란 컵 두 개", ["IT_CUP1", "IT_CUP2"], ["table1", "table2", "drawer1", "drawer2", "shelf1", "shelf2", "sink", "sill"], "put_cup"],
	["plant", "화분", ["IT_PLANT"], ["table1", "table2", "drawer1", "drawer2", "sink", "sill"], "put_pot"],
	["clock", "탁상시계", ["IT_CLOCK"], ["table1", "table2", "drawer1", "drawer2", "shelf1", "shelf2", "sink", "sill"], "put_hard"],
	["blanket", "담요", ["IT_BLANKET"], ["bed", "chair"], "cloth"],
	["books", "책 세 권", ["IT_BOOK0", "IT_BOOK1", "IT_BOOK2"], ["table1", "table2", "drawer1", "drawer2", "shelf1", "shelf2", "sill", "bed"], "put_book"],
	["photo", "가족사진", ["IT_PHOTO"], ["table1", "table2", "drawer1", "drawer2", "shelf1", "shelf2", "sill"], "put_frame"],
]
# 놓을 곳: 이름 → [자리, 방향(도), 부르는 이름]
const PUTS := {
	"table1": [Vector3(5.98, 8.942, -5.08), -50.0, "탁자 앞쪽"], "table2": [Vector3(6.14, 8.942, -5.54), -60.0, "탁자 안쪽"],
	"drawer1": [Vector3(6.55, 8.942, -3.73), -90.0, "서랍장 왼쪽"], "drawer2": [Vector3(6.55, 8.942, -3.42), -90.0, "서랍장 오른쪽"],
	"shelf1": [Vector3(6.64, 9.764, -3.80), -90.0, "선반 왼쪽"], "shelf2": [Vector3(6.64, 9.764, -3.32), -90.0, "선반 오른쪽"],
	"sink": [Vector3(6.60, 9.10, -2.62), -90.0, "싱크대 옆"], "sill": [Vector3(5.12, 9.172, -7.0), 0.0, "창가"],
	"bed": [Vector3(4.02, 8.765, -5.55), 95.0, "침대 위"], "chair": [Vector3(6.05, 8.68, -4.50), 180.0, "의자 위"],
}
const SPREAD := {"cups": [Vector3(-0.075, 0, 0.0), Vector3(0.075, 0, 0.02)], "books": [Vector3.ZERO, Vector3(0, 0.028, 0), Vector3(0, 0.056, 0)]}
const TILT := {"cups": [25.0, 150.0], "books": [90.0, 97.0, 104.0], "blanket": [0.0]}

func nodes_of(it: Array) -> Array:
	return (it[2] as Array).map(func(n): return g.place.find(n))

func rest_at(it: Array, i: int, spot: String) -> Transform3D:
	var p: Array = PUTS[spot]
	var b := Basis(Vector3.UP, deg_to_rad(float(p[1])))
	var o: Vector3 = SPREAD[it[0]][i] if SPREAD.has(it[0]) else Vector3.ZERO
	var t: float = TILT[it[0]][i] if TILT.has(it[0]) else 0.0
	return Transform3D(b * Basis(Vector3.UP, deg_to_rad(t)), p[0] + b * o)

func place_all() -> void:
	var put: Dictionary = g.save.get("put", {})
	var def := {"cups": "table1", "plant": "sill", "clock": "drawer1", "blanket": "bed", "books": "shelf1", "photo": "drawer2"}
	g.place.find("MINE").visible = true
	(g.place.find("MOMNOTE") as Node3D).visible = false
	for it in ITEMS:
		var ns := nodes_of(it)
		for i in ns.size():
			(ns[i] as Node3D).visible = true
			(ns[i] as Node3D).global_transform = rest_at(it, i, put.get(it[0], def[it[0]]))
