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
			q["label"] = q.get("open", "문 닫기") if is_open else q["home"][1]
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
	behind_unit(no, d)
	await p.go(g.place.ground(Vector3(x + 0.42, 8.1, 0.98)), 0.7, 0.5)
	d.open()
	await wait(1.0)
	p.way = PackedVector3Array([p.at, Vector3(x + 0.05, p.at.y, 0.35), Vector3(x, p.at.y, -0.62)])
	p.speed = 0.75
	await until(func(): return not p.walking() or not p in g.cast, 6.0)
	see_in(p, no, d)
	await until(func(): return not p in g.cast, 3.0)      # 내가 안에 있어도 이야기는 이어진다
	await wait(0.3)

# 제 집에 들어간 사람이 문을 닫는다. 내가 따라 들어왔으면 나갈 때까지 닫지 않고, 안에서 나를 보며 한마디 한다
func see_in(p: Person, no: String, d: Door) -> void:
	var pl: Place = g.place
	var in_ := func() -> bool: return g.zone_at(g.feet) == "room" + no
	var here := func() -> bool: return g.place == pl and g.doors.get(no) == d and p in g.cast
	var met := false
	while here.call():
		# 닫히는 문에 바짝 붙어 들어오려고 하면 도로 열어 준다
		var push: bool = not p.has_meta("out") and d.k > 0.15 and d.want == 0.0 and g.feet.z < 0.36 and absf(g.feet.x - d.mid().x) < 0.5 and absf(g.feet.y - d.a0.y) < 1.0
		if in_.call() or d.blocked() or push:
			d.open()
			if in_.call() and not met:
				met = true
				_guest(p, no, in_, here)
		elif d.want > 0.0:
			d.shut()
		elif d.k == 0.0:                       # 문이 다 닫힌 다음에 치운다
			g.send_off(p)
			return
		await tick()

func _guest(p: Person, no: String, in_: Callable, here: Callable) -> void:
	p.auto_layer = true
	p.follow = true
	p.eyes_on = me
	if no == "401":
		p.go(g.place.ground(Vector3(1.75, 8.22, -3.3)), 0.85)
		await _isul_room(p, in_, here)
		return
	p.go(g.place.ground(Vector3(8.85, 8.22, -3.3)), 0.85)
	await wait(0.7)
	if here.call():
		await aside("odd_t3" if g.save.get("at", "").begins_with("d3") else ("odd_t1" if _visits("in403") == 0 else "odd_t2"), p)

func _visits(key: String) -> int:             # 그 집에 몇 번째로 따라 들어왔는가 (0부터)
	var n := int(g.save.get(key, 0))
	g.save[key] = n + 1
	return n

# ================= 401호의 벽 =================
# 벽의 글씨는 다섯째 날에 이설이 스스로 보여 준다. 그 전에 들여다보려 하면 불을 끄고 코앞까지 와서 밖으로 내보낸다
func _isul_room(p: Person, in_: Callable, here: Callable) -> void:
	var first := _visits("in401") == 0
	var st := {"told": false}
	_isul_says(p, first, st, in_, here)
	var t := 0.0
	while here.call():
		if in_.call() and not g.led and g.free:
			t = t + g.dt if st["told"] and _at_wall(p) else maxf(0.0, t - g.dt)
			if t > 1.0 or g.feet.z < -2.7:
				await _shut_out(p, in_, here)
				return
		await tick()

func _isul_says(p: Person, first: bool, st: Dictionary, in_: Callable, here: Callable) -> void:
	await wait(0.7)
	if p.has_meta("out") or not here.call():
		return
	await aside("odd_i1" if first else "odd_i2", p)
	await wait(0.4)
	if p.has_meta("out") or not here.call() or not in_.call():
		return
	aside("odd_i3", p)
	await wait(1.4)
	st["told"] = true

