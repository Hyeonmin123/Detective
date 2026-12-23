# 클릭 점검: 사람처럼 마우스와 키보드만으로 놀아 보는 자동 플레이어 (개발용).
#   godot -- --play=play/자매.txt --playout=/어딘가
# 이야기나 화면의 함수를 직접 부르지 않는다. 화면에 보이는 글자를 찾아 그 자리를 누르고, 방에서는
# 클릭 자리로 마우스를 옮겨 이름이 뜨는지 보고 누른다. 상태는 읽기만 한다(맞게 됐는지 확인할 때).
#
# 대본 한 줄에 하나. '#'으로 시작하면 설명.
#   tap 글자        글자가 보이는 자리를 누른다 (안 보이면 휠을 굴려 찾는다). tap? 는 없어도 넘어간다
#   see 글자        글자가 보이는지만 확인한다 (nosee: 안 보여야 한다)
#   spot 이름       그 자리까지 W 키와 마우스로 걸어가 바라보고 누른다 (멈춘 화면에서는 커서를 옮겨 누른다)
#   hud 초아 폰      휴대폰이나 수첩을 든다. 걷는 중에는 키(Tab, Q, N), 멈춘 화면에서는 그림을 누른다
#   back            오른쪽 클릭        turn  화면 아래 '돌아가기'를 누른다
#   type 글자       키보드로 친다      enter / esc
#   say             문 앞 대화를 고를 것이 나올 때까지 눌러 넘긴다
#   until 05:30     T 키로 빨리 돌려 그 시각까지      pass 3  게임 시간 3분
#   ring            초아 폰에 전화가 올 때까지 (게임 시간 30분까지)
#   await 글자      글자가 보일 때까지 기다린다 (게임 시간 40분까지)
#   ending          엔딩을 끝 쪽(처음부터 다시)까지 눌러 넘긴다
#   look 1.2        고개를 돌린다 (라디안)     expect 글자  글자가 보일 때까지 기다린다 (현실 시간 60초까지)
#   black           까만 화면의 글과 첫 메시지 장면을 끝까지 눌러 넘긴다
#   walk 2.4 6.2    그 자리(x z)까지 걸어간다
#   have clue|got|flag|noflag|view 이름    상태 확인
#   shot 이름       화면을 찍는다
extends Node

var out_dir := ""
var path := ""
var fails: Array = []
var warns := {}
var n_tap := 0
var n_wheel := 0
var n_walk := 0.0
var line_no := 0
var t0 := 0

func _ready() -> void:
	t0 = Time.get_ticks_msec()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run()

var RL_LOW := "--rl=240" in OS.get_cmdline_user_args()   # 빨리 돌리는 점검: 흐리게 하기는 찍을 때만
var _keep3d := false
var _skip3d := false

# 방이 가려져 있거나 시간을 돌리는 동안은 방을 그리지 않아 빨리 돈다 (찍을 때만 켠다)
func _process(_d: float) -> void:
	if m() and ui():
		ui().rec_on = true   # '처음부터 다시' 뒤에도
		ui().no_blur = RL_LOW and not _keep3d
		get_viewport().disable_3d = not _keep3d and (_skip3d or ui().blocking())

func secs(t: float) -> int:
	return Time.get_ticks_msec() + int(t * 1000)

func m() -> Node:
	return get_tree().current_scene

func ui() -> PhoneUI:
	return m().ui

func S() -> Story:
	return m().story

func frames(n := 1) -> void:
	for i in n:
		await get_tree().process_frame
	while m() == null or ui() == null:   # 장면을 새로 여는 중
		await get_tree().process_frame

func say(s: String) -> void:
	print("[play] %d초 %s %s" % [(Time.get_ticks_msec() - t0) / 1000, S().now(), s])

func fail(s: String) -> void:
	fails.append("%d줄 %s · %s" % [line_no, S().now(), s])
	print("[play] !! 실패 %s" % fails[-1])
	await shot("fail_%d" % line_no)
	print("[play]    보이는 글: ", ", ".join(visible_labels().map(func(l): return l[1])).substr(0, 700))
	if fails.size() >= 6:
		print("[play] 실패가 많아 멈춘다")
		get_tree().quit(1)
		await get_tree().create_timer(60).timeout

func shot(name: String) -> void:
	if out_dir == "":
		return
	_keep3d = true
	await frames(3)
	await RenderingServer.frame_post_draw
	_keep3d = false
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))

