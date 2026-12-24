# 이사 오는 날. 막차 → 편의점 → 골목 → 무상빌라 관리실에서 계약 → 계단에서 이설 → 402호에 짐 풀기 → 태오 → 불을 끈다
extends Act

const STEPS := ["bus", "alley", "office", "stairs", "room", "water", "beer"]
const LIT := 16                       # 402호 안의 사람과 물건 (place.gd의 겹)

var bae: Person
var clerk: Person
var isul: Person
var taeo: Person
var box: Node3D
var bottle: Node3D

func run(from: String) -> void:
	var i := maxi(0, STEPS.find(from.get_slice(".", 0)))
	while i < STEPS.size():
		g.store(STEPS[i])
		g.note("== " + STEPS[i])
		await call(STEPS[i], i == maxi(0, STEPS.find(from.get_slice(".", 0))))
		i += 1
	await ending()

func me() -> Vector3:
	return g.eye()

func near(p: Vector3, d: float) -> bool:
	return Vector2(g.feet.x - p.x, g.feet.z - p.z).length() < d and absf(g.feet.y - p.y) < 1.2

func in_store() -> bool:
	return g.zone_at(g.feet) == "store"

# ================= 막차 =================
var ride: BusRide

func bus(_first: bool) -> void:
	hud.black = 1.0
	sfx.bed({"bus_run": 0.0, "radio": -7.0}, 1.0)
	await g.enter("bus")
	ride = BusRide.new()
	add_child(ride)
	ride.setup(g)
	g.sit(BusRide.SEAT, BusRide.UP, 0.0, 2.2)
	g.yaw = 0.12
	g.pitch = -0.04
	g.free = true
	await wait(0.8)
	line("bus_radio1", BusRide.RADIO)
	await fade(0.0, 2.0)
	ask(["마우스"], "둘러보기")
	await wait(3.6)
	if g.seat != null:
		ask(["W", "A", "S", "D"], "일어나서 걷기")
	var at0: float = hud.clock
	await until(func(): return g.seat == null or hud.clock - at0 > 6.0)
	unask()
	await until(func(): return lines_on == 0)
	sfx.play("dial", -4.0, BusRide.RADIO)
	hear("라디오 채널을 돌리는 소리", 2.0)
	await wait(1.6)
	await said("bus_me1", 0.2)
	await said("bus_me2", 0.2)
	await said("bus_me3", 0.5)
	ride.sign_on("LED_B")
	await line("bus_ann", BusRide.SPEAKER, 0.3)
	g.spot("bell", BELL, "벨 누르기", 1.9, 0.06, 6.0)
	task("내리는 벨 누르기", ["bell"], "bus_me4")
	await press("bell")
	g.unspot("bell")
	done()
	ride.rang()
	sfx.play("bus_bell", -4.0, BELL)
	await wait(0.18)
	sfx.play("bus_bell", -4.0, BELL)
	await wait(1.0)
	sfx.bed({"bus_run": -9.0, "radio": -9.0}, 3.0)
	sfx.play("bus_halt", -5.0)
	await ride.halt(5.0)
	sfx.bed({"bus_run": -14.0, "radio": -9.0}, 0.6)
	await wait(0.5)
	sfx.play("bus_door", -4.0, BusRide.DOOR)
	await ride.open_doors()
	g.spot("off", BusRide.DOOR + Vector3(0.05, 0.1, 0), "내리기", 1.15, 0.35, 6.0)
	task("뒷문으로 내리기", ["off"], "bus_me5")
	await press("off")
	done()
	g.free = false
	await fade(1.0, 0.7)
	await minded()
	ride.queue_free()
	ride = null

const BELL := Vector3(0.60, 1.30, 0.047)      # 뒷문 옆 기둥

