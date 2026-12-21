# 「1」 손에 드는 두 휴대폰(언니 것, 초아 것)과 초아의 수첩.
# 방과 같은 320×240 화면에 갈무리 도트 글꼴로 직접 그린다. 그린 뒤 방과 같은 15비트 색, 디더링을 거친다.
# 모든 버튼은 그릴 때 hits에 자리를 남기고, 클릭은 그 자리로 찾는다(웹 프로토타입과 같은 방식).
#
# 읽기 쉽게 하려고 지키는 것 (2판):
# - 글씨 크기는 세 단계. 제목·이름 12px(Galmuri11), 본문 10px(Galmuri9), 시각·표시 8px(Galmuri7).
# - 본문 줄 간격 13px(글자 10 + 3), 말풍선 안 여백 가로 5 · 세로 3, 다른 사람 말 사이 7px.
# - 글씨 뒤에는 반투명이 아닌 꽉 찬 색만 깐다(반투명은 디더링 잡음이 생겨 글씨가 지글거린다).
# - 한 번에 보이는 글을 줄인다: 오른쪽 칸에는 지금 생각 하나만. 지난 생각은 수첩에.
class_name PhoneUI
extends Control

signal put_down

var S: Story
var F7: Font
var F9: Font
var F11: Font
var F11B: Font

# ---------- 색 (15비트에 딱 맞는 값만 쓴다: 0~31) ----------
static func C(r: int, g: int, b: int, a := 1.0) -> Color:
	return Color(r / 31.0, g / 31.0, b / 31.0, a)

var TH := {
	"unni": {"body": C(3, 3, 4), "edge": C(9, 10, 11), "bg": C(3, 4, 6), "head": C(5, 6, 9),
		"text": C(29, 30, 30), "dim": C(15, 17, 20), "them": C(8, 10, 13), "them_t": C(29, 30, 30),
		"me": C(4, 14, 13), "me_t": C(30, 31, 30), "acc": C(6, 19, 17), "acc_t": C(31, 31, 31), "line": C(7, 9, 12),
		"pick": C(31, 26, 8), "got": C(10, 9, 3)},
	"choa": {"body": C(26, 19, 20), "edge": C(31, 26, 26), "bg": C(29, 28, 26), "head": C(31, 30, 28),
		"text": C(4, 5, 6), "dim": C(13, 13, 13), "them": C(31, 31, 31), "them_t": C(4, 5, 6),
		"me": C(31, 26, 12), "me_t": C(6, 5, 2), "acc": C(24, 11, 13), "acc_t": C(31, 31, 31), "line": C(24, 23, 21),
		"pick": C(23, 12, 2), "got": C(31, 27, 14)},
}
const YELLOW := Color(31 / 31.0, 26 / 31.0, 4 / 31.0)
const RED := Color(28 / 31.0, 7 / 31.0, 6 / 31.0)
const PAPER := Color(29 / 31.0, 27 / 31.0, 22 / 31.0)
const PAPER2 := Color(25 / 31.0, 23 / 31.0, 18 / 31.0)
const INK := Color(5 / 31.0, 5 / 31.0, 6 / 31.0)
const INK_DIM := Color(14 / 31.0, 13 / 31.0, 11 / 31.0)
const PANEL := Color(2 / 31.0, 2 / 31.0, 3 / 31.0)
const PANEL_T := Color(30 / 31.0, 29 / 31.0, 26 / 31.0)

# ---------- 자리 ----------
const PX := 6.0          # 휴대폰 몸체 왼쪽
const PW := 200.0        # 몸체 너비
const SX := 11.0         # 화면 왼쪽
const SW := 190.0        # 화면 너비 (본문 한 줄 13자 안팎)
const SIDE := 214.0      # 오른쪽 칸
const SIDE_W := 102.0
const LH := 13.0         # 본문 줄 간격
const BAR := 9.0         # 상태 표시줄
const HEAD := 18.0       # 머리줄

# ---------- 도트 아이콘 ----------
const IC_BACK := ["...#", "..#.", ".#..", "#...", ".#..", "..#.", "...#"]
const IC_CHAT := ["..########..", ".##########.", "############", "############", "############", "############", ".##########.", "..########..", "..##........", "..#........."]
const IC_SMS := ["############", "##........##", "#.#......#.#", "#..#....#..#", "#...#..#...#", "#....##....#", "#..........#", "############"]
const IC_CALL := ["##..........", "###.........", "###.........", ".##.........", ".##.........", "..##........", "..###.......", "...###..##..", "....#######.", ".....######.", ".......###.."]
const IC_PHOTO := ["############", "#..........#", "#.##.......#", "#.##.......#", "#......#...#", "#.....###..#", "#..#.#####.#", "#.#########.", "############"]
const IC_GEAR := ["....##....", ".#.####.#.", "..######..", ".###..###.", "###....###", "###....###", ".###..###.", "..######..", ".#.####.#.", "....##...."]
const IC_LOCK := ["..###..", ".#...#.", ".#...#.", "#######", "###.###", "###.###", "#######"]
const IC_LAPTOP := ["..########..", "..#......#..", "..#......#..", "..#......#..", "..########..", "############"]
const IC_PC := ["##########", "#........#", "#........#", "#........#", "##########", "....##....", "..######.."]
const IC_MOBILE := ["#####", "#...#", "#...#", "#...#", "#...#", "##.##", "#####"]
const IC_DEL := [".###.", "#..##", "#.#.#", "##..#", ".###."]
const IC_DOWN := ["#.......#", ".#.....#.", "..#...#..", "...#.#...", "....#...."]
const IC_BOOK := ["#########", "#.......#", "#.#####.#", "#.......#", "#.####..#", "#.......#", "#.#####.#", "#.......#", "#########"]
const IC_PHONE := ["######", "#....#", "#....#", "#....#", "#....#", "#....#", "######", "##..##", "######"]

# ---------- 상태 ----------
var hits: Array = []          # [Rect2, Callable]
var up := ""                  # 손에 든 휴대폰: "" | unni | choa
var rise := 0.0               # 올리는 동작 0..1
var have_unni := false
var unlocked := false
var book := false
var book_tab := 0
var book_scroll := 0.0
var book_max := 0.0
var nav := {
	"unni": {"view": "lock", "chat": "", "scroll": 0.0, "max": 0.0, "cmp": {}},
	"choa": {"view": "chats", "chat": "", "scroll": 0.0, "max": 0.0, "cmp": {}},
}
var confirm := ""
var toast := {}               # {t, until}
var banner := {}              # {phone, chat, who, text, until}
var thought_until := 0.0
var clock := 0.0
var _regions := {}            # 휠로 굴릴 자리: 이름 → Rect2
var _last_up := "choa"

func setup(story: Story, f7: Font, f9: Font, f11: Font, f11b: Font) -> void:
	S = story
	F7 = f7
	F9 = f9
	F11 = f11
	F11B = f11b
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	S.changed.connect(queue_redraw)
	S.thought.connect(_on_thought)
	S.flashed.connect(_on_flash)
	S.notified.connect(_on_notify)

func blocking() -> bool:
	return up != "" or book

func _process(delta: float) -> void:
	clock += delta
	var target := 1.0 if up != "" else 0.0
	if rise != target:
		rise = move_toward(rise, target, delta / 0.18)
	queue_redraw()

