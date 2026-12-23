# 6. 먼저 자
# 빈방에서 언니를 기다린다. 언니인 척하는 메시지가 오고, 밤새 문밖에 누가 있다.
# 여기까지는 사람이 저지른 일로 보여야 한다 [확정]. 모든 기척의 주인은 앞선 밤의 나다 (옛_일곱밤/흐름.md 5장 '뒤집힌 밤').
extends Chapter

const LOOK := {
	"laptop": "노트북은 덮여 있네. 회사 거라 건드리면 혼난다.",
	"ramen": "라면도 그대로네.",
	"shoes": "슬리퍼가 없네. 잠깐 내려갔나.",
	"light": "전등 나갔나 보네.",
	"bed": "이불이 그대로네. 누웠던 것 같지는 않아.",
	"door": "언니 올 때까지 안에 있을래.",
	"latch": "걸쇠 걸면 언니가 못 들어오잖아.",
}
const SEE := {
	"C5": "순돌이네. 언니 열네 살 때 무지개다리 건넜는데. 밥그릇을 맨날 베란다에 뒀었지.",
	"C7": "내일 10시에 약속 있나 보네. 별표까지 쳐 놓고.",
	"C8": "'샴푸 삼. 됬다' ㅋㅋ 아직도 '됬다'라고 쓰네.",
	"V6": "물 떨어지는 소리가 여기서 나는구나.",
	"V5": "주차장이랑 편의점이 보인다. 지나가는 사람도 없네.",
	"C6": "순돌이 사진이 또 있네. 뒤에 뭐라고 써 있는데.",
	"C3": "복도엔 아무도 없네.",
}
const READ := {
	"mj": "주원 오빠가 지금 온다고 했네. 근데 왜 안 오지.",
	"dg": "11시 36분에 뭘 보냈다가 지웠네.",
	"mom": "엄마한테는 원래 반나절 있다가 답장하는구나.",
	"self": "라면 두 개. 내 것까지 사 놨네.",
	"team": "회사 방은 봐도 모르겠다.",
}
const LATER := ["이따 볼래.", "지금 말고.", "나중에 볼게.", "이따 볼래."]

const LEVER := Vector3(2.66, 0.98, 6.94)     # 안쪽 문고리
const GAP := Vector3(2.36, 0.02, 7.0)        # 문 밑 틈

var lying := false              # 침대에 누워 있다: 이야기가 멈춰 기다린다
var nap_ok := false             # 누울 수 있는 때
var closet_ajar := false        # 닫은 옷장이 다시 열려 있다

func beats() -> Array:
	return ["empty", "unni", "police", "door", "self_room", "ring", "pound", "who"]

func opens() -> Array:
	return ["empty", "police", "door", "ring", "pound"]

func pretend(b: String) -> void:
	match b:
		"empty":
			m.state["light"] = "dim"
		"unni":
			ui.one = 1.0
			ui.have_unni = true
			m.state["phone"] = "hand"
			for x in ["초아야 미안ㅠ 나 회사 일 터져서 오늘 못 들어갈 듯 먼저 자"]:
				S.between("unni", x, 0, "01:06")
			S.picks["r1"] = {"i": 0, "t": "언니 폰 여기 있는데?"}
			S.between("choa", "언니 폰 여기 있는데?", 0, "01:06")
			S.between("unni", "먼저 자", 0, "01:06")
			S.add("unni", "chats", "mom", {"f": "them", "t": "초아 잘 도착했니", "w": "01:11"})
			S.add("unni", "chats", "mom", {"f": "me", "t": "응 초아 지금 옆에 있어 ㅎㅎ", "w": "01:12"})
			S.flags["sleepy"] = true
		"door":
			m.state["latch"] = "on"

# 이야기의 기다림은 누워 있는 동안 멈춘다
func tick() -> float:
	await tale.ticked
	while lying:
		await tale.ticked
	return tale.dt

func clear() -> void:
	super()
	nap_ok = false
	m.lead(false)
	m.frozen = false
	if m.place != "room":
		m.enter("room")
	dread.calm()
	m.man.stand(false)
	sfx.fridge = true
	ui.thumb = {}
	S.flags.erase("keep_n")

# ---------- 누른 것 ----------
func can(k: String) -> bool:
	if lying:
		return false
	if k == "!phone":
		return m.state["phone"] == "desk"
	return true

