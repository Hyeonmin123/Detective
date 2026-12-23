# 7. 막차
# 막차에서 언니와 문자로 장난을 치다가 잠든다. 23:38에 온 문자를 읽지 않고 엎어 놓는다. 그 '1'이 끝까지 따라온다.
extends Chapter

const LOOK := {
	"B1": "앞에 빨간불밖에 안 보이네.",
	"H401": "옆집은 불이 다 꺼졌네.",
	"HST": "엘리베이터 없는 집은 4층이 한계야.",
	"HW": "유리가 뿌예서 편의점 간판밖에 안 보인다.",
}
const FRONT := {"doze": "아직 한참 남았네.", "one": "기사님이랑 나랑 둘뿐이네."}      # 버스 앞쪽을 볼 때
const OUT := [[0, 1], [2, 3], [4, 5]]                   # 정류장마다 내리는 승객
const CLOCK := ["2302", "2317", "2329"]

func beats() -> Array:
	return ["bus", "doze", "one", "hall"]

func opens() -> Array:
	return ["bus", "one", "hall"]

func pretend(b: String) -> void:
	match b:
		"bus":
			for q in [["me", "ㅇㅇ 막차 겨우 탔어"], ["them", "라면 두 개 사 놨어 오면 같이 먹자"], ["me", "순돌이 온 날 ㅋㅋ"], ["them", "ㅋㅋㅋ 맞아 눈 좀 붙여"]]:
				S.room("choa", "sms", "unni")["msgs"].append({"f": q[0], "t": q[1], "w": "22:47"})
		"one": _unread()
		"hall": S.between("choa", "언니 나 문 앞이야 ㅋㅋ", 0)

func can(k: String) -> bool:
	return k != "HL" or did.has("bell") or not S.flags.has("sent")

func act(k: String) -> void:
	super(k)
	if k.begins_with("k:"):
		_press(k.substr(2))
	elif k == "bell":
		sfx.play("doorbell", -9.0, 1.0, Vector3(2.0, 1.6, 6.6), "Out")
		hear("초인종 소리")
	elif LOOK.has(k):
		say(FRONT[tale.beat] if k == "B1" and FRONT.has(tale.beat) else LOOK[k])
		m.glance((m._hs_pos(m.spots().filter(func(h): return h[2] == "!" + k)[0])))

func refused(_ph: String) -> void:
	did["one"] = 1

# ---------- 버스 ----------
func _riders(off: int) -> void:
	for i in OUT.size():
		for r in OUT[i]:
			m._find(m.bus, "Rider%d" % r).visible = i >= off
	m.bus_reading.visible = off < 3
	if off > 0:
		for mt in m.mats["BUS_CLOCK"]:
			mt.set_shader_parameter("emission_tex", m.tex["bus_clock_" + CLOCK[off - 1]])

