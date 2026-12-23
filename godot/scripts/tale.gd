# 이야기의 차례. 장은 7에서 1로 내려가고, 장 안의 장면(beat)이 바뀔 때마다 저장한다.
# 장면 하나는 장의 코드(ch7.gd, ch6.gd)에 있는 함수 하나다. 이어 하면 그 장면의 처음부터 다시 한다.
class_name Tale
extends Node

signal ticked                   # 멈춤 화면이 아닐 때 매 프레임. 장면의 모든 기다림은 이것을 센다

const CHAPTERS := {7: preload("res://scripts/ch7.gd"), 6: preload("res://scripts/ch6.gd")}   # 지금까지 만든 장

var m                           # main.gd
var S: Story
var ui: PhoneUI
var dt := 0.0
var running := false
var ch: Chapter
var n := 7
var beat := ""
var free := true                # 방의 물건을 누를 수 있다
var code := ""                  # 도어락에 누른 번호
var trace := Trace.new()
var rec := false                # 움직임을 적는 중

func setup(main) -> void:
	m = main
	S = m.story
	ui = m.ui
	S.refused.connect(func(ph): if ch: ch.refused(ph))
	S.notified.connect(func(ph, _a, _i, _w, _t): m.sfx.notify(ph, ph == "unni" and m.state["phone"] == "desk"))
	ui.dialed.connect(func(ph, id): if ch: ch.dialed(ph, id))
	ui.entered.connect(func(ph, app, id): if ch: ch.entered(ph, app, id))
	ui.call_pressed.connect(func(w): if ch: ch.pressed = w)

func _process(delta: float) -> void:
	dt = delta
	if running:
		S.t = maxf(S.t, minf(S.t + delta, S.t_max))
		if rec:
			var p := _pose()
			trace.rec(delta, m.pp, p.x, p.y)
	ticked.emit()

# 적어 둘 고개의 방향: 물건을 가까이 보는 동안에는 그 물건 쪽
func _pose() -> Vector2:
	if m.view == "W" or m.view == "C6" or not m.views.has(m.view):
		return Vector2(m.yaw, m.pitch)
	var d: Vector3 = m.views[m.view]["look"] - m.pp
	return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

# ---------- 시작 ----------
func start(slot: String) -> void:
	if slot == "":
		_play(7, "", false)
		return
	var d := Save.read(slot)
	if d.is_empty():
		ui.load_settings()
		return
	S.restore(d["story"])
	m.state.merge(d["state"], true)
	trace.unpack(d["trace"])
	ui.have_unni = d["have_unni"]
	ui.one = d["one"]
	ui.nav = d["nav"].duplicate(true)
	ui.black = 1.0
	m.closet.set_door(d["closet"])
	m.enter(d["place"])
	m.pp = d["pp"]
	m.yaw = d["yaw"]
	m.pitch = d["pitch"]
	m._jump("W")
	_play(int(d["ch"]), d["beat"], true)

# 확인용: "ch6.unni"처럼 적은 장면부터. 앞의 장면은 겪은 것으로 친다
func start_at(at: String) -> void:
	var c := int(at.get_slice(".", 0).trim_prefix("ch"))
	var b := at.get_slice(".", 1) if at.contains(".") else ""
	for k in range(7, c - 1, -1):
		var x: Chapter = CHAPTERS[k].new()
		add_child(x)
		x.setup(self)
		for q in x.beats():
			if k == c and (q == b or b == ""):
				break
			x.pretend(q)
		x.queue_free()
	ui.black = 1.0
	_play(c, b, true)

func _play(num: int, b: String, loaded: bool) -> void:
	ui.title = false
	ui.page = 0
	running = true
	n = num
	while CHAPTERS.has(n):
		ch = CHAPTERS[n].new()
		add_child(ch)
		ch.setup(self)
		var list := ch.beats()
		var i := maxi(0, list.find(b))
		while i < list.size():
			beat = list[i]
			ch.clear()
			if not loaded:
				_save("auto")
				if i == 0:
					_save("ch%d" % n)
			elif not beat in ch.opens():
				ch.fade(0.0, 1.2)
			loaded = false
			await ch.call(beat)
			i += 1
		ch.queue_free()
		ch = null
		b = ""
		n -= 1
	_soon()

# 아직 만들지 않은 장에 왔다
func _soon() -> void:
	var e := Ending.new()
	add_child(e)
	e.setup(self)
	await e.soon(n)

# 장을 그 자리에서 끝내고 결말로 간다 (장면의 기다림도 함께 사라진다)
func finish(ending: String) -> void:
	ch.queue_free()
	ch = null
	rec = false
	var e := Ending.new()
	add_child(e)
	e.setup(self)
	ch = e
	e.call(ending)

func _save(slot: String) -> void:
	Save.write(slot, {"v": Save.VER, "ch": n, "beat": beat, "story": S.snapshot(), "state": m.state.duplicate(true), "trace": trace.pack(),
		"have_unni": ui.have_unni, "one": ui.one, "nav": ui.nav.duplicate(true), "closet": m.closet.goal,
		"place": m.place, "pp": m.pp, "yaw": m.yaw, "pitch": m.pitch})

func home() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

# ---------- 방에서 누른 것 ----------
func act(k: String) -> void:
	if ch == null:
		return
	S.flags["saw_!" + k] = true
	ch.act(k)

func saw(k: String) -> void:
	if k != "W" and ch:
		var first := not S.flags.has("saw_" + k)
		S.flags["saw_" + k] = true
		ch.saw(k, first)

func fresh(k: String) -> bool:
	return running and not S.flags.has("saw_" + k)

func can(k: String) -> bool:
	return ch != null and ch.can(k)

func input(ev: InputEvent) -> bool:
	return ch != null and ch.input(ev)