# ---------- 그리기 도구 ----------
func fill(r: Rect2, c: Color) -> void:
	draw_rect(Rect2(r.position.round(), r.size.round()), c)

# 픽셀 둥근 사각형
func rr(r: Rect2, rad: int, c: Color) -> void:
	var x := roundf(r.position.x)
	var y := roundf(r.position.y)
	var w := roundf(r.size.x)
	var h := roundf(r.size.y)
	rad = mini(rad, int(minf(w, h) / 2))
	for i in rad:
		var ins := rad - int(round(sqrt(float(rad * rad) - pow(rad - i - 0.5, 2))))
		draw_rect(Rect2(x + ins, y + i, w - ins * 2, 1), c)
		draw_rect(Rect2(x + ins, y + h - 1 - i, w - ins * 2, 1), c)
	draw_rect(Rect2(x, y + rad, w, h - rad * 2), c)

func frame(r: Rect2, c: Color) -> void:
	var x := roundf(r.position.x)
	var y := roundf(r.position.y)
	draw_rect(Rect2(x + 1, y, r.size.x - 2, 1), c)
	draw_rect(Rect2(x + 1, y + r.size.y - 1, r.size.x - 2, 1), c)
	draw_rect(Rect2(x, y + 1, 1, r.size.y - 2), c)
	draw_rect(Rect2(x + r.size.x - 1, y + 1, 1, r.size.y - 2), c)

# 글씨: k = 7(8px 작은 글씨), 9(10px 본문), 11(12px 제목), 12(12px 굵게), 24(큰 시계)
func _font(k: int) -> Font:
	match k:
		7: return F7
		11, 24: return F11
		12: return F11B
	return F9

func _size(k: int) -> int:
	return {7: 8, 9: 10, 11: 12, 12: 12, 24: 24}[k]

