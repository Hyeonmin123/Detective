# 프롤로그: 버스 → 4층 복도 → 빈방 → 언니의 첫 메시지 → 제목 「1」.
# 이야기를 겪으면서 둘러보기, 누르기, 휴대폰, 걷기를 차례로 배운다. 글은 data/act0.json에 있다.
# 멈춤 화면의 '프롤로그 건너뛰기'(skip)로 언제든 01:00의 방으로 갈 수 있다.
extends Node
class_name Prologue

var m                        # main.gd
var S: Story
var ui: PhoneUI
var P: Dictionary
var step := ""
var at := 0.0                # 이 단계에 들어온 뒤 지난 시간 (현실 초)
var todo: Array = []         # [남은 초, Callable]
var done := {}
var code := ""               # 도어락에 누른 번호

func setup(main) -> void:
	m = main
	S = m.story
	ui = m.ui
	P = S.D["pro"]
	S.csms_sent.connect(_on_sent)
	ui.cine_done.connect(_on_cine_done)

func to(s: String) -> void:
	step = s
	at = 0.0

func later(sec: float, f: Callable) -> void:
	todo.append([sec, f])

func once(k: String) -> bool:
	if done.has(k):
		return false
	done[k] = true
	return true

func ask(keys: Array, t: String) -> void:
	ui.prompt = {"keys": keys, "t": t}

# ---------- 버스 ----------
func begin() -> void:
	S.pro = "bus"
	S.t = Story.sec("22:40")
	# 오늘 밤 문자는 겪으면서 하나씩 쌓인다 ('오늘' 줄까지 지운다)
	var ms: Array = S.sms["cho"]["msgs"]
	while ms.size() and ms[-1]["f"] != "day":
		ms.pop_back()
	ui.show_card(P["card_bus"], _bus)

func _bus() -> void:
	m.enter("bus")
	S.task_force = {"t": "언니 집으로 가는 중", "sub": "버스가 도착할 때까지 기다리세요."}
	later(1.2, S.say.bind(P["bus_1"]))
	to("b_look")

# ---------- 복도 ----------
func _hall() -> void:
	S.pro = "hall"
	S.t = Story.sec("00:58")
	m.enter("hall")
	ui.nav["choa"]["view"] = "csms"
	ui.nav["choa"]["scroll"] = 0.0
	S.csms_opts = P["door_opts"].duplicate()
	S.task_force = {"t": "언니 집 402호로 가기", "sub": "복도를 따라 걸어가세요."}
	later(1.0, S.say.bind(P["hall_1"]))
	to("h_walk")

func bell() -> void:
	S.hear(P["bell"][0])
	if once("bell"):
		later(2.2, S.say.bind(P["bell"][1]))

func press(k: String) -> void:
	if step == "h_in":
		return
	if k in ["*", "#"]:
		code = ""
		m.sfx.play("beep", -14.0, 0.8)
		return
	code += k
	m.sfx.play("beep", -12.0)
	if once("digit"):
		later(0.6, _sensor)
	if code.length() < 4:
		return
	var ok := code == "0917"
	later(0.35, _open if ok else _wrong)

func _wrong() -> void:
	code = ""
	m.sfx.play("lockno", -11.0)
	S.say(P["lock_wrong"])

func _sensor() -> void:
	if once("sensor") and step != "h_in":
		m.sens_trip()
		S.hear(P["sensor"][0])
		later(1.6, S.say.bind(P["sensor"][1]))

func _open() -> void:
	to("h_in")
	ui.prompt = {}
	S.task_force = {"t": "안으로 들어가기"}
	m.open_door()
	S.say(P["open"])

# ---------- 방 ----------
func _arrive() -> void:
	S.pro = ""
	S.t = Story.sec("01:00")
	S.task_force = {}
	S.csms_opts = []
	ui.prompt = {}
	ui.nav["choa"]["view"] = "chats"
	todo.clear()
	m.close_door()
	ui.save_seen()
	to("r_seek")

func skip() -> void:
	ui.cards.clear()
	ui.down()
	# 건너뛰어도 문자 기록은 겪은 것과 같다
	var ms: Array = S.sms["cho"]["msgs"]
	while ms.size() and ms[-1]["f"] != "day":
		ms.pop_back()
	ms.append({"f": "me", "t": P["sms_in"], "w": "22:40", "read": true})
	ms.append({"f": "them", "t": P["sms_opts"][0], "w": "22:40", "read": true})
	ms.append({"f": "me", "t": P["sms_re"], "w": "22:40", "read": true})
	S.csms_new = 0
	m.enter("room")
	_arrive()