# ================= 골목과 편의점 =================
func alley(_first: bool) -> void:
	hud.black = 1.0
	await g.enter("alley")
	g.feet = g.place.ground(Vector3(-1.0, 0, 21.0))
	g.eye_y = g.feet.y
	g.yaw = 0.04
	g.pitch = 0.0
	sfx.bed({"night": 0.0, "city": -3.0, "wind": -8.0}, 1.0)
	sfx.play("bus_leave", -7.0, Vector3(2.5, 0.6, 25.0), "Out")
	clerk = await g.bring("clerk", Vector3(-5.95, 0.05, 9.35), PI)
	clerk.solid = false
	clerk.eyes_on = func(): return me() if me().distance_to(clerk.position) < 5.0 else clerk.position + Vector3(-0.1, 0.9, 1.0)
	bae = await g.bring("bae", Vector3(0.62, 2.12, -16.2), PI)
	bae.solid = false
	bae.eyes_on = me
	bae.reach("R", 0.0, Vector3(-0.28, 1.62, 0.24))
	var d: Door = g.door("store", ["DOOR_STORE"], Vector3(-2.97, 0.0, 11.79), Vector3(0, 0, -0.94), -1.45)
	d.snd_open = "store_bell"
	d.snd_shut = "glass_shut"
	d.db = -8.0
	d.sec = 0.7
	g.place.gate("counter", true, Vector3(-7.9, 0, 10.55), Vector3(-6.9, 0, 10.55))      # 계산대 안쪽은 점원 자리
	sfx.near("cooler", "cooler", Vector3(-8.6, 1.0, 12.2), 2.0, 1.4)
	g.free = true
	fade(0.0, 1.8)
	say("alley_me1")
	g.spot("store", func(): return d.mid() + Vector3(0, 1.1, 0), "문 열기", 1.7, 0.3, 14.0)
	g.spot("water", Vector3(-8.32, 1.25, 12.35), "물 꺼내기", 1.9, 0.2)
	task("편의점에서 물 사기", ["store"], "alley_me2")
	_door_loop(d, "store")
	air_loop(d)
	await until(func(): return d.want > 0.0 or in_store())
	g.goals = ["water"]
	await until(in_store)
	say("store_me1", true)
	await press("water")
	g.unspot("water")
	done()
	sfx.play("cooler_open", -4.0, Vector3(-8.3, 1.2, 12.3))
	await wait(0.55)
	sfx.play("bottle", -4.0)
	bottle = g.prop("WaterBottle")
	g.add_child(bottle)
	g.layers(bottle, 1)
	g.take(bottle, IN_HAND)
	await wait(0.6)
	sfx.play("cooler_shut", -5.0, Vector3(-8.3, 1.2, 12.3))
	g.spot("counter", Vector3(-6.0, 1.06, 10.42), "계산하기", 1.7, 0.2)
	task("계산하기", ["counter"], "store_me2")
	await press("counter")
	g.unspot("counter")
	done()
	await buy()
	say("store_me3")
	g.spot("entry", Vector3(0.45, 3.22, -15.0), "들어가기", 2.0, 0.4, 60.0)
	g.spot("sign", Vector3(-2.42, 3.55, -13.98), "안내문 보기", 1.9, 0.2)
	task("무상빌라 찾아가기", ["entry"], "alley_me3")
	await until(func(): return g.feet.z < 3.0)
	sfx.play("dog", -14.0, Vector3(16.0, 3.0, -4.0), "Out")
	hear("멀리서 개가 짖는다", 2.2)
	sign_loop()
	await until(func(): return g.feet.z < -8.2)
	bae.wave = 1.0
	bae.reach("R", 1.0)
	bae.feel({"smile": 0.35})
	say("alley_me4", true)
	await until(func(): return did.has("entry"))
	done()
	mind.clear()
	g.free = false
	sfx.play("glass_open", -5.0, Vector3(0, 3.2, -15.0))
	bae.reach("R", 0.0)
	await fade(1.0, 0.9)
	await minded()
	await wait(0.4)
	bae.wave = 0.0
	sfx.bed({"indoor": -2.0}, 1.5)

static var IN_HAND := Transform3D(Basis.from_euler(Vector3(0.15, 0.5, -0.12)), Vector3(0.20, -0.33, -0.48))

func sign_loop() -> void:
	await until(func(): return did.has("sign") or g.place == null or g.place.key != "alley")
	if g.spots.has("sign"):
		g.unspot("sign")
		say("alley_me5")

# 편의점을 드나들면 들리는 공기가 바뀐다
func air_loop(d: Door) -> void:
	var was := false
	while g.doors.get("store") == d:
		if in_store() != was:
			was = in_store()
			if was:
				sfx.bed({"night": -14.0, "indoor": 0.0}, 1.2)
			else:
				sfx.bed({"night": 0.0, "city": -5.0, "wind": -6.0}, 1.2)
		await tick()

# 누르면 열리고 지나가면 닫히는 문
func _door_loop(d: Door, id: String) -> void:
	while g.doors.has(d.id) and g.doors[d.id] == d:
		if did.has(id):
			did.erase(id)
			d.open()
		if g.spots.has(id):
			g.spots[id]["on"] = d.want == 0.0
		await tick()

const COUNTER := Vector3(-5.99, 0.97, 10.04)

# 계산하는 동안에도 마음대로 둘러보고 움직인다
func buy() -> void:
	var b: Node3D = g.drop()
	await glide(b, Transform3D(Basis(Vector3.UP, 0.4), COUNTER), 0.45)
	sfx.play("put_cup", -9.0, COUNTER)
	await wait(0.5)
	sfx.play("barcode", -2.0, COUNTER)
	await wait(0.6)
	await line("store_c1", clerk, 0.4)
	await line("store_c2", clerk, 0.5)
	await line("store_n1")
	clerk.feel({"brow_up": 0.4})
	await line("store_c3", clerk, 0.3)
	g.spot("pick", COUNTER + Vector3(0, 0.12, 0), "물 챙기기", 1.8, 0.16)
	task("물 챙기기", ["pick"])
	await press("pick")
	g.unspot("pick")
	done()
	sfx.play("bottle", -6.0)
	line("store_c4", clerk)
	await glide(b, g.cam.global_transform * Transform3D(Basis(), Vector3(0.05, -0.55, -0.35)), 0.4)
	b.visible = false
	clerk.feel({})

