# 진짜 키와 마우스 신호를 넣어 처음 화면, 설정, 멈춤, 벨 누르기, 걷기, 저장을 확인한다
#   godot --path . --headless --fixed-fps 30 res://game/game.tscn -- --keys --savedir=/tmp/어딘가
#   --keys=ledger 는 첫째 밤 장부 앞에서 저장한 것을 '이어 하기'로 열어 장부 단추를 눌러 본다
#   --keys=stairs 는 이설과 말하는 동안 4층으로 못 가고, 말이 끝나면 바로 갈 수 있는지 밀어 본다
#   --keys=follow 는 네 시에 이설을 따라 401호에(follow3은 태오를 따라 403호에) 들어갔다가 나와 본다
#   --keys=own 은 마지막 밤의 장부에 '세 시'를 진짜 글자로 쳐 본다
extends Node

var g
var bad := 0
var opt := {}
var talk := true

func setup(game, a: Dictionary) -> void:
	g = game
	opt = a
	if String(a.get("keys", "")) == "ledger":
		Keep.write("auto", {"at": "ledger", "name": "나"})
		run_ledger()
	elif String(a.get("keys", "")) == "own":
		Keep.write("auto", {"at": "n7_table", "name": "나"})
		run_own()
	elif String(a.get("keys", "")).begins_with("follow"):
		Keep.write("auto", {"at": "hour.4", "name": "나"})
		run_follow("403" if a["keys"] == "follow3" else "401")
	elif String(a.get("keys", "")) == "stairs":
		Keep.write("auto", {"at": "stairs", "name": "나"})
		run_stairs()
	else:
		run()

# 사람처럼 걷고 누르는 것은 자동 놀이에 맡기고, 장부가 펴지면 손을 뗀다
func walk_to_paper(au: Node) -> void:
	g.ticked.connect(au._tick)
	await until(func(): return g.hud.picking() and g.hud.paper.get("choose", false), 120.0)
	g.ticked.disconnect(au._tick)
	g.auto_in = Vector2.ZERO
	await frames(4)

func run_ledger() -> void:
	g.hud.rec_on = true
	await until(func(): return g.hud.title, 900.0)
	await frames(80)
	await click(button("이어 하기"))
	await until(func(): return g.place != null and g.place.key == "villa" and g.spots.has("book") and g.hud.black < 0.1)
	ok(g.spots.has("book"), "이어 하면 장부 앞에서 시작한다")
	var au: Node = load("res://game/dev/auto.gd").new()
	add_child(au)
	au.setup(g, {})
	g.ticked.disconnect(au._tick)
	await walk_to_paper(au)
	var first := String(g.hud.paper["opts"][0][0])
	ok(button("그만두기").x > 0.0 and button(first).x > 0.0, "장부에 단추가 보인다")
	await click(button("그만두기"))
	await until(func(): return g.hud.paper.is_empty(), 3.0)
	ok(g.hud.paper.is_empty() and g.act.rows.is_empty(), "그만두면 아무것도 적히지 않는다")
	await frames(20)
	await tap(KEY_E)
	await until(func(): return g.hud.picking(), 3.0)
	await click(button(first))
	await until(func(): return g.hud.paper.is_empty(), 8.0)
	ok(g.act.rows.size() == 1 and g.act.rows[0]["sk"] == 1.0, "틀린 것을 적으면 도장이 찍힌다: " + first)
	await walk_to_paper(au)
	ok(String(g.hud.paper["opts"][0][0]).begins_with("파란 컵"), "컵을 보면 파란 컵을 적을 수 있다")
	await click(button(String(g.hud.paper["opts"][0][0])))
	await until(func(): return g.hud.paper.is_empty() and g.spots.has("hang"), 12.0)
	ok(g.spots.has("hang"), "맞게 적으면 장부를 걸러 간다")
	print("== 안된 것 %d" % bad)
	get_tree().quit(bad)