# 글씨가 적힌 벽을 보고 있는가. 이설의 얼굴을 보는 동안은 괜찮다
func _at_wall(p: Person) -> bool:
	var e: Vector3 = g.eye()
	var f: Vector3 = -g.cam.global_transform.basis.z
	if f.dot((p.eye_pos() - e).normalized()) > 0.985:
		return false
	var best := INF
	for q in [[0, 0.0], [0, 3.3], [2, -7.1]]:
		var d: float = f[q[0]]
		var k: float = (float(q[1]) - e[q[0]]) / d if absf(d) > 0.05 else -1.0
		if k > 0.0:
			best = minf(best, k)
	var h: Vector3 = e + f * best
	return best < 6.5 and h.z < -2.3 and h.y > 8.3 and h.y < 10.5

func _shut_out(p: Person, in_: Callable, here: Callable) -> void:
	p.set_meta("out", true)
	var soft: bool = g.hud.soft
	var pl: Place = g.place
	g.free = false
	g.note("[401] 벽을 보려다 쫓겨남")
	mind.clear()
	hud.line_c = {}
	# 불이 꺼지고, 어둠 속에서 발소리가 달려온다
	p.stop()
	p.solid = false
	sfx.cut_air(true, 0.05)
	sfx.play("switch", -4.0, p.at + Vector3(0, 1.2, 0))
	_dark401(pl, true)
	var way: PackedVector3Array = pl.path(g.feet, pl.ground(Vector3(2.35, 8.1, 0.95)))
	var out_: Vector3 = (way[mini(1, way.size() - 1)] - g.feet).normalized()
	var to := _in_front(out_)
	await wait(0.45)
	hear("빠르게 다가오는 발소리", 1.4)
	for i in 5:
		sfx.play("step_slip", -9.0 + i * 1.6, p.at.lerp(to, (i + 1) / 5.0), "", 1.05)
		await wait(0.12)
	if g.place != pl or not p in g.cast:
		_dark401(pl, false)
		g.free = true
		return
	p.follow = false
	p.put(to, atan2(to.x - g.feet.x, to.z - g.feet.z))
	p.eyes_on = me
	p.feel({"wide": 0.7, "mouth_down": 0.3})
	g.lead(p.eye_pos, 0.16)
	await wait(0.3)
	# 다시 켜지면 바로 코앞에 서 있다
	sfx.play("switch", -4.0, p.at + Vector3(0, 1.2, 0))
	_dark401(pl, false)
	if not soft:
		g.shake = 0.8
	await wait(1.3)
	aside("odd_i4", p)
	await wait(1.7)
	# 두 손으로 밀면서 문밖까지 따라 나온다. 나는 뒷걸음질한다
	p.reach("L", 1.0, Vector3(0.13, 1.17, 0.44))
	p.reach("R", 1.0, Vector3(-0.13, 1.17, 0.44))
	await wait(0.35)
	way = pl.path(g.feet, pl.ground(Vector3(2.35, 8.1, 0.95)))
	var hers := PackedVector3Array([p.at, g.feet - Vector3.UP * Place.SINK])
	for q in way:
		if q.z < -0.75:
			hers.append(q - Vector3.UP * Place.SINK)
	hers.append(pl.sole(Vector3(2.35, 8.22, -0.75)))
	p.way = hers
	p.speed = 0.85
	aside("odd_i5", p)
	var i := 1
	var left := 12.0
	var gone := 0.0
	while here.call() and i < way.size() and left > 0.0:
		left -= g.dt
		var d: Vector3 = way[i] - g.feet
		d.y = 0.0
		var s: float = 0.85 * g.dt
		if d.length() <= maxf(s, 0.03):
			i += 1
		else:
			g.feet = pl.step(g.feet, d.normalized() * s)
			gone += s
			if gone > 0.62:
				gone = 0.0
				sfx.play("step_floor", -18.0, null, "", 0.9)
		await tick()
	p.reach("L", 0.0)
	p.reach("R", 0.0)
	if in_.call() and g.place == pl:                 # 걸리는 것이 있어 다 못 나왔으면 문밖에 세운다
		g.feet = pl.ground(Vector3(2.35, 8.1, 0.95))
	await wait(0.5)
	g.unlead()
	g.free = true
	sfx.cut_air(false, 3.0)