# ---------- 보기 ----------
# 그린 순서대로 적힌 글자와 상자. 뒤에 그린 상자가 가운데를 덮은 글자는 안 보인다.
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
			out.append([r, rec[i][1], rec[i].size() > 2])   # 셋째: 줄이 바뀐 글의 통째 이름
	return out

# 눌리는 글인가. 마침표처럼 좁은 글은 옆 글의 누르는 자리에 걸치기도 해서, 제 자리가 있어야 한다
func _can(r: Rect2) -> bool:
	var c := r.get_center()
	if r.size.x >= 3.6:
		return ui().over_button(c)
	return ui().hits.any(func(h): return (h[0] as Rect2).has_point(c) and absf((h[0] as Rect2).get_center().x - c.x) < 0.9)

# 꼭 같은 글자 → 그 글자로 시작 → 그 글자가 든 것. 같은 급이면 눌리는 것, 그다음 맨 나중에 그린 것
func find(s: String, exact := false) -> Array:
	var best: Array = []
	var score := -1
	for l in visible_labels():
		var t: String = l[1]
		var sc := -1
		if t.strip_edges() == s:
			sc = 6
		elif not exact and t.begins_with(s):
			sc = 4
		elif not exact and t.contains(s):
			sc = 2
		if sc < 0:
			continue
		if _can(l[0]):
			sc += 1
		if sc >= score:
			score = sc
			best = l
	return best

# 글이 겹치거나 화면 밖으로 나가는지 살핀다
func check_layout() -> void:
	var u := ui()
	if (u.rise > 0.0 and u.rise < 1.0) or u.cards.size() or not u.cine.is_empty():
		return
	var ls := visible_labels()
	for q in u.mark_at:
		for l in ls:
			if String(l[1]).strip_edges() != "1" and q.grow(-0.5).intersects(l[0]):
				warn("노란 표시와 겹친 글: '%s'" % l[1])
	for i in ls.size():
		var a: Rect2 = ls[i][0]
		var s: String = ls[i][1]
		if s.strip_edges() == "" or ls[i][2]:
			continue
		if a.position.x < 0 or a.end.x > 320.5:
			warn("화면 밖으로 나간 글: '%s' x=%d~%d" % [s, a.position.x, a.end.x])
		elif a.position.y < -1 and u.up == "" and not u.book:
			warn("위로 잘린 글: '%s'" % s)
		elif u.book and a.end.x > 317:
			warn("수첩 밖으로 나간 글: '%s'" % s)
		elif u.rise == 1.0 and u.up != "" and not u.book and not u.talking() and S().ending.is_empty() and a.position.x < PhoneUI.GLASS.end.x and a.end.x > PhoneUI.GLASS.end.x + 0.5:
			warn("휴대폰 밖으로 나간 글: '%s' ~%d" % [s, a.end.x])
		for j in range(i + 1, ls.size()):
			if ls[j][2] or ls[j][1] == s or String(ls[j][1]).strip_edges() == "":
				continue
			var x := a.grow(-0.9).intersection((ls[j][0] as Rect2).grow(-0.9))
			if x.size.x > 0.9 and x.size.y > 0.9:
				warn("겹친 글: '%s' × '%s'" % [s, ls[j][1]])

func warn(s: String) -> void:
	# 시각만 다른 같은 겹침은 한 번만
	var k := RegEx.create_from_string("[0-9]+").sub(s, "0", true)
	if warns.has(k):
		return
	warns[k] = s
	print("[play] ?? %d줄 %s · %s" % [line_no, S().now(), s])
	await shot("warn_%d" % warns.size())

# ---------- 손 ----------
func move(p: Vector2) -> void:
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
	await RenderingServer.frame_post_draw
	check_layout()

func wheel(d: int) -> void:
	n_wheel += 1
	await button(MOUSE_BUTTON_WHEEL_DOWN if d > 0 else MOUSE_BUTTON_WHEEL_UP)
	await RenderingServer.frame_post_draw

func key(code: int, uni := 0) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.unicode = uni if down else 0
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(1)
	await frames(1)

func _wheel_at() -> Vector2:
	if ui()._regions.has("cmp"):
		return (ui()._regions["cmp"] as Rect2).get_center()
	if ui()._regions.has("content") and not ui().book:
		return (ui()._regions["content"] as Rect2).get_center()
	return Vector2(160, 130)