func act(k: String) -> void:
	super(k)
	match k:
		"flip":
			m.set_state({"drawer_side": "back" if m.state["drawer_side"] == "front" else "front"})
			sfx.play("scuff", -24.0, 1.5)
			if m.state["drawer_side"] == "back":
				say("2009년 9월 17일. 순돌이 온 날이네.")
		"phone":
			if tale.beat == "empty":
				say("폰은 왜 두고 갔지.")
				m.glance(m._hs_pos(m.hotspots["W"][0]))
		"closet":
			if tale.beat != "empty":
				if closet.goal > closet.AJAR + 0.05:
					closet_ajar = false
					closet.swing(closet.AJAR, 1.2)
					say("바람 들어올 데도 없는데." if did.has("saw_closet") else "아까 닫았는데.")
				else:
					say("아무도 없는 거 봤잖아.")
		"bed":
			if nap_ok and S.flags.has("sleepy"):
				_nap()
			else:
				say(LOOK["bed"])
				m.glance(Vector3(0.6, 0.5, 0.9))
		"light":
			sfx.play("click", -14.0, 1.0, "switch")
			_thought(k)
		"latch":
			if tale.beat in ["empty", "unni", "police"] or (tale.beat == "door" and not did.has("keyed")):
				_thought(k)
			elif m.state["latch"] == "off":
				m.set_state({"latch": "on"})
				done()
				sfx.play("latch", -8.0, 1.0, "lever")
			else:
				say("풀면 안 될 것 같아.")
		"door":
			if tale.beat in ["empty", "unni", "police"]:
				_thought(k)
			else:
				say("안 열 거야.")
		_:
			_thought(k)

func _thought(k: String) -> void:
	if LOOK.has(k):
		say(LOOK[k])
		for h in m.hotspots["W"]:
			if h[2] == "!" + k:
				m.glance(h[0])

func saw(k: String, first: bool) -> void:
	did["see_" + k] = 1
	if first and SEE.has(k) and not (k == "C3" and tale.beat in ["door", "pound"]):
		say(SEE[k])

func entered(ph: String, app: String, id: String) -> void:
	var k := "read_%s_%s_%s" % [ph, app, id]
	did[k] = 1
	if ph == "unni" and app == "chats" and READ.has(id) and not S.flags.has(k) and tale.beat in ["unni", "police"] and not ui.held:
		S.flags[k] = true
		say(READ[id])

func refused(ph: String) -> void:
	if ph == "unni":
		say("이건 내 폰으로 볼래. 이따가.")
		return
	S.flags["later"] = int(S.flags.get("later", 0)) + 1
	say(LATER[(int(S.flags["later"]) - 1) % LATER.size()])

func dialed(ph: String, id: String) -> void:
	dial = ph + "/" + id
	if ph == "unni":
		say("언니 폰으로 걸면 이상하잖아.")
	elif id == "mom":
		say("주무실 텐데. 언니 오면 그때 말하자.")
	elif id == "unni":
		say("걸어 봤자 내 손에서 울리겠지." if ui.have_unni else "폰이 저기 있는데 무슨 소용이야.")
	elif tale.beat != "police":
		say("온다고 했으니까 기다려 보자." if S.flags.has("called") else "신고까지 할 일은 아니야.")

# ---------- 01:00 빈방 ----------
func empty() -> void:
	S.set_time("01:00", "01:06")
	ui.one = 1.0
	ui.up = ""
	ui.no_phone = false
	ui.have_unni = false
	m.state.merge({"light": "dim", "latch": "off", "phone": "desk", "drawer_side": "front"}, true)
	m.enter("room")
	closet.set_door(closet.AJAR)
	ui.black = 1.0
	await wait(0.8)
	await card("digit", "6", 3.0)
	await wait(0.5)
	tale.trace.clear()
	tale.rec = true
	sfx.play("door", -9.0, 1.0, "door")
	fade(0.0, 1.6)
	await wait(1.1)
	sfx.play("relock", -15.0, 1.0, "lever")
	await wait(1.3)
	say("언니 자?")
	await wait(2.6)
	task("언니 찾아보기", ["!ramen", "!phone"])
	# 둘 다 보거나, 한참 둘러보거나, 먼저 옷장으로 가거나
	var left := 80.0
	while not did.has("closet") and not (did.has("ramen") and did.has("phone")) and left > 0.0:
		left -= await tick()
	if not did.has("closet"):
		await wait(3.6)
		await until(func(): return (m.view == "W" and not m.moving and ui.up == "") or did.has("closet"))
	if not did.has("closet"):
		_clink()
		await wait(2.4)
		say("언니?")
		task("옷장 열어 보기", ["!closet"])
		var again := 22.0
		while not did.has("closet"):
			again -= await tick()
			if again <= 0.0:
				again = 26.0
				sfx.play("n_rustle1", -14.0, 1.0, Vector3(0.35, 1.2, 2.9))
	await _nobody()
	tale.rec = false