# 이설이 말하는 동안 위로 올라가려고 밀어 보고, 마지막 말을 넘긴 뒤 얼마 만에 올라가는지 잰다
func run_stairs() -> void:
	g.hud.rec_on = true
	await until(func(): return g.hud.title, 900.0)
	await frames(80)
	await click(button("이어 하기"))
	var au: Node = load("res://game/dev/auto.gd").new()
	add_child(au)
	au.setup(g, {})
	await until(func(): return g.act.get("met") == true, 120.0)
	g.ticked.disconnect(au._tick)
	var push := func(): au._walk(Vector3(-2.7, 7.8, 4.6), 1.0 / 30.0)
	g.ticked.connect(push)
	await until(func(): return String(g.hud.line_c.get("t", "")).begins_with("이번엔"), 20.0)
	await frames(150)
	talk = false
	g.ticked.disconnect(push)
	var away := func(): au._walk(Vector3(8.5, 6.4, 0.9), 1.0 / 30.0)
	g.ticked.connect(away)
	await until(func(): return String(g.hud.line_c.get("t", "")).begins_with("저기요"), 12.0)
	ok(String(g.hud.line_c.get("t", "")).begins_with("저기요"), "말하는 도중에 가 버리면 이설이 부른다")
	await until(func(): return String(g.hud.line_c.get("t", "")).begins_with("이번엔"), 8.0)
	ok(String(g.hud.line_c.get("t", "")).begins_with("이번엔"), "부르고 나면 하던 말로 돌아온다")
	g.ticked.disconnect(away)
	g.ticked.connect(push)
	await frames(240)
	ok(g.feet.y < 5.75, "말하는 동안은 4층으로 못 간다: 높이 %.2f" % g.feet.y)
	while String(g.hud.line_c.get("t", "")).contains("아니에요") == false:
		g.act.next()
		await frames(12)
	await frames(60)
	ok(g.feet.y < 5.75, "마지막 말이 떠 있는 동안도 못 간다: 높이 %.2f" % g.feet.y)
	g.act.next()
	var n := 0
	while g.feet.y < 6.0 and n < 300:
		n += 1
		await frames(1)
	ok(n < 75, "말을 넘기면 바로 올라간다: %.1f초 만에 높이 %.2f, 이설 %s" % [n / 30.0, g.feet.y, g.act.isul.at.snapped(Vector3.ONE * 0.1)])
	print("== 안된 것 %d" % bad)
	get_tree().quit(bad)

func run_follow(no: String) -> void:
	var vps := [get_viewport()] + get_tree().root.find_children("*", "SubViewport", true, false)
	if opt.has("shot"):                  # 사진 찍을 때까지는 그리지 않는다
		for v in vps:
			v.disable_3d = true
	await until(func(): return g.hud.title, 900.0)
	await frames(80)
	await click(button("이어 하기"))
	var au: Node = load("res://game/dev/auto.gd").new()
	add_child(au)
	au.setup(g, {})
	await until(func(): return g.act != null and g.act.get("beat") == "home", 600.0)
	g.ticked.disconnect(au._tick)
	await until(func(): return g.doors.has(no), 20.0)
	var d: Door = g.doors[no]
	var who: Person = g.act.isul if no == "401" else g.act.taeo
	var x := 0.0 if no == "401" else 6.9
	var dest := [Vector2(x + 3.4, 0.9)]
	var walk := func():
		var v: Vector2 = dest[0] - Vector2(g.feet.x, g.feet.z)
		g.auto_in = v.normalized().rotated(g.yaw) if v.length() > 0.12 else Vector2.ZERO
	g.ticked.connect(walk)
	await until(func(): return d.k > 0.9 and who.at.z < 0.4, 40.0)
	dest[0] = Vector2(x + 2.45, 0.75)
	await until(func(): return g.feet.x < x + 2.7, 4.0)
	dest[0] = Vector2(x + 2.4, -1.3)
	var said_ := [false]
	for i in 150:
		said_[0] = said_[0] or String(g.hud.line_c.get("t", "")) == g.act.book["odd_i1" if no == "401" else "odd_t1"]["t"]
		await frames(1)
	ok(g.zone_at(g.feet) == "room" + no, "따라 들어간다: %s" % g.feet)
	ok(said_[0], "들어가면 주인이 말을 한다")
	if no == "401":
		await run_wall(d, who, vps)
		return
	await frames(300)
	if opt.has("shot"):
		for v in vps:
			v.disable_3d = false
		var to: Vector3 = who.eye_pos() - g.feet - Vector3(0, 1.55, 0)
		g.yaw = atan2(-to.x, -to.z)
		g.pitch = 0.0
	
		await frames(6)
		get_viewport().get_texture().get_image().save_png(String(opt["shot"]))
	ok((g.place.parts["room" + no] as Node3D).visible and who in g.cast, "안에 있으면 방도 주인도 사라지지 않는다")
	ok(g.zone_at(who.at) == "room" + no and who.at.z < -2.9, "주인이 방 안에 서서 나를 본다: %s" % who.at)
	ok(d.k > 0.9, "안에 있으면 문이 안 닫힌다")
	dest[0] = Vector2(x + 2.35, 0.9)
	await frames(200)
	ok(g.feet.z > 0.4 and d.k == 0.0 and not who in g.cast, "나오면 문이 닫힌다: %s" % g.feet)
	print("== 안된 것 %d" % bad)
	get_tree().quit(bad)