# ================= 관리실 =================
const SEAT := Vector3(8.75, 1.16, -1.02)
const STAND := Vector3(9.35, 0.0, -0.75)
const BAE_SEAT := Vector3(8.75, 0.0, -2.41)
const PAPER := Vector3(8.75, 0.73, -1.61)
var office_door: Door

func office(_first: bool) -> void:
	hud.black = 1.0
	await g.enter("villa")
	g.feet = g.place.ground(Vector3(9.75, 0, 3.2))
	g.eye_y = g.feet.y
	g.yaw = PI / 2 - 0.15
	g.pitch = 0.02
	villa_ready()
	sfx.bed({"indoor": -2.0, "wind": -16.0}, 1.0)
	sfx.near("clock", "clock", Vector3(8.6, 2.0, -3.4), 6.0, 1.2)
	bae = await g.bring("bae", Vector3(8.15, 0, 2.55), -PI / 2 - 0.3)
	bae.step_snd = "step_floor"
	bae.step_db = -9.0
	bae.eyes_on = me
	bae.feel({"smile": 0.35})
	await wait(0.3)
	sfx.play("glass_shut", -13.0, Vector3(10.3, 1.1, 3.3), "Hall")
	g.lit(bae, 0.22)
	looks()
	g.free = true
	await fade(0.0, 1.0)
	await line("office_b1", bae)
	line("office_b2", bae)
	await wait(1.0)
	bae.eyes_on = null
	g.lit(null)
	bae_in()
	g.spot("desk_", Vector3(8.75, 0.9, -1.0), "", 0.0, 0.2, 9.0)
	task("관리인 따라가기", ["desk_"])
	await until(func(): return bae.pose == "sit" and near(Vector3(8.75, 0, -1.2), 1.9) and g.zone_at(g.feet) == "office")
	g.unspot("desk_")
	done()
	g.lit(bae, 0.22)
	chair_loop()
	await contract()
	g.store("stairs")

# 의자에는 앉아도 되고 안 앉아도 된다. 걷는 키를 누르면 일어선다
func chair_loop() -> void:
	var c: Node3D = g.place.find("CHAIR_ME")
	while g.place and g.place.key == "villa" and bae in g.cast:
		if did.has("chair") and g.seat == null and g.free:
			did.erase("chair")
			g.unspot("chair")
			sfx.play("chair", -8.0, Vector3(8.75, 0.2, -1.0))
			c.visible = false
			var from: Vector3 = me()
			g.seat = {"at": from, "yaw": 0.0, "lim": 1.9}
			await slide(0.0, 1.0, 0.9, func(k): g.seat["at"] = from.lerp(SEAT, k) + Vector3(0, 0.05 * sin(k * PI), 0))
			g.sit(SEAT, STAND, 0.0, 1.9)
		elif g.seat == null and not g.spots.has("chair"):
			if not c.visible:
				c.visible = true
				sfx.play("chair", -10.0, Vector3(8.75, 0.2, -1.0))
			g.spot("chair", Vector3(8.75, 0.80, -0.95), "의자에 앉기", 1.7, 0.2)
		await tick()
	g.unspot("chair")

const WHEN := {"office": 52, "stairs": 54, "room": 55, "water": 57, "beer": 59}      # 밤 열한 시 몇 분

func villa_ready() -> void:
	g.clocks(["CLOCK0", "CLOCK1", "CLOCK2", "CLOCK3", "CLOCK4", "CLOCK5", "IT_CLOCK"], 23, WHEN.get(g.save.get("at", ""), 52))
	g.place.find("MINE").visible = false
	g.place.find("BANCHAN").visible = false
	g.place.find("MY_SHOES").visible = false
	g.place.find("KEYRING").visible = true
	room_light(false)
	sensor(false)
	sensor_loop()

# 관리실의 살림: 가까이 가면 한 번씩 볼 수 있다
func looks() -> void:
	var l := {"clocks": [Vector3(7.45, 2.05, -3.62), "시계 보기"], "coats": [Vector3(7.05, 1.4, -2.3), "코트 보기"],
		"frames": [Vector3(10.2, 1.5, -1.9), "액자 보기"], "mail": [Vector3(2.2, 1.35, 6.5), "우편함 보기"]}
	for k in l:
		g.spot(k, l[k][0], l[k][1], 1.6, 0.25)
	while g.place and g.place.key == "villa" and not l.is_empty():
		for k in l.keys():
			if did.has(k):
				say("look_" + k)
				g.unspot(k)
				l.erase(k)
		await tick()

