# 장면의 바탕. 장면은 위에서 아래로 읽히는 함수 하나이고, 기다리는 곳마다 await를 쓴다.
class_name Act
extends Node

var g                                # game.gd
var hud: Hud
var sfx: Snd
var did := {}                        # 누른 것 {이름: 횟수}

func setup(game) -> void:
	g = game
	hud = game.hud
	sfx = game.sfx
	g.ticked.connect(_mind)

func run(_from: String) -> void:
	pass

func act(id: String) -> void:
	did[id] = int(did.get(id, 0)) + 1

# ---------- 기다리기 ----------
func tick() -> float:
	await g.ticked
	return g.dt

func wait(s: float) -> void:
	while s > 0.0:
		s -= await tick()

func until(f: Callable, limit := 1e9) -> bool:
	while not f.call():
		limit -= await tick()
		if limit <= 0.0:
			return false
	return true

# 그것을 누를 때까지
func press(id: String) -> void:
	did.erase(id)
	await until(func(): return did.has(id))

# ---------- 말 ----------
# 대사는 art/voice/lines.json에 적고 이름으로 부른다. 말로 읽는 것은 라디오와 안내 방송뿐이다 [확정 2026-12-25].
# 다른 사람의 말은 글로 나오고, 그때 숨이나 짧은 소리가 하나 난다 (art/voice/make.py, short.py)
const WHO := {"me": "나", "clerk": "점원", "bae": "관리인", "isul": "이설", "taeo": "태오", "moon": "문 씨", "mom": "엄마", "dad": "아빠", "r205": "205호", "han": "남학생", "new": "새 세입자", "radio": "라디오", "bus": "안내 방송"}
var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/voice/lines.json"))
# 짧은 소리의 길이와 입 움직임. lines.json의 "s"가 그 이름이다
var book_s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/voice/short.json"))
var mind: Array = []                 # 차례를 기다리는 혼잣말 [{id, guide}]
var voice_to := 0.0                  # 지금 나오는 말이 끝나는 때
var line_to := 0.0                   # 마지막 대화가 끝난 때
var lines_on := 0

static func read_time(t: String) -> float:
	return clampf(1.3 + t.length() * 0.085, 1.9, 6.0)

func aloud(id: String) -> bool:
	return book[id]["who"] in ["radio", "bus"]

func secs(id: String) -> float:
	if not aloud(id):
		return read_time(book[id]["t"])
	return book[id].get("sec", read_time(book[id]["t"]))

func _utter(id: String, from: Variant) -> void:
	var l: Dictionary = book[id]
	voice_to = hud.clock + secs(id)
	if l["who"] == "me":          # 내 말과 혼잣말은 글로만 나온다
		return
	if not aloud(id):
		if from is Person:
			from.stir()
		if l.has("s") and from != null:
			breath(l["s"], from)
		return
	if not l.has("sec"):
		g.note("[목소리 없음] " + id)
		return
	sfx.speak(id, from, _room(g.zone_at(g.feet)), 5.0)

# 숨이나 짧은 소리 하나
func breath(n: String, from: Variant) -> void:
	var z: String = g.zone_at(g.feet)
	if from is Person:
		sfx.speak("s_" + n, (from as Person).mouth_pos, _room(z), 6.0)
		from.voice = book_s[n]["env"]
		from.voice_t = 0.0
	else:                                # 문 너머에서 난다
		sfx.speak("s_" + n, from, "Wall" if z.begins_with("room") else "Hall", 13.0)

func _room(z: String) -> String:
	return "Hall" if z in ["villa", "basement"] else ("Out" if z.begins_with("alley") or z.begins_with("roof") else "Room")

func _think(id: String) -> void:
	_utter(id, null)
	hud.say_c = {"t": book[id]["t"], "at": hud.clock, "until": hud.clock + secs(id) + 0.45}
	g.note("나: " + book[id]["t"])

# 내 마음속 말. 앞의 말이 끝나면 차례대로 나온다. guide는 할 일을 일러 주는 말이라 그 일을 마치면 뺀다
func say(id: String, guide := false) -> void:
	mind.append({"id": id, "guide": guide})
	while mind.size() > 3:
		g.note("[건너뜀] " + mind.pop_front()["id"])

func _mind() -> void:
	if mind.is_empty() or lines_on > 0 or waiting() or hud.clock < voice_to + 0.4 or hud.clock < line_to + 1.1 or hud.black > 0.9:
		return
	_think(mind.pop_front()["id"])

# 마음속 말을 하고, 누를 때까지 기다린다
func said(id: String, more := 0.3) -> void:
	await quiet()
	_think(id)
	await _held(hud.say_c, id, more)

func quiet() -> void:
	await until(func(): return hud.clock >= voice_to + 0.15 and not waiting())

# 하던 혼잣말까지 다 할 때까지
func minded() -> void:
	await until(func(): return mind.is_empty() and hud.clock >= voice_to and not waiting())

func hear(t: String, sec := 2.4) -> void:
	g.note("(" + t + ")")
	if hud.captions:
		hud.hear_c = {"t": "(" + t + ")", "at": hud.clock, "until": hud.clock + sec}

