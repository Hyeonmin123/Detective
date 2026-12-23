# 자동 놀이 (개발용): 사람처럼 마우스와 키보드만으로 끝까지 놀아 본다.
#   godot -- --play=끝까지 --playout=폴더 [--at=ch6.unni]
# 이야기의 함수를 직접 부르지 않는다. 화면 왼쪽 위의 '할 일'과 조작 안내, 고를 말만 보고 따라간다.
#   끝까지    만든 데까지 간다. 들은 말과 할 일을 시각과 함께 적고(대본), 겹치거나 잘린 글이 있는지 본다
#   딴짓      할 일을 바로 하지 않고 다른 물건을 누르고, 멈췄다가, 폰을 뒤지면서 간다
#   이어하기  장면이 바뀔 때마다 처음 화면으로 나갔다가 이어 한다
#   누움      침대에 누워 숨은 결말까지 간다
#   메뉴      처음 화면, 장 고르기, 멈춤 화면을 눌러 보고 찍는다 (--savedir에 저장이 있어야 장 고르기가 나온다)
# --fast=6   게임의 시간을 6배로 (기본). 찍을 때는 1
# --show=1   영상으로 뽑을 때. 사람처럼 천천히 둘러보고, 말을 다 읽고 움직인다 (play/film.sh)
# --upto=door  그 장면이 시작되면 끝낸다
# --snap=1   새 말이나 할 일이 나올 때마다 화면을 찍는다
extends Node

var out_dir := ""
var path := ""
var fast := 6.0
var snap := false
var show := false
var upto := ""
var look := Vector2.INF       # 보려는 쪽 (좌우, 위아래)
var spin := Vector2.ZERO
var heard := Vector3.INF
var gaze_in := 0.0
var base := Vector2.INF
var fails: Array = []
var warns := {}
var seen := {}
var n_shot := 0
var drawing := 0
var n_walk := 0.0
var clock := 0.0
var last_beat := ""
var ended := false
var idle := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = 11
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fast="):
			fast = float(a.trim_prefix("--fast="))
		elif a.begins_with("--snap="):
			snap = true
		elif a.begins_with("--show="):
			show = true
		elif a.begins_with("--upto="):
			upto = a.trim_prefix("--upto=")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.time_scale = fast
	_run()

func now_ms() -> int:
	return int(clock * 1000.0)

func secs(t: float) -> int:
	return now_ms() + int(t * 1000)

func m() -> Node:
	return get_tree().current_scene

func ui() -> PhoneUI:
	return m().ui

func S() -> Story:
	return m().story

func ready_now() -> bool:
	return m() != null and m().get("tale") != null and ui() != null

func frames(n := 1) -> void:
	for i in n:
		await get_tree().process_frame
	while not ready_now():   # 장면을 새로 여는 중
		await get_tree().process_frame

func pause(s: float) -> void:
	await get_tree().create_timer(s).timeout
	await frames(1)

func fail(s: String) -> void:
	fails.append("%s %s · %s" % [last_beat, S().now(), s])
	print("[play] !! 실패 %s" % fails[-1])
	await shot("fail_%d" % fails.size())
	if fails.size() >= 4:
		_finish()

func shot(name: String) -> void:
	if out_dir == "":
		return
	drawing += 1
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	drawing -= 1

func _finish() -> void:
	if ended:
		return
	ended = true
	Engine.time_scale = 1.0
	print("[play] ===== %s 게임 시간 %d분 %d초, 실패 %d, 살필 것 %d" % [path, int(clock) / 60, int(clock) % 60, fails.size(), warns.size()])
	get_tree().quit(1 if fails.size() else 0)