# 내 앞의 빈자리. 문 쪽은 비켜난다
func _in_front(out_: Vector3) -> Vector3:
	var f := Basis(Vector3.UP, g.yaw) * Vector3(0, 0, -1)
	for a in [0.0, 35.0, -35.0, 70.0, -70.0, 110.0, -110.0, 150.0, -150.0, 180.0]:
		var d := f.rotated(Vector3.UP, deg_to_rad(a))
		var q: Vector3 = g.place.step(g.feet, d * 0.56)
		if d.dot(out_) < 0.35 and Vector2(q.x - g.feet.x, q.z - g.feet.z).length() > 0.5:
			return q - Vector3.UP * Place.SINK
	return g.feet - out_ * 0.5 - Vector3.UP * Place.SINK

func _dark401(pl: Place, on: bool) -> void:
	for q in pl.lamps:
		if q["part"] == "room401":
			if on:
				q["k0"] = q["k"]
			q["k"] = 0.0 if on else float(q.get("k0", 1.0))
			(q["l"] as Light3D).light_energy = q["base"] * q["k"]
			(q["l"] as Light3D).visible = q["k"] > 0.001
	for pre in ["401:GLOW_ROOM", "401:GLOW_STAND"]:
		for m in pl.mats(pre):
			if not m.has_meta("e0"):
				m.set_meta("e0", m.get_shader_parameter("emission_energy"))
			m.set_shader_parameter("emission_energy", float(m.get_meta("e0")) * (0.0 if on else 1.0))
	if on:
		g.dark_zones = g.dark_zones + ["room401"]
	else:
		var z: Array = g.dark_zones.duplicate()
		z.erase("room401")
		g.dark_zones = z
	g._mood(true)

# 문이 열릴 옆집의 방을 화면이 까말 때 미리 붙여 둔다
func neighbours() -> void:
	for no in ["401", "403"]:
		if not g.place.parts.has("room" + no):
			g.place.join(no, await g.fetch("res://se/place/room%s.glb" % no))
			(g.place.parts["room" + no] as Node3D).visible = false
	wide_floor()

# 옆집 안까지 걸을 수 있는 바닥으로 바꾼다. 닫힌 문은 막는다
func wide_floor() -> void:
	if g.place.key != "villa":
		return
	if g.place.floor_name != "villa_all":
		g.place.use_floor("villa_all")
		for q in [["401", 2.35, 8.1], ["302", 5.8, 5.4], ["403", 9.25, 8.1]]:
			var d: Door = g.doors.get(q[0])
			g.place.gate(q[0], d == null or d.want == 0.0, Vector3(q[1] - 0.5, q[2], -0.03), Vector3(q[1] + 0.5, q[2], -0.03))

# 옆집 문이 열려 있는 동안 그 집의 방을 보인다. 방이 없으면 문틈으로 바깥이 비친다
func behind_unit(no: String, d: Door) -> void:
	if not Place.ROOMS.has(no):
		return
	var pl: Place = g.place
	if not pl.parts.has("room" + no):
		var n: Node3D = await g.fetch("res://se/place/room%s.glb" % no)
		if g.place != pl:
			return
		pl.join(no, n)
		(pl.parts["room" + no] as Node3D).visible = false
	wide_floor()
	var r: Node3D = pl.parts["room" + no]
	var freed := false
	while g.place == pl and g.doors.get(no) == d and not r.get_meta("always", false):      # always: 이 장면에서 늘 보이는 방
		# 내가 안에 있으면 방을 치우지 않는다. 열 수 없는 문이 닫혔으면 도로 열어 내보낸다
		var in_: bool = g.zone_at(g.feet) == "room" + no
		if in_ and d.want == 0.0 and d.k == 0.0 and not g.spots.has(no):
			d.open()
			freed = true
			g.note("[옆집] %s 안에 내가 있어서 문을 다시 엶" % no)
		elif freed and not in_ and not d.blocked():
			d.shut()
			freed = false
		var on := d.k > 0.0 or d.want > 0.0 or in_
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
	room_doors()