func bus() -> void:
	S.set_time("22:41", "23:00")
	S.room("choa", "sms", "unni")["last"] = S.t - 600.0
	ui.have_unni = false
	ui.one = 0.0
	ui.no_phone = true
	m.bus_run = 1.0
	m.enter("bus")
	_riders(0)
	ui.black = 1.0
	await wait(0.6)
	await card("digit", "7", 3.0)
	fade(0.0, 2.4)
	await wait(3.0)
	say("주말까지 언니네 있기로 했다. 얼굴 보는 거 석 달 만이네.")
	await wait(3.0)
	ask(["마우스"], "둘러보기")
	await until(func(): return m.turned > 1.2, 12.0)
	ui.prompt = {}
	await wait(3.0)
	ui.no_phone = false
	S.add("choa", "sms", "unni", {"f": "them", "t": "막내 버스 탔어?"})
	task("언니 문자에 답장하기", ["choa"], "sms", "unni")
	await to_room("choa", "sms", "unni")
	await wait(0.5)
	ask(["클릭"], "보낼 말 고르기")
	await choose("sms", ["ㅇㅇ 막차 겨우 탔어", "탔어 1시 다 돼서 도착할 듯"])
	ui.prompt = {}
	await them("sms", "안 자고 기다릴게 ㅋㅋ", 1.4)
	await them("sms", "라면 두 개 사 놨어 배고프면 하나는 먼저 먹는다", 0.4)
	await wait(0.8)
	await choose("sms", ["안 돼 나 올 때까지 기다려", "둘 다 언니가 먹을 거잖아"])
	await them("sms", "ㅋㅋㅋㅋ", 1.0)
	await them("sms", "아 엄마가 너 토요일에 소개팅 한다던데", 1.4)
	await wait(0.8)
	await choose("sms", ["하기 싫어 죽겠어 ㅠㅠ", "아 엄마 그걸 왜 말해"])
	await them("sms", "별로면 순돌이 산책이라고 보내 바로 전화해서 빼내 줄게", 1.6)
	await wait(1.0)
	await choose("sms", ["순돌이 없는 지가 언젠데 ㅋㅋ", "그거 언니가 작년에 써먹은 거잖아"])
	await them("sms", "그래서 아무도 몰라 우리 둘만 아는 거지", 1.4)
	await them("sms", "작년에 네가 전화 안 해 줬으면 나 세 시간 앉아 있었어 ㅋㅋ", 0.6)
	await wait(1.6)
	await them("sms", "막내 우리 집 비번은 안 까먹었지", 1.0)
	await wait(0.8)
	var i := await choose("sms", ["순돌이 온 날 ㅋㅋ", "0917"])
	await them("sms", "ㅋㅋㅋ 맞아 0917" if i == 0 else "ㅇㅇ 순돌이 우리 집 온 날", 1.2)
	await them("sms", "눈 좀 붙여 도착할 때까지 깨어 있을게", 1.0)
	done()
	await wait(1.6)
	say("스물둘이나 됐는데 아직도 막내래. 이름으로 부르는 걸 못 봤어.")
	ask(["오른쪽 클릭"], "휴대폰 내리기")
	await until(func(): return ui.up == "")
	ui.prompt = {}
	await wait(2.5)

func doze() -> void:
	ui.no_phone = true
	ui.up = ""
	if m.place != "bus":
		m.enter("bus")
	_riders(0)
	S.set_time("22:58", "23:38")
	await wait(1.0)
	say("졸리다.")
	await wait(1.6)
	for k in 3:
		# 한 번 깜빡이고, 그다음에 감긴다
		await lids(0.62, 1.3)
		await lids(0.25, 1.0)
		await wait(0.8)
		lids(1.0, 2.6)
		var q := 0.0
		while q < 2.6:
			q += await tick()
			sfx.muffle = 0.8 * q / 2.6
		if k == 0:
			sfx.play("stopbell", -20.0, 1.0, Vector3(0.0, 1.7, -3.0) + m.BUS_OFS)
		await wait(0.9)
		sfx.play("brake", -15.0)
		var s := 0.0
		while s < 1.6:
			s += await tick()
			m.bus_run = 1.0 - s / 1.6
		m.bus_run = 0.0
		await wait(0.4)
		sfx.play("busdoor", -15.0, 1.0, Vector3(1.0, 1.0, -4.6) + m.BUS_OFS)
		sfx.steps(4 - k, 0.55, -24.0, -30.0, 0.8, k == 0)
		await wait(2.6)
		sfx.play("busdoor", -16.0, 0.94, Vector3(1.0, 1.0, -4.6) + m.BUS_OFS)
		_riders(k + 1)
		S.t = Story.sec(["23:02", "23:17", "23:29"][k])
		s = 0.0
		while s < 2.2:
			s += await tick()
			m.bus_run = s / 2.2
			sfx.muffle = 0.8 * (1.0 - s / 2.2)
		sfx.muffle = 0.0
		await lids(0.45, 1.6)
		await lids(0.08 + k * 0.05, 1.8)
		if k == 2:
			await wait(1.4)
			say("나만 남았네.")
		await wait(5.0)

# 23:38. 누르면 엎어 놓는다. 누르지 않아도 잠든다
func _unread() -> void:
	S.flags["one"] = true
	var r := S.room("choa", "sms", "unni")
	r["shut"] = true
	r["new"] = 1
	r["last"] = Story.sec("23:38")
	r["msgs"].append({"f": "them", "t": "새 문자 1통", "w": "23:38"})