# ---------- 적기 ----------
func _process(delta: float) -> void:
	clock += delta
	# 방은 스무 장에 한 번만 그린다 (찍을 때는 꼭 그린다). 셈은 그대로 다 한다
	RenderingServer.render_loop_enabled = show or drawing > 0 or Engine.get_process_frames() % 20 == 0
	if ended or not ready_now():
		return
	var u := ui()
	u.rec_on = true
	var tl = m().tale
	if tl.running and tl.beat != last_beat:
		last_beat = tl.beat
		print("[play] ── %d.%s  %d초" % [tl.n, tl.beat, int(clock)])
		if upto == tl.beat:
			_finish()
			return
	if show:
		_eyes(delta)
	for q in [["초아", u.say_c], ["말", u.line_c], ["소리", u.hear_c], ["할 일", u.task], ["안내", u.prompt], ["글", u.big]]:
		if (q[1] as Dictionary).is_empty():
			continue
		var t: String = str(q[1].get("t", ""))
		if q[0] == "안내":
			t = "[" + " ".join(q[1]["keys"]) + "] " + t
		elif q[0] == "말":
			t = q[1]["who"] + ": " + t
		var k: String = q[0] + t + str(q[1].get("at", ""))
		if seen.has(k):
			continue
		seen[k] = true
		if q[0] == "소리" and m().place == "room":
			for w in ["계단", "발소리", "구두", "번호", "두드리"]:
				if t.contains(w):
					heard = Vector3(2.35, 1.25, 7.0)
					gaze_in = 6.0
			if t.contains("흔들리는"):
				heard = Closet.SLIT
				gaze_in = 6.0
		elif t.contains("문 앞까지 와서"):
			heard = Vector3(2.35, 0.75, 7.0)
			gaze_in = 22.0
		print("[play] %4d초 %s %s  %s" % [int(clock), S().now(), q[0], t])
		if snap:
			n_shot += 1
			_later_shot("%03d_%s" % [n_shot, String(q[0]).replace(" ", "")])
	for ph in S().box:
		for app in S().box[ph]:
			for id in S().box[ph][app]:
				var ms: Array = S().box[ph][app][id]["msgs"]
				var k2 := "%s/%s/%s" % [ph, app, id]
				if not seen.has(k2) or seen[k2] > ms.size():
					seen[k2] = ms.size()
				elif seen[k2] < ms.size():
					for i in range(seen[k2], ms.size()):
						print("[play] %4d초 %s %s 폰(%s %s) %s: %s" % [int(clock), S().now(), {"unni": "언니", "choa": "초아"}[ph], app, S().box[ph][app][id]["name"], "나" if ms[i]["f"] == "me" else "상대", ms[i]["t"]])
					seen[k2] = ms.size()

func _later_shot(name: String) -> void:
	await get_tree().create_timer(1.1).timeout
	await shot(name)

# ---------- 보기 ----------
func visible_labels() -> Array:
	var rec: Array = ui().rec
	var out: Array = []
	for i in rec.size():
		if rec[i][1] == "":
			continue
		var r: Rect2 = rec[i][0]
		var c := r.get_center()
		if not Rect2(0, 0, 320, 240).has_point(c) and not (r.end.y > 2 and r.position.y < 0):
			continue
		var hid := false
		for j in range(i + 1, rec.size()):
			if rec[j][1] == "" and (rec[j][0] as Rect2).has_point(c):
				hid = true
				break
		if not hid:
			out.append([r, rec[i][1]])
	return out

# 글이 겹치거나 화면 밖으로 나가는지 살핀다
func check_layout() -> void:
	var u := ui()
	if (u.rise > 0.0 and u.rise < 1.0) or u.black > 0.02 or not u.hero.is_empty():
		return
	var ls := visible_labels()
	for i in ls.size():
		var a: Rect2 = ls[i][0]
		var s: String = ls[i][1]
		if s.strip_edges() == "" or s == "·":
			continue
		if a.position.x < 0 or a.end.x > 320.5:
			warn("화면 밖으로 나간 글: '%s' x=%d~%d" % [s, a.position.x, a.end.x])
		elif u.rise == 1.0 and u.up != "" and a.position.x < PhoneUI.GLASS.end.x and a.end.x > PhoneUI.GLASS.end.x + 0.5:
			warn("휴대폰 밖으로 나간 글: '%s' ~%d" % [s, a.end.x])
		for j in range(i + 1, ls.size()):
			if ls[j][1] == s or String(ls[j][1]).strip_edges() == "":
				continue
			var x := a.grow(-0.9).intersection((ls[j][0] as Rect2).grow(-0.9))
			if x.size.x > 0.9 and x.size.y > 0.9:
				warn("겹친 글: '%s' × '%s'" % [s, ls[j][1]])

func warn(s: String) -> void:
	var k := RegEx.create_from_string("[0-9]+").sub(s, "0", true)
	if warns.has(k):
		return
	warns[k] = s
	print("[play] ?? %s · %s" % [last_beat, s])
	shot("warn_%d" % warns.size())

