# 「1」 화면 위의 모든 것: 손에 드는 두 휴대폰, 자막, 할 일, 안 읽은 '1', 처음 화면과 멈춤 화면.
# 무엇을 언제 보여 줄지는 장마다의 코드(chapter.gd)가 정하고, 여기서는 그리고 누르게 한다.
#
# 생김새: 휴대폰은 실물처럼 그리고 안쪽은 제 좌표로 그려 PH_K만큼 줄여 얹는다. 방 위의 글은 상자 없이 자막처럼.
class_name PhoneUI
extends Ink

signal started(slot: String)    # "" 처음부터 · auto 이어 하기 · ch6 그 장부터
signal put_down
signal entered(ph: String, app: String, id: String)   # 대화방을 열었다

var S: Story

# ---------- 자리 ----------
const PHONE := Rect2(29.5, 5.5, 126.5, 229)   # 몸체 (화면 좌표)
const GLASS := Rect2(33.8, 9.5, 117.9, 221)   # 유리
const PH_K := 0.62
const SX := 11.0         # 안쪽 왼쪽
const SW := 190.0        # 안쪽 너비 (본문 한 줄 13자 안팎)
const ST := 10.0         # 안쪽 위
const SB := 366.0        # 안쪽 아래
const BAR := 21.0        # 상태 표시줄
const HEAD := 23.0       # 머리줄
const FOOT := 27.0       # 입력칸
const ROW := 34.0
const SIDE := 174.0      # 휴대폰 옆의 글
const SIDE_W := 134.0

const IC_BACK := ["back", 13, 13]
const IC_CHAT := ["chat", 18, 18]
const IC_SMS := ["sms", 18, 18]
const IC_CALL := ["call", 16, 16]
const IC_DEL := ["del", 8, 8]

# ---------- 상태 ----------
var up := ""                  # 손에 든 휴대폰: "" | unni | choa
var rise := 0.0               # 올리는 동작 0..1
var last_up := "choa"
var have_unni := false
var nav := {"unni": {"view": "home", "id": "", "scroll": 0.0, "max": 0.0}, "choa": {"view": "home", "id": "", "scroll": 0.0, "max": 0.0}}
var no_phone := false         # 휴대폰을 꺼내지 않는 때
var held := false             # 휴대폰을 내릴 수 없는 때
var one := 0.0                # 오른쪽 위에 떠 있는 안 읽은 '1' (0..1)
var task := {}                # {t, sub, goal: [휴대폰이면 "unni"/"choa"], at}
var say_c := {}               # 초아의 말 {t, at, until}
var hear_c := {}              # 소리 {t, at, until}
var line_c := {}              # 다른 사람의 말 {who, t, at, until}
var banner := {}              # 알림 {ph, app, id, who, t, at, until}
var prompt := {}              # 조작 안내 {keys, t}
var black := 0.0              # 까만 화면
var lids := 0.0               # 감기는 눈 0..1
var big := {}                 # 까만 화면의 글 {t, k: digit|time|line, a}
var hero := {}                # 제목이 되는 '1' {x, y, k, a, sub}
var hush := 0.0               # 1이면 할 일과 표시를 걷는다
var marks: Array = []         # 볼 곳 표시 (main.gd)
var arrow := 0.0
var label := {}               # 가리킨 것의 이름 {visible, text, position, key}
var dot := false
var back_hint := false
var code_in: Variant = null   # 도어락에 누른 번호
var thumb := {}               # 언니 폰 위의 왼손 엄지 {x, y, down, k}
var lock_card := {}           # 잠금 화면에 뜬 알림 {who, t}

var title := false
var page := 0                 # 0 처음 화면, 1 시작하기 전에, 2 장 고르기
var pause := false
var slots := {}
var sens := 1.0
var captions := true          # 소리도 자막으로 보인다
var no_blur := false
var feed := false             # 문 앞 카메라를 보는 중
var feed_at := 0.0
var clock := 0.0
var _regions := {}
var busy: Array[Rect2] = []

func setup(story: Story, fr: Font, fm: Font, fb: Font) -> void:
	S = story
	FR = fr
	FM = fm
	FB = fb
	_sb.corner_detail = 6
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	S.notified.connect(_on_notify)
	S.watched = func(ph, app, id): return up == ph and rise > 0.4 and nav[ph]["view"] == app + ":" and nav[ph]["id"] == id

# 방에서 걸을 수 없는 때
func blocking() -> bool:
	return title or pause or up != "" or black > 0.5 or not hero.is_empty()

func blur() -> float:
	return 0.0 if no_blur else maxf(rise * 0.8, smoothstep(0.35, 0.8, lids))

func _process(delta: float) -> void:
	if not pause:
		clock += delta
		rise = move_toward(rise, 1.0 if up != "" else 0.0, delta / 0.2)
	queue_redraw()

# ---------- 전체 ----------
func _draw() -> void:
	hits.clear()
	rec.clear()
	busy.clear()
	_regions.clear()
	WS = maxf(1.0, get_viewport().get_final_transform().get_scale().x)
	for r in _pool:
		RenderingServer.canvas_item_clear(r)
	_used = 0
	O = Vector2.ZERO
	K = 1.0
	layer()
	if title:
		_draw_title()
		return
	if pause:
		_draw_pause()
		return
	var ph := up if up != "" else last_up
	if rise > 0.0:
		var e := 1.0 - pow(1.0 - rise, 3.0)
		fill(FULL, Color(0.01, 0.012, 0.02, 0.44 * rise))
		grad(Rect2(140, 0, 180, 240), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.42 * rise), true)
		_draw_phone(ph, (1.0 - e) * 240.0)
	if lids > 0.0:
		_draw_lids()
	if black > 0.0:
		fill(FULL, Color(0, 0, 0, black))
		if black > 0.5:
			hits.clear()
	if up != "" and black < 0.5:
		_draw_side()
	elif black < 0.98 and rise < 0.5:
		_shade()
		_draw_hud()
	_draw_captions()
	_draw_big()
	_draw_one()

# 눈꺼풀: 위아래에서 둥글게 덮는다
func _draw_lids() -> void:
	at()
	var half := (1.0 - lids) * 158.0
	var soft := 10.0 + 26.0 * (1.0 - lids)
	var n := 48
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for side in [-1.0, 1.0]:
		var o := pts.size()
		for i in n + 1:
			var u := 2.0 * i / n - 1.0
			var h := half - (14.0 + half * 0.35) * u * u
			var e: float = 124.0 + side * h * (1.0 if side < 0.0 else 0.86)     # 눈꺼풀의 끝
			var x := 320.0 * i / n
			for q in [[side * 400.0, 1.0], [0.0, 1.0], [-side * soft * 0.35, 0.7], [-side * soft * 0.7, 0.2], [-side * soft, 0.0]]:
				pts.append(Vector2(x, e + float(q[0])))
				cols.append(Color(0, 0, 0, q[1]))
		for i in n:
			for k in 4:
				var a := o + i * 5 + k
				idx.append_array([a, a + 1, a + 6, a, a + 6, a + 5])
	RenderingServer.canvas_item_add_triangle_array(G, idx, pts, cols)

func _draw_big() -> void:
	if big.is_empty():
		return
	var a: float = big["a"]
	match String(big["k"]):
		"digit":
			at(Vector2(160, 118), 2.0)
			txc(0, -13.4, big["t"], Color(0.93, 0.91, 0.86, a), 24)
		"time":
			at(Vector2(160, 118), 0.9)
			txc(0, -13.4, big["t"], Color(0.80, 0.80, 0.78, a), 24)
		_:
			var ls: Array = String(big["t"]).split("\n")
			for i in ls.size():
				at(Vector2(160, 114 + (i - (ls.size() - 1) / 2.0) * 17), 0.86)
				txc(0, 0, ls[i], Color(0.86, 0.86, 0.84, a))
	at()