func _clink() -> void:
	tale.trace.mark("clink")
	sfx.play("n_hanger", -9.0, 1.0, Vector3(0.35, 1.7, 2.9))
	hear("옷걸이 부딪히는 소리")
	closet.brush(2.8, 0.22)

# 아무도 없네 [확정]: 여기부터는 장면이 초아를 움직인다
func _nobody() -> void:
	done()
	tale.free = false
	ui.down()
	ui.no_phone = true
	var early: bool = not did.has("clinked") and tale.trace.events.filter(func(e): return e[1] == "clink").is_empty()
	m.lead(true)
	look(closet.SLIT, 0.42)
	var path: Array = []
	if m.pp.z < 2.7:
		if m.pp.x > 1.5:
			path.append(Vector2(1.75, 2.10))
		path.append_array([Vector2(1.22, 2.24), Vector2(1.12, 2.80)])
	elif m.pp.x > 1.5:
		path.append(Vector2(1.45, 3.35))
	path.append(closet.STAND)
	if early:
		_clink.call_deferred()
	await walk(path, 0.60)
	look(closet.SLIT, 0.4)
	await wait(3.3)
	tale.trace.mark("open")
	closet.swing(closet.WIDE, 1.5)
	closet.brush(2.8, 0.34)
	sfx.play("n_hanger_swing", -20.0, 1.0, Vector3(0.35, 1.7, 2.8))
	await wait(1.0)
	look(Vector3(0.33, 1.28, 3.10), 0.42)
	await walk([closet.LEAN], 0.34)
	await wait(0.9)
	look(Vector3(0.36, 1.20, 2.50), 0.55)
	await wait(1.5)
	tale.trace.mark("meet")
	look(closet.HID, 0.42)
	await wait(3.3)
	say("아무도 없네.", 2.6)
	await wait(2.0)
	await walk([closet.BACK], 0.40)
	await wait(0.35)
	tale.trace.mark("close")
	closet.swing(closet.AJAR, 1.35)
	await wait(1.6)
	look(Vector3(1.9, 1.2, 4.6), 0.4)
	await wait(0.7)
	m.lead(false)
	tale.free = true
	ui.no_phone = false