# 욕실 문과 옷장. 402호가 있는 장면이면 언제나 여닫을 수 있다
const BATH_KNOB := Vector3(4.86, 9.17, -1.36)
var bath: Door
var closet: Array[Door] = []
func room_doors(live := true) -> void:
	bath = g.door("bath", ["BATHDOOR"], Vector3(4.775, 8.1, -1.998), Vector3(0, 0, 0.696), -1.5)
	bath.snd_open = "wood_open"
	bath.snd_shut = "wood_shut"
	bath.db = -13.0
	bath.sec = 0.9
	closet = [g.door("closet_l", ["CLOSET_L"], Vector3(4.07, 8.1, -3.32), Vector3(0, 0, -0.678), -1.62),
		g.door("closet_r", ["CLOSET_R"], Vector3(4.07, 8.1, -4.68), Vector3(0, 0, 0.678), 1.62)]
	for d in closet:
		d.sec = 0.75
	bath_lamp(false)
	if not live:
		return
	g.spot("bath", BATH_KNOB, "욕실 문 열기", 1.55, 0.15, 6.0)
	g.spots["bath"]["in"] = "room402"
	g.spots["bath"]["open"] = "욕실 문 닫기"
	_door_loop(bath, "bath")
	g.spot("closet", Vector3(4.11, 9.36, -4.0), "옷장 열기", 1.7, 0.16, 6.0)
	g.spots["closet"]["in"] = "room402"
	_closet_loop()
	_bath_loop()

func closet_open(on: bool, quiet := false) -> void:
	if (closet[0].want > 0.0) == on:
		return
	for d in closet:
		if on:
			d.open(quiet)
		else:
			d.shut(quiet)
	if quiet:
		return
	if on:                                  # 가벼운 문짝 둘과 안에 걸린 옷
		sfx.play("latch", -15.0, Vector3(4.1, 9.2, -4.0))
		await wait(0.3)
		sfx.play("cloth", -17.0, Vector3(3.8, 9.3, -3.7))
	else:
		await wait(0.66)
		sfx.play("wood_shut", -19.0, Vector3(4.1, 9.2, -4.0))

func _closet_loop() -> void:
	var q: Dictionary = g.spots["closet"]
	while g.spots.get("closet") == q:
		if did.has("closet"):
			did.erase("closet")
			closet_open(closet[0].want == 0.0)
		var on := closet[0].want > 0.0
		q["label"] = "옷장 닫기" if on else "옷장 열기"
		q["at"] = closet[1].on_leaf(Vector3(4.11, 9.36, -4.04)) if on else Vector3(4.11, 9.36, -4.0)
		await tick()

# 욕실 등은 문이 열려 있거나 안에 사람이 있을 때만 켜진다
var bath_on := true
func bath_lamp(on: bool) -> void:
	if on == bath_on:
		return
	bath_on = on
	g.place.dim("bath", 1.0 if on else 0.0, "room402")
	for m in g.place.mats("GLOW_BATH"):
		if not m.has_meta("e0"):
			m.set_meta("e0", m.get_shader_parameter("emission_energy"))
		m.set_shader_parameter("emission_energy", m.get_meta("e0") if on else 0.0)

func in_bath(p: Vector3) -> bool:
	return p.y > 7.9 and p.y < 10.4 and p.x > 3.4 and p.x < 4.78 and p.z > -2.7 and p.z < -0.02