# 안 읽은 '1'. 막차에서 받은 뒤로 이야기가 끝날 때까지 오른쪽 위에 떠 있다 [확정]
const ONE_AT := Vector2(307, 13)

func _draw_one() -> void:
	if not hero.is_empty():
		_one(hero["x"], hero["y"], hero["k"], Color(YELLOW, hero["a"]))
		if hero.get("sub", 0.0) > 0.0:
			at(Vector2(160, 166), 0.9)
			txc(0, 0, "언니가 나에게 메시지를 보냈다", Color(0.9, 0.9, 0.88, hero["sub"]))
			at()
		return
	if one <= 0.0 or black > 0.98:
		return
	var a := one * (1.0 - black)
	_one(ONE_AT.x, ONE_AT.y, 1.0, Color(YELLOW, a))
	at(Vector2(ONE_AT.x - 5.5, ONE_AT.y - 3.2), SM)
	tx(-tw("언니", 7), 0, "언니", Color(1, 1, 1, 0.62 * a), 7, 0.8)
	at()

# 큰 '1': 메신저의 안 읽은 표시. 글자 높이는 11k
func _one(cx: float, cy: float, k: float, c: Color) -> void:
	at(Vector2(cx, cy), 11.0 * k / 9.1)
	txc(0, -6.45, "1", c, 12)
	at()

# ---------- 자막 ----------
func _on(c: Dictionary) -> bool:
	return not c.is_empty() and clock < float(c["until"])

func _fade_of(c: Dictionary) -> float:
	return smoothstep(0.0, 0.22, clock - float(c["at"])) * (1.0 - smoothstep(float(c["until"]) - 0.35, float(c["until"]), clock))

# 자막 뒤의 어둠: 한 번에, 아래 끝까지. 휴대폰 그림과 안내보다 먼저 깐다
func _shade() -> void:
	var h := 0.0
	var dk := 0.0
	for c in [say_c, line_c, hear_c]:
		if _on(c):
			h += wrapt(c["t"], 300).size() * LH * 0.84 + 4.0
			dk = maxf(dk, _fade_of(c))
	dk *= 0.42 * (1.0 - black)
	if dk <= 0.0:
		return
	var top := (210.0 if prompt.is_empty() else 200.0) - h
	grad(Rect2(0, top - 20, 320, 32), Color(0, 0, 0, 0), Color(0, 0, 0, dk))
	dr(Rect2(0, top + 12, 320, 228 - top), Color(0, 0, 0, dk))

# 아래 가운데에 글자만. 휴대폰을 들고 있으면 휴대폰 옆에 쓴다
func _draw_captions() -> void:
	if up != "" or rise > 0.5:
		_side_captions()
		return
	var y := 210.0 if prompt.is_empty() or black > 0.5 else 200.0
	var rows: Array = []
	if _on(say_c):
		rows.append([say_c, wrapt(say_c["t"], 300), 0.84, PANEL_T, ""])
	if _on(line_c):
		rows.append([line_c, wrapt(line_c["t"], 300), 0.84, H("d9dde4"), line_c["who"]])
	if _on(hear_c):
		rows.append([hear_c, wrapt(hear_c["t"], 330), 0.74, H("c4c6c4"), ""])
	for q in rows:
		var ls: Array = q[1]
		var k: float = q[2]
		y -= ls.size() * LH * k
		var a := _fade_of(q[0])
		var c: Color = q[3]
		for i in ls.size():
			var w: float = ls[i][1]
			var pre: String = q[4] if i == 0 else ""
			var pw := tw(pre) + 8.0 if pre != "" else 0.0
			at(Vector2(160 - (w + pw) * k / 2, y + i * LH * k), k)
			if pre != "":
				tx(0, 0, pre, Color(H("8fb4d8"), a), 9, 1.2)
			tx(pw, 0, ls[i][0], Color(c, a), 9, 1.2)
		at()
		busy.append(Rect2(40, y, 240, ls.size() * LH * k))
		y -= 4.0

func _side_captions() -> void:
	var y := 206.0
	var rows: Array = []
	if _on(say_c):
		rows.append([say_c, 0.8, PANEL_T, ""])
	if _on(line_c):
		rows.append([line_c, 0.8, H("d9dde4"), line_c["who"]])
	if _on(hear_c):
		rows.append([hear_c, 0.7, H("c4c6c4"), ""])
	for q in rows:
		var k: float = q[1]
		var ls := wrapt(q[0]["t"], SIDE_W / k)
		var a := _fade_of(q[0]) * rise
		y -= ls.size() * LH * k
		at(Vector2(SIDE, y), k)
		draw_lines(ls, 0, 0, Color(q[2], a), 1.0)
		if q[3] != "":
			y -= 9.0
			at(Vector2(SIDE, y), SM)
			tx(0, 0, q[3], Color(H("8fb4d8"), a), 7, 0.8)
		at()
		y -= 6.0

# ---------- 방에 있을 때 ----------
func _draw_hud() -> void:
	var a := 1.0 - black
	if feed:
		_draw_feed()
		return
	grad(Rect2(0, 0, 320, 40), Color(0, 0, 0, 0.45 * a), Color(0, 0, 0, 0))
	if hush < 0.6 and lids < 0.3:
		_draw_task(Vector2(12, 9), 210.0)
	if code_in != null:
		for i in 4:
			var r := Rect2(133 + i * 14, 20, 11, 14)
			rr(r, 3, Color(PANEL, 0.85))
			var ch: String = code_in[i] if i < String(code_in).length() else "·"
			at(r.position + Vector2(5.5, 2), 0.8)
			txc(0, 0, ch, H("93cbff") if ch != "·" else H("63697a"), 11)
			at()
	if lids < 0.3:
		_draw_marks()
		_draw_prompt()
	if not no_phone and lids < 0.3:
		for it in hud_items():
			_hud_item(it[1], it[2])
	if _on(banner):
		_notice(300.0, 24.0)
	if back_hint:
		at(Vector2(160, 228), SM)
		txc(0, 0, "▼ 돌아가기", Color(1, 1, 1, 0.7), 7)
		at()

# 문 앞 카메라: 감시 화면은 셰이더(post.gdshader)가 만들고 여기서는 글자만 얹는다
func _draw_feed() -> void:
	var a := smoothstep(0.0, 0.3, clock - feed_at)
	at(Vector2(12, 10), 0.7)
	tx(0, 0, "402호 문 앞", Color(0.86, 0.94, 0.88, 0.85 * a), 9, 1.0)
	tx(0, 13, S.now(), Color(0.86, 0.94, 0.88, 0.6 * a), 9, 1.0)
	at(Vector2(160, 228), SM)
	txc(0, 0, "▼ 돌아가기", Color(1, 1, 1, 0.7 * a), 7)
	at()

