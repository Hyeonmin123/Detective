# 자동 놀이: 사람처럼 할 일을 찾아 걷고, 보고, 누른다. 막히면 어디서 막혔는지 적고 끝낸다.
#   godot --path . --headless --fixed-fps 12 res://game/game.tscn -- --auto [--at=office] [--to=stairs] [--snap=폴더,초]
extends Node

const PICK := {"파란 컵 두 개": "table1", "화분": "sill", "탁상시계": "drawer1", "담요": "bed", "책 세 권": "shelf1", "가족사진": "drawer2"}
const NAME := "한지우"

var g
var args := {}
var aim := Vector2.ZERO               # 고개 도는 빠르기
var on_for := 0.0
var idle := 0.0
var way := PackedVector3Array()
var re := 0.0
var paper_t := 0.0
var typed := 0
var snap := ""
var snap_every := 2.0
var snap_t := 0.0
var snaps := 0
var last := ""
var stuck := 0.0
var fps := 0
var fps_t := 0
var steps := {}
var was_at := Vector3.INF
var dark := false

func setup(game, a: Dictionary) -> void:
	g = game
	args = a
	if a.has("snap"):
		snap = String(a["snap"]).get_slice(",", 0)
		snap_every = float(String(a["snap"]).get_slice(",", 1))
	g.ticked.connect(_tick)

func _process(_dt: float) -> void:
	if g.hud.title:
		idle += _dt
		if idle > float(args.get("title", "2.0")):
			idle = 0.0
			g.start("auto" if args.has("cont") else "")

func _look(p: Vector3, dt: float, sec := 0.55) -> void:
	var d: Vector3 = p - g.eye()
	var wy := atan2(-d.x, -d.z)
	var wp := atan2(d.y, Vector2(d.x, d.z).length())
	var o := 2.0 / sec
	for i in 4:
		var h := dt / 4.0
		aim.x = clampf(aim.x + (o * o * wrapf(wy - g.yaw, -PI, PI) - 1.9 * o * aim.x) * h, -2.4, 2.4)
		aim.y = clampf(aim.y + (o * o * (wp - g.pitch) - 1.9 * o * aim.y) * h, -1.6, 1.6)
		g.turn(Vector2(-aim.x, -aim.y) * h)