# ---------- 01:06 언니한테서 온 메시지 ----------
func unni() -> void:
	S.set_time("01:05", "01:06")
	if not ui.have_unni:
		task("언니 폰 보기", ["!phone"])
		await until(func(): return did.has("phone"))
		await _take_phone()
	await wait(1.0)
	say("비번도 안 걸어 놨네.")
	task("언니 폰에서 단서 찾기", [], "", "")
	ui.task["t"] = "언니가 어디 갔는지 찾아보기"
	var left := 60.0
	var n0 := func(): return did.keys().filter(func(k): return String(k).begins_with("read_unni_chats_")).size()
	while left > 0.0 and n0.call() < 3:
		left -= await tick()
	await wait(3.0)
	if ui.up == "":
		ui.open("unni")
		await wait(0.8)
	done()
	# 언니 폰은 내 손에 있다. 그런데 언니한테서 메시지가 온다
	S.set_time("01:06", "01:09")
	S.between("unni", "초아야 미안ㅠ 나 회사 일 터져서 오늘 못 들어갈 듯 먼저 자", 0)
	await wait(1.6)
	task("온 메시지 보기", ["choa"], "chats", "unni")
	await to_room("choa", "chats", "unni")
	await wait(3.4)
	say("언니 폰은 내가 들고 있는데.")
	await wait(1.6)
	await choose("chats", ["언니 폰 여기 있는데?", "언니 지금 어디야"], "r1", 1)
	await wait(2.0)
	gone()
	sfx.play("read", -22.0)
	await wait(1.2)
	await them("chats", "먼저 자", 1.6)
	await wait(2.4)
	say("언니는 나 초아라고 안 부르는데.")
	await wait(2.6)
	await choose("chats", ["왜 갑자기 초아라고 불러", "언니 맞아?"], "r2", 1)
	await wait(2.6)
	gone()
	sfx.play("read", -22.0)
	# 쓰다가 만다
	await wait(1.0)
	S.typing["choa/unni"] = true
	await wait(4.2)
	S.typing.erase("choa/unni")
	await wait(3.0)
	say("쓰다 말았어.")
	done()
	S.flags["sleepy"] = true
	await wait(3.0)
	# 엄마한테 온 답장
	S.set_time("01:11", "01:20")
	S.add("unni", "chats", "mom", {"f": "them", "t": "초아 잘 도착했니"})
	sfx.play("buzz", -10.0)
	task("엄마가 보낸 메시지 보기", ["unni"], "chats", "mom")
	await to_room("unni", "chats", "mom")
	ui.held = true
	await wait(3.0)
	S.t = Story.sec("01:12")
	S.add("unni", "chats", "mom", {"f": "me", "t": "응 초아 지금 옆에 있어 ㅎㅎ", "n": 1})
	sfx.play("read", -20.0)
	done()
	await wait(2.8)
	say("나 아무것도 안 눌렀는데.")
	await wait(2.4)
	for x in S.room("unni", "chats", "mom")["msgs"]:
		x["n"] = 0
	await wait(1.4)
	S.add("unni", "chats", "mom", {"f": "them", "t": "초롱이가 웬일로 답장을 이렇게 빨리 하니"})
	await wait(3.6)
	say("옆에 있다고?")
	# 폰을 내리면 냉장고가 멎어 있고 옷장이 아까보다 열려 있다
	sfx.fridge = false
	closet.set_door(0.46)
	closet_ajar = true
	did.erase("closet")
	dread.fear_to = 0.32
	await wait(1.6)
	ui.held = false
	ask(["오른쪽 클릭"], "휴대폰 내리기")
	await until(func(): return ui.up == "")
	ui.prompt = {}
	await wait(3.0)
	if not did.has("closet"):
		_hanger(-13.0, 0.16)
	var q := 31.0
	var on := 0.0
	while q > 0.0 and not did.has("closet"):
		var d := await tick()
		q -= d
		on = on + d if m.facing(Closet.SLIT, 16.0) else 0.0
		if on > 0.8 and not did.has("saw_closet"):
			did["saw_closet"] = 1
			say("저거 아까 닫았는데.")
	await wait(5.0)
	dread.fear_to = 0.0
	nap_ok = true
	await wait(9.0)
	nap_ok = false
	await until(func(): return ui.up == "" and m.view == "W" and not m.moving)

# 옷장 안에서 옷걸이가 혼자 흔들린다
func _hanger(db: float, k: float) -> void:
	sfx.play("n_hanger_swing", db, 1.0, Vector3(0.35, 1.7, 2.8))
	closet.brush(2.8, k)
	hear("옷걸이가 흔들리는 소리")

func _take_phone() -> void:
	m.glance(m._hs_pos(m.hotspots["W"][0]), 0.6)
	await wait(0.5)
	sfx.play("scuff", -20.0, 1.3)
	m.set_state({"phone": "hand"})
	ui.have_unni = true
	ui.nav["unni"] = {"view": "home", "id": "", "scroll": 0.0, "max": 0.0}
	ui.open("unni")

