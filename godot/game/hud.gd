# 화면에 얹는 글과 그림: 자막, 할 일, 볼 곳 표시, 처음 화면, 멈춤, 계약서. 좌표는 320×240 (ink.gd)
class_name Hud
extends Ink

signal started(slot: String)
signal signed(name: String)

var MJ: Font                         # 명조 (제목, 계약서)
var MJB: Font
var PEN: Font                        # 손글씨

var task := {}                       # {t, at}
var say_c := {}                      # 내 말 {t, at, until}
var line_c := {}                     # 다른 사람의 말 {who, t, at, until}
var hear_c := {}                     # 소리
var prompt := {}                     # {keys, t}
var black := 0.0
var white := 0.0                     # 마지막 장면: 화면이 하얘진다
var big := {}                        # 까만 화면의 글 {t, a, k}
var marks: Array = []
var arrow := 0.0
var label := {"visible": false, "text": "", "at": Vector2.ZERO}
var dot := false
var title := false
var busy_t := ""                     # 불러오는 중
var page := 0
var pause := false
var slots := {}
var sens := 1.0
var captions := true
var soft := false                    # 놀라는 장면 줄이기
var vol := {"all": 1.0, "voice": 1.0, "fx": 1.0}      # 소리 크기 0~1
var bright := 0.5                    # 화면 밝기 0~1
var told := 0                        # 지금까지 눌러서 넘긴 말의 수
signal changed                       # 설정이 바뀜
var clock := 0.0
var busy: Array[Rect2] = []
var pen_hand: PenHand
var nib: Variant = null              # 글씨를 쓰는 펜 끝이 있는 자리 (penhand.gd)
var nib_k := 900.0                   # 종이 위의 1 m가 화면에서 몇 칸인지
var nib_move := 0.0                  # 쓰고 있으면 1
var holding := false                 # 집어 든 물건을 들여다보는 중
var paper := {}                      # 계약서 {a, zoom, name, write}, 장부 {kind: "ledger", a, rows, item, choose}
var edit: LineEdit

func setup(fr: Font, fm: Font, fb: Font) -> void:
	FR = fr
	FM = fm
	FB = fb
	MJ = load("res://game/fonts/myeongjo.woff2")
	MJB = load("res://game/fonts/myeongjo_bold.woff2")
	PEN = load("res://game/fonts/pen.woff2")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	edit = LineEdit.new()
	edit.visible = false
	edit.max_length = 8
	edit.text_changed.connect(func(_t): _typed = clock)
	edit.context_menu_enabled = false
	edit.caret_blink = true
	for s in ["normal", "focus", "read_only"]:
		edit.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	edit.add_theme_font_override("font", PEN)
	edit.add_theme_color_override("font_color", Color(INK, 0.0))
	edit.add_theme_color_override("caret_color", Color(INK, 0.0))
	add_child(edit)
	edit.text_submitted.connect(func(_t): sign_it())

# 마우스로 고르는 중인가
func picking() -> bool:
	return not paper.is_empty() and (paper.get("write", false) or paper.get("choose", false))

signal picked(i: int)
var picks: Array = []                # 고를 말. 휠이나 위아래 화살표로 옮기고, 클릭이나 E로 정한다. 숫자 키로 바로 고를 수도 있다
var pick_i := 0                      # 지금 가리키는 것
var _pick := {}                      # {t, at, off, i, s: 줄마다 밝은 만큼}
var pick_told := 0

func offer(t: Array) -> void:
	picks = t
	pick_i = 0
	_pick = {"t": t, "at": clock, "off": -1.0, "i": -1, "s": t.map(func(_x): return 0.0)}

func offered(i: int) -> void:
	picks = []
	pick_told += 1
	_pick["off"] = clock
	_pick["i"] = i

func move_pick(d: int) -> void:
	pick_i = posmod(pick_i + d, picks.size())

func can_pick() -> bool:             # 앞의 말을 넘기던 클릭이 이어져 골라지지 않게 조금 기다린다
	return not picks.is_empty() and clock - float(_pick["at"]) > 0.55

func blocking() -> bool:
	return title or pause or not paper.is_empty() or black > 0.5

func _process(delta: float) -> void:
	if not pause:
		clock += delta
		if _pick:
			for i in _pick["s"].size():
				var on: bool = i == (pick_i if _pick["i"] < 0 else _pick["i"])
				_pick["s"][i] = move_toward(_pick["s"][i], 1.0 if on else 0.0, delta / 0.16)
	queue_redraw()

func _draw() -> void:
	hits.clear()
	rec.clear()
	busy.clear()
	WS = maxf(1.0, get_viewport().get_final_transform().get_scale().x)
	for r in _pool:
		RenderingServer.canvas_item_clear(r)
	_used = 0
	O = Vector2.ZERO
	K = 1.0
	layer()
	edit.visible = false
	nib = null
	if title:
		_draw_title()
		return
	if pause:
		_draw_pause()
		return
	if not paper.is_empty():
		_draw_paper()
		if pen_hand and pen_hand.visible:
			layer()
			var tx_ := pen_hand.vp.get_texture().get_rid()
			for q in [[Vector2(3.0, 5.0), 0.16], [Vector2(5.5, 8.5), 0.10], [Vector2(1.5, 2.6), 0.14]]:      # 종이에 지는 그림자
				RenderingServer.canvas_item_add_texture_rect(G, Rect2(pen_hand.rect.position + q[0], pen_hand.rect.size), tx_, false, Color(0, 0, 0, q[1] * paper["a"]))
			RenderingServer.canvas_item_add_texture_rect(G, pen_hand.rect, tx_, false, Color(1, 1, 1, paper["a"]))
	if black > 0.0:
		fill(FULL, Color(0, 0, 0, black))
	if white > 0.0:
		fill(FULL, Color(0.97, 0.965, 0.95, white))
	if black < 0.98:
		_shade()
		if paper.is_empty():
			_draw_task()
	_draw_captions()
	_draw_next()
	if black < 0.5:
		if paper.is_empty():
			_draw_marks()
		_draw_picks()
		_draw_prompt()
	_draw_big()
	if busy_t != "":
		if busy_t.begins_with("다시"):          # 붙잡혀서 되돌아가는 동안에는 '둘째 밤'처럼 가운데에 쓴다
			tf(MJ, 160, 122, busy_t, 11.0, Color(0.86, 0.85, 0.82, 0.9), 1)
		else:
			at(Vector2(160, 214), SM)
			txc(0, 0, busy_t, Color(1, 1, 1, 0.35 + 0.2 * sin(clock * 3.0)), 7)
		at()

# 아무 글꼴로나 쓴다. size: 글자 크기(화면 좌표), al: 0 왼쪽 1 가운데
func tf(f: Font, x: float, y: float, s: String, size: float, c: Color, al := 0, rot := 0.0) -> float:
	var want := size * K
	var n := maxf(1.0, roundf((size * RK if RK > 0.0 else want) * WS))
	var t := want / n
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, REF).x * size / REF
	var p := O + Vector2(x - (w / 2.0 if al == 1 else 0.0), y) * K
	RenderingServer.canvas_item_add_set_transform(G, Transform2D(rot, Vector2(t, t), 0.0, p))
	f.draw_string(G, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(n), c)
	_xf()
	if rec_on:
		_rec(Rect2(x - (w / 2.0 if al == 1 else 0.0), y - size * 0.8, w, size), s)
	return w