func _bath_loop() -> void:
	var here: Place = g.place
	while g.place == here and g.doors.get("bath") == bath:
		bath_lamp(bath.k > 0.0 or bath.want > 0.0 or in_bath(g.feet))
		await tick()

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
		var on: bool = g.zone_at(g.feet) == "room402" and g.feet.z > -1.35 and not in_bath(g.feet)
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
	["cups", "파란 컵 두 개", ["IT_CUP1", "IT_CUP2"], ["table1", "table2", "drawer1", "drawer2", "shelf1", "shelf2", "sink", "sill", "closet1", "closet2", "bath1", "bath2"], "put_cup"],
	["plant", "화분", ["IT_PLANT"], ["table1", "table2", "drawer1", "drawer2", "sink", "sill", "closet1", "closet2", "bath1", "bath2"], "put_pot"],
	["clock", "탁상시계", ["IT_CLOCK"], ["table1", "table2", "drawer1", "drawer2", "shelf1", "shelf2", "sink", "sill", "closet1", "closet2", "bath1", "bath2"], "put_hard"],
	["blanket", "담요", ["IT_BLANKET"], ["bed", "chair", "closet1", "closet2"], "cloth"],
	["books", "책 세 권", ["IT_BOOK0", "IT_BOOK1", "IT_BOOK2"], ["table1", "table2", "drawer1", "drawer2", "shelf1", "shelf2", "sill", "bed", "bed2", "closet1", "closet2", "bath1"], "put_book"],
	["photo", "가족사진", ["IT_PHOTO"], ["table1", "table2", "drawer1", "drawer2", "shelf1", "shelf2", "sill", "closet1", "closet2", "bath1", "bath2"], "put_frame"],
]
# 놓을 곳: 이름 → [자리, 방향(도), 부르는 이름]
const PUTS := {
	"table1": [Vector3(5.98, 8.942, -5.08), -50.0, "탁자 앞쪽"], "table2": [Vector3(6.14, 8.942, -5.54), -60.0, "탁자 안쪽"],
	"drawer1": [Vector3(6.55, 8.942, -3.73), -90.0, "서랍장 왼쪽"], "drawer2": [Vector3(6.55, 8.942, -3.42), -90.0, "서랍장 오른쪽"],
	"shelf1": [Vector3(6.64, 9.764, -3.80), -90.0, "선반 왼쪽"], "shelf2": [Vector3(6.64, 9.764, -3.32), -90.0, "선반 오른쪽"],
	"sink": [Vector3(6.60, 9.10, -2.62), -90.0, "싱크대 옆"], "sill": [Vector3(5.12, 9.172, -7.0), 0.0, "창가"],
	"bed": [Vector3(4.02, 8.765, -5.55), 95.0, "침대 위"], "bed2": [Vector3(4.12, 8.765, -6.28), 95.0, "베개 옆"], "chair": [Vector3(6.05, 8.68, -4.50), 180.0, "의자 위"],
	"closet1": [Vector3(3.82, 9.256, -4.345), 90.0, "옷장 위 칸"], "closet2": [Vector3(3.82, 8.796, -4.345), 90.0, "옷장 아래 칸"],
	"bath1": [Vector3(3.59, 8.94, -1.095), 90.0, "욕실 수납장"], "bath2": [Vector3(3.57, 9.05, -0.70), 90.0, "변기 물탱크"],
}
# 문을 열어야 보이는 자리
static func behind_door(spot: String) -> String:
	return spot.left(-1) if spot.begins_with("closet") or spot.begins_with("bath") else ""

func shown(spot: String) -> bool:
	match behind_door(spot):
		"closet": return closet[0].want > 0.0
		"bath": return bath.want > 0.0 or in_bath(g.feet)
	return true

# 402호 안의 물건이 지금 선 데서 벽에 가리지 않고 보이는가. 열린 문으로는 보인다
const WALLS := [[Vector2(4.775, -2.72), Vector2(4.775, -0.02), "bath"], [Vector2(3.4, -2.72), Vector2(4.775, -2.72), ""],
	[Vector2(3.4, -0.05), Vector2(6.8, -0.05), "402"], [Vector2(3.4, -3.30), Vector2(4.07, -3.30), ""], [Vector2(3.4, -4.70), Vector2(4.07, -4.70), ""]]
func in_sight(p: Vector3) -> bool:
	var e: Vector3 = g.eye()
	if e.y < 7.9 or e.y > 10.8 or p.y < 7.9 or p.y > 10.8:
		return true
	for w in WALLS:
		var x: Variant = Geometry2D.segment_intersects_segment(Vector2(e.x, e.z), Vector2(p.x, p.z), w[0], w[1])
		if x == null:
			continue
		var d: Door = g.doors.get(w[2])
		if d == null or d.want == 0.0:
			return false
		var a := Vector2(d.a0.x, d.a0.z)
		var b := Vector2(d.b0.x, d.b0.z)
		if Geometry2D.get_closest_point_to_segment(x, a, b).distance_to(x) > 0.08:
			return false
	return true