func _on_sent(_t: String) -> void:
	if step in ["b_sms", "b_reply"]:
		to("b_wait")
	elif S.pro == "hall":
		later(1.3, func():
			m.sfx.play("buzz", -22.0, 0.8)
			S.hear(P["door_buzz"][0]))
		later(3.2, S.say.bind(P["door_buzz"][1]))

func _on_cine_done(_id: String) -> void:
	ui.show_card(P["card_goal"], func():
		m.fade_in(1.0)
		S.say(P["after"])
		to("r_tab"))

func _process(delta: float) -> void:
	if step == "" or ui.title or ui.pause or ui.cards.size() or not ui.cine.is_empty():
		return
	at += delta
	for x in todo.duplicate():
		x[0] -= delta
		if x[0] <= 0.0:
			todo.erase(x)
			(x[1] as Callable).call()
	match step:
		"b_look":
			ask(["마우스"], "둘러보기")
			if m.turned > 0.8 and at > 3.0:
				to("b_click")
		"b_click":
			ask(["클릭"], "노란 '1'을 가운데에 두고 누르기")
			if not S.spot_new("B1"):
				ui.prompt = {}
				to("b_gap")
			elif at > 40.0:
				to("b_gap")
		"b_gap":
			if at > 3.0:
				S.csms_in(P["sms_in"])
				ui.nav["choa"]["view"] = "csms"
				S.csms_opts = P["sms_opts"].duplicate()
				S.task_force = {"t": "언니 문자에 답장하기", "sub": "휴대폰을 들고 보낼 말을 고르세요."}
				to("b_sms")
		"b_sms", "b_reply":
			if ui.up == "choa":
				ask(["클릭"], "보낼 말 고르기")
			else:
				ask(["Tab"], "휴대폰 들기")
		"b_wait":
			ui.prompt = {}
			if at > 1.8:
				S.csms_in(P["sms_re"])
				S.task_force = {"t": "언니 집으로 가는 중"}
				to("b_read")
		"b_read":
			if ui.up != "" and at > 1.2:
				ask(["오른쪽 클릭"], "휴대폰 내리기")
			elif ui.up == "" and at > 1.2:
				ui.prompt = {}
				S.say(P["bus_3"])
				to("b_end")
		"b_end":
			if at > 5.0 and ui.up == "":
				to("wait")
				m.fade_out(0.9, func(): ui.show_card(P["card_hall"], _hall))
		"h_walk":
			if m.walked < 1.6:
				ask(["W", "A", "S", "D"], "걷기")
			else:
				ui.prompt = {}
			if m.pp.x > 0.7:
				S.say(P["hall_2"])
				S.task_force = {"t": "언니 집에 들어가기", "sub": "초인종을 누르거나 도어락에 번호를 입력하세요."}
				ui.prompt = {}
				to("h_door")
		"h_door":
			if m.view == "HL" and ui.up == "":
				if once("lock"):
					S.say(P["lock"])
					S.task_force = {"t": "도어락 번호를 찾아서 문 열기", "sub": "언니가 문자로 보내 줬습니다. 휴대폰을 들고 휠을 굴려 위쪽 문자를 확인하세요."}
				if at > 1.0:
					ask(["Tab"], "문자 보기") if not done.has("looked") else ask(["클릭"], "번호 누르기")
			elif ui.up == "choa":
				if done.has("lock"):
					done["looked"] = true
				ask(["휠"], "위쪽 문자 보기")
			else:
				ui.prompt = {}
		"h_in":
			if m.pp.z < 6.6 and m.view == "W":
				_arrive()
		"r_seek":
			if m.state["phone"] == "hand":
				to("r_first")
			elif at > 32.0 and m.walking() and not ui.blocking():
				at = 0.0
				m.sfx.play("buzz2", -10.0)
				S.hear(P["nudge"][0])
				S.say(P["nudge"][1])
		"r_first":
			# 언니 폰을 집고 잠깐 뒤: 01:06, 언니에게서 메시지가 온다
			if at > 2.8:
				to("wait")
				S.flags["go_first"] = S.minute()
				while S.t < Story.sec("01:06:01"):
					S.tick(1.0)
		"r_tab":
			if S.flags.has("unni_open"):
				ui.prompt = {}
				to("")
			elif ui.up == "unni":
				ask(["클릭"], "잠금을 풀고 번호 누르기")
			elif ui.up == "" and not ui.blocking():
				ask(["Tab"], "언니 폰 들기")
			else:
				ui.prompt = {}