# ---------- 손 ----------
func move(p: Vector2) -> void:
	if show:
		var p0 := get_viewport().get_mouse_position()
		for i in 9:
			get_viewport().warp_mouse(p0.lerp(p, smoothstep(0.0, 1.0, (i + 1) / 9.0)))
			await get_tree().process_frame
	get_viewport().warp_mouse(p)
	await frames(2)

func button(b: int) -> void:
	var p := get_viewport().get_final_transform() * get_viewport().get_mouse_position()
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = b
		ev.pressed = down
		ev.position = p
		ev.global_position = p
		Input.parse_input_event(ev)
		await frames(1)
	await frames(1)

func click(p: Vector2) -> void:
	await move(p)
	await button(MOUSE_BUTTON_LEFT)

func key(code: int, uni := 0) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.unicode = uni if down else 0
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(1)
	await frames(1)

# 마우스를 이만큼 움직인 것처럼 (걷는 동안의 시선)
func turn_by(dyaw: float, dpitch: float) -> void:
	if show:
		look = Vector2(m().yaw + dyaw, clampf(m().pitch + dpitch, -1.1, 1.1))
	else:
		_turn(dyaw, dpitch)

# 영상용: 보려는 쪽으로 고개를 부드럽게 돌린다
func _eyes(delta: float) -> void:
	gaze_in -= delta
	if look == Vector2.INF or m().view != "W" or m().led or m().moving or m().glance_t > 0.0 or ui().up != "":
		spin = Vector2.ZERO
		look = Vector2.INF
		return
	var e := Vector2(wrapf(look.x - m().yaw, -PI, PI), look.y - m().pitch)
	spin += (e * 20.0 - spin * 9.0) * delta
	spin = spin.limit_length(2.1)
	_turn(spin.x * delta, spin.y * delta)

# 할 일이 없을 때: 소리가 난 쪽을 보고, 가끔 천천히 둘러본다
func _gaze() -> void:
	if heard != Vector3.INF:
		var d: Vector3 = heard - m().pp
		look = Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		if gaze_in <= 0.0:
			heard = Vector3.INF
			gaze_in = 3.0
			base = look
	elif gaze_in <= 0.0:
		if base == Vector2.INF or absf(wrapf(base.x - m().yaw, -PI, PI)) > 0.4:
			base = Vector2(m().yaw, -0.06)
		gaze_in = rng.randf_range(3.5, 6.0)
		look = base + Vector2(rng.randf_range(-0.16, 0.16), rng.randf_range(-0.06, 0.05))

func _turn(dyaw: float, dpitch: float) -> void:
	var ev := InputEventMouseMotion.new()
	var d := Vector2(-dyaw, -dpitch) / (0.0022 * ui().sens)
	ev.relative = d
	ev.screen_relative = d
	ev.position = get_viewport().get_final_transform() * Vector2(160, 120)
	Input.parse_input_event(ev)

func hold(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)

# 화면에 보이는 글 가운데 이 글이 든 것
func find(s: String) -> Array:
	for l in visible_labels():
		if String(l[1]).strip_edges() == s and ui().over_button((l[0] as Rect2).get_center()):
			return l
	for l in visible_labels():
		var t := String(l[1])
		if (t.begins_with(s) or (t.length() > 2 and s.begins_with(t))) and ui().over_button((l[0] as Rect2).get_center()):
			return l
	return []

func tap(s: String) -> bool:
	await get_tree().process_frame
	var l := find(s)
	if l.is_empty():
		return false
	await click((l[0] as Rect2).get_center())
	return true

func _find_spot(k: String) -> int:
	var hs: Array = m().spots()
	for i in hs.size():
		if hs[i][2] == k:
			return i
	return -1

func spot(k: String) -> bool:
	var lim := secs(3)
	while now_ms() < lim and (m().moving or ui().rise > 0.0):
		await frames(1)
	var idx := _find_spot(k)
	for i in 2:
		if idx >= 0 or m().view == "W":
			break
		await button(MOUSE_BUTTON_RIGHT)
		await _still()
		idx = _find_spot(k)
	if idx < 0 or ui().blocking():
		return false
	var h: Array = m().spots()[idx]
	if m().view == "W":
		if not await walk_to(h):
			return false
		idx = _find_spot(k)
		if idx < 0 or not await aim(h, idx):
			return false
	else:
		await move(m().cam.unproject_position(m()._hs_pos(h)).clamp(Vector2(1, 1), Vector2(318, 238)))
		await frames(3)
	await button(MOUSE_BUTTON_LEFT)
	await _still()
	return true