# 닫힌 옷장이나 욕실 안에 있는 것은 문을 열어야 누를 수 있다. 그동안 할 일의 표시는 문을 가리킨다
func behind(id: String, spot: String) -> void:
	var w := behind_door(spot)
	if w == "" or not g.spots.has(id):
		return
	var q: Dictionary = g.spots[id]
	q["behind"] = w
	while g.spots.get(id) == q:
		var on := shown(spot)
		q["on"] = on
		if g.goals.has(w if on else id):
			g.goals = g.goals.map(func(x): return (id if on else w) if x == (w if on else id) else x)
		await tick()

const SPREAD := {"cups": [Vector3(-0.075, 0, 0.0), Vector3(0.075, 0, 0.02)], "books": [Vector3.ZERO, Vector3(0, 0.028, 0), Vector3(0, 0.056, 0)]}
const TILT := {"cups": [25.0, 150.0], "books": [90.0, 97.0, 104.0], "blanket": [0.0]}

func nodes_of(it: Array) -> Array:
	return (it[2] as Array).map(func(n): return g.place.find(n))

static func rest_at(it: Array, i: int, spot: String) -> Transform3D:
	var p: Array = PUTS[spot]
	var b := Basis(Vector3.UP, deg_to_rad(float(p[1])))
	var o: Vector3 = SPREAD[it[0]][i] if SPREAD.has(it[0]) else Vector3.ZERO
	var t: float = TILT[it[0]][i] if TILT.has(it[0]) else 0.0
	return Transform3D(b * Basis(Vector3.UP, deg_to_rad(t)), p[0] + b * o)

const PUT0 := {"cups": "table1", "plant": "sill", "clock": "drawer1", "blanket": "bed", "books": "shelf1", "photo": "drawer2"}
# 물건이 놓인 자리
func spot_of(id: String) -> String:
	return g.save.get("put", {}).get(id, PUT0[id])

# 있는 것을 장부에 적으면 그것도 정말 가져간다. 일곱째 밤에 모두 돌아온다
func lost(id: String) -> bool:
	return id in g.save.get("lost", []) and not all_back
var all_back := false

func item(id: String) -> Array:
	for it in ITEMS:
		if it[0] == id:
			return it
	return []

func put_to(id: String, spot: String) -> void:
	var put: Dictionary = g.save.get("put", {}).duplicate()
	put[id] = spot
	g.save["put"] = put

# 그 물건을 놓을 수 있는 빈자리
func free_spots(id: String) -> Array:
	var used := ITEMS.filter(func(it): return it[0] != id and not lost(it[0])).map(func(it): return spot_of(it[0]))
	return (item(id)[3] as Array).filter(func(s): return not s in used)

func place_all() -> void:
	g.place.find("MINE").visible = true
	(g.place.find("MOMNOTE") as Node3D).visible = false
	for it in ITEMS:
		var ns := nodes_of(it)
		for i in ns.size():
			(ns[i] as Node3D).visible = not lost(it[0])
			(ns[i] as Node3D).global_transform = rest_at(it, i, spot_of(it[0]))

# ---------- 집어 들고 놓기 ----------
const HOLD := {
	"cups": Transform3D(Basis(), Vector3(0.06, -0.24, -0.46)),
	"plant": Transform3D(Basis(), Vector3(0.10, -0.42, -0.58)),
	"clock": Transform3D(Basis(), Vector3(0.13, -0.25, -0.46)),
	"blanket": Transform3D(Basis(), Vector3(0.06, -0.42, -0.62)),
	"books": Transform3D(Basis(Vector3(1, 0, 0), 0.7), Vector3(0.10, -0.22, -0.48)),
	"photo": Transform3D(Basis(Vector3(1, 0, 0), -0.25), Vector3(0.05, -0.24, -0.50)),
}
var in_hand: Node3D                    # 손에 든 물건 (한데 묶은 것)

func hold_item(it: Array) -> void:
	var id: String = it[0]
	var ns := nodes_of(it)
	in_hand = Node3D.new()
	in_hand.name = "HOLD_" + id
	g.add_child(in_hand)
	for i in ns.size():
		var n: Node3D = ns[i]
		n.reparent(in_hand, false)
		var o: Vector3 = SPREAD[id][i] if SPREAD.has(id) else Vector3.ZERO
		n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(TILT[id][i] if TILT.has(id) else 0.0)), o)
	sfx.play("cloth" if id == "blanket" else "box", -16.0)
	g.take(in_hand, HOLD.get(id, Transform3D(Basis(), Vector3(0.12, -0.27, -0.50))))