func bae_in() -> void:
	office_door = g.door("office", ["DOOR_OFFICE"], Vector3(8.83, 0, -0.03), Vector3(0.84, 0, 0), -1.75)
	office_door.auto = false
	office_door.snd_open = "wood_open"
	office_door.snd_shut = "wood_shut"
	office_door.bus = "Hall"
	await bae.go(Vector3(9.75, 0, 0.85), 1.15)
	bae.turn_to = 0.2
	await wait(0.35)
	bae.reach("L", 1.0, Vector3(0.05, 1.05, 0.42))
	await wait(0.4)
	office_door.open()
	await wait(0.5)
	bae.reach("L", 0.0)
	await bae.go(BAE_SEAT + Vector3(0.62, 0, 0.1), 1.0)
	bae.solid = false
	bae.turn_to = PI
	await slide(0.0, 1.0, 0.6, func(k): bae.at = (BAE_SEAT + Vector3(0.62, 0, 0.1)).lerp(BAE_SEAT, k))
	sfx.play("chair", -9.0, BAE_SEAT)
	bae.pose = "sit"
	bae.lift = BAE_LIFT
	bae.yaw = PI
	bae.eyes_on = me

const BAE_LIFT := -0.38

# 종이를 들어 읽는다. zoom이면 이름 칸을 가까이 본다
func paper_up(sec := 0.45) -> void:
	sfx.play("paper", -4.0)
	hud.paper = {"a": 0.0, "zoom": 0.0, "name": "", "write": false}
	await slide(0.0, 1.0, sec, func(k): hud.paper["a"] = k)

func paper_down() -> void:
	sfx.play("paper", -7.0)
	await slide(1.0, 0.0, 0.3, func(k): hud.paper["a"] = k)
	hud.paper = {}

func contract() -> void:
	await line("office_b3", bae)
	await line("office_n1")
	await line("office_b4", bae)
	g.spot("paper_", PAPER, "계약서 읽기", 1.7, 0.14)
	task("계약서 읽기", ["paper_"], "office_me1")
	await press("paper_")
	g.unspot("paper_")
	done()
	await paper_up()
	say("office_me2")
	await wait(2.5)
	ask(["E"], "내려놓기")
	did.erase("paper")
	await until(func(): return did.has("paper"))
	unask()
	await paper_down()
	await wait(0.3)
	await line("office_n2")
	await line("office_b5", bae)
	await line("office_n3")
	bae.feel({"smile": 0.1})
	await wait(0.7)
	await line("office_b6", bae, 0.5)
	bae.feel({"smile": 0.35})
	await line("office_b7", bae)
	g.spot("name_", PAPER, "이름 쓰기", 1.7, 0.14)
	task("계약서에 이름 쓰기", ["name_"], "office_me3")
	await press("name_")
	g.unspot("name_")
	done()
	await paper_up(0.4)
	await slide(0.0, 1.0, 0.7, func(k): hud.paper["zoom"] = k)
	hud.write(true)
	var n := [""]
	var last := [0.0]
	var scr := func(_t):
		if hud.clock - last[0] > 0.45:
			last[0] = hud.clock
			sfx.play("pen", -6.0)
	hud.edit.text_changed.connect(scr)
	hud.signed.connect(func(t): n[0] = t, CONNECT_ONE_SHOT)
	await until(func(): return n[0] != "")
	hud.edit.text_changed.disconnect(scr)
	hud.write(false)
	g.player_name = n[0]
	hud.paper["name"] = n[0]
	g.note("[이름] " + ("씀" if n[0] != "" else "없음"))
	await wait(0.7)
	await said("office_me4", 0.3)
	await paper_down()
	await line("office_b8", bae)
	line("office_b9", bae)
	var kr: Node3D = g.place.find("KEYRING")
	g.spot("keys", kr.global_position + Vector3(0, 0.03, 0), "열쇠 받기", 1.9, 0.13)
	task("열쇠 받기", ["keys"])
	await press("keys")
	g.unspot("keys")
	done()
	kr.visible = false
	sfx.play("keys", -4.0, kr.global_position)
	await line("office_b10", bae, 0.4)

# ================= 계단 =================
var door402: Door
const PARCEL := Vector3(6.62, 8.10, 0.42)

# 어제 부친 상자가 402호 문 옆에 와 있다
func parcel() -> void:
	box = g.prop("BoxParcel")
	g.add_child(box)
	g.layers(box, 1)
	box.global_transform = Transform3D(Basis(Vector3.UP, 0.12), PARCEL)
	g.place.gate("parcel", true, PARCEL + Vector3(-0.12, 0, 0), PARCEL + Vector3(0.2, 0, 0))