# 소리 내어 하는 말. from은 말하는 사람(Person)이나 소리가 나는 자리. 내 말이면 없다
# 마주 보고 하는 말은 누를 때까지 기다렸다가 다음으로 넘어간다. 라디오나 문 너머의 소리는 저절로 넘어간다
func line(id: String, from: Variant = null, more := 0.25) -> void:
	await _speak(id, from, more, flow or (from != null and not from is Person))

# 기다리지 않고 저절로 넘어가는 말. 인사처럼 하던 일을 막지 않는다
func aside(id: String, from: Variant = null, more := 0.25) -> void:
	await _speak(id, from, more, true)

func _speak(id: String, from: Variant, more: float, auto: bool) -> void:
	lines_on += 1
	await quiet()
	var l: Dictionary = book[id]
	_utter(id, from)
	hud.line_c = {"who": WHO[l["who"]], "t": l["t"], "at": hud.clock, "until": hud.clock + secs(id) + (1.2 if auto else 0.35)}
	g.note(WHO[l["who"]] + ": " + l["t"])
	if auto:
		await wait(secs(id) + 0.85 + more)
	else:
		await _held(hud.line_c, id, more, from)
	line_to = hud.clock
	lines_on -= 1

# ---------- 누르면 다음 말로 ----------
var flow := false                    # 급한 장면에서는 말이 저절로 넘어간다
var turn_at := -1.0                  # 누르기를 기다리기 시작한 때 (기다리지 않으면 -1)
var _next := false

func waiting() -> bool:
	return turn_at >= 0.0

# 누른 것을 받았으면 true
func next() -> bool:
	if not waiting():
		return false
	if hud.clock - turn_at > 0.25:   # 앞의 말을 넘기려고 누른 것이 이어지지 않게
		_next = true
	return true

# 말하는 도중에 멀리 가 버리면 한마디 하고, 하던 말로 돌아온다. 한 장면에 한 번만 한다
var _called := {}
func _walk_off(c: Dictionary, p: Person) -> void:
	var id := "go_" + p.key
	if not book.has(id) or _called.has(id):
		return
	var d0: float = g.feet.distance_to(p.at)
	while c["wait"] and hud.line_c == c:
		if not p in g.cast:
			return
		if g.feet.distance_to(p.at) > maxf(4.5, d0 + 2.0):
			_called[id] = true
			_utter(id, p)
			var l := {"who": c["who"], "t": book[id]["t"], "at": hud.clock, "until": 1e9, "wait": true}
			hud.line_c = l
			g.note(String(c["who"]) + ": " + l["t"])
			var end: float = hud.clock + secs(id) + 0.8
			await until(func(): return hud.clock > end or not c["wait"])
			l["wait"] = false
			l["until"] = hud.clock
			if c["wait"] and hud.line_c == l:
				hud.line_c = c
			return
		await tick()

func _held(c: Dictionary, id: String, more: float, from: Variant = null) -> void:
	c["until"] = 1e9
	c["wait"] = true
	turn_at = hud.clock
	_next = false
	if from is Person:
		_walk_off(c, from)
	await until(func(): return _next)
	turn_at = -1.0
	c["wait"] = false
	c["until"] = hud.clock + 0.3
	if hud.clock < voice_to:
		voice_to = hud.clock
		sfx.hush_voice()
		if from is Person:
			from.hush()
	hud.told += 1
	await wait(clampf(more - 0.3, 0.05, 1.0))

func task(t: String, goals := [], guide := "") -> void:
	hud.task = {"t": t, "at": hud.clock}
	g.goals = goals
	g.goal_at = hud.clock
	g.note("[할 일] " + t)
	if guide != "":
		say(guide, true)

func done() -> void:
	hud.task = {}
	g.goals = []
	mind = mind.filter(func(m): return not m["guide"])

func ask(keys: Array, t: String) -> void:
	hud.prompt = {"keys": keys, "t": t}

func unask() -> void:
	hud.prompt = {}

# ---------- 화면 ----------
func fade(to: float, sec: float) -> void:
	var a: float = hud.black
	var k := 0.0
	if to < 1.0:
		hud.busy_t = ""
	while k < 1.0:
		k = minf(1.0, k + (await tick()) / maxf(sec, 0.01))
		hud.black = lerpf(a, to, k)

func card(k: String, t: String, hold: float) -> void:
	hud.big = {"k": k, "t": t, "a": 0.0}
	var s := 0.0
	while s < hold:
		s += await tick()
		hud.big["a"] = smoothstep(0.0, 0.9, s) * (1.0 - smoothstep(hold - 0.8, hold, s))
	hud.big = {}

# 값을 a에서 b로 옮기며 f(값)을 부른다
func slide(a: float, b: float, sec: float, f: Callable) -> void:
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + (await tick()) / maxf(sec, 0.01))
		f.call(lerpf(a, b, smoothstep(0.0, 1.0, k)))

func glide(n: Node3D, to: Transform3D, sec: float) -> void:
	var from := n.global_transform
	await slide(0.0, 1.0, sec, func(k): n.global_transform = from.interpolate_with(to, k))