func _still() -> void:
	var lim := secs(3)
	await frames(1)
	while now_ms() < lim and m().moving:
		await frames(1)

# ---------- 걷기 ----------
# 바닥을 10cm 칸으로 나눠 길을 찾는다. 걷는 것 자체는 게임의 충돌을 그대로 거친다
var _g: AStarGrid2D

var _g_at := ""

func _grid() -> AStarGrid2D:
	var now := "%s%s" % [m().place, m().door_a > 0.9]
	if _g and _g_at == now:
		return _g
	_g_at = now
	var g := AStarGrid2D.new()
	_g = g
	var gr := m().ground() as Rect2
	if m().door_a > 0.9:
		gr = gr.merge(Rect2(2.0, 6.3, 0.6, 1.0))
	g.region = Rect2i((gr.position * 10.0).floor(), (gr.size * 10.0).ceil() + Vector2.ONE)
	g.cell_size = Vector2(0.1, 0.1)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for x in range(g.region.position.x, g.region.end.x):
		for y in range(g.region.position.y, g.region.end.y):
			var c := Vector2(x, y) * 0.1
			g.set_point_solid(Vector2i(x, y), m().push_out(c).distance_to(c) > 0.012)
	return g

func walk_to(h: Array) -> bool:
	if m().place == "bus":
		return true
	var goal: Vector3 = h[0]
	var here := func() -> Vector2: return Vector2(m().pp.x, m().pp.z)
	var ready := func(p: Vector2) -> bool:
		if h[2] == "":
			return p.distance_to(Vector2(goal.x, goal.z)) < 0.15   # walk: 그 자리까지
		var eye := Vector3(p.x, m().pp.y, p.y)
		return eye.distance_to(goal) < m().REACH - 0.35 and Vector2(goal.x, goal.z).distance_to(p) > 0.45 and m().clear_sight(eye, goal)
	if ready.call(here.call()):
		return true
	var g := _grid()
	var from := Vector2i((here.call() * 10.0).round())
	if g.is_point_solid(from):
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			if g.is_in_boundsv(from + d) and not g.is_point_solid(from + d):
				from += d
				break
	var cells: Array = []
	for x in range(g.region.position.x, g.region.end.x):
		for y in range(g.region.position.y, g.region.end.y):
			var c := Vector2i(x, y)
			if not g.is_point_solid(c) and ready.call(Vector2(c) * 0.1):
				cells.append(c)
	cells.sort_custom(func(u, v): return (u - from).length_squared() < (v - from).length_squared())
	var way: Array = []
	for c in cells:
		way = g.get_id_path(from, c)
		if way.size():
			break
	if way.is_empty():
		await fail("'%s'까지 걸어갈 길이 없다" % h[3])
		return false
	var lim := secs(40)
	Engine.time_scale = minf(fast, 2.0)
	hold(KEY_W, true)
	# 앞쪽 0.3m 길목을 보며 걷는다 (느린 컴퓨터에서는 한 장에 10cm 넘게 가서, 칸마다 밟으려 하면 지나친다)
	var at := 0
	while now_ms() < lim and not (at >= way.size() - 2 and ready.call(here.call())):
		var me: Vector2 = here.call()
		for k in range(at, mini(at + 6, way.size())):
			if (Vector2(way[k]) * 0.1).distance_to(me) < (0.32 if show else 0.2):
				at = k
		var d: Vector2 = Vector2(way[mini(at + 3, way.size() - 1)]) * 0.1 - me
		if d.length() < 0.03:
			break
		if show:   # 몸을 먼저 돌리고 걷는다
			hold(KEY_W, absf(wrapf(atan2(-d.x, -d.y) - m().yaw, -PI, PI)) < 0.55)
		turn_by(wrapf(atan2(-d.x, -d.y) - m().yaw, -PI, PI), clampf(-0.1 - m().pitch, -0.3, 0.3))
		await get_tree().process_frame
	hold(KEY_W, false)
	await frames(8)
	Engine.time_scale = fast
	n_walk += way.size() * 0.1
	if now_ms() >= lim:
		await fail("'%s'로 걸어가다 막혔다 (%.2f, %.2f)" % [h[3], m().pp.x, m().pp.z])
		return false
	return true