func stairs(first: bool) -> void:
	if first:
		hud.black = 1.0
		await g.enter("villa")
		villa_ready()
		g.place.find("KEYRING").visible = false
		g.feet = g.place.ground(Vector3(9.3, 0, 0.8))
		g.eye_y = g.feet.y
		g.yaw = PI / 2
		sfx.bed({"indoor": -2.0, "wind": -16.0}, 1.0)
		await fade(0.0, 1.0)
	g.free = true
	parcel()
	door402 = g.door("402", ["DOOR_402", "LEAF"], Vector3(5.36, 8.1, -0.03), Vector3(0.88, 0, 0), -1.5)
	door402.auto = false
	door402.snd_open = "steel_open"
	door402.snd_shut = "steel_shut"
	door402.bus = "Hall"
	door402.sec = 1.3
	g.spot("up", Vector3(-0.2, 1.0, 4.35), "", 0.0, 0.1, 14.0)
	g.spot("402", Vector3(6.17, 9.1, 0.05), "열쇠로 열기", 1.6, 0.16, 8.0)
	g.spots["402"]["on"] = false
	task("402호로 올라가기", ["up", "402"], "stairs_me1")
	isul = await g.bring("isul", Vector3(-3.0, 6.75, 2.2), -PI / 2)
	isul.visible = false
	isul.step_snd = "step_slip"
	isul.step_db = -13.0                  # 위층 바닥 너머에서는 희미하게
	await until(func(): return g.feet.y > 1.5)
	g.unspot("up")
	g.lit(null)
	if bae and bae in g.cast:
		g.send_off(bae)
	await until(func(): return g.feet.y > 3.95)
	await meet()
	g.spots["402"]["on"] = true
	g.goals = ["402"]
	await until(func(): return g.feet.y > 7.6 and g.feet.x > 0.5)
	task("402호 문 열기", ["402"], "stairs_me3")
	await press("402")
	done()
	g.unspot("402")
	sfx.play("keys", -8.0)
	await wait(0.7)
	sfx.play("unlock", -8.0, Vector3(6.17, 9.05, 0.0), "Hall")
	await wait(0.6)
	door402.open()
	g.spot("parcel", PARCEL + Vector3(0, 0.25, 0), "이삿짐 들기", 1.8, 0.22, 9.0)
	task("이삿짐 들기", ["parcel"], "stairs_me4")
	await press("parcel")
	g.unspot("parcel")
	done()
	await lift_box()

# 바닥의 상자를 두 팔로 안아 든다
func lift_box() -> void:
	g.place.gate("parcel", false)
	sfx.play("box", -10.0, box.global_position)
	var from := box.global_transform
	await slide(0.0, 1.0, 0.7, func(k): box.global_transform = from.interpolate_with(g.box_at(), k))
	g.box = box
	box = null

# 3층에 올라설 즈음 위에서 슬리퍼 끄는 소리가 들리고, 이설이 난간을 짚으며 내려온다. 나는 마음대로 움직인다
func meet() -> void:
	isul.put(g.place.sole(Vector3(-2.75, 6.75, 2.3)), PI)
	isul.visible = true
	isul.solid = true
	isul.rail = true
	isul.eyes_on = null
	hear("위층에서 슬리퍼 끄는 소리", 2.4)
	await until(func(): return g.feet.y > 4.55 or g.feet.x > -0.4 and g.feet.y > 4.4)
	coming()
	g.lit(isul, 0.5)
	await until(func(): return absf(g.feet.y - isul.at.y) < 1.5 and me().distance_to(isul.eye_pos()) < 2.05 and isul.at.z > 3.6)
	met = true
	isul.stop()
	isul.step_db = -8.0
	isul.eyes_on = me
	g.lit(isul, 0.85)
	await wait(0.6)
	await line("stairs_i1", isul, 0.4)
	await line("stairs_n1")
	isul.feel({"mouth_down": 0.35, "brow_sad": 0.5})
	await wait(0.4)
	await line("stairs_i2", isul, 0.3)
	isul.feel({"mouth_down": 0.35})
	isul.eyes_on = null
	leave_isul()
	await wait(1.0)
	say("stairs_me2")

var met := false

func coming() -> void:
	await isul.go(g.place.ground(Vector3(-2.72, 6.75, 3.98)), 0.8)
	if not met:
		await isul.go(g.place.ground(Vector3(0.45, 5.4, 4.02)), 0.8)

# 나를 비켜 아래층으로 내려간다
func leave_isul() -> void:
	if isul.at.x < 0.3:
		await isul.go(g.place.ground(Vector3(0.45, 5.4, 4.02)), 0.8)
	g.lit(null)
	await isul.go(g.place.ground(Vector3(0.55, 5.4, 2.9)), 0.85)
	await isul.go(g.place.ground(Vector3(-2.72, 4.05, 2.5)), 0.85)
	isul.step_db = -13.0
	await isul.go(g.place.ground(Vector3(-2.72, 4.05, 4.0)), 0.85)
	await isul.go(g.place.ground(Vector3(0.6, 2.7, 4.0)), 0.85)
	await isul.go(g.place.ground(Vector3(8.0, 2.7, 0.8)), 0.95)
	if isul in g.cast:
		g.send_off(isul)

# ================= 402호 =================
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

func fridge_near() -> void:
	sfx.near("fridge", "cooler", Vector3(6.4, 8.6, -1.3), -6.0, 0.8)

func in_room(first: bool) -> void:
	if not first:
		return
	hud.black = 1.0
	await g.enter("villa")
	villa_ready()
	g.feet = g.place.ground(Vector3(5.7, 8.22, -2.0))
	g.eye_y = g.feet.y
	g.yaw = 0.1
	g.pitch = -0.1
	room_light(true)
	door402 = g.door("402", ["DOOR_402", "LEAF"], Vector3(5.36, 8.1, -0.03), Vector3(0.88, 0, 0), -1.5)
	door402.auto = false
	door402.snd_shut = "steel_shut"
	door402.bus = "Hall"
	door402.open(true)
	sfx.bed({"indoor": -3.0, "wind": -14.0}, 1.0)
	fridge_near()
	g.place.find("MY_SHOES").visible = true
	place_all()