func _tick() -> void:
	var dt: float = g.dt
	if g.hud.title or g._todo.size():          # 읽는 동안은 시간을 재지 않는다
		return
	_snap(dt)
	# 이어지는 장면에서 화면이 어두워지거나 몸이 저절로 옮겨지면 적어 둔다
	if (g.hud.black > 0.3) != dark:
		dark = not dark
		g.note("[화면] " + ("어두워짐" if dark else "밝아짐"))
	if was_at != Vector3.INF and was_at.distance_to(g.feet) > 0.5:
		g.note("[자리 튐] %s → %s" % [was_at.snapped(Vector3.ONE * 0.1), g.feet.snapped(Vector3.ONE * 0.1)])
	was_at = g.feet
	g.auto_in = Vector2.ZERO
	g.auto_run = args.has("run")
	if g.act.waiting():                      # 읽고 눌러서 넘긴다
		tap_t += dt
		if tap_t > float(args.get("tap", "0.5")):
			tap_t = 0.0
			g.act.next()
	if args.has("peek") and g.feet.y > 2.6 and g.feet.y < 2.8 and g.feet.x > 0.2 and peek_t < float(args["peek"]):          # 2층에서 텔레비전 소리가 나는 문을 돌아본다
		peek_t += dt
		_look(Vector3(2.5, 3.7, 0.0), dt, 0.9)
		return
	if args.has("to") and g.save.get("at", "") == args["to"]:
		_end("여기까지")
		return
	# 오래 막히면 끝낸다
	var now := "%s|%s|%s" % [g.logs.size(), g.feet.snapped(Vector3.ONE * 0.5), g.hud.paper.size()]
	stuck = stuck + dt if now == last else 0.0
	last = now
	if stuck > (60.0 if _beat() != "" else 25.0):
		print("   사람: ", g.cast.filter(func(c): return c.visible).map(func(c): return [c.name, c.at.snapped(Vector3.ONE * 0.1), c.solid]), " 길: ", Array(way).slice(0, 4), " 앉음: ", g.seat, " 자유: ", g.free, " 멈춤: ", g.still, " 문: ", g.doors.values().map(func(d): return [d.id, snappedf(d.k, 0.1), d.want]), " 자리들: ", g.spots.keys(), " 끌림: ", g.led)
		_end("막힘: 할 일 %s, 자리 %s, 볼 것 %s, 누를 것 %s" % [g.hud.task.get("t", ""), g.feet, g.goals, g.hover])
		return
	var h: Hud = g.hud
	if not h.paper.is_empty() or h.holding:
		_paper(dt)
		return
	if h.black > 0.5:
		return
	if args.has("caught") and _beat() == ("lock" if args["caught"] == "lock" else "run") and g.act.fails < 1:          # 일부러 안 뛰거나(--caught) 열쇠를 안 끼우고(--caught=lock) 잡혀 본다
		_idle(dt)
		return
	if args.has("back") and backs < int(args["back"]) and "at_back" in g.act and g.act.at_back and not g.act.turning:          # 등 뒤에 있을 때 돌아본다 --back=2
		back_t += dt
		if back_t > 0.8:
			g.turn(Vector2(-2.2 * dt, 0))
		return
	if back_t > 0.0 and g.act.get("turning") == true:
		back_t = 0.0
		backs += 1
	if args.has("face") and faces < 1 and _beat() == "chin":          # 턱이 들리는 대로 둔다
		if g.pitch > -0.14:
			faces += 1
		return
	if g.led:
		aim = Vector2.ZERO
		on_for = on_for + dt if g.keys_led and g.hover != "" else 0.0
		if on_for > 0.9:
			on_for = 0.0
			g.press()
		return
	if "cue" in g.act and g.act.cue.has("look") and g.act.lines_on > 0 and _night(dt):
		return
	if _beat() == "hang" and args.has("hang") and g.goals == ["hang"] and _hang(dt):
		return
	if _listen(dt):
		return
	if g.spots.has("chair") and g.seat == null and not sat and g.act.bae.pose == "sit":
		_look(g.spot_at("chair"), dt)
		sat = _try("chair", dt)
		return
	if h.picks.size():                # 고를 말
		pick_t += dt
		if pick_t > 1.6:
			pick_t = 0.0
			h.picked.emit(mini(int(args.get("say", "0")), h.picks.size() - 1))
	if _beat() == "corridor" and g.act.name == "night1" and not g.act.seen_out:      # 난간 앞에 가서 아래층을 내려다본다
		var rail := Vector3(5.2, 8.1, 1.45)
		if Vector2(g.feet.x - rail.x, g.feet.z - rail.z).length() > 0.3:
			_walk(rail + Vector3(0, 1.0, 0), dt)
		else:
			_look(Vector3(5.6, 5.6, 6.0), dt, 0.9)
		return
	if (g.goals.is_empty() and _plan().is_empty()) or (g.still and g.seat == null):
		_idle(dt)
		return
	var id := _goal()
	if id == "" and g.goals.has("up"):
		_walk(Vector3(5.8, 9.1, 0.8), dt)
		return
	if id == "":
		for q in g.goals:
			if g.spots.has(q) and g.spots[q]["on"] and not g.cast.any(func(c): return c.visible and c.walking() and c.at.distance_to(g.feet) < 5.0) and g.eye().distance_to(g.spot_at(q)) > 1.2:
				_walk(g.spot_at(q), dt)
				return
		_idle(dt)
		return
	var p: Vector3 = g.spot_at(id)
	var d: float = g.eye().distance_to(p)
	if g.seat != null:
		_look(p, dt, 0.7)
		if d > float(g.spots[id]["reach"]) * 0.97:
			g.auto_in = Vector2(0, -1)
		else:
			_try(id, dt)
		return
	var hop := _door(id)
	var w: String = g.spots[id].get("behind", "")          # 닫힌 옷장이나 욕실 안에 있으면 문부터 연다
	if hop == "" and w != "" and id != w and not g.spots[id]["on"] and g.spots.has(w):
		hop = w
	if hop != "":
		id = hop
		p = g.spot_at(id)
		d = g.eye().distance_to(p)
	var reach: float = g.spots[id]["reach"]
	if (":" in id or w != "" and id != w) and not g.act.in_sight(p):          # 벽 너머에 있으면 방 안으로 들어가서 본다
		on_for = 0.0
		_walk(Vector3(4.30, 9.1, -1.62) if g.spots[id].get("behind", "") == "bath" else Vector3(4.95, 9.1, -4.0), dt)
		return
	if (d < reach * 0.82 or (d < reach and way.size() <= 1)) and g.spots[id].get("in", g.zone_at(g.feet)) == g.zone_at(g.feet):
		way = PackedVector3Array()
		_look(p, dt)
		_try(id, dt)
		return
	on_for = 0.0
	_walk(p, dt)