func _sig() -> String:
	return str(visible_labels().map(func(l): return [l[0].position, l[1]]))

func seek(s: String, exact := false, need_hit := true) -> Array:
	await RenderingServer.frame_post_draw
	var l := find(s, exact)
	if l.size() and (not need_hit or _can(l[0]) or not ui()._regions.size()):
		return l
	if ui()._regions.is_empty():
		var lim := secs(0.8)   # 깜빡이는 글자는 켜질 때까지
		while l.is_empty() and Time.get_ticks_msec() < lim:
			await RenderingServer.frame_post_draw
			l = find(s, exact)
		return l
	# 휠: 한쪽 끝까지, 그다음 반대쪽 끝까지
	await move(_wheel_at())
	for d in [1, -1]:
		for i in 90:
			var before := _sig()
			await wheel(d)
			var l2 := find(s, exact)
			if l2.size() and (not need_hit or _can(l2[0])):
				return l2
			if _sig() == before:
				break
	return find(s, exact)

func tap(s: String, opt := false) -> bool:
	var exact := s.begins_with("=")
	if exact:
		s = s.substr(1)
	var l := await seek(s, exact)
	if l.is_empty():
		if not opt:
			await fail("'%s'가 화면에 없다" % s)
		return false
	var p: Vector2 = (l[0] as Rect2).get_center()
	if not ui().over_button(p):
		await fail("'%s'는 보이지만 눌리지 않는다" % s)
		return false
	n_tap += 1
	say("누름 '%s'" % l[1])
	await click(p)
	return true

func spot(name: String) -> void:
	# 휴대폰을 막 내린 뒤나 걷는 중이면 멈출 때까지 기다린다
	var lim := secs(3)
	while Time.get_ticks_msec() < lim and (m().moving or ui().rise > 0.0):
		await frames(1)
	if ui().blocking():
		await fail("'%s': 방이 가려져 있다" % name)
		return
	var idx := _find_spot(name)
	for i in 3:
		if idx >= 0 or m().view == "W":
			break
		await button(MOUSE_BUTTON_RIGHT)   # 지금 보는 화면에 없으면 뒤로 나가서 걸어간다
		await _still()
		idx = _find_spot(name)
	if idx < 0:
		await fail("'%s' 자리가 없다" % name)
		return
	var h: Array = m().spots()[idx]
	if m().view == "W":
		if not await walk_to(h) or not await aim(h, idx):
			return
	else:
		await move(m().cam.unproject_position(m()._hs_pos(h)).clamp(Vector2(1, 1), Vector2(318, 238)))
		await frames(3)
		if m().hover != idx:
			await fail("%s의 '%s' 위에 마우스를 올려도 이름이 뜨지 않는다" % [m().view, name])
			return
		if ui().over_button(get_viewport().get_mouse_position()):
			await fail("%s의 '%s' 자리를 화면 버튼이 가린다" % [m().view, name])
			return
	n_tap += 1
	say("방 '%s'" % name)
	await button(MOUSE_BUTTON_LEFT)
	await _still()

func _find_spot(name: String) -> int:
	var hs: Array = m().spots()
	for i in hs.size():
		if m()._hs_label(hs[i]) == name or hs[i][3] == name:
			return i
	return -1

# ---------- 걷기 ----------
# 마우스를 이만큼 움직인 것처럼 (걷는 동안의 시선)
func turn_by(dyaw: float, dpitch: float) -> void:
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
		var eye := Vector3(p.x, m().EYE if m().place == "room" else m().pp.y, p.y)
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
	var lim := secs(25)
	hold(KEY_W, true)
	# 앞쪽 0.3m 길목을 보며 걷는다 (느린 컴퓨터에서는 한 장에 10cm 넘게 가서, 칸마다 밟으려 하면 지나친다)
	var at := 0
	while at < way.size() - 1 and Time.get_ticks_msec() < lim:
		var me: Vector2 = here.call()
		for k in range(at, mini(at + 6, way.size())):
			if (Vector2(way[k]) * 0.1).distance_to(me) < 0.2:
				at = k
		var d: Vector2 = Vector2(way[mini(at + 3, way.size() - 1)]) * 0.1 - me
		if at >= way.size() - 2 or d.length() < 0.05:
			break
		turn_by(wrapf(atan2(-d.x, -d.y) - m().yaw, -PI, PI), clampf(-0.1 - m().pitch, -0.3, 0.3))
		await get_tree().process_frame
	hold(KEY_W, false)
	await frames(8)
	n_walk += way.size() * 0.1
	if Time.get_ticks_msec() >= lim:
		await fail("'%s'로 걸어가다 막혔다 (%.2f, %.2f)" % [h[3], m().pp.x, m().pp.z])
		return false
	return true