# 물건: [이름, 부르는 이름, 노드들, 놓을 수 있는 곳, 놓는 소리]. 놓고 하는 말은 lines.json의 item_*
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

func room(first: bool) -> void:
	if first:
		await in_room(true)
		g.place.find("MINE").visible = false
		room_light(false)
		g.box = g.prop("BoxParcel")
		g.add_child(g.box)
		g.layers(g.box, 1)
		g.feet = g.place.ground(Vector3(5.8, 8.1, 0.7))
		g.eye_y = g.feet.y
		await fade(0.0, 1.0)
		g.free = true
	fridge_near()
	g.spot("light", SWITCH, "불 켜기", 1.5, 0.1, 5.0)
	g.spots["light"]["in"] = "room402"
	task("불 켜기", ["light"])
	await until(func(): return g.zone_at(g.feet) == "room402" or did.has("light"))
	g.layers(g.box, 4)
	if not did.has("light"):
		say("room_me1", true)
		await press("light")
	sfx.play("switch", -12.0, SWITCH)
	room_light(true)
	g.unspot("light")
	done()
	g.place.find("MY_SHOES").visible = true
	sfx.play("cloth", -14.0)
	await wait(0.5)
	say("room_me2")
	var floor_at := Vector3(5.05, 8.222, -3.65)
	g.spot("down", floor_at + Vector3(0, 0.1, 0), "이삿짐 내려놓기", 1.9, 0.3)
	task("이삿짐 내려놓기", ["down"], "room_me3")
	await press("down")
	g.unspot("down")
	done()
	box = g.box
	g.box = null
	await glide(box, Transform3D(Basis(Vector3.UP, 0.35), floor_at), 0.55)
	sfx.play("put_hard", -9.0, floor_at)
	await wait(0.45)
	sfx.play("tape", -4.0, floor_at)
	hear("테이프 뜯는 소리", 1.6)
	await wait(0.5)
	var op: Node3D = g.prop("BoxOpen")
	g.add_child(op)
	g.layers(op, 4)
	op.global_transform = box.global_transform
	box.queue_free()
	box = op
	sfx.play("box", -8.0, floor_at)
	(g.place.find("MINE") as Node3D).visible = true
	(g.place.find("MOMNOTE") as Node3D).visible = false
	for it in ITEMS:
		for n in nodes_of(it):
			(n as Node3D).visible = false
	task("이삿짐 정리하기", ["box"], "room_me4")
	await unpack(floor_at)
	await wait(0.6)
	say("room_me5")
	await minded()
	sfx.play("box", -6.0, floor_at)
	box.queue_free()
	box = null

func unpack(floor_at: Vector3) -> void:
	var put := {}
	var used := []
	for it in ITEMS:
		var id: String = it[0]
		g.spot("box", floor_at + Vector3(0, 0.28, 0), "%s 꺼내기" % it[1], 1.8, 0.25)
		if it != ITEMS[0]:
			task("%s 꺼내기" % it[1], ["box"])
		await press("box")
		g.unspot("box")
		var ns := nodes_of(it)
		var hold := Node3D.new()
		g.add_child(hold)
		for i in ns.size():
			var n: Node3D = ns[i]
			n.visible = true
			n.reparent(hold, false)
			var o: Vector3 = SPREAD[id][i] if SPREAD.has(id) else Vector3.ZERO
			n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(TILT[id][i] if TILT.has(id) else 0.0)), o)
		sfx.play("cloth" if id == "blanket" else "box", -16.0)
		g.take(hold, HOLD.get(id, Transform3D(Basis(), Vector3(0.12, -0.27, -0.50))))
		var open_ := (it[3] as Array).filter(func(s): return not s in used)
		for s in open_:
			g.spot("put:" + s, (PUTS[s][0] as Vector3) + Vector3(0, 0.05, 0), "%s에 놓기" % PUTS[s][2], 1.9, 0.12, 6.0)
		task("%s 놓을 곳 고르기" % it[1], open_.map(func(s): return "put:" + s))
		var got := [""]
		await until(func():
			for s in open_:
				if did.has("put:" + s):
					got[0] = s
					return true
			return false)
		did.erase("put:" + String(got[0]))
		for s in open_:
			g.unspot("put:" + s)
		done()
		used.append(got[0])
		put[id] = got[0]
		g.drop()
		var mine: Node3D = g.place.find("MINE")
		for i in ns.size():
			(ns[i] as Node3D).reparent(mine, true)
			glide(ns[i], rest_at(it, i, got[0]), 0.38)
		await wait(0.36)
		sfx.play(it[4], -8.0, PUTS[got[0]][0])
		hold.queue_free()
		say("item_" + id)
		await wait(0.3)
	g.save["put"] = put