# 첫째 밤에서 지금 벌어지는 일 (night1.gd)
static var backs := 0
static var faces := 0
var back_t := 0.0
func _beat() -> String:
	return g.act.beat if "beat" in g.act else ""

# 문 앞에 서 있는 동안 볼 곳
var beat_t := 0.0
var beat_was := ""
func _night(dt: float) -> bool:
	var b := _beat()
	if b != beat_was:
		beat_was = b
		beat_t = 0.0
	beat_t += dt
	var a: Act = g.act
	var see := {"isul": Vector3(2.35, 9.45, 0.64), "taeo": Vector3(9.25, 9.6, 0.64), "door": Vector3(5.8, 9.45, 0.0), "climb": Vector3(5.8, 9.3, 0.0), "enter": Vector3(6.05, 9.2, -0.4),
		"listen": Vector3(5.8, 9.0 if fmod(beat_t, 12.0) < 7.0 else 8.12, 0.0), "down": Vector3(5.6, 8.1, 0.15), "out": Vector3(5.6, 8.1, 0.25), "feet": Vector3(5.6, 8.1, 0.2), "chin": Vector3(5.6, 8.1, 0.25), "bell": Vector3(5.8, 9.2, 0.0),
		"below": Vector3(2.35, 9.4, 0.64) if fmod(beat_t, 14.0) < 6.0 else Vector3(5.8, 9.3, 0.0), "home": Vector3(2.35, 9.4, 0.3) if beat_t < 4.5 else Vector3(9.25, 9.4, 0.3)}
	if g.act.get("cue") is Dictionary and g.act.cue.has("look"):
		var c: Variant = g.act.cue["look"]
		_look(c.call() if c is Callable else c, dt, 0.9)
		return true
	if not see.has(b) or g.seat == null and b != "home":
		return false
	if b == "down" and beat_t < 1.5:
		return true
	_look(see[b], dt, 0.8)
	return true

# 찾는 동안 누를 차례 (night.gd의 plan). 한 번은 틀리게 적어 본다. --none=3 이면 셋째 밤에 아무것도 안 적고 건다
var pick_t := 0.0
var moved := false
func _plan() -> Array:
	if _beat() != "search":
		return []
	if args.has("none") and int(args["none"]) == g.act.day_:
		return ["skip"]
	return (g.act.plan as Array).filter(func(q): return g.spots.has(q))

# 이삿짐을 놓을 데. --hide 면 옷장과 욕실에도 놓는다
const HIDE := {"파란 컵 두 개": "closet1", "화분": "bath2", "탁상시계": "bath1", "담요": "chair", "책 세 권": "bed", "가족사진": "table2"}
func _put() -> String:
	var t := String(g.hud.task.get("t", ""))
	var to: Dictionary = HIDE if args.has("hide") else PICK
	for k in to:
		if t.begins_with(k) and g.spots.has("put:" + to[k]):
			return "put:" + to[k]
	for s in (["closet2", "closet1", "bath1"] if args.has("hide") else ["shelf2", "drawer1", "table2"]):          # 사진 숨기기
		if g.spots.has("put:" + s):
			return "put:" + s
	for s in g.spots:
		if String(s).begins_with("put:") and g.spots[s]["on"]:
			return s
	return ""