# 할 일: 바뀌면 조금 크게, 그다음에는 한 줄로
func _draw_task(p: Vector2, w: float) -> void:
	if task.is_empty():
		return
	var s := clock - float(task["at"])
	var a := smoothstep(0.0, 0.5, s) * (1.0 - black)
	var k := lerpf(0.86, 0.72, smoothstep(4.0, 4.6, s))
	var ls := wrapt(task["t"], w / k)
	var sub := wrapt(task["sub"], w / 0.66) if task.get("sub", "") != "" else []
	at(p, SM)
	tx(0, 0, "할 일", Color(YELLOW, a), 7, 0.8)
	at(p + Vector2(0, 6.6), k)
	draw_lines(ls, 0, 0, Color(1, 1, 1, a), 1.0)
	var y := p.y + 6.6 + ls.size() * LH * k + 1.0
	at(Vector2(p.x, y), 0.66)
	draw_lines(sub, 0, 0, Color(0.80, 0.82, 0.84, a), 1.0)
	at()
	busy.append(Rect2(p.x - 2, p.y - 2, maxf(wrap_w(ls) * k, wrap_w(sub) * 0.66) + 6, y + sub.size() * LH * 0.66 - p.y + 4))

# 화면 오른쪽 아래의 휴대폰: [이름, id, 자리]
func hud_items() -> Array:
	var ids: Array = [["언니 폰", "unni"]] if have_unni else []
	ids.append(["초아 폰", "choa"])
	for i in ids.size():
		ids[i].append(Rect2(311 - (ids.size() - i) * 19.0, 210, 19, 28))
	return ids

func key_of(ph: String) -> String:
	return "Tab" if ph == "unni" or not have_unni else "Q"

func _hud_item(it: String, r: Rect2) -> void:
	var cx := r.get_center().x
	if wants(it):
		_glow(Rect2(cx - 6.5, 211, 13, 18.5), 4)
	var n := S.unread(it, "chats") + S.unread(it, "sms")
	var shake := 0.0
	if (banner.get("ph", "") == it and clock - float(banner.get("at", -9.0)) < 0.9) or (S.call.has(it) and S.call[it]["st"] == "ring"):
		shake = 0.7 if int(clock * 20) % 2 == 0 else -0.7
	at(Vector2(cx - 3.8 + shake, 213), 0.25)
	rr(Rect2(0, 0, 30.4, 58), 6, TH[it]["body"], 2, TH[it]["edge"])
	rr(Rect2(4, 5, 22.4, 48), 3, (H("fbe7e4") if it == "choa" else H("3a9080")) if n > 0 or shake != 0.0 else H("20222b"))
	at(Vector2(cx, 229.5), SM)
	txc(0, 0, key_of(it), Color(1, 1, 1, 0.78), 7)
	at()
	hit(r, open.bind(it))

# 지금 할 일이 이 휴대폰에 있다
func wants(ph: String) -> bool:
	return not task.is_empty() and ph in task.get("goal", [])

func _glow(r: Rect2, rad := 8.0) -> void:
	var a := 0.55 + 0.35 * sin(clock * 3.2)
	var o := O
	var k := K
	var q := sr(r)
	at(q.position, 0.25)
	rr(Rect2(Vector2.ZERO, q.size * 4), rad * k * 4, Color(0, 0, 0, 0), 4, Color(YELLOW, a))
	at(o, k)

# 알림: 오른쪽 위의 둥근 조각
func _notice(right: float, y: float) -> void:
	var ph: String = banner["ph"]
	var a := _fade_of(banner)
	var mine := "초아 폰" if ph == "choa" else "언니 폰"
	var text := String(banner["t"])
	var body := clip(text if text != "" else "새 문자 1통", 170)
	var kn := key_of(ph) if (ph == "choa" or have_unni) and not no_phone else ""
	var kw := _keyw(kn) + 5.0 if kn != "" else 0.0
	var w := maxf(tw(body), tw(mine + "  " + String(banner["who"]), 7)) * SM + 14 + kw
	var r := Rect2(right - w + (1.0 - smoothstep(0.0, 0.25, clock - float(banner["at"]))) * 12.0, y, w, 23)
	at(r.position, 0.25)
	rr(Rect2(Vector2.ZERO, r.size * 4), 16, Color(PANEL, 0.92 * a))
	at(Vector2(r.position.x + 7, y + 4), SM)
	tx(0, 0, mine, Color(PINK if ph == "choa" else H("5cc4b0"), a), 7)
	tx(tw(mine + "  ", 7), 0, banner["who"], Color(H("9ea4ba"), a), 7)
	tx(0, 12, body, Color(1, 1, 1, a))
	at()
	if kn != "":
		_keycap(r.end.x - kw, y + 7.5, kn, a)
	busy.append(r)

func _clear(r: Rect2) -> bool:
	for b in busy:
		if b.grow(1.5).intersects(r):
			return false
	return true

# 볼 곳: 할 일이 있는 자리는 번져 나가는 고리, 나머지는 작은 흰 점. '1'은 안 읽은 메시지에만 쓴다 [확정]
func _draw_marks() -> void:
	for m in marks:
		var p: Vector2 = m["at"]
		if not _clear(Rect2(p - Vector2(3, 3), Vector2(6, 6))) or (hush > 0.6 and not m["on"]):
			continue
		var a: float = (0.5 if m.get("far", false) else 0.95) * (1.0 - hush)
		if m["goal"]:
			var u := fmod(clock * 0.55, 1.0)
			at(p, 0.25)
			var g := 12.0 + u * 26.0
			rr(Rect2(-g, -g, g * 2, g * 2), g, Color(0, 0, 0, 0), 3, Color(YELLOW, (1.0 - u) * 0.85 * a))
			rr(Rect2(-9, -9, 18, 18), 9, Color(0, 0, 0, 0.4 * a))
			rr(Rect2(-6.5, -6.5, 13, 13), 6, Color(YELLOW, a))
		elif not m["on"]:
			at(p, 0.25)
			rr(Rect2(-6, -6, 12, 12), 6, Color(0, 0, 0, 0.35 * a))
			rr(Rect2(-3, -3, 6, 6), 3, Color(1, 1, 1, 0.8 * a))
		at()
	if arrow != 0.0 and hush < 0.5:
		at(Vector2(160 + arrow * (149.0 + 1.6 * sin(clock * 3.0)), 116), 0.8)
		txc(0, -6, "◀" if arrow < 0.0 else "▶", Color(YELLOW, 0.85), 9)
		at()
	if dot:
		at(Vector2(160, 120), 0.25)
		rr(Rect2(-6, -6, 12, 12), 6, Color(0, 0, 0, 0.35))
		rr(Rect2(-3, -3, 6, 6), 3, Color(1, 1, 1, 0.85))
		at()
	if not label.is_empty() and label["visible"]:
		var p: Vector2 = label["position"]
		var kw := 10.0 if label["key"] else 0.0
		var lw := tw(label["text"]) * 0.68 + 8 + kw
		for b in busy:
			if b.grow(1.0).intersects(Rect2(p.x - 4, p.y - 2.6, lw, 12.6)):
				p.y = b.position.y - 12.0
		at(p - Vector2(4, 2.6), 0.25)
		rr(Rect2(0, 0, lw * 4, 50.4), 12, Color(PANEL, 0.78))
		if kw > 0.0:
			_keycap(p.x - 1.5, p.y - 0.2, "E")
		at(p + Vector2(kw, 0), 0.68)
		tx(0, 0, label["text"], Color.WHITE)
		at()

func _draw_prompt() -> void:
	if prompt.is_empty():
		return
	var w := tw(prompt["t"]) * 0.7 + 3
	for key in prompt["keys"]:
		w += _keyw(key) + 2.5
	var x := 160 - w / 2 if up == "" else SIDE
	var y := 213.0 if up == "" else 207.0
	for key in prompt["keys"]:
		x += _keycap(x, y, key) + 2.5
	at(Vector2(x + 1, y + 0.3), 0.7)
	tx(0, 0, prompt["t"], Color.WHITE, 9, 1.2)
	at()

func _keyw(k: String) -> float:
	return maxf(8.0, tw(k, 7) * SM + 5)