var RK := 0.0                          # 0이 아니면 글자를 이 배율로 만들어 두고 줄여 쓴다

func fw(f: Font, s: String, size: float) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, REF).x * size / REF

func fwrap(f: Font, s: String, size: float, w: float) -> Array:
	var out: Array = []
	var cur := ""
	for word in s.split(" "):
		var t := word if cur == "" else cur + " " + word
		if cur != "" and fw(f, t, size) > w:
			out.append(cur)
			cur = word
		else:
			cur = t
	out.append(cur)
	return out

func _draw_big() -> void:
	if big.is_empty():
		return
	var a: float = big["a"]
	if big["k"] == "title":
		at(Vector2(160, 120), 1.0)
		tf(MJB, 0, 22, "세", 64.0, Color(0.90, 0.88, 0.84, a) if white < 0.5 else Color(0.09, 0.08, 0.08, a), 1)
	else:
		tf(MJ, 160, 122, big["t"], 11.0, Color(0.86, 0.85, 0.82, a), 1)
	at()

# ---------- 자막 ----------
# 두 줄이 넘으면 줄 길이를 고르게 나눈다. 문장이 끝나는 데서 나눌 수 있으면 거기서 나눈다
var _ev := {}
func even(s: String, w: float, mj := false) -> Array:
	var key := "%s|%d|%s" % [s, int(w), mj]
	if _ev.has(key):
		return _ev[key]
	var f := func(t: String, v: float) -> Array: return fwrap(MJ, t, MIND, v) if mj else wrapt(t, v)
	var ls: Array = f.call(s, w)
	if ls.size() > 1:
		var cut := -1
		for i in s.length() - 1:
			if s[i] in ".?!" and s[i + 1] == " " and absi(2 * i - s.length()) < absi(2 * cut - s.length()):
				cut = i
		var two: Array = f.call(s.left(cut + 1), w) + f.call(s.substr(cut + 2), w) if cut > 0 else []
		if two.size() == ls.size() and cut > s.length() * 0.28 and cut < s.length() * 0.72:
			ls = two
		else:
			var v := w * 0.5
			while v < w:
				var q: Array = f.call(s, v)
				if q.size() == ls.size():
					ls = q
					break
				v += 5.0
	_ev[key] = ls
	return ls

func _on(c: Dictionary) -> bool:
	return not c.is_empty() and clock < float(c["until"])

func _fade_of(c: Dictionary) -> float:
	if c.get("wait", false):                 # 누르기를 기다리는 말은 그대로 떠 있다
		return smoothstep(0.0, 0.22, clock - float(c["at"]))
	return smoothstep(0.0, 0.22, clock - float(c["at"])) * (1.0 - smoothstep(float(c["until"]) - 0.35, float(c["until"]), clock))

func _base() -> float:
	return 214.0 if prompt.is_empty() or black > 0.5 else 202.0

func _shade() -> void:
	var h := 0.0
	var dk := 0.0
	for c in [say_c, line_c, hear_c]:
		if _on(c):
			h += mind_rows().size() * 14.0 + 4.0 if c == say_c else even(c["t"], 270).size() * LH + 4.0
			dk = maxf(dk, _fade_of(c))
	dk *= ((0.64 if _on(say_c) else 0.5) if paper.is_empty() else 0.88) * (1.0 - black)          # 흰 종이 위에서는 더 어둡게 받친다
	if dk <= 0.0:
		return
	var top := _base() - h
	grad(Rect2(0, top - 20, 320, 32), Color(0, 0, 0, 0), Color(0, 0, 0, dk))
	dr(Rect2(0, top + 12, 320, 228 - top), Color(0, 0, 0, dk))

func _draw_captions() -> void:
	var y := _base()
	var rows: Array = []
	if _on(say_c):
		_draw_mind(y)
		y -= mind_rows().size() * 14.0 + 4.0
	if _on(line_c):
		rows.append([line_c, even(line_c["t"], 270), 0.92, H("e2e4e6"), line_c["who"]])
	if _on(hear_c):
		rows.append([hear_c, wrapt(hear_c["t"], 330), 0.74, H("b4b6b2"), ""])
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
				tx(0, 0, pre, Color(H("d2b98a"), a), 9, 1.2)
			tx(pw, 0, ls[i][0], Color(c, a), 9, 1.2)
		at()
		busy.append(Rect2(30, y, 260, ls.size() * LH * k))
		y -= 4.0

# 누르면 다음 말로 넘어간다는 표시. 글 끝에 작은 세모가 뜨고, 처음 몇 번은 누르라고 적어 준다
func _draw_next() -> void:
	var c: Dictionary = line_c if line_c.get("wait", false) and _on(line_c) else say_c
	if not c.get("wait", false) or not _on(c):
		return
	var s := clock - float(c["at"]) - 0.45
	if s <= 0.0:
		return
	var a := smoothstep(0.0, 0.3, s) * (0.55 + 0.45 * sin(s * 4.2))
	var ls: Array = even(c["t"], 262, true) if c == say_c else even(c["t"], 270)
	var w: float = fw(MJ, ls[-1], MIND) if c == say_c else float(ls[-1][1]) * 0.92
	if c == line_c and ls.size() == 1:
		w += (tw(c["who"]) + 8.0) * 0.92
	var p := Vector2(166.0 + w / 2, _base() - (7.6 if c == say_c else 8.2) + 0.6 * sin(s * 4.2))
	RenderingServer.canvas_item_add_polygon(G, PackedVector2Array([p, p + Vector2(5.4, 0), p + Vector2(2.7, 3.6)]), PackedColorArray([Color(GOLD, a)]))
	if prompt.is_empty() and ((told < 4 and s > 0.6) or s > 7.0):
		var kw := _keyw("클릭") + 3.0
		var x := 160.0 - (kw + tw("다음 말") * 0.74) / 2
		_keycap(x, 218.6, "클릭")
		at(Vector2(x + kw, 218.4), 0.74)
		tx(0, 0, "다음 말", Color(1, 1, 1, 0.8), 9, 1.2)
		at()

# 마음속 말은 명조로, 이름 없이 쓴다
const MIND := 10.4

func mind_rows() -> Array:
	return even(say_c["t"], 262, true)

func _draw_mind(base: float) -> void:
	var ls := mind_rows()
	var a := _fade_of(say_c)
	var y := base - ls.size() * 14.0
	at()
	for i in ls.size():
		for o in [Vector2(0.5, 0.6), Vector2(-0.3, 0.6), Vector2(0.5, -0.3), Vector2(-0.3, -0.3)]:
			tf(MJ, 160 + o.x, y + 10.6 + i * 14.0 + o.y, ls[i], MIND, Color(0, 0, 0, 0.8 * a), 1)
		tf(MJ, 160, y + 10.6 + i * 14.0, ls[i], MIND, Color(0.95, 0.93, 0.88, a), 1)
	busy.append(Rect2(26, y, 268, ls.size() * 14.0))