func _goal() -> String:
	if g.act.get("in_hand") != null:
		moved = true
	if g.act.get("in_hand") != null and g.spots.keys().any(func(q): return String(q).begins_with("put:")):
		return _put()
	if args.has("ear") and g.spots.has("w205") and g.feet.y > 2.6:          # 205호가 있던 벽에 귀를 대 본다
		return "w205"
	if _beat() == "search":
		var p := _plan()
		return p[0] if p.size() else ""
	for q in g.goals:
		if String(q).begins_with("put:"):
			return _put()
	if args.has("move") and not moved and g.spots.has("mv:" + String(args["move"])) and g.act.lines_on == 0:          # 저녁에 물건 하나를 옮겨 본다 --move=plant
		var m: String = "mv:" + String(args["move"])
		if not g.spots[m]["on"]:
			var w := Home.behind_door(g.act.spot_of(args["move"]))
			return w if w != "" and g.spots.has(w) else m
		return m
	for q in g.goals:
		if g.spots.has(q) and g.spots[q]["on"] and float(g.spots[q]["reach"]) > 0.0:
			return q
	return ""

# 가는 길을 막은 닫힌 문
func _door(goal: String) -> String:
	for id in g.doors:
		var d: Door = g.doors[id]
		if d.want > 0.0 or id == goal or not g.spots.has(id) or g.eye().distance_to(d.mid() + Vector3.UP) > 1.5:
			continue
		way = g.place.path(g.feet, g.place.ground(g.spot_at(goal) - Vector3(0, 1.0, 0)))
		var a := Vector2(d.a0.x, d.a0.z)
		var b := Vector2(d.b0.x, d.b0.z)
		var from: Vector3 = g.feet
		for q in way:
			var x: Variant = Geometry2D.segment_intersects_segment(a, b, Vector2(from.x, from.z), Vector2(q.x, q.z))
			if x != null:
				return id
			from = q
	return ""

func _walk(p: Vector3, dt: float) -> void:
	re -= dt
	if re <= 0.0 or way.is_empty():
		re = 0.4
		way = g.place.path(g.feet, g.place.ground(p - Vector3(0, 1.0, 0)))
	while way.size() > 1 and Vector2(way[0].x - g.feet.x, way[0].z - g.feet.z).length() < 0.22:
		way.remove_at(0)
	if way.is_empty():
		return
	# 한 걸음 앞을 보며 걷는다
	var a: Vector3 = way[0]
	var far: Vector3 = a
	var l: float = g.feet.distance_to(a)
	for i in range(1, way.size()):
		if l > 1.7:
			break
		l += way[i - 1].distance_to(way[i])
		far = way[i]
	var see := far if g.feet.distance_to(far) > 0.5 else p
	var up := clampf(see.y - g.feet.y, -0.8, 0.8)
	if args.has("gaze") and g.zone_at(g.feet) == "villa":          # 영상용: 모퉁이를 돌기 전에 다음 계단 쪽을 올려다본다
		var left := 2.9
		var at: Vector3 = g.feet
		for q: Vector3 in way:
			var s: float = at.distance_to(q)
			if s >= left:
				at = at.lerp(q, left / s)
				break
			left -= s
			at = q
		_look(at + Vector3(0, 1.30, 0), dt, 0.95)
	else:
		_look(Vector3(see.x, g.eye().y - 0.14 + up * 0.22, see.z), dt, 0.75)
	for d: Door in g.doors.values():                      # 열린 문짝을 돌아간다
		if d.k > 0.03 and absf(d.a0.y - g.feet.y) < 1.2:
			var h2 := Vector2(d.hinge.x, d.hinge.z)
			var t3: Vector3 = d.turned() * d.b0
			var tp := Vector2(t3.x, t3.z)
			var out := (tp - h2).normalized()
			var b := Vector2(g.feet.x, g.feet.z)
			# 이미 가려는 쪽에 서 있으면 문짝에 붙은 길만 조금 떼어 놓고 그대로 지나간다
			var side := Vector2(-out.y, out.x)
			var end: Vector3 = way[mini(5, way.size() - 1)]
			var sg := signf(side.dot(Vector2(end.x, end.z) - h2))
			if sg == signf(side.dot(b - h2)):
				var near := Geometry2D.get_closest_point_to_segment(Vector2(a.x, a.z), h2, tp)
				if near.distance_to(Vector2(a.x, a.z)) < 0.36:
					near += side * sg * 0.38
					var to := Vector3(near.x, a.y, near.y)
					if g.place.ground(to).distance_to(to) < 0.06:          # 떼어 놓은 자리가 벽 속이면 그냥 간다
						a = to
				continue
			for q: Vector3 in way.slice(0, 5):
				var c := Vector2(q.x, q.z)
				if Geometry2D.segment_intersects_segment(h2, tp + out * 0.2, b, c) != null:
					var by := tp + out * 0.42
					if by.distance_to(Vector2(g.feet.x, g.feet.z)) < 0.25:          # 문 끝까지 왔으면 건너편으로 돌아선다
						var n := Vector2(-out.y, out.x)
						by = tp + out * 0.15 + n * (0.5 if n.dot(c - tp) > 0.0 else -0.5)
					a = Vector3(by.x, a.y, by.y)
					for r: Vector3 in g.place.path(g.feet, g.place.ground(Vector3(by.x, g.feet.y, by.y))):      # 벽 너머면 문간부터 지난다
						if Vector2(r.x - g.feet.x, r.z - g.feet.z).length() > 0.22:
							a = Vector3(r.x, a.y, r.z)
							break
					break
				b = c
	var w := Vector2(a.x - g.feet.x, a.z - g.feet.z).normalized()
	g.auto_in = w.rotated(g.yaw)