const HOLD := {
	"cups": Transform3D(Basis(), Vector3(0.06, -0.24, -0.46)),
	"plant": Transform3D(Basis(), Vector3(0.10, -0.42, -0.58)),
	"clock": Transform3D(Basis(), Vector3(0.13, -0.25, -0.46)),
	"blanket": Transform3D(Basis(), Vector3(0.06, -0.42, -0.62)),
	"books": Transform3D(Basis(Vector3(1, 0, 0), 0.7), Vector3(0.10, -0.22, -0.48)),
	"photo": Transform3D(Basis(Vector3(1, 0, 0), -0.25), Vector3(0.05, -0.24, -0.50)),
}

# ================= 냉장고와 태오 (놀람 1) =================
func water(first: bool) -> void:
	if first:
		await in_room(true)
		await fade(0.0, 1.0)
	g.free = true
	if not is_instance_valid(bottle):
		bottle = g.prop("WaterBottle")
		g.add_child(bottle)
	bottle.visible = true
	g.layers(bottle, 4)
	sfx.play("bottle", -6.0)
	g.take(bottle, IN_HAND)
	g.spot("fridge", Vector3(6.14, 8.85, -1.45), "냉장고 열기", 1.6, 0.25)
	task("물을 냉장고에 넣기", ["fridge"], "water_me1")
	await press("fridge")
	g.unspot("fridge")
	done()
	g.free = false
	var fd: Node3D = g.place.find("FRIDGE_DOOR")
	var r0 := fd.transform
	# 냉장고 앞에 쪼그려 앉는다. 문이 현관 쪽을 가린다
	var to: Vector3 = g.place.ground(Vector3(5.42, 8.22, -1.62))
	var from: Vector3 = g.feet
	g.lead(Vector3(6.45, 8.72, -1.32), 0.5)
	slide(0.0, 1.0, 0.8, func(k):
		g.feet = from.lerp(to, k)
		g.eye_y = g.feet.y
		g.crouch = 0.62 * k)
	await wait(0.45)
	sfx.play("fridge_open", -8.0, Vector3(6.2, 8.8, -1.3))
	fridge_glow(true)
	await slide(0.0, 1.0, 0.75, func(k): fd.transform = r0 * Transform3D(Basis(Vector3.UP, FRIDGE_A * k), Vector3.ZERO))
	taeo = await g.bring("taeo", Vector3(5.62, 8.10, -0.42), 0.35)
	taeo.set_layer(LIT)
	taeo.solid = false
	taeo.eyes_on = null
	taeo.visible = false
	await wait(0.35)
	var b: Node3D = g.drop()
	await glide(b, Transform3D(Basis(Vector3.UP, 0.3), Vector3(6.44, 8.79, -1.22)), 0.5)
	sfx.play("bottle", -7.0, b.global_position)
	await wait(0.9)
	taeo.visible = true
	taeo.eyes_on = me
	var beer: Node3D = g.prop("Beer")
	g.add_child(beer)
	g.layers(beer, 4)
	taeo.reach("R", 1.0, Vector3(-0.17, 1.12, 0.33))
	taeo.arm["R"][0] = 1.0
	taeo.hold(beer, "R", Person.GRIP)
	taeo.feel({"wide": 0.7, "brow_up": 0.8, "mouth_o": 0.25})
	g.spot("shut", Vector3(5.98, 8.85, -1.06), "냉장고 닫기", 2.2, 0.3)
	g.free = true
	g.still = true
	g.lead(Vector3(6.35, 8.80, -1.30), 0.5)
	g.hover = "shut"
	ask(["E"], "냉장고 닫기")
	g.keys_led = true
	await press("shut")
	g.keys_led = false
	unask()
	g.unspot("shut")
	g.free = false
	g.still = false
	# 문이 닫히면서 옆에 선 사람이 드러난다
	var soft: bool = hud.soft
	var t := 0.95 if soft else 0.42
	sfx.play("fridge_shut", -5.0, Vector3(6.2, 8.8, -1.3))
	slide(0.62, 0.05, t + 0.35, func(k): g.crouch = k)
	g.lead(func(): return taeo.eye_pos(), 0.62 if soft else 0.26)
	await slide(1.0, 0.0, t, func(k): fd.transform = r0 * Transform3D(Basis(Vector3.UP, FRIDGE_A * k), Vector3.ZERO))
	fridge_glow(false)
	sfx.play("gasp", -14.0 if soft else -5.0)
	sfx.play("can_fumble", -14.0 if soft else -6.0, taeo.hand_pos("R"))
	g.shake = 0.3 if soft else 1.0
	g.lit(taeo, 0.30, Color(1.0, 0.86, 0.66))
	startled()
	await wait(0.6)
	line("taeo_t1", taeo)
	await wait(0.6)
	g.lead(func(): return taeo.eye_pos(), 0.6)
	await wait(1.4)
	# 놀란 것은 여기까지. 이제부터는 마음대로 움직이면서 듣는다
	slide(g.crouch, 0.0, 0.5, func(k): g.crouch = k)
	taeo.feel({"smile": 0.45, "brow_sad": 0.35})
	g.unlead()
	taeo.solid = true
	g.free = true
	await line("taeo_n1")
	taeo.feel({"smile": 0.6, "eye_joy": 0.25})
	await line("taeo_t2", taeo)
	await line("taeo_t3", taeo)
	taeo.reach("R", 1.0, Vector3(-0.10, 1.16, 0.50))
	line("taeo_t4", taeo)
	g.spot("gift", func(): return taeo.hand_pos("R"), "맥주 받기", 2.2, 0.2)
	task("맥주 받기", ["gift"])
	await press("gift")
	g.unspot("gift")
	done()
	taeo.held = null
	g.take(beer, IN_HAND2)
	sfx.play("can_put", -14.0)
	taeo.reach("R", 0.0)
	await line("taeo_n2")
	await line("taeo_t5", taeo)
	taeo.feel({"smile": 0.7, "eye_joy": 0.3})
	await line("taeo_t6", taeo, 0.4)
	taeo.feel({"smile": 0.4})
	await line("taeo_t7", taeo, 0.1)
	go_home()
	await wait(0.8)
	self.beer_can = beer