func _draw_task() -> void:
	if task.is_empty():
		return
	var s := clock - float(task["at"])
	var a := smoothstep(0.0, 0.5, s) * (1.0 - black)
	var k := lerpf(0.90, 0.76, smoothstep(4.0, 4.6, s))
	var ls := wrapt(task["t"], 150 / k)
	dr(Rect2(10, 10.5, 1.0, 1.0 + ls.size() * LH * k), Color(GOLD, 0.85 * a))
	at(Vector2(14.5, 10.5), k)
	draw_lines(ls, 0, 0, Color(1, 1, 1, a), 1.0)
	at()
	busy.append(Rect2(8, 8, wrap_w(ls) * k + 10, ls.size() * LH * k + 6))

const GOLD := Color(0.93, 0.76, 0.42)
const INK := Color(0.12, 0.13, 0.22)

func _clear(r: Rect2) -> bool:
	for b in busy:
		if b.grow(1.5).intersects(r):
			return false
	return true

func _draw_marks() -> void:
	if label["visible"]:
		busy.append(Rect2(150, 120, 20, 22))
	for m in marks:
		var p: Vector2 = m["at"]
		if not _clear(Rect2(p - Vector2(3, 3), Vector2(6, 6))):
			continue
		var a: float = 0.55 if m.get("far", false) else 0.95
		if m["goal"]:
			var u := fmod(clock * 0.5, 1.0)
			at(p, 0.25)
			var gg := 10.0 + u * 20.0
			rr(Rect2(-gg, -gg, gg * 2, gg * 2), gg, Color(0, 0, 0, 0), 2, Color(GOLD, (1.0 - u) * 0.7 * a))
			rr(Rect2(-8, -8, 16, 16), 8, Color(0, 0, 0, 0.4 * a))
			rr(Rect2(-5, -5, 10, 10), 5, Color(GOLD, a))
		elif not m["on"]:
			at(p, 0.25)
			rr(Rect2(-6, -6, 12, 12), 6, Color(0, 0, 0, 0.35 * a))
			rr(Rect2(-3, -3, 6, 6), 3, Color(1, 1, 1, 0.75 * a))
		at()
	if arrow != 0.0:
		at(Vector2(160 + arrow * (149.0 + 1.6 * sin(clock * 3.0)), 116), 0.7)
		txc(0, -6, "◀" if arrow < 0.0 else "▶", Color(GOLD, 0.75), 9)
		at()
	if dot:
		at(Vector2(160, 120), 0.25)
		rr(Rect2(-5, -5, 10, 10), 5, Color(0, 0, 0, 0.35))
		rr(Rect2(-2.5, -2.5, 5, 5), 2, Color(1, 1, 1, 0.7))
		at()
	if label["visible"]:
		var k := 0.76
		var kw := 11.0
		var w := tw(label["text"]) * k + kw
		var p := Vector2(clampf(160 - w / 2, 6, 314 - w), 131)
		_strip(p.x, p.y + 5.0, w)
		_keycap(p.x, p.y + 0.8, "E")
		at(p + Vector2(kw, 0), k)
		tx(0, 0, label["text"], Color.WHITE, 9, 1.3)
		at()

# 밝은 바닥 위에서도 읽히게 글씨 뒤에 깔리는, 양옆이 흐려지는 어두운 띠
func _strip(x: float, y: float, w: float) -> void:
	at()
	var c := Color(0, 0, 0, 0.62)
	var n := Color(0, 0, 0, 0)
	grad(Rect2(x - 14, y - 6.5, 14, 13), n, c, true)
	dr(Rect2(x, y - 6.5, w, 13), c)
	grad(Rect2(x + w, y - 6.5, 14, 13), c, n, true)

func _draw_prompt() -> void:
	if prompt.is_empty():
		return
	var w := tw(prompt["t"]) * 0.74 + 3
	for key in prompt["keys"]:
		w += _keyw(key) + 2.5
	var x := (160.0 if paper.is_empty() or paper.get("near", 0.0) > 0.5 else 280.0) - w / 2      # 종이 위에 겹치지 않게 옆으로
	_strip(x, 221.2, w)
	for key in prompt["keys"]:
		x += _keycap(x, 217.0, key) + 2.5
	at(Vector2(x + 1, 217.0 - 0.2), 0.74)
	tx(0, 0, prompt["t"], Color.WHITE, 9, 1.2)
	at()
	busy.append(Rect2(x - w, 214, w, 14))

func _keyw(k: String) -> float:
	return maxf(8.0, tw(k, 7) * SM + 5)

func _keycap(x: float, y: float, k: String) -> float:
	var w := _keyw(k)
	at(Vector2(x, y), 0.25)
	rr(Rect2(0, 0, w * 4, 33), 6, Color(0.06, 0.06, 0.07, 0.78), 2, Color(1, 1, 1, 0.6))
	at(Vector2(x + w / 2, y + 1.7), SM)
	txc(0, 0, k, Color.WHITE, 7)
	at()
	return w

# 고를 말: 아래쪽에 한 줄씩 떠오른다. 가리키는 줄만 밝고, 그 앞에 가는 줄이 그어진다 [확정 2026-12-25]
const PICK := 11.2
const PICK_H := 17.5
func _draw_picks() -> void:
	if _pick.is_empty():
		return
	var out := 1.0
	if _pick["off"] >= 0.0:
		out = 1.0 - smoothstep(0.12, 0.45, clock - float(_pick["off"]))
		if out <= 0.0:
			_pick = {}
			return
	var t: Array = _pick["t"]
	var s := clock - float(_pick["at"])
	var n := t.size()
	var y := 196.0 - n * PICK_H
	var w := 0.0
	for x in t:
		w = maxf(w, fw(MJ, x, PICK))
	var x0 := 160.0 - w / 2 + 5.0
	var dk := 0.62 * smoothstep(0.0, 0.4, s) * out
	grad(Rect2(0, y - 34, 320, 30), Color(0, 0, 0, 0), Color(0, 0, 0, dk))
	dr(Rect2(0, y - 4, 320, 244 - y), Color(0, 0, 0, dk))
	for i in n:
		var a := smoothstep(0.0, 0.32, s - 0.10 - 0.11 * i)
		var k: float = smoothstep(0.0, 1.0, _pick["s"][i])
		if _pick["off"] >= 0.0 and i != _pick["i"]:
			a *= 1.0 - smoothstep(0.0, 0.16, clock - float(_pick["off"]))
		a *= out
		var by := y + 11.0 + i * PICK_H
		var px := x0 + 3.0 * k + 3.0 * (1.0 - smoothstep(0.0, 0.32, s - 0.10 - 0.11 * i))
		var c := Color(0.74, 0.72, 0.68).lerp(Color(0.98, 0.95, 0.88), k)
		for o in [Vector2(0.5, 0.6), Vector2(-0.3, 0.6), Vector2(0.5, -0.3), Vector2(-0.3, -0.3)]:
			tf(MJ, px + o.x, by + o.y, t[i], PICK, Color(0, 0, 0, 0.7 * a))
		tf(MJ, px, by, t[i], PICK, Color(c, a * lerpf(0.74, 1.0, k)))
		if k > 0.0:
			dr(Rect2(x0 - 16.0, by - 4.1, 14.0 * k, 0.7), Color(GOLD, 0.9 * a * k))
	if pick_told < 3 and _pick["off"] < 0.0:              # 처음 몇 번만 고르는 법을 적어 준다
		var h := smoothstep(0.0, 0.5, s - 0.7) * 0.72
		at(Vector2(160, 214), 0.68)
		txc(0, 0, "휠로 옮기고 클릭으로 고르기", Color(1, 1, 1, h), 9)
		at()
	busy.append(Rect2(0, y - 8, 320, 240 - y))