func _try(id: String, dt: float) -> bool:
	on_for = on_for + dt if g.hover == id else 0.0
	if id != "store" and (not g.act.mind.is_empty() or (g.hud.clock < g.act.voice_to and g.act.lines_on == 0)):      # 하던 혼잣말은 다 듣고 누른다. 가게 문은 말하면서 연다
		on_for = minf(on_for, 0.3)
	if on_for > 0.55:
		on_for = 0.0
		g.press()
		if "plan" in g.act:
			(g.act.plan as Array).erase(id)
		return true
	return false

# 가까이에서 말하거나 다가오는 사람이 있으면 서서 본다
var sat := false
var wrongs := 0
var peek_t := 0.0
var tap_t := 0.0
# 장부 걸기를 다르게 해 본다. --hang=out 은 복도에 나가서, --hang=far 는 나가서 문까지 닫고, --hang=open 은 문을 열어 둔 채 방 안에서
func _hang(dt: float) -> bool:
	var h := String(args["hang"])
	var d: Door = g.act.door402
	var out: bool = g.zone_at(g.feet) == "villa"
	if (not out and d.want == 0.0) or (out and h == "far" and d.want > 0.0 and g.feet.z > 0.6):
		var p: Vector3 = g.spot_at("402")
		if g.spots["402"]["on"] and g.eye().distance_to(p) < 1.45:
			_look(p, dt)
			_try("402", dt)
		else:
			_walk(p, dt)
		return true
	if h != "open" and not out:
		_walk(Vector3(6.4, 9.2, 1.2), dt)
		return true
	return false

func _listen(dt: float) -> bool:
	for c in g.cast:
		var d: float = c.eye_pos().distance_to(g.eye())
		if not c.visible or absf(c.at.y - g.feet.y) > 1.6:
			continue
		if (g.act.lines_on > 0 and d < 2.7) or ("met" in g.act and c == g.act.isul and (not g.act.met or not c.walking()) and d < 3.4 and g.feet.y > 5.2):
			on_for = 0.0
			way = PackedVector3Array()
			_look(c.eye_pos(), dt, 0.7)
			return true
	return false