# ---------- 01:40 신고 ----------
func police() -> void:
	await cut("01:40", "01:52", func():
		if closet.goal > closet.AJAR + 0.05:
			closet.set_door(closet.AJAR))
	await wait(2.0)
	await said("40분이 지났는데 아무도 안 와.")
	say("이상해. 신고하자.")
	task("112에 전화하기", ["choa"], "calls", "112")
	while dial != "choa/112":
		if ui.up == "":
			ask([ui.key_of("choa")], "휴대폰 들기")
		elif ui.up == "choa":
			ui.prompt = {}
		await tick()
	done()
	ui.held = true
	var c := {"who": "112", "st": "dial", "at": ui.clock, "kind": "긴급 신고", "col": "a53a31", "can_hang": false, "opts": []}
	S.call["choa"] = c
	for i in 2:
		sfx.play("callout", -16.0)
		await wait(1.9)
	c["st"] = "on"
	c["at"] = ui.clock
	sfx.line = "line_room"
	await _cop("긴급 신고 112입니다. 무슨 일이세요?")
	await speak(["언니가 없어졌어요", "누가 언니인 척하고 메시지를 보내요"])
	await _cop("네. 언니분하고 마지막으로 연락된 게 언제예요?")
	await speak(["막차 타고 올 때요. 11시쯤이요", "폰은 집에 있는데 언니만 없어요"])
	await _cop("위치 확인됐습니다. 402호 맞으시죠.")
	await _cop("옆에 계신 분은 누구세요?")
	await speak(["네? 저 혼자 있는데요"])
	c["opts"] = []
	sfx.fridge = false
	await wait(3.4)
	await _cop("방금 같이 말씀하시던데요.")
	await wait(1.6)
	dread.fear_to = 0.4
	await _cop("지금 출발합니다. 문 잠그고 계세요.")
	hang_up()
	S.flags["called"] = true
	await wait(0.8)
	ui.held = false
	ui.show_view("choa", "home")
	ui.down()
	await wait(2.2)
	# 옷이 흔들리던 소리가 막 멎는다
	_hanger(-16.0, 0.10)
	await wait(4.0)
	say("금방 온다고 했으니까.")
	await wait(4.0)
	dread.fear_to = 0.0
	nap_ok = true
	await wait(14.0)
	nap_ok = false
	await until(func(): return ui.up == "" and m.view == "W" and not m.moving)

func _cop(t: String) -> void:
	S.call["choa"]["loud"] = ui.clock
	sfx.play("press", -30.0)
	await line("112", t, 0.5)

# ---------- 02:15 문밖 ----------
func door() -> void:
	await cut("02:15", "02:28")
	await wait(1.6)
	say("출발한다고 한 지 30분이 넘었어.")
	await wait(7.0)
	await until(func(): return ui.up == "" and not m.moving)
	sfx.fridge = false
	sfx.play("fridge_off", -16.0, 1.0, "fridge")
	await wait(3.0)
	dread.come()
	hear("계단을 올라오는 발소리")
	await wait(4.4)
	say("경찰인가?")
	dread.hold_lamp = true
	await wait(6.5)
	say("왜 벨을 안 누르지.")
	did.erase("see_C3")
	task("인터폰 보기", ["C3"])
	await until(func(): return m.cam_feed, 45.0)
	if m.cam_feed:
		await wait(3.6)
		say("아무도 없는데.")
		await until(func(): return not m.cam_feed, 9.0)
	done()
	dread.fear_to = 0.35
	await wait(2.6)
	# 바르게 누르는데 문이 받아 주지 않는다 (4장)
	did["keyed"] = 1
	for r in 2:
		if r == 0:
			hear("밖에서 번호 누르는 소리")
		for i in 4:
			sfx.play("beep", -12.0, 1.0, "lever", "Out")
			await wait([0.62, 0.7, 0.55, 0.9][i])
		sfx.play("lockno", -9.0, 1.0, "lever")
		if r == 0:
			await wait(1.8)
			say("번호를 누르고 있어.")
			task("걸쇠 걸기", ["!latch"])
		await wait(4.2)
	var again := 5.0
	while m.state["latch"] == "off":
		again -= await tick()
		if again <= 0.0:
			again = 15.0
			dread.lever(0.6, -11.0)
	done()
	await wait(2.4)
	# 걸쇠를 건 바로 앞에서 문고리가 천천히 내려간다
	m.drift(LEVER, 5.0)
	await wait(0.9)
	dread.lever(0.30, -9.0)
	dread.fear_to = 0.6
	await wait(5.2)
	dread.out.near_to = 1.0
	await wait(5.0)
	m.drift(LEVER, 3.4)
	dread.lever(0.42, -12.0)
	await wait(6.0)
	# 센서등이 꺼졌다가 다시 켜지는데 그림자가 없다. 내려가는 소리는 나지 않았다
	dread.hold_lamp = false
	dread.lamp = 0.0
	await wait(1.4)
	dread.out.put(false)
	await wait(4.0)
	m.drift(GAP, 3.6)
	await wait(1.0)
	dread.stir(8.0)
	await wait(2.6)
	say("간 건가.")
	await wait(3.0)
	say("내려가는 소리 안 났는데.")
	dread.fear_to = 0.0
	await wait(7.0)
	sfx.fridge = true
	sfx.play("fridge_on", -18.0, 1.0, "fridge")