# ---------- 쪽지와 꼬리표 ----------
# style: [너비, 높이, 바탕, 글씨 색, 글씨 크기, 줄 간격, 글꼴]
const STYLE := {
	"memo": [188.0, 118.0, Color(0.93, 0.87, 0.52), Color(0.14, 0.15, 0.24), 19.0, 23.0, "pen"],
	"wall": [286.0, 214.0, Color(0.74, 0.72, 0.65), Color(0.12, 0.11, 0.14), 14.5, 18.6, "pen"],
	"book": [190.0, 190.0, Color(0.84, 0.80, 0.68), Color(0.13, 0.13, 0.17), 17.0, 23.0, "pen"],
	"tag": [150.0, 74.0, Color(0.80, 0.68, 0.46), Color(0.16, 0.12, 0.08), 15.0, 20.0, "pen"],
	"job": [168.0, 126.0, Color(0.90, 0.89, 0.84), Color(0.12, 0.12, 0.12), 15.0, 21.0, "mj"],
	"page": [200.0, 200.0, Color(0.87, 0.84, 0.76), Color(0.15, 0.14, 0.13), 11.5, 17.0, "mj"],
}

func _draw_note() -> void:
	var a: float = paper["a"]
	var st: Array = STYLE[paper["style"]]
	var ls: Array = paper["lines"]
	var f: Font = PEN if st[6] == "pen" else MJ
	var w: float = st[0]
	for l in ls:                                                    # 글이 길면 종이도 넓어진다
		w = maxf(w, fw(f, l if l is String else l[0], st[4]) + (34.0 if paper["style"] == "tag" else 28.0))
	var h: float = maxf(st[1], ls.size() * float(st[5]) + 34.0)
	fill(FULL, Color(0.01, 0.01, 0.012, 0.62 * a))
	var o := Vector2(160 - w / 2, 108 - h / 2 + (1.0 - a) * 46.0)
	if h > 210.0:
		o.y = 6.0 + (1.0 - a) * 46.0
	dr(Rect2(o + Vector2(3, 4), Vector2(w, h)), Color(0, 0, 0, 0.35 * a))
	fill(Rect2(o, Vector2(w, h)), Color(st[2], a))
	grad(Rect2(o + Vector2(0, h - 40), Vector2(w, 40)), Color(0.30, 0.24, 0.14, 0.0), Color(0.30, 0.24, 0.14, 0.18 * a))
	if paper["style"] == "tag":
		fill(Rect2(o + Vector2(8, h / 2 - 4), Vector2(8, 8)), Color(0.10, 0.08, 0.06, a))
	if paper["style"] == "book":
		for i in 9:
			dr(Rect2(o.x + 12, o.y + 31 + i * float(st[5]), w - 24, 0.5), Color(0.40, 0.25, 0.20, 0.35 * a))
	var y := o.y + (h - ls.size() * float(st[5])) / 2 + float(st[5]) * 0.74
	if paper["style"] in ["book", "wall", "page"]:
		y = o.y + 12.0 + float(st[5]) * 0.74
	for l in ls:
		var t: String = l if l is String else l[0]
		var c: Color = st[3] if l is String else Color(l[1])
		var x := o.x + (22.0 if paper["style"] == "tag" else 14.0)
		tf(f, x, y, t, st[4], Color(c, a))
		if not l is String and l.size() > 2:                       # 줄을 그은 글
			dr(Rect2(x - 2, y - float(st[4]) * 0.30, fw(f, t, st[4]) + 5, 1.1), Color(0.55, 0.10, 0.08, 0.85 * a))
		y += float(st[5])

# ---------- 계약서 ----------
const TERMS := ["하나. 임차인은 새벽 세 시부터 네 시까지의 시간을 임대인에게 빌려준다.",
	"둘. 그동안 방 안에 있는 것은 모두 방값으로 친다. 임차인은 문 앞에 나와 서고, 돌아보지 않는다.",
	"셋. 네 시에 없어진 것 하나를 장부에 적어 문고리에 건다. 적지 않으면 방을 비운다."]
const STRONG := ["새벽 세 시부터 네 시까지", "임대인에게 빌려준다", "모두 방값으로 친다", "돌아보지 않는다", "없어진 것 하나를 장부에 적어", "방을 비운다"]      # 굵게 쓰고 밑줄
const TERM_K := 1.22                      # 한 조항씩 읽을 때 종이의 크기
const PW := 214.0
const PH := 300.0
const NAME_AT := Vector2(70, 258)         # 종이 안의 이름 칸

# 한 줄을 보통 글씨와 굵은 글씨로 나눈다: [[글, 굵은지], ...]
func _parts(t: String, from: int, n: int) -> Array:
	var out := []
	for i in range(from, from + n):
		var b := false
		for s in STRONG:
			var p := t.find(s)
			b = b or (p >= 0 and i >= p and i < p + String(s).length())
		if out.is_empty() or out[-1][1] != b:
			out.append(["", b])
		out[-1][0] += t[i]
	return out

# 계약서에 쓸 글자를 미리 만들어 둔다. 종이를 들거나 확대할 때 끊기지 않게
func warm_paper() -> void:
	var ts := TextServerManager.get_primary_interface()
	var all := "임대차계약서소재지무상빌라보증금없음월세금오만원특약사항위내용에동의합니다인이름을쓰세요고있는다썼0123456789호. ,"
	for t in TERMS:
		all += t
	var seen := {}
	for c in all:
		seen[c] = true
	var n := 0
	for k in [0.755, TERM_K, 1.55]:
		for q in [[MJ, 9.4], [MJB, 9.4], [MJ, 8.4], [MJB, 15.0], [MJB, 9.0], [MJB, 9.6], [PEN, 19.0]]:
			var f: Font = q[0]
			if k == 1.55 and f == PEN:
				continue
			for r in f.get_rids().slice(0, 1):
				for c in seen:
					var u: int = String(c).unicode_at(0)
					ts.font_render_range(r, Vector2i(int(roundf(float(q[1]) * k * WS)), 0), u, u)
					n += 1
					if n % 24 == 0:
						await get_tree().process_frame