func aim(h: Array, idx: int) -> bool:
	var lim := secs(4)
	var on := 0
	while Time.get_ticks_msec() < lim:
		var d: Vector3 = m()._hs_pos(h) - m().pp
		turn_by(clampf(wrapf(atan2(-d.x, -d.z) - m().yaw, -PI, PI), -0.5, 0.5), clampf(atan2(d.y, Vector2(d.x, d.z).length()) - m().pitch, -0.5, 0.5))
		await frames(1)
		on = on + 1 if m().hover == idx and m().label.visible else 0
		if on > 4:
			return true
	var o: int = m().hover
	await fail("'%s'를 바라봐도 집히지 않는다 (대신 '%s', 자리 %.2f, %.2f)" % [h[3], m().spots()[o][3] if o >= 0 else "없음", m().pp.x, m().pp.z])
	return false

func _still() -> void:
	var lim := secs(3)
	await frames(1)
	while Time.get_ticks_msec() < lim and m().moving:
		await frames(1)
	await RenderingServer.frame_post_draw
	check_layout()

func speed(v: float) -> void:
	if v == 30.0 and String(S().guide.get("id", "")) in ["wait", "dawn"]:
		v = 6.0   # 할 일이 없을 때 T는 제 빠르기와 가장 빠른 것만 오간다
	for i in 3:
		if m().time_scale == v:
			return
		await key(KEY_T)

func until(target: float) -> void:
	await speed(120.0)
	_skip3d = true
	Engine.time_scale = 4.0
	var last := -1.0
	var stuck := 0
	while S().t < target and S().ending.is_empty():
		if target - S().t < 90.0:
			await speed(30.0)
		elif m().time_scale == 6.0:
			await speed(120.0)   # 누가 문 앞에 오면 시간이 제 빠르기로 돌아온다
		await frames(1)
		stuck = stuck + 1 if S().t == last and S().voice.is_empty() else 0   # 전화가 오면 시계가 멈춘다
		last = S().t
		if stuck > 2000:
			await fail("시간이 흐르지 않는다")
			break
		if Engine.get_process_frames() % 60 == 0:
			await RenderingServer.frame_post_draw
			check_layout()
	_skip3d = false
	Engine.time_scale = 1.0
	await speed(6.0)

func _run() -> void:
	await frames(5)
	ui().rec_on = true
	await frames(3)
	var lines := FileAccess.get_file_as_string(path).split("\n")
	for i in lines.size():
		line_no = i + 1
		var ln := lines[i].strip_edges()
		if ln == "" or ln.begins_with("#"):
			continue
		var sp := ln.split(" ", true, 1)
		var a: String = sp[1].strip_edges() if sp.size() > 1 else ""
		await step(sp[0], a)
	print("[play] ===== 끝 %s · %s · 누름 %d · 휠 %d · 걸음 %.0fm · 실패 %d · 살필 것 %d · %d초" % [path.get_file(), S().now(), n_tap, n_wheel, n_walk, fails.size(), warns.size(), (Time.get_ticks_msec() - t0) / 1000])
	for f in fails:
		print("[play] 실패 ", f)
	for k in warns:
		print("[play] 살필 것 ", warns[k])
	get_tree().quit(1 if fails.size() else 0)