# 막차에서는 창밖을 보다가 일어나서 걸어 본다
var ride_t := 0.0
func _ride(dt: float) -> void:
	ride_t += dt
	if g.seat != null:
		_look(BusRide.RADIO if ride_t < 3.0 else Vector3(-2.4, 1.25, -1.3), dt, 1.5)
		if g.hud.prompt.get("t", "").begins_with("일어나서") and ride_t > 7.0:
			g.auto_in = Vector2(0, -1)
		return
	if g.feet.z > -2.3 and ride_t < 14.0:
		_walk(Vector3(0.0, 1.1, -2.5), dt)
		return
	way = PackedVector3Array()
	_look(Vector3(3.0, 1.2, -4.4) if ride_t < 17.5 else (Vector3(-3.0, 1.3, -3.4) if ride_t < 29.0 else Vector3(0.0, 1.95, -4.6)), dt, 1.5)

func _idle(dt: float) -> void:
	on_for = 0.0
	if g.place and g.place.key == "bus" and g.free:
		_ride(dt)
		return
	if _night(dt):
		return
	if g.room_dark and g.goals.is_empty() and g.zone_at(g.feet) == "room402":
		_look(Vector3(5.8, 9.35, 0.0), dt, 1.3)
		return
	if g.free and not g.still and not _beat() in ["run", "lock"]:
		# 가까운 사람을 본다
		for p in g.cast:
			if p.visible and p.at.distance_to(g.feet) < 6.0 and p.walking():
				if p.at.distance_to(g.feet) > 1.7:
					_walk(p.at + Vector3(0, 1.0, 0), dt)
				else:
					_look(p.eye_pos(), dt, 0.9)
				return

func _paper(dt: float) -> void:
	var h: Hud = g.hud
	paper_t += dt
	if h.paper.get("kind", "") == "ledger" and not h.paper.get("opts", []).is_empty():
		if h.paper["choose"] and paper_t > 2.0:
			var want := String(args.get("pick", "")).split(",")
			var ops: Array = h.paper["opts"]
			if wrongs < int(args.get("wrong", "0")):          # --wrong=4: 일부러 틀린 것을 네 번 적어 본다
				for o in ops.size():
					if ops[o][2] == "":
						wrongs += 1
						h.chose.emit(o)
						if args.has("outside"):          # --outside=4: 네 번째로 틀렸을 때의 문밖 발소리를 들어 본다
							g.act.outside(int(args["outside"]))
						return
			var n := 0
			for i in ops.size():
				if String(ops[i][2]) in want:
					n = i
			if h.paper.get("own", false) and args.has("own"):
				h.chose.emit(String(args["own"]))
			elif h.paper.get("own", false) and "none" in want:
				h.chose.emit(-1)
			else:
				h.chose.emit(n)
		elif not h.paper["choose"]:
			paper_t = 0.0
		return
	if h.paper.get("write", false):
		if typed == 0 and paper_t < 1.2:
			return
		if typed < NAME.length():
			if paper_t > 1.2 + typed * 0.5:
				typed += 1
				h.edit.text = NAME.substr(0, typed)
				h.edit.text_changed.emit(h.edit.text)
		elif paper_t > 1.2 + typed * 0.5 + 0.9:
			paper_t = 0.0
			typed = 0
			h.sign_it()
	elif not h.prompt.is_empty() and paper_t > float(args.get("read", "3" if h.paper.has("zoom") else "2.5")):
		paper_t = 0.0
		g.act.act("paper")

func _snap(dt: float) -> void:
	if snap == "":
		return
	if args.has("hand") and not g.arms.visible:          # 손이 보이는 동안만 찍는다
		return
	snap_t += dt
	if snap_t < snap_every:
		return
	snap_t = 0.0
	snaps += 1
	RenderingServer.render_loop_enabled = true          # 사진 찍는 순간만 그린다
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%03d.png" % [snap, args.get("tag", ""), snaps])
	RenderingServer.render_loop_enabled = false
	print("[사진] %03d %.1f" % [snaps, g.hud.clock])

func _end(t: String) -> void:
	print("== " + t)
	get_tree().quit(0 if t == "여기까지" else 1)