# ---------- 02:30 나와의 채팅 ----------
func self_room() -> void:
	S.set_time("02:30", "02:44")
	await wait(3.0)
	_self("자")
	await wait(1.4)
	task("언니 폰 보기", ["unni"], "chats", "self")
	await to_room("unni", "chats", "self")
	ui.held = true
	await wait(2.6)
	say("언니 폰은 내가 들고 있는데.")
	await wait(3.4)
	_self("언니 찾지 마")
	await wait(4.6)
	_self("문 열지 마")
	done()
	await wait(3.6)
	say("누가 이 계정으로 들어와 있어.")
	await wait(2.4)
	ui.held = false
	await until(func(): return ui.up == "", 30.0)
	nap_ok = true
	await wait(16.0)
	nap_ok = false
	await until(func(): return ui.up == "" and m.view == "W" and not m.moving)

func _self(t: String) -> void:
	S.add("unni", "chats", "self", {"f": "me", "t": t})
	sfx.play("buzz", -10.0)
	if not seeing("unni", "chats", "self"):
		S.room("unni", "chats", "self")["new"] = 1
		ui._on_notify("unni", "chats", "self", "나와의 채팅", t)

# ---------- 03:30 전화 ----------
func ring() -> void:
	await cut("03:30", "03:39")
	await wait(4.0)
	var no := 0
	while no < 2:
		var c := {"who": "언니", "st": "ring", "at": ui.clock, "opts": []}
		S.call["choa"] = c
		pressed = ""
		task("전화 받기", ["choa"])
		var next := 0.0
		while pressed == "":
			next -= await tick()
			if next <= 0.0:
				next = 3.4
				sfx.play("ring", -9.0)
			ui.prompt = {"keys": [ui.key_of("choa")], "t": "휴대폰 들기"} if ui.up == "" else {}
		done()
		if pressed == "hang":
			no += 1
			S.call.clear()
			say("받기 싫어.")
			await wait(6.0 if no < 2 else 3.0)
			continue
		await _breath(c)
		break
	if no >= 2:
		S.flags["no_call"] = true
	ui.show_view("choa", "home")
	await wait(2.0)
	await until(func(): return ui.up == "", 30.0)
	nap_ok = true
	await wait(12.0)
	nap_ok = false
	await until(func(): return ui.up == "" and m.view == "W" and not m.moving)

# 저쪽은 숨소리만 낸다. 손에 든 언니 폰에도 막내와 통화 중이라고 뜬다
func _breath(c: Dictionary) -> void:
	c["st"] = "on"
	c["at"] = ui.clock
	S.call["unni"] = {"who": "막내", "st": "on", "at": ui.clock, "opts": []}
	sfx.play("press", -20.0)
	sfx.line = "line_wind"
	sfx.fridge = false
	await wait(1.4)
	for ls in [["언니?"], ["언니야?"], ["지금 어디야", "왜 말을 안 해"], ["언니 맞지"]]:
		if await speak(ls) < 0:
			break
		dread.fear_to = minf(0.6, dread.fear_to + 0.15)
		var hung := false
		for i in 2:
			await wait(1.0)
			sfx.play("breath", -7.0, randf_range(0.94, 1.0))
			c["loud"] = ui.clock
			if ls[0] == "언니?" and i == 0:
				hear("숨소리")
			if await until(func(): return pressed == "hang", 2.3):
				hung = true
				break
		if hung:
			break
	if pressed != "hang":
		say("끊자.")
		task("전화 끊기", ["choa"])
		var next := 1.5
		while pressed != "hang":
			next -= await tick()
			if next <= 0.0:
				next = 3.4
				sfx.play("breath", -6.0, randf_range(0.9, 0.98))
				c["loud"] = ui.clock
	done()
	hang_up()
	dread.fear_to = 0.0
	await wait(1.6)
	say("내 숨소리 같았어.")