func tx(x: float, y: float, s: String, c: Color, k := 9) -> void:
	var f := _font(k)
	var sz := _size(k)
	draw_string(f, Vector2(roundf(x), roundf(y) + f.get_ascent(sz)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func tw(s: String, k := 9) -> float:
	return _font(k).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, _size(k)).x

# 글씨에 검은 테를 둘러 방 위에 올린다
func tx_out(x: float, y: float, s: String, c: Color, k := 11) -> void:
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		tx(x + o.x, y + o.y, s, Color.BLACK, k)
	tx(x, y, s, c, k)

func clip(s: String, w: float, k := 9) -> String:
	if tw(s, k) <= w:
		return s
	while s.length() > 0 and tw(s + "…", k) > w:
		s = s.substr(0, s.length() - 1)
	return s + "…"

func icon(rows: Array, x: float, y: float, c: Color) -> void:
	for j in rows.size():
		var row: String = rows[j]
		for i in row.length():
			if row[i] == "#":
				draw_rect(Rect2(roundf(x) + i, roundf(y) + j, 1, 1), c)

func badge(x: float, y: float, n: int) -> void:
	var s := str(n)
	var w := tw(s, 7) + 5
	rr(Rect2(x - w, y, w, 10), 3, RED)
	tx(x - w + 3, y + 1, s, Color.WHITE, 7)

func hit(r: Rect2, cb: Callable, region := Rect2(0, 0, 320, 240)) -> void:
	var rr2 := r.intersection(region)
	if rr2.size.x > 0 and rr2.size.y > 0:
		hits.append([rr2, cb])

# ---------- 글 줄바꿈: [[id|글자]]를 알아보고, 어절 단위로 자른다 ----------
static func runs_of(s: String) -> Array:
	var out: Array = []
	var i := 0
	while i < s.length():
		var a := s.find("[[", i)
		if a < 0:
			out.append([s.substr(i), ""])
			break
		if a > i:
			out.append([s.substr(i, a - i), ""])
		var b := s.find("]]", a)
		var inner := s.substr(a + 2, b - a - 2).split("|")
		out.append([inner[1], inner[0]])
		i = b + 2
	return out

static func plain(s: String) -> String:
	var o := ""
	for r in runs_of(s):
		o += r[0]
	return o

func cw(ch: String) -> float:
	return F9.get_char_size(ch.unicode_at(0), 10).x

# 줄마다 [[글자, id], ...] 와 너비
func wrapt(s: String, maxw: float) -> Array:
	var chars: Array = []
	for r in runs_of(s):
		var t: String = r[0]
		for k in t.length():
			chars.append([t[k], r[1]])
	var lines: Array = []
	var cur: Array = []
	var w := 0.0
	var last_sp := -1
	for c in chars:
		var cwid := cw(c[0])
		if w + cwid > maxw and cur.size() > 0:
			if last_sp > 0 and c[0] != " ":
				var rest := cur.slice(last_sp + 1)
				lines.append(cur.slice(0, last_sp))
				cur = rest
			else:
				lines.append(cur)
				cur = []
			w = 0.0
			for x in cur:
				w += cw(x[0])
			last_sp = -1
			if c[0] == " " and cur.is_empty():
				continue
		if c[0] == " ":
			last_sp = cur.size()
		cur.append(c)
		w += cwid
	if cur.size():
		lines.append(cur)
	var out: Array = []
	for ln in lines:
		var segs: Array = []
		var lw := 0.0
		for c in ln:
			lw += cw(c[0])
			if segs.size() and segs[-1][1] == c[1]:
				segs[-1][0] += c[0]
			else:
				segs.append([c[0], c[1]])
		out.append([segs, lw])
	return out

func wrap_w(lines: Array) -> float:
	var m := 0.0
	for l in lines:
		m = maxf(m, l[1])
	return m

# 줄 묶음을 그린다. 밑줄 친 말은 누르면 수첩에 적힌다.
func draw_lines(lines: Array, x: float, y: float, c: Color, th: Dictionary, region := Rect2(0, 0, 320, 240)) -> void:
	for li in lines.size():
		var xx := x
		var yy := y + li * LH
		for seg in lines[li][0]:
			var s: String = seg[0]
			var id: String = seg[1]
			var w := tw(s)
			if id != "":
				var have: bool = S.got.has(id)
				if have:
					fill(Rect2(xx - 1, yy - 1, w + 2, 12), th["got"])
				for k in int(w):
					if have or k % 2 == 0:
						draw_rect(Rect2(xx + k, yy + 11, 1, 1), th["pick"])
				hit(Rect2(xx - 2, yy - 2, w + 4, LH + 1), S.collect.bind(id), region)
			tx(xx, yy, s, c)
			xx += w

# ---------- 전체 ----------
func _draw() -> void:
	hits.clear()
	_regions.clear()
	if rise > 0.0:
		fill(Rect2(0, 0, 320, 240), Color(0, 0, 0, 0.82 * rise))
		var ph := up if up != "" else _last_up
		var e := 1.0 - pow(1.0 - rise, 3.0)
		_draw_phone(ph, roundf((1.0 - e) * 250.0))
		if up != "":
			_draw_side()
	else:
		_draw_hud()
	if book:
		_draw_book()
	_draw_toast()

# 꽉 찬 상자에 글 (방 위에 올리는 글은 모두 이걸로)
func note(x: float, y: float, w: float, text: String, c: Color, pad := 5.0) -> float:
	var lines := wrapt(text, w - pad * 2)
	var h := lines.size() * LH + pad + 1
	rr(Rect2(x, y, w, h), 2, PANEL)
	draw_lines(lines, x + pad, y + pad * 0.5 + 1, c, TH["unni"])
	return h

# ---------- 방에 있을 때의 화면 ----------
func _draw_hud() -> void:
	tx_out(6, 5, S.now(), C(30, 30, 29), 11)
	# 오른쪽 아래: 휴대폰들과 수첩
	var items: Array = []
	if have_unni:
		items.append("unni")
	items.append("choa")
	items.append("book")
	var x := 316.0 - items.size() * 19.0
	for it in items:
		var r := Rect2(x, 212, 16, 24)
		if it == "book":
			rr(Rect2(x + 1, 215, 14, 19), 1, C(20, 15, 9))
			fill(Rect2(x + 3, 217, 10, 15), PAPER)
			for k in 3:
				fill(Rect2(x + 5, 220 + k * 3, 6 - (2 if k == 2 else 0), 1), INK_DIM)
			hit(r, _open_book)
		else:
			var th: Dictionary = TH[it]
			var n := S.unread_all(it)
			var shake := 0.0
			if banner.get("phone", "") == it and clock < banner.get("until", 0.0) - 3.0:
				shake = 1.0 if int(clock * 20) % 2 == 0 else -1.0
			rr(Rect2(x + 1 + shake, 212, 14, 23), 2, th["body"])
			fill(Rect2(x + 3 + shake, 215, 10, 16), th["acc"] if n > 0 else C(6, 8, 10))
			if n > 0:
				badge(x + 18, 208, n)
			hit(r, open.bind(it, ""))
		x += 19.0
	# 알림
	if not banner.is_empty() and clock < banner["until"]:
		var r := Rect2(70, 5, 180, 27)
		rr(r, 3, PANEL)
		var who := "초아 폰" if banner["phone"] == "choa" else "언니 폰"
		tx(r.position.x + 6, r.position.y + 4, who + " · " + banner["who"], C(17, 19, 22), 7)
		tx(r.position.x + 6, r.position.y + 14, clip(banner["text"], 168), C(30, 30, 30))
		var bp: String = banner["phone"]
		var bc: String = banner["chat"]
		if bp == "choa" or have_unni:
			hit(r, open.bind(bp, bc))
	# 초아의 생각 (자막처럼)
	if clock < thought_until and S.thoughts.size():
		var t: String = S.thoughts[-1]["t"]
		var lines := wrapt(t, 276)
		var h := lines.size() * LH + 7
		var y := 207 - h
		rr(Rect2(16, y, 288, h), 2, PANEL)
		draw_lines(lines, 160 - wrap_w(lines) / 2, y + 4, PANEL_T, TH["unni"])

func _draw_toast() -> void:
	if toast.is_empty() or clock > toast["until"]:
		return
	var s: String = toast["t"]
	if up != "" and not book:
		note(SIDE, 6, SIDE_W, s, YELLOW, 4)
	else:
		var w := minf(tw(s) + 12, 300)
		var y := 36.0 if not book else 222.0
		rr(Rect2(160 - w / 2, y, w, 15), 2, PANEL)
		tx(166 - w / 2, y + 3, clip(s, 288), YELLOW)

# 휴대폰을 들고 있을 때 오른쪽: 지금 떠오른 생각 하나, 다른 휴대폰 알림, 버튼
func _draw_side() -> void:
	if S.thoughts.size():
		var t: Dictionary = S.thoughts[-1]
		var lines := wrapt(t["t"], SIDE_W - 10)
		var h := lines.size() * LH + 19
		var y := 50.0
		rr(Rect2(SIDE, y, SIDE_W, h), 2, PANEL)
		tx(SIDE + 5, y + 4, "초아 · " + String(t["w"]), C(14, 14, 13), 7)
		draw_lines(lines, SIDE + 5, y + 15, PANEL_T, TH["unni"])
	# 다른 휴대폰에 온 알림
	var other := "choa" if up == "unni" else "unni"
	if not banner.is_empty() and clock < banner["until"] and banner["phone"] == other and (other == "choa" or have_unni):
		var r := Rect2(SIDE, 170, SIDE_W, 30)
		rr(r, 3, TH[other]["body"])
		tx(SIDE + 5, 174, ("초아 폰 · " if other == "choa" else "언니 폰 · ") + banner["who"], TH[other]["edge"], 7)
		tx(SIDE + 5, 185, clip(banner["text"], SIDE_W - 10), Color.WHITE)
		var bc: String = banner["chat"]
		hit(r, open.bind(other, bc))
	# 버튼: 아이콘 + 작은 이름
	var btns: Array = [["내리기", IC_DOWN, down], ["수첩", IC_BOOK, _open_book]]
	if have_unni:
		btns.append(["초아 폰" if up == "unni" else "언니 폰", IC_PHONE, open.bind(other, "")])
	var bw := 32.0
	var bx := SIDE
	for b in btns:
		var r := Rect2(bx, 208, bw, 28)
		rr(r, 3, C(6, 7, 9))
		var ic: Array = b[1]
		icon(ic, bx + bw / 2 - ic[0].length() / 2, 212, C(24, 25, 26))
		tx(bx + bw / 2 - tw(b[0], 7) / 2, 225, b[0], C(24, 25, 26), 7)
		hit(r, b[2])
		bx += bw + 3

# ---------- 휴대폰 ----------
func _draw_phone(ph: String, oy: float) -> void:
	var th: Dictionary = TH[ph]
	var sy := oy + 10
	var v: Dictionary = nav[ph]
	# 몸체
	rr(Rect2(PX, oy, PW, 270), 10, th["edge"])
	rr(Rect2(PX + 1, oy + 1, PW - 2, 268), 9, th["body"])
	fill(Rect2(SX, sy, SW, 260), th["bg"])
	var view: String = v["view"]
	match view:
		"lock": _v_lock(ph, sy)
		"home": _v_home(ph, sy)
		"chats": _v_chats(ph, sy)
		"chat": _v_chat(ph, sy)
		"sms": _v_sms(ph, sy)
		"calls": _v_calls(ph, sy)
		"photos": _v_photos(ph, sy)
		"settings": _v_settings(ph, sy)
	# 상태 표시줄: 시각과 배터리만
	var dark := view in ["lock", "home"]
	if not dark:
		fill(Rect2(SX, sy, SW, BAR), th["head"])
	var sc: Color = C(26, 27, 28) if dark else th["dim"]
	tx(SX + 5, sy + 1, S.now(), sc, 7)
	var bx := SX + SW - 18
	frame(Rect2(bx, sy + 2, 12, 6), sc)
	fill(Rect2(bx + 12, sy + 4, 1, 2), sc)
	fill(Rect2(bx + 2, sy + 4, 3 if ph == "unni" else 7, 2), YELLOW if ph == "unni" else sc)
	# 위쪽 테두리: 스피커
	fill(Rect2(PX + 4, oy, PW - 8, 10), th["body"])
	rr(Rect2(PX, oy, PW, 12), 10, th["edge"])
	rr(Rect2(PX + 1, oy + 1, PW - 2, 11), 9, th["body"])
	fill(Rect2(PX + PW / 2 - 14, oy + 4, 28, 2), C(1, 1, 2))
	fill(Rect2(PX + 1, oy + 9, 1, 3), th["edge"])
	fill(Rect2(PX + PW - 2, oy + 9, 1, 3), th["edge"])
	# 같은 휴대폰에 온 알림은 화면 위에 잠깐
	if not banner.is_empty() and banner["phone"] == ph and clock < banner["until"] and not (view == "chat" and v["chat"] == banner["chat"]) and view != "lock":
		var r := Rect2(SX + 4, sy + BAR + 2, SW - 8, 28)
		rr(r, 3, PANEL)
		tx(r.position.x + 6, r.position.y + 4, banner["who"], C(17, 20, 22), 7)
		tx(r.position.x + 6, r.position.y + 14, clip(banner["text"], SW - 22), C(30, 30, 30))
		var bc: String = banner["chat"]
		hit(r, _goto_chat.bind(ph, bc))
	if confirm != "":
		_confirm_box(ph, sy)

func _content_top(sy: float) -> float:
	return sy + BAR + HEAD + 1

func _header(ph: String, sy: float, title: String, back: String, right := "") -> void:
	var th: Dictionary = TH[ph]
	var y := sy + BAR
	fill(Rect2(SX, y, SW, HEAD), th["head"])
	fill(Rect2(SX, y + HEAD, SW, 1), th["line"])
	icon(IC_BACK, SX + 6, y + 6, th["text"])
	hit(Rect2(SX, y, 24, HEAD), _go.bind(ph, back))
	var rw := (tw(right, 7) + 14) if right != "" else 0.0
	tx(SX + 17, y + 3, clip(title, SW - 24 - rw, 11), th["text"], 11)
	if right != "":
		var lv: int = S.mood(nav[ph]["chat"])[1]
		var col: Color = [C(6, 12, 11), C(18, 14, 3), C(22, 9, 3), RED][lv]
		var w := tw(right, 7) + 8
		rr(Rect2(SX + SW - w - 5, y + 4, w, 11), 3, col)
		tx(SX + SW - w - 1, y + 5, right, Color.WHITE, 7)

# 밤하늘 배경 (색 띠는 디더링이 부드럽게 이어 준다)
func _wall(sy: float) -> void:
	for i in 24:
		var k := i / 23.0
		fill(Rect2(SX, sy + i * 10, SW, 10), C(3, 4, 8).lerp(C(6, 11, 13), k))

func _v_lock(ph: String, sy: float) -> void:
	_wall(sy)
	icon(IC_LOCK, SX + SW / 2 - 3, sy + 17, C(20, 22, 24))
	var t := S.now()
	tx(SX + SW / 2 - tw(t, 24) / 2, sy + 28, t, C(30, 30, 30), 24)
	tx(SX + SW / 2 - tw("금요일") / 2, sy + 55, "금요일", C(19, 21, 23))
	var ids: Array = S.chats[ph].keys().filter(func(id): return S.unread(ph, id) > 0)
	ids.sort_custom(func(a, b): return S.chats[ph][a]["last"] > S.chats[ph][b]["last"])
	var cards: Array = []
	for id in ids:
		var ms: Array = S.chats[ph][id]["msgs"]
		cards.append(["말풍선 · %s · %d" % [S.chat_name(ph, id), S.unread(ph, id)], plain(ms[-1]["t"])])
	var miss := 0
	var who: Array = []
	for c in S.D["calls"]:
		miss += int(c[2])
		who.append("%s %d" % [c[0], c[2]])
	cards.insert(mini(1, cards.size()), ["부재중 전화 · %d" % miss, ", ".join(who)])
	var y := sy + 76
	for c in cards.slice(0, 3):
		rr(Rect2(SX + 6, y, SW - 12, 28), 3, C(9, 11, 14))
		tx(SX + 12, y + 4, c[0], C(17, 20, 23), 7)
		tx(SX + 12, y + 14, clip(c[1], SW - 24), C(30, 30, 30))
		y += 32
	if cards.size() > 3:
		var more := "알림 %d개 더" % (cards.size() - 3)
		tx(SX + SW / 2 - tw(more, 7) / 2, y + 1, more, C(17, 20, 23), 7)
	if int(clock * 2) % 2 == 0:
		tx(SX + SW / 2 - tw("눌러서 잠금 해제", 7) / 2, 228, "눌러서 잠금 해제", C(17, 20, 23), 7)
	hit(Rect2(SX, sy + BAR, SW, 240), _unlock.bind(ph))

func _v_home(ph: String, sy: float) -> void:
	_wall(sy)
	var t := S.now()
	tx(SX + SW / 2 - tw(t, 24) / 2, sy + 24, t, C(30, 30, 30), 24)
	tx(SX + SW / 2 - tw("금요일") / 2, sy + 51, "금요일", C(19, 21, 23))
	var apps: Array = [["chats", "말풍선", IC_CHAT, C(6, 18, 16), S.unread_all(ph)], ["sms", "문자", IC_SMS, C(8, 17, 8), 0],
		["calls", "전화", IC_CALL, C(7, 13, 20), 8], ["photos", "사진", IC_PHOTO, C(24, 16, 10), 0], ["settings", "설정", IC_GEAR, C(13, 14, 16), 0]]
	for i in apps.size():
		var a: Array = apps[i]
		var cx := SX + 3 + (i % 4) * 46
		var cy := sy + 82 + int(i / 4) * 50
		rr(Rect2(cx + 9, cy, 28, 28), 6, a[3])
		var ic: Array = a[2]
		icon(ic, cx + 23 - ic[0].length() / 2, cy + 14 - ic.size() / 2, Color.WHITE)
		tx(cx + 23 - tw(a[1]) / 2, cy + 32, a[1], C(28, 29, 30))
		if a[4] > 0:
			badge(cx + 41, cy - 4, a[4])
		var id: String = a[0]
		hit(Rect2(cx + 4, cy - 2, 38, 46), _go.bind(ph, id))

const ROW := 30.0

func _v_chats(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var ct := _content_top(sy)
	var region := Rect2(SX, ct, SW, 240 - ct)
	var ids: Array = S.chats[ph].keys()
	ids.sort_custom(func(a, b): return S.chats[ph][a]["last"] > S.chats[ph][b]["last"])
	var v: Dictionary = nav[ph]
	var total := ids.size() * ROW + 4
	v["max"] = maxf(0.0, total - region.size.y)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	_regions["content"] = region
	var y: float = ct + 2 - v["scroll"]
	for id in ids:
		var ms: Array = S.chats[ph][id]["msgs"]
		var last: Dictionary = {}
		for m in ms:
			if m["f"] in ["me", "them", "del"]:
				last = m
		var name := S.chat_name(ph, id)
		var u := S.unread(ph, id)
		_avatar(id, name, SX + 6, y + 5)
		var w: String = last.get("w", "")
		var tw7 := tw(w, 7)
		tx(SX + 32, y + 3, clip(name, SW - 44 - tw7, 11), th["text"], 11)
		tx(SX + SW - 6 - tw7, y + 5, w, th["dim"], 7)
		var pw := SW - 40 - (18.0 if u > 0 else 0.0)
		tx(SX + 32, y + 17, clip(plain(last.get("t", "")), pw), th["text"] if u > 0 else th["dim"])
		if u > 0:
			badge(SX + SW - 6, y + 17, u)
		hit(Rect2(SX, y, SW, ROW), _goto_chat.bind(ph, id), region)
		y += ROW
	_header(ph, sy, "말풍선", "home" if ph == "unni" else "")

const AV_COL := {"mj": [8, 12, 20], "mom": [20, 12, 14], "cho": [24, 16, 8], "hn": [8, 17, 12], "di": [18, 10, 20],
	"dg": [12, 12, 12], "bt": [10, 9, 6], "sh": [6, 9, 12], "tk": [14, 8, 8], "team": [6, 14, 18], "unni": [12, 15, 20]}

func _avatar(id: String, name: String, x: float, y: float) -> void:
	var c: Array = AV_COL.get(id, [12, 12, 12])
	rr(Rect2(x, y, 20, 20), 5, C(c[0], c[1], c[2]))
	var g := name.substr(0, 1)
	tx(x + 10 - tw(g) / 2, y + 5, g, Color.WHITE)

# ---------- 대화 ----------
const BUB_W := 132.0     # 말풍선 안 글자 최대 너비 (13자)
const PAD_X := 5.0
const PAD_Y := 3.0

# 같은 사람이 같은 분에 이어 보낸 말은 마지막에만 시각을 단다
func _show_time(list: Array, i: int) -> bool:
	var m: Dictionary = list[i]
	if m.has("pick"):
		return true
	if i + 1 >= list.size():
		return true
	var n: Dictionary = list[i + 1]
	return not (n["f"] == m["f"] and n.get("w", "") == m.get("w", "") and n.get("by", "") == m.get("by", ""))

func _same_run(list: Array, i: int) -> bool:
	if i == 0:
		return false
	var p: Dictionary = list[i - 1]
	var m: Dictionary = list[i]
	return p["f"] == m["f"] and p.get("by", "") == m.get("by", "")

func _measure(list: Array, i: int, group: bool) -> Dictionary:
	var m: Dictionary = list[i]
	var f: String = m["f"]
	if f == "day":
		return {"h": 22}
	if f == "note":
		var nl := wrapt(m["t"], SW - 30)
		return {"h": nl.size() * LH + 6, "lines": nl}
	var lines := wrapt(m["t"], BUB_W)
	var gap := 2.0 if _same_run(list, i) else 7.0
	var h := lines.size() * LH + PAD_Y * 2 - 1
	var name := group and f == "them" and m.has("by") and not _same_run(list, i)
	if name:
		h += 11
	return {"h": h + gap, "gap": gap, "lines": lines, "name": name}

func _draw_msgs(ph: String, list: Array, ct: float, cb: float, group: bool) -> void:
	var th: Dictionary = TH[ph]
	var v: Dictionary = nav[ph]
	var meas: Array = []
	var total := 10.0
	for i in list.size():
		var mm := _measure(list, i, group)
		meas.append(mm)
		total += mm["h"]
	var area := cb - ct
	v["max"] = maxf(0.0, total - area)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	var region := Rect2(SX, ct, SW, area)
	_regions["content"] = region
	# 대화방은 아래(가장 새 말)에 붙여 둔다. scroll은 아래에서 올린 만큼
	var y: float = (cb - total + v["scroll"]) if total > area else ct
	y += 2
	for i in list.size():
		var m: Dictionary = list[i]
		var mm: Dictionary = meas[i]
		var f: String = m["f"]
		if y > 260 or y + mm["h"] < ct - 40:
			y += mm["h"]
			continue
		match f:
			"day":
				var t: String = m["t"]
				var w := tw(t, 7) + 12
				rr(Rect2(SX + SW / 2 - w / 2, y + 7, w, 11), 5, th["line"])
				tx(SX + SW / 2 - w / 2 + 6, y + 8, t, th["dim"], 7)
			"note":
				var lines: Array = mm["lines"]
				draw_lines(lines, SX + SW / 2 - wrap_w(lines) / 2, y + 3, th["dim"], th, region)
			"them", "del":
				var yy: float = y + mm["gap"]
				if mm["name"]:
					tx(SX + 6, yy, m["by"], th["dim"], 7)
					yy += 11
				var lines: Array = mm["lines"]
				var bw := wrap_w(lines) + PAD_X * 2
				var bh := lines.size() * LH + PAD_Y * 2 - 1
				if f == "del":
					frame(Rect2(SX + 6, yy, bw + 10, bh), th["line"])
					icon(IC_DEL, SX + 11, yy + 4, th["dim"])
					draw_lines(lines, SX + 6 + PAD_X + 9, yy + PAD_Y, th["dim"], th, region)
					bw += 10
				else:
					rr(Rect2(SX + 6, yy, bw, bh), 4, th["them"])
					draw_lines(lines, SX + 6 + PAD_X, yy + PAD_Y, th["them_t"], th, region)
				if _show_time(list, i):
					_time(ph, m, SX + 6 + bw + 4, yy + bh - 9, false, region)
			"me":
				var yy: float = y + mm["gap"]
				var lines: Array = mm["lines"]
				var bw := wrap_w(lines) + PAD_X * 2
				var bh := lines.size() * LH + PAD_Y * 2 - 1
				var bx := SX + SW - 6 - bw
				rr(Rect2(bx, yy, bw, bh), 4, th["me"])
				draw_lines(lines, bx + PAD_X, yy + PAD_Y, th["me_t"], th, region)
				var one: bool = not m.get("read", true)
				if _show_time(list, i) or one:
					_time(ph, m, bx - 4, yy + bh - 9, true, region)
		y += mm["h"]

# 보낸 시각 (답장 시각도 단서라 누를 수 있다) + 안 읽은 '1'
func _time(ph: String, m: Dictionary, x: float, y: float, right: bool, region: Rect2) -> void:
	var th: Dictionary = TH[ph]
	var w: String = m.get("w", "")
	var one: bool = m["f"] == "me" and not m.get("read", true)
	var ww := tw(w, 7)
	var x0 := x - ww if right else x
	tx(x0, y, w, th["dim"], 7)
	if m.has("pick"):
		var id: String = m["pick"]
		var have: bool = S.got.has(id)
		for k in int(ww):
			if have or k % 2 == 0:
				draw_rect(Rect2(x0 + k, y + 9, 1, 1), th["pick"])
		hit(Rect2(x0 - 2, y - 3, ww + 4, 14), S.collect.bind(id), region)
	if one:
		tx(x0 - tw("1", 7) - 3 if right else x0 + ww + 3, y, "1", YELLOW, 7)

func _v_chat(ph: String, sy: float) -> void:
	var v: Dictionary = nav[ph]
	var id: String = v["chat"]
	var c: Dictionary = S.D[ph]["chats"][id]
	var ct := _content_top(sy)
	var cb := 240.0
	var cmp: Dictionary = v["cmp"]
	var panel := 0.0
	var choice := S.choice_for(ph, id)
	if ph == "unni":
		panel = CMP_H if not cmp.is_empty() else 24.0
	elif not choice.is_empty():
		panel = _choice_h(choice)
	cb -= panel
	_draw_msgs(ph, S.chats[ph][id]["msgs"], ct, cb, c.get("group", false))
	if ph == "unni":
		if cmp.is_empty():
			_compose_bar(ph, cb, id)
		else:
			_composer(ph, cb, id)
	elif not choice.is_empty():
		_choices(ph, cb, id, choice)
	var mood := ""
	if S.sus.has(id) and id != "team":
		mood = S.mood(id)[0]
	_header(ph, sy, S.chat_name(ph, id), "chats", mood)

func _compose_bar(ph: String, y: float, id: String) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(SX, y, SW, 24), th["head"])
	fill(Rect2(SX, y, SW, 1), th["line"])
	if id == "cho":
		var s := "막내한텐 언니인 척할 필요 없다"
		tx(SX + SW / 2 - tw(s, 7) / 2, y + 9, s, th["dim"], 7)
		return
	var r := Rect2(SX + 6, y + 4, SW - 12, 17)
	rr(r, 4, th["acc"])
	var s2 := "언니인 척 답장하기"
	tx(SX + SW / 2 - tw(s2) / 2, y + 7, s2, th["acc_t"])
	hit(r, _open_cmp.bind(ph))

var _clip_top := -999.0     # 이 위로 올라간 줄은 그리지 않는다 (굴린 고르는 칸이 대화를 덮지 않게)

func chip(x: float, y: float, label: String, on: bool, th: Dictionary, cb: Callable, region: Rect2) -> float:
	var w := tw(label) + 12
	if y < _clip_top:
		return w
	if on:
		rr(Rect2(x, y, w, 17), 4, th["acc"])
		tx(x + 6, y + 3, label, th["acc_t"])
	else:
		rr(Rect2(x, y, w, 17), 4, th["line"])
		rr(Rect2(x + 1, y + 1, w - 2, 15), 3, th["bg"])
		tx(x + 6, y + 3, label, th["text"])
	hit(Rect2(x, y, w, 17), cb, region)
	return w

const CMP_H := 124.0

# 언니인 척 답장 조립: 1 뜻 → 2 말 → 3 말투. 한 번에 한 단계만 보인다.
func _composer(ph: String, py: float, id: String) -> void:
	var th: Dictionary = TH[ph]
	var cm: Dictionary = nav[ph]["cmp"]
	var k := S.card(cm["card"])
	fill(Rect2(SX, py, SW, 240 - py), th["head"])
	# 고르는 칸 (굴릴 수 있다)
	var oy := py + 54
	var region := Rect2(SX, oy, SW, 240 - oy)
	_regions["cmp"] = region
	var y: float = oy + 3 - cm["scroll"]
	_clip_top = oy - 17   # 반쯤 걸친 줄은 아래 미리보기 칸이 덮는다
	var x := SX + 6
	var maxx := SX + SW - 6
	match int(cm["step"]):
		0:
			var cards := S.cards_for(id)
			for it in S.D["intents"]:
				if not cards.any(func(kk): return kk["intent"] == it):
					continue
				var w := tw(it) + 12
				if x + w > maxx:
					x = SX + 6
					y += 21
				x += chip(x, y, it, cm["intent"] == it, th, _pick_intent.bind(cm, it), region) + 4
			y += 21
		1:
			for kk in S.cards_for(id):
				if kk["intent"] != cm["intent"]:
					continue
				var label: String = kk.get("label", kk["f"]["기본"])
				var w := tw(label) + 12
				if x + w > maxx:
					x = SX + 6
					y += 21
				x += chip(x, y, label, cm["card"] == kk["id"], th, _pick_card.bind(cm, kk["id"]), region) + 4
			y += 21
		2:
			var rows := 0
			for slot in Story.SLOTS:
				if k.is_empty() or not S.slot_applies(slot, k):
					continue
				var opts := S.slot_options(slot, k)
				if opts.is_empty():
					continue
				rows += 1
				if y >= _clip_top:
					tx(SX + 6, y + 5, slot, th["dim"], 7)
				x = SX + 36
				var base: String = Story.BASE[slot]
				var base_label: String = {"말끝": "그대로", "맞춤법": "됐", "마침표": "없음"}.get(slot, "빼기")
				var all: Array = [base]
				all.append_array(opts)
				for o in all:
					var label: String = base_label if o == base else ("~" + o if slot == "말끝" else o)
					var w := tw(label) + 12
					if x + w > maxx:
						x = SX + 36
						y += 20
					x += chip(x, y, label, cm["s"][slot] == o, th, _pick_slot.bind(cm, slot, o), region) + 3
				y += 22
			if rows == 0:
				var lines := wrapt("수첩에 모은 말투가 없다. 예전 대화에서 밑줄 친 말을 눌러 모으자.", SW - 14)
				draw_lines(lines, SX + 7, y, th["dim"], th, region)
				y += lines.size() * LH
	_clip_top = -999.0
	var total: float = y + cm["scroll"] - oy
	cm["max"] = maxf(0.0, total - region.size.y + 4)
	# 아래에 더 있으면 표시 (휠로 내린다)
	if cm["scroll"] < cm["max"] - 1:
		fill(Rect2(SX, 229, SW, 11), th["head"])
		var more := "▼ 더 있다 (휠)"
		tx(SX + SW / 2 - tw(more, 7) / 2, 230, more, th["dim"], 7)
	# 위쪽: 미리보기와 단계 (고르는 칸 위에 덮는다)
	fill(Rect2(SX, py, SW, 54), th["head"])
	fill(Rect2(SX, py, SW, 1), th["line"])
	var text := S.build(k, cm["s"])
	var pr := Rect2(SX + 6, py + 6, SW - 52, 31)
	rr(pr, 4, th["bg"])
	var lines2 := wrapt(text if text != "" else "고르면 여기에 문장이 생긴다", pr.size.x - 10)
	draw_lines(lines2.slice(0, 2), pr.position.x + 5, pr.position.y + 3, th["text"] if text != "" else th["dim"], th)
	var sr := Rect2(SX + SW - 42, py + 6, 36, 31)
	rr(sr, 4, th["acc"] if text != "" else th["line"])
	tx(sr.position.x + 18 - tw("보내기") / 2, sr.position.y + 10, "보내기", Color.WHITE if text != "" else th["dim"])
	if text != "":
		hit(sr, _send.bind(ph, id, k, cm))
	# 단계 표시
	var tabs: Array = ["① 뜻", "② 말", "③ 말투"]
	var tx0 := SX + 7
	for i in 3:
		var on: bool = int(cm["step"]) == i
		var ok: bool = i == 0 or (i == 1 and cm["intent"] != "") or (i == 2 and cm["card"] != "")
		var col: Color = th["text"] if on else (th["dim"] if ok else th["line"])
		tx(tx0, py + 42, tabs[i], col, 7)
		var w := tw(tabs[i], 7)
		if on:
			fill(Rect2(tx0, py + 51, w, 1), th["acc"])
		if ok:
			hit(Rect2(tx0 - 3, py + 39, w + 6, 14), _pick_step.bind(cm, i))
		tx0 += w + 12
	tx(SX + SW - 7 - tw("닫기", 7), py + 42, "닫기", th["dim"], 7)
	hit(Rect2(SX + SW - 30, py + 39, 30, 14), _close_cmp.bind(ph))
	fill(Rect2(SX, py + 53, SW, 1), th["line"])

func _choice_h(ch: Dictionary) -> float:
	var h := 20.0
	for o in ch["opts"]:
		h += wrapt(o["t"], SW - 22).size() * LH + PAD_Y * 2 + 3
	return h + 4

# 초아 휴대폰: 초아 자신의 말이라 조립하지 않고 고른다
func _choices(ph: String, py: float, id: String, ch: Dictionary) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(SX, py, SW, 240 - py), th["head"])
	fill(Rect2(SX, py, SW, 1), th["line"])
	tx(SX + 7, py + 7, "답장 고르기 · 안 보내도 된다", th["dim"], 7)
	var y := py + 20
	for i in ch["opts"].size():
		var o: Dictionary = ch["opts"][i]
		var lines := wrapt(o["t"], SW - 22)
		var h := lines.size() * LH + PAD_Y * 2
		var r := Rect2(SX + 6, y, SW - 12, h)
		rr(r, 4, th["me"])
		draw_lines(lines, SX + 11, y + PAD_Y, th["me_t"], th)
		hit(r, _choose.bind(ph, id, i))
		y += h + 4