# 401호의 벽으로 다가가면 이설이 막고 내보낸다
func run_wall(d: Door, who: Person, vps: Array) -> void:
	g.auto_in = Vector2.ZERO
	var pl: Place = g.place
	var lamps := func(): return pl.lamps.filter(func(q): return q["part"] == "room401").map(func(q): return q["k"])
	var before: Array = lamps.call()
	if opt.has("stay"):                  # 들어가지 않고 벽만 본다
		await until(func(): return String(g.hud.line_c.get("t", "")) == g.act.book["odd_i3"]["t"], 12.0)
		ok(String(g.hud.line_c.get("t", "")) == g.act.book["odd_i3"]["t"], "벽을 보지 말라고 한다")
		g.auto_in = Vector2.ZERO
		g.yaw = 0.55
		g.pitch = 0.0
	else:
		var n := 0
		while g.free and n < 400:
			n += 1
			var v := Vector2(1.7, -4.6) - Vector2(g.feet.x, g.feet.z)
			g.auto_in = v.normalized().rotated(g.yaw)
			await frames(1)
		g.auto_in = Vector2.ZERO
	await until(func(): return not g.free, 8.0)
	ok(not g.free, "벽을 보려 하면 막는다: %s" % g.feet)
	ok(g.sfx.has_method("cut_air") and lamps.call().max() == 0.0, "불이 꺼진다")
	await until(func(): return lamps.call().max() > 0.0, 6.0)
	ok(lamps.call() == before, "불이 도로 켜진다")
	var gap: float = who.at.distance_to(g.feet)
	ok(gap < 0.75, "코앞에 서 있다: %.2f" % gap)
	if opt.has("shot"):
		for v in vps:
			v.disable_3d = false
		await frames(14)
		get_viewport().get_texture().get_image().save_png(String(opt["shot"]))
		await until(func(): return g.feet.z > -1.6 or g.free, 9.0)
		get_viewport().get_texture().get_image().save_png(String(opt["shot"]).replace(".png", "_out.png"))
	await until(func(): return g.free, 20.0)
	ok(g.free and not g.led and g.feet.z > 0.3, "문밖으로 내보내고 다시 움직일 수 있다: %s" % g.feet)
	g.auto_in = Vector2(0, -1).rotated(g.yaw)
	await frames(200)
	ok(d.k == 0.0 and not who in g.cast and g.zone_at(g.feet) == "villa", "문이 닫히고 다시 못 들어간다: %s" % g.feet)
	print("== 안된 것 %d" % bad)
	get_tree().quit(bad)