func _draw_paper() -> void:
	if paper.get("kind", "") == "ledger":
		_draw_ledger()
		return
	if paper.get("kind", "") == "note":
		_draw_note()
		return
	var a: float = paper["a"]
	var z: float = paper["zoom"]
	fill(FULL, Color(0.01, 0.01, 0.012, 0.62 * a))
	# 멀리: 종이 전체, 가까이: 이름 칸
	var k := lerpf(0.755, 1.55, z)
	var o0 := Vector2(160 - PW * 0.755 / 2, 6.0 + (1.0 - a) * 60.0)
	var o1 := Vector2(160, 122) - (NAME_AT + Vector2(38, -6)) * 1.55
	var o := o0.lerp(o1, z)
	var fz: float = paper.get("near", 0.0)                 # 특약을 한 줄씩 가까이 본다
	k = lerpf(k, TERM_K, fz)
	o = o.lerp(Vector2(160, 112) - Vector2(PW / 2, 168) * TERM_K, fz)
	at(o, k)
	RK = 0.0
	if (z > 0.0 and z < 1.0) or (fz > 0.0 and fz < 1.0):   # 움직이는 동안은 글자를 한 크기로만 그려 끊기지 않게 한다
		RK = 1.55 if z > 0.0 else TERM_K
	var sh := Color(0, 0, 0, 0.35 * a)
	dr(Rect2(3, 4, PW, PH), sh)
	fill(Rect2(0, 0, PW, PH), Color(0.83, 0.80, 0.71, a))
	grad(Rect2(0, 0, PW, 70), Color(0.40, 0.32, 0.18, 0.16 * a), Color(0.40, 0.32, 0.18, 0.0))
	grad(Rect2(0, PH - 60, PW, 60), Color(0.35, 0.28, 0.16, 0.0), Color(0.35, 0.28, 0.16, 0.20 * a))
	for y in [100.0, 200.0]:           # 접은 자국
		dr(Rect2(0, y, PW, 0.5), Color(0.35, 0.30, 0.2, 0.22 * a))
		dr(Rect2(0, y + 0.5, PW, 0.6), Color(1, 1, 1, 0.20 * a))
	var ik := Color(0.13, 0.12, 0.11, 0.93 * a)
	var x0 := 20.0
	tf(MJB, PW / 2, 31, "임대차 계약서", 15.0, ik, 1)
	dr(Rect2(x0, 40, PW - 40, 0.8), Color(ik, 0.7 * a))
	var rows := [["소재지", "무상빌라 " + String(paper.get("room", "402호"))], ["보증금", "없음"], ["월세", "금 오만 원"]]
	for i in rows.size():
		tf(MJB, x0 + 2, 55 + i * 14.5, rows[i][0], 9.0, ik)
		tf(MJ, x0 + 46, 55 + i * 14.5, rows[i][1], 9.4, ik)
		dr(Rect2(x0, 59.5 + i * 14.5, PW - 40, 0.35), Color(ik, 0.45 * a))
	tf(MJB, x0 + 2, 110, "특약 사항", 9.6, ik)
	var y2 := 125.0
	var mk: String = paper.get("mark", "")
	var ts: Array = paper.get("terms", TERMS)
	for n in ts.size():
		var t: String = ts[n]
		var dim := 1.0 - 0.72 * fz * clampf(absf(float(paper.get("focus", 0.0)) - n), 0.0, 1.0)      # 읽는 조항만 또렷하다
		var from := 0
		for l in fwrap(MJB, t, 9.4, PW - 45):
			var x := x0 + 3
			for p in _parts(t, from, String(l).length()):
				var c := Color(ik, ik.a * dim)
				var w := tf(MJB if p[1] else MJ, x, y2, p[0], 9.4, c)
				if p[1] and mk == "":
					dr(Rect2(x, y2 + 2.6, w, 0.7), Color(INK, 0.8 * a * dim))
				if mk != "" and String(p[0]).contains(mk):              # 다시 읽으니 눈에 들어오는 말
					var b: String = String(p[0]).left(String(p[0]).find(mk))
					dr(Rect2(x + fw(MJB, b, 9.4), y2 + 3.0, fw(MJB, mk, 9.4), 0.9), Color(0.69, 0.13, 0.11, 0.85 * a * float(paper.get("mark_k", 1.0))))
				x += w
			from += String(l).length() + 1
			y2 += 13.2
		y2 += 3.6
	tf(MJ, x0 + 2, 240, "위 내용에 동의합니다.", 8.4, Color(ik, 0.85 * a))
	tf(MJB, x0 + 2, NAME_AT.y, "임차인", 9.4, ik)
	dr(Rect2(NAME_AT.x - 6, NAME_AT.y + 4, 110, 0.5), Color(ik, 0.7 * a))
	tf(MJB, x0 + 2, NAME_AT.y + 21, "임대인", 9.4, ik)
	dr(Rect2(NAME_AT.x - 6, NAME_AT.y + 25, 110, 0.5), Color(ik, 0.7 * a))
	_pressed(a * smoothstep(0.35, 1.0, z), paper.get("press", ""))
	if paper["name"] != "":
		tf(PEN, NAME_AT.x, NAME_AT.y + 1.0, paper["name"], 19.0, Color(INK, a))
	RK = 0.0
	at()
	if paper["write"]:
		# 글 쓰는 칸은 창 해상도로 그린다
		var sz := 19.0 * k
		var p := o0.lerp(o1, z) + (NAME_AT + Vector2(-4.0, -19.5)) * k
		edit.visible = true
		edit.scale = Vector2.ONE / WS
		edit.position = p
		edit.size = Vector2(118 * k, 27 * k) * WS
		edit.add_theme_font_size_override("font_size", int(roundf(sz * WS)))
		edit.add_theme_constant_override("caret_width", int(maxf(1.0, WS * 0.5)))
		if not edit.has_focus():
			edit.grab_focus()
		var ime := DisplayServer.ime_get_text()                # 아직 다 치지 않은 글자
		var now := edit.text + ime
		if now == "":
			tf(FR, 46, 186, "이름을 쓰세요", 8.4, Color(0.13, 0.12, 0.11, 0.62 * a))
		_ink(p + Vector2(4.0, 20.5) * k, now, sz, a)
		_nib(p + Vector2(15.0 * k + fw(PEN, now, 19.0) * k, 22.0 * k), PW * k / 0.21, 0.0)
		if edit.text.strip_edges() != "":
			_btn(Rect2(46, 194, 54, 17), "다 썼다", sign_it, true)

# 쓰고 있는 글씨와 깜박이는 자리표. 글 쓰는 칸은 치는 것만 받고, 글씨는 여기서 종이 위에 바로 쓴다
func _ink(p: Vector2, s: String, size: float, a := 1.0) -> void:
	var w := 0.0
	if s != "":
		w = tf(PEN, p.x, p.y, s, size, Color(INK, a))
	if fmod(clock - _typed, 1.0) < 0.55:
		dr(Rect2(p.x + w + 1.2, p.y - size * 0.72, 0.9, size * 0.86), Color(INK, 0.75 * a))

