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

# ---------- 글 ----------
static func read_time(t: String) -> float:
	return clampf(1.3 + t.length() * 0.085, 1.9, 6.0)

# 내 말 (혼잣말). 기다리지 않는다
func say(t: String) -> void:
	hud.say_c = {"t": t, "at": hud.clock, "until": hud.clock + read_time(t)}
	g.note("나: " + t)

func said(t: String, more := 0.3) -> void:
	say(t)
	await wait(read_time(t) + more)

func hear(t: String, sec := 2.4) -> void:
	g.note("(" + t + ")")
	if hud.captions:
		hud.hear_c = {"t": "(" + t + ")", "at": hud.clock, "until": hud.clock + sec}

# 다른 사람의 말. who가 사람 모델이면 입이 움직인다
func line(who: String, t: String, p: Person = null, more := 0.25) -> void:
	var sec := read_time(t)
	hud.line_c = {"who": who, "t": t, "at": hud.clock, "until": hud.clock + sec}
	g.note(who + ": " + t)
	if p:
		p.talk = t.length() * 0.115 + 0.2
	await wait(sec + more)

func task(t: String, goals := []) -> void:
	hud.task = {"t": t, "at": hud.clock}
	g.goals = goals
	g.goal_at = hud.clock
	g.note("[할 일] " + t)

func done() -> void:
	hud.task = {}
	g.goals = []

func ask(keys: Array, t: String) -> void:
	hud.prompt = {"keys": keys, "t": t}

func unask() -> void:
	hud.prompt = {}

# ---------- 화면 ----------
func fade(to: float, sec: float) -> void:
	var a: float = hud.black
	var k := 0.0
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
