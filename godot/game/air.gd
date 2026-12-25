# 장소 소리 [확정 2026-12-25]. 사람의 말은 글로만 나오므로 장소와 물건이 내는 소리로 채운다.
# 장소에 들어가면 저절로 놓인다. 전등은 불이 꺼지면 함께 멎고, 문이 닫히면 문 너머의 소리가 멀어진다.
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
			for n in 4:
				var y := 2.7 * n
				var f := "f%d" % (n + 1)
				out.append(["tube%da" % n, "tube", Vector3(0.65, y + 2.45, 3.3), 7.0, 0.9, "Hall", [1.0, 0.985, 1.012, 0.994][n], f, "villa"])
				out.append(["tube%db" % n, "tube", Vector3(3.4 if n else 4.0, y + 2.45, 0.8), 6.0, 0.9, "Hall", [1.006, 0.991, 1.009, 0.988][n], f, "villa"])
				out.append(["tube%dc" % n, "tube", Vector3(7.6, y + 2.45, 0.8 if n else 5.8), 6.0, 0.9, "Hall", [0.982, 1.014, 0.996, 1.004][n], f, "villa"])
				if n < 3:
					out.append(["gust%d" % n, "wind", Vector3(-3.1, y + 2.3, 3.3), 7.0, 1.0, "Wall", 1.0, "", "villa"])
			out.append(["tv", "tv", Vector3(2.35, 3.8, 0.0), -24.0, 1.6, "Wall", 1.0, "", "villa"])
			out.append(["tube_o", "tube", Vector3(8.8, 2.2, -1.8), -2.0, 0.9, "Room", 0.978, "office", "office"])
			out.append(["tube_r", "tube", Vector3(5.1, 10.6, -4.6), -5.0, 0.9, "Room", 1.018, "room", "room402"])
			out.append(["gust_r", "wind", Vector3(5.1, 9.6, -7.6), 3.0, 1.0, "Wall", 1.03, "", "room402"])
		"alley":
			for i in 4:
				out.append(["lamp%d" % i, "tube", [Vector3(0.9, 5.2, 18.6), Vector3(-0.9, 5.2, 7.9), Vector3(0.9, 5.9, -0.2), Vector3(-0.9, 6.8, -9.6)][i], 5.0, 0.9, "Out", [0.97, 1.0, 0.985, 1.01][i], "street%d" % i, "out"])
			out.append(["tube_e", "tube", Vector3(0.0, 4.6, -13.6), 4.0, 0.9, "Out", 1.004, "entry", "out"])
			out.append(["tv", "tv", Vector3(3.6, 4.4, -5.0), 7.0, 1.3, "Wall", 0.98, "", "out"])          # 골목 어느 집 이층 창문
			out.append(["tube_s", "tube", Vector3(-5.4, 2.4, 11.6), 2.0, 1.0, "Room", 1.0, "store", "store"])
			out.append(["cooler", "cooler", Vector3(-8.6, 1.0, 12.2), 2.0, 1.4, "Room", 1.0, "", "store"])
		"alley_day":
			out.append(["tube_s", "tube", Vector3(-5.4, 2.4, 11.6), 2.0, 1.0, "Room", 1.0, "", "store"])
			out.append(["cooler", "cooler", Vector3(-8.6, 1.0, 12.2), 2.0, 1.4, "Room", 1.0, "", "store"])
			out.append(["dryer", "dryer", Vector3(6.4, 1.0, 3.9), 13.0, 1.6, "Room", 1.0, "", "laundry"])
			out.append(["tube_l", "tube", Vector3(5.6, 2.4, 4.2), 1.0, 1.0, "Room", 0.99, "", "laundry"])
		"basement":
			for i in 12:
				out.append(["tube%d" % i, "tube", Vector3(0, 2.1, -1.4 - 2.9 * i) if i < 8 else Vector3([1.4, 6.9, 11.6, 14.1][i - 8], 2.4, -23.6), 5.0, 0.8, "Hall", 0.97 + 0.012 * (i * 5 % 7), "d%d" % i, "basement"])
			out.append(["boiler", "cooler", Vector3(-0.4, 0.8, -23.9), 6.0, 1.3, "Hall", 0.62, "", "basement"])
		"home":
			out.append(["frig", "cooler", Vector3(0.7, 0.8, 0.4), -10.0, 0.9, "Room", 0.96, "", "home"])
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