# 앞 장에 눌러쓴 글씨 자국: 같은 자리에 겹겹이 나 있어 읽을 수 없다
const PRESS := ["ㄴㅣㅇㅅ", "ㅎㅓㄴ", "ㅇㅣㄱㅜ", "ㅈㅡㅎ", "ㅅㅜㅇㅁ", "ㄱㅣㄹㅇ", "ㅁㅏㅈ", "ㅇㅗㄴㅣ", "ㄷㅏㅎ"]

# name이 있으면 자국이 읽힌다. 모두 내 이름이다
func _pressed(a: float, name_ := "") -> void:
	if a <= 0.0:
		return
	if name_ != "":
		for i in 9:
			var q := NAME_AT + Vector2(-8.0 + (i % 3) * 17.0, -20.0 + i * 3.4)
			tf(PEN, q.x + 0.45, q.y + 0.45, name_, 19.0, Color(1.0, 0.98, 0.90, 0.30 * a), 0, -0.05 + 0.013 * i)
			tf(PEN, q.x, q.y, name_, 19.0, Color(0.36, 0.30, 0.20, 0.30 * a), 0, -0.05 + 0.013 * i)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 403
	for i in PRESS.size() * 2:
		var s: String = PRESS[i % PRESS.size()]
		var p := NAME_AT + Vector2(rng.randf_range(-3.0, 9.0), rng.randf_range(-2.2, 3.4))
		var r := rng.randf_range(-0.06, 0.06)
		var sz := rng.randf_range(17.5, 20.5)
		tf(PEN, p.x + 0.45, p.y + 0.45, s, sz, Color(1.0, 0.98, 0.90, 0.20 * a), 0, r)
		tf(PEN, p.x, p.y, s, sz, Color(0.42, 0.36, 0.25, 0.115 * a), 0, r)

func write(on: bool) -> void:
	paper["write"] = on
	if on:
		edit.text = ""
	else:
		edit.release_focus()
		edit.visible = false

func sign_it() -> void:
	var t := edit.text.strip_edges()
	if t != "" and paper.get("typing", false):
		paper["typing"] = false
		edit.release_focus()
		edit.visible = false
		chose.emit(t)
		return
	if t == "" or not paper.get("write", false):
		return
	signed.emit(t)

# ---------- 장부 ----------
signal chose(v: Variant)              # 고른 차례(int), 그만두면 -1, 직접 쓰면 글(String)

# rows: [{d 날, t 물건, k 쓴 만큼, s 도장, sk 도장이 찍힌 만큼}]. 맨 아래 '직접 쓰기'는 늘 비어 있다
func _draw_ledger() -> void:
	var a: float = paper["a"]
	fill(FULL, Color(0.01, 0.01, 0.012, 0.62 * a))
	var k := 0.755
	var x0 := (160.0 if paper.get("opts", []).is_empty() else 136.0) - PW * k / 2
	at(Vector2(x0, 6.0 + (1.0 - a) * 60.0), k)
	dr(Rect2(-1, 5, PW + 8, PH + 1), Color(0, 0, 0, 0.35 * a))
	fill(Rect2(-6, -3, PW + 10, PH + 6), Color(0.16, 0.105, 0.09, a))
	fill(Rect2(0, 0, PW, PH), Color(0.85, 0.81, 0.70, a))
	grad(Rect2(0, 0, 26, PH), Color(0.22, 0.15, 0.08, 0.34 * a), Color(0.22, 0.15, 0.08, 0.0), true)
	grad(Rect2(0, PH - 60, PW, 60), Color(0.35, 0.28, 0.16, 0.0), Color(0.35, 0.28, 0.16, 0.20 * a))
	var rd := Color(0.36, 0.17, 0.14, 0.95 * a)
	var ln := Color(0.47, 0.24, 0.20, 0.50 * a)
	tf(MJB, PW / 2 + 4, 28, "없어진 것", 14.0, rd, 1)
	tf(MJ, 38, 50, "날", 9.0, rd, 1)
	tf(MJ, 134, 50, "물건", 9.0, rd, 1)
	dr(Rect2(64, 40, 0.6, 214), ln)
	for i in 8:
		dr(Rect2(14, 57 + i * 28.0, PW - 28, 0.6), ln)
	if paper.get("lit", false):                      # 다른 결말을 한 번 본 뒤에는 이 줄이 눈에 들어온다
		var q := 0.5 + 0.5 * sin(clock * 2.6)
		dr(Rect2(12, 263, PW - 24, 25), Color(0.98, 0.93, 0.74, (0.30 + 0.30 * q) * a))
		tf(MJB, 16, 281, "직접 쓰기", 9.4, rd)
		dr(Rect2(64, 283.6, PW - 80, 1.2), Color(rd, (0.65 + 0.35 * q) * a))
	else:
		tf(MJ, 16, 281, "직접 쓰기", 9.0, Color(rd, 0.8 * a))
		dr(Rect2(64, 284, PW - 80, 0.6), ln)
	if paper.has("own_t"):
		var ot: String = paper["own_t"]
		var done_ := ot.left(ceili(ot.length() * float(paper["own_k"])))
		tf(PEN, 74, 280, done_, 18.0, Color(INK, a))
		if float(paper["own_k"]) > 0.0 and float(paper["own_k"]) < 1.0:
			_nib(O + Vector2(76.0 + fw(PEN, done_, 18.0), 279.0) * K, PW * K / 0.16, 1.0)
		if float(paper.get("own_sk", 0.0)) > 0.0:
			_stamp(Vector2(171, 273.5), "모자람.", a * float(paper["own_sk"]), 1)
	var rows: Array = (paper["rows"] as Array).slice(-7)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var y := 78.0 + i * 28.0
		var full: String = r["t"]
		if r["d"] != "":
			tf(PEN, 38, y, r["d"], 17.0, Color(INK, a), 1)
		var now_ := full.left(ceili(full.length() * float(r["k"])))
		tf(PEN, 74, y, now_, 18.0, Color(INK, a))
		if (float(r["k"]) > 0.0 and float(r["k"]) < 1.0) or r.get("pen", false):
			_nib(O + Vector2(76.0 + fw(PEN, now_, 18.0), y - 1.0) * K, PW * K / 0.16, 1.0 if float(r["k"]) < 1.0 else 0.0)
		if float(r["sk"]) > 0.0:
			_stamp(Vector2(171, y - 6.5), r["s"], a * float(r["sk"]), i)
	at()
	if paper.get("choose", false):
		var ops: Array = paper["opts"]
		var y1 := 107.0 - ops.size() * 11.5
		for i in ops.size():
			_btn(Rect2(222, y1, 90, 18), ops[i][0], func(): chose.emit(i), true)
			y1 += 23.0
		_btn(Rect2(222, y1, 90, 18), paper.get("quit", "그만두기"), func(): chose.emit(-1))
		if paper.get("own", false):                 # 맨 아랫줄에 직접 쓴다 (일곱째 밤). 알려 주지는 않는다
			var r := Rect2(x0 + 12 * k, 6.0 + 264 * k, (PW - 24) * k, 26 * k)
			if not paper.get("typing", false):
				if r.has_point(get_viewport().get_mouse_position()):
					dr(Rect2(x0 + 64 * k, 6.0 + 284 * k, (PW - 80) * k, 1.0), Color(0.36, 0.17, 0.14, 0.9))
				hit(r, func(): edit.text = ""; paper["typing"] = true)
			else:
				edit.visible = true
				edit.scale = Vector2.ONE / WS
				edit.position = Vector2(x0 + 70 * k, 6.0 + 262 * k)
				edit.size = Vector2(134 * k, 25 * k) * WS
				edit.add_theme_font_size_override("font_size", int(roundf(18.0 * k * WS)))
				if not edit.has_focus():
					edit.grab_focus()
				var now := edit.text + DisplayServer.ime_get_text()
				_ink(edit.position + Vector2(4.0, 19.0) * k, now, 18.0 * k)
				_nib(edit.position + Vector2(13.0 * k + fw(PEN, now, 18.0) * k, 20.0 * k), PW * k / 0.16, 0.0)
				if edit.text.strip_edges() != "":
					_btn(Rect2(222, 150, 90, 18), "다 썼다", sign_it, true)