func one() -> void:
	if m.place != "bus":
		m.enter("bus")
	_riders(3)
	for mt in m.mats["BUS_CLOCK"]:
		mt.set_shader_parameter("emission_tex", m.tex["bus_clock_2338"])
	if ui.black > 0.5:
		await fade(0.0, 1.5)
	S.set_time("23:38", "23:39")
	_unread()
	ui.no_phone = false
	ui.nav["choa"] = {"view": "lock", "id": "", "scroll": 0.0, "max": 0.0}
	ui.lock_card = {"who": "언니", "t": "새 문자 1통"}
	sfx.play("buzz2", -8.0)
	hear("휴대폰 진동")
	lids(0.1, 1.0)
	task("문자 보기", ["choa"])
	ask([ui.key_of("choa")], "휴대폰 들기")
	var again := 13.0
	var left := 34.0
	while not did.has("one") and left > 0.0:
		var d := await tick()
		left -= d
		again -= d
		if again <= 0.0 and ui.up == "":
			again = 99.0
			sfx.play("buzz", -12.0)
		if ui.up == "choa":
			ui.prompt = {}
			ui.held = true          # 누르거나, 그냥 잠들거나
	done()
	ui.held = true
	ui.no_phone = true
	var from_lock: bool = ui.up == "choa"
	say("졸려. 도착해서 봐야지.", 3.4)
	await wait(1.7)
	ui.held = false
	ui.down()
	sfx.play("scuff", -30.0, 1.4)
	await wait(0.5)
	await lids(0.7, 1.4)
	await lids(0.4, 0.9)
	await lids(1.0, 2.2)
	ui.black = 1.0
	ui.lids = 0.0
	m.bus_run = 0.0
	await wait(1.2)
	# 까만 화면에 그 '1'만 남아 제목이 된다
	var a := Vector2(138.0, 100.0) if from_lock else ui.ONE_AT
	var t := 0.0
	sfx.play("boom", -5.0)
	while t < 7.4:
		t += await tick()
		var g := smoothstep(0.4, 2.6, t)
		var b := smoothstep(5.6, 7.2, t)
		var p := a.lerp(Vector2(160, 104), g).lerp(ui.ONE_AT, b)
		ui.hero = {"x": p.x, "y": p.y, "k": lerpf(lerpf(1.0, 9.0, g), 1.0, b), "a": smoothstep(0.0, 0.5, t), "sub": smoothstep(2.6, 3.4, t) * (1.0 - smoothstep(5.0, 5.6, t))}
	ui.lock_card = {}
	ui.nav["choa"] = {"view": "home", "id": "", "scroll": 0.0, "max": 0.0}
	await wait(0.6)