# 마지막 밤. 단추로 고르다 돌아오고, 맨 아랫줄을 눌러 글자를 친다
func run_own() -> void:
	g.hud.rec_on = true
	await until(func(): return g.hud.title, 900.0)
	await frames(80)
	await click(button("이어 하기"))
	var au: Node = load("res://game/dev/auto.gd").new()
	add_child(au)
	au.setup(g, {})
	await until(func(): return g.hud.paper.get("own", false) and g.hud.paper.get("choose", false), 600.0)
	g.ticked.disconnect(au._tick)
	await frames(4)
	ok(button("일곱 밤 적기").x > 0.0 and button("펜 내려놓기").x > 0.0, "마지막 장부에 단추가 보인다")
	await click(button("다른 사람 이름 적기"))
	await until(func(): return button("이설 적기").x > 0.0, 5.0)
	ok(button("이설 적기").x > 0.0, "이름을 고르는 단추가 보인다")
	await click(button("다시 고르기"))
	await until(func(): return button("일곱 밤 적기").x > 0.0, 5.0)
	ok(button("일곱 밤 적기").x > 0.0, "다시 고르기를 누르면 처음으로 돌아온다")
	for t in ["세", "세 시"]:
		await until(func(): return g.hud.paper.get("choose", false) and not g.hud.paper.get("typing", false), 12.0)
		await frames(6)
		await click(Vector2(136, 215))
		ok(g.hud.paper.get("typing", false), "맨 아랫줄을 누르면 쓸 수 있다")
		await frames(4)
		for c in t:
			await tap(KEY_SPACE if c == " " else KEY_A, c.unicode_at(0))
		ok(g.hud.edit.text == t, "글자가 써진다: " + g.hud.edit.text)
		await click(button("다 썼다"))
		await frames(30)
		if t == "세":
			await until(func(): return g.hud.paper.get("choose", false), 12.0)
			ok(g.hud.paper.get("choose", false), "'세'만 쓰면 모자란다고 하고 다시 고른다")
	await until(func(): return g.hud.paper.is_empty(), 30.0)
	ok(g.hud.paper.is_empty(), "'세 시'를 쓰면 장부가 닫히고 결말로 간다")
	print("== 안된 것 %d" % bad)
	get_tree().quit(bad)

func ok(c: bool, t: String) -> void:
	print(("  됨  " if c else "  안됨 ") + t)
	if not c:
		bad += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func key(k: Key, down: bool, u := 0) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.unicode = u
	e.pressed = down
	Input.parse_input_event(e)

func tap(k: Key, u := 0) -> void:
	key(k, true, u)
	await frames(2)
	key(k, false, u)
	await frames(2)

func click(p: Vector2) -> void:
	var xf: Transform2D = get_viewport().get_final_transform()
	for d in [true, false]:
		var m := InputEventMouseMotion.new()
		m.position = xf * p
		m.global_position = m.position
		Input.parse_input_event(m)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = xf * p
		e.global_position = e.position
		e.pressed = d
		Input.parse_input_event(e)
		await frames(2)

