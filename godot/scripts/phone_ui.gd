# 「1」 손에 드는 두 휴대폰(언니 것, 초아 것)과 초아의 수첩.
# 320×240 좌표로 그리되 글씨는 IBM Plex Sans KR을 창 해상도 그대로 띄운다. 디더링은 방에만 건다.
# 모든 버튼은 그릴 때 hits에 자리를 남기고, 클릭은 그 자리로 찾는다(웹 프로토타입과 같은 방식).
#
# 읽기 쉽게 하려고 지키는 것 (2판):
# - 글씨 크기는 세 단계. 제목·이름 12px, 본문 11px, 시각·표시 8px.
# - 본문 줄 간격 13px(글자 11 + 2), 말풍선 안 여백 가로 5 · 세로 3, 다른 사람 말 사이 7px.
# - 글씨 뒤에는 반투명이 아닌 꽉 찬 색만 깐다(반투명은 디더링 잡음이 생겨 글씨가 지글거린다).
# - 한 번에 보이는 글을 줄인다: 오른쪽 칸에는 지금 생각 하나만. 지난 생각은 수첩에.
class_name PhoneUI
extends Control

signal put_down
signal started(skip: bool)      # 시작 화면에서 시작을 눌렀다
signal skipped                  # 멈춤 화면에서 프롤로그를 건너뛰었다
signal cine_done(id: String)

var S: Story
var FR: Font                  # 본문
var FM: Font                  # 이름, 제목, 작은 글씨
var FB: Font                  # 굵은 제목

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
const IC_MEMO := ["##########", "#........#", "#.######.#", "#........#", "#.######.#", "#........#", "#.####...#", "#........#", "##########"]
const IC_SOUND := ["...#....", "..##..#.", "####...#", "####.#.#", "####.#.#", "####...#", "..##..#.", "...#...."]

# ---------- 상태 ----------
var hits: Array = []          # [Rect2, Callable]
var up := ""                  # 손에 든 휴대폰: "" | unni | choa
var rise := 0.0               # 올리는 동작 0..1
var have_unni := false
var unlocked := false
var book := false
var book_tab := 4             # 처음 펼치면 '할 일'
var book_scroll := 0.0
var book_max := 0.0
var nav := {
	"unni": {"view": "lock", "chat": "", "scroll": 0.0, "max": 0.0, "cmp": {}},
	"choa": {"view": "chats", "chat": "", "scroll": 0.0, "max": 0.0, "cmp": {}},
}
var confirm := ""
var pad := {}                 # 번호 칸: {"for": "lock"|"album", "in": "", "msg": ""}
var title := false            # 시작 화면
var title_mode := "story"
var title_page := 0           # 0 제목, 1 안내와 모드
var seen_pro := false         # 프롤로그를 본 적이 있다 (건너뛰기를 보여 준다)
var prompt := {}              # 조작 안내 {keys, t}
var cards: Array = []         # 까만 화면의 글 [{lines, cb, at}]
var cine := {}                # 이야기를 멈추고 보여 주는 장면 {id, p, at}
var lock_code = null          # 도어락에 누른 번호 (도어락을 볼 때만)
var _task_t := ""             # 지금 보여 주는 할 일과, 크게 보여 줄 남은 시간
var _task_show := 0.0
var _task_h := 0.0
var pause := false            # 잠깐 멈춤 (걷다가 Esc, 다른 창으로 갔을 때)
var sens := 1.0               # 마우스 빠르기
var rec_on := false           # 클릭 점검(playtest.gd): 그린 글자와 상자를 순서대로 적는다
var rec: Array = []           # [Rect2, 글자] (상자는 글자가 "")
var toast := {}               # {t, until}
var banner := {}              # {phone, chat, who, text, until}
var thought_until := 0.0
var clock := 0.0
var _regions := {}            # 휠로 굴릴 자리: 이름 → Rect2
var _last_up := "choa"
var sound := {}               # [소리] 자막 {t, until}
var rep := {"how": "", "facts": [], "quiet": false}   # 112 신고 화면에서 고르는 중인 것
var ded_sel := {}             # 추리: id → {a, c}
var ded_at := ""              # 추리: 펼친 물음 (한 번에 하나만 펼친다)
var laptop := false           # 언니 노트북 화면을 보는 중
var lap_in := ""              # 노트북 비밀번호 입력
var lap_sel := ""             # 노트북에서 고른 파일
var lap_send := false         # '자료 보내기'를 누른 상태

func setup(story: Story, fr: Font, fm: Font, fb: Font) -> void:
	S = story
	FR = fr
	FM = fm
	FB = fb
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	S.changed.connect(queue_redraw)
	S.thought.connect(_on_thought)
	S.flashed.connect(_on_flash)
	S.notified.connect(_on_notify)
	S.heard.connect(_on_heard)
	S.cine.connect(_on_cine)

func talking() -> bool:
	return not S.talk.is_empty()

func blocking() -> bool:
	return title or pause or cards.size() > 0 or not cine.is_empty() or up != "" or book or talking() or laptop or not S.ending.is_empty()

func _process(delta: float) -> void:
	clock += delta
	if have_unni and S.flags.has("gave_phone"):
		have_unni = false   # 언니 휴대폰을 도겸에게 건넸다
		if up == "unni":
			down()
	var target := 1.0 if up != "" else 0.0
	if cards.size() and not pause and clock - float(cards[0]["at"]) > float(cards[0]["dur"]):
		_card_next(true)
	if not cine.is_empty() and clock - float(cine["at"]) > CINE_LEN[cine["p"]]:
		_cine_next()
	var k := S.task()
	var kt := String(k.get("t", "")) + String(k.get("sub", ""))
	if kt != _task_t and not blocking():
		_task_t = kt
		_task_show = 8.0 if kt != "" else 0.0
	if _task_show > 0.0 and not blocking() and (banner.is_empty() or clock >= banner["until"]):
		_task_show -= delta
	if rise != target:
		rise = move_toward(rise, target, delta / 0.18)
	queue_redraw()

# ---------- 그리기 도구 ----------
func fill(r: Rect2, c: Color) -> void:
	if rec_on and c.a > 0.5:
		rec.append([r, ""])
	draw_rect(Rect2(r.position.round(), r.size.round()), c)

# 픽셀 둥근 사각형
func rr(r: Rect2, rad: int, c: Color) -> void:
	if rec_on:
		rec.append([r, ""])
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

# 글씨: k = 7(시각·표시), 9(본문), 11(이름·제목), 12(굵은 제목), 24(큰 시계)
func _font(k: int) -> Font:
	match k:
		7, 11: return FM
		12: return FB
	return FR

const SIZES := {7: 8, 9: 11, 11: 12, 12: 13, 24: 26}
# 줄 위쪽에서 글자 밑선까지. 한글이 줄 칸 한가운데 오게 맞춘 값
const BASE := {7: 7.0, 9: 9.0, 11: 10.5, 12: 11.0, 24: 21.0}

func _size(k: int) -> int:
	return SIZES[k]

func tx(x: float, y: float, s: String, c: Color, k := 9) -> void:
	if rec_on:
		rec.append([Rect2(x, y, tw(s, k), {7: 8, 9: 10, 11: 12, 12: 12, 24: 24}[k]), s])
	draw_string(_font(k), Vector2(x, y + BASE[k]), s, HORIZONTAL_ALIGNMENT_LEFT, -1, _size(k), c)

func tw(s: String, k := 9) -> float:
	return _font(k).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, _size(k)).x

# 방 위에 바로 올리는 글씨: 얇은 검은 테를 두른다
func tx_out(x: float, y: float, s: String, c: Color, k := 11) -> void:
	draw_string_outline(_font(k), Vector2(x, y + BASE[k]), s, HORIZONTAL_ALIGNMENT_LEFT, -1, _size(k), 3, Color(0, 0, 0, 0.85))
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
	return FR.get_char_size(ch.unicode_at(0), SIZES[9]).x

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
			if id != "" and not S.can_collect(id):
				id = ""
			if id != "":
				var have: bool = S.got.has(id)
				if have:
					fill(Rect2(xx - 1, yy - 1, w + 2, 12), th["got"])
				# 마침표 하나처럼 좁은 글은 밑줄과 누르는 자리를 넓힌다
				var ex := maxf(0.0, (7.0 - w) / 2)
				for k in int(w + ex * 2):
					if have or k % 2 == 0:
						draw_rect(Rect2(xx - ex + k, yy + 11, 1, 1), th["pick"])
				hit(Rect2(xx - 2 - ex, yy - 2, w + 4 + ex * 2, LH + 1), S.collect.bind(id), region)
			tx(xx, yy, s, c)
			xx += w

# ---------- 전체 ----------
func _draw() -> void:
	hits.clear()
	rec.clear()
	_regions.clear()
	if title:
		_draw_title()
		return
	if pause:
		_draw_pause()
		return
	if cards.size():
		_draw_card()
		return
	if not cine.is_empty():
		_draw_cine()
		return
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
	if talking():
		_draw_talk()
	if laptop:
		_draw_laptop()
	if not S.ending.is_empty():
		_draw_ending()
		return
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
	rr(Rect2(3, 3, tw(Story.hm(S.talk_now()), 11) + 9, 15), 3, Color(PANEL, 0.72))
	tx(7.5, 4, Story.hm(S.talk_now()), C(30, 30, 29), 11)   # 문 앞에서 시간을 끌면 시계도 간다
	_draw_task()
	_draw_prompt()
	if lock_code != null:
		# 도어락: 누른 번호
		for i in 4:
			var lr := Rect2(192 + i * 17, 5, 13, 17)
			rr(lr, 2, PANEL)
			var ch: String = lock_code[i] if i < lock_code.length() else "·"
			tx(lr.get_center().x - tw(ch, 11) / 2, 8, ch, C(18, 25, 31) if ch != "·" else C(10, 11, 13), 11)
	# 오른쪽 아래: 휴대폰들과 수첩
	var items: Array = []
	if have_unni:
		items.append("unni")
	items.append("choa")
	if S.pro == "":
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
			tx_out(x + 5, 203, "N", C(24, 25, 27), 7)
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
			if n == 0:
				var kn := "Tab" if it == "unni" or not have_unni else "Q"
				tx_out(x + 8 - tw(kn, 7) / 2, 203, kn, C(24, 25, 27), 7)
		x += 19.0
	# 알림
	if not banner.is_empty() and clock < banner["until"]:
		var r := Rect2(70, 5, 180, 27)
		rr(r, 3, PANEL)
		var who := "초아 폰" if banner["phone"] == "choa" else "언니 폰"
		tx(r.position.x + 6, r.position.y + 4, who + " · " + banner["who"], C(17, 19, 22), 7)
		if banner["phone"] == "choa" or have_unni:
			var kn := "Tab" if banner["phone"] == "unni" or not have_unni else "Q"
			tx(r.end.x - 5 - tw(kn, 7), r.position.y + 4, kn, YELLOW, 7)
		tx(r.position.x + 6, r.position.y + 14, clip(banner["text"], 168), C(30, 30, 30))
		var bp: String = banner["phone"]
		var bc: String = banner["chat"]
		if bp == "choa" or have_unni:
			hit(r, open.bind(bp, bc))
	# [소리] 자막: 위쪽 가운데
	if _sound_on():
		var st: String = sound["t"]
		var lines := wrapt(st, 250 if lock_code == null else 134)
		var h := lines.size() * LH + 7
		var w := wrap_w(lines) + 26
		var sy := maxf(36.0, _task_h + 4)
		var sx := 160 - w / 2 if lock_code == null else 5.0   # 도어락을 볼 때는 숫자를 가리지 않게 왼쪽에
		rr(Rect2(sx, sy, w, h), 2, PANEL)
		icon(IC_SOUND, sx + 6, sy + h / 2 - 4, C(20, 23, 27))
		draw_lines(lines, sx + 19, sy + 4, C(24, 27, 30), TH["unni"])
	# 초아의 생각 (자막처럼). 문 앞 대화 중에는 대화 상자가 대신한다
	if clock < thought_until and S.thoughts.size() and not talking():
		var t: String = S.thoughts[-1]["t"]
		var lines := wrapt(t, 276)
		var h := lines.size() * LH + 7
		var y := (207 if prompt.is_empty() else 198) - h
		rr(Rect2(16, y, 288, h), 2, PANEL)
		draw_lines(lines, 160 - wrap_w(lines) / 2, y + 4, PANEL_T, TH["unni"])