# 키 모양: 가는 테두리의 둥근 네모 (화면 좌표)
func _keycap(x: float, y: float, k: String, a := 1.0) -> float:
	var w := _keyw(k)
	at(Vector2(x, y), 0.25)
	rr(Rect2(0, 0, w * 4, 33), 7, Color(0.1, 0.105, 0.13, 0.75 * a), 2, Color(1, 1, 1, 0.62 * a))
	at(Vector2(x + w / 2, y + 1.7), SM)
	txc(0, 0, k, Color(1, 1, 1, a), 7)
	at()
	return w

# 휴대폰을 들고 있을 때 오른쪽: 할 일, 다른 휴대폰의 알림, 키
func _draw_side() -> void:
	var y := 12.0
	if hush < 0.6:
		_draw_task(Vector2(SIDE, y), SIDE_W - 24.0)
	if _on(banner) and banner["ph"] != up:
		_notice(309.0, 52.0)
	if String(prompt.get("t", "")) != "휴대폰 내리기" and not String(prompt.get("t", "")).ends_with("폰 보기"):     # 아래 버튼이 빛난다
		_draw_prompt()
	if held:
		return
	var other := "choa" if up == "unni" else "unni"
	var btns: Array = [["우클릭", "내리기", down]]
	if have_unni:
		btns.append([key_of(other), "초아 폰" if other == "choa" else "언니 폰", open.bind(other)])
	var bx := SIDE
	for b in btns:
		if b[1] == "내리기" and String(prompt.get("t", "")) == "휴대폰 내리기":
			_glow(Rect2(bx - 3, 219.5, _keyw(b[0]) + tw(b[1]) * SM + 9, 13), 4)
		if b[1] != "내리기" and wants(other) and not wants(up):
			_glow(Rect2(bx - 3, 219.5, _keyw(b[0]) + tw(b[1]) * SM + 9, 13), 4)
		var kw := _keycap(bx, 222, b[0], 0.9)
		at(Vector2(bx + kw + 3, 223.4), SM)
		tx(0, -0.6, b[1], H("c6cdd6"))
		var lw := tw(b[1]) * SM
		at()
		hit(Rect2(bx - 2, 218, kw + lw + 7, 17), b[2])
		bx += kw + lw + 10

# ---------- 휴대폰 ----------
func _draw_phone(ph: String, oy: float) -> void:
	var th: Dictionary = TH[ph]
	var sy := ST
	var v: Dictionary = nav[ph]
	var view: String = v["view"]
	var calling: bool = S.call.has(ph)
	if calling:
		view = "call"
	var b := Rect2(PHONE.position * 4, PHONE.size * 4)
	at(Vector2(0, oy), 0.25)
	rr(b.grow(10), 60, Color(0, 0, 0, 0.3))
	rr(Rect2(b.end.x - 3, b.position.y + 190, 7, 78), 3, th["edge"])
	rr(b.grow(2), 54, th["edge"])
	rr(b, 52, th["body"])
	layer(Rect2(GLASS.position + Vector2(0, oy), GLASS.size))
	at(Vector2(GLASS.position.x - SX * PH_K, GLASS.position.y - ST * PH_K + oy), PH_K)
	fill(Rect2(SX, sy, SW + 1, SB - sy), th["bg"])
	match view:
		"lock": _v_lock(ph, sy)
		"home": _v_home(ph, sy)
		"chats", "sms": _v_list(ph, sy, view)
		"chats:", "sms:": _v_room(ph, sy, view.trim_suffix(":"))
		"calls": _v_calls(ph, sy)
		"call": _v_call(ph, sy)
	var dark := view in ["lock", "home", "call"]
	if not dark:
		fill(Rect2(SX, sy, SW + 1, BAR), th["head"])
	var sc: Color = H("e6eef6") if dark else th["text"]
	tx(SX + 16, sy + 6.5, S.now(), sc, 7)
	var bx := SX + SW - 32
	frame(Rect2(bx, sy + 7, 15, 8), sc, 2)
	fill(Rect2(bx + 15.6, sy + 9.5, 1.4, 3), sc)
	fill(Rect2(bx + 2, sy + 9, 9, 4), sc)
	# 같은 휴대폰에 온 알림은 화면 위에 잠깐
	if _on(banner) and banner["ph"] == ph and not view in ["lock", "call"]:
		var r := Rect2(SX + 6, sy + BAR + 2, SW - 12, 32)
		rr(r, 9, H("08090d", 0.97))
		tx(r.position.x + 10, r.position.y + 5, banner["who"], H("9fa9bd"), 7)
		tx(r.position.x + 10, r.position.y + 16, clip(banner["t"] if banner["t"] != "" else "새 문자 1통", SW - 34), H("f6f6f6"))
		hit(r, enter_room.bind(ph, banner["app"], banner["id"]))
	layer()
	at(Vector2(0, oy), 0.25)
	rr(b, 52, Color(0, 0, 0, 0), 18, th["body"])
	rr(b.grow(2), 54, Color(0, 0, 0, 0), 2, th["edge"])
	rr(Rect2(b.get_center().x - 46, GLASS.position.y * 4 + 14, 92, 24), 12, Color(0.01, 0.01, 0.015))
	at()
	if not thumb.is_empty() and ph == "unni":
		_draw_hand(oy)

func _top(sy: float) -> float:
	return sy + BAR + HEAD + 1

func _header(ph: String, sy: float, t: String, back_to: String) -> void:
	var th: Dictionary = TH[ph]
	var y := sy + BAR
	fill(Rect2(SX, y, SW + 1, HEAD), th["head"])
	dr(Rect2(SX, y + HEAD, SW + 1, 0.8), th["line"])
	icon(IC_BACK, SX + 7, y + 4.5, th["text"])
	hit(Rect2(SX, y, 28, HEAD), show_view.bind(ph, back_to))
	tx(SX + 25, y + 4.5, clip(t, SW - 38, 12), th["text"], 12)

# 큰 글씨 하나 (휴대폰 시계)
func _huge(cx: float, y: float, s: String, c: Color, m: float) -> void:
	var o := O
	var k := K
	at(o + Vector2(cx, y) * k, k * m)
	txc(0, 0, s, c, 24)
	at(o, k)

func _wall(sy: float) -> void:
	fill(Rect2(SX, sy, SW + 1, SB - sy), H("10141f"))
	grad(Rect2(SX, sy, SW + 1, SB - sy), H("0f1220"), H("23384a"))
	_huge(SX + SW / 2, sy + 48, S.now(), Color.WHITE, 1.5)
	txc(SX + SW / 2, sy + 90, "목요일" if S.t < 86400.0 else "금요일", H("b5c6d6"))

func _v_lock(ph: String, sy: float) -> void:
	_wall(sy)
	if lock_card.is_empty():
		return
	var y := sy + 126.0
	var r := Rect2(SX + 9, y, SW - 18, 40)
	rr(r, 9, Color(0.09, 0.11, 0.16, 0.92))
	_avatar("unni", "언니", SX + 17, y + 9)
	tx(SX + 47, y + 8, lock_card["who"], Color.WHITE, 11)
	tx(SX + 47, y + 22, lock_card["t"], H("c2cad6"), 7)
	at(sr(Rect2(SX + SW - 21, y + 20, 0, 0)).position, PH_K)
	txc(0, -6, "1", YELLOW, 12)
	at(Vector2(GLASS.position.x - SX * PH_K, O.y - (y + 20) * PH_K), PH_K)
	if wants(ph):
		_glow(r.grow(1.0), 10)
	hit(r, S.refused.emit.bind(ph))