static var IN_HAND2 := Transform3D(Basis.from_euler(Vector3(0.1, 0.3, -0.08)), Vector3(0.17, -0.24, -0.42))
const FRIDGE_A := 1.75
var beer_can: Node3D

func startled() -> void:
	# 뒤로 반걸음 물러나며 캔을 고쳐 쥔다
	var a: Vector3 = taeo.at
	taeo.reach("R", 1.0, Vector3(-0.10, 1.30, 0.30))
	taeo.reach("L", 1.0, Vector3(0.12, 1.24, 0.32))
	await slide(0.0, 1.0, 0.38, func(k): taeo.at = a + Vector3(0.0, 0.0, 0.20) * k)
	await wait(0.5)
	taeo.reach("L", 0.0)
	taeo.reach("R", 1.0, Vector3(-0.17, 1.10, 0.33))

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

func go_home() -> void:
	taeo.eyes_on = null
	taeo.step_snd = "step_squeak"
	taeo.step_db = -10.0
	hear("새 운동화가 찍찍거리는 소리", 2.2)
	await taeo.go(g.place.ground(Vector3(5.8, 8.1, 0.35)), 1.05)
	taeo.set_layer(8)
	shut402()
	await taeo.go(g.place.ground(Vector3(9.25, 8.1, 0.55)), 1.15)
	sfx.play("steel_open", -14.0, Vector3(9.25, 9.0, 0.0), "Hall")
	await wait(1.4)
	sfx.play("steel_shut", -12.0, Vector3(9.25, 9.0, 0.0), "Hall")
	if taeo in g.cast:
		g.send_off(taeo)

# 내가 방 안에 있을 때 문이 닫힌다
func shut402() -> void:
	await until(func(): return g.zone_at(g.feet) == "room402" and g.feet.z < -0.35)
	door402.shut()

# ================= 불을 끈다 =================
func beer(first: bool) -> void:
	if first:
		await in_room(true)
		door402.shut(true)
		beer_can = g.prop("Beer")
		g.add_child(beer_can)
		g.layers(beer_can, 4)
		g.take(beer_can, IN_HAND2)
		await fade(0.0, 1.0)
	g.free = true
	var at := Vector3(5.86, 8.942, -5.42)
	g.spot("desk", at + Vector3(0, 0.06, 0), "맥주 놓기", 1.8, 0.14, 7.0)
	task("맥주를 탁자에 놓기", ["desk"], "beer_me1")
	await press("desk")
	g.unspot("desk")
	done()
	var b: Node3D = g.drop()
	await glide(b, Transform3D(Basis(Vector3.UP, 0.7), at), 0.35)
	sfx.play("can_put", -8.0, at)
	await wait(0.5)
	g.spot("light", SWITCH, "불 끄기", 1.5, 0.1, 9.0)
	task("불 끄고 자기", ["light"], "beer_me2")
	await press("light")
	g.unspot("light")
	done()
	sfx.play("switch", -11.0, SWITCH)
	sensor_auto = false
	sensor(true)
	room_light(false)
	sfx.bed({"indoor": -10.0}, 3.0)
	# 센서등만 남았다가 저절로 꺼진다
	await minded()
	await wait(3.0)
	sfx.play("switch", -17.0, Vector3(5.75, 10.4, -0.8))
	sensor(false)
	sfx.bed({}, 2.0)
	sfx.hush_near()
	await wait(0.5)
	g.free = false

func ending() -> void:
	await fade(1.0, 0.25)
	g.store("night1")
	g.leave()
	sfx.bed({}, 2.0)
	await wait(1.6)
	await card("title", "세", 5.5)
	await wait(0.8)
	await card("line", "첫째 밤은 아직 만들고 있습니다", 3.6)
	await wait(0.4)
	g.finish()