# 지금 할 일: 바뀌면 잠깐 크게, 그다음에는 시계 아래 한 줄
func _draw_task() -> void:
	_task_h = 0.0
	var k := S.task()
	if k.is_empty() or talking():
		return
	var bn: bool = not banner.is_empty() and clock < banner["until"]
	if _task_show > 0.0 and not bn:
		var lines := wrapt(String(k["t"]), 150)
		var sub := wrapt(String(k.get("sub", "")), 150) if k.get("sub", "") != "" else []
		var h := 16.0 + (lines.size() + sub.size()) * LH + 3
		rr(Rect2(5, 20, 162, h), 2, PANEL)
		fill(Rect2(5, 22, 2, h - 4), YELLOW)
		tx(12, 24, "할 일", YELLOW, 7)
		draw_lines(lines, 12, 35, Color.WHITE, TH["unni"])
		draw_lines(sub, 12, 35 + lines.size() * LH, C(19, 21, 24), TH["unni"])
		_task_h = 20 + h
	elif not bn:
		fill(Rect2(6, 22, 2, 8), YELLOW)
		tx_out(11, 21, String(k["t"]), C(24, 25, 26), 7)

# 조작 안내: 키 모양 상자와 할 일
func _draw_prompt() -> void:
	if prompt.is_empty():
		return
	var w := tw(prompt["t"]) + 6
	for key in prompt["keys"]:
		w += tw(key) + 13
	var side := up != ""
	var x := 160 - w / 2
	var y := 204.0
	if side:
		var lines := wrapt(String(prompt["t"]), SIDE_W - 10)
		var h := 21 + lines.size() * LH
		y = 202 - h
		rr(Rect2(SIDE, y, SIDE_W, h + 2), 2, PANEL)
		_keycap(SIDE + 5, y + 4, prompt["keys"][0])
		draw_lines(lines, SIDE + 5, y + 20, Color.WHITE, TH["unni"])
		return
	rr(Rect2(x - 5, y - 3, w + 8, 19), 3, PANEL)
	for key in prompt["keys"]:
		x += _keycap(x, y, key)
	tx(x + 3, y + 2, prompt["t"], Color.WHITE)

func _keycap(x: float, y: float, k: String) -> float:
	var w := tw(k) + 9
	rr(Rect2(x, y, w, 14), 2, C(15, 14, 12))
	rr(Rect2(x, y, w, 12), 2, C(29, 28, 25))
	tx(x + 5, y + 1, k, C(3, 3, 4))
	return w + 3

func _draw_toast() -> void:
	if toast.is_empty() or clock > toast["until"]:
		return
	var s: String = toast["t"]
	if up != "" and not book:
		note(SIDE, 6, SIDE_W, s, YELLOW, 4)
	else:
		var w := minf(tw(s) + 12, 300)
		var y := maxf(36.0, _task_h + 4) if not book else 219.0
		if not book and _sound_on():
			y = maxf(36.0, _task_h + 4) + wrapt(String(sound["t"]), 250).size() * LH + 9   # 소리 자막(한 줄이나 두 줄) 아래
		if laptop:
			y = 200.0   # 노트북 화면 아래 테두리 위 (화면 글자를 가리지 않게)
		if talking():
			y = maxf(2.0, talk_top - 20)   # 문 앞 대화 상자 바로 위 (선택지를 가리지 않게)
		var cx := 160.0
		if talking() and y < 34 and not banner.is_empty() and clock < banner["until"]:
			# 위에 다른 휴대폰 알림이 떠 있으면 말하는 사람 이름 줄의 오른쪽에
			y = talk_top + 3
			cx = 308 - w / 2
		rr(Rect2(cx - w / 2, y, w, 15), 2, PANEL)
		tx(cx + 6 - w / 2, y + 3, clip(s, 288), YELLOW)

# 휴대폰을 들고 있을 때 오른쪽: 지금 떠오른 생각 하나, 다른 휴대폰 알림, 버튼
func _draw_side() -> void:
	# 위에서부터 쌓는다: 알림 토스트(_draw_toast가 그린다) → 소리 → 지금 생각
	var y := 6.0
	if not toast.is_empty() and clock < toast["until"]:
		y += wrapt(String(toast["t"]), SIDE_W - 8).size() * LH + 9
	if _sound_on():
		var sl := wrapt(String(sound["t"]), SIDE_W - 20)
		var sh := sl.size() * LH + 6
		rr(Rect2(SIDE, y, SIDE_W, sh), 2, PANEL)
		icon(IC_SOUND, SIDE + 4, y + 4, C(20, 23, 27))
		draw_lines(sl, SIDE + 15, y + 3, C(24, 27, 30), TH["unni"])
		y += sh + 4
	y = maxf(y, 50.0)
	var thought_bottom := y
	if S.thoughts.size():
		var t: Dictionary = S.thoughts[-1]
		var lines := wrapt(t["t"], SIDE_W - 10)
		var h := lines.size() * LH + 19
		rr(Rect2(SIDE, y, SIDE_W, h), 2, PANEL)
		tx(SIDE + 5, y + 4, "초아 · " + String(t["w"]), C(14, 14, 13), 7)
		draw_lines(lines, SIDE + 5, y + 15, PANEL_T, TH["unni"])
		thought_bottom = y + h
	# 다른 휴대폰에 온 알림
	var other := "choa" if up == "unni" else "unni"
	if not banner.is_empty() and clock < banner["until"] and banner["phone"] == other and (other == "choa" or have_unni):
		# 생각과 겹치면 생각 아래로 (자리가 없으면 아래 버튼 바로 위까지)
		var by := clampf(thought_bottom + 4, 170.0, 174.0)
		var r := Rect2(SIDE, by, SIDE_W, 30)
		rr(r, 3, TH[other]["body"])
		tx(SIDE + 5, by + 4, clip(("초아 폰 · " if other == "choa" else "언니 폰 · ") + String(banner["who"]), SIDE_W - 10, 7), TH[other]["edge"], 7)
		tx(SIDE + 5, by + 15, clip(banner["text"], SIDE_W - 10), Color.WHITE)
		var bc: String = banner["chat"]
		hit(r, open.bind(other, bc))
	_draw_prompt()
	# 버튼: 아이콘 + 작은 이름
	var btns: Array = [["내리기", IC_DOWN, down]]
	if S.pro == "":
		btns.append(["수첩", IC_BOOK, _open_book])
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
		"smsth": _v_smsth(ph, sy)
		"csms": _v_csms(ph, sy)
		"report": _v_report(ph, sy)
		"calls": _v_calls(ph, sy)
		"photos": _v_photos(ph, sy)
		"settings": _v_settings(ph, sy)
		"memo": _v_memo(ph, sy)
		"memoth": _v_memoth(ph, sy)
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
	var here: bool = (view == "chat" and v["chat"] == banner.get("chat", "")) or (view == "smsth" and "sms:" + String(v.get("sms", "")) == banner.get("chat", "")) or (view == "calls" and banner.get("chat", "") == "calls")
	if not banner.is_empty() and banner["phone"] == ph and clock < banner["until"] and not here and view != "lock":
		var r := Rect2(SX + 4, sy + BAR + 2, SW - 8, 28)
		rr(r, 3, PANEL)
		tx(r.position.x + 6, r.position.y + 4, banner["who"], C(17, 20, 22), 7)
		tx(r.position.x + 6, r.position.y + 14, clip(banner["text"], SW - 22), C(30, 30, 30))
		var bc: String = banner["chat"]
		hit(r, _goto_chat.bind(ph, bc))
	if confirm != "":
		_confirm_box(ph, sy)
	if not pad.is_empty() and ph == "unni":
		_draw_pad(ph, sy)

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
	for th in S.sms:
		var su := S.sms_unread(th)
		if su > 0:
			cards.insert(0, ["문자 · %s · %d" % [S.sms[th]["name"], su], plain(S.sms[th]["msgs"][-1]["t"])])
	var miss := 0
	var who: Array = []
	for c in S.calls:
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
	hit(Rect2(SX, sy + BAR, SW, 240), _pad_open.bind("lock"))

func _v_home(ph: String, sy: float) -> void:
	_wall(sy)
	var t := S.now()
	tx(SX + SW / 2 - tw(t, 24) / 2, sy + 24, t, C(30, 30, 30), 24)
	tx(SX + SW / 2 - tw("금요일") / 2, sy + 51, "금요일", C(19, 21, 23))
	var apps: Array = [["chats", "말풍선", IC_CHAT, C(6, 18, 16), S.unread_all(ph)], ["sms", "문자", IC_SMS, C(8, 17, 8), S.sms_unread()],
		["calls", "전화", IC_CALL, C(7, 13, 20), S.missed_total()], ["photos", "사진", IC_PHOTO, C(24, 16, 10), 0], ["settings", "설정", IC_GEAR, C(13, 14, 16), 0]]
	if ph == "unni" and S.D.has("memo"):
		apps.append(["memo", "메모", IC_MEMO, C(24, 22, 8), 0])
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
	if ph == "unni" and S.flags.has("locked"):
		_v_logged_out(ph, sy)
		return
	var ct := _content_top(sy)
	var region := Rect2(SX, ct, SW, 240 - ct)
	var ids: Array = S.chats[ph].keys().filter(func(id): return not (S.D[ph]["chats"][id].get("hidden", false) and S.chats[ph][id]["msgs"].is_empty()))
	ids.sort_custom(func(a, b): return S.chats[ph][a]["last"] > S.chats[ph][b]["last"])
	var v: Dictionary = nav[ph]
	var can_report: bool = ph == "choa" and S.report.is_empty()
	var total := ids.size() * ROW + 4 + (30.0 if can_report else 0.0) + (ROW if ph == "choa" else 0.0)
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
		var w := S.last_when(ph, id, last.get("w", ""))
		var tw7 := tw(w, 7)
		tx(SX + 32, y + 3, clip(name, SW - 44 - tw7, 11), th["text"], 11)
		tx(SX + SW - 6 - tw7, y + 5, w, th["dim"], 7)
		var pw := SW - 40 - (18.0 if u > 0 else 0.0)
		tx(SX + 32, y + 17, clip(plain(last.get("t", "")), pw), th["text"] if u > 0 else th["dim"])
		if u > 0:
			badge(SX + SW - 6, y + 17, u)
		hit(Rect2(SX, y, SW, ROW), _goto_chat.bind(ph, id), region)
		y += ROW
	# 초아 휴대폰: 언니와 주고받은 문자
	if ph == "choa":
		fill(Rect2(SX, y, SW, 1), th["line"])
		icon(IC_SMS, SX + 11, y + 11, th["dim"])
		tx(SX + 32, y + 3, "문자 · 언니", th["text"], 11)
		var cs: Array = S.csms()
		tx(SX + 32, y + 17, clip(plain(cs[-1].get("t", "")), SW - 40), th["dim"])
		hit(Rect2(SX, y, SW, ROW), _go.bind(ph, "csms"), region)
		y += ROW
	# 초아 휴대폰: 112 신고 (언제든 할 수 있다)
	if can_report:
		var r := Rect2(SX + 6, y + 6, SW - 12, 19)
		frame(r, RED)
		var s := "112 신고하기"
		tx(SX + SW / 2 - tw(s) / 2, y + 10, s, RED)
		hit(r, _go.bind(ph, "report"), region)
	_header(ph, sy, "말풍선", "home" if ph == "unni" else "")