func _v_home(ph: String, sy: float) -> void:
	_wall(sy)
	var apps := [["chats", "메신저", IC_CHAT, H("319484"), S.unread(ph, "chats")], ["sms", "문자", IC_SMS, H("428c42"), S.unread(ph, "sms")], ["calls", "전화", IC_CALL, H("396ba5"), 0]]
	for i in apps.size():
		var a: Array = apps[i]
		var cx := SX + 21 + i * 52
		var cy := sy + 250.0
		rr(Rect2(cx + 6, cy, 33, 33), 9, a[3])
		var ic: Array = a[2]
		icon(ic, cx + 22.5 - ic[1] / 2.0, cy + 16.5 - ic[2] / 2.0, Color.WHITE)
		txc(cx + 22.5, cy + 38, a[1], H("eff7ff"), 7)
		if a[4] > 0:
			badge(cx + 45, cy - 5, a[4])
		if task.get("app", "") == a[0] and wants(ph):
			_glow(Rect2(cx + 4, cy - 2, 37, 37), 10)
		hit(Rect2(cx + 2, cy - 2, 41, 52), show_view.bind(ph, a[0]))

func _v_list(ph: String, sy: float, app: String) -> void:
	var th: Dictionary = TH[ph]
	var ct := _top(sy)
	var region := Rect2(SX, ct, SW, SB - ct)
	var rooms: Dictionary = S.box[ph][app]
	var ids: Array = rooms.keys()
	ids.sort_custom(func(a, b): return rooms[a]["last"] > rooms[b]["last"])
	var v: Dictionary = nav[ph]
	v["max"] = maxf(0.0, ids.size() * ROW + 4 - region.size.y)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	_regions["content"] = sr(region)
	var y: float = ct + 2 - v["scroll"]
	for id in ids:
		var r: Dictionary = rooms[id]
		var last: Dictionary = {}
		for m in r["msgs"]:
			if m["f"] in ["me", "them", "del"]:
				last = m
		var u := int(r["new"])
		_avatar(id, r["name"], SX + 8, y + 6)
		var w: String = last.get("w", "")
		var ww := tw(w, 7)
		tx(SX + 36, y + 5, clip(r["name"], SW - 52 - ww, 11), th["text"], 11)
		tx(SX + SW - 9 - ww, y + 7, w, th["dim"], 7)
		var s := String(last.get("t", "")) if not r.get("shut", false) or u == 0 else "새 문자 1통"
		tx(SX + 36, y + 19, clip(s, SW - 48 - (18.0 if u > 0 else 0.0)), th["text"] if u > 0 else th["dim"])
		if u > 0:
			badge(SX + SW - 8, y + 19, u)
		if wants(ph) and task.get("app", "") == app and task.get("id", "") == id:
			_glow(Rect2(SX + 2, y + 1, SW - 3, ROW - 2), 8)
		hit(Rect2(SX, y, SW, ROW), enter_room.bind(ph, app, id), region)
		y += ROW
	_header(ph, sy, "메신저" if app == "chats" else "문자", "home")

const AV_COL := {"mj": "426394", "mom": "a56373", "cho": "c58442", "dg": "636363", "team": "317394", "unni": "637ba5", "self": "3a9080", "112": "a53a31"}

func _avatar(id: String, who: String, x: float, y: float) -> void:
	rr(Rect2(x, y, 22, 22), 11, H(AV_COL.get(id, "636363")))
	txc(x + 11, y + 5.5, who.substr(0, 1), Color.WHITE)

# ---------- 대화 ----------
const BUB_W := 132.0     # 말풍선 안 글자 최대 너비 (13자)
const PAD_X := 8.0
const PAD_Y := 5.0

# 같은 사람이 같은 분에 이어 보낸 말은 마지막에만 시각을 단다
func _show_time(list: Array, i: int) -> bool:
	if i + 1 >= list.size():
		return true
	var m: Dictionary = list[i]
	var n: Dictionary = list[i + 1]
	return not (n["f"] == m["f"] and n.get("w", "") == m.get("w", "") and n.get("by", "") == m.get("by", ""))

func _same_run(list: Array, i: int) -> bool:
	return i > 0 and list[i - 1]["f"] == list[i]["f"] and list[i - 1].get("by", "") == list[i].get("by", "")

func _measure(list: Array, i: int, group: bool) -> Dictionary:
	var m: Dictionary = list[i]
	match m["f"]:
		"day": return {"h": 22}
		"typing": return {"h": 24}
		"note":
			var nl := wrapt(m["t"], SW - 30)
			return {"h": nl.size() * LH + 8, "lines": nl}
	var lines := wrapt(m["t"], BUB_W)
	var gap := 3.0 if _same_run(list, i) else 8.0
	var h := lines.size() * LH + PAD_Y * 2 - 1
	var who: bool = group and m["f"] == "them" and m.has("by") and not _same_run(list, i)
	return {"h": h + gap + (11.0 if who else 0.0), "gap": gap, "lines": lines, "name": who}

func _draw_msgs(ph: String, list: Array, ct: float, cb: float, group: bool) -> void:
	var th: Dictionary = TH[ph]
	var v: Dictionary = nav[ph]
	var meas: Array = []
	var total := 14.0
	for i in list.size():
		meas.append(_measure(list, i, group))
		total += meas[i]["h"]
	var area := cb - ct
	v["max"] = maxf(0.0, total - area)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	_regions["content"] = sr(Rect2(SX, ct, SW, area))
	# 대화방은 아래(가장 새 말)에 붙여 둔다. scroll은 아래에서 올린 만큼
	var y: float = ((cb - total + v["scroll"]) if total > area else ct) + 2.0
	for i in list.size():
		var m: Dictionary = list[i]
		var mm: Dictionary = meas[i]
		if y > SB + 20 or y + mm["h"] < ct - 40:
			y += mm["h"]
			continue
		var yy: float = y + mm.get("gap", 0.0)
		match String(m["f"]):
			"day":
				var w := tw(m["t"], 7) + 12
				rr(Rect2(SX + SW / 2 - w / 2, y + 6, w, 12), 6, th["line"])
				tx(SX + SW / 2 - w / 2 + 6, y + 8, m["t"], th["dim"], 7)
			"note":
				for j in mm["lines"].size():
					txc(SX + SW / 2, y + 4 + j * LH, mm["lines"][j][0], th["dim"], 7)
			"typing":
				rr(Rect2(SX + 8, y + 6, 30, 16), 8, th["them"])
				for d in 3:
					var u: float = maxf(0.0, sin(clock * 6.0 - d * 0.9)) * 2.0
					rr(Rect2(SX + 15 + d * 6, y + 12.6 - u, 4, 4), 2, Color(th["them_t"], 0.35 + u * 0.25))
			"them", "del":
				if mm["name"]:
					tx(SX + 10, yy, m["by"], th["dim"], 7)
					yy += 11
				var bw := wrap_w(mm["lines"]) + PAD_X * 2
				var bh: float = mm["lines"].size() * LH + PAD_Y * 2 - 1
				if m["f"] == "del":
					bw += 10
					frame(Rect2(SX + 8, yy, bw, bh), th["line"], 9)
					icon(IC_DEL, SX + 14, yy + 6.5, th["dim"])
					draw_lines(mm["lines"], SX + 8 + PAD_X + 9, yy + PAD_Y, th["dim"])
				else:
					rr(Rect2(SX + 8, yy, bw, bh), 9, th["them"])
					draw_lines(mm["lines"], SX + 8 + PAD_X, yy + PAD_Y, th["them_t"])
				if _show_time(list, i):
					tx(SX + 8 + bw + 4, yy + bh - 9, m.get("w", ""), th["dim"], 7)
			"me":
				var bw := wrap_w(mm["lines"]) + PAD_X * 2
				var bh: float = mm["lines"].size() * LH + PAD_Y * 2 - 1
				var bx := SX + SW - 8 - bw
				rr(Rect2(bx, yy, bw, bh), 9, th["me"])
				draw_lines(mm["lines"], bx + PAD_X, yy + PAD_Y, th["me_t"])
				var x := bx - 4
				var n := int(m.get("n", 0))
				if _show_time(list, i) or n > 0:
					x -= tw(m.get("w", ""), 7)
					tx(x, yy + bh - 9, m.get("w", ""), th["dim"], 7)
				if n > 0:
					_count(ph, m, n, x - 3, yy + bh)
		y += mm["h"]