# ---------- 05:10 쾅쾅쾅쾅 ----------
func pound() -> void:
	await cut("05:10", "05:28")
	await wait(2.0)
	say("첫차 다닐 시간이다. 해 뜨면 나가자.")
	await wait(8.0)
	await until(func(): return ui.up == "" and not m.moving)
	sfx.fridge = false
	dread.come(true)
	hear("계단을 뛰어 올라오는 소리")
	await wait(3.5)
	dread.fear_to = 0.7
	dread.hold_lamp = true
	hear("철문을 두드리는 소리", 6.0)
	for i in 5:
		dread.pound(0.0 + i * 0.4)
		await wait([1.5, 1.42, 1.36, 1.3, 1.2][i])
	# 뚝 그친다. 그림자도 없다
	dread.leave()
	dread.hold_lamp = false
	dread.lamp = 0.6
	await wait(6.0)
	dread.fear_to = 0.45
	sfx.steps(6, 0.78, -17.0, -1.0, 0.0, false, "stair", "front")
	hear("천천히 올라오는 구두 소리")
	await wait(3.9)
	dread.hold_lamp = true
	dread.stir()
	dread.out.to = dread.STAND
	m.man.stand(true)
	m.man.at_lens = 0.0
	await wait(3.2)
	sfx.play("knock2", -9.0, 1.0, "door")
	hear("두 번 두드리는 소리")
	await wait(2.4)
	await line("문밖", "초롱 씨. 5분만 얘기해요.", 1.2)
	task("인터폰 보기", ["C3"])
	await until(func(): return m.cam_feed, 26.0)
	if m.cam_feed:
		await wait(2.4)
		say("누구지. 언니 회사 사람인가.")
		await wait(3.8)
		# 문을 보던 눈이 카메라로 옮겨 온다
		var k := 0.0
		while k < 1.0:
			k += (await tick()) / 1.1
			m.man.at_lens = k
		await wait(1.2)
		await line("문밖", "불 켜져 있는 거 봤어요.", 1.0)
		await until(func(): return not m.cam_feed, 7.0)
	else:
		await line("문밖", "불 켜져 있는 거 봤어요.", 1.0)
	done()
	await wait(3.0)
	await line("문밖", "그럼 기다릴게요.", 1.0)
	await wait(4.0)
	dread.hold_lamp = false
	dread.lamp = 0.0
	await wait(1.6)
	m.man.stand(false)
	dread.out.put(false)
	await wait(5.0)
	dread.fear_to = 0.15

# ---------- 05:29 너 누구야 ----------
func who() -> void:
	S.set_time("05:29", "05:30")
	sfx.fridge = false
	dread.fear_to = 0.15
	await wait(2.0)
	say("아무 소리도 안 난다.")
	await wait(3.4)
	task("언니한테 메시지 보내기", ["choa"], "chats", "unni")
	await to_room("choa", "chats", "unni")
	ui.held = true
	S.flags["keep_n"] = true
	await wait(0.8)
	await choose("chats", ["너 누구야"], "", 7)
	ui.banner = {}
	done()
	var mine: Dictionary = S.room("choa", "chats", "unni")["msgs"].back()
	await wait(3.4)
	say("7?")
	await wait(3.0)
	# 일곱 명이 하나씩 읽는다. 읽을 때마다 방의 다른 자리에서 작은 소리가 난다
	var spots := [Vector3(0.35, 1.4, 2.9), Vector3(0.5, 0.5, 1.0), Vector3(0.7, 0.9, 5.2), Vector3(3.0, 0.8, 0.95), Vector3(1.65, 1.3, 0.1), Vector3(2.35, 1.1, 7.2), Vector3.INF]
	for i in 7:
		mine["n"] = 6 - i
		var at: Vector3 = spots[i] if spots[i] != Vector3.INF else m.pp + m._walk_basis().z * 0.35
		sfx.play("read", -9.0 - (3.0 if i == 6 else 0.0), 1.0 - i * 0.02, at)
		dread.fear_to = 0.2 + i * 0.07
		await wait([1.9, 1.7, 1.5, 1.3, 1.2, 2.6, 0.0][i])
	await wait(3.6)
	S.typing["choa/unni"] = true
	await wait(4.0)
	ui.held = false
	ui.nav["unni"] = {"view": "chats:", "id": "cho", "scroll": 0.0, "max": 0.0}
	ui.thumb = {"x": 96.0, "y": 330.0, "down": false, "ch": "", "press": 0.0, "a": 1.0}
	task("언니 폰 보기", ["unni"], "chats", "cho")
	ask([ui.key_of("unni")], "언니 폰 들기")
	await until(func(): return ui.up == "unni" and ui.rise > 0.9)
	done()
	ui.held = true
	ui.banner = {}
	dread.fear_to = 0.0
	await wait(2.6)
	# 치고 있는 것은 내 엄지다
	var dk := "unni/chats/cho"
	var out := ["ㄴ", "나", "낭", "나야"]
	var keys := ["ㄴ", "ㅏ", "ㅇ", "ㅑ"]
	for i in 4:
		await _to_key(keys[i], 0.62 if i else 0.95)
		await _press(keys[i], func(): S.draft[dk] = out[i])
		await wait([1.1, 0.75, 0.6, 1.5][i])
	await _to_key("전송", 0.9)
	await wait(0.9)
	await _press("전송", func():
		S.draft.erase(dk)
		S.typing.erase("choa/unni")
		S.between("unni", "나야", 0)
		ui.banner = {})
	await wait(2.8)
	ui.black = 1.0
	sfx.hush = true
	ui.thumb = {}
	ui.held = false
	ui.up = ""
	ui.rise = 0.0
	await wait(1.6)

