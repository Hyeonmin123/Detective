# 일곱째 날. 문이 내 것 하나(이설을 지켰으면 둘) 남았다 → 소리가 없는 골목 → 관리인이 새 계약서를 들고 온다 → '빌려준다' [초안]
extends Night

const STEPS := ["d7"]
const CHAIR := Vector3(6.86, 8.1, 0.36)        # 문 씨가 두고 간 의자
const ON_CHAIR := CHAIR + Vector3(0.0, 0.470, 0.02)
const WINDOW := Vector3(10.30, 9.55, 0.75)
var bae: Person

func d7(_first: bool) -> void:
	hud.black = 1.0
	await card("line", "일곱째 날", 2.6)
	g._want(["res://se/people/bae.glb"])
	await house(7, 17, 40, 0.45, [])
	past_rows(7)
	ledger_book = add("Ledger", LEDGER_ON, 1)
	door402.leaves.append([ledger_book, LEDGER_ON])
	g.place.find("MY_SHOES").visible = true
	add("Chair", Transform3D(Basis(Vector3.UP, 0.0), CHAIR), 1)
	in_bed()
	sfx.bed({"indoor": -8.0, "wind": -18.0}, 1.5)
	g.free = true
	await fade(0.0, 1.6)
	room_door()
	await go_out("복도에 나가 보기")
	sfx.bed({"indoor": -5.0, "wind": -17.0}, 1.2)
	# 문짝에 가리지 않는 데까지 나와서 복도를 둘러본다
	g.spot("hall_", Vector3(7.9, 9.3, 1.1), "", 0.0, 0.1, 9.0)
	g.goals = ["hall_"]
	await until(func(): return g.feet.z > 0.4 and g.feet.x > 6.5, 9.0)
	g.unspot("hall_")
	g.goals = []
	if g.feet.x > 6.4:
		door402.shut()
		await wait(0.8)
	cue = {"look": Vector3(2.35, 9.2, 0.3)}
	await wait(2.2)
	await said("d7_me1" if paid("isul") else "d7_me2", 0.8)
	cue = {}
	# 창밖으로 골목이 보이는데 아무 소리도 나지 않는다
	await do_("win", WINDOW, "창문 열기", "창문 열고 골목 내려다보기", "", 0.35, 2.1)
	sfx.play("window_up", -5.0, WINDOW, "Hall")
	await wait(0.6)
	sfx.bed({}, 1.4)
	cue = {"look": WINDOW + Vector3(0.0, -0.15, 0.0)}
	await wait(2.2)
	hear("골목에서 아무 소리도 나지 않는다", 3.0)
	await wait(3.4)
	cue = {}
	sfx.bed({"indoor": -9.0}, 3.0)
	await _bae_up()
	await _talk()
	await _leave_paper()
	await _read_paper()
	await go_home_("방에 들어가 세 시 기다리기")
	_light_loop()
	if not room_on:
		task("불 켜기", ["light"])
		await until(func(): return room_on)
		done()
	await do_("sit", Vector3(4.40, 8.85, -5.20), "침대 끝에 앉기", "침대 끝에 앉아 세 시 기다리기", "", 0.3, 1.9)
	g.free = false
	g.unspot("402")
	sfx.play("bed", -10.0, Vector3(4.2, 8.7, -5.3))
	await fade(1.0, 1.1)
	await minded()
	clear_made()

var paper_: Node3D
func _bae_up() -> void:
	bae = await g.bring("bae", g.place.sole(Vector3(-2.3, 6.75, 4.2)), 0.0)
	bae.solid = true
	bae.step_snd = "step_floor"
	bae.step_db = -9.0
	bae.stair_speed = 0.95
	paper_ = add("Contract", Transform3D(), 1 | 8)
	bae.reach("R", 1.0, Vector3(-0.16, 1.10, 0.30))
	bae.hold(paper_, "R", Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)) * Basis(Vector3.RIGHT, 0.35), Vector3(-0.10, 0.05, 0.02)))
	hear("계단을 올라오는 발소리", 2.4)
	bae.go(g.place.ground(Vector3(4.10, 8.1, 0.85)), 1.0)
	bae.eyes_on = func(): return me() if bae.at.y > 7.9 else bae.at + Vector3(0, 1.4, 0)
	g.spot("bae", func(): return bae.at + Vector3(0, 1.3, 0), "", 0.0, 0.2, 16.0)
	task("올라온 관리인 만나기", ["bae"])
	await until(func(): return bae.at.y > 8.0 and near(bae.at, 2.4))
	bae.stop()
	bae.eyes_on = me
	g.unspot("bae")
	done()

func _talk() -> void:
	g.lit(bae, 0.4)
	bae.feel({"smile": 0.45})
	cue = {"look": func(): return bae.eye_pos()}
	await wait(0.5)
	await line("d7_b1b" if paid("color") else "d7_b1", bae, 0.5)
	await line("d7_b2", bae, 0.4)
	await line("d7_n1", null, 0.9)
	await line("d7_b3", bae, 0.5)
	bae.feel({"smile": 0.6})
	await line("d7_b4", bae, 1.4)
	await line("d7_n2", null, 1.6)
	# 화내지 않는다
	bae.feel({"smile": 0.35})
	await line("d7_b5", bae, 0.8)
	cue = {}
	g.lit(null)

# 새 계약서를 문 씨의 의자 위에 두고 내려간다
func _leave_paper() -> void:
	bae.eyes_on = null
	# 얼굴이 바짝 붙지 않게, 다가오면 내가 한 걸음 물러선다
	bae.gap = 0.95
	await bae.go(g.place.ground(Vector3(6.55, 8.1, 1.02)), 1.0, -0.35)
	bae.eyes_on = ON_CHAIR
	bae.reach("R", 1.0, Vector3(-0.10, 0.78, 0.46))
	await wait(0.8)
	bae.held = null
	paper_.global_transform = Transform3D(Basis(Vector3.UP, 0.18) * flat_(paper_), ON_CHAIR)
	sfx.play("paper", -8.0, ON_CHAIR)
	bae.reach("R", 0.0)
	await wait(0.6)
	bae.eyes_on = me
	await wait(1.2)
	bae.eyes_on = null
	bae.gap = 0.42
	bae.solid = g.feet.x > bae.at.x
	bae.go(g.place.ground(Vector3(-2.3, 6.75, 4.2)), 1.05)
	_gone()

func _gone() -> void:
	await until(func(): return not bae in g.cast or bae.at.y < 7.0)
	if bae in g.cast:
		g.send_off(bae)

# 얇은 쪽이 위를 보게 눕힌다
func flat_(_o: Node3D) -> Basis:
	return Basis()

func _read_paper() -> void:
	await do_("paper_", ON_CHAIR + Vector3(0, 0.03, 0), "계약서 읽기", "관리인이 두고 간 새 계약서 읽기", "", 0.2, 1.8)
	sfx.play("paper", -4.0)
	hud.paper = {"a": 0.0, "zoom": 0.0, "name": "", "write": false, "room": "203호", "press": my_name(), "mark": "빌려준다", "mark_k": 0.0}
	g.note("[계약서] 203호")
	await slide(0.0, 1.0, 0.45, func(k): hud.paper["a"] = k)
	await wait(2.6)
	await slide(0.0, 1.0, 0.7, func(k): hud.paper["mark_k"] = k)
	await said("d7_me3", 0.8)
	ask(["E"], "내려놓기")
	did.erase("paper")
	await until(func(): return did.has("paper"))
	unask()
	sfx.play("paper", -7.0)
	await slide(1.0, 0.0, 0.3, func(k): hud.paper["a"] = k)
	hud.paper = {}
