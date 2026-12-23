# 장의 바탕. 장면은 위에서 아래로 읽히는 함수 하나이고, 기다리는 곳마다 await를 쓴다.
class_name Chapter
extends Node

var tale: Tale
var m                           # main.gd
var S: Story
var ui: PhoneUI
var sfx: Sfx
var dread: Dread
var closet: Closet
var pressed := ""               # 통화 화면에서 누른 것 (answer, hang)
var dial := ""                  # 전화를 건 번호
var did := {}                   # 이 장면에서 누른 것 {이름: 횟수}

func setup(t: Tale) -> void:
	tale = t
	m = t.m
	S = t.S
	ui = t.ui
	sfx = m.sfx
	dread = m.dread
	closet = m.closet

# ---------- 장마다 정하는 것 ----------
func beats() -> Array:
	return []

# 까만 화면에서 스스로 시작하는 장면. 나머지는 이어 할 때 화면을 천천히 연다
func opens() -> Array:
	return []

# 확인용: 이 장면을 겪은 것으로 친다
func pretend(_b: String) -> void:
	pass

func can(_k: String) -> bool:
	return true

func act(k: String) -> void:
	did[k] = int(did.get(k, 0)) + 1

func saw(_k: String, _first: bool) -> void:
	pass

func refused(_ph: String) -> void:
	say("이따 볼래.")

func entered(_ph: String, _app: String, _id: String) -> void:
	pass

func dialed(_ph: String, id: String) -> void:
	dial = id

func input(_ev: InputEvent) -> bool:
	return false

func clear() -> void:
	did.clear()
	pressed = ""
	dial = ""
	tale.free = true
	ui.task = {}
	ui.prompt = {}
	ui.no_phone = false
	ui.held = false
	S.opts = {}
	S.typing.clear()

# ---------- 기다리기 ----------
func tick() -> float:
	await tale.ticked
	return tale.dt

func wait(s: float) -> void:
	while s > 0.0:
		s -= await tick()

# f가 참이 될 때까지. 다 기다리면 false
func until(f: Callable, limit := 1e9) -> bool:
	while not f.call():
		limit -= await tick()
		if limit <= 0.0:
			return false
	return true

func away(v: String) -> bool:
	return m.view != v and not m.moving

# ---------- 글 ----------
static func read_time(t: String) -> float:
	return clampf(1.5 + t.length() * 0.095, 2.2, 6.0)

func say(t: String, sec := 0.0) -> void:
	if sec <= 0.0:
		sec = read_time(t)
	ui.say_c = {"t": t, "at": ui.clock, "until": ui.clock + sec}
	if tale.rec:
		tale.trace.mark("say:" + t)

func said(t: String, more := 0.4) -> void:
	say(t)
	await wait(read_time(t) + more)

# 소리 자막. 설정에서 끌 수 있다
func hear(t: String, sec := 2.6) -> void:
	if ui.captions:
		ui.hear_c = {"t": "(" + t + ")", "at": ui.clock, "until": ui.clock + sec}

func line(who: String, t: String, more := 0.3) -> void:
	var sec := read_time(t)
	ui.line_c = {"who": who, "t": t, "at": ui.clock, "until": ui.clock + sec}
	await wait(sec + more)

# 할 일. goal: 볼 곳(HOTSPOTS의 갈 곳)이나 들 휴대폰(unni, choa). app과 id를 주면 그 방을 열어 준다
func task(t: String, goal := [], app := "", id := "") -> void:
	ui.task = {"t": t, "goal": goal, "app": app, "id": id, "at": ui.clock}

func done() -> void:
	ui.task = {}
	ui.prompt = {}

func ask(keys: Array, t: String) -> void:
	ui.prompt = {"keys": keys, "t": t}

# ---------- 화면 ----------
func fade(to: float, sec: float) -> void:
	var a: float = ui.black
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + (await tick()) / maxf(sec, 0.01))
		ui.black = lerpf(a, to, k)

func lids(to: float, sec: float) -> void:
	var a: float = ui.lids
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + (await tick()) / maxf(sec, 0.01))
		ui.lids = lerpf(a, to, smoothstep(0.0, 1.0, k))

# 까만 화면의 큰 글: digit 장 번호, time 시각, line 글
func card(k: String, t: String, hold: float) -> void:
	ui.big = {"k": k, "t": t, "a": 0.0}
	var s := 0.0
	while s < hold:
		s += await tick()
		ui.big["a"] = smoothstep(0.0, 0.7, s) * (1.0 - smoothstep(hold - 0.6, hold, s))
	ui.big = {}