func _v_sms(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	_draw_msgs(ph, S.D["sms"], _content_top(sy), 216, false)
	fill(Rect2(SX, 216, SW, 24), th["head"])
	fill(Rect2(SX, 216, SW, 1), th["line"])
	var s := "문자는 메신저에 남지 않는다"
	tx(SX + SW / 2 - tw(s, 7) / 2, 225, s, th["dim"], 7)
	_header(ph, sy, "막내 · 문자", "home")

func _v_calls(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var y := _content_top(sy) + 4
	for c in S.D["calls"]:
		icon(IC_CALL, SX + 8, y + 6, RED)
		tx(SX + 28, y + 2, String(c[0]), th["text"], 11)
		tx(SX + 28 + tw(String(c[0]), 11) + 4, y + 5, "×%d" % c[2], RED, 7)
		tx(SX + 28, y + 17, "부재중 · 마지막 " + String(c[1]), th["dim"], 7)
		y += 32
	_header(ph, sy, "전화", "home")

func _v_photos(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var ps: Array = S.D["photos"]
	for i in ps.size():
		var p: Dictionary = ps[i]
		var x := SX + 6 + (i % 2) * 91
		var y := _content_top(sy) + 6 + int(i / 2) * 70
		var r := Rect2(x, y, 87, 54)
		if p.get("lock", false):
			fill(r, C(6, 7, 9))
			icon(IC_LOCK, x + 40, y + 23, th["dim"])
		else:
			var c := Color.html(p["col"])
			for j in 9:
				fill(Rect2(x, y + j * 6, 87, 6), c.lerp(Color.BLACK, j / 14.0))
			# 사람은 흐리게만: 얼굴이 보이지 않는 색 덩어리
			var n := 4 if i == 2 else 2
			for k in n:
				var bx := x + 16 + k * (56 / n)
				fill(Rect2(bx, y + 18, 10, 9), c.lerp(Color(0.95, 0.82, 0.7), 0.45))
				fill(Rect2(bx - 3, y + 27, 16, 27), c.lerp(Color.BLACK, 0.35))
		tx(x + 1, y + 57, clip(p["cap"], 86, 7), th["dim"], 7)
	_header(ph, sy, "사진", "home")

func _v_settings(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var y := _content_top(sy) + 6
	tx(SX + 7, y, "말풍선 · 로그인된 기기", th["dim"], 7)
	y += 14
	var icons: Array = [IC_MOBILE, IC_PC, IC_LAPTOP]
	for i in S.D["devices"].size():
		var d: Array = S.D["devices"][i]
		var ic: Array = icons[i]
		icon(ic, SX + 8 + (12 - ic[0].length()) / 2, y + 6, th["text"])
		tx(SX + 28, y + 2, d[0], th["text"])
		tx(SX + 28, y + 16, String(d[1]).replace("{laptop}", S.laptop_at), th["acc"] if i == 0 else th["dim"], 7)
		y += 30
	y += 4
	var lines := wrapt("기기 종류와 마지막 활동 시각만 보인다. 누구 것인지, 어디 있는지는 안 보인다.", SW - 14)
	draw_lines(lines, SX + 7, y, th["dim"], th)
	y += lines.size() * LH + 12
	var r := Rect2(SX + 6, y, SW - 12, 19)
	frame(r, RED)
	var s := "다른 기기 모두 로그아웃"
	tx(SX + SW / 2 - tw(s) / 2, y + 4, s, RED)
	hit(r, _ask_logout)
	_header(ph, sy, "설정", "home")

func _confirm_box(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(SX, sy, SW, 240 - sy), C(0, 0, 0))
	var r := Rect2(SX + 10, 78, SW - 20, 84)
	rr(r, 4, th["head"])
	var lines := wrapt("다른 기기에서 모두 로그아웃합니다. 로그아웃된 기기에는 알림이 뜹니다.", r.size.x - 16)
	draw_lines(lines, r.position.x + 8, r.position.y + 8, th["text"], th)
	var b1 := Rect2(r.position.x + 8, r.end.y - 25, 70, 18)
	var b2 := Rect2(r.end.x - 78, r.end.y - 25, 70, 18)
	rr(b1, 3, RED)
	tx(b1.position.x + 35 - tw("로그아웃") / 2, b1.position.y + 4, "로그아웃", Color.WHITE)
	rr(b2, 3, th["line"])
	tx(b2.position.x + 35 - tw("취소") / 2, b2.position.y + 4, "취소", th["text"])
	hits.clear()   # 확인 창이 떠 있는 동안 다른 곳은 누를 수 없다
	hit(b1, _logout_refused)
	hit(b2, _close_confirm)

# ---------- 수첩 ----------
const BOOK_ROWS := ["cho", "mom", "mj", "hn", "di", "dg", "bt", "dg_self"]

func _draw_book() -> void:
	fill(Rect2(0, 0, 320, 240), C(0, 0, 0))
	rr(Rect2(5, 4, 310, 232), 3, C(20, 15, 9))
	rr(Rect2(7, 6, 306, 228), 2, PAPER)
	tx(15, 11, "초아의 수첩", INK, 12)
	var tabs: Array = ["말투", "단서", "생각"]
	var x := 116.0
	for i in 3:
		var on := book_tab == i
		var w := tw(tabs[i]) + 14
		rr(Rect2(x, 9, w, 17), 3, INK if on else PAPER2)
		tx(x + 7, 12, tabs[i], PAPER if on else INK)
		hit(Rect2(x, 9, w, 17), _pick_tab.bind(i))
		x += w + 4
	var cr := Rect2(266, 9, 42, 17)
	rr(cr, 3, PAPER2)
	tx(287 - tw("닫기") / 2, 12, "닫기", INK)
	hit(cr, _close_book)
	fill(Rect2(13, 31, 294, 1), INK_DIM)
	var region := Rect2(7, 33, 306, 200)
	_regions["book"] = region
	var y: float = 38 - book_scroll
	var start := y
	match book_tab:
		0:
			var cats: Array = S.D["cats"]
			var cw2 := 50.0
			var x0 := 64.0
			for j in cats.size():
				tx(x0 + j * cw2, y, cats[j], INK_DIM, 7)
			y += 13
			var cur := ""
			if up == "unni" and nav["unni"]["view"] == "chat":
				cur = nav["unni"]["chat"]
			for p in BOOK_ROWS:
				if p == cur:
					fill(Rect2(11, y - 2, 298, 17), C(31, 29, 18))
				tx(15, y + 1, S.D["pairs"][p], INK)
				for j in cats.size():
					var have: Array = []
					var miss := 0
					for id in S.D["exprs"]:
						var e: Dictionary = S.D["exprs"][id]
						if e["pair"] == p and e["cat"] == cats[j]:
							if S.got.has(id):
								have.append(e["text"])
							else:
								miss += 1
					var s := " ".join(have)
					if s == "" and miss > 0:
						tx(x0 + j * cw2, y + 1, "?", INK_DIM)
					elif s != "":
						tx(x0 + j * cw2, y + 1, clip(s, cw2 - 4), INK)
				fill(Rect2(13, y + 15, 294, 1), PAPER2)
				y += 18
			y += 8
			var lines := wrapt("대화방에서 밑줄 친 말을 누르면 여기에 적힌다. 언니인 척 답장할 때는 여기에 적힌 말만 쓸 수 있다.", 286)
			draw_lines(lines, 15, y, INK_DIM, TH["choa"], region)
			y += lines.size() * LH
		1:
			if S.clues.is_empty():
				tx(15, y, "아직 없다.", INK_DIM)
				y += 14
			for id in S.clues:
				var c: Dictionary = S.D["clues"][id]
				tx(15, y, c["name"], INK, 12)
				y += 16
				var lines := wrapt(c["text"], 284)
				draw_lines(lines, 21, y, C(10, 10, 10), TH["choa"], region)
				y += lines.size() * LH + 9
		2:
			for i in range(S.thoughts.size() - 1, -1, -1):
				var t: Dictionary = S.thoughts[i]
				tx(15, y + 2, t["w"], INK_DIM, 7)
				var lines := wrapt(t["t"], 250)
				draw_lines(lines, 50, y, INK, TH["choa"], region)
				y += lines.size() * LH + 7
	book_max = maxf(0.0, y + book_scroll - start - region.size.y + 8)

# ---------- 버튼이 하는 일 ----------
func _on_thought(_t: String) -> void:
	thought_until = clock + 7.0
	queue_redraw()

func _on_flash(t: String) -> void:
	toast = {"t": t, "until": clock + 3.5}
	queue_redraw()

func _open_book() -> void:
	book = true
	book_scroll = 0.0

func _close_book() -> void:
	book = false

func _pick_tab(i: int) -> void:
	book_tab = i
	book_scroll = 0.0

func _unlock(ph: String) -> void:
	unlocked = true
	_go(ph, "home")

func _open_cmp(ph: String) -> void:
	nav[ph]["cmp"] = {"step": 0, "intent": "", "card": "", "s": Story.BASE.duplicate(), "scroll": 0.0}

func _close_cmp(ph: String) -> void:
	nav[ph]["cmp"] = {}

func _pick_intent(cm: Dictionary, it: String) -> void:
	cm["intent"] = it
	cm["card"] = ""
	cm["step"] = 1
	cm["scroll"] = 0.0

func _pick_card(cm: Dictionary, kid: String) -> void:
	cm["card"] = kid
	if not S.card(kid)["f"].has(cm["s"]["말끝"]):
		cm["s"]["말끝"] = "기본"
	cm["step"] = 2
	cm["scroll"] = 0.0

func _pick_slot(cm: Dictionary, slot: String, v: String) -> void:
	cm["s"][slot] = v

func _pick_step(cm: Dictionary, i: int) -> void:
	cm["step"] = i
	cm["scroll"] = 0.0

func _send(ph: String, id: String, k: Dictionary, cm: Dictionary) -> void:
	S.send(id, k, cm["s"])
	nav[ph]["cmp"] = {}
	nav[ph]["scroll"] = 0.0

func _choose(ph: String, id: String, i: int) -> void:
	S.choose(ph, id, i)
	nav[ph]["scroll"] = 0.0

func _ask_logout() -> void:
	confirm = "logout"

func _close_confirm() -> void:
	confirm = ""

func _logout_refused() -> void:
	confirm = ""
	S.say("…아니. 지금 누르면 그 사람이 바로 안다. 누가 쓰는지부터 알아내야 해.")

# ---------- 이동 ----------
func open(ph: String, chat := "") -> void:
	if ph == "unni" and not have_unni:
		return
	up = ph
	_last_up = ph
	book = false
	if chat != "":
		if ph == "unni" and not unlocked:
			unlocked = true
		_goto_chat(ph, chat)
	if banner.get("phone", "") == ph:
		banner = {}
	queue_redraw()

func down() -> void:
	if up != "":
		_last_up = up
	up = ""
	confirm = ""
	for ph in nav:
		nav[ph]["cmp"] = {}
	put_down.emit()

func _go(ph: String, view: String) -> void:
	if view == "":
		down()
		return
	if ph == "unni" and not unlocked and view != "lock":
		view = "lock"
	nav[ph]["view"] = view
	nav[ph]["scroll"] = 0.0
	nav[ph]["cmp"] = {}
	if view in ["sms", "calls", "settings"]:
		S.app_opened(view)

func _goto_chat(ph: String, chat: String) -> void:
	nav[ph]["view"] = "chat"
	nav[ph]["chat"] = chat
	nav[ph]["scroll"] = 0.0
	nav[ph]["cmp"] = {}
	S.open_chat(ph, chat)
	if banner.get("chat", "") == chat:
		banner = {}

func back() -> void:
	if confirm != "":
		confirm = ""
	elif book:
		book = false
	elif up != "":
		var v: Dictionary = nav[up]
		if not v["cmp"].is_empty():
			v["cmp"] = {}
		elif v["view"] == "chat":
			_go(up, "chats")
		elif up == "unni" and v["view"] not in ["home", "lock"]:
			_go(up, "home")
		else:
			down()

func _on_notify(ph: String, chat: String, who: String, text: String) -> void:
	# 지금 보고 있는 대화방이면 바로 읽음
	if up == ph and nav[ph]["view"] == "chat" and nav[ph]["chat"] == chat:
		S.open_chat(ph, chat)
		return
	if ph == "unni" and not have_unni:
		return   # 책상 위 휴대폰은 화면만 잠깐 켜진다 (아직 집지 않았다)
	banner = {"phone": ph, "chat": chat, "who": who, "text": plain(text), "until": clock + 6.0}
	queue_redraw()

# ---------- 입력 (main.gd가 넘겨준다) ----------
func click(p: Vector2) -> bool:
	for i in range(hits.size() - 1, -1, -1):
		var h: Array = hits[i]
		if (h[0] as Rect2).has_point(p):
			(h[1] as Callable).call()
			queue_redraw()
			return true
	return blocking()

func over_button(p: Vector2) -> bool:
	for h in hits:
		if (h[0] as Rect2).has_point(p):
			return true
	return false

func wheel(p: Vector2, d: float) -> bool:
	if book:
		book_scroll = clampf(book_scroll + d * 14.0, 0.0, book_max)
		return true
	if up == "":
		return false
	var v: Dictionary = nav[up]
	if _regions.has("cmp") and (_regions["cmp"] as Rect2).has_point(p) and not v["cmp"].is_empty():
		v["cmp"]["scroll"] = clampf(v["cmp"]["scroll"] + d * 14.0, 0.0, v["cmp"].get("max", 0.0))
	elif v["view"] in ["chat", "sms"]:
		v["scroll"] = clampf(v["scroll"] - d * 14.0, 0.0, v["max"])   # 대화방은 아래에서부터
	else:
		v["scroll"] = clampf(v["scroll"] + d * 14.0, 0.0, v["max"])
	return true
