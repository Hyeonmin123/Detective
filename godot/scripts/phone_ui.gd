# 「1」 손에 드는 두 휴대폰(언니 것, 초아 것)과 초아의 수첩.
# 방과 같은 320×240 화면에 갈무리 도트 글꼴로 직접 그린다. 그린 뒤 방과 같은 15비트 색, 디더링을 거친다.
# 모든 버튼은 그릴 때 hits에 자리를 남기고, 클릭은 그 자리로 찾는다(웹 프로토타입과 같은 방식).
class_name PhoneUI
extends Control

signal put_down

var S: Story
var F9: Font
var F11: Font
var F11B: Font

# ---------- 색 (15비트에 딱 맞는 값만 쓴다: 0~31) ----------
static func C(r: int, g: int, b: int, a := 1.0) -> Color:
	return Color(r / 31.0, g / 31.0, b / 31.0, a)

var TH := {
	"unni": {"body": C(3, 3, 4), "edge": C(9, 10, 11), "bg": C(3, 4, 6), "bar": C(5, 6, 9), "head": C(5, 7, 10),
		"text": C(28, 29, 30), "dim": C(14, 16, 19), "them": C(9, 11, 14), "them_t": C(28, 29, 30),
		"me": C(5, 15, 14), "me_t": C(29, 31, 30), "acc": C(7, 20, 18), "acc_t": C(31, 31, 31), "line": C(8, 10, 13),
		"pick": C(31, 26, 8), "got": C(31, 26, 8, 0.25)},
	"choa": {"body": C(26, 19, 20), "edge": C(31, 26, 26), "bg": C(29, 28, 26), "bar": C(26, 25, 23), "head": C(31, 30, 28),
		"text": C(4, 5, 6), "dim": C(15, 15, 15), "them": C(31, 31, 31), "them_t": C(4, 5, 6),
		"me": C(31, 26, 12), "me_t": C(6, 5, 2), "acc": C(25, 12, 14), "acc_t": C(31, 31, 31), "line": C(23, 22, 20),
		"pick": C(23, 12, 2), "got": C(31, 24, 4, 0.3)},
}
const YELLOW := Color(31 / 31.0, 26 / 31.0, 4 / 31.0)
const RED := Color(28 / 31.0, 7 / 31.0, 6 / 31.0)
const PAPER := Color(29 / 31.0, 27 / 31.0, 22 / 31.0)
const INK := Color(5 / 31.0, 5 / 31.0, 6 / 31.0)
const INK_DIM := Color(16 / 31.0, 15 / 31.0, 13 / 31.0)

# ---------- 도트 아이콘 ----------
const IC_BACK := ["...#", "..#.", ".#..", "#...", ".#..", "..#.", "...#"]
const IC_CHAT := ["..########..", ".##########.", "############", "############", "############", "############", ".##########.", "..########..", "..##........", "..#........."]
const IC_SMS := ["############", "##........##", "#.#......#.#", "#..#....#..#", "#...#..#...#", "#....##....#", "#..........#", "############"]
const IC_CALL := ["##..........", "###.........", "###.........", ".##.........", ".##.........", "..##........", "..###.......", "...###..##..", "....#######.", ".....######.", ".......###.."]
const IC_PHOTO := ["############", "#..........#", "#.##.......#", "#.##.......#", "#......#...#", "#.....###..#", "#..#.#####.#", "#.#########.", "############"]
const IC_GEAR := ["....##....", ".#.####.#.", "..######..", ".###..###.", "###....###", "###....###", ".###..###.", "..######..", ".#.####.#.", "....##...."]
const IC_LOCK := ["..###..", ".#...#.", ".#...#.", "#######", "###.###", "###.###", "#######"]
const IC_SEND := ["...#...", "..###..", ".#####.", "#######", "...#...", "...#...", "...#..."]
const IC_LAPTOP := ["..########..", "..#......#..", "..#......#..", "..#......#..", "..########..", "############"]
const IC_PC := ["##########", "#........#", "#........#", "#........#", "##########", "....##....", "..######.."]
const IC_MOBILE := ["#####", "#...#", "#...#", "#...#", "#...#", "##.##", "#####"]
const IC_DEL := [".###.", "#..##", "#.#.#", "##..#", ".###."]

# ---------- 상태 ----------
var hits: Array = []          # [Rect2, Callable, Rect2 영역]
var up := ""                  # 손에 든 휴대폰: "" | unni | choa
var rise := 0.0               # 올리는 동작 0..1
var have_unni := false
var unlocked := false
var book := false
var book_tab := 0
var book_scroll := 0.0
var book_max := 0.0
var nav := {
	"unni": {"view": "lock", "chat": "", "scroll": 0.0, "max": 0.0, "cmp": {}, "cmax": 0.0},
	"choa": {"view": "chats", "chat": "", "scroll": 0.0, "max": 0.0, "cmp": {}, "cmax": 0.0},
}
var confirm := ""
var toast := {}               # {t, until}
var banner := {}              # {phone, chat, who, text, until}
var thought_until := 0.0
var clock := 0.0
var _regions := {}            # 휠로 굴릴 자리: 이름 → Rect2

func setup(story: Story, f9: Font, f11: Font, f11b: Font) -> void:
	S = story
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