func aim(h: Array, idx: int) -> bool:
	var lim := secs(4)
	var on := 0
	while now_ms() < lim:
		var d: Vector3 = m()._hs_pos(h) - m().pp
		var far := PI if show else 0.5
		turn_by(clampf(wrapf(atan2(-d.x, -d.z) - m().yaw, -PI, PI), -far, far), clampf(atan2(d.y, Vector2(d.x, d.z).length()) - m().pitch, -far, far))
		await frames(1)
		on = on + 1 if m().hover == idx and m().label.visible else 0
		if on > (14 if show else 4):
			return true
	var o: int = m().hover
	await fail("'%s'를 바라봐도 집히지 않는다 (대신 '%s', 자리 %.2f, %.2f)" % [h[3], m().spots()[o][3] if o >= 0 else "없음", m().pp.x, m().pp.z])
	return false

# ---------- 놀기 ----------
func _menus() -> void:
	await pause(1.0)
	await shot("title")
	if Save.list().size() > 0:
		if not await tap("장 고르기"):
			await fail("장 고르기가 없다")
		await pause(0.5)
		check_layout()
		await shot("chapters")
		await tap("뒤로")
		await pause(0.5)
	await tap("처음부터" if Save.list().has("auto") else "시작")
	await pause(0.5)
	check_layout()
	await shot("before")
	await tap("시작하기")
	await pause(9.0)
	await key(KEY_ESCAPE)
	await pause(0.8)
	check_layout()
	await shot("pause")
	if not await tap("계속하기"):
		await fail("멈춤 화면이 안 뜬다")
	await pause(0.5)
	if ui().pause:
		await fail("계속하기가 안 된다")
	_finish()

func _run() -> void:
	await frames(6)
	if path == "메뉴":
		await _menus()
		return
	if ui().title:
		await tap("시작")
		await frames(3)
		if ui().title:
			await tap("시작")
	var last := clock
	var began := false
	var beat_seen := ""
	while not ended:
		await frames(1)
		if ui().title:
			if clock - last < 1.0:
				continue
			if path == "이어하기" and Save.list().has("auto"):
				if not await tap("이어 하기"):
					await fail("이어 하기가 없다")
				print("[play] 나갔다가 이어 한다")
				await frames(4)
				last = clock
				continue
			if not began:
				await fail("시작하지 않는다")
			print("[play] 처음 화면으로 돌아왔다")
			await shot("end")
			_finish()
			return
		last = clock
		began = true
		if Engine.get_process_frames() % 40 == 0:
			await get_tree().process_frame
			check_layout()
		if path == "이어하기" and m().tale.beat != beat_seen and m().tale.beat != "" and Save.list().has("auto"):
			await pause(3.0)
			if not ui().title and ui().black < 0.5 and not ui().held and ui().hero.is_empty():
				beat_seen = m().tale.beat
				for i in 4:
					if ui().pause:
						break
					await key(KEY_ESCAPE)
					await pause(0.8)
				if not await tap("처음 화면으로"):
					await fail("멈춤 화면이 안 뜬다")
				await frames(5)
				continue
		if clock > 4200.0:
			await fail("끝나지 않는다")
			_finish()
			return
		await _step()

func _reading(c: Dictionary) -> bool:
	return ui()._on(c)

var stuck_task := ""
var stuck_t := 0.0