# 안 읽은 사람 수. 막 바뀐 숫자는 조금 크게 떴다가 가라앉는다
func _count(ph: String, m: Dictionary, n: int, right: float, bottom: float) -> void:
	var s := clock - float(m.get("n_at", -9.0))
	var k := 1.0 + float(m.get("big", 0.0)) + 0.35 * exp(-s * 5.0)
	var o := O
	var kk := K
	var c: Color = YELLOW if ph == "unni" else H("c98a00")
	at(o + Vector2(right - tw(str(n), 7) * k, bottom - 1.0 - 8.4 * k) * kk, kk * k)
	tx(0, 0, str(n), c, 7)
	at(o, kk)

func key(ph: String) -> String:
	return "%s/%s/%s" % [ph, String(nav[ph]["view"]).trim_suffix(":"), nav[ph]["id"]]

func _v_room(ph: String, sy: float, app: String) -> void:
	var th: Dictionary = TH[ph]
	var id: String = nav[ph]["id"]
	var r := S.room(ph, app, id)
	var ls: Array = []
	if S.opts.get("ph", "") == ph and S.opts.get("app", "") == app and S.opts.get("id", "") == id:
		ls = (S.opts["list"] as Array).map(func(o): return wrapt(o, SW - 36))
	var oh := 0.0
	for l in ls:
		oh += l.size() * LH + 14
	var keys := 118.0 if not thumb.is_empty() and ph == "unni" else 0.0
	var cb := SB - FOOT - keys - (oh + 20.0 if ls.size() else 0.0)
	var ml: Array = r["msgs"]
	if S.typing.get(ph + "/" + id, false):
		ml = ml + [{"f": "typing", "t": ""}]
	_draw_msgs(ph, ml, _top(sy), cb, r.get("group", false))
	fill(Rect2(SX, cb, SW + 1, SB - cb), th["head"])
	dr(Rect2(SX, cb, SW + 1, 0.8), th["line"])
	if ls.size():
		tx(SX + 10, cb + 6, "보낼 말 고르기", th["dim"], 7)
		var y := cb + 19.0
		for i in ls.size():
			var h: float = ls[i].size() * LH + 10
			var q := Rect2(SX + 9, y, SW - 18, h)
			rr(q, 9, th["me"])
			draw_lines(ls[i], SX + 18, y + 4.5, th["me_t"])
			hit(q, _pick.bind(i))
			y += h + 4
	# 입력칸
	var iy := SB - FOOT - keys + 4.0
	frame(Rect2(SX + 9, iy, SW - 46, 18), th["line"], 8)
	var d := String(S.draft.get(key(ph), ""))
	tx(SX + 17, iy + 3.5, clip(d, SW - 64) if d != "" else "메시지", th["text"] if d != "" else Color(th["dim"], 0.6))
	if d != "" and fmod(clock, 1.0) < 0.55:
		fill(Rect2(SX + 18 + tw(clip(d, SW - 64)), iy + 3.5, 1, 11), th["acc"])
	rr(Rect2(SX + SW - 33, iy, 25, 18), 8, th["acc"] if d != "" else th["line"])
	txc(SX + SW - 20.5, iy + 5, "전송", th["acc_t"] if d != "" else th["dim"], 7)
	if keys > 0.0:
		_draw_keys(ph, SB - keys)
	_header(ph, sy, r["name"], app)

func _pick(i: int) -> void:
	nav[up]["scroll"] = 0.0
	S.picked = i

# ---------- 자판과 엄지 (6장 끝) ----------
const KEYS := ["ㅂㅈㄷㄱㅅㅛㅕㅑㅐㅔ", "ㅁㄴㅇㄹㅎㅗㅓㅏㅣ", "ㅋㅌㅊㅍㅠㅜㅡ"]

# 자판 글쇠의 가운데 (휴대폰 안쪽 좌표)
func key_at(ch: String) -> Vector2:
	var y0 := SB - 118.0
	if ch == "전송":
		return Vector2(SX + SW - 20.5, SB - FOOT - 118.0 + 13.0)
	for r in KEYS.size():
		var i: int = (KEYS[r] as String).find(ch)
		if i >= 0:
			var n: int = (KEYS[r] as String).length()
			return Vector2(SX + SW / 2 + (i - (n - 1) / 2.0) * 18.6, y0 + 17 + r * 25)
	return Vector2(SX + SW / 2, y0 + 92)

func _draw_keys(ph: String, y0: float) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(SX, y0, SW + 1, SB - y0), H("0d0e13") if ph == "unni" else H("d6cfc2"))
	for r in KEYS:
		for ch in r:
			var p := key_at(ch)
			var on: bool = thumb.get("ch", "") == ch and thumb.get("down", false)
			rr(Rect2(p.x - 8.3, p.y - 10.5, 16.6, 21), 4, th["acc"] if on else th["them"])
			txc(p.x, p.y - 5.5, ch, th["them_t"])
	rr(Rect2(SX + 48, y0 + 82, 96, 20), 4, th["them"])

var hand_tex: Texture2D

# 왼손 엄지: 휴대폰 왼쪽 아래에서 올라온다. 끝이 thumb의 자리에 닿는다
func _draw_hand(oy: float) -> void:
	if hand_tex == null:
		if not ResourceLoader.exists("res://assets/ui/thumb.png"):
			return
		hand_tex = load("res://assets/ui/thumb.png")
	var tip := Vector2(GLASS.position.x + (float(thumb["x"]) - SX) * PH_K, GLASS.position.y + (float(thumb["y"]) - ST) * PH_K + oy)
	var root := Vector2(22, 232 + oy)             # 엄지 뿌리
	var d := tip - root
	var base := THUMB_TIP - THUMB_ROOT
	var a := d.angle() - base.angle()
	var k := d.length() / base.length()
	var ky := lerpf(1.0, k, 0.55)
	var pr := 1.0 - 0.035 * float(thumb.get("press", 0.0))
	var xf := Transform2D(a, Vector2.ZERO) * Transform2D(base.angle(), Vector2.ZERO) * Transform2D(0.0, Vector2(k * pr, ky), 0.0, Vector2.ZERO) * Transform2D(-base.angle(), Vector2.ZERO)
	xf.origin = root - xf.basis_xform(THUMB_ROOT)
	RenderingServer.canvas_item_add_set_transform(G, xf)
	hand_tex.draw_rect(G, Rect2(Vector2.ZERO, THUMB_SIZE), false, Color(1, 1, 1, float(thumb.get("a", 1.0))))
	at()

const THUMB_SIZE := Vector2(96, 96)        # 그림이 화면에서 차지하는 크기
const THUMB_ROOT := Vector2(20, 84)
const THUMB_TIP := Vector2(66, 22)