const AV_COL := {"police": [24, 6, 6], "det": [8, 10, 18], "mj": [8, 12, 20], "mom": [20, 12, 14], "cho": [24, 16, 8], "hn": [8, 17, 12], "di": [18, 10, 20],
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
				if _show_time(list, i) or int(m.get("n", 0)) > 0:
					_time(ph, m, SX + 6 + bw + 4, yy + bh - 9, false, region)
			"me":
				var yy: float = y + mm["gap"]
				var lines: Array = mm["lines"]
				var bw := wrap_w(lines) + PAD_X * 2
				var bh := lines.size() * LH + PAD_Y * 2 - 1
				var bx := SX + SW - 6 - bw
				rr(Rect2(bx, yy, bw, bh), 4, th["me"])
				draw_lines(lines, bx + PAD_X, yy + PAD_Y, th["me_t"], th, region)
				var one: bool = not m.get("read", true) or int(m.get("n", 0)) > 0
				if _show_time(list, i) or one:
					_time(ph, m, bx - 4, yy + bh - 9, true, region)
		y += mm["h"]

# 보낸 시각 (답장 시각도 단서라 누를 수 있다) + 안 읽은 '1'
func _time(ph: String, m: Dictionary, x: float, y: float, right: bool, region: Rect2) -> void:
	var th: Dictionary = TH[ph]
	var w: String = m.get("w", "")
	var one: bool = m["f"] == "me" and not m.get("read", true)
	var cnt := int(m.get("n", 0))
	var mark := str(cnt) if cnt > 0 else ("1" if one else "")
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
	if mark != "":
		tx(x0 - tw(mark, 7) - 3 if right else x0 + ww + 3, y, mark, YELLOW, 7)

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
	_draw_msgs(ph, S.msgs(ph, id), ct, cb, c.get("group", false))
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
				var all_no: bool = not k.is_empty() and Story.SLOTS.all(func(sl): return not S.slot_applies(sl, k))
				var msg := "수첩에 모은 말투가 없다. 예전 대화에서 밑줄 친 말을 눌러 모으자."
				if all_no:
					msg = "말투를 고를 것 없이 그대로 보낸다." + (" 문자라서 메신저에는 남지 않는다." if k.get("sms", false) else "")
				var lines := wrapt(msg, SW - 14)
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
	# 주원이 봐 준다 (3막, 주원과 손잡았을 때)
	var cc := S.coach(id, k, cm["s"])
	if cc != "":
		var cw2 := minf(tw(cc, 7) + 10, SW - 8)
		rr(Rect2(SX + 4, py - 14, cw2, 13), 3, C(8, 12, 20))
		tx(SX + 9, py - 12, clip(cc, SW - 18, 7), C(28, 29, 30), 7)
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

# 문자: 상대별 목록 → 대화. 문자는 메신저 계정에 남지 않는다
func _v_sms(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var ct := _content_top(sy)
	var region := Rect2(SX, ct, SW, 240 - ct)
	_regions["content"] = region
	var v: Dictionary = nav[ph]
	var ids: Array = S.sms.keys().filter(func(k): return S.sms[k]["msgs"].size() > 0 or S.sms_can_start(k) or S.sconv.has(k))
	ids.sort_custom(func(a, b): return _sms_last(a) > _sms_last(b))
	v["max"] = maxf(0.0, ids.size() * ROW + 4 - region.size.y)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	var y: float = ct + 2 - v["scroll"]
	for id in ids:
		if S.sms[id]["msgs"].is_empty():
			# 아직 주고받은 문자가 없는 사람: 초아로 문자를 쓸 수 있다
			var nm: String = S.sms[id]["name"]
			_avatar(id, nm, SX + 6, y + 5)
			tx(SX + 32, y + 3, clip(nm, SW - 40, 11), th["text"], 11)
			tx(SX + 32, y + 17, "문자 쓰기 · 초아로", th["dim"], 7)
			hit(Rect2(SX, y, SW, ROW), _goto_sms.bind(ph, id), region)
			y += ROW
			continue
		var ms: Array = S.sms[id]["msgs"]
		var last: Dictionary = {}
		for m in ms:
			if m["f"] in ["me", "them"]:
				last = m
		var name: String = S.sms[id]["name"]
		var u := S.sms_unread(id)
		_avatar(id if id != "cho" else "cho", name, SX + 6, y + 5)
		var w: String = last.get("w", "")
		tx(SX + 32, y + 3, clip(name, SW - 50 - tw(w, 7), 11), th["text"], 11)
		tx(SX + SW - 6 - tw(w, 7), y + 5, w, th["dim"], 7)
		tx(SX + 32, y + 17, clip(plain(last.get("t", "")), SW - 40 - (18.0 if u > 0 else 0.0)), th["text"] if u > 0 else th["dim"])
		if u > 0:
			badge(SX + SW - 6, y + 17, u)
		elif S.sms_opts(id).size() > 0:
			fill(Rect2(SX + SW - 10, y + 19, 4, 4), th["acc"])   # 보낼 말이 있다
		hit(Rect2(SX, y, SW, ROW), _goto_sms.bind(ph, id), region)
		y += ROW
	_header(ph, sy, "문자", "home")

func _sms_last(id: String) -> float:
	var ms: Array = S.sms[id]["msgs"]
	if id == "cho" and Story.sec(ms[-1].get("w", "22:40")) > 12 * 3600:
		return -1.0   # 막내 문자는 오늘 밤 22:40이 마지막
	if ms.is_empty():
		return -3.0
	for i in range(ms.size() - 1, -1, -1):
		if ms[i].has("w"):
			return Story.sec(ms[i]["w"]) + (0.0 if Story.sec(ms[i]["w"]) < 12 * 3600 else -86400.0)
	return -2.0

func _v_smsth(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var id: String = nav[ph]["sms"]
	var opts := S.sms_opts(id)
	var lines_all: Array = []
	var ph_h := 24.0
	if opts.size():
		ph_h = 20.0
		for i in opts:
			var ls := wrapt(String(S.sconv[id]["wait"]["opts"][i]["t"]), SW - 22)
			lines_all.append(ls)
			ph_h += ls.size() * LH + PAD_Y * 2 + 3
		ph_h = minf(ph_h + 4, 140.0)
	var top := 240.0 - ph_h
	_draw_msgs(ph, S.sms[id]["msgs"], _content_top(sy), top, false)
	fill(Rect2(SX, top, SW, ph_h), th["head"])
	fill(Rect2(SX, top, SW, 1), th["line"])
	if opts.size():
		tx(SX + 7, top + 7, "초아로 보내기 · 가짜 언니는 문자를 못 본다", th["dim"], 7)
		var y := top + 20
		for n in opts.size():
			var ls: Array = lines_all[n]
			var h := ls.size() * LH + PAD_Y * 2
			var r := Rect2(SX + 6, y, SW - 12, h)
			rr(r, 4, th["me"])
			draw_lines(ls, SX + 11, y + PAD_Y, th["me_t"], th)
			hit(r, _sms_pick.bind(id, int(opts[n])))
			y += h + 4
	else:
		var s := "…답을 기다린다" if S.sms_waiting(id) else "문자는 메신저에 남지 않는다"
		tx(SX + SW / 2 - tw(s, 7) / 2, top + 9, s, th["dim"], 7)
	_header(ph, sy, String(S.sms[id]["name"]) + " · 문자", "sms")

# 초아 휴대폰의 문자: 언니와 (프롤로그에서는 여기서 언니와 이야기한다)
func _v_csms(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	S.csms_new = 0
	var opts: Array = S.csms_opts
	var h := 0.0
	var ls: Array = []
	for o in opts:
		ls.append(wrapt(o, SW - 22))
		h += ls[-1].size() * LH + PAD_Y * 2 + 4
	if opts.size():
		h += 23
	var top := 240.0 - h
	_draw_msgs(ph, S.csms(), _content_top(sy), top, false)
	if opts.size():
		fill(Rect2(SX, top, SW, h), th["head"])
		fill(Rect2(SX, top, SW, 1), th["line"])
		tx(SX + 7, top + 7, "보낼 말 고르기", th["dim"], 7)
		var y := top + 20
		for i in opts.size():
			var bh: float = ls[i].size() * LH + PAD_Y * 2
			var r := Rect2(SX + 6, y, SW - 12, bh)
			rr(r, 4, th["me"])
			draw_lines(ls[i], SX + 11, y + PAD_Y, th["me_t"], th)
			hit(r, _csms_pick.bind(i))
			y += bh + 4
	_header(ph, sy, "언니 · 문자", "chats" if S.pro == "" else "")

func _csms_pick(i: int) -> void:
	nav["choa"]["scroll"] = 0.0
	S.csms_pick(i)

func _sms_pick(id: String, i: int) -> void:
	S.sms_pick(id, i)
	nav[up]["scroll"] = 0.0

# 비밀번호가 바뀌어 메신저를 잃었다 (범인 의심도 100)
func _v_logged_out(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var y := _content_top(sy) + 40
	icon(IC_LOCK, SX + SW / 2 - 3, y, th["dim"])
	y += 16
	for line in ["다른 기기에서 로그아웃했습니다.", "비밀번호가 바뀌었습니다.", "", "다시 로그인하려면", "새 비밀번호가 필요합니다."]:
		tx(SX + SW / 2 - tw(line) / 2, y, line, th["text"] if line.begins_with("다른") else th["dim"])
		y += 14
	_header(ph, sy, "말풍선", "home")

# ---------- 메모 (언니 휴대폰) ----------
func _v_memo(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var y := _content_top(sy) + 2
	var notes: Array = S.D["memo"]["notes"]
	for i in notes.size():
		var n: Dictionary = notes[i]
		tx(SX + 8, y + 4, clip(String(n["title"]), SW - 16, 11), th["text"], 11)
		tx(SX + 8, y + 18, String(n["w"]), th["dim"], 7)
		fill(Rect2(SX + 6, y + ROW - 1, SW - 12, 1), th["line"])
		hit(Rect2(SX, y, SW, ROW), _goto_memo.bind(ph, i))
		y += ROW
	_header(ph, sy, "메모", "home")

func _v_memoth(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var n: Dictionary = S.D["memo"]["notes"][int(nav[ph].get("memo", 0))]
	fill(Rect2(SX, _content_top(sy), SW, 240), C(29, 28, 22))
	var y := _content_top(sy) + 8
	tx(SX + 8, y, String(n["w"]), C(14, 13, 10), 7)
	y += 14
	for para in String(n["body"]).split("\n"):
		var ls := wrapt(para, SW - 16)
		draw_lines(ls, SX + 8, y, C(4, 4, 4), PAPER_TH)
		y += ls.size() * LH + 2
	_header(ph, sy, "메모", "memo")

func _goto_memo(ph: String, i: int) -> void:
	nav[ph]["view"] = "memoth"
	nav[ph]["memo"] = i
	S.memo_open(i)

# ---------- 112 신고 (초아 휴대폰) ----------
func _v_report(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var v: Dictionary = nav[ph]
	var ct := _content_top(sy)
	var region := Rect2(SX, ct, SW, 214 - ct)
	_regions["content"] = region
	var y: float = ct + 6 - v["scroll"]
	_clip_top = ct - 17
	var x := SX + 6
	if y >= _clip_top:
		tx(SX + 7, y, "어떻게", th["dim"], 7)
	y += 11
	for o in [["call", "전화"], ["sms", "문자"]]:
		x += chip(x, y, o[1], rep["how"] == o[0], th, _rep_how.bind(o[0]), region) + 4
	y += 20
	var note2 := ""
	if rep["how"] == "call":
		note2 = "바로 접수된다. 목소리가 복도로 샐 수 있다."
	elif rep["how"] == "sms":
		note2 = "소리가 나지 않는다. 접수까지 5분 더 걸린다."
	if note2 != "":
		var nl := wrapt(note2, SW - 14)
		if y >= _clip_top:
			draw_lines(nl, SX + 7, y, th["dim"], th, region)
		y += nl.size() * LH + 2
	y += 4
	if y >= _clip_top:
		tx(SX + 7, y, "무엇을 말할까 · 둘 이상이면 좋다", th["dim"], 7)
	y += 11
	var opts := S.report_options()
	if opts.is_empty() and y >= _clip_top:
		tx(SX + 7, y, "아직 말할 게 없다. 방을 더 둘러보자.", th["dim"])
		y += 14
	for c in opts:
		var label: String = S.D["clues"][c]["name"]
		x = SX + 6
		chip(x, y, clip(label, SW - 24), c in rep["facts"], th, _rep_fact.bind(c), region)
		y += 20
	y += 4
	chip(SX + 6, y, "경찰차 없이 와 주세요", rep["quiet"], th, _rep_quiet, region)
	y += 22
	_clip_top = -999.0
	v["max"] = maxf(0.0, y + v["scroll"] - ct - region.size.y + 6)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	# 아래: 보내기
	fill(Rect2(SX, 214, SW, 26), th["head"])
	fill(Rect2(SX, 214, SW, 1), th["line"])
	var ok: bool = rep["how"] != ""
	var r := Rect2(SX + 6, 218, SW - 12, 18)
	rr(r, 4, RED if ok else th["line"])
	var s := "신고하기" if ok else "어떻게 할지 고르자"
	tx(SX + SW / 2 - tw(s) / 2, 221, s, Color.WHITE if ok else th["dim"])
	if ok:
		hit(r, _rep_send.bind(ph))
	_header(ph, sy, "112 신고", "chats")

func _v_calls(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var y := _content_top(sy) + 4
	for c in S.calls:
		icon(IC_CALL, SX + 8, y + 6, RED)
		tx(SX + 28, y + 2, String(c[0]), th["text"], 11)
		tx(SX + 28 + tw(String(c[0]), 11) + 4, y + 5, "×%d" % c[2], RED, 7)
		tx(SX + 28, y + 17, "부재중 · 마지막 " + String(c[1]), th["dim"], 7)
		y += 32
	_header(ph, sy, "전화", "home")

func _v_photos(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var ps: Array = S.D["photos"]
	var opened := S.album_open()
	# '자료' 앨범은 3막에 연다. 열면 자물쇠 칸 대신 앨범 사진이 맨 뒤에 붙는다
	var order: Array = range(ps.size()).filter(func(k): return not ps[k].get("lock", false) and not ps[k].has("album"))
	if opened:
		order.append_array(range(ps.size()).filter(func(k): return ps[k].has("album")))
	else:
		order.append_array(range(ps.size()).filter(func(k): return ps[k].get("lock", false)))
	var v: Dictionary = nav[ph]
	var ct := _content_top(sy)
	var region := Rect2(SX, ct, SW, 240 - ct)
	_regions["content"] = region
	v["max"] = maxf(0.0, ceilf(order.size() / 2.0) * 70 + 8 - region.size.y)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	for slot_i in order.size():
		var i: int = order[slot_i]
		var p: Dictionary = ps[i]
		var x := SX + 6 + (slot_i % 2) * 91
		var y: float = ct + 6 + int(slot_i / 2) * 70 - v["scroll"]
		var r := Rect2(x, y, 87, 54)
		if p.get("lock", false):
			fill(r, C(6, 7, 9))
			icon(IC_LOCK, x + 40, y + 23, th["dim"])
		elif p.get("kind", "") == "boxes":
			# 창고 안 문서 박스 (연도 라벨은 흰 점으로만)
			fill(r, C(5, 4, 3))
			for bi in 6:
				var bxx := x + 6 + (bi % 3) * 27
				var byy := y + 8 + int(bi / 3) * 22
				fill(Rect2(bxx, byy, 23, 19), C(17, 13, 8))
				fill(Rect2(bxx, byy + 8, 23, 1), C(12, 9, 5))
				fill(Rect2(bxx + 8, byy + 3, 7, 3), C(27, 27, 25))
		elif p.get("kind", "") == "persimmon":
			# 마당의 감나무 (11월)
			fill(r, C(16, 20, 24))
			fill(Rect2(x, y + 40, 87, 14), C(12, 10, 7))
			fill(Rect2(x + 40, y + 22, 5, 20), C(9, 6, 4))
			rr(Rect2(x + 22, y + 6, 42, 20), 6, C(10, 12, 6))
			for pi in [[28, 12], [38, 9], [48, 15], [56, 10], [33, 19], [52, 20], [44, 13]]:
				fill(Rect2(x + pi[0], y + pi[1], 3, 3), C(30, 15, 3))
			fill(Rect2(x + 64, y + 30, 18, 12), C(14, 12, 10))
			fill(Rect2(x + 62, y + 27, 22, 4), C(9, 8, 8))
		else:
			var c := Color.html(p["col"])
			for j in 9:
				fill(Rect2(x, y + j * 6, 87, 6), c.lerp(Color.BLACK, j / 14.0))
			# 사람은 흐리게만: 얼굴이 보이지 않는 색 덩어리
			var n := 4 if i == 2 else 2
			if p.get("car", false):
				# 짙은 회색 승용차 앞의 두 사람
				fill(Rect2(x + 4, y + 30, 79, 16), C(7, 7, 8))
				fill(Rect2(x + 14, y + 23, 50, 8), C(8, 8, 9))
				fill(Rect2(x + 18, y + 25, 18, 5), C(12, 14, 16))
				fill(Rect2(x + 40, y + 25, 18, 5), C(12, 14, 16))
				fill(Rect2(x + 10, y + 44, 9, 6), C(2, 2, 2))
				fill(Rect2(x + 66, y + 44, 9, 6), C(2, 2, 2))
				n = 2
			for k in n:
				var bx := x + 16 + k * (56 / n)
				fill(Rect2(bx, y + 18, 10, 9), c.lerp(Color(0.95, 0.82, 0.7), 0.45))
				fill(Rect2(bx - 3, y + 27, 16, 27), c.lerp(Color.BLACK, 0.35))
		tx(x + 1, y + 57, clip(p["cap"], 86, 7), th["dim"], 7)
		hit(Rect2(x, y, 87, 68), _photo.bind(i), region)   # 사진 아래 이름을 눌러도 열린다
	_header(ph, sy, "사진", "home")

func _v_settings(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	if S.flags.has("locked"):
		_v_logged_out(ph, sy)
		_header(ph, sy, "설정", "home")
		return
	var y := _content_top(sy) + 6
	tx(SX + 7, y, "말풍선 · 로그인된 기기", th["dim"], 7)
	y += 14
	var icons: Array = [IC_MOBILE, IC_PC, IC_LAPTOP]
	for i in S.D["devices"].size():
		var d: Array = S.D["devices"][i]
		var ic: Array = icons[i]
		icon(ic, SX + 8 + (12 - ic[0].length()) / 2, y + 6, th["text"])
		tx(SX + 28, y + 2, d[0], th["text"])
		tx(SX + 28, y + 16, String(d[1]).replace("{laptop}", S.laptop_at).replace("{pc}", S.pc_at), th["acc"] if i == 0 else th["dim"], 7)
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
	# 초아의 생각: 고르기 전에 알 수 있게
	var hl := wrapt("쫓아낼 수는 있어. 근데 그 사람도 바로 알아.", SW - 20)
	draw_lines(hl, SX + 10, r.end.y + 8, C(29, 24, 23), th)
	draw_lines(lines, r.position.x + 8, r.position.y + 8, th["text"], th)
	var b1 := Rect2(r.position.x + 8, r.end.y - 25, 70, 18)
	var b2 := Rect2(r.end.x - 78, r.end.y - 25, 70, 18)
	rr(b1, 3, RED)
	tx(b1.position.x + 35 - tw("로그아웃") / 2, b1.position.y + 4, "로그아웃", Color.WHITE)
	rr(b2, 3, th["line"])
	tx(b2.position.x + 35 - tw("취소") / 2, b2.position.y + 4, "취소", th["text"])
	hits.clear()   # 확인 창이 떠 있는 동안 다른 곳은 누를 수 없다
	hit(b1, _logout_do)
	hit(b2, _close_confirm)

# ---------- 수첩 ----------
const BOOK_ROWS := ["cho", "mom", "mj", "hn", "di", "dg", "bt", "dg_self", "fake"]
const PAPER_TH := {"acc": Color(5 / 31.0, 5 / 31.0, 6 / 31.0), "acc_t": Color(29 / 31.0, 27 / 31.0, 22 / 31.0),
	"line": Color(14 / 31.0, 13 / 31.0, 11 / 31.0), "bg": Color(29 / 31.0, 27 / 31.0, 22 / 31.0), "text": Color(5 / 31.0, 5 / 31.0, 6 / 31.0),
	"got": Color(31 / 31.0, 27 / 31.0, 14 / 31.0), "pick": Color(23 / 31.0, 12 / 31.0, 2 / 31.0)}

func _draw_book() -> void:
	fill(Rect2(0, 0, 320, 240), C(0, 0, 0))
	rr(Rect2(5, 4, 310, 232), 3, C(20, 15, 9))
	rr(Rect2(7, 6, 306, 228), 2, PAPER)
	var region := Rect2(7, 32, 306, 186)   # 맨 아래 줄은 알림과 '더 있다' 자리
	_regions["book"] = region
	var y: float = 38 - book_scroll
	var start := y
	match book_tab:
		0:
			var cats: Array = S.D["cats"]
			var cw2 := 46.0
			var x0 := 74.0
			for j in cats.size():
				tx(x0 + j * cw2, y, cats[j], INK_DIM, 7)
			y += 13
			var cur := ""
			if up == "unni" and nav["unni"]["view"] == "chat":
				cur = nav["unni"]["chat"]
			for p in BOOK_ROWS:
				if p == "fake" and not S.flags.has("solved_d1"):
					continue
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
		3:
			y = _book_deduce(y, region)
		4:
			y = _book_todo(y, region)
		2:
			for i in range(S.thoughts.size() - 1, -1, -1):
				var t: Dictionary = S.thoughts[i]
				tx(15, y + 2, t["w"], INK_DIM, 7)
				var lines := wrapt(t["t"], 250)
				draw_lines(lines, 50, y, INK, TH["choa"], region)
				y += lines.size() * LH + 7
	book_max = maxf(0.0, y - start - region.size.y + 12)
	book_scroll = minf(book_scroll, book_max)
	if _ded_down:        # 정리하기를 눌렀는데 틀렸다: 까닭이 보이게 끝까지 내린다
		_ded_down = false
		book_scroll = book_max
	# 굴린 글이 머리줄과 종이 밖으로 나오지 않게 위아래를 덮고 머리줄을 그린다
	fill(Rect2(0, 0, 320, 4), C(0, 0, 0))
	fill(Rect2(5, 4, 310, 2), C(20, 15, 9))
	fill(Rect2(7, 6, 306, 26), PAPER)
	fill(Rect2(7, 218, 306, 16), PAPER)
	if book_scroll < book_max - 1 and (toast.is_empty() or clock > toast["until"]):
		tx(160 - tw("▼ 더 있다 (휠)", 7) / 2, 223, "▼ 더 있다 (휠)", INK_DIM, 7)
	fill(Rect2(5, 234, 310, 2), C(20, 15, 9))
	fill(Rect2(0, 236, 320, 4), C(0, 0, 0))
	tx(15, 11, "초아의 수첩", INK, 12)
	var tabs: Array = ["말투", "단서", "생각", "추리", "할 일"]
	var x := 88.0
	for i in [4, 1, 3, 0, 2]:
		var on: bool = book_tab == i
		var w := tw(tabs[i]) + 11
		rr(Rect2(x, 9, w, 17), 3, INK if on else PAPER2)
		tx(x + 6, 12, tabs[i], PAPER if on else INK)
		hit(Rect2(x, 9, w, 17), _pick_tab.bind(i))
		if i == 3:
			var open_n := S.deductions().filter(func(d): return not S.solved(d)).size()
			if open_n > 0:
				badge(x + w + 3, 5, open_n)
		x += w + 4
	var cr := Rect2(266, 9, 42, 17)
	rr(cr, 3, PAPER2)
	tx(287 - tw("닫기") / 2, 12, "닫기", INK)
	hit(cr, _close_book)
	fill(Rect2(13, 31, 294, 1), INK_DIM)


# 할 일: 지금 할 일, 큰 목표, 알아 둘 것
func _book_todo(y: float, region: Rect2) -> float:
	var k := S.task()
	if not k.is_empty():
		var lines := wrapt(String(k["t"]), 270)
		var sub := wrapt(String(k.get("sub", "")), 270) if k.get("sub", "") != "" else []
		var h := 18.0 + (lines.size() + sub.size()) * LH + 4
		rr(Rect2(13, y - 2, 294, h), 3, C(31, 29, 18))
		fill(Rect2(13, y, 3, h - 4), C(26, 18, 2))
		tx(22, y + 3, "지금 할 일", C(20, 11, 2), 7)
		draw_lines(lines, 22, y + 15, INK, TH["choa"], region)
		draw_lines(sub, 22, y + 15 + lines.size() * LH, INK_DIM, TH["choa"], region)
		y += h + 8
	tx(15, y, "오늘 밤", INK, 12)
	y += 18
	for a in S.D["aims"]:
		if not S.cond(a.get("show")):
			continue
		var ok: bool = S.flags.has(a.get("done", "-"))
		var bad: bool = S.flags.has(a.get("fail", "-"))
		frame(Rect2(17, y + 1, 9, 9), INK)
		if ok:
			fill(Rect2(19, y + 3, 5, 5), C(6, 16, 8))
		elif bad:
			fill(Rect2(19, y + 5, 5, 1), C(20, 5, 4))
		tx(32, y, String(a["t"]), INK_DIM if ok or bad else INK)
		y += 16
	y += 8
	tx(15, y, "알아 둘 것", INK, 12)
	y += 18
	for t in S.D["howto"]:
		var lines := wrapt("· " + String(t), 284)
		draw_lines(lines, 15, y, C(10, 10, 10), TH["choa"], region)
		y += lines.size() * LH + 4
	return y

# 추리 정리: 물음, (답 고르기), 단서 조각 고르기, 정리하기
func _book_deduce(y: float, region: Rect2) -> float:
	var ids := S.deductions()
	if ids.is_empty():
		tx(15, y, "아직 정리할 것이 없다.", INK_DIM)
		return y + 14
	# 한 번에 한 물음만 펼친다 (조각이 많아 두 벌이 깔리면 헷갈린다). 고르지 않았으면 아직 못 푼 첫 물음
	if not ded_at in ids:
		var left := ids.filter(func(i): return not S.solved(i))
		ded_at = left[0] if left.size() else ids[-1]
	for id in ids:
		var d: Dictionary = S.D["deduce"][id]
		if id != ded_at:
			var done := S.solved(id)
			var st := "정리함" if done else "아직"
			tx(15, y + 2, clip(String(d["q"]), 246, 9), INK_DIM if done else INK)
			tx(305 - tw(st, 7), y + 4, st, INK_DIM if done else RED, 7)
			fill(Rect2(13, y + 17, 294, 1), PAPER2)
			hit(Rect2(13, y - 1, 294, 18), _ded_show.bind(id), region)
			y += 21
			continue
		var lines := wrapt(d["q"], 236)   # 굵은 12px 글씨는 본문보다 넓다
		for li in lines.size():
			var seg := ""
			for sg in lines[li][0]:
				seg += sg[0]
			tx(15, y + li * LH, seg, INK, 12)
		y += lines.size() * LH + 6
		if S.solved(id):
			if d.has("answers"):
				tx(21, y, "→ " + String(d["answers"][int(d["correct"])]), C(4, 12, 8))
				y += 14
			var ol := wrapt(d["ok"], 280)
			draw_lines(ol, 21, y, C(10, 10, 10), PAPER_TH, region)
			y += ol.size() * LH + 2
			if d.has("rule"):
				var rl := wrapt("규칙 · " + String(d["rule"]), 270)
				rr(Rect2(17, y, 290, rl.size() * LH + 6), 2, PAPER2)
				draw_lines(rl, 23, y + 3, INK, PAPER_TH, region)
				y += rl.size() * LH + 10
			fill(Rect2(13, y + 2, 294, 1), PAPER2)
			y += 10
			continue
		if S.ded.get(id, {}).get("locked", false):
			var lk := wrapt(String(S.ded[id]["msg"]), 280)
			draw_lines(lk, 21, y, RED, PAPER_TH, region)
			y += lk.size() * LH + 6
			fill(Rect2(13, y + 2, 294, 1), PAPER2)
			y += 10
			continue
		var sel: Dictionary = ded_sel.get(id, {"a": -1, "c": []})
		ded_sel[id] = sel
		var x := 17.0
		if d.has("answers"):
			tx(17, y, "답", INK_DIM, 7)
			y += 11
			for i in d["answers"].size():
				var lab: String = d["answers"][i]
				if x + tw(lab) + 12 > 305:
					x = 17.0
					y += 20
				x += chip(x, y, lab, int(sel["a"]) == i, PAPER_TH, _ded_ans.bind(id, i), region) + 4
			y += 24
		tx(17, y, "조각 · 단서에서 고른다 · 고른 것 %d" % sel["c"].size(), INK_DIM, 7)
		y += 11
		x = 17.0
		for c in S.clues:
			var lab: String = S.D["clues"][c]["name"]
			var w := tw(lab) + 12
			if x + w > 305:
				x = 17.0
				y += 20
			x += chip(x, y, lab, c in sel["c"], PAPER_TH, _ded_clue.bind(id, c), region) + 4
		y += 24
		var br := Rect2(17, y, 70, 17)
		rr(br, 3, INK)
		tx(br.position.x + 35 - tw("정리하기") / 2, y + 3, "정리하기", PAPER)
		hit(br, _ded_go.bind(id), region)
		var msg: String = S.ded.get(id, {}).get("msg", "")
		if msg != "":
			var ml := wrapt(msg, 210)
			draw_lines(ml, 94, y + 2, RED, PAPER_TH, region)
			y += maxf(0.0, ml.size() * LH - 17)
		y += 26
		fill(Rect2(13, y, 294, 1), PAPER2)
		y += 8
	return y

# 문 앞의 대화: 아래쪽 꽉 찬 상자. 한 줄씩 눌러 넘기고, 고를 때는 버튼
var talk_top := 224.0       # 대화 상자의 위쪽

func _draw_talk() -> void:
	var c: Dictionary = S.talk.get("cur", {})
	if c.is_empty():
		return
	var who := ""
	var col := PANEL_T
	var text := ""
	if c.has("say"):
		who = c["say"]
		text = c["t"]
	elif c.has("me"):
		who = "초아"
		text = c["me"]
	elif c.has("think"):
		who = "초아 · 생각"
		text = c["think"]
		col = C(22, 22, 20)
	var lines: Array = []
	if text != "":
		lines = wrapt(text, 292)
	var h := 22.0 + lines.size() * LH
	var opts: Array = []    # [글, Callable, 켜짐]
	var q := ""
	if c.has("opts"):
		for i in S.talk_opts():
			opts.append([String(c["opts"][i]["t"]), S.talk_opt.bind(i), false])
		# 바로 앞의 말을 위에 다시 보여 주고, 그 아래에서 고른다
		var pv: Dictionary = S.talk.get("prev", {})
		if pv.has("say"):
			who = pv["say"]
			lines = wrapt(String(pv["t"]), 292)
			h = 22.0 + lines.size() * LH
		q = "뭐라고 할까"
	elif c.has("show"):
		q = c["show"]["q"]
		for cid in S.show_left():
			opts.append([String(S.D["clues"][cid]["name"]), S.talk_show.bind(cid), false])
		opts.append(["그만 보여 준다", S.talk_show_done, false])
	elif c.has("pick"):
		q = c["pick"]["q"]
	var pick_names: Array = c["pick"]["names"] if c.has("pick") else []
	if q != "":
		h += 12
	# 고를 것이 많으면 버튼을 납작하게 (화면 위로 넘치지 않게)
	var oh := 0.0
	for o in opts:
		oh += wrapt(o[0], 280).size() * LH + PAD_Y * 2 + 3
	var op := PAD_Y
	var gap := 3.0
	if h + oh > 214:
		op = 1.0
		gap = 2.0
		oh -= opts.size() * ((PAD_Y - op) * 2 + 3.0 - gap)
	h += oh
	if pick_names.size():
		h += ceilf(pick_names.size() / 4.0) * 20 + 24
	var y := 236.0 - h
	talk_top = y
	fill(Rect2(0, y - 4, 320, 244 - y), C(0, 0, 0))
	rr(Rect2(6, y, 308, h), 3, PANEL)
	fill(Rect2(6, y, 308, 1), C(9, 10, 11))
	var yy := y + 5
	if who != "":
		var is_other: bool = c.has("say") or (c.has("opts") and who != "")
		var wc: Color = YELLOW if is_other else C(31, 22, 22)
		tx(12, yy, who, wc, 12 if is_other else 11)
		yy += 15
	if lines.size():
		draw_lines(lines, 12, yy, col, TH["unni"])
		yy += lines.size() * LH
	if c.has("say") or c.has("me") or c.has("think"):
		hits.clear()
		hit(Rect2(0, 0, 320, 240), S.talk_next)
		if int(clock * 2) % 2 == 0:
			tx(300, 236 - 12, "▼", C(20, 22, 24), 7)
		return
	hits.clear()
	if q != "":
		tx(12, yy, q, C(18, 19, 20), 7)
		yy += 12
	for o in opts:
		var ol := wrapt(o[0], 280)
		var bh := ol.size() * LH + op * 2
		var r := Rect2(12, yy, 296, bh)
		rr(r, 3, C(6, 19, 17))
		draw_lines(ol, 18, yy + op, Color.WHITE, TH["unni"])
		hit(r, o[1])
		yy += bh + gap
	if pick_names.size():
		var x := 12.0
		var sel: Array = S.talk.get("sel", [])
		for i in pick_names.size():
			var id: String = pick_names[i]
			if i > 0 and i % 4 == 0:
				x = 12.0
				yy += 20
			x += chip(x, yy, S.D["names"][id], id in sel, TH["unni"], S.talk_pick.bind(id), Rect2(0, 0, 320, 240)) + 4
		yy += 22
		var r := Rect2(12, yy, 296, 17)
		var any: bool = sel.size() > 0
		rr(r, 3, C(6, 19, 17) if any else C(7, 9, 12))
		var lab := "이 사람들" if any else "모르겠다 (고르지 않는다)"
		tx(160 - tw(lab) / 2, yy + 3, lab, Color.WHITE)
		hit(r, S.talk_pick_done)

# ---------- 버튼이 하는 일 ----------
func _on_thought(_t: String) -> void:
	thought_until = clock + 7.0
	queue_redraw()

func _on_heard(t: String) -> void:
	sound = {"t": t, "until": clock + 6.0}
	queue_redraw()

func _sound_on() -> bool:
	return not sound.is_empty() and clock < sound["until"]

func _photo(i: int) -> void:
	var p: Dictionary = S.D["photos"][i]
	if p.get("lock", false) and S.flags.has("act3") and not S.album_open():
		_pad_open("album")
		return
	S.photo_tap(i)

# ---------- 번호 칸 (잠금 화면, '자료' 앨범) ----------
func _pad_open(what: String) -> void:
	pad = {"for": what, "in": "", "msg": ""}
	var k := "pad_" + what
	if not S.seen_think.has(k):
		S.seen_think[k] = true
		S.say(S.D["lock"]["think"] if what == "lock" else S.D["album_pad_think"])
	queue_redraw()

func _pad_close() -> void:
	pad = {}
	queue_redraw()

func _pad_digit(d: String) -> void:
	if pad.is_empty() or String(pad["in"]).length() >= 4:
		return
	pad["in"] = String(pad["in"]) + d
	pad["msg"] = ""
	if String(pad["in"]).length() == 4:
		if pad["in"] == String(S.D["lock"]["code"]):
			var what: String = pad["for"]
			pad = {}
			if what == "lock":
				_unlock("unni")
			else:
				S.album_unlock()
		else:
			pad["in"] = ""
			pad["msg"] = "번호가 틀렸다"
			if not S.seen_think.has("pad_wrong"):
				S.seen_think["pad_wrong"] = true
				S.say(S.D["lock"]["wrong"])
	queue_redraw()

func _pad_del() -> void:
	if not pad.is_empty():
		pad["in"] = String(pad["in"]).substr(0, maxi(0, String(pad["in"]).length() - 1))
		queue_redraw()

func pad_key(ev: InputEventKey) -> bool:
	if pad.is_empty() or up != "unni":
		return false
	var u := ev.unicode
	if u >= 48 and u <= 57:
		_pad_digit(String.chr(u))
	elif ev.keycode == KEY_BACKSPACE:
		_pad_del()
	elif ev.keycode == KEY_ESCAPE:
		_pad_close()
	else:
		return false
	return true

func _draw_pad(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(SX, sy + BAR, SW, 240 - sy - BAR), C(2, 3, 5))
	hits.clear()   # 번호 칸이 떠 있는 동안 다른 곳은 누를 수 없다
	var title := "잠금 번호" if pad["for"] == "lock" else "'자료' 앨범 · 잠금 번호"
	tx(SX + SW / 2 - tw(title) / 2, sy + 18, title, C(26, 27, 28))
	var n := String(pad["in"]).length()
	for i in 4:
		var cx := SX + SW / 2 - 27 + i * 18
		if i < n:
			rr(Rect2(cx, sy + 36, 8, 8), 4, C(30, 30, 30))
		else:
			frame(Rect2(cx, sy + 36, 8, 8), C(18, 19, 21))
	if String(pad["msg"]) != "":
		tx(SX + SW / 2 - tw(pad["msg"], 7) / 2, sy + 50, pad["msg"], RED, 7)
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "취소", "0", "지움"]
	for i in keys.size():
		var bx := SX + 23 + (i % 3) * 50
		var by := sy + 62 + int(i / 3) * 34
		var r := Rect2(bx, by, 44, 28)
		var k: String = keys[i]
		var dig := k.length() == 1
		rr(r, 14 if dig else 4, C(8, 10, 13) if dig else C(2, 3, 5))
		tx(bx + 22 - tw(k, 11 if dig else 9) / 2, by + (7 if dig else 9), k, C(29, 30, 30) if dig else C(20, 21, 23), 11 if dig else 9)
		if dig:
			hit(r, _pad_digit.bind(k))
		elif k == "취소":
			hit(r, _pad_close)
		else:
			hit(r, _pad_del)

func _goto_sms(ph: String, id: String) -> void:
	if banner.get("chat", "") == "sms:" + id:
		banner = {}
	nav[ph]["view"] = "smsth"
	nav[ph]["sms"] = id
	nav[ph]["scroll"] = 0.0
	S.open_sms(id)

func _rep_how(h: String) -> void:
	rep["how"] = h

func _rep_fact(c: String) -> void:
	var f: Array = rep["facts"]
	if c in f:
		f.erase(c)
	else:
		f.append(c)

func _rep_quiet() -> void:
	rep["quiet"] = not rep["quiet"]

func _rep_send(ph: String) -> void:
	S.do_report(rep["how"], rep["facts"], rep["quiet"])
	_goto_chat(ph, "police")

var _ded_down := false

func _ded_show(id: String) -> void:
	ded_at = id
	book_scroll = 0.0

func _ded_ans(id: String, i: int) -> void:
	ded_sel[id]["a"] = i

func _ded_clue(id: String, c: String) -> void:
	var a: Array = ded_sel[id]["c"]
	if c in a:
		a.erase(c)
	else:
		a.append(c)

func _ded_go(id: String) -> void:
	var sel: Dictionary = ded_sel.get(id, {"a": -1, "c": []})
	if S.deduce(id, int(sel["a"]), sel["c"]):
		book_scroll = 0.0
	else:
		_ded_down = true

func _on_flash(t: String) -> void:
	toast = {"t": t, "until": clock + 3.5}
	queue_redraw()

func _open_book() -> void:
	book = true
	if S.solved(ded_at):
		ded_at = ""
	book_scroll = 0.0

func _close_book() -> void:
	book = false

func _pick_tab(i: int) -> void:
	book_tab = i
	if S.solved(ded_at):
		ded_at = ""      # 다시 열면 아직 못 푼 물음부터
	book_scroll = 0.0

func _unlock(ph: String) -> void:
	unlocked = true
	S.flags["unni_open"] = S.minute()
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

func _logout_do() -> void:
	confirm = ""
	S.logout_all()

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
			S.flags["unni_open"] = S.minute()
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
	if view in ["calls", "settings", "memo"]:
		S.app_opened(view)

func _goto_chat(ph: String, chat: String) -> void:
	if chat == "csms":
		_go(ph, "csms")
		if banner.get("chat", "") == chat:
			banner = {}
		return
	if chat.begins_with("sms:"):
		_goto_sms(ph, chat.substr(4))
		if banner.get("chat", "") == chat:
			banner = {}
		return
	if chat == "calls":
		_go(ph, "calls")
		return
	if ph == "unni" and (chat == "chats" or S.flags.has("locked")):
		_go(ph, "chats")
		return
	nav[ph]["view"] = "chat"
	nav[ph]["chat"] = chat
	nav[ph]["scroll"] = 0.0
	nav[ph]["cmp"] = {}
	S.open_chat(ph, chat)
	if banner.get("chat", "") == chat:
		banner = {}

func back() -> void:
	if pause:
		pause = false
		queue_redraw()
		return
	if title:
		title_page = 0
		return
	if cards.size() or not cine.is_empty() or talking() or not S.ending.is_empty():
		return
	if laptop:
		close_laptop()
		return
	if not pad.is_empty():
		pad = {}
	elif confirm != "":
		confirm = ""
	elif book:
		book = false
	elif up != "":
		var v: Dictionary = nav[up]
		if not v["cmp"].is_empty():
			v["cmp"] = {}
		elif v["view"] in ["chat", "report"] or (v["view"] == "csms" and S.pro == ""):
			_go(up, "chats")
		elif v["view"] == "smsth":
			_go(up, "sms")
		elif v["view"] == "memoth":
			_go(up, "memo")
		elif up == "unni" and v["view"] not in ["home", "lock"]:
			_go(up, "home")
		else:
			down()

func _on_notify(ph: String, chat: String, who: String, text: String) -> void:
	# 지금 보고 있는 대화방이면 바로 읽음
	if up == ph and nav[ph]["view"] == "chat" and nav[ph]["chat"] == chat:
		S.open_chat(ph, chat)
		return
	if up == ph and chat.begins_with("sms:") and nav[ph]["view"] == "smsth" and nav[ph].get("sms", "") == chat.substr(4):
		S.open_sms(chat.substr(4))
		return
	if chat == "csms" and up == "choa" and nav["choa"]["view"] == "csms":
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

# 방에 있을 때 오른쪽 아래 그림의 이름 (마우스를 올리면 뜬다)
func hud_name(p: Vector2) -> String:
	if blocking() or p.y < 208:
		return ""
	var names := ["언니 폰", "초아 폰", "수첩"] if have_unni else ["초아 폰", "수첩"]
	if S.pro != "":
		names = ["초아 폰"]
	var i := int(floorf((p.x - (316.0 - names.size() * 19.0)) / 19.0))
	return names[i] if i >= 0 and i < names.size() and p.x < 316 else ""

func wheel(p: Vector2, d: float) -> bool:
	if cards.size() or not cine.is_empty() or talking() or laptop or not S.ending.is_empty():
		return true
	if book:
		book_scroll = clampf(book_scroll + d * 14.0, 0.0, book_max)
		return true
	if up == "":
		return false
	var v: Dictionary = nav[up]
	if _regions.has("cmp") and (_regions["cmp"] as Rect2).has_point(p) and not v["cmp"].is_empty():
		v["cmp"]["scroll"] = clampf(v["cmp"]["scroll"] + d * 14.0, 0.0, v["cmp"].get("max", 0.0))
	elif v["view"] in ["chat", "smsth", "csms"]:
		v["scroll"] = clampf(v["scroll"] - d * 14.0, 0.0, v["max"])   # 대화방은 아래에서부터
	else:
		v["scroll"] = clampf(v["scroll"] + d * 14.0, 0.0, v["max"])
	return true

# ---------- 언니 노트북 (책상 위, 3막) ----------
# 가까이 보는 화면이라 글자를 읽을 수 있다. 비밀번호는 키보드로 친다.
const LAP := Rect2(22, 12, 276, 186)

func open_laptop() -> void:
	if S.flags.has("gave_laptop"):
		S.say("노트북은 이제 없다. 도겸이 가져갔어.")
		return
	if up != "":
		down()
	book = false
	laptop = true
	lap_in = ""
	lap_send = false
	if not S.seen_think.has("laptop_look"):
		S.seen_think["laptop_look"] = true
		S.say("언니 노트북. 뚜껑에 포스트잇 두 장.")

func close_laptop() -> void:
	laptop = false
	lap_send = false

func lap_key(ev: InputEventKey) -> bool:
	if not laptop:
		return false
	if S.lap["open"]:
		return ev.keycode != KEY_ESCAPE
	match ev.keycode:
		KEY_BACKSPACE:
			lap_in = lap_in.substr(0, maxi(0, lap_in.length() - 1))
		KEY_ENTER, KEY_KP_ENTER:
			_lap_enter()
		KEY_ESCAPE:
			return false
		_:
			var u := ev.unicode
			if u >= 33 and u < 127 and lap_in.length() < 20 and not S.lap_locked():
				lap_in += String.chr(u)
	queue_redraw()
	return true

func _lap_enter() -> void:
	if lap_in == "" or S.lap_locked():
		return
	S.lap_try(lap_in)
	lap_in = ""

func _draw_laptop() -> void:
	hits.clear()   # 노트북이 화면을 다 덮는다: 아래 버튼은 누를 수 없다
	fill(Rect2(0, 0, 320, 240), C(0, 0, 0))
	# 몸체: 화면 테두리와 아래 키보드 판
	rr(Rect2(LAP.position.x - 6, LAP.position.y - 6, LAP.size.x + 12, LAP.size.y + 12), 6, C(6, 6, 7))
	fill(Rect2(8, 204, 304, 4), C(17, 17, 18))
	rr(Rect2(4, 206, 312, 34), 4, C(20, 20, 21))
	if S.lap["open"]:
		_lap_desktop()
	else:
		_lap_lock()
	# 닫기
	var cr := Rect2(276, 0, 44, 11)
	fill(cr, C(2, 2, 3))
	tx(298 - tw("닫기", 7) / 2, 1, "닫기", C(24, 24, 24), 7)
	hit(cr, close_laptop)
	# 아래: 지금 생각 (노트북을 보는 동안에도)
	if clock < thought_until and S.thoughts.size():
		var t: String = S.thoughts[-1]["t"]
		var lines := wrapt(t, 290)
		var h := lines.size() * LH + 5
		rr(Rect2(10, 238 - h, 300, h), 2, PANEL)
		draw_lines(lines.slice(0, 2), 160 - wrap_w(lines) / 2, 240 - h, PANEL_T, TH["unni"])

func _lap_lock() -> void:
	var L: Dictionary = S.D["laptop"]
	for i in 19:
		fill(Rect2(LAP.position.x, LAP.position.y + i * 10, LAP.size.x, 10), C(6, 5, 12).lerp(C(14, 9, 14), i / 18.0))
	var cx := LAP.position.x + LAP.size.x / 2
	rr(Rect2(cx - 13, 44, 26, 26), 12, C(24, 20, 16))
	tx(cx - tw("초롱", 9) / 2, 52, "초롱", C(8, 6, 6))
	tx(cx - tw("한초롱", 11) / 2, 76, "한초롱", C(30, 30, 30), 11)
	var fr := Rect2(cx - 56, 96, 112, 16)
	rr(fr, 4, C(26, 26, 28))
	var dots := "●".repeat(lap_in.length())
	if S.lap_locked():
		var left := int(ceilf((float(S.lap["lock"]) - S.t) / 60.0))
		tx(fr.position.x + 6, fr.position.y + 3, "%d분 뒤에 다시" % left, C(14, 14, 15))
	else:
		tx(fr.position.x + 6, fr.position.y + 3, dots, C(4, 4, 6))
		if int(clock * 2) % 2 == 0:
			fill(Rect2(fr.position.x + 7 + tw(dots), fr.position.y + 3, 1, 10), C(4, 4, 6))
	tx(fr.end.x - 11, fr.position.y + 4, "A", C(12, 12, 14), 7)
	hit(Rect2(fr.end.x + 4, fr.position.y, 18, 16), _lap_enter)
	rr(Rect2(fr.end.x + 4, fr.position.y, 18, 16), 8, C(20, 20, 22))
	tx(fr.end.x + 9, fr.position.y + 3, "→", C(4, 4, 6))
	var hint := "힌트: " + String(L["hint"])
	tx(cx - tw(hint) / 2, 117, hint, C(26, 24, 28))
	var msg: String = S.lap["msg"]
	if msg != "":
		tx(cx - tw(msg) / 2, 132, msg, C(30, 18, 16))
	var ks := "키보드로 친다 · Enter"
	tx(cx - tw(ks, 7) / 2, 184, ks, C(16, 15, 18), 7)

func _lap_desktop() -> void:
	var L: Dictionary = S.D["laptop"]
	fill(LAP, C(8, 12, 16))
	# 메뉴 줄
	fill(Rect2(LAP.position.x, LAP.position.y, LAP.size.x, 10), C(26, 26, 27))
	tx(LAP.position.x + 5, LAP.position.y + 1, "파일   편집   보기", C(4, 4, 5), 7)
	tx(LAP.end.x - 5 - tw(S.now(), 7), LAP.position.y + 1, S.now(), C(4, 4, 5), 7)
	# '정리' 폴더 창
	var wr := Rect2(LAP.position.x + 6, LAP.position.y + 16, LAP.size.x - 12, LAP.size.y - 22)
	rr(wr, 3, C(28, 28, 29))
	fill(Rect2(wr.position.x, wr.position.y, wr.size.x, 13), C(22, 22, 23))
	tx(wr.position.x + 5, wr.position.y + 2, "정리", C(4, 4, 5), 7)
	var lx := wr.position.x + 4
	var ly := wr.position.y + 17
	var files: Array = L["files"]
	for f in files:
		var on: bool = lap_sel == f["id"]
		var r := Rect2(lx, ly, 104, 15)
		if on:
			rr(r, 2, C(8, 14, 26))
		fill(Rect2(lx + 3, ly + 3, 7, 9), C(26, 26, 28) if on else C(18, 18, 20))
		fill(Rect2(lx + 3, ly + 3, 7, 2), C(8, 14, 26) if not on else C(30, 30, 30))
		tx(lx + 13, ly + 3, clip(String(f["name"]), 88, 7), Color.WHITE if on else C(4, 4, 5), 7)
		if not S.lap["seen"].has(f["id"]):
			fill(Rect2(lx + 99, ly + 6, 3, 3), C(28, 8, 6))
		hit(r, _lap_pick.bind(String(f["id"])))
		ly += 17
	# 오른쪽: 고른 파일 미리보기
	var pv := Rect2(wr.position.x + 112, wr.position.y + 17, wr.size.x - 116, wr.size.y - 42)
	fill(pv, C(31, 31, 31))
	frame(pv, C(20, 20, 21))
	if lap_sel == "":
		tx(pv.position.x + 6, pv.position.y + 6, "파일을 고르면 여기에 보인다", C(14, 14, 15), 7)
	else:
		for f in files:
			if f["id"] != lap_sel:
				continue
			tx(pv.position.x + 5, pv.position.y + 4, clip(String(f["name"]), pv.size.x - 10, 7), C(10, 10, 12), 7)
			var y := pv.position.y + 16
			for para in String(f["text"]).split("\n"):
				var ls := wrapt(para, pv.size.x - 10)
				draw_lines(ls, pv.position.x + 5, y, C(3, 3, 4), PAPER_TH)
				y += ls.size() * LH + 2
	# 아래: 자료 보내기 (메일)
	var by := wr.end.y - 21
	if lap_send:
		var targets := S.evidence_targets()
		var x := wr.position.x + 6
		tx(x, by + 4, "받는 사람:", C(8, 8, 10), 7)
		x += 46
		if targets.is_empty():
			tx(x, by + 4, "메일 주소를 아는 사람이 없다", C(16, 8, 6), 7)
		for tg in targets:
			var sent: bool = S.flags.has("evidence_" + String(tg[0]))
			var lab: String = String(tg[1]) + (" · 보냄" if sent else "")
			var w := tw(lab) + 12
			var rr2 := Rect2(x, by, w, 17)
			rr(rr2, 4, C(12, 12, 14) if sent else C(8, 14, 26))
			tx(x + 6, by + 3, lab, Color.WHITE)
			if not sent:
				hit(rr2, _lap_mail.bind(String(tg[0])))
			x += w + 4
	else:
		var br := Rect2(wr.position.x + 6, by, 104, 17)
		rr(br, 4, C(8, 14, 26))
		tx(br.position.x + 52 - tw("자료 보내기 (메일)") / 2, by + 3, "자료 보내기 (메일)", Color.WHITE)
		hit(br, _lap_send_on)

func _lap_pick(id: String) -> void:
	lap_sel = id
	S.lap_file(id)

func _lap_send_on() -> void:
	lap_send = true

func _lap_mail(to: String) -> void:
	S.send_evidence(to)
	lap_send = false

# ---------- 엔딩 (17장) ----------
var _end_seen := -1          # 지금 단계를 처음 그린 때 (엄마의 '1', 두 시계)
var _end_clock := 0.0
var _epi_at := 0             # 에필로그: 이 쪽의 첫 줄
var _epi_more := -1          # 다음 쪽의 첫 줄 (없으면 -1)

func _epi_next() -> void:
	if _epi_more >= 0:
		_epi_at = _epi_more
	else:
		S.ending_next()

func _end_block(st: Dictionary, h_only: bool, y: float, fresh: bool) -> float:
	# 한 단계를 그린다 (h_only면 높이만 잰다)
	var text := ""
	var who := ""
	var col := PANEL_T
	var w := 292.0
	if st.has("note"):
		text = st["note"]
		col = C(17, 17, 16)
	elif st.has("say"):
		who = st["say"]
		text = st["t"]
	elif st.has("me"):
		who = "초아"
		text = st["me"]
	elif st.has("think"):
		who = "초아 · 생각"
		text = st["think"]
		col = C(22, 22, 20)
	if text != "":
		var ls := wrapt(text, w)
		var h := ls.size() * LH + (14.0 if who != "" else 0.0) + 6
		if not h_only:
			if who != "":
				tx(14, y, who, YELLOW if st.has("say") else C(31, 22, 22), 7)
			draw_lines(ls, 14, y + (12.0 if who != "" else 0.0), col, TH["unni"])
		return h
	if st.has("msg") or st.has("sms") or st.has("mom"):
		var mine: bool = st.has("mom")
		var body: String = st.get("msg", st.get("sms", st.get("mom", "")))
		var lab: String = "초아 폰 · 언니" if st.has("msg") else ("문자 · " + String(st.get("who", "")) if st.has("sms") else "초아 폰 · 엄마")
		var ls2 := wrapt(body, BUB_W + 40)
		var bw := wrap_w(ls2) + PAD_X * 2
		var bh := ls2.size() * LH + PAD_Y * 2
		if not h_only:
			var th: Dictionary = TH["choa"] if not st.has("sms") else TH["unni"]
			tx(14, y, lab, C(16, 17, 18), 7)
			var bx := 306.0 - bw if mine else 14.0
			rr(Rect2(bx, y + 11, bw, bh), 4, th["me"] if mine else th["them"])
			draw_lines(ls2, bx + PAD_X, y + 11 + PAD_Y, th["me_t"] if mine else th["them_t"], th)
			if mine:
				# '1'이 붙었다가, 몇 초 뒤 엄마가 읽어서 사라진다
				if not fresh or clock - _end_clock < 3.5:
					tx(bx - 9, y + 11 + bh - 9, "1", YELLOW, 7)
				else:
					tx(bx - 22, y + 11 + bh - 9, "읽음", C(16, 17, 18), 7)
		return bh + 17
	if st.has("call"):
		if not h_only:
			tx(14, y, "초아 폰 · " + String(st["call"]) + " · 전화가 온다", C(24, 25, 26))
			var r := Rect2(110, y + 16, 100, 20)
			rr(r, 8, C(6, 20, 10))
			tx(160 - tw("받는다") / 2, y + 20, "받는다", Color.WHITE)
			if fresh:
				hit(r, S.ending_next)
		return 44.0
	if st.has("mirror"):
		if not h_only:
			# 두 개의 시계가 나란히 떠 있다가 겹쳐진다
			var k := clampf((clock - _end_clock) / 3.0, 0.0, 1.0) if fresh else 1.0
			var gap := 70.0 * (1.0 - k)
			tx(160 - gap - tw("06:52", 24) / 2, y + 4, "06:52", Color(1, 0.86, 0.86, 0.6 + 0.4 * (1.0 - k)), 24)
			tx(160 + gap - tw("06:52", 24) / 2, y + 4, "06:52", Color(0.86, 0.9, 1, 0.6 + 0.4 * (1.0 - k)), 24)
			if k < 1.0:
				tx(160 - gap - tw("초아", 7) / 2, y + 30, "초아", C(18, 18, 18), 7)
				tx(160 + gap - tw("언니", 7) / 2, y + 30, "언니", C(18, 18, 18), 7)
		return 44.0
	return 0.0

func _draw_ending() -> void:
	hits.clear()
	var E: Dictionary = S.ending
	fill(Rect2(0, 0, 320, 240), C(1, 1, 2))
	var page := int(E["page"])
	if page == 0:
		var i := int(E["i"])
		if _end_seen != i:
			_end_seen = i
			_end_clock = clock
		var steps: Array = E["steps"]
		# 아래에서 위로 쌓는다: 맨 아래가 지금 단계
		var y := 222.0
		var k := i
		while k >= 0 and y > 12:
			var h := _end_block(steps[k], true, 0, k == i)
			y -= h
			if y < 8 and k != i:
				break
			_end_block(steps[k], false, y, k == i)
			k -= 1
		fill(Rect2(0, 0, 320, 10), C(1, 1, 2))
		if not steps[i].has("call"):
			hit(Rect2(0, 0, 320, 240), S.ending_next)
			if int(clock * 2) % 2 == 0:
				tx(300, 228, "▼", C(20, 22, 24), 7)
		return
	tx(14, 10, "엔딩", C(16, 16, 16), 7)
	tx(14, 20, String(E["title"]), C(30, 30, 29), 24)
	var y2 := 52.0
	if page == 1:
		# 한 쪽에 들어가는 만큼만, 나머지는 다음 쪽
		var epi: Array = E["epi"]
		_epi_more = -1
		for k in range(_epi_at, epi.size()):
			var ls := wrapt("· " + String(epi[k]["t"]), 292)
			if y2 + ls.size() * LH > 222 and k > _epi_at:
				_epi_more = k
				break
			draw_lines(ls, 14, y2, PANEL_T, TH["unni"])
			y2 += ls.size() * LH + 3
		hit(Rect2(0, 0, 320, 240), _epi_next)
		if int(clock * 2) % 2 == 0:
			tx(300, 228, "▼", C(20, 22, 24), 7)
		return
	var R: Dictionary = S.record()
	if String(E["hint"]) != "":
		tx(14, y2, "다음 회차 힌트", C(16, 16, 16), 7)
		y2 += 11
		var hl := wrapt("\"" + String(E["hint"]) + "\"", 292)
		draw_lines(hl, 14, y2, YELLOW, TH["unni"])
		y2 += hl.size() * LH + 8
	tx(14, y2, "말투 수집  %d / %d" % [R["got"], R["all"]], PANEL_T)
	y2 += 18
	tx(14, y2, "추리 정리", C(16, 16, 16), 7)
	y2 += 11
	for d in R["ded"]:
		var at: int = d[1]
		var res := ("%02d:%02d 정리 · 틀림 %d" % [at / 60, at % 60, d[2]]) if at >= 0 else "정리 못 함"
		tx(14, y2, clip(String(d[0]).split(" (")[0], 196, 7), C(22, 22, 21), 7)
		tx(306 - tw(res, 7), y2, res, PANEL_T if at >= 0 else C(16, 14, 13), 7)
		y2 += 11
	# 도움 받을 곳 (출시 전에 다시 확인)
	var help := "도움이 필요하면 · 긴급 112 · 실종 182 · 공익신고 상담 1398"
	tx(160 - tw(help, 7) / 2, 200, help, C(16, 17, 18), 7)
	var r := Rect2(110, 214, 100, 18)
	rr(r, 4, C(8, 10, 14))
	tx(160 - tw("처음부터 다시") / 2, 217, "처음부터 다시", Color.WHITE)
	hit(r, _restart)

func _restart() -> void:
	get_tree().reload_current_scene()

# ---------- 시작 화면 ----------
# 불 꺼진 언니 방에서 책상 위 휴대폰만 이따금 켜진다 (방은 main.gd가 뒤에 그린다)
const T_LOOP := 13.0

func title_glow() -> float:
	var t := fmod(clock + 1.4, T_LOOP)
	return smoothstep(2.4, 2.6, t) * (1.0 - smoothstep(8.6, 9.6, t))

# 큰 '1': 메신저의 안 읽은 표시. 점 하나의 크기 k
const ONE := ["..##.", ".###.", "####.", "..##.", "..##.", "..##.", "..##.", "..##.", "..##.", "#####", "#####"]
func _one(cx: float, cy: float, k: float, c: Color) -> void:
	for j in ONE.size():
		for i in 5:
			if ONE[j][i] == "#":
				draw_rect(Rect2(roundf(cx + (i - 2.5) * k), roundf(cy + (j - 5.5) * k), ceilf(k), ceilf(k)), c)

func _btn(r: Rect2, s: String, cb: Callable, main := false) -> void:
	var mp := get_viewport().get_mouse_position()
	var on := r.has_point(mp)
	if on or main:
		rr(r, 2, C(28, 23, 5) if on else C(7, 8, 11))
	tx(r.position.x + 8, r.get_center().y - 5, s, C(3, 3, 4) if on else C(28, 28, 27))
	hit(r, cb)

func _draw_title() -> void:
	# 왼쪽을 어둡게 눌러 글자 자리를 만든다
	for i in 40:
		draw_rect(Rect2(i * 5, 0, 5, 240), Color(0, 0, 0.01, 0.9 * pow(1.0 - i / 40.0, 0.8)))
	if title_page == 1:
		_draw_title_mode()
		return
	_one(42, 66, 6.0, YELLOW)
	tx(22, 112, "언니가 나에게", C(27, 28, 29), 11)
	tx(22, 126, "메시지를 보냈다", C(27, 28, 29), 11)
	_btn(Rect2(18, 164, 84, 19), "시작", _title_next, true)
	_btn(Rect2(18, 187, 84, 19), "끝내기", _quit)
	# 휴대폰이 켜지면 잠깐 '입력 중', 그리고 아무 말도 오지 않는다
	var t := fmod(clock + 1.4, T_LOOP)
	if t > 3.4 and t < 7.6:
		var dots := ".".repeat(1 + int(t * 2.5) % 3)
		tx_out(232, 150, "언니", C(18, 20, 23), 7)
		tx_out(232, 160, "입력 중" + dots, C(27, 28, 30), 9)
	tx(22, 224, "이어폰이나 헤드폰을 권합니다", C(12, 13, 15), 7)

func _draw_title_mode() -> void:
	fill(Rect2(0, 0, 320, 240), Color(0, 0, 0.01, 0.72))
	tx(30, 22, "시작하기 전에", Color.WHITE, 11)
	var ls := wrapt("실종과 감금, 직장 내 부정을 다룹니다. 폭력은 장면으로 보여 주지 않고, 갑자기 튀어나오는 연출도 없습니다.", 258)
	draw_lines(ls, 30, 42, C(20, 21, 23), TH["unni"])
	var y := 46.0 + ls.size() * LH + 8
	for m in [["story", "이야기 모드", "막히면 초아의 생각이 길을 짚어 준다. 처음이라면 이쪽"], ["basic", "기본 모드", "스스로 알아챈다. 힌트가 적다"]]:
		var on: bool = title_mode == m[0]
		var r := Rect2(30, y, 260, 31)
		rr(r, 2, C(8, 9, 12) if on else C(3, 3, 5))
		if on:
			fill(Rect2(30, y + 2, 2, 27), YELLOW)
		tx(40, y + 5, m[1], Color.WHITE if on else C(18, 19, 21))
		tx(40, y + 18, m[2], C(20, 21, 23) if on else C(13, 14, 15), 7)
		hit(r, _title_pick.bind(m[0]))
		y += 35
	y += 8
	_btn(Rect2(30, y, 84, 19), "시작하기", _title_start.bind(false), true)
	if seen_pro:
		_btn(Rect2(120, y, 120, 19), "프롤로그 건너뛰기", _title_start.bind(true), true)
	_btn(Rect2(248, y, 42, 19), "뒤로", back)

func _title_next() -> void:
	title_page = 1

func _title_pick(m: String) -> void:
	title_mode = m

const SETTINGS := "user://settings.cfg"

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS) == OK:
		sens = clampf(float(cf.get_value("mouse", "sens", 1.0)), 0.2, 3.0)
		seen_pro = bool(cf.get_value("game", "prologue", false))

func _set_sens(d: float) -> void:
	sens = clampf(snappedf(sens + d, 0.1), 0.2, 3.0)
	_save_settings()

func save_seen() -> void:
	if not seen_pro:
		seen_pro = true
		_save_settings()

func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("mouse", "sens", sens)
	cf.set_value("game", "prologue", seen_pro)
	cf.save(SETTINGS)

func _draw_pause() -> void:
	hits.clear()
	fill(Rect2(0, 0, 320, 240), C(1, 1, 2))
	tx(160 - tw("잠깐 멈춤", 11) / 2, 34, "잠깐 멈춤", Color.WHITE, 11)
	var b := Rect2(100, 62, 120, 22)
	rr(b, 3, C(7, 21, 11))
	tx(160 - tw("계속하기") / 2, 68, "계속하기", Color.WHITE)
	hit(b, back)
	var s := "마우스 빠르기  %.1f" % sens
	tx(160 - tw(s) / 2, 102, s, C(26, 27, 29))
	for d in [[-0.1, 72, "느리게"], [0.1, 208, "빠르게"]]:
		var r := Rect2(d[1], 97, 40, 18)
		rr(r, 3, C(8, 10, 14))
		tx(r.get_center().x - tw(d[2]) / 2, 101, d[2], C(28, 29, 30))
		hit(r, _set_sens.bind(d[0]))
	var keys := [["W A S D", "걷기"], ["마우스", "둘러보기"], ["클릭, E", "보기, 집기"], ["오른쪽 클릭", "뒤로"], ["Tab / Q / N", "언니 폰 / 초아 폰 / 수첩"], ["T", "시간 빨리"], ["F11", "전체 화면"]]
	for i in keys.size():
		tx(150 - tw(keys[i][0], 7), 128 + i * 11, keys[i][0], C(28, 25, 10), 7)
		tx(160, 128 + i * 11, keys[i][1], C(22, 23, 25), 7)
	var q := Rect2(125, 212, 70, 18)
	if S.pro != "":
		q.position.x = 172
		var sk := Rect2(62, 212, 100, 18)
		rr(sk, 3, C(8, 10, 14))
		tx(112 - tw("프롤로그 건너뛰기") / 2, 216, "프롤로그 건너뛰기", C(28, 29, 30))
		hit(sk, _skip)
	rr(q, 3, C(9, 6, 7))
	tx(q.get_center().x - tw("게임 끝내기") / 2, 216, "게임 끝내기", C(26, 24, 24))
	hit(q, _quit)

func _quit() -> void:
	get_tree().quit()

func _title_start(skip: bool) -> void:
	S.mode = title_mode
	title = false
	started.emit(skip)
	queue_redraw()

func _skip() -> void:
	pause = false
	skipped.emit()

# ---------- 까만 화면의 글 ----------
func show_card(lines: Array, cb: Callable) -> void:
	cards.append({"lines": lines, "cb": cb, "at": clock, "dur": 4.2})
	queue_redraw()

func _card_next(force := false) -> void:
	if cards.is_empty() or (not force and clock - float(cards[0]["at"]) < 0.7):
		return
	var c: Dictionary = cards.pop_front()
	(c["cb"] as Callable).call()

func _draw_card() -> void:
	fill(Rect2(0, 0, 320, 240), Color.BLACK)
	var c: Dictionary = cards[0]
	var t: float = clock - c["at"]
	var out := 1.0 - smoothstep(float(c["dur"]) - 0.7, float(c["dur"]), t)
	var ls: Array = c["lines"]
	for i in ls.size():
		var a := smoothstep(0.3 + i * 0.7, 1.1 + i * 0.7, t) * out
		var col := Color(0.92, 0.91, 0.87, a) if i == ls.size() - 1 else Color(0.6, 0.62, 0.66, a)
		tx(160 - tw(ls[i], 11) / 2, 113 + (i - (ls.size() - 1) / 2.0) * 20, ls[i], col, 11)
	hit(Rect2(0, 0, 320, 240), _card_next)

# ---------- 첫 메시지 ----------
# 왼손에 언니 휴대폰, 오른손에 초아 휴대폰. 언니 폰은 까만데 '언니'가 말을 건다
const CINE_LEN := [2.6, 2.4, 6.0, 6.0, 6.0, 6.0, 6.5]

func _on_cine(id: String) -> void:
	cine = {"id": id, "p": 0, "at": clock}
	banner = {}
	queue_redraw()

func _cine_next() -> void:
	var p := int(cine["p"]) + 1
	if p >= CINE_LEN.size():
		var id: String = cine["id"]
		cine = {}
		banner = {}
		cine_done.emit(id)
		return
	cine["p"] = p
	cine["at"] = clock

func _cine_click() -> void:
	if clock - float(cine["at"]) > (0.6 if int(cine["p"]) < 6 else 2.5):
		_cine_next()

func _draw_cine() -> void:
	fill(Rect2(0, 0, 320, 240), Color.BLACK)
	hit(Rect2(0, 0, 320, 240), _cine_click)
	var p := int(cine["p"])
	var t: float = clock - cine["at"]
	if p == 6:
		# '1'이 커져서 제목이 된다
		var e := 1.0 - pow(1.0 - clampf(t / 1.1, 0.0, 1.0), 3.0)
		var out := 1.0 - smoothstep(5.6, 6.4, t)
		_one(lerpf(273, 160, e), lerpf(97, 92, e), lerpf(1.0, 9.0, e), Color(YELLOW, out))
		var sub := "언니가 나에게 메시지를 보냈다"
		tx(160 - tw(sub, 11) / 2, 164, sub, Color(0.9, 0.9, 0.88, smoothstep(1.5, 2.4, t) * out), 11)
		return
	var a := smoothstep(0.0, 0.8, t) if p == 0 else 1.0
	# 언니 휴대폰: 까맣다
	var lit := p == 3
	rr(Rect2(38, 34, 92, 140), 8, C(9, 10, 11) if lit else C(5, 6, 7))
	rr(Rect2(39, 35, 90, 138), 7, C(3, 3, 4))
	fill(Rect2(43, 44, 82, 120), C(1, 1, 2))
	for i in 5:
		fill(Rect2(46 + i * 6, 47 + i * 9, 9, 1), Color(1, 1, 1, 0.05 if lit else 0.025))   # 까만 유리에 비친 빛
	tx(84 - tw("언니 휴대폰", 7) / 2, 180, "언니 휴대폰", Color(0.75, 0.77, 0.8, a) if lit else Color(0.42, 0.43, 0.46, a), 7)
	# 초아 휴대폰
	var on := p >= 1
	var th: Dictionary = TH["choa"]
	var shake := (1.0 if int(clock * 24) % 2 == 0 else -1.0) if p == 2 and t < 0.5 else 0.0
	rr(Rect2(190 + shake, 34, 92, 140), 8, th["edge"] if on else C(12, 9, 9))
	rr(Rect2(191 + shake, 35, 90, 138), 7, th["body"] if on else C(8, 6, 6))
	fill(Rect2(195 + shake, 44, 82, 120), C(5, 6, 10) if on else C(1, 1, 2))
	tx(236 - tw("내 휴대폰", 7) / 2, 180, "내 휴대폰", Color(0.75, 0.77, 0.8, a) if on and not lit else Color(0.42, 0.43, 0.46, a), 7)
	if on:
		tx(236 - tw("01:06", 11) / 2, 54, "01:06", Color.WHITE, 11)
		rr(Rect2(198, 82, 76, 16 if p == 1 else 58), 3, C(29, 28, 26))
		tx(203, 86, "언니", C(13, 12, 11), 7)
		if p == 1:
			tx(228, 86, "입력 중" + ".".repeat(1 + int(t * 3) % 3), C(13, 12, 11), 7)
		else:
			draw_lines(wrapt("초아야 미안ㅠ 나 회사 일 터져서…", 66), 203, 98, C(4, 5, 6), th)
			badge(277, 78, 1)
	var cap := ""
	match p:
		2: cap = "언니한테서 메시지가 왔다."
		3: cap = "…뭐야. 언니 폰은 여기 있는데."
		4: cap = "그리고 언니는 나를 '초아야'라고 안 불러. 맨날 막내라면서."
		5: cap = String(S.D["pro"]["first_3"])
	if cap != "":
		var ls := wrapt(cap, 290)
		draw_lines(ls, 160 - wrap_w(ls) / 2, 200, Color(PANEL_T, smoothstep(0.1, 0.7, t)), TH["unni"])
		if t > 1.5 and int(clock * 2) % 2 == 0:
			tx(304, 226, "▼", C(20, 22, 24), 7)