func _step() -> void:
	var u := ui()
	if u.black > 0.5 or u.pause or not u.hero.is_empty() or m().led or m().moving:
		return
	# 한 가지 일을 너무 오래 못 하고 있으면 막힌 것이다
	var tk: String = str(u.task.get("t", ""))
	if tk != stuck_task:
		stuck_task = tk
		stuck_t = clock
	elif tk != "" and clock - stuck_t > 240.0:
		await fail("'%s'에서 막혔다" % tk)
		stuck_t = clock
	if show and (_reading(u.say_c) or _reading(u.line_c)) and not (u.up != "" and not S().call.get(u.up, {}).is_empty()):
		if u.up == "" and m().view == "W" and m().place != "bus":
			_gaze()
		return
	# 고를 말
	if u.up != "" and u.rise > 0.95:
		if not S().opts.is_empty() and S().opts["ph"] == u.up and u.nav[u.up]["view"] == S().opts["app"] + ":":
			var list: Array = S().opts["list"]
			await pause(2.2 if show else 0.8)
			if not S().opts.is_empty():
				await tap(list[rng.randi_range(0, list.size() - 1)])
			return
		var c: Dictionary = S().call.get(u.up, {})
		if not c.is_empty():
			if c["st"] == "ring":
				await pause(1.0)
				await tap("받기")
			elif (c["opts"] as Array).size():
				await pause(0.8)
				if (c["opts"] as Array).size():
					await tap(c["opts"][0])
			elif tk == "전화 끊기":
				await pause(2.0)
				await tap("끊기")
			return
	var goal: Array = u.task.get("goal", [])
	var ch = m().tale.ch
	if path == "누움" and ch and ch.get("nap_ok") and S().flags.has("sleepy") and u.up == "" and not ch.lying:
		await spot("!bed")
		return
	for g in goal:
		if not g in ["unni", "choa"]:
			continue
		if u.up == g:
			if u.nav[g]["view"] == "calls" and u.task["app"] == "calls":
				await pause(0.8)
				await tap(u.task["id"])
			elif not u.lock_card.is_empty() and u.nav[g]["view"] == "lock":
				await pause(0.8)
				await tap("새 문자 1통")
			elif u.nav[g]["id"] != u.task.get("id", ""):
				await button(MOUSE_BUTTON_RIGHT)
			return
		if m().view != "W":
			await button(MOUSE_BUTTON_RIGHT)
			await _still()
		await pause(0.6)
		await key(KEY_TAB if g == "unni" or not u.have_unni else KEY_Q)
		await pause(0.4)
		return
	if u.up != "":
		if tk == "언니가 어디 갔는지 찾아보기":
			for id in ["mj", "dg", "mom", "self"]:
				if S().flags.has("read_unni_chats_" + id):
					continue
				if u.nav["unni"]["view"] == "home":
					await tap("메신저")
				elif u.nav["unni"]["view"] == "chats:":
					await pause(2.0)
					await button(MOUSE_BUTTON_RIGHT)
				else:
					await tap(S().room("unni", "chats", id)["name"])
				await frames(4)
				return
			return
		idle += get_process_delta_time()
		if not u.held and idle > 1.5:
			idle = 0.0
			await button(MOUSE_BUTTON_RIGHT)
		return
	if m().cam_feed:
		idle += get_process_delta_time()
		if idle > (6.0 if show else 9.0):
			idle = 0.0
			await button(MOUSE_BUTTON_RIGHT)
		return
	if m().view == "HL":
		for c in "0917":
			await pause(0.35)
			await key(KEY_0 + int(c), c.unicode_at(0))
		await pause(1.5)
		return
	if path == "딴짓" and m().tale.free and rng.randf() < 0.02:
		await _poke()
		return
	if goal.size():
		for g in goal:
			if g in ["C3", "HL"] and m().view == g:
				return
			if ch and (ch.did as Dictionary).has(String(g).trim_prefix("!")) and goal.size() > 1:
				continue
			await pause(1.0 if show else 0.5)
			if not await spot(g):
				await frames(10)
			return
	elif m().view != "W":
		await button(MOUSE_BUTTON_RIGHT)
		await _still()
	elif show and ch and ch.get("closet_ajar") and (ch.did as Dictionary).has("saw_closet"):
		await pause(1.2)
		await spot("!closet")
	elif show:
		_gaze()
	elif m().place == "bus":
		turn_by(rng.randf_range(-0.12, 0.10), 0.0)
	else:
		turn_by(sin(clock * 0.7) * 0.03, 0.0)   # 할 일이 없으면 고개를 돌린다

# 딴짓: 아무 물건이나 누르거나 폰을 뒤적인다
func _poke() -> void:
	if rng.randf() < 0.3 and not ui().no_phone:
		await key(KEY_TAB)
		await pause(1.0)
		for i in 6:
			await get_tree().process_frame
			if ui().up != "" and ui().hits.size():
				await click((ui().hits[rng.randi_range(0, ui().hits.size() - 1)][0] as Rect2).get_center())
			await pause(0.6)
		for i in 4:
			if ui().up != "" and not ui().held:
				await button(MOUSE_BUTTON_RIGHT)
		return
	var hs: Array = m().spots().filter(func(h): return not h[2] in ["HL", "!bell", "!closet", "!phone"])
	if hs.is_empty():
		return
	var h: Array = hs[rng.randi_range(0, hs.size() - 1)]
	print("[play] %4d초 딴짓: %s" % [int(clock), h[3]])
	await spot(h[2])
	await pause(2.0)
	if m().view != "W":
		await button(MOUSE_BUTTON_RIGHT)
		await _still()