# 놓을 자리를 고를 때까지. 문이 닫힌 옷장과 욕실은 문을 가리킨다
func where(open_: Array) -> String:
	for s in open_:
		g.spot("put:" + s, (PUTS[s][0] as Vector3) + Vector3(0, 0.05, 0), "%s에 놓기" % PUTS[s][2], 1.9, 0.12, 6.0)
		g.spots["put:" + s]["behind"] = behind_door(s)
		did.erase("put:" + s)
	var got := ""
	while got == "":
		var to := []
		for s in open_:
			var on := shown(s)
			g.spots["put:" + s]["on"] = on
			var q: String = "put:" + s if on else behind_door(s)
			if not q in to:
				to.append(q)
		if g.goals != to:
			g.goals = to
		await tick()
		for s in open_:
			if did.has("put:" + s):
				got = s
	did.erase("put:" + got)
	for s in open_:
		g.unspot("put:" + s)
	return got

func put_item(it: Array, spot: String) -> void:
	g.drop()
	var mine: Node3D = g.place.find("MINE")
	var ns := nodes_of(it)
	for i in ns.size():
		(ns[i] as Node3D).reparent(mine, true)
		glide(ns[i], rest_at(it, i, spot), 0.38)
	put_to(it[0], spot)
	await wait(0.36)
	sfx.play(it[4], -8.0, PUTS[spot][0])
	in_hand.queue_free()
	in_hand = null

# 손에 든 물건 하나를 놓을 데로 옮긴다. 하던 할 일은 놓고 나서 이어진다
func move_item(id: String, t: String) -> void:
	var it := item(id)
	var open_ := free_spots(id)
	hold_item(it)
	var was := [hud.task, g.goals]
	var mine := {"t": t, "at": hud.clock}
	hud.task = mine
	g.goal_at = hud.clock
	g.note("[할 일] " + t)
	var on := [true]
	var keep := func():                  # 손에 든 동안 다른 할 일이 끼어들면 놓은 뒤로 미룬다
		while on[0]:
			if hud.task != mine:
				was[0] = hud.task
				was[1] = g.goals
				hud.task = mine
			for q in ["bed", "402"]:
				if g.spots.has(q):
					if q == "402":
						g.spots[q]["lock"] = true
					else:
						g.spots[q]["on"] = false
			await tick()
	keep.call()
	var s := await where(open_)
	on[0] = false
	if g.spots.has("402"):
		g.spots["402"]["lock"] = false
	if g.spots.has("bed"):
		g.spots["bed"]["on"] = true
	hud.task = was[0]
	g.goals = was[1] if hud.task.has("t") else []
	g.goal_at = hud.clock
	await put_item(it, s)

# 저녁의 방. 자기 전까지 물건을 집어 다른 데로 옮길 수 있다
var tidying := false
func tidy() -> void:
	if tidying:
		return
	tidying = true
	var here: Place = g.place
	while tidying and g.place == here:
		for it in ITEMS:
			var id: String = "mv:" + it[0]
			if lost(it[0]) or in_hand != null:
				g.unspot(id)
				continue
			var s := spot_of(it[0])
			if not g.spots.has(id):
				var n: String = "컵" if it[0] == "cups" and not (g.place.find("IT_CUP1") as Node3D).visible else it[1]
				g.spot(id, (PUTS[s][0] as Vector3) + Vector3(0, 0.05, 0), n + " 옮기기", 1.7, 0.12, 6.0)
			g.spots[id]["on"] = shown(s) and g.free and lines_on == 0
			if did.has(id):
				did.erase(id)
				for q in ITEMS:
					g.unspot("mv:" + q[0])
				await move_item(it[0], "%s 놓을 곳 고르기" % (it[1] if it[0] != "cups" else "컵"))
				break
		await tick()
	for it in ITEMS:
		g.unspot("mv:" + it[0])

func tidied() -> void:
	tidying = false
	await until(func(): return in_hand == null)