func tx(x: float, y: float, s: String, c: Color, big := false, size := 0) -> void:
	var f: Font = F11 if big else F9
	var sz: int = size if size > 0 else (12 if big else 10)
	draw_string(f, Vector2(roundf(x), roundf(y) + f.get_ascent(sz)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func txb(x: float, y: float, s: String, c: Color) -> void:
	draw_string(F11B, Vector2(roundf(x), roundf(y) + F11B.get_ascent(12)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)

func tw(s: String, big := false, size := 0) -> float:
	var sz: int = size if size > 0 else (12 if big else 10)
	return (F11 if big else F9).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

# 글씨에 검은 테를 둘러 방 위에 올린다
func tx_out(x: float, y: float, s: String, c: Color, big := false) -> void:
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		tx(x + o.x, y + o.y, s, Color.BLACK, big)
	tx(x, y, s, c, big)

func clip(s: String, w: float, big := false) -> String:
	if tw(s, big) <= w:
		return s
	while s.length() > 0 and tw(s + "…", big) > w:
		s = s.substr(0, s.length() - 1)
	return s + "…"

func icon(rows: Array, x: float, y: float, c: Color) -> void:
	for j in rows.size():
		var row: String = rows[j]
		for i in row.length():
			if row[i] == "#":
				draw_rect(Rect2(roundf(x) + i, roundf(y) + j, 1, 1), c)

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
func draw_lines(lines: Array, x: float, y: float, c: Color, th: Dictionary, region: Rect2) -> void:
	for li in lines.size():
		var xx := x
		var yy := y + li * 12
		for seg in lines[li][0]:
			var s: String = seg[0]
			var id: String = seg[1]
			var w := tw(s)
			if id != "":
				var have: bool = S.got.has(id)
				if have:
					fill(Rect2(xx - 1, yy, w + 1, 11), th["got"])
				for k in int(w):
					if have or k % 2 == 0:
						draw_rect(Rect2(xx + k, yy + 11, 1, 1), th["pick"])
				hit(Rect2(xx - 2, yy - 1, w + 4, 14), S.collect.bind(id), region)
			tx(xx, yy, s, c)
			xx += w

# ---------- 전체 ----------
func _draw() -> void:
	hits.clear()
	_regions.clear()
	if rise > 0.0:
		fill(Rect2(0, 0, 320, 240), Color(0, 0, 0, 0.72 * rise))
		var ph := up if up != "" else _last_up
		var e := 1.0 - pow(1.0 - rise, 3.0)
		_draw_phone(ph, 22, roundf((1.0 - e) * 250.0))
		if up != "":
			_draw_side()
	else:
		_draw_hud()
	if book:
		_draw_book()
	_draw_toast()

var _last_up := "choa"

# ---------- 방에 있을 때의 화면 ----------
func _draw_hud() -> void:
	tx_out(5, 4, S.now(), C(30, 30, 29), true)
	# 오른쪽 아래: 휴대폰들과 수첩
	var x := 298.0
	var items: Array = [["book", ""]]
	items.push_front(["choa", "choa"])
	if have_unni:
		items.push_front(["unni", "unni"])
	x = 316.0 - items.size() * 17.0
	for it in items:
		var r := Rect2(x, 214, 14, 22)
		if it[0] == "book":
			rr(Rect2(x + 1, 217, 12, 17), 1, C(20, 15, 9))
			fill(Rect2(x + 3, 219, 8, 13), PAPER)
			fill(Rect2(x + 4, 222, 6, 1), INK_DIM)
			fill(Rect2(x + 4, 225, 6, 1), INK_DIM)
			fill(Rect2(x + 4, 228, 4, 1), INK_DIM)
			hit(r, _open_book)
		else:
			var ph: String = it[1]
			var th: Dictionary = TH[ph]
			var n := S.unread_all(ph)
			var shake := 0.0
			if banner.get("phone", "") == ph and clock < banner.get("until", 0.0):
				shake = (1.0 if int(clock * 20) % 2 == 0 else -1.0) if clock < banner["until"] - 3.0 else 0.0
			rr(Rect2(x + 1 + shake, 214, 12, 21), 2, th["body"])
			fill(Rect2(x + 3 + shake, 217, 8, 14), th["acc"] if n > 0 else C(6, 8, 10))
			if n > 0:
				var s := str(n)
				rr(Rect2(x + 8, 211, tw(s) + 4, 9), 2, RED)
				tx(x + 10, 210, s, Color.WHITE)
			hit(r, open.bind(ph, ""))
		x += 17.0
	# 알림
	if not banner.is_empty() and clock < banner["until"]:
		var r := Rect2(64, 4, 192, 24)
		rr(r, 3, C(4, 5, 7, 0.92))
		var who := "초아 휴대폰" if banner["phone"] == "choa" else "언니 휴대폰"
		tx(r.position.x + 5, r.position.y + 1, who + " · " + banner["who"], C(18, 20, 22))
		tx(r.position.x + 5, r.position.y + 12, clip(banner["text"], 182), C(30, 30, 30))
		var bp: String = banner["phone"]
		var bc: String = banner["chat"]
		if bp == "choa" or have_unni:
			hit(r, open.bind(bp, bc))
	# 초아의 생각
	if clock < thought_until and S.thoughts.size():
		var t: String = S.thoughts[-1]["t"]
		var lines := wrapt(t, 288)
		var h := lines.size() * 12 + 6
		var r := Rect2(12, 222 - h, 296, h)
		rr(r, 2, C(2, 2, 3, 0.8))
		draw_lines(lines, 18, r.position.y + 3, C(30, 29, 26), TH["unni"], Rect2())

func _draw_toast() -> void:
	if toast.is_empty() or clock > toast["until"]:
		return
	var s: String = toast["t"]
	if up != "" and not book:
		var lines := wrapt(s, 104)
		var h := lines.size() * 12 + 4
		rr(Rect2(204, 4, 112, h), 2, C(3, 3, 4, 0.9))
		draw_lines(lines, 208, 6, YELLOW, TH["unni"], Rect2())
	else:
		var w := minf(tw(s) + 10, 300)
		rr(Rect2(160 - w / 2, 30 if not book else 222, w, 14), 2, C(3, 3, 4, 0.9))
		tx(165 - w / 2, 32 if not book else 224, clip(s, 290), YELLOW)

# 휴대폰을 들고 있을 때 오른쪽: 초아의 생각과 버튼
func _draw_side() -> void:
	fill(Rect2(201, 0, 119, 240), C(1, 1, 2, 0.55))
	var y := 34.0
	var n := 0
	for i in range(S.thoughts.size() - 1, -1, -1):
		if n >= 4 or y > 190:
			break
		var t: Dictionary = S.thoughts[i]
		var lines := wrapt(t["t"], 104)
		var c := C(30, 29, 26) if n == 0 else C(18, 18, 17)
		fill(Rect2(204, y + 1, 1, lines.size() * 12 - 2), c)
		draw_lines(lines, 208, y, c, TH["unni"], Rect2())
		y += lines.size() * 12 + 6
		n += 1
	# 다른 휴대폰에 온 알림
	var other := "choa" if up == "unni" else "unni"
	if not banner.is_empty() and clock < banner["until"] and banner["phone"] == other and (other == "choa" or have_unni):
		var r := Rect2(204, 186, 112, 24)
		rr(r, 2, TH[other]["body"])
		tx(208, 187, clip(("초아 폰 · " if other == "choa" else "언니 폰 · ") + banner["who"], 104), TH[other]["edge"])
		tx(208, 198, clip(banner["text"], 104), Color.WHITE)
		var bc: String = banner["chat"]
		hit(r, open.bind(other, bc))
	var bx := 204.0
	var btns: Array = [["내리기", down], ["수첩", _open_book]]
	if have_unni:
		btns.append(["초아 폰" if up == "unni" else "언니 폰", open.bind(other, "")])
	else:
		btns.append(["", null])
	for b in btns:
		if b[1] == null:
			continue
		var w := tw(b[0]) + 8
		var r := Rect2(bx, 222, w, 14)
		rr(r, 2, C(7, 8, 10))
		tx(bx + 4, 224, b[0], C(26, 27, 28))
		hit(r, b[1])
		bx += w + 3

# ---------- 휴대폰 ----------
const SW := 164.0

func _draw_phone(ph: String, px: float, oy: float) -> void:
	var th: Dictionary = TH[ph]
	var sx := px + 6
	var sy := oy + 11
	var v: Dictionary = nav[ph]
	# 몸체
	rr(Rect2(px, oy, 176, 270), 9, th["edge"])
	rr(Rect2(px + 1, oy + 1, 174, 268), 8, th["body"])
	fill(Rect2(sx, sy, SW, 260), th["bg"])
	var view: String = v["view"]
	match view:
		"lock": _v_lock(ph, sx, sy)
		"home": _v_home(ph, sx, sy)
		"chats": _v_chats(ph, sx, sy)
		"chat": _v_chat(ph, sx, sy)
		"sms": _v_sms(ph, sx, sy)
		"calls": _v_calls(ph, sx, sy)
		"photos": _v_photos(ph, sx, sy)
		"settings": _v_settings(ph, sx, sy)
	# 상태 표시줄
	var dark := view in ["lock", "home"]
	fill(Rect2(sx, sy, SW, 10), Color(0, 0, 0, 0) if dark else th["bar"])
	var sc: Color = C(28, 29, 30) if dark else th["text"]
	tx(sx + 4, sy, S.now(), sc)
	tx(sx + SW - 56, sy, "언니 폰" if ph == "unni" else "초아 폰", th["dim"] if not dark else C(18, 20, 22))
	# 배터리 (언니 폰은 충전 중 31%)
	var bx := sx + SW - 17
	frame(Rect2(bx, sy + 2, 12, 6), sc)
	fill(Rect2(bx + 12, sy + 4, 1, 2), sc)
	fill(Rect2(bx + 2, sy + 4, 3 if ph == "unni" else 7, 2), YELLOW if ph == "unni" else sc)
	# 위쪽 테두리: 스피커
	fill(Rect2(px, oy, 176, 11), th["body"])
	rr(Rect2(px, oy, 176, 12), 9, th["edge"])
	rr(Rect2(px + 1, oy + 1, 174, 11), 8, th["body"])
	fill(Rect2(px + 74, oy + 4, 28, 2), C(1, 1, 2))
	fill(Rect2(px + 1, oy + 9, 1, 2), th["edge"])
	fill(Rect2(px + 174, oy + 9, 1, 2), th["edge"])
	# 같은 휴대폰에 온 알림은 화면 위에 잠깐
	if not banner.is_empty() and banner["phone"] == ph and clock < banner["until"] and not (view == "chat" and v["chat"] == banner["chat"]) and view != "lock":
		var r := Rect2(sx + 3, sy + 11, SW - 6, 24)
		rr(r, 3, C(2, 3, 4, 0.94))
		tx(r.position.x + 4, r.position.y + 1, clip(banner["who"], 150), C(18, 22, 24))
		tx(r.position.x + 4, r.position.y + 12, clip(banner["text"], 150), C(30, 30, 30))
		var bc: String = banner["chat"]
		hit(r, _goto_chat.bind(ph, bc))
	if confirm != "":
		_confirm_box(ph, sx, sy)

func _header(ph: String, sx: float, sy: float, title: String, back: String, right := "") -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(sx, sy + 10, SW, 16), th["head"])
	fill(Rect2(sx, sy + 26, SW, 1), th["line"])
	icon(IC_BACK, sx + 5, sy + 14, th["text"])
	hit(Rect2(sx, sy + 10, 20, 16), _go.bind(ph, back))
	tx(sx + 15, sy + 12, clip(title, SW - 20 - tw(right) - 8, true), th["text"], true)
	if right != "":
		var lv: int = S.mood(nav[ph]["chat"])[1]
		var col: Color = [C(8, 14, 12), C(20, 16, 4), C(24, 10, 4), RED][lv]
		var w := tw(right) + 6
		rr(Rect2(sx + SW - w - 4, sy + 13, w, 11), 2, col)
		tx(sx + SW - w - 1, sy + 13, right, Color.WHITE)

# 밤하늘 배경 (색 띠는 디더링이 부드럽게 이어 준다)
func _wall(sx: float, sy: float) -> void:
	for i in 24:
		var k := i / 23.0
		fill(Rect2(sx, sy + i * 10, SW, 10), C(3, 4, 8).lerp(C(6, 12, 13), k))

func _v_lock(ph: String, sx: float, sy: float) -> void:
	_wall(sx, sy)
	icon(IC_LOCK, sx + SW / 2 - 3, sy + 16, C(22, 24, 26))
	var t := S.now()
	tx(sx + SW / 2 - tw(t, true, 24) / 2, sy + 26, t, C(30, 30, 30), true, 24)
	tx(sx + SW / 2 - tw("금요일") / 2, sy + 52, "금요일", C(20, 22, 24))
	var y := sy + 68
	var ids: Array = S.chats[ph].keys().filter(func(id): return S.unread(ph, id) > 0)
	ids.sort_custom(func(a, b): return S.chats[ph][a]["last"] > S.chats[ph][b]["last"])
	var cards: Array = []
	for id in ids:
		var ms: Array = S.chats[ph][id]["msgs"]
		cards.append(["말풍선 · %s (%d)" % [S.chat_name(ph, id), S.unread(ph, id)], plain(ms[-1]["t"])])
	var miss := 0
	var who: Array = []
	for c in S.D["calls"]:
		miss += int(c[2])
		who.append("%s %d" % [c[0], c[2]])
	cards.insert(mini(1, cards.size()), ["부재중 전화 (%d)" % miss, ", ".join(who)])
	for c in cards.slice(0, 4):
		rr(Rect2(sx + 5, y, SW - 10, 27), 3, C(10, 12, 15, 0.85))
		tx(sx + 9, y + 2, clip(c[0], SW - 18), C(19, 22, 24))
		tx(sx + 9, y + 14, clip(c[1], SW - 18), C(30, 30, 30))
		y += 30
	if int(clock * 2) % 2 == 0:
		tx(sx + SW / 2 - tw("눌러서 잠금 해제") / 2, 226, "눌러서 잠금 해제", C(18, 20, 22))
	hit(Rect2(sx, sy + 10, SW, 240), _unlock.bind(ph))

func _v_home(ph: String, sx: float, sy: float) -> void:
	_wall(sx, sy)
	var t := S.now()
	tx(sx + SW / 2 - tw(t, true, 24) / 2, sy + 22, t, C(30, 30, 30), true, 24)
	tx(sx + SW / 2 - tw("금요일") / 2, sy + 48, "금요일", C(20, 22, 24))
	var apps: Array = [["chats", "말풍선", IC_CHAT, C(6, 18, 16), S.unread_all(ph)], ["sms", "문자", IC_SMS, C(8, 17, 8), 0],
		["calls", "전화", IC_CALL, C(7, 13, 20), 8], ["photos", "사진", IC_PHOTO, C(24, 16, 10), 0], ["settings", "설정", IC_GEAR, C(13, 14, 16), 0]]
	for i in apps.size():
		var a: Array = apps[i]
		var cx := sx + 6 + (i % 4) * 39
		var cy := sy + 72 + int(i / 4) * 46
		rr(Rect2(cx + 6, cy, 26, 26), 5, a[3])
		var ic: Array = a[2]
		icon(ic, cx + 19 - ic[0].length() / 2, cy + 13 - ic.size() / 2, Color.WHITE)
		tx(cx + 19 - tw(a[1]) / 2, cy + 28, a[1], C(28, 29, 30))
		if a[4] > 0:
			var s := str(a[4])
			rr(Rect2(cx + 26, cy - 3, tw(s) + 4, 10), 2, RED)
			tx(cx + 28, cy - 3, s, Color.WHITE)
		var id: String = a[0]
		hit(Rect2(cx + 2, cy - 2, 34, 42), _go.bind(ph, id))

func _v_chats(ph: String, sx: float, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var ct := sy + 27
	var region := Rect2(sx, ct, SW, 240 - ct)
	var ids: Array = S.chats[ph].keys()
	ids.sort_custom(func(a, b): return S.chats[ph][a]["last"] > S.chats[ph][b]["last"])
	var v: Dictionary = nav[ph]
	var total := ids.size() * 24.0
	v["max"] = maxf(0.0, total - region.size.y)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	_regions["content"] = region
	var y: float = ct - v["scroll"]
	for id in ids:
		var ms: Array = S.chats[ph][id]["msgs"]
		var last: Dictionary = {}
		for m in ms:
			if m["f"] in ["me", "them", "del"]:
				last = m
		var name := S.chat_name(ph, id)
		_avatar(ph, id, name, sx + 4, y + 3)
		tx(sx + 25, y + 1, clip(name, 96), th["text"])
		tx(sx + 25, y + 12, clip(plain(last.get("t", "")), 108), th["dim"])
		var w: String = last.get("w", "")
		tx(sx + SW - 4 - tw(w), y + 1, w, th["dim"])
		var u := S.unread(ph, id)
		if u > 0:
			var s := str(u)
			rr(Rect2(sx + SW - 8 - tw(s), y + 12, tw(s) + 5, 10), 3, RED)
			tx(sx + SW - 5 - tw(s) - 1, y + 12, s, Color.WHITE)
		fill(Rect2(sx + 25, y + 23, SW - 29, 1), th["line"])
		hit(Rect2(sx, y, SW, 24), _goto_chat.bind(ph, id), region)
		y += 24
	_header(ph, sx, sy, "말풍선", "home" if ph == "unni" else "")

const AV_COL := {"mj": [8, 12, 20], "mom": [20, 12, 14], "cho": [24, 16, 8], "hn": [8, 17, 12], "di": [18, 10, 20],
	"dg": [12, 12, 12], "bt": [10, 9, 6], "sh": [6, 9, 12], "tk": [14, 8, 8], "team": [6, 14, 18], "unni": [12, 15, 20]}

func _avatar(ph: String, id: String, name: String, x: float, y: float) -> void:
	var c: Array = AV_COL.get(id, [12, 12, 12])
	rr(Rect2(x, y, 17, 17), 4, C(c[0], c[1], c[2]))
	var g := name.substr(0, 1)
	tx(x + 9 - tw(g) / 2, y + 3, g, Color.WHITE)

# 메시지 한 개의 크기를 미리 잰다
func _measure(m: Dictionary, group: bool) -> Dictionary:
	var f: String = m["f"]
	if f == "day":
		return {"h": 17}
	if f == "note":
		return {"h": 14, "lines": wrapt(m["t"], 140)}
	var lines := wrapt(m["t"], 112 if f != "del" else 140)
	var h := lines.size() * 12 + 4
	if f == "them" and group and m.has("by"):
		h += 11
	return {"h": h + 3, "lines": lines}

func _draw_msgs(ph: String, list: Array, sx: float, ct: float, cb: float, group: bool, key: String) -> void:
	var th: Dictionary = TH[ph]
	var v: Dictionary = nav[ph]
	var meas: Array = []
	var total := 6.0
	for m in list:
		var mm := _measure(m, group)
		meas.append(mm)
		total += mm["h"]
	var area := cb - ct
	v["max"] = maxf(0.0, total - area)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	_regions["content"] = Rect2(sx, ct, SW, area)
	var region := Rect2(sx, ct, SW, area)
	# 대화방은 아래(가장 새 말)에 붙여 둔다. scroll은 아래에서 올린 만큼
	var y: float = (cb - total + v["scroll"]) if total > area else ct
	y += 3
	for i in list.size():
		var m: Dictionary = list[i]
		var mm: Dictionary = meas[i]
		var f: String = m["f"]
		if y > 260 or y + mm["h"] < ct - 30:
			y += mm["h"]
			continue
		match f:
			"day":
				var t: String = m["t"]
				var w := tw(t)
				fill(Rect2(sx + 8, y + 7, SW / 2 - w / 2 - 12, 1), th["line"])
				fill(Rect2(sx + SW / 2 + w / 2 + 4, y + 7, SW / 2 - w / 2 - 12, 1), th["line"])
				tx(sx + SW / 2 - w / 2, y + 2, t, th["dim"])
			"note":
				var lines: Array = mm["lines"]
				draw_lines(lines, sx + SW / 2 - wrap_w(lines) / 2, y + 1, th["dim"], th, region)
			"them", "del":
				var yy := y
				if group and m.has("by"):
					tx(sx + 4, yy, m["by"], th["dim"])
					yy += 11
				var lines: Array = mm["lines"]
				var bw := wrap_w(lines) + 8
				var bh := lines.size() * 12 + 4
				if f == "del":
					bw += 8
					frame(Rect2(sx + 4, yy, bw, bh), th["line"])
					icon(IC_DEL, sx + 8, yy + 4, th["dim"])
					draw_lines(lines, sx + 16, yy + 2, th["dim"], th, region)
				else:
					rr(Rect2(sx + 4, yy, bw, bh), 3, th["them"])
					draw_lines(lines, sx + 8, yy + 2, th["them_t"], th, region)
				var w2: String = m.get("w", "")
				var tx0 := sx + 4 + bw + 3
				_time(ph, m, tx0, yy + bh - 11, false)
			"me":
				var lines: Array = mm["lines"]
				var bw := wrap_w(lines) + 8
				var bh := lines.size() * 12 + 4
				var bx := sx + SW - 4 - bw
				rr(Rect2(bx, y, bw, bh), 3, th["me"])
				draw_lines(lines, bx + 4, y + 2, th["me_t"], th, region)
				_time(ph, m, bx - 3, y + bh - 11, true)
		y += mm["h"]

# 보낸 시각 (답장 시각도 단서라 누를 수 있다) + 안 읽은 '1'
func _time(ph: String, m: Dictionary, x: float, y: float, right: bool) -> void:
	var th: Dictionary = TH[ph]
	var w: String = m.get("w", "")
	var one: bool = m["f"] == "me" and not m.get("read", true)
	var ww := tw(w)
	var x0 := x - ww if right else x
	tx(x0, y, w, th["dim"])
	if m.has("pick"):
		var id: String = m["pick"]
		var have: bool = S.got.has(id)
		for k in int(ww):
			if have or k % 2 == 0:
				draw_rect(Rect2(x0 + k, y + 11, 1, 1), th["pick"])
		hit(Rect2(x0 - 1, y - 1, ww + 2, 14), S.collect.bind(id), _regions.get("content", Rect2()))
	if one:
		tx(x0 - 6 if right else x0 + ww + 2, y, "1", YELLOW)

func _v_chat(ph: String, sx: float, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var v: Dictionary = nav[ph]
	var id: String = v["chat"]
	var c: Dictionary = S.D[ph]["chats"][id]
	var ct := sy + 27
	var cb := 240.0
	var cmp: Dictionary = v["cmp"]
	var panel := 0.0
	var choice := S.choice_for(ph, id)
	if ph == "unni":
		panel = 124.0 if not cmp.is_empty() else 20.0
	elif not choice.is_empty():
		panel = _choice_h(choice)
	cb -= panel
	_draw_msgs(ph, S.chats[ph][id]["msgs"], sx, ct, cb, c.get("group", false), id)
	if ph == "unni":
		if cmp.is_empty():
			_compose_bar(ph, sx, cb, id)
		else:
			_composer(ph, sx, cb, id)
	elif not choice.is_empty():
		_choices(ph, sx, cb, id, choice)
	var mood := ""
	if S.sus.has(id) and id != "team":
		mood = S.mood(id)[0]
	_header(ph, sx, sy, S.chat_name(ph, id), "chats", mood)

func _compose_bar(ph: String, sx: float, y: float, id: String) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(sx, y, SW, 20), th["head"])
	fill(Rect2(sx, y, SW, 1), th["line"])
	if id == "cho":
		tx(sx + 6, y + 5, "막내한텐 언니인 척할 필요 없다", th["dim"])
		return
	var r := Rect2(sx + 4, y + 3, SW - 8, 15)
	rr(r, 3, th["acc"])
	var s := "언니인 척 답장하기"
	tx(sx + SW / 2 - tw(s) / 2, y + 5, s, th["acc_t"])
	hit(r, _open_cmp.bind(ph))

func chip(x: float, y: float, label: String, on: bool, th: Dictionary, cb: Callable, region: Rect2) -> float:
	var w := tw(label) + 8
	if on:
		rr(Rect2(x, y, w, 14), 3, th["acc"])
		tx(x + 4, y + 2, label, th["acc_t"])
	else:
		rr(Rect2(x, y, w, 14), 3, th["line"])
		rr(Rect2(x + 1, y + 1, w - 2, 12), 2, th["bg"])
		tx(x + 4, y + 2, label, th["text"])
	hit(Rect2(x, y, w, 14), cb, region)
	return w

# 언니인 척 답장 조립: 1 뜻 → 2 말 → 3 말투
func _composer(ph: String, sx: float, py: float, id: String) -> void:
	var th: Dictionary = TH[ph]
	var cm: Dictionary = nav[ph]["cmp"]
	var k := S.card(cm["card"])
	fill(Rect2(sx, py, SW, 240 - py), th["head"])
	# 고르는 칸 (굴릴 수 있다)
	var oy := py + 45
	var region := Rect2(sx, oy, SW, 240 - oy)
	_regions["cmp"] = region
	var y: float = oy + 2 - cm["scroll"]
	var x := sx + 4
	var maxx := sx + SW - 4
	match int(cm["step"]):
		0:
			var cards := S.cards_for(id)
			for it in S.D["intents"]:
				if not cards.any(func(kk): return kk["intent"] == it):
					continue
				var w := tw(it) + 8
				if x + w > maxx:
					x = sx + 4
					y += 17
				x += chip(x, y, it, cm["intent"] == it, th, _pick_intent.bind(cm, it), region) + 3
			y += 17
		1:
			for kk in S.cards_for(id):
				if kk["intent"] != cm["intent"]:
					continue
				var label: String = kk.get("label", kk["f"]["기본"])
				var w := tw(label) + 8
				if x + w > maxx:
					x = sx + 4
					y += 17
				x += chip(x, y, label, cm["card"] == kk["id"], th, _pick_card.bind(cm, kk["id"]), region) + 3
			y += 17
		2:
			var rows := 0
			for slot in Story.SLOTS:
				if k.is_empty() or not S.slot_applies(slot, k):
					continue
				var opts := S.slot_options(slot, k)
				if opts.is_empty():
					continue
				rows += 1
				tx(sx + 4, y + 2, slot, th["dim"])
				x = sx + 38
				var base: String = Story.BASE[slot]
				var base_label: String = {"말끝": "그대로", "맞춤법": "됐", "마침표": "없음"}.get(slot, "빼기")
				var all: Array = [base]
				all.append_array(opts)
				for o in all:
					var label: String = base_label if o == base else ("~" + o if slot == "말끝" else o)
					var w := tw(label) + 8
					if x + w > maxx:
						x = sx + 38
						y += 16
					x += chip(x, y, label, cm["s"][slot] == o, th, _pick_slot.bind(cm, slot, o), region) + 3
				y += 17
			if rows == 0:
				var lines := wrapt("수첩에 모은 말투가 없다. 예전 대화에서 밑줄 친 말을 눌러 모으자.", SW - 10)
				draw_lines(lines, sx + 5, y, th["dim"], th, region)
				y += lines.size() * 12
	var total: float = y + cm["scroll"] - oy
	cm["max"] = maxf(0.0, total - region.size.y)
	# 위쪽: 미리보기와 단계 (고르는 칸 위에 덮는다)
	fill(Rect2(sx, py, SW, 45), th["head"])
	fill(Rect2(sx, py, SW, 1), th["line"])
	var text := S.build(k, cm["s"])
	var pr := Rect2(sx + 4, py + 4, SW - 34, 26)
	rr(pr, 3, th["bg"])
	var lines := wrapt(text if text != "" else "…", pr.size.x - 8)
	draw_lines(lines.slice(0, 2), pr.position.x + 4, pr.position.y + 2, th["text"] if text != "" else th["dim"], th, Rect2())
	var sr := Rect2(sx + SW - 28, py + 4, 24, 26)
	rr(sr, 3, th["acc"] if text != "" else th["line"])
	icon(IC_SEND, sr.position.x + 9, sr.position.y + 6, Color.WHITE if text != "" else th["dim"])
	tx(sr.position.x + 3, sr.position.y + 14, "보냄", Color.WHITE if text != "" else th["dim"])
	if text != "":
		hit(sr, _send.bind(ph, id, k, cm))
	var tabs: Array = ["1 뜻", "2 말", "3 말투"]
	var tx0 := sx + 4
	for i in 3:
		var on: bool = int(cm["step"]) == i
		var ok: bool = i == 0 or (i == 1 and cm["intent"] != "") or (i == 2 and cm["card"] != "")
		var col: Color = th["text"] if on else (th["dim"] if ok else th["line"])
		tx(tx0, py + 32, tabs[i], col)
		if on:
			fill(Rect2(tx0, py + 43, tw(tabs[i]), 1), th["acc"])
		if ok:
			hit(Rect2(tx0 - 2, py + 31, tw(tabs[i]) + 4, 14), _pick_step.bind(cm, i))
		tx0 += tw(tabs[i]) + 10
	tx(sx + SW - 30, py + 32, "그만", th["dim"])
	hit(Rect2(sx + SW - 34, py + 31, 34, 14), _close_cmp.bind(ph))
	fill(Rect2(sx, py + 44, SW, 1), th["line"])

func _choice_h(ch: Dictionary) -> float:
	var h := 16.0
	for o in ch["opts"]:
		h += wrapt(o["t"], 140).size() * 12 + 7
	return h + 2

# 초아 휴대폰: 초아 자신의 말이라 조립하지 않고 고른다
func _choices(ph: String, sx: float, py: float, id: String, ch: Dictionary) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(sx, py, SW, 240 - py), th["head"])
	fill(Rect2(sx, py, SW, 1), th["line"])
	tx(sx + 5, py + 3, "답장 고르기 · 안 보내도 된다", th["dim"])
	var y := py + 16
	for i in ch["opts"].size():
		var o: Dictionary = ch["opts"][i]
		var lines := wrapt(o["t"], 140)
		var h := lines.size() * 12 + 4
		var r := Rect2(sx + 6, y, SW - 12, h)
		rr(r, 3, th["me"])
		draw_lines(lines, sx + 10, y + 2, th["me_t"], th, Rect2())
		hit(r, _choose.bind(ph, id, i))
		y += h + 3

func _v_sms(ph: String, sx: float, sy: float) -> void:
	_draw_msgs(ph, S.D["sms"], sx, sy + 27, 220, false, "sms")
	var th: Dictionary = TH[ph]
	fill(Rect2(sx, 220, SW, 20), th["head"])
	fill(Rect2(sx, 220, SW, 1), th["line"])
	tx(sx + 6, 225, "문자는 메신저에 남지 않는다", th["dim"])
	_header(ph, sx, sy, "막내 · 문자", "home")

func _v_calls(ph: String, sx: float, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var y := sy + 30
	for c in S.D["calls"]:
		icon(IC_CALL, sx + 6, y + 3, RED)
		tx(sx + 22, y + 1, "%s (%d)" % [c[0], c[2]], th["text"])
		tx(sx + 22, y + 12, "부재중 · 마지막 " + String(c[1]), RED)
		fill(Rect2(sx + 22, y + 24, SW - 26, 1), th["line"])
		y += 26
	_header(ph, sx, sy, "전화 · 통화 기록", "home")

func _v_photos(ph: String, sx: float, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var ps: Array = S.D["photos"]
	for i in ps.size():
		var p: Dictionary = ps[i]
		var x := sx + 5 + (i % 2) * 79
		var y := sy + 31 + int(i / 2) * 66
		var r := Rect2(x, y, 75, 50)
		if p.get("lock", false):
			fill(r, C(6, 7, 9))
			icon(IC_LOCK, x + 34, y + 20, th["dim"])
		else:
			var c := Color.html(p["col"])
			for j in 10:
				fill(Rect2(x, y + j * 5, 75, 5), c.lerp(Color.BLACK, j / 14.0))
			# 사람은 흐리게만: 얼굴이 보이지 않는 색 덩어리
			for k in (2 if i != 2 else 4):
				var bx := x + 14 + k * (50 / (2 if i != 2 else 4))
				fill(Rect2(bx, y + 18, 10, 9), c.lerp(Color(0.95, 0.82, 0.7), 0.45))
				fill(Rect2(bx - 3, y + 27, 16, 23), c.lerp(Color.BLACK, 0.35))
		tx(x, y + 52, clip(p["cap"], 75), th["dim"])
	_header(ph, sx, sy, "사진", "home")

func _v_settings(ph: String, sx: float, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var y := sy + 31
	tx(sx + 6, y, "말풍선 · 로그인된 기기", th["dim"])
	y += 14
	var icons: Array = [IC_MOBILE, IC_PC, IC_LAPTOP]
	for i in S.D["devices"].size():
		var d: Array = S.D["devices"][i]
		var ic: Array = icons[i]
		icon(ic, sx + 6 + (12 - ic[0].length()) / 2, y + 6, th["text"])
		tx(sx + 24, y + 1, d[0], th["text"])
		tx(sx + 24, y + 12, String(d[1]).replace("{laptop}", S.laptop_at), th["dim"] if i > 0 else th["acc"])
		fill(Rect2(sx + 24, y + 24, SW - 28, 1), th["line"])
		y += 27
	y += 8
	var lines := wrapt("기기 종류와 마지막 활동 시각만 보인다. 누구 것인지, 어디 있는지는 안 보인다.", SW - 12)
	draw_lines(lines, sx + 6, y, th["dim"], th, Rect2())
	y += lines.size() * 12 + 10
	var r := Rect2(sx + 6, y, SW - 12, 16)
	frame(r, RED)
	var s := "다른 기기 모두 로그아웃"
	tx(sx + SW / 2 - tw(s) / 2, y + 3, s, RED)
	hit(r, _ask_logout)
	_header(ph, sx, sy, "설정", "home")

func _confirm_box(ph: String, sx: float, sy: float) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(sx, sy, SW, 240 - sy), Color(0, 0, 0, 0.6))
	var r := Rect2(sx + 8, 80, SW - 16, 80)
	rr(r, 3, th["head"])
	var lines := wrapt("다른 기기에서 모두 로그아웃합니다. 로그아웃된 기기에는 알림이 뜹니다.", r.size.x - 12)
	draw_lines(lines, r.position.x + 6, r.position.y + 6, th["text"], th, Rect2())
	var b1 := Rect2(r.position.x + 6, r.end.y - 20, 60, 15)
	var b2 := Rect2(r.end.x - 66, r.end.y - 20, 60, 15)
	rr(b1, 2, RED)
	tx(b1.position.x + 30 - tw("로그아웃") / 2, b1.position.y + 2, "로그아웃", Color.WHITE)
	rr(b2, 2, th["line"])
	tx(b2.position.x + 30 - tw("취소") / 2, b2.position.y + 2, "취소", th["text"])
	hits.clear()   # 확인 창이 떠 있는 동안 다른 곳은 누를 수 없다
	hit(b1, _logout_refused)
	hit(b2, _close_confirm)

# ---------- 수첩 ----------
const BOOK_ROWS := ["cho", "mom", "mj", "hn", "di", "dg", "bt", "dg_self"]

func _draw_book() -> void:
	fill(Rect2(0, 0, 320, 240), Color(0, 0, 0, 0.5))
	var r := Rect2(6, 5, 308, 230)
	rr(r, 3, C(20, 15, 9))
	rr(Rect2(8, 7, 304, 226), 2, PAPER)
	txb(14, 10, "초아의 수첩", INK)
	var tabs: Array = ["말투", "단서", "생각"]
	var x := 120.0
	for i in 3:
		var on := book_tab == i
		var w := tw(tabs[i]) + 10
		rr(Rect2(x, 10, w, 14), 2, INK if on else C(25, 23, 18))
		tx(x + 5, 12, tabs[i], PAPER if on else INK)
		hit(Rect2(x, 10, w, 14), _pick_tab.bind(i))
		x += w + 3
	var cr := Rect2(270, 10, 38, 14)
	rr(cr, 2, C(25, 23, 18))
	tx(276, 12, "닫기", INK)
	hit(cr, _close_book)
	fill(Rect2(12, 27, 296, 1), INK_DIM)
	var region := Rect2(8, 29, 304, 204)
	_regions["book"] = region
	var y: float = 32 - book_scroll
	var start := y
	match book_tab:
		0:
			var cats: Array = S.D["cats"]
			var cw2 := 52.0
			for j in cats.size():
				tx(58 + j * cw2, y, cats[j], INK_DIM)
			y += 14
			var cur := ""
			if up == "unni" and nav["unni"]["view"] == "chat":
				cur = nav["unni"]["chat"]
			for p in BOOK_ROWS:
				if p == cur:
					fill(Rect2(10, y - 1, 300, 14), C(31, 29, 18))
				tx(14, y, S.D["pairs"][p], INK)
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
						tx(58 + j * cw2, y, "?", INK_DIM)
					elif s != "":
						tx(58 + j * cw2, y, clip(s, cw2 - 3), INK)
				fill(Rect2(12, y + 13, 296, 1), C(25, 23, 18))
				y += 15
			y += 6
			var lines := wrapt("대화방에서 밑줄 친 말을 누르면 여기에 적힌다. 언니인 척 답장할 때는 여기에 적힌 말만 쓸 수 있다.", 290)
			draw_lines(lines, 14, y, INK_DIM, TH["choa"], Rect2())
			y += lines.size() * 12
		1:
			if S.clues.is_empty():
				tx(14, y, "아직 없다.", INK_DIM)
				y += 14
			for id in S.clues:
				var c: Dictionary = S.D["clues"][id]
				txb(14, y, c["name"], INK)
				y += 14
				var lines := wrapt(c["text"], 288)
				draw_lines(lines, 20, y, C(10, 10, 10), TH["choa"], Rect2())
				y += lines.size() * 12 + 5
		2:
			for i in range(S.thoughts.size() - 1, -1, -1):
				var t: Dictionary = S.thoughts[i]
				tx(14, y, t["w"], INK_DIM)
				var lines := wrapt(t["t"], 254)
				draw_lines(lines, 50, y, INK, TH["choa"], Rect2())
				y += lines.size() * 12 + 4
	book_max = maxf(0.0, y + book_scroll - start - region.size.y + 6)
	# 넘친 글은 종이 테두리로 덮는다
	fill(Rect2(8, 233, 304, 7), Color(0, 0, 0, 0))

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