# ---------- 전화 ----------
func _v_calls(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var y := _top(sy) + 4
	for q in ([["112", "112", "긴급 신고"], ["unni", "언니", "휴대폰"], ["mom", "엄마", "휴대폰"]] if ph == "choa" else [["cho", "막내", "휴대폰"], ["mom", "엄마", "휴대폰"], ["mj", "주원", "부재중 전화 3통"]]):
		_avatar(q[0], q[1], SX + 8, y + 6)
		tx(SX + 36, y + 5, q[1], th["text"], 11)
		tx(SX + 36, y + 20, q[2], RED if String(q[2]).begins_with("부재중") else th["dim"], 7)
		icon(IC_CALL, SX + SW - 26, y + 9, th["acc"])
		var r := Rect2(SX + 2, y + 1, SW - 3, ROW - 2)
		if wants(ph) and task.get("app", "") == "calls" and task.get("id", "") == q[0]:
			_glow(r, 8)
		hit(r, dialed.emit.bind(ph, q[0]))
		y += ROW
	_header(ph, sy, "전화", "home")

signal dialed(ph: String, id: String)
signal call_pressed(what: String)       # answer | hang

func _call_time(c: Dictionary) -> String:
	var n := int(clock - float(c.get("at", clock)))
	return "%d:%02d" % [n / 60, n % 60]

func _v_call(ph: String, sy: float) -> void:
	var c: Dictionary = S.call[ph]
	var st: String = c["st"]
	var mid := SX + SW / 2
	fill(Rect2(SX, sy, SW + 1, SB - sy), H("14161c"))
	grad(Rect2(SX, sy, SW + 1, SB - sy), H("1b1f29"), H("0c0d11"))
	txc(mid, sy + 40, c.get("kind", "메신저 음성 통화"), H("949cad"), 7)
	if st != "on":
		var u := fmod(clock * 0.7, 1.0)
		rr(Rect2(mid - 27 - u * 14, sy + 68 - u * 14, 54 + u * 28, 54 + u * 28), 41, Color(1, 1, 1, 0.09 * (1.0 - u)))
	rr(Rect2(mid - 27, sy + 68, 54, 54), 27, H(c.get("col", "5f7da6")))
	_huge(mid, sy + 82, String(c["who"]).substr(0, 1), Color.WHITE, 1.0)
	txc(mid, sy + 134, c["who"], Color.WHITE, 12)
	txc(mid, sy + 152, _call_time(c) if st == "on" else ("전화 왔어요" if st == "ring" else "거는 중"), H("adb5c5"), 9)
	if st == "on":
		var loud := clampf(1.0 - (clock - float(c.get("loud", -9.0))) / 2.6, 0.06, 1.0)
		for i in 27:
			var h := 1.2 + loud * 15.0 * absf(sin(clock * (3.0 + i % 5) + i * 1.7)) * (1.0 - absf(i - 13) / 15.0)
			rr(Rect2(mid - 54 + i * 4, sy + 186 - h / 2, 2, h), 1, Color(1, 1, 1, 0.55))
	var ls: Array = (c.get("opts", []) as Array).map(func(o): return wrapt(o, SW - 44))
	var hh := 0.0
	for l in ls:
		hh += l.size() * LH + 14
	var y := SB - 66.0 - hh
	for i in ls.size():
		var r := Rect2(SX + 12, y, SW - 24, ls[i].size() * LH + 10)
		rr(r, 9, H("2c313d"))
		draw_lines(ls[i], SX + 22, y + 4.5, Color.WHITE)
		hit(r, func(): c["picked"] = i)
		y += ls[i].size() * LH + 14
	var by := SB - 54.0
	if st == "ring":
		_call_btn(mid - 42, by, RED, "거절", "hang")
		_call_btn(mid + 42, by, H("2fa36b"), "받기", "answer")
		_glow(Rect2(mid + 23, by - 3, 38, 38), 19)
	elif c.get("can_hang", true):
		_call_btn(mid, by, RED, "끊기", "hang")

func _call_btn(cx: float, y: float, c: Color, t: String, what: String) -> void:
	rr(Rect2(cx - 16, y, 32, 32), 16, c)
	icon(IC_CALL, cx - 8, y + 8, Color.WHITE)
	txc(cx, y + 36, t, H("c5ced6"), 7)
	hit(Rect2(cx - 22, y - 4, 44, 52), call_pressed.emit.bind(what))

# ---------- 버튼이 하는 일 ----------
func open(ph: String) -> void:
	if no_phone or held or (ph == "unni" and not have_unni):
		return
	up = ph
	last_up = ph
	# 방금 온 것이나 지금 할 일이 있는 방을 바로 연다
	if banner.get("ph", "") == ph:
		if _on(banner) and not S.room(ph, banner["app"], banner["id"]).get("shut", false):
			enter_room(ph, banner["app"], banner["id"])
		banner = {}
	elif wants(ph) and task.get("id", "") != "" and task["app"] != "calls":
		enter_room(ph, task["app"], task["id"])
	elif wants(ph) and task.get("app", "") == "calls":
		show_view(ph, "calls")
	var v: Dictionary = nav[ph]
	if String(v["view"]).ends_with(":"):
		S.opened(ph, String(v["view"]).trim_suffix(":"), v["id"])

func down() -> void:
	if held or up == "":
		return
	last_up = up
	up = ""
	put_down.emit()

func show_view(ph: String, view: String) -> void:
	nav[ph]["view"] = view
	nav[ph]["id"] = ""
	nav[ph]["scroll"] = 0.0

func enter_room(ph: String, app: String, id: String) -> void:
	if S.room(ph, app, id).get("shut", false):
		S.refused.emit(ph)
		return
	nav[ph] = {"view": app + ":", "id": id, "scroll": 0.0, "max": 0.0}
	if banner.get("ph", "") == ph and banner.get("id", "") == id:
		banner = {}
	S.opened(ph, app, id)
	entered.emit(ph, app, id)

func back() -> void:
	if pause:
		pause = false
	elif title:
		page = 0
	elif up != "" and black < 0.5:
		var v: String = nav[up]["view"]
		if S.call.has(up) or held:
			down()
		elif v.ends_with(":"):
			show_view(up, v.trim_suffix(":"))
		elif v in ["chats", "sms", "calls"]:
			show_view(up, "home")
		else:
			down()

func _on_notify(ph: String, app: String, id: String, who: String, text: String) -> void:
	if ph == "unni" and not have_unni:
		return
	banner = {"ph": ph, "app": app, "id": id, "who": who, "t": text, "at": clock, "until": clock + 6.0}

# ---------- 입력 (main.gd가 넘겨준다) ----------
func click(p: Vector2) -> bool:
	for i in range(hits.size() - 1, -1, -1):
		if (hits[i][0] as Rect2).has_point(p):
			(hits[i][1] as Callable).call()
			return true
	return blocking()

func over_button(p: Vector2) -> bool:
	return hits.any(func(h): return (h[0] as Rect2).has_point(p))

func hud_name(p: Vector2) -> String:
	if not blocking() and not no_phone:
		for it in hud_items():
			if (it[2] as Rect2).has_point(p):
				return it[0]
	return ""

func wheel(d: float) -> bool:
	if up == "":
		return false
	var v: Dictionary = nav[up]
	var s := -14.0 if String(v["view"]).ends_with(":") else 14.0       # 대화방은 아래에서부터
	v["scroll"] = clampf(v["scroll"] + d * s, 0.0, v["max"])
	return true

# ---------- 처음 화면 ----------
# 불 꺼진 언니 방에서 책상 위 휴대폰만 이따금 켜진다 (방은 main.gd가 뒤에 그린다)
const T_LOOP := 13.0

func title_glow() -> float:
	var t := fmod(clock + 1.4, T_LOOP)
	return smoothstep(2.4, 2.6, t) * (1.0 - smoothstep(8.6, 9.6, t))

func _btn(r: Rect2, s: String, cb: Callable, main := false) -> void:
	var on := r.has_point(get_viewport().get_mouse_position())
	rr(r, 4, YELLOW if on else (Color(1, 1, 1, 0.1) if main else Color(1, 1, 1, 0.03)))
	at(Vector2(r.position.x + 9, r.get_center().y - 4.6), 0.78)
	tx(0, 0, s, H("1b1706") if on else Color(1, 1, 1, 0.92))
	at()
	hit(r, cb)

func _marks() -> Array:
	return slots.keys().filter(func(k): return k != "auto")

func _draw_title() -> void:
	grad(Rect2(0, 0, 210, 240), Color(0, 0, 0.01, 0.92), Color(0, 0, 0.01, 0.0), true)
	grad(Rect2(0, 150, 320, 90), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.7))
	if page == 1:
		_draw_before()
		return
	if page == 2:
		_draw_chapters()
		return
	var menu: Array = []
	if slots.has("auto"):
		menu.append(["이어 하기", started.emit.bind("auto"), "%d장" % slots["auto"]["ch"]])
	menu.append(["처음부터" if slots.has("auto") else "시작", func(): page = 1, ""])
	if _marks().size():
		menu.append(["장 고르기", func(): page = 2, ""])
	menu.append(["끝내기", quit, ""])
	var up_by := maxf(0.0, menu.size() - 2) * 9.0
	_one(47, 78 - up_by, 5.6, YELLOW)
	at(Vector2(23, 120 - up_by), 0.9)
	tx(0, 0, "언니가 나에게", H("eff6f6"), 9)
	tx(0, 15, "메시지를 보냈다", H("eff6f6"), 9)
	at()
	var my := 222.0 - menu.size() * 19.5
	for i in menu.size():
		_btn(Rect2(20, my, 92, 17), menu[i][0], menu[i][1], i == 0)
		if menu[i][2] != "":
			var on := Rect2(20, my, 92, 17).has_point(get_viewport().get_mouse_position())
			at(Vector2(104, my + 3.9), 0.78)
			tx(-tw(menu[i][2]), 0, menu[i][2], H("1b1706") if on else YELLOW)
			at()
		my += 19.5
	# 휴대폰이 켜지면 잠깐 '입력 중', 그리고 아무 말도 오지 않는다
	var t := fmod(clock + 1.4, T_LOOP)
	if t > 3.4 and t < 7.6:
		at(Vector2(232, 150), 0.72)
		tx_out(0, 0, "언니", H("a5b5ce"), 7)
		tx_out(0, 12, "입력 중" + ".".repeat(1 + int(t * 2.5) % 3), H("eff7ff"), 9)
		at()
	at(Vector2(23, 227), SM)
	tx(0, 0, "이어폰이나 헤드폰을 권합니다", H("848c9c"), 7)
	at()