# 시간을 건너뛴다: 까매졌다가 그 시각에 다시 보인다. mid: 까만 동안 할 일
func cut(hm: String, until_hm: String, mid := Callable()) -> void:
	tale.free = false
	ui.up = ""
	ui.say_c = {}
	await fade(1.0, 1.1)
	if m.view != "W":
		m._jump("W")
	S.set_time(hm, until_hm)
	if mid.is_valid():
		mid.call()
	await wait(0.5)
	await card("time", hm, 2.6)
	await wait(0.3)
	tale.free = true
	await fade(0.0, 1.4)

# ---------- 휴대폰 ----------
func seeing(ph: String, app: String, id: String) -> bool:
	return S.watched.call(ph, app, id)

# 휴대폰을 들어 그 방을 열 때까지. 처음 몇 번은 어떤 키인지 알려 준다
func to_room(ph: String, app: String, id: String) -> void:
	while not seeing(ph, app, id):
		if ui.up == "" and not ui.blocking():
			ask([ui.key_of(ph)], "언니 폰 들기" if ph == "unni" else "휴대폰 들기")
		elif ui.up != "" and ui.up != ph:
			ask([ui.key_of(ph)], "언니 폰 보기" if ph == "unni" else "초아 폰 보기")
		else:
			ui.prompt = {}
		await tick()
	ui.prompt = {}

# 보낼 말을 고르게 하고, 고른 말이 입력칸에 찍혔다가 나간다. 고른 순서를 돌려준다
func choose(app: String, list: Array, key := "", n := 0) -> int:
	S.picked = -1
	S.opts = {"ph": "choa", "app": app, "id": "unni", "list": list}
	await until(func(): return S.picked >= 0)
	var i := S.picked
	S.opts = {}
	var t: String = list[i]
	if key != "":
		S.picks[key] = {"i": i, "t": t}
	var dk := "choa/%s/unni" % app
	var held: bool = ui.held
	ui.held = true
	for j in t.length():
		S.draft[dk] = t.substr(0, j + 1)
		sfx.play("tap", -26.0, randf_range(0.95, 1.1))
		await wait(0.045)
	await wait(0.18)
	S.draft.erase(dk)
	ui.held = held
	if app == "chats":
		S.between("choa", t, n)
	else:
		S.add("choa", "sms", "unni", {"f": "me", "t": t})
	return i

# 언니가 쓴다. 대화방을 보고 있으면 쓰는 중이라는 표시가 먼저 뜬다
func them(app: String, t: String, think := 1.0) -> void:
	await wait(think)
	S.typing["choa/unni"] = true
	await wait(clampf(0.5 + t.length() * 0.07, 0.8, 2.2))
	S.typing.erase("choa/unni")
	if app == "chats":
		S.between("unni", t, 0)
	else:
		S.add("choa", "sms", "unni", {"f": "them", "t": t})

# 저쪽이 내 말을 읽었다: '1'이 사라진다
func gone(ph := "choa", id := "unni") -> void:
	for x in S.room(ph, "chats", id)["msgs"]:
		if x["f"] == "me":
			x["n"] = 0

# 통화 중에 초아가 할 말을 고른다. 끊으면 -1
func speak(list: Array) -> int:
	var c: Dictionary = S.call["choa"]
	c["opts"] = list
	c.erase("picked")
	pressed = ""
	await until(func(): return c.has("picked") or pressed == "hang")
	c["opts"] = []
	if pressed == "hang":
		return -1
	say(list[c["picked"]])
	await wait(read_time(list[c["picked"]]) * 0.75)
	return c["picked"]

func hang_up() -> void:
	S.call.clear()
	sfx.line = ""
	sfx.play("hangup", -10.0)

# ---------- 장면이 초아를 움직인다 ----------
func look(p: Vector3, sec := 0.34) -> void:
	m.led_look = p
	m.led_sec = sec

# 길을 따라 걷는다. 마지막에서 천천히 선다
func walk(path: Array, speed := 0.95) -> void:
	for i in path.size():
		var g: Vector2 = path[i]
		var end := i == path.size() - 1
		var tmo := 6.0
		while tmo > 0.0:
			var dt: float = await tick()
			tmo -= dt
			var d: Vector2 = g - Vector2(m.pp.x, m.pp.z)
			if d.length() < (0.035 if end else 0.22):
				break
			var v := speed * (clampf(d.length() / 0.38, 0.16, 1.0) if end else 1.0)
			m.vel = (m.vel as Vector2).lerp(d.normalized() * v, 1.0 - exp(-dt * 5.5))
	var k := 1.0
	while k > 0.0:
		var dt2: float = await tick()
		k -= dt2 * 5.0
		m.vel = (m.vel as Vector2).lerp(Vector2.ZERO, 1.0 - exp(-dt2 * 9.0))
	m.vel = Vector2.ZERO