func _nib(p: Vector2, per_m: float, mv: float) -> void:
	nib = p
	nib_k = per_m
	nib_move = maxf(mv, 1.0 - smoothstep(0.0, 0.25, clock - _typed)) if mv < 1.0 else mv

var _typed := -9.0

func _stamp(p: Vector2, s: String, a: float, i: int) -> void:
	var c := Color(0.69, 0.13, 0.11, 0.86 * a)
	var rot := -0.16 + 0.05 * (i % 3)
	var w := fw(MJB, s, 13.0) + 9.0
	var ux := Vector2(cos(rot), sin(rot))
	var uy := Vector2(-sin(rot), cos(rot))
	var q := []
	for e in [[-w / 2, -9.0], [w / 2, -9.0], [w / 2, 9.0], [-w / 2, 9.0], [-w / 2, -9.0]]:
		q.append(p + ux * e[0] + uy * e[1])
	for j in 4:
		RenderingServer.canvas_item_add_line(G, q[j], q[j + 1], c, 1.5, true)
	var o := p - ux * (w / 2 - 4.5) + uy * 4.6
	tf(MJB, o.x, o.y, s, 13.0, c, 0, rot)

# ---------- 눌러서 고르는 것 ----------
func click(p: Vector2) -> bool:
	for i in range(hits.size() - 1, -1, -1):
		if (hits[i][0] as Rect2).has_point(p):
			(hits[i][1] as Callable).call()
			return true
	return false

func over_button(p: Vector2) -> bool:
	return hits.any(func(h): return (h[0] as Rect2).has_point(p))

# 누르는 글: 상자 없이 명조로 쓰고, 가리키면 밝아지며 밑에 금색 줄이 그어진다
const BTN := 10.4
func _btn(r: Rect2, s: String, cb: Callable, main := false) -> void:
	var on := r.has_point(get_viewport().get_mouse_position())
	var w := fw(MJ, s, BTN)
	var x := r.get_center().x - w / 2
	var y := r.get_center().y + 3.3
	for o in [Vector2(0.5, 0.6), Vector2(-0.3, 0.6), Vector2(0.5, -0.3), Vector2(-0.3, -0.3)]:
		tf(MJ, x + o.x, y + o.y, s, BTN, Color(0, 0, 0, 0.7))
	tf(MJ, x, y, s, BTN, Color(0.98, 0.95, 0.88) if on else (Color(0.90, 0.87, 0.80) if main else Color(0.72, 0.70, 0.66)))
	if on or main:
		dr(Rect2(x, y + 3.4, w, 0.7), Color(GOLD, 0.95 if on else 0.38))
	hit(r, cb)

func _menu(y: float, s: String, cb: Callable) -> void:
	var r := Rect2(22, y, 84, 17)
	var on := r.has_point(get_viewport().get_mouse_position())
	if on:
		dr(Rect2(24, y + 4.4, 1.0, 8.6), GOLD)
	at(Vector2(30, y + 3.4), 0.96)
	tx(0, 0, s, Color.WHITE if on else Color(1, 1, 1, 0.72), 9, 1.2)
	at()
	hit(r, cb)

func _draw_title() -> void:
	grad(Rect2(0, 0, 200, 240), Color(0, 0, 0.0, 0.80), Color(0, 0, 0, 0.0), true)
	grad(Rect2(0, 170, 320, 70), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.6))
	if page == 1:
		_draw_before()
		return
	if page == 2:
		_draw_options(false)
		return
	if page == 3:
		_draw_credits()
		return
	tf(MJB, 26, 104, "세", 62.0, Color(0.90, 0.88, 0.84))
	var menu: Array = []
	if slots.has("auto"):
		menu.append(["이어 하기", started.emit.bind("auto")])
	menu.append(["처음부터" if slots.has("auto") else "시작", func(): page = 1])
	menu.append(["설정", func(): page = 2])
	menu.append(["도움 준 것들", func(): page = 3])
	menu.append(["끝내기", quit])
	var y := 214.0 - menu.size() * 18.0
	for m in menu:
		_menu(y, m[0], m[1])
		y += 18.0

# 시작하기 전에: 한 줄에 하나씩, 왼쪽에 무엇에 대한 말인지 적는다
const BEFORE := [
	["놀라는 장면", "갑자기 큰 소리가 나거나 깜짝 놀라게 하는 장면이 있습니다. 심장이 약하신 분, 임산부, 노약자는 플레이를 삼가 주세요."],
	["깜빡이는 빛", "빛이 깜빡이는 장면이 있습니다. 광과민성 발작을 겪은 적이 있으신 분은 주의해 주세요."],
	["다루는 이야기", "사람이 사라지는 일과 가족을 잃은 사람이 나옵니다. 때리거나 피가 나는 장면은 없습니다."],
	["권하는 환경", "어두운 방에서 이어폰을 끼고 하시는 것을 권합니다. 몸이 불편하면 바로 멈추고 쉬세요."],
]

func _draw_before() -> void:
	fill(FULL, Color(0.012, 0.012, 0.014, 1.0))
	tf(MJB, 160, 29, "이 게임은 공포 게임입니다", 15.0, Color(0.93, 0.91, 0.87), 1)
	dr(Rect2(38, 38, 244, 0.5), Color(1, 1, 1, 0.22))
	var y := 47.0
	for r in BEFORE:
		at(Vector2(38, y), 0.86)
		tx(0, 0, r[0], GOLD, 11)
		var ls := wrapt(r[1], 204)
		draw_lines(ls, 82, 0.6, H("d9d8d2"))
		at()
		y += ls.size() * LH * 0.86 + 8.5
	dr(Rect2(38, y - 1.0, 244, 0.5), Color(1, 1, 1, 0.22))
	at(Vector2(160, y + 4.6), 0.70)
	txc(0, 0, "놀라는 장면은 설정에서 약하게 바꿀 수 있습니다.", H("a4a49e"))
	at()
	y = 214.0
	_btn(Rect2(92, y, 74, 18), "시작하기", started.emit.bind(""), true)
	_btn(Rect2(172, y, 56, 18), "뒤로", back)
	if slots.has("auto"):
		at(Vector2(160, y - 9.0), SM)
		txc(0, 0, "'이어 하기'의 기록은 지워집니다", H("c9a27a"), 7)
		at()