# ---------- 4층 복도 ----------
func hall() -> void:
	S.set_time("00:58")
	S.flags.erase("sent")
	ui.one = 1.0
	ui.up = ""
	ui.no_phone = false
	tale.code = ""
	m.state["light"] = "dim"
	m.enter("hall")
	dread.calm()
	ui.black = 1.0
	if ui.hero.is_empty():
		await wait(0.4)
	await wait(0.6)
	ui.hero = {}
	fade(0.0, 1.8)
	await wait(2.2)
	say("402호니까 저 복도 끝이네.")
	task("언니 집 402호로 가기", ["!bell"])
	ask(["W", "A", "S", "D"], "걷기")
	await until(func(): return m.walked > 1.6)
	ui.prompt = {}
	await until(func(): return m.pp.x > 0.2 or did.has("bell"))
	if not did.has("bell"):
		say("문틈으로 불빛 나온다. 안 자고 있네.")
		task("초인종 누르기", ["!bell"])
		await until(func(): return did.has("bell"))
	ui.task = {}
	await wait(4.2)
	say("왜 안 나오지.")
	await wait(3.4)
	S.flags["sent"] = true          # 여기서부터 도어락은 메시지를 보낸 다음에
	did.erase("bell")
	task("언니한테 메시지 보내기", ["choa"], "chats", "unni")
	_send.call_deferred()
	await until(func(): return did.has("sent"))
	ui.task = {}
	await wait(1.3)
	# 문 안쪽에서 언니 폰이 울린다. 양말 신은 발이 문 앞까지 뛰어와서 멈춘다
	sfx.play("buzz2", -9.0, 0.92, Vector3(2.6, 0.7, 5.0), "Out")
	hear("문 안쪽에서 진동 소리")
	await wait(2.3)
	say("언니 폰 소리다.")
	await wait(1.0)
	for i in 8:
		var k := i / 7.0
		sfx.play("n_sock%d" % (i % 4), lerpf(-4.0, 8.0, k), randf_range(0.92, 1.0), Vector3(1.0, 0, 3.0).lerp(Vector3(2.35, 0, 6.7), k), "Out")
		if i == 6:
			dread.ins.to = dread.STAND
		await wait(0.27)
	hear("발소리가 문 앞까지 와서 멈춘다")
	await until(func(): return ui.up == "", 5.0)
	m.glance(Vector3(2.36, -0.1, 7.02), 3.4)          # 문 밑 틈에 두 발의 그림자
	await wait(1.4)
	dread.ins.near_to = 0.6
	gone()
	await wait(1.4)
	say("언니?")
	await wait(4.0)
	dread.ins.to = dread.STAND - 0.05
	await wait(2.6)
	say("거기 있는 거 다 보여. 빨리 열어 줘." if ui.up == "" else "읽었으면서 왜 안 열어.")
	await wait(5.4)
	dread.ins.near_to = 1.0
	await wait(3.2)
	await said("장난치나 보네.", 0.8)
	S.flags.erase("sent")
	did["bell"] = 1
	say("0917. 순돌이 온 날.")
	task("번호 누르고 들어가기", ["HL"])
	await until(func(): return did.has("in"))
	done()
	tale.free = false
	ui.down()
	m.go("W")
	await wait(0.7)
	m.lead(true)
	look(Vector3(2.35, 1.35, 6.4), 0.5)
	sfx.play("unlock", -10.0, 1.0, "lever")
	await walk([Vector2(2.36, 7.86)], 0.7)
	say("언니 나 왔어.")
	await wait(0.6)
	sfx.play("creak", -13.0, 1.0, "door")
	m.swing_door(1.3, 2.0)
	await wait(1.0)
	await fade(1.0, 1.1)
	m.lead(false)
	ui.say_c = {}
	await wait(0.6)

func _send() -> void:
	to_room("choa", "chats", "unni")
	await choose("chats", ["언니 나 문 앞이야 ㅋㅋ"], "", 1)
	did["sent"] = 1

func _press(k: String) -> void:
	if did.has("in"):
		return
	if k in ["*", "#"]:
		tale.code = ""
		sfx.play("beep", -14.0, 0.8)
		return
	if not did.has("ran"):
		did["ran"] = 1
		_run_off()
	tale.code += k
	sfx.play("beep", -12.0)
	if tale.code.length() < 4:
		return
	var ok: bool = tale.code == "0917"
	await wait(0.35)
	if ok:
		did["in"] = 1
	else:
		tale.code = ""
		sfx.play("lockno", -11.0)
		say("아닌가? 순돌이 온 날이면 0917인데.")

# 첫 번호를 누르는 순간 안쪽의 발이 급히 멀어진다
func _run_off() -> void:
	await wait(0.4)
	dread.ins.to = dread.AWAY
	dread.ins.near_to = 0.0
	hear("안쪽에서 발소리가 멀어진다")
	for i in 7:
		var k := i / 6.0
		sfx.play("n_sock%d" % (i % 4), lerpf(6.0, -6.0, k), randf_range(0.95, 1.05), Vector3(2.35, 0, 6.6).lerp(Vector3(1.0, 0, 3.2), k), "Out")
		await wait(0.21)
	await wait(0.4)
	sfx.play("n_closet_close", -4.0, 1.1, Vector3(0.7, 1.1, 2.9), "Out")

func saw(k: String, first: bool) -> void:
	if k == "HL" and first:
		ask(["클릭"], "번호 누르기")