func _draw_before() -> void:
	fill(FULL, Color(0, 0, 0.01, 0.74))
	at(Vector2(56, 58), 0.9)
	tx(0, 0, "시작하기 전에", Color.WHITE, 12)
	var ls := wrapt("언니가 사라진 밤을 다룹니다. 폭력 장면은 나오지 않고, 갑자기 튀어나와서 놀라게 하는 연출도 없습니다.\n소리가 중요한 게임입니다. 이어폰이나 헤드폰을 권합니다.", 270)
	at(Vector2(56, 80), 0.76)
	draw_lines(ls, 0, 0, H("b5bdce"))
	at()
	var y := 80.0 + ls.size() * LH * 0.76 + 16
	_btn(Rect2(56, y, 70, 17), "시작하기", started.emit.bind(""), true)
	_btn(Rect2(131, y, 36, 17), "뒤로", back)
	if slots.has("auto"):
		at(Vector2(56, y + 24), SM)
		tx(0, 0, "새로 시작하면 '이어 하기'의 기록은 지워집니다", H("adadb5"), 7)
		at()

const CH_NAME := {7: "막차", 6: "먼저 자", 5: "4층", 4: "언니", 3: "베란다", 2: "402호", 1: "1"}

func _draw_chapters() -> void:
	fill(FULL, Color(0, 0, 0.01, 0.74))
	at(Vector2(56, 40), 0.9)
	tx(0, 0, "어느 장부터 다시 할까요?", Color.WHITE, 12)
	at()
	var y := 66.0
	for k in _marks():
		var n := int(slots[k]["ch"])
		var r := Rect2(56, y, 150, 24)
		var on := r.has_point(get_viewport().get_mouse_position())
		rr(r, 5, Color(1, 1, 1, 0.14) if on else Color(1, 1, 1, 0.05))
		at(Vector2(66, y + 5.4), 1.0)
		tx(0, 0, str(n), YELLOW, 12)
		tx(16, 0, CH_NAME[n], YELLOW if on else Color.WHITE, 11)
		at()
		hit(r, started.emit.bind(k))
		y += 28
	_btn(Rect2(56, y + 8, 36, 17), "뒤로", back)

const SETTINGS := "user://settings.cfg"

func load_settings() -> void:
	slots = Save.list()
	var cf := ConfigFile.new()
	if cf.load(SETTINGS) == OK:
		sens = clampf(float(cf.get_value("mouse", "sens", 1.0)), 0.2, 3.0)
		captions = bool(cf.get_value("sound", "captions", true))

func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("mouse", "sens", sens)
	cf.set_value("sound", "captions", captions)
	cf.save(SETTINGS)

func _set_sens(d: float) -> void:
	sens = clampf(snappedf(sens + d, 0.1), 0.2, 3.0)
	_save_settings()

func _set_captions() -> void:
	captions = not captions
	_save_settings()

func _draw_pause() -> void:
	fill(FULL, Color(0.01, 0.012, 0.02, 0.9))
	at(Vector2(90, 30), 1.0)
	tx(0, 0, "잠깐 멈춤", Color.WHITE, 12)
	at(Vector2(90, 46), SM)
	tx(0, 0, "장면이 바뀔 때마다 저장됩니다", H("a5adbd"), 7)
	at()
	_btn(Rect2(90, 60, 140, 18), "계속하기", back, true)
	at(Vector2(90, 88), 0.76)
	tx(0, 0, "마우스 빠르기  %.1f" % sens, H("d6deef"))
	tx(0, 25, "소리 자막", H("d6deef"))
	at()
	_btn(Rect2(158, 84, 34, 16), "느리게", _set_sens.bind(-0.1), true)
	_btn(Rect2(196, 84, 34, 16), "빠르게", _set_sens.bind(0.1), true)
	_btn(Rect2(158, 103, 72, 16), "켜짐" if captions else "꺼짐", _set_captions, true)
	var keys := [["W A S D", "걷기"], ["마우스", "둘러보기"], ["클릭, E", "보기, 집기, 열기"], ["오른쪽 클릭", "뒤로, 휴대폰 내리기"], ["Tab / Q", "언니 폰 / 초아 폰"], ["F11", "전체 화면"]]
	at(Vector2(90, 128), 0.72)
	for i in keys.size():
		tx(0, i * 15.0, keys[i][0], YELLOW)
		tx(76, i * 15.0, keys[i][1], H("c5ced6"))
	at()
	_btn(Rect2(90, 202, 64, 17), "처음 화면으로", to_title)
	_btn(Rect2(159, 202, 71, 17), "끝내기", quit, true)

func to_title() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func quit() -> void:
	get_tree().quit()