func _to_key(ch: String, sec: float) -> void:
	var a := Vector2(ui.thumb["x"], ui.thumb["y"])
	var b: Vector2 = ui.key_at(ch) + Vector2(0.0, 2.0)
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + (await tick()) / sec)
		var e := smoothstep(0.0, 1.0, k)
		var p := a.lerp(b, e) + Vector2(0, -5.0 * sin(PI * e))
		ui.thumb["x"] = p.x
		ui.thumb["y"] = p.y

func _press(ch: String, f: Callable) -> void:
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + (await tick()) / 0.07)
		ui.thumb["press"] = k
	ui.thumb["ch"] = ch
	ui.thumb["down"] = true
	f.call()
	sfx.play("tap", -15.0, randf_range(0.94, 1.02))
	await wait(0.11)
	ui.thumb["down"] = false
	while k > 0.0:
		k = maxf(0.0, k - (await tick()) / 0.12)
		ui.thumb["press"] = k

# ---------- 숨은 결말: 먼저 자 ----------
const BED := Vector3(0.52, 0.74, 0.62)

func _nap() -> void:
	lying = true
	tale.free = false
	ui.down()
	ui.no_phone = true
	m.lead(false)
	m.frozen = true
	var p0: Vector3 = m.pp
	var y0: float = m.yaw
	var t0: float = m.pitch
	say("잠깐만 누울까.")
	await _lie(p0, y0, t0, BED, -2.5, 0.10, 1.05, 2.4)
	sfx.play("scuff", -22.0, 0.7, "bed")
	ask(["클릭"], "일어나기")
	S.flags["nap"] = 0
	var s := 0.0
	while s < 14.0:
		await tale.ticked
		s += tale.dt
		if s > 4.0:
			ui.lids = lerpf(0.0, 0.95, smoothstep(4.0, 14.0, s) * (0.75 + 0.25 * sin(s * 1.3)))
			sfx.muffle = smoothstep(5.0, 14.0, s) * 0.7
		if S.flags["nap"] == 1:
			break
	ui.prompt = {}
	if S.flags["nap"] == 1:
		var l0: float = ui.lids
		s = 0.0
		while s < 0.5:
			await tale.ticked
			s += tale.dt
			ui.lids = l0 * (1.0 - s / 0.5)
		ui.lids = 0.0
		sfx.muffle = 0.0
		await _lie(BED, -2.5, 0.10, p0, y0, t0, 0.0, 1.8)
		m.frozen = false
		tale.free = true
		ui.no_phone = false
		lying = false
		say("자면 안 될 것 같아.")
		return
	ui.black = 1.0
	ui.lids = 0.0
	tale.finish("sleep")

func _lie(p0: Vector3, y0: float, t0: float, p1: Vector3, y1: float, t1: float, tilt: float, sec: float) -> void:
	var r0: float = m.tilt
	var s := 0.0
	while s < sec:
		await tale.ticked
		s = minf(sec, s + tale.dt)
		var e := smoothstep(0.0, 1.0, s / sec)
		m.pp = p0.lerp(p1, e)
		m.yaw = lerp_angle(y0, y1, e)
		m.pitch = lerpf(t0, t1, e)
		m.tilt = lerpf(r0, tilt, e)

func input(ev: InputEvent) -> bool:
	if lying and ((ev is InputEventMouseButton and ev.pressed) or (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_E, KEY_SPACE, KEY_W, KEY_A, KEY_S, KEY_D])):
		S.flags["nap"] = 1
		return true
	return false