func step(c: String, a: String) -> void:
	match c:
		"tap": await tap(a)
		"tap?": await tap(a, true)
		"see":
			if (await seek(a, false, false)).is_empty():
				await fail("'%s'가 보이지 않는다" % a)
		"nosee":
			await RenderingServer.frame_post_draw
			if not find(a).is_empty():
				await fail("'%s'가 아직 보인다" % a)
		"spot": await spot(a)
		"hud":
			var lim := secs(3)
			while Time.get_ticks_msec() < lim and (m().moving or ui().rise > 0.0):
				await frames(1)
			var items := ["언니 폰", "초아 폰", "수첩"] if ui().have_unni else ["초아 폰", "수첩"]
			if S().pro != "":
				items = ["초아 폰"]
			if ui().blocking() or not a in items:
				await fail("'%s' 그림이 없다" % a)
				return
			n_tap += 1
			say("그림 '%s'" % a)
			if m().view == "W":
				await key(KEY_N if a == "수첩" else (KEY_TAB if a == "언니 폰" or not ui().have_unni else KEY_Q))
				lim = secs(3)
				while Time.get_ticks_msec() < lim and ui().up != "" and ui().rise < 1.0:
					await frames(1)
				if not ui().blocking():
					await fail("'%s'가 열리지 않는다" % a)
				return
			var spot := Vector2.ZERO
			for it in ui().hud_items():
				if it[0] == a:
					spot = (it[2] as Rect2).get_center()
			await move(spot)
			await frames(3)
			if not m().label.visible or m().label.text != a:
				await fail("'%s' 그림 위에 이름이 뜨지 않는다" % a)
			await click(spot)
			lim = secs(3)
			while Time.get_ticks_msec() < lim and ui().up != "" and ui().rise < 1.0:
				await frames(1)
		"turn":
			await move(Vector2(160, 234))
			await button(MOUSE_BUTTON_LEFT)
			await _still()
		"back":
			await button(MOUSE_BUTTON_RIGHT)
			await _still()
		"type":
			for ch in a:
				await key(ch.to_upper().unicode_at(0), ch.unicode_at(0))
		"enter": await key(KEY_ENTER)
		"esc": await key(KEY_ESCAPE)
		"key": await key(OS.find_keycode_from_string(a))
		"say":
			for i in 80:
				var cur: Dictionary = S().talk.get("cur", {})
				if not (cur.has("say") or cur.has("me") or cur.has("think")):
					break
				await click(Vector2(160, 120))
		"until": await until(Story.sec(a))
		"pass": await until(S().t + float(a) * 60.0)
		"ring":
			var lim5 := S().t + 1800.0
			while S().voice.is_empty() and S().t < lim5:
				if m().time_scale == 6.0:
					await speed(120.0)   # 전화가 오면 제 빠르기로 돌아온다 (main.gd)
				await frames(1)
			await speed(6.0)
			if S().voice.is_empty():
				await fail("기다려도 전화가 오지 않는다")
		"await":
			var lim2 := S().t + 2400.0
			await speed(120.0)
			while find(a).is_empty() and (S().t < lim2 or ui().title) and S().ending.is_empty():
				await RenderingServer.frame_post_draw
			await speed(6.0)
			if find(a).is_empty():
				await fail("기다려도 '%s'가 나오지 않는다" % a)
		"look":
			for i in 10:
				turn_by(float(a) / 10.0, 0.0)
				await frames(1)
		"walk":
			var q := a.split(" ")
			await walk_to([Vector3(float(q[0]), 0, float(q[1])), 0.1, "", a])
		"expect":
			var lim3 := secs(60)
			Engine.time_scale = 3.0
			while Time.get_ticks_msec() < lim3 and find(a).is_empty():
				await RenderingServer.frame_post_draw
			Engine.time_scale = 1.0
			if find(a).is_empty():
				await fail("기다려도 '%s'가 나오지 않는다" % a)
			check_layout()
		"black":
			var lim4 := secs(60)
			while Time.get_ticks_msec() < lim4 and (ui().cards.size() or not ui().cine.is_empty()):
				await click(Vector2(160, 120))
				await get_tree().create_timer(0.15).timeout
		"ending":
			if S().ending.is_empty():
				await fail("엔딩이 아니다")
				return
			if a != "" and String(S().ending["title"]) != a:
				await fail("엔딩이 '%s'이다 (기대 '%s')" % [S().ending["title"], a])
			for i in 80:
				await RenderingServer.frame_post_draw
				check_layout()
				if find("처음부터 다시").size():
					break
				var l := find("받기", true)
				await click(l[0].get_center() if l.size() else Vector2(160, 120))
			say("엔딩 '%s'" % S().ending["title"])
		"have":
			var kv := a.split(" ")
			var ok := false
			match kv[0]:
				"clue": ok = S().clues.has(kv[1])
				"got": ok = S().got.has(kv[1])
				"flag": ok = S().flags.has(kv[1])
				"noflag": ok = not S().flags.has(kv[1])
				"view": ok = m().view == kv[1]
			if not ok:
				await fail("확인: %s" % a)
		"shot": await shot(a)
		_: await fail("모르는 명령 " + c)
