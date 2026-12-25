# 장소 소리 [확정 2026-12-25]. 사람의 말은 글로만 나오므로 장소와 물건이 내는 소리로 채운다.
# 장소에 들어가면 저절로 놓이고, 문이 닫히면 문 너머의 소리가 멀어진다.
# 형광등, 냉장고, 보일러처럼 웅웅거리는 소리는 넣지 않는다 [확정 2026-12-25]
class_name Air
extends Node

var g                                 # game.gd
var here: Place
var them := {}                        # 이름 → {db, tag 전등 꼬리표, side 그 소리가 나는 곳, damp}
var next_pipe := 60.0

# [이름, 소리, 자리, 크기, 퍼지는 거리, 길, 높낮이, 전등 꼬리표, 나는 곳]
func _list() -> Array:
	var out := []
	match here.key:
		"villa":
			for n in 3:
				out.append(["gust%d" % n, "wind", Vector3(-3.1, 2.7 * n + 2.3, 3.3), 7.0, 1.0, "Wall", 1.0, "", "villa"])
			out.append(["tv", "tv", Vector3(2.35, 3.8, 0.0), -24.0, 1.6, "Wall", 1.0, "", "villa"])
			out.append(["gust_r", "wind", Vector3(5.1, 9.6, -7.6), 3.0, 1.0, "Wall", 1.03, "", "room402"])
		"alley":
			out.append(["tv", "tv", Vector3(3.6, 4.4, -5.0), 7.0, 1.3, "Wall", 0.98, "", "out"])          # 골목 어느 집 이층 창문
		"alley_day":
			out.append(["dryer", "dryer", Vector3(6.4, 1.0, 3.9), 13.0, 1.6, "Room", 1.0, "", "laundry"])
	return out

func enter(p: Place) -> void:
	here = p
	them.clear()
	next_pipe = randf_range(55.0, 80.0)
	for q in _list():
		var k: String = "a_" + q[0]
		g.sfx.near(k, q[1], q[2], -60.0, q[4], q[5], q[6])
		g.sfx.nears[k].max_db = 9.0
		them[k] = {"db": q[3], "tag": q[7], "side": q[8], "now": -60.0}

func leave() -> void:
	here = null
	them.clear()

# 내가 있는 곳과 소리가 나는 곳 사이의 문이 얼마나 열려 있나
func _muffle(side: String, mine: String) -> float:
	if side == mine:
		return 0.0
	var k := 0.0
	for id in ["402" if "room402" in [side, mine] else "", side, mine]:
		if g.doors.has(id):
			k = maxf(k, (g.doors[id] as Door).k)
	return lerpf(-24.0, -7.0, k)

func _mine() -> String:
	var z: String = g.zone_at(g.feet)
	return "out" if z.begins_with("alley") else z

# 201호의 텔레비전은 그 집이 남아 있는 동안 저녁에만 켜져 있다
func _tv_db(db: float) -> float:
	if here.key != "villa":
		return db
	var h: int = g.act.time_now()[0]
	if h < 17 or not (here.find("UNIT_201") as Node3D).visible:
		return -60.0
	return 15.0 - 7.0 * maxf(0.0, absf(g.feet.y - 2.7) - 0.5)

func tick(dt: float) -> void:
	if here == null or g.place != here:
		return
	var mine := _mine()
	for k in them:
		if not g.sfx.nears.has(k):
			continue
		var q: Dictionary = them[k]
		var p: AudioStreamPlayer3D = g.sfx.nears[k]
		var db: float = q["db"]
		if k == "a_tv":
			db = _tv_db(db)
		if q["tag"] != "":
			var on: float = here.lit_k(q["tag"])
			db += 20.0 * log(maxf(on, 0.0005)) / log(10.0)
		db = -60.0 if g.sfx.still else maxf(-60.0, db + _muffle(q["side"], mine))
		var fast := 400.0 if q["tag"] != "" and db < q["now"] - 20.0 else 40.0          # 불이 꺼지면 바로 멎는다
		q["now"] = move_toward(q["now"], db, dt * fast)
		p.set_meta("db", q["now"])
		p.volume_db = q["now"] + g.sfx.fx_db + g.sfx.air
	_pipe(dt, mine)

# 이따금 위층에서 내린 물이 벽 속으로 내려간다
func _pipe(dt: float, mine: String) -> void:
	if not here.key in ["villa", "basement"] or g.sfx.air < -1.0 or g.seat != null or g.hud.black > 0.5:          # 문 앞에 서 있는 한 시간에는 나지 않는다
		return
	next_pipe -= dt
	if next_pipe <= 0.0:
		next_pipe = randf_range(90.0, 150.0)
		pipe(mine)

func pipe(mine := "villa") -> void:
	match mine:
		"villa": g.sfx.play("pipe", -7.0, Vector3(0.3, g.feet.y + 2.4, 1.2), "Wall")
		"room402": g.sfx.play("pipe", -9.0, Vector3(6.7, 10.2, -2.4), "Wall")
		"office": g.sfx.play("pipe", -11.0, Vector3(10.4, 2.4, -3.0), "Wall")
		"basement": g.sfx.play("pipe", -6.0, g.feet + Vector3(1.0, 2.3, -3.0), "Hall")