func move(d: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.relative = d
	m.screen_relative = d
	Input.parse_input_event(m)
	await frames(1)

func button(t: String) -> Vector2:
	for r in g.hud.rec:
		if String(r[1]) == t:
			return (r[0] as Rect2).get_center()
	return Vector2(-1, -1)

func until(f: Callable, sec := 60.0) -> bool:
	var n := int(sec * 30)
	while n > 0 and not f.call():
		await frames(1)
		if g._todo.is_empty():          # 장소를 읽는 동안은 시간을 재지 않는다
			n -= 1
		if talk and n % 20 == 0 and g.act and g.act.waiting():      # 사람처럼 눌러서 다음 말로 넘긴다
			await click(Vector2(160, 120))
	return f.call()

func run() -> void:
	g.hud.rec_on = true
	await until(func(): return g.hud.title, 900.0)
	await frames(80)
	ok(g.hud.title, "처음 화면이 뜬다")
	await click(button("설정"))
	ok(g.hud.page == 2, "설정이 열린다")
	var s0: bool = g.hud.soft
	await click(button("꺼짐") if not s0 else button("켜짐"))
	ok(g.hud.soft != s0 or g.hud.captions == false, "설정을 바꿀 수 있다")
	g.hud.soft = s0
	g.hud.captions = true
	var v0: Dictionary = g.hud.vol.duplicate()
	var b0: float = g.hud.bright
	var bar := func(t: String) -> Vector2: return Vector2(g.hud.BAR.position.x + g.hud.BAR.size.x * 0.25, button(t).y)
	for q in [["전체 소리", "all"], ["화면 밝기", "bright"]]:
		await click(bar.call(q[0]))
		await frames(3)
		ok(absf(g.hud.value(q[1]) - 0.25) < 0.06, "막대로 맞춘다: %s %.2f" % [q[0], g.hud.value(q[1])])
	g.hud.vol = v0
	g.hud.bright = b0
	g.hud._save_settings()
	await tap(KEY_ESCAPE)
	await click(button("시작"))
	ok(g.hud.page == 1, "시작하기 전에")
	await click(button("시작하기"))
	await until(func(): return g.place != null and g.place.key == "bus" and g.hud.black < 0.1)
	ok(g.place.key == "bus" and g.seat != null, "막차에 앉아 시작한다")
	var y0: float = g.yaw
	for i in 10:
		await move(Vector2(12, 3))
	ok(absf(g.yaw - y0) > 0.1, "마우스로 둘러본다")
	await tap(KEY_ESCAPE)
	ok(g.hud.pause and get_tree().paused, "Esc로 멈춘다")
	var c0: float = g.hud.clock
	await frames(30)
	ok(g.hud.clock == c0, "멈추면 시간이 멎는다")
	await click(button("계속하기"))
	ok(not g.hud.pause, "계속하기")
	talk = false
	ok(await until(func(): return g.act.waiting(), 30.0), "말이 끝나면 누를 때까지 기다린다")
	await frames(90)
	ok(g.act.waiting(), "누르지 않으면 넘어가지 않는다")
	var t0: float = g.act.turn_at
	await click(Vector2(160, 120))
	await frames(4)
	ok(g.act.turn_at != t0, "누르면 다음 말로 넘어간다")
	talk = true
	await until(func(): return g.spots.has("bell"))
	for i in 200:
		if not g.spots.has("bell"):
			break
		if g.hover == "bell":
			break
		var p: Vector3 = g.cam.global_transform.affine_inverse() * g.spot_at("bell")
		await move(Vector2(atan2(p.x, -p.z), -atan2(p.y, -p.z)) / 0.0022 * 0.3)
	ok(g.hover == "bell", "벨을 볼 수 있다")
	await tap(KEY_E)
	key(KEY_W, true)
	await frames(40)
	key(KEY_W, false)
	ok(g.seat == null, "걷는 키를 누르면 자리에서 일어난다")
	await until(func(): return g.spots.has("off"))
	var au: Node = load("res://game/dev/auto.gd").new()      # 문까지는 자동 놀이가 걸어간다
	add_child(au)
	au.setup(g, {})
	await until(func(): return g.hover == "off")
	g.ticked.disconnect(au._tick)
	au.queue_free()
	g.auto_in = Vector2.ZERO
	await tap(KEY_E)
	await until(func(): return g.place != null and g.place.key == "alley" and g.free and g.hud.black < 0.1)
	var f0: Vector3 = g.feet
	key(KEY_W, true)
	await frames(45)
	key(KEY_W, false)
	await frames(10)
	var w0: float = f0.distance_to(g.feet)
	ok(w0 > 1.2, "W로 걷는다 %.2f m" % w0)
	f0 = g.feet
	key(KEY_SHIFT, true)
	key(KEY_W, true)
	await frames(45)
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	await frames(10)
	ok(f0.distance_to(g.feet) > w0 * 1.4, "Shift를 누르면 달린다 %.2f m" % f0.distance_to(g.feet))
	f0 = g.feet
	key(KEY_D, true)
	await frames(30)
	key(KEY_D, false)
	ok(g.feet.x > f0.x + 0.5, "D로 옆걸음")
	# 벽 밖으로 나가지 않는다
	seed(7)
	for i in 40:
		g.yaw = randf() * TAU
		key(KEY_W, true)
		await frames(20)
	key(KEY_W, false)
	var gr: Vector3 = g.place.ground(g.feet)
	ok(gr.distance_to(g.feet) < 0.05, "마구 걸어도 바닥 위에 있다 %s" % g.feet)
	ok(g.save.get("at", "") == "alley", "골목에서 저장되었다")
	print("== 안된 것 %d" % bad)
	get_tree().quit(bad)