const CREDITS := [
	["효과음", "Red Library, SSE Library (USC, Sunset Editorial)", "The Designer's Choice (Nicholas A. Judy)", "various-sound-effects (Auldhame)"],
	["목소리", "Supertonic 3 (수퍼톤). AI 음성입니다"],
	["사람 모델", "VRoid 견본 모델 (pixiv)", "Microsoft Rocketbox 아바타 (움직임)"],
	["글꼴", "IBM Plex Sans KR, 나눔명조, 나눔손글씨 펜"],
	["엔진", "Godot Engine"],
]

func _draw_credits() -> void:
	fill(FULL, Color(0.012, 0.012, 0.014, 1.0))
	tf(MJB, 160, 30, "도움 준 것들", 14.0, Color(0.93, 0.91, 0.87), 1)
	var y := 46.0
	for r in CREDITS:
		at(Vector2(38, y), 0.80)
		tx(0, 0, r[0], GOLD, 11)
		for i in range(1, r.size()):
			tx(70, (i - 1) * 13.0 + 0.6, r[i], H("d9d8d2"))
		at()
		y += (r.size() - 1) * 13.0 * 0.80 + 8.0
	at(Vector2(38, y + 2.0), 0.68)
	draw_lines(wrapt("자세한 출처와 이용 조건은 게임과 함께 든 글에 적어 두었습니다.", 350), 0, 0, H("a4a49e"))
	at()
	_btn(Rect2(132, 214, 56, 18), "뒤로", back, true)

func _draw_options(in_game: bool) -> void:
	fill(FULL, Color(0.0, 0.0, 0.0, 0.84))
	tf(MJB, 62, 28, "잠깐 멈춤" if in_game else "설정", 14.0, Color(0.92, 0.90, 0.86))
	var y := 38.0
	if in_game:
		_btn(Rect2(62, y, 196, 17), "계속하기", back, true)
		y += 23.0
	for r in [["전체 소리", "all"], ["말소리", "voice"], ["효과음", "fx"], ["화면 밝기", "bright"], ["마우스 빠르기", "sens"]]:
		_name(y, r[0])
		_bar(y, r[1])
		y += 15.5
	for r in [["소리 자막", "captions"], ["놀라는 장면 줄이기", "soft"]]:
		_name(y, r[0])
		_btn(Rect2(150, y, 108, 14.5), "켜짐" if get(r[1]) else "꺼짐", _flip.bind(r[1]))
		y += 17.5
	y += 4.0
	var keys := [["W A S D", "걷기"], ["Shift", "달리기"], ["마우스", "둘러보기"], ["E, 클릭", "누르기, 말 넘기기"], ["Esc", "잠깐 멈춤"], ["F11", "전체 화면"]]
	at(Vector2(62, y), 0.70)
	for i in keys.size():
		var o := Vector2(144.0 * (i % 2), (i / 2) * 14.0)
		tx(o.x, o.y, keys[i][0], GOLD)
		tx(o.x + 48, o.y, keys[i][1], H("c0c0ba"))
	at()
	y = 214.0
	if in_game:
		_btn(Rect2(62, y, 96, 17), "처음 화면으로", func(): to_title.emit())
		_btn(Rect2(162, y, 96, 17), "끝내기", quit)
	else:
		_btn(Rect2(62, y, 48, 17), "뒤로", back, true)

func _name(y: float, s: String) -> void:
	at(Vector2(62, y + 2.4), 0.82)
	tx(0, 0, s, H("d6d6d0"))
	at()

# 끌어서 맞추는 막대
var drag := ""
func value(k: String) -> float:
	match k:
		"bright": return bright
		"sens": return clampf(log(maxf(sens, 0.25) / 0.25) / log(12.0), 0.0, 1.0)
	return vol[k]

func set_value(k: String, v: float) -> void:
	v = clampf(snappedf(v, 0.05), 0.0, 1.0)
	match k:
		"bright": bright = v
		"sens": sens = snappedf(0.25 * pow(12.0, v), 0.01)
		_: vol[k] = v
	changed.emit()

const BAR := Rect2(150, 0, 84, 12)
func _bar(y: float, k: String) -> void:
	var r := Rect2(BAR.position.x, y + 1.0, BAR.size.x, BAR.size.y)
	var m := get_viewport().get_mouse_position()
	if drag == k:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			set_value(k, (m.x - r.position.x) / r.size.x)
		else:
			drag = ""
			_save_settings()
	var v := value(k)
	var on := drag == k or r.has_point(m)
	var cy := r.get_center().y
	rr(Rect2(r.position.x, cy - 1.2, r.size.x, 2.4), 1, Color(1, 1, 1, 0.20))
	rr(Rect2(r.position.x, cy - 1.2, r.size.x * v, 2.4), 1, Color(GOLD, 1.0 if on else 0.8))
	rr(Rect2(r.position.x + r.size.x * v - 2.0, cy - 4.0, 4.0, 8.0), 1, Color(1, 1, 1) if on else Color(0.88, 0.86, 0.80))
	at(Vector2(238, y + 2.4), 0.78)
	tx(0, 0, str(roundi(v * 100.0)) if k != "sens" else "%.1f" % sens, H("a8a8a2"))
	at()
	hit(r.grow(1.5), func():
		drag = k
		set_value(k, (get_viewport().get_mouse_position().x - r.position.x) / r.size.x))

# 화면 밝기를 셰이더에 줄 값으로
func lift() -> float:
	return lerpf(0.80, 1.44, bright)

signal to_title

func _draw_pause() -> void:
	_draw_options(true)

func back() -> void:
	if title:
		page = 0
	elif pause:
		pause = false

var settings := "user://settings.cfg"      # 점검할 때는 비워서 읽지도 쓰지도 않는다

func load_settings() -> void:
	var cf := ConfigFile.new()
	if settings != "" and cf.load(settings) == OK:
		sens = clampf(float(cf.get_value("mouse", "sens", 1.0)), 0.2, 3.0)
		captions = bool(cf.get_value("sound", "captions", true))
		soft = bool(cf.get_value("scene", "soft", false))
		for k in vol:
			vol[k] = clampf(float(cf.get_value("sound", k, 1.0)), 0.0, 1.0)
		bright = clampf(float(cf.get_value("scene", "bright", 0.5)), 0.0, 1.0)

func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("mouse", "sens", sens)
	cf.set_value("sound", "captions", captions)
	cf.set_value("scene", "soft", soft)
	for k in vol:
		cf.set_value("sound", k, vol[k])
	cf.set_value("scene", "bright", bright)
	if settings != "":
		cf.save(settings)

func _flip(k: String) -> void:
	set(k, not get(k))
	_save_settings()

func quit() -> void:
	get_tree().quit()
