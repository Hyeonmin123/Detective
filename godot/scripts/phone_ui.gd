# 「1」 화면 위의 모든 것: 손에 드는 두 휴대폰(언니 것, 초아 것), 초아의 수첩, 자막, 문 앞 카메라.
# 화면 좌표는 320×240이고, 글씨와 선은 창 해상도 그대로 또렷하게 그린다. 디더링은 방에만 건다.
# 모든 버튼은 그릴 때 hits에 자리를 남기고, 클릭은 그 자리로 찾는다(웹 프로토타입과 같은 방식).
#
# 생김새 (UI 시안 A '손에 든 화면' + 문 앞 대화만 C '인터폰'):
# - 휴대폰과 수첩은 실물처럼. 안쪽은 제 좌표로 그리고 at()으로 줄여 얹는다(PH_K, BOOK_K).
# - 방 위의 글은 상자 없이 영화 자막처럼. 위아래를 어둡게 눌러 읽히게 한다.
# - 문이 닫힌 채 문 앞 사람과 이야기할 때만 화면이 인터폰 카메라로 바뀐다(cam_on).
# - 층(layer): 휴대폰 화면이나 수첩 종이 밖으로 글이 새지 않게 잘라 그리는 캔버스 조각.
class_name PhoneUI
extends Control

signal put_down
signal started(skip: bool)      # 시작 화면에서 시작을 눌렀다
signal loading(slot: String)    # 저장한 자리에서 이어 한다
signal saving
signal skipped                  # 멈춤 화면에서 프롤로그를 건너뛰었다
signal cine_done(id: String)

var S: Story
var FR: Font                  # 본문
var FM: Font                  # 이름, 제목, 작은 글씨
var FB: Font                  # 굵은 제목
var FH: Font                  # 초아의 손글씨

# ---------- 색 (15비트에 딱 맞는 값만 쓴다: 0~31) ----------
static func C(r: int, g: int, b: int, a := 1.0) -> Color:
	return Color(r / 31.0, g / 31.0, b / 31.0, a)

static func H(s: String, a := 1.0) -> Color:
	return Color(Color.html(s), a)

var TH := {
	"unni": {"body": H("0b0c10"), "edge": H("3f424d"), "bg": H("16171e"), "head": H("1b1d26"),
		"text": H("f1f1ee"), "dim": H("8d91a0"), "them": H("2b2d3a"), "them_t": H("eeeeec"),
		"me": H("2a6f63"), "me_t": H("f4f7f5"), "acc": H("3a9080"), "acc_t": H("ffffff"), "line": H("2f323f"),
		"pick": H("ffd621"), "got": H("57501f")},
	"choa": {"body": H("dd9aa2"), "edge": H("f6ccd0"), "bg": H("f0e9dd"), "head": H("faf5ec"),
		"text": H("22252b"), "dim": H("7c766d"), "them": H("ffffff"), "them_t": H("22252b"),
		"me": H("ffd86a"), "me_t": H("332a12"), "acc": H("c25568"), "acc_t": H("ffffff"), "line": H("d9d0c2"),
		"pick": H("b9660c"), "got": H("ffe08a")},
}
const YELLOW := Color(1.0, 0.84, 0.13)
const RED := Color(0.9, 0.24, 0.22)
const PAPER := Color(0.95, 0.915, 0.85)
const PAPER2 := Color(0.86, 0.81, 0.72)
const INK := Color(0.13, 0.12, 0.13)
const INK_DIM := Color(0.47, 0.43, 0.37)
const PANEL := Color(0.04, 0.045, 0.06)
const PANEL_T := Color(0.96, 0.95, 0.91)
const PINK := Color(0.93, 0.62, 0.66)       # 초아

# ---------- 자리 ----------
# 휴대폰: 몸체는 화면 좌표, 화면 안쪽은 제 좌표(너비 190)로 그리고 PH_K만큼 줄여 얹는다
const PHONE := Rect2(29.5, 5.5, 126.5, 229)   # 몸체 (화면 좌표)
const GLASS := Rect2(33.8, 9.5, 117.9, 221)   # 유리 (화면 좌표)
const PH_K := 0.62
const SX := 11.0         # 안쪽 왼쪽
const SW := 190.0        # 안쪽 너비 (본문 한 줄 13자 안팎)
const ST := 10.0         # 안쪽 위
const SB := 366.0        # 안쪽 아래
const LH := 13.0         # 본문 줄 간격
const BAR := 21.0        # 상태 표시줄
const HEAD := 23.0       # 머리줄
# 휴대폰 옆: 초아의 생각과 말투
const SIDE := 174.0
const SIDE_W := 134.0
# 작은 글씨 배율 (본문 11 → 약 7)
const SM := 0.62
const FULL := Rect2(0, 0, 320, 240)

# ---------- 아이콘 (assets/ui/*.svg): [이름, 너비, 높이] ----------
const IC_BACK := ["back", 13, 13]
const IC_CHAT := ["chat", 18, 18]
const IC_SMS := ["sms", 18, 18]
const IC_CALL := ["call", 16, 16]
const IC_PHOTO := ["photo", 18, 18]
const IC_GEAR := ["gear", 18, 18]
const IC_LOCK := ["lock", 12, 12]
const IC_LAPTOP := ["laptop", 15, 15]
const IC_PC := ["pc", 14, 14]
const IC_MOBILE := ["mobile", 14, 14]
const IC_DEL := ["del", 8, 8]
const IC_OK := ["check", 9, 9]
const IC_MEMO := ["memo", 17, 17]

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
var title_page := 0           # 0 제목, 1 안내와 모드, 2 시각 고르기
var slots := {}               # 저장된 것 (save.gd의 list)
var saved_hm := ""            # 마지막으로 저장한 게임 시각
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
var captions := false         # 문밖의 소리도 자막으로 보인다 (잠깐 멈춤에서 켠다)
var hush := 0.0               # 1이면 볼 곳 표시와 할 일을 걷는다: 누가 말없이 문 앞에 서 있을 때 (dread.gd)
var rec_on := false           # 클릭 점검(playtest.gd): 그린 글자와 상자를 순서대로 적는다
var rec: Array = []           # [Rect2, 글자] (상자는 글자가 "")
var toast := {}               # {t, until}
var banner := {}              # {phone, chat, who, text, until}
var thought_until := 0.0
var clock := 0.0
var _regions := {}            # 휠로 굴릴 자리: 이름 → Rect2
var _last_up := "choa"
var marks: Array = []         # 볼 곳 표시 (main.gd가 채운다)
var arrow := 0.0              # 지금 볼 곳이 화면 밖에 있다: -1 왼쪽, 1 오른쪽
var back_glow := false        # 지금 볼 곳이 이 화면에 없다: '돌아가기'를 노랗게
var held := false             # 할 일을 마칠 때까지 시계가 기다리는 중 (main.gd)
var speed := 6.0              # 시계 빠르기 (main.gd의 time_scale)
var mark_at: Array[Rect2] = []  # 이번 프레임에 그린 노란 표시 (점검용)
var busy: Array[Rect2] = []   # 이번 프레임에 글이 놓인 자리. 여기에는 표시를 그리지 않는다
var chap_at := -100.0         # 새 장의 물음을 보여 주기 시작한 때
var chap_n := 0
var _want: Array = []         # 지금 눌러야 하는 밑줄 친 말
var _task_idle := 0.0
var label := {}               # 가리킨 것의 이름 {visible, text, position, key}
var dot := false              # 걷는 중의 가운데 점
var back_hint := false        # 멈춘 화면: 아래 '돌아가기'
var sound := {}               # [소리] 자막 {t, until}
var rep := {"how": "", "facts": [], "quiet": false}   # 112 신고 화면에서 고르는 중인 것
var ded_name := -1            # 추리: 형사에게 말하려고 고른 이름
var ded_at := ""              # 추리: 펼친 물음 (한 번에 하나만 펼친다)
var laptop := false           # 언니 노트북 화면을 보는 중
var lap_in := ""              # 노트북 비밀번호 입력
var lap_sel := ""             # 노트북에서 고른 파일
var lap_send := false         # '자료 보내기'를 누른 상태

func setup(story: Story, fr: Font, fm: Font, fb: Font, fh: Font) -> void:
	S = story
	FR = fr
	FM = fm
	FB = fb
	FH = fh
	_sb.corner_detail = 6
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	S.changed.connect(queue_redraw)
	S.thought.connect(_on_thought)
	S.flashed.connect(_on_flash)
	S.notified.connect(_on_notify)
	S.heard.connect(_on_heard)
	S.cine.connect(_on_cine)
	S.chapter.connect(_on_chapter)
	S.rang.connect(_on_rang)
	S.voiced.connect(_on_voiced)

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
	var kt := String(k.get("t", "")) + (String(k.get("sub", "")) if S.pro != "" else "")
	if kt != _task_t and not blocking():
		_task_t = kt
		_task_show = TASK_LONG if kt != "" else 0.0
		_task_idle = 0.0
	if not blocking():
		if _task_show > 0.0:
			_task_show -= delta
			_task_idle = 0.0
		else:
			# 한참 그대로면 무엇을 하면 되는지 다시 크게 보여 준다
			_task_idle += delta
			if _task_idle > 28.0:
				_task_show = TASK_LONG
	# 할 일이 없을 때: 다음 일까지 시간을 넘길 수 있다고 알려 준다
	var idle: bool = S.pro == "" and String(k.get("id", "")) in ["wait", "dawn"] and hush < 0.5
	if idle and prompt.is_empty() and speed == 6.0:
		prompt = {"keys": ["T"], "t": "다음 일까지 시간 넘기기", "idle": true}
	elif prompt.has("idle") and (not idle or speed > 6.0):
		prompt = {}
	if rise != target:
		rise = move_toward(rise, target, delta / 0.18)
	queue_redraw()

const TASK_LONG := 12.0

# ---------- 그리기 도구 ----------
# 층: 캔버스 조각을 차례로 꺼내 쓴다. 자르는 자리(clip)가 있으면 그 밖으로는 그려지지 않는다.
var _pool: Array[RID] = []
var _used := 0
var G: RID                    # 지금 그리는 층
var O := Vector2.ZERO         # 지금 좌표의 원점과 배율 (at으로 바꾼다)
var K := 1.0
var WS := 4.0                 # 화면 좌표 1이 창에서 몇 픽셀인가
var _cr := FULL               # 지금 층이 잘리는 자리 (화면 좌표)
var _icons := {}
var _sb := StyleBoxFlat.new()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for r in _pool:
			RenderingServer.free_rid(r)

func layer(clip_to := FULL) -> void:
	if _used == _pool.size():
		var r := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(r, get_canvas_item())
		RenderingServer.canvas_item_set_draw_index(r, _pool.size())
		RenderingServer.canvas_item_set_default_texture_filter(r, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
		_pool.append(r)
	G = _pool[_used]
	_used += 1
	_cr = clip_to
	var cut := clip_to != FULL
	RenderingServer.canvas_item_set_custom_rect(G, cut, clip_to)
	RenderingServer.canvas_item_set_clip(G, cut)
	_xf()

func at(o := Vector2.ZERO, k := 1.0) -> void:
	O = o
	K = k
	_xf()

func _xf() -> void:
	RenderingServer.canvas_item_add_set_transform(G, Transform2D(0.0, Vector2(K, K), 0.0, O))

# 지금 좌표 → 화면 좌표
func sr(r: Rect2) -> Rect2:
	return Rect2(O + r.position * K, r.size * K)

func _rec(r: Rect2, s := "") -> void:
	var q := sr(r)
	if s == "":
		q = q.intersection(_cr)
		if q.size.x <= 0.0:
			return
	elif not _cr.has_point(q.get_center()):
		return
	rec.append([q, s])

func dr(r: Rect2, c: Color) -> void:
	RenderingServer.canvas_item_add_rect(G, r, c)

func fill(r: Rect2, c: Color) -> void:
	if rec_on and c.a > 0.5:
		_rec(r)
	dr(r, c)

# 두 색 사이로 번지는 네모 (세로 또는 가로)
func grad(r: Rect2, c0: Color, c1: Color, across := false) -> void:
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	RenderingServer.canvas_item_add_polygon(G, p, PackedColorArray([c0, c1, c1, c0] if across else [c0, c0, c1, c1]))

# 매끈하게 둥근 네모 (bw: 테두리 두께)
func rr(r: Rect2, rad: float, c: Color, bw := 0, bc := Color.WHITE) -> void:
	if rec_on and c.a > 0.5:
		_rec(r)
	_sb.bg_color = c
	_sb.draw_center = c.a > 0.0
	_sb.set_corner_radius_all(int(rad))
	_sb.set_border_width_all(bw)
	_sb.border_color = bc
	_sb.anti_aliasing_size = maxf(0.05, 1.0 / (K * WS))
	_sb.draw(G, r)

func frame(r: Rect2, c: Color, rad := 5.0) -> void:
	rr(r, rad, Color(0, 0, 0, 0), 1, c)

# 글씨: k = 7(시각·표시), 9(본문), 11(이름·제목), 12(굵은 제목), 24(큰 시계), 13(손글씨)
func _font(k: int) -> Font:
	match k:
		7, 11: return FM
		12: return FB
		13: return FH
	return FR

const SIZES := {7: 8.0, 9: 11.0, 11: 12.0, 12: 13.0, 13: 17.0, 24: 26.0}
# 줄 위쪽에서 글자 밑선까지. 한글이 줄 칸 한가운데 오게 맞춘 값
const BASE := {7: 7.0, 9: 9.0, 11: 10.5, 12: 11.0, 13: 13.0, 24: 21.0}
const REF := 64               # 너비를 잴 때 쓰는 글자 크기 (창 크기와 상관없이 같은 자리에서 줄이 바뀌게)

# 창 픽셀에 딱 맞는 크기로 글자를 떠서 1:1로 얹는다 (늘리거나 줄이지 않아 또렷하다)
func tx(x: float, y: float, s: String, c: Color, k := 9, edge := 0.0) -> void:
	if rec_on:
		_rec(Rect2(x, y, tw(s, k), {7: 8, 9: 10, 11: 12, 12: 12, 13: 15, 24: 24}[k]), s)
	var want: float = SIZES[k] * K
	var n := maxf(1.0, roundf(want * WS))
	var t := want / n
	var p := O + Vector2(x, y + BASE[k]) * K
	p.y = roundf(p.y * WS) / WS
	RenderingServer.canvas_item_add_set_transform(G, Transform2D(0.0, Vector2(t, t), 0.0, p))
	if edge > 0.0:
		_font(k).draw_string_outline(G, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(n), int(roundf(edge * WS)), Color(0, 0, 0, 0.55 * c.a))
	_font(k).draw_string(G, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(n), c)
	_xf()

func tw(s: String, k := 9) -> float:
	return _font(k).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, REF).x * SIZES[k] / REF

func txc(x: float, y: float, s: String, c: Color, k := 9) -> void:
	tx(x - tw(s, k) / 2, y, s, c, k)

# 방 위에 바로 올리는 글씨: 옅은 검은 테를 두른다
func tx_out(x: float, y: float, s: String, c: Color, k := 11) -> void:
	tx(x, y, s, c, k, 1.4)

func clip(s: String, w: float, k := 9) -> String:
	if tw(s, k) <= w:
		return s
	while s.length() > 0 and tw(s + "…", k) > w:
		s = s.substr(0, s.length() - 1)
	return s + "…"

func icon(ic: Array, x: float, y: float, c: Color, w := 0.0) -> void:
	if not _icons.has(ic[0]):
		_icons[ic[0]] = load("res://assets/ui/%s.svg" % ic[0])
	(_icons[ic[0]] as Texture2D).draw_rect(G, Rect2(x, y, w if w > 0.0 else float(ic[1]), w if w > 0.0 else float(ic[2])), false, c)

func badge(x: float, y: float, n: int) -> void:
	var s := str(n)
	var w := maxf(11.0, tw(s, 7) + 6)
	rr(Rect2(x - w, y, w, 11), 5, RED)
	tx(x - w / 2 - tw(s, 7) / 2, y + 1.5, s, Color.WHITE, 7)

func hit(r: Rect2, cb: Callable, region := Rect2()) -> void:
	var q := sr(r).intersection(_cr)
	if region.size.x > 0.0:
		q = q.intersection(sr(region))
	if q.size.x > 0 and q.size.y > 0:
		hits.append([q, cb])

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
	return FR.get_char_size(ch.unicode_at(0), REF).x * SIZES[9] / REF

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
func draw_lines(lines: Array, x: float, y: float, c: Color, th: Dictionary, region := Rect2(), edge := 0.0) -> void:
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
				if not have and id in _want:
					_glow(Rect2(xx - 2, yy - 2, w + 4, 15), 4)
				if have:
					rr(Rect2(xx - 1, yy - 1, w + 2, 13), 2, Color(th["got"], 1.0))
				# 한 글자처럼 좁은 말은 밑줄과 누르는 자리를 넓힌다
				var ex := maxf(0.0, (7.0 - w) / 2)
				for k in int(w + ex * 2):
					if have or k % 2 == 0:
						dr(Rect2(xx - ex + k, yy + 11.4, 1, 1), th["pick"])
				hit(Rect2(xx - 2 - ex, yy - 2, w + 4 + ex * 2, LH + 1), S.collect.bind(id), region)
			tx(xx, yy, s, c, 9, edge)
			xx += w

# ---------- 전체 ----------
func _draw() -> void:
	hits.clear()
	rec.clear()
	mark_at.clear()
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
	if cards.size():
		_draw_card()
		return
	if not cine.is_empty():
		_draw_cine()
		return
	if rise > 0.0:
		fill(FULL, Color(0.01, 0.012, 0.02, 0.58 * rise))
		var ph := up if up != "" else _last_up
		var e := 1.0 - pow(1.0 - rise, 3.0)
		_draw_phone(ph, (1.0 - e) * 240.0)
		if up != "":
			_draw_side()
	elif not book:
		_draw_hud()
	at()
	if book:
		_draw_book()
	if talking():
		_draw_talk()
	if laptop:
		_draw_laptop()
	at()
	if not S.ending.is_empty():
		_draw_ending()
		return
	_draw_toast()

# 문이 닫힌 채 문 앞 사람과 이야기하는 중: 화면이 인터폰 카메라로 바뀐다
func cam_on() -> bool:
	return talking() and S.world.get("door", "closed") == "closed" and not S.talk.get("cur", {}).is_empty()

# 뒤의 방을 흐리게 할 정도 (main.gd가 후처리에 넘긴다)
var no_blur := false          # 점검용: 그래픽 장치 없이 돌릴 때 느려서 끈다

func blur() -> float:
	return 0.0 if no_blur else maxf(rise, 1.0 if book else 0.0)

func _banner_on() -> bool:
	return not banner.is_empty() and clock < banner["until"]


# ---------- 방에 있을 때의 화면 ----------
func _draw_hud() -> void:
	var talk := talking()
	grad(Rect2(0, 0, 320, 66), Color(0, 0, 0, 0.78), Color(0, 0, 0, 0))
	if _task_show > 0.0 and not talk:
		grad(Rect2(0, 0, 320, 110), Color(0, 0, 0, 0.7), Color(0, 0, 0, 0))   # 할 일을 크게 보여 줄 때
	grad(Rect2(0, 168, 320, 72), Color(0, 0, 0, 0), Color(0, 0, 0, 0.8))
	if not cam_on():
		at(Vector2(11, 7), 0.8)
		tx(0, 0, Story.hm(S.talk_now()), Color.WHITE, 12, 1.0)   # 문 앞에서 시간을 끌면 시계도 간다
		at()
		if not talk and S.pro == "":
			_clock_state(11 + tw("00:00", 12) * 0.8 + 6, 9.4)
	busy.clear()
	var cap := _captions(talk)       # 자막 자리를 먼저 잡고, 표시는 그 자리를 비켜 그린다
	busy.append(Rect2(256, 207, 58, 30))   # 오른쪽 아래 휴대폰과 수첩 그림
	if back_hint:
		busy.append(Rect2(132, 224, 56, 13))
	if not prompt.is_empty():
		busy.append(Rect2(90, 211, 140, 14))
	if _banner_on():
		busy.append(Rect2(190, 4, 126, 30))
	if hush < 0.5:
		_draw_task()
	if not toast.is_empty() and clock < toast["until"]:
		busy.append(Rect2(30, maxf(38.0, _task_h + 5), 260, 14))
	if chap_n > 0 and clock > chap_at and clock < chap_at + 6.0:
		busy.append(Rect2(30, 88, 260, 40))
	if not talk:
		_draw_marks()
		_draw_prompt()
		_draw_chapter()
	if lock_code != null:
		# 도어락: 누른 번호
		for i in 4:
			var lr := Rect2(200 + i * 14, 8, 11, 14)
			rr(lr, 3, Color(PANEL, 0.85))
			var ch: String = lock_code[i] if i < lock_code.length() else "·"
			at(lr.position + Vector2(5.5, 2), 0.8)
			txc(0, 0, ch, C(18, 25, 31) if ch != "·" else C(12, 13, 15), 11)
			at()
	# 오른쪽 아래: 휴대폰들과 수첩
	if not talk:
		for it in hud_items():
			_hud_item(it[1], it[2])
	if _banner_on():
		_notice(309.0, 24.0 if cam_on() else 7.0)
	if not S.voice.is_empty():
		_call_pill(309.0, 38.0)
	for c in cap:
		if c.has("bg"):
			var y: float = c["y"]
			grad(Rect2(0, y - 26, 320, 34), Color(0, 0, 0, 0), Color(0, 0, 0, 0.45))
			dr(Rect2(0, y + 8, 320, 240 - y - 8), Color(0, 0, 0, 0.45))
		_subtitle(c["lines"], c["y"], c["k"], c["c"])
	if back_hint and not talk:
		if back_glow:
			_glow(Rect2(134, 225, 52, 11), 4)
		at(Vector2(160, 228), SM)
		txc(0, 0, "▼ 돌아가기", YELLOW if back_glow else Color(1, 1, 1, 0.7), 7)
		at()

# 자막은 아래 가운데 한 자리에 글자만. 소리가 위, 초아의 생각이 아래. 문 앞 대화 중에는 대화가 생각을 대신한다
func _captions(talk: bool) -> Array:
	var out: Array = []
	var y := 206.0 if prompt.is_empty() else 200.0
	if talk:
		y = 135.0
	elif clock < thought_until and S.thoughts.size():
		var lines := wrapt(String(S.thoughts[-1]["t"]), 300)
		y -= lines.size() * 10.4
		out.append({"lines": lines, "y": y, "k": 0.8, "c": PANEL_T, "bg": true})
		y -= 3
	if _sound_on():
		var lines := wrapt(String(sound["t"]), 330)
		out.append({"lines": lines, "y": y - lines.size() * 9.4, "k": 0.72, "c": C(25, 26, 27)})
	for c in out:
		var w: float = wrap_w(c["lines"]) * float(c["k"])
		busy.append(Rect2(160 - w / 2, c["y"], w, c["lines"].size() * LH * float(c["k"])))
	return out

# 시계 옆: 할 일을 기다려 주는 중이면 멈춤, T로 빨리 돌리는 중이면 빨리 감기
func _clock_state(x: float, y: float) -> void:
	if held or not S.voice.is_empty():
		for i in 2:
			dr(Rect2(x + i * 3.2, y, 1.8, 6.4), C(27, 27, 28, 0.9))
	elif speed > 6.0:
		at(Vector2(x, y - 1.0), SM)
		tx(0, 0, "▶▶" + ("▶" if speed > 60.0 else ""), YELLOW, 7, 1.0)
		at()

# 새 장이 열릴 때: 이 장에서 풀 물음을 잠깐 띄운다. 이야기는 멈추지 않는다
func _draw_chapter() -> void:
	var s := clock - chap_at
	if chap_n == 0 or s > 6.0:
		return
	var a := smoothstep(0.0, 0.8, s) * (1.0 - smoothstep(4.8, 6.0, s))
	var q := Guide.chapter(S, chap_n)
	grad(Rect2(0, 70, 320, 24), Color(0, 0, 0, 0), Color(0, 0, 0, 0.62 * a))
	dr(Rect2(0, 94, 320, 34), Color(0, 0, 0, 0.62 * a))
	grad(Rect2(0, 128, 320, 24), Color(0, 0, 0, 0.62 * a), Color(0, 0, 0, 0))
	at(Vector2(160, 92), 0.72)
	txc(0, 0, "%s 질문" % ["첫 번째", "두 번째", "세 번째", "네 번째"][chap_n - 1], Color(YELLOW, a), 7)
	at(Vector2(160, 105), 1.05)
	txc(0, 0, q, Color(1, 1, 1, a), 12)
	at()

# 노란 테두리: 지금 볼 곳
func _glow(r: Rect2, rad := 8.0) -> void:
	var a := 0.5 + 0.5 * sin(clock * 4.2)
	rr(r.grow(1.0), rad, Color(YELLOW, 0.07 + 0.09 * a), 2, Color(YELLOW, 0.55 + 0.45 * a))

# 지금 할 일을 하는 자리 가운데 이 휴대폰의 것들
func goals(ph: String) -> Array:
	return [] if S.pro != "" else S.guide.get("at", []).filter(func(w): return w.get("ph", "") == ph)

func _goal(ph: String, app: String, id := "") -> bool:
	return goals(ph).any(func(w): return w.get("app", "") == app and (id == "" or id in String(w.get("id", "")).split("|")))

# 목록의 줄. 화면 밖에 있으면 어느 쪽에 있는지 알려 준다
func _row_goal(r: Rect2, region: Rect2) -> void:
	if r.position.y > region.end.y - 8:
		_more = 1
	elif r.end.y < region.position.y + 8:
		_more = -1
	else:
		_glow(r.grow(-2.0), 8)

var _more := 0                # 노란 줄이 아래(1)나 위(-1)에 더 있다

func _draw_more(region: Rect2) -> void:
	if _more == 0:
		return
	var s := "▼ 아래에 있습니다 (휠)" if _more > 0 else "▲ 위에 있습니다 (휠)"
	var w := tw(s, 7) + 16
	var y := region.end.y - 20 if _more > 0 else region.position.y + 5
	rr(Rect2(SX + SW / 2 - w / 2, y, w, 15), 7, YELLOW)
	txc(SX + SW / 2, y + 3.5, s, H("1b1706"), 7)
	_more = 0

func _subtitle(lines: Array, y: float, k: float, c: Color) -> void:
	for i in lines.size():
		at(Vector2(160 - lines[i][1] * k / 2, y + i * LH * k), k)
		draw_lines([lines[i]], 0, 0, c, TH["unni"], Rect2(), 1.0)
	at()

# 화면 오른쪽 아래의 물건: [이름, id, 누르는 자리]
func hud_items() -> Array:
	var ids: Array = []
	if have_unni:
		ids.append(["언니 폰", "unni"])
	ids.append(["초아 폰", "choa"])
	if S.pro == "":
		ids.append(["수첩", "book"])
	for i in ids.size():
		ids[i].append(Rect2(311 - (ids.size() - i) * 19.0, 210, 19, 28))
	return ids

func _hud_item(it: String, r: Rect2) -> void:
	var cx := r.get_center().x
	var key := "N"
	if it == "book":
		rr(Rect2(cx - 5, 214, 10, 13), 1, H("d8c594"))
		for k in 3:
			dr(Rect2(cx - 3, 217 + k * 2.6, 6 - (2 if k == 2 else 0), 0.7), H("8a7a4e"))
		hit(r, _open_book)
		if S.pro == "" and S.guide.get("at", []).any(func(w): return w.has("book")):
			_glow(Rect2(cx - 7, 212, 14, 17), 4)
	else:
		if goals(it).size():
			_glow(Rect2(cx - 6.5, 211, 13, 18.5), 4)
		var n := S.unread_all(it)
		var shake := 0.0
		if banner.get("phone", "") == it and clock < banner.get("until", 0.0) - 3.0:
			shake = 0.7 if int(clock * 20) % 2 == 0 else -0.7
		_mini_phone(it, Rect2(cx - 3.8 + shake, 213, 7.6, 14.5), n > 0)
		if n > 0:
			at(Vector2(cx + 8, 209.5), SM)
			badge(0, 0, n)
			at()
		hit(r, open.bind(it, ""))
		key = "Tab" if it == "unni" or not have_unni else "Q"
	at(Vector2(cx, 229.5), SM)
	txc(0, 0, key, Color(1, 1, 1, 0.78), 7)
	at()

func _mini_phone(ph: String, r: Rect2, lit: bool) -> void:
	at(r.position, 0.25)
	rr(Rect2(Vector2.ZERO, r.size * 4), 6, TH[ph]["body"], 2, TH[ph]["edge"])
	rr(Rect2(Vector2(4, 5), r.size * 4 - Vector2(8, 10)), 3, (H("fbe7e4") if ph == "choa" else H("3a9080")) if lit else H("20222b"))
	at()

# 알림: 오른쪽 위의 둥근 조각 (오른쪽 끝 자리를 준다)
func _notice(right: float, y: float) -> void:
	var ph: String = banner["phone"]
	var can: bool = ph == "choa" or have_unni
	var who := String(banner["who"])
	var mine := "초아 폰" if ph == "choa" else "언니 폰"
	var body := clip(String(banner["text"]), 170)
	var kn := ("Tab" if ph == "unni" or not have_unni else "Q") if can else ""
	var kw := tw(kn, 7) * SM + 9 if kn != "" else 0.0
	var w := maxf(tw(body), tw(mine + "  " + who, 7)) * SM + 14 + kw
	var r := Rect2(right - w, y, w, 23)
	dr(r, Color(PANEL, 0.92))
	at(Vector2(r.position.x + 7, y + 4), SM)
	tx(0, 0, mine, PINK if ph == "choa" else H("5cc4b0"), 7)
	tx(tw(mine + "  ", 7), 0, who, C(19, 20, 23), 7)
	tx(0, 12, body, Color.WHITE)
	at()
	if kn != "":
		_keycap(r.end.x - kw + 1, y + 7.5, kn)
	if can:
		hit(r, open.bind(ph, String(banner["chat"])))

# 볼 곳 표시: main.gd가 자리를 계산해 준다 [{at, k, fresh, on, far}]
# [확정] 노란 '1'은 지금 할 일을 하는 자리에만 뜬다. 자막이나 알림이 놓인 자리에는 그리지 않는다
func _clear(r: Rect2) -> bool:
	for b in busy:
		if b.grow(1.5).intersects(r):
			return false
	return true

func _draw_marks() -> void:
	for m in marks:
		var p: Vector2 = m["at"]
		if hush > 0.95 and not m["on"]:
			continue
		if m["fresh"]:
			var s := (9.6 if m["on"] else 7.6) * float(m["k"]) * (1.0 if m["on"] else 1.0 - hush)
			# 글이나 그림이 놓인 자리면 그 위로(화면 위쪽이면 아래로) 비켜 그린다. 볼 곳이 어디인지는 늘 보여야 한다
			for i in 4:
				for b in busy:
					if b.grow(1.5).intersects(Rect2(p - Vector2(s, s) / 2, Vector2(s, s))):
						p.y = b.end.y + s / 2 + 3.0 if b.end.y < 90.0 else b.position.y - s / 2 - 3.0
			if not _clear(Rect2(p - Vector2(s, s) / 2, Vector2(s, s))):
				continue
			mark_at.append(Rect2(p - Vector2(s, s) / 2, Vector2(s, s)))
			var a := 0.55 if m.get("far", false) else 1.0
			if m.get("goal", false):
				var u := fmod(clock * 0.8, 1.0)      # 번져 나가는 고리
				var g := s * (1.0 + u * 0.9)
				at(p - Vector2(g, g) / 2, g / 40.0)
				rr(Rect2(0, 0, 40, 40), 10, Color(0, 0, 0, 0), 2, Color(YELLOW, (1.0 - u) * 0.8 * a))
			at(p - Vector2(s, s) / 2, s / 40.0)
			rr(Rect2(-2, -1, 44, 46), 9, Color(0, 0, 0, 0.35 * a))
			rr(Rect2(0, 0, 40, 40), 8, Color(YELLOW, a))
			at(p, s / 14.0)
			txc(0, -6.4, "1", H("1b1706"), 12)
		else:
			if not _clear(Rect2(p - Vector2(2, 2), Vector2(4, 4))):
				continue
			at(p, 0.25)
			rr(Rect2(-7, -7, 14, 14), 7, Color(0, 0, 0, 0.45))
			rr(Rect2(-4, -4, 8, 8), 4, Color(1, 1, 1, 0.92))
		at()
	if arrow != 0.0 and hush < 0.5:
		# 지금 볼 곳이 화면 밖에 있다: 고개를 돌릴 쪽
		var ax := 160 + arrow * (147.0 + 2.0 * sin(clock * 4.0))
		at(Vector2(ax, 112), 0.25)
		rr(Rect2(-22, -26, 44, 52), 10, YELLOW)
		at(Vector2(ax, 112), 0.8)
		txc(0, -6, "◀" if arrow < 0.0 else "▶", H("1b1706"), 9)
		at()
	if dot:
		at(Vector2(160, 120), 0.25)
		rr(Rect2(-6, -6, 12, 12), 6, Color(0, 0, 0, 0.35))
		rr(Rect2(-3, -3, 6, 6), 3, Color(1, 1, 1, 0.92))
		at()
	# 가리킨 것의 이름. 자막과 겹치면 자막 위로 올린다
	if not label.is_empty() and label["visible"]:
		var p: Vector2 = label["position"]
		var kw := 0.0
		if label["key"]:
			kw = 10.0
		var lw := tw(label["text"]) * 0.68 + 8 + kw
		for i in 3:
			for b in busy:
				if b.grow(1.0).intersects(Rect2(p.x - 4, p.y - 2.6, lw, 12.6)):
					p.y = b.position.y - 12.0
		rr(Rect2(p.x - 4, p.y - 2.6, lw, 12.6), 3, Color(PANEL, 0.78))
		if kw > 0.0:
			_keycap(p.x - 1.5, p.y - 0.2, "E")
		at(p + Vector2(kw, 0), 0.68)
		tx(0, 0, label["text"], Color.WHITE)
		at()

func _task_title(k: Dictionary) -> String:
	return String(k["t"]) + _task_n(k)

func _task_n(k: Dictionary) -> String:
	return "  %d/%d" % [k["n"], k["all"]] if int(k.get("all", 0)) > 1 else ""

# 지금 할 일: 바뀌면 크게(어떻게 하는지까지), 그다음에는 시계 아래 한 줄. 한참 그대로면 다시 크게
func _draw_task() -> void:
	_task_h = 0.0
	var k := S.task()
	if k.is_empty() or talking():
		return
	if _task_show > 0.0:
		var lines := wrapt(String(k["t"]), 212)
		var sub := wrapt(String(k.get("sub", "")), 212) if k.get("sub", "") != "" else []
		var h := (lines.size() + sub.size()) * LH + 14.0
		if S.guide_last != "" and S.pro == "" and _task_show > TASK_LONG - 4.0:
			at(Vector2(11, 24 + h * 0.68), SM)
			icon(IC_OK, 0, 1.2, H("6fc48c"), 8.0)
			tx(11, 0, S.guide_last, C(19, 23, 20), 7, 1.0)
			at()
		at(Vector2(11, 24), 0.68)
		tx(0, 0, "할 일" + _task_n(k), YELLOW, 7, 0.8)
		draw_lines(lines, 0, 12, Color.WHITE, TH["unni"], Rect2(), 0.8)
		draw_lines(sub, 0, 12 + lines.size() * LH, C(25, 26, 27), TH["unni"], Rect2(), 0.8)
		at()
		_task_h = 24 + h * 0.68
		busy.append(Rect2(8, 22, maxf(wrap_w(lines), wrap_w(sub)) * 0.68 + 8, h * 0.68 + 8))
	else:
		at(Vector2(11, 23), SM)
		tx(0, -0.5, _task_title(k), C(29, 29, 29), 9, 1.2)
		at()
		busy.append(Rect2(8, 21, tw(_task_title(k)) * SM + 6, 11))

# 조작 안내: 키 모양 상자와 할 일
func _draw_prompt() -> void:
	if prompt.is_empty():
		return
	var side := up != ""
	var w := tw(prompt["t"]) * 0.68 + 3
	for key in prompt["keys"]:
		w += _keyw(key) + 2.5
	var x := SIDE if side else 160 - w / 2
	var y := 207.0 if side else 211.0
	for key in prompt["keys"]:
		x += _keycap(x, y, key) + 2.5
	at(Vector2(x + 1, y + 0.4), 0.68)
	tx(0, 0, prompt["t"], Color.WHITE, 9, 0.0 if side else 1.2)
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

func _draw_toast() -> void:
	if toast.is_empty() or clock > toast["until"] or (up != "" and not book and not laptop):
		return   # 휴대폰을 들고 있을 때는 옆 칸(_draw_side)이 보여 준다
	var s := clip(String(toast["t"]), 410)
	var y := maxf(38.0, _task_h + 5)
	if book:
		y = 226.0
	elif laptop:
		y = 1.5   # 노트북 위쪽 (아래는 생각 자막 자리)
	elif talking():
		y = 110.0   # 소리 자막 위
	at(Vector2(160 - tw(s) * 0.36, y + 2.4), 0.72)
	tx_out(0, 0, s, YELLOW, 9)
	at()

# 휴대폰을 들고 있을 때 오른쪽: 지금 떠오른 생각 하나, 다른 휴대폰 알림, 버튼
func _draw_side() -> void:
	var other := "choa" if up == "unni" else "unni"
	var y := 12.0
	if _banner_on() and banner["phone"] == other and (other == "choa" or have_unni):
		_notice(309.0, 7.0)
		y = 36.0
	if not S.voice.is_empty() and up == "unni":
		_call_pill(309.0, y)
		y += 17.0
	y = _side_task(y)
	if not toast.is_empty() and clock < toast["until"]:
		var tl := wrapt(String(toast["t"]), SIDE_W / 0.72)
		at(Vector2(SIDE, y), 0.72)
		draw_lines(tl, 0, 0, YELLOW, TH["unni"])
		at()
		y += tl.size() * LH * 0.72 + 7
	if _sound_on():
		var sl := wrapt(String(sound["t"]), SIDE_W / 0.72)
		at(Vector2(SIDE, y), 0.72)
		draw_lines(sl, 0, 0, C(25, 26, 27), TH["unni"])
		at()
		y += sl.size() * LH * 0.72 + 7
	if S.thoughts.size():
		var t: Dictionary = S.thoughts[-1]
		at(Vector2(SIDE, y), SM)
		tx(0, 0, "초아", PINK, 7)
		tx(tw("초아", 7) + 6, 0, String(t["w"]), C(15, 16, 18), 7)
		var lines := wrapt(t["t"], SIDE_W / 0.76)
		at(Vector2(SIDE, y + 8), 0.76)
		draw_lines(lines, 0, 0, PANEL_T, TH["unni"])
		at()
		y += 8 + lines.size() * LH * 0.76 + 7
	# 언니 폰의 대화방: 이 사람에게 쓰는 언니 말투 (수첩을 펴지 않아도 되게)
	var v: Dictionary = nav[up]
	if up == "unni" and v["view"] == "chat" and S.D["pairs"].has(v["chat"]) and v["chat"] != "cho":
		var bottom := 204.0 if not prompt.is_empty() else 218.0
		if y + 74 <= bottom:
			_tone_table(String(v["chat"]), y)
	_draw_prompt()
	# 아래: 키와 이름 (누를 수도 있다)
	var btns: Array = []
	if String(prompt.get("t", "")).contains("내리기"):
		hit(Rect2(SIDE - 2, 203, 120, 18), down)   # 위의 조작 안내가 이미 말해 준다
	else:
		btns.append(["우클릭", "내리기", down])
	if S.pro == "":
		btns.append(["N", "수첩", _open_book])
	if have_unni:
		btns.append(["Q" if up == "unni" else "Tab", "초아 폰" if up == "unni" else "언니 폰", open.bind(other, "")])
	var bx := SIDE
	for b in btns:
		if b[1] in ["초아 폰", "언니 폰"] and goals(other).size() and goals(up).is_empty():
			_glow(Rect2(bx - 3, 220, _keyw(b[0]) + tw(b[1]) * SM + 8, 13), 4)
		elif b[1] == "수첩" and S.guide.get("at", []).any(func(w): return w.has("book")) and S.pro == "":
			_glow(Rect2(bx - 3, 220, _keyw(b[0]) + tw(b[1]) * SM + 8, 13), 4)
		var kw := _keycap(bx, 222, b[0], 0.9)
		at(Vector2(bx + kw + 3, 223.4), SM)
		tx(0, -0.6, b[1], C(24, 25, 26))
		var lw := tw(b[1]) * SM
		at()
		hit(Rect2(bx - 2, 218, kw + lw + 7, 17), b[2])
		bx += kw + lw + 10

const CMP_HELP := ["먼저 하고 싶은 말의 뜻을 고르세요.", "보낼 말을 고르세요.", "적어 둔 말투를 골라 언니처럼 고치고 '보내기'를 누르세요."]

# 휴대폰을 든 동안에도 지금 할 일은 늘 보인다. 답장을 쓰는 중이면 지금 고를 것을 알려 준다
func _side_task(y: float) -> float:
	var k := S.task()
	if k.is_empty():
		return y + 2
	var sub := String(k.get("sub", ""))
	var cm: Dictionary = nav[up]["cmp"]
	if not cm.is_empty():
		sub = CMP_HELP[int(cm["step"])]
	var a := wrapt(String(k["t"]), (SIDE_W - 8) / 0.74)
	var b := wrapt(sub, (SIDE_W - 8) / 0.68) if sub != "" else []
	var h := 11.0 + a.size() * LH * 0.74 + b.size() * LH * 0.68 + 4.0
	dr(Rect2(SIDE - 5, y, 1.4, h), YELLOW)
	at(Vector2(SIDE, y), SM)
	tx(0, 0.5, "할 일" + _task_n(k), YELLOW, 7)
	at(Vector2(SIDE, y + 8), 0.74)
	draw_lines(a, 0, 0, Color.WHITE, TH["unni"])
	at(Vector2(SIDE, y + 8 + a.size() * LH * 0.74), 0.68)
	draw_lines(b, 0, 0, C(23, 24, 26), TH["unni"])
	at()
	return y + h + 7

func _tone_table(pair: String, y: float) -> void:
	dr(Rect2(SIDE, y, 118, 0.5), Color(1, 1, 1, 0.16))
	at(Vector2(SIDE, y + 6), SM)
	tx(0, 0, "언니가 %s한테 쓰는 말투" % S.D["pairs"][pair], C(18, 19, 21), 7)
	var yy := 14.0
	for cat in S.D["cats"]:
		var t := tone(pair, cat)
		if t[0].is_empty() and int(t[1]) == 0:
			continue
		tx(0, yy, cat, C(18, 19, 21))
		tx(58, yy, "  ".join(t[0]) if t[0].size() else "?", YELLOW if t[0].size() else C(14, 15, 17))
		yy += 16
	at()

# 모은 말투: [모은 것들, 아직 못 모은 수]
func tone(pair: String, cat: String) -> Array:
	var have: Array = []
	var miss := 0
	for id in S.D["exprs"]:
		var x: Dictionary = S.D["exprs"][id]
		if x["pair"] == pair and x["cat"] == cat:
			if S.got.has(id):
				have.append(x["text"])
			else:
				miss += 1
	return [have, miss]

# ---------- 휴대폰 ----------
func _draw_phone(ph: String, oy: float) -> void:
	var th: Dictionary = TH[ph]
	var sy := ST
	var v: Dictionary = nav[ph]
	var view: String = v["view"]
	if ph == "choa" and not S.voice.is_empty():
		view = "voice"           # 전화가 오면 전화 화면이 다른 것을 덮는다
	_want = goals(ph).filter(func(w): return w.has("expr")).map(func(w): return w["expr"])
	# 몸체 (선을 가늘게 그리려고 1/4 좌표를 쓴다)
	var b := Rect2(PHONE.position * 4, PHONE.size * 4)
	at(Vector2(0, oy), 0.25)
	rr(b.grow(10), 60, Color(0, 0, 0, 0.3))
	rr(Rect2(b.end.x - 3, b.position.y + 190, 7, 78), 3, th["edge"])
	rr(b.grow(2), 54, th["edge"])
	rr(b, 52, th["body"])
	# 화면 안쪽
	layer(Rect2(GLASS.position + Vector2(0, oy), GLASS.size))
	at(Vector2(GLASS.position.x - SX * PH_K, GLASS.position.y - ST * PH_K + oy), PH_K)
	fill(Rect2(SX, sy, SW + 1, SB - sy), th["bg"])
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
		"voice": _v_voice(sy)
	# 상태 표시줄: 시각과 배터리만
	_want = []
	var dark := view in ["lock", "home", "voice"]
	if not dark:
		fill(Rect2(SX, sy, SW + 1, BAR), th["head"])
	var sc: Color = C(28, 29, 30) if dark else th["text"]
	tx(SX + 16, sy + 6.5, S.now(), sc, 7)
	var bx := SX + SW - 32
	frame(Rect2(bx, sy + 7, 15, 8), sc, 2)
	fill(Rect2(bx + 15.6, sy + 9.5, 1.4, 3), sc)
	fill(Rect2(bx + 2, sy + 9, 3.6 if ph == "unni" else 9, 4), YELLOW if ph == "unni" else sc)
	# 같은 휴대폰에 온 알림은 화면 위에 잠깐
	var here: bool = (view == "chat" and v["chat"] == banner.get("chat", "")) or (view == "smsth" and "sms:" + String(v.get("sms", "")) == banner.get("chat", "")) or (view == "calls" and banner.get("chat", "") == "calls")
	if _banner_on() and banner["phone"] == ph and not here and not view in ["lock", "voice"]:
		var r := Rect2(SX + 6, sy + BAR + 2, SW - 12, 32)
		rr(r, 9, H("08090d", 0.97))
		tx(r.position.x + 10, r.position.y + 5, banner["who"], C(18, 20, 23), 7)
		tx(r.position.x + 10, r.position.y + 16, clip(banner["text"], SW - 34), C(30, 30, 30))
		var bc: String = banner["chat"]
		hit(r, _goto_chat.bind(ph, bc))
	if confirm != "":
		_confirm_box(ph, sy)
	if not pad.is_empty() and ph == "unni":
		_draw_pad(ph, sy)
	# 화면을 두르는 테와 앞 카메라
	layer()
	at(Vector2(0, oy), 0.25)
	rr(b, 52, Color(0, 0, 0, 0), 18, th["body"])
	rr(b.grow(2), 54, Color(0, 0, 0, 0), 2, th["edge"])
	rr(Rect2(b.get_center().x - 46, GLASS.position.y * 4 + 14, 92, 24), 12, Color(0.01, 0.01, 0.015))
	at()

func _content_top(sy: float) -> float:
	return sy + BAR + HEAD + 1

func _header(ph: String, sy: float, title: String, back: String, right := "") -> void:
	var th: Dictionary = TH[ph]
	var y := sy + BAR
	fill(Rect2(SX, y, SW + 1, HEAD), th["head"])
	dr(Rect2(SX, y + HEAD, SW + 1, 0.8), th["line"])
	if back != "" and _astray(ph):
		_glow(Rect2(SX + 4, y + 3, 17, HEAD - 6), 6)
	icon(IC_BACK, SX + 7, y + 4.5, th["text"])
	hit(Rect2(SX, y, 28, HEAD), _go.bind(ph, back))
	var rw := (tw(right, 7) + 14) if right != "" else 0.0
	tx(SX + 25, y + 4.5, clip(title, SW - 38 - rw, 12), th["text"], 12)
	if right != "":
		var lv: int = S.mood(nav[ph]["chat"])[1]
		var col: Color = [H("256a5c"), H("8a6a14"), H("a4471b"), RED][lv]
		var w := tw(right, 7) + 12
		rr(Rect2(SX + SW - w - 9, y + 5, w, 13), 6, col)
		tx(SX + SW - w - 3, y + 7, right, Color.WHITE, 7)

# 지금 볼 곳이 이 화면이나 이 화면의 아래에 없다: '뒤로'를 눌러야 한다
func _astray(ph: String) -> bool:
	var gs := goals(ph)
	if gs.is_empty() or not nav[ph]["cmp"].is_empty():
		return false
	var v: Dictionary = nav[ph]
	for w in gs:
		var app := String(w.get("app", ""))
		var id := String(w.get("id", ""))
		if app == "":
			return false
		match String(v["view"]):
			"home", "lock": return false
			"chats": if app == "chats": return false
			"chat": if app == "chats" and v["chat"] == id: return false
			"csms": if app == "chats" and id == "csms": return false
			"report": if app == "chats" and id == "112": return false
			"sms": if app == "sms": return false
			"smsth": if app == "sms" and v.get("sms", "") == id: return false
			"memo": if app == "memo": return false
			"memoth": if app == "memo" and S.D["memo"]["notes"][int(v.get("memo", 0))]["title"] == id: return false
			_: if app == v["view"]: return false
	return true

# 큰 글씨 하나 (휴대폰 시계)
func _big(cx: float, y: float, s: String, c: Color, m: float) -> void:
	var o := O
	var k := K
	at(o + Vector2(cx, y) * k, k * m)
	txc(0, 0, s, c, 24)
	at(o, k)

# 밤하늘 배경
func _wall(sy: float) -> void:
	fill(Rect2(SX, sy, SW + 1, SB - sy), H("10141f"))
	grad(Rect2(SX, sy, SW + 1, SB - sy), H("0f1220"), H("23384a"))

func _v_lock(ph: String, sy: float) -> void:
	_wall(sy)
	icon(IC_LOCK, SX + SW / 2 - 6, sy + 34, C(24, 26, 28))
	_big(SX + SW / 2, sy + 48, S.now(), C(31, 31, 31), 1.5)
	txc(SX + SW / 2, sy + 90, "금요일", C(22, 24, 26))
	var ids: Array = S.chats[ph].keys().filter(func(id): return S.unread(ph, id) > 0)
	ids.sort_custom(func(a, b): return S.chats[ph][a]["last"] > S.chats[ph][b]["last"])
	var cards: Array = []
	for id in ids:
		var ms: Array = S.chats[ph][id]["msgs"]
		cards.append(["%s  %d" % [S.chat_name(ph, id), S.unread(ph, id)], plain(ms[-1]["t"])])
	for th in S.sms:
		var su := S.sms_unread(th)
		if su > 0:
			cards.insert(0, ["문자  %s  %d" % [S.sms[th]["name"], su], plain(S.sms[th]["msgs"][-1]["t"])])
	var miss := 0
	var who: Array = []
	for c in S.calls:
		miss += int(c[2])
		who.append("%s %d" % [c[0], c[2]])
	cards.insert(mini(1, cards.size()), ["부재중 전화  %d" % miss, ", ".join(who)])
	var y := sy + 124
	for c in cards.slice(0, 4):
		rr(Rect2(SX + 9, y, SW - 18, 34), 9, Color(0.09, 0.11, 0.16, 0.92))
		tx(SX + 19, y + 6, c[0], C(20, 22, 25), 7)
		tx(SX + 19, y + 17, clip(c[1], SW - 48), C(31, 31, 31))
		y += 39
	if cards.size() > 4:
		txc(SX + SW / 2, y + 2, "알림 %d개 더" % (cards.size() - 4), C(20, 22, 25), 7)
	txc(SX + SW / 2, SB - 24, "눌러서 잠금 해제", Color(1, 1, 1, 0.5 + 0.3 * sin(clock * 2.2)), 7)
	hit(Rect2(SX, sy + BAR, SW, SB), _pad_open.bind("lock"))

func _v_home(ph: String, sy: float) -> void:
	_wall(sy)
	_big(SX + SW / 2, sy + 48, S.now(), C(31, 31, 31), 1.5)
	txc(SX + SW / 2, sy + 90, "금요일", C(22, 24, 26))
	var apps: Array = [["chats", "말풍선", IC_CHAT, C(6, 18, 16), S.unread_all(ph)], ["sms", "문자", IC_SMS, C(8, 17, 8), S.sms_unread()],
		["calls", "전화", IC_CALL, C(7, 13, 20), S.missed_total()], ["photos", "사진", IC_PHOTO, C(24, 16, 10), 0], ["settings", "설정", IC_GEAR, C(13, 14, 16), 0]]
	if ph == "unni" and S.D.has("memo"):
		apps.append(["memo", "메모", IC_MEMO, C(24, 22, 8), 0])
	for i in apps.size():
		var a: Array = apps[i]
		var cx := SX + 5 + (i % 4) * 45
		var cy := sy + 214 + int(i / 4) * 62
		rr(Rect2(cx + 6, cy, 33, 33), 9, a[3])
		if _goal(ph, a[0]):
			_glow(Rect2(cx + 4, cy - 2, 37, 37), 10)
		var ic: Array = a[2]
		icon(ic, cx + 22.5 - ic[1] / 2.0, cy + 16.5 - ic[2] / 2.0, Color.WHITE)
		txc(cx + 22.5, cy + 38, a[1], C(29, 30, 31), 7)
		if a[4] > 0:
			badge(cx + 45, cy - 5, a[4])
		var id: String = a[0]
		hit(Rect2(cx + 2, cy - 2, 41, 52), _go.bind(ph, id))

const ROW := 34.0

func _v_chats(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	if ph == "unni" and S.flags.has("locked"):
		_v_logged_out(ph, sy)
		return
	var ct := _content_top(sy)
	var region := Rect2(SX, ct, SW, SB - ct)
	var ids: Array = S.chats[ph].keys().filter(func(id): return not (S.D[ph]["chats"][id].get("hidden", false) and S.chats[ph][id]["msgs"].is_empty()))
	ids.sort_custom(func(a, b): return S.chats[ph][a]["last"] > S.chats[ph][b]["last"])
	var v: Dictionary = nav[ph]
	var can_report: bool = ph == "choa" and S.report.is_empty() and S.pro == ""   # 프롤로그에서는 아직 신고할 일이 없다
	var total := ids.size() * ROW + 4 + (38.0 if can_report else 0.0) + (ROW if ph == "choa" else 0.0)
	v["max"] = maxf(0.0, total - region.size.y)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	_regions["content"] = sr(region)
	var y: float = ct + 2 - v["scroll"]
	for id in ids:
		var ms: Array = S.chats[ph][id]["msgs"]
		var last: Dictionary = {}
		for m in ms:
			if m["f"] in ["me", "them", "del"]:
				last = m
		var name := S.chat_name(ph, id)
		var u := S.unread(ph, id)
		_avatar(id, name, SX + 8, y + 6)
		var w := S.last_when(ph, id, last.get("w", ""))
		var tw7 := tw(w, 7)
		tx(SX + 36, y + 5, clip(name, SW - 52 - tw7, 11), th["text"], 11)
		tx(SX + SW - 9 - tw7, y + 7, w, th["dim"], 7)
		var pw := SW - 48 - (18.0 if u > 0 else 0.0)
		tx(SX + 36, y + 19, clip(plain(last.get("t", "")), pw), th["text"] if u > 0 else th["dim"])
		if u > 0:
			badge(SX + SW - 8, y + 19, u)
		if _goal(ph, "chats", id):
			_row_goal(Rect2(SX, y, SW, ROW), region)
		hit(Rect2(SX, y, SW, ROW), _goto_chat.bind(ph, id), region)
		y += ROW
	# 초아 휴대폰: 언니와 주고받은 문자
	if ph == "choa":
		fill(Rect2(SX, y, SW, 1), th["line"])
		icon(IC_SMS, SX + 10, y + 9, th["dim"])
		tx(SX + 36, y + 5, "언니 (문자)", th["text"], 11)
		var cs: Array = S.csms()
		tx(SX + 36, y + 19, clip(plain(cs[-1].get("t", "")), SW - 48), th["dim"])
		hit(Rect2(SX, y, SW, ROW), _go.bind(ph, "csms"), region)
		y += ROW
	# 초아 휴대폰: 112 신고 (언제든 할 수 있다)
	if can_report:
		var r := Rect2(SX + 8, y + 7, SW - 16, 23)
		frame(r, RED, 8)
		txc(SX + SW / 2, y + 13, "112 신고하기", RED)
		if _goal(ph, "chats", "112"):
			_row_goal(r.grow(3.0), region)
		hit(r, _go.bind(ph, "report"), region)
	_draw_more(region)
	_header(ph, sy, "말풍선", "home" if ph == "unni" else "")

const AV_COL := {"police": [24, 6, 6], "det": [8, 10, 18], "mj": [8, 12, 20], "mom": [20, 12, 14], "cho": [24, 16, 8], "hn": [8, 17, 12], "di": [18, 10, 20],
	"dg": [12, 12, 12], "bt": [10, 9, 6], "sh": [6, 9, 12], "tk": [14, 8, 8], "team": [6, 14, 18], "unni": [12, 15, 20]}

func _avatar(id: String, name: String, x: float, y: float) -> void:
	var c: Array = AV_COL.get(id, [12, 12, 12])
	rr(Rect2(x, y, 22, 22), 11, C(c[0], c[1], c[2]))
	txc(x + 11, y + 5.5, name.substr(0, 1), Color.WHITE)

# ---------- 대화 ----------
const BUB_W := 132.0     # 말풍선 안 글자 최대 너비 (13자)
const PAD_X := 8.0
const PAD_Y := 5.0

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
	if f == "typing":
		return {"h": 24}
	if f == "note":
		var nl := wrapt(m["t"], SW - 30)
		return {"h": nl.size() * LH + 6, "lines": nl}
	var lines := wrapt(m["t"], BUB_W)
	var gap := 3.0 if _same_run(list, i) else 8.0
	var h := lines.size() * LH + PAD_Y * 2 - 1
	var name := group and f == "them" and m.has("by") and not _same_run(list, i)
	if name:
		h += 11
	return {"h": h + gap, "gap": gap, "lines": lines, "name": name}

func _draw_msgs(ph: String, list: Array, ct: float, cb: float, group: bool) -> void:
	var th: Dictionary = TH[ph]
	var v: Dictionary = nav[ph]
	var meas: Array = []
	var total := 14.0
	for i in list.size():
		var mm := _measure(list, i, group)
		meas.append(mm)
		total += mm["h"]
	var area := cb - ct
	v["max"] = maxf(0.0, total - area)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	var region := Rect2(SX, ct, SW, area)
	_regions["content"] = sr(region)
	# 대화방은 아래(가장 새 말)에 붙여 둔다. scroll은 아래에서 올린 만큼
	var y: float = (cb - total + v["scroll"]) if total > area else ct
	y += 2
	var seen_goal := false
	for i in list.size():
		var m: Dictionary = list[i]
		var mm: Dictionary = meas[i]
		var f: String = m["f"]
		for id in _want:
			if not seen_goal and not S.got.has(id) and String(m["t"]).contains("[[" + id + "|"):
				_more = -1 if y + mm["h"] < ct + 16 else (1 if y > cb - 16 else 0)
				seen_goal = _more == 0
		if y > SB + 20 or y + mm["h"] < ct - 40:
			y += mm["h"]
			continue
		match f:
			"day":
				var t: String = m["t"]
				var w := tw(t, 7) + 12
				rr(Rect2(SX + SW / 2 - w / 2, y + 6, w, 12), 6, th["line"])
				tx(SX + SW / 2 - w / 2 + 6, y + 8, t, th["dim"], 7)
			"note":
				var lines: Array = mm["lines"]
				draw_lines(lines, SX + SW / 2 - wrap_w(lines) / 2, y + 3, th["dim"], th, region)
			"typing":
				rr(Rect2(SX + 8, y + 6, 30, 16), 8, th["them"])
				for d in 3:
					var up: float = maxf(0.0, sin(clock * 6.0 - d * 0.9)) * 2.0
					var dc: Color = th["them_t"]
					dc.a = 0.35 + up * 0.25
					rr(Rect2(SX + 8 + 7 + d * 6, y + 12.6 - up, 4, 4), 2, dc)
			"them", "del":
				var yy: float = y + mm["gap"]
				if mm["name"]:
					tx(SX + 10, yy, m["by"], th["dim"], 7)
					yy += 11
				var lines: Array = mm["lines"]
				var bw := wrap_w(lines) + PAD_X * 2
				var bh := lines.size() * LH + PAD_Y * 2 - 1
				if f == "del":
					frame(Rect2(SX + 8, yy, bw + 10, bh), th["line"], 9)
					icon(IC_DEL, SX + 14, yy + 6.5, th["dim"])
					draw_lines(lines, SX + 8 + PAD_X + 9, yy + PAD_Y, th["dim"], th, region)
					bw += 10
				else:
					rr(Rect2(SX + 8, yy, bw, bh), 9, th["them"])
					draw_lines(lines, SX + 8 + PAD_X, yy + PAD_Y, th["them_t"], th, region)
				if _show_time(list, i) or int(m.get("n", 0)) > 0:
					_time(ph, m, SX + 8 + bw + 4, yy + bh - 9, false, region)
			"me":
				var yy: float = y + mm["gap"]
				var lines: Array = mm["lines"]
				var bw := wrap_w(lines) + PAD_X * 2
				var bh := lines.size() * LH + PAD_Y * 2 - 1
				var bx := SX + SW - 8 - bw
				rr(Rect2(bx, yy, bw, bh), 9, th["me"])
				draw_lines(lines, bx + PAD_X, yy + PAD_Y, th["me_t"], th, region)
				var one: bool = not m.get("read", true) or int(m.get("n", 0)) > 0
				if _show_time(list, i) or one:
					_time(ph, m, bx - 4, yy + bh - 9, true, region)
		y += mm["h"]
	_draw_more(region)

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
				dr(Rect2(x0 + k, y + 9, 1, 1), th["pick"])
		hit(Rect2(x0 - 2, y - 3, ww + 4, 14), S.collect.bind(id), region)
	if mark != "":
		tx(x0 - tw(mark, 7) - 3 if right else x0 + ww + 3, y, mark, YELLOW, 7)

func _v_chat(ph: String, sy: float) -> void:
	var v: Dictionary = nav[ph]
	var id: String = v["chat"]
	var c: Dictionary = S.D[ph]["chats"][id]
	var ct := _content_top(sy)
	var cb := SB
	var cmp: Dictionary = v["cmp"]
	var panel := 0.0
	var choice := S.choice_for(ph, id)
	if ph == "unni":
		panel = CMP_H if not cmp.is_empty() else 42.0
	elif not choice.is_empty():
		panel = _choice_h(choice)
	cb -= panel
	var ml: Array = S.msgs(ph, id)
	if ph == "choa" and id == "unni" and S.typing:
		ml = ml + [{"f": "typing", "t": "…"}]   # 저쪽에서 쓰고 있다
	_draw_msgs(ph, ml, ct, cb, c.get("group", false))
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
	fill(Rect2(SX, y, SW + 1, SB - y), th["head"])
	dr(Rect2(SX, y, SW + 1, 0.8), th["line"])
	if id == "cho":
		txc(SX + SW / 2, y + 13, "내 폰으로 가는 거니까 답장할 필요 없지", th["dim"], 7)
		return
	var r := Rect2(SX + 9, y + 7, SW - 18, 24)
	rr(r, 9, th["acc"])
	txc(SX + SW / 2, y + 13, "언니인 척 답장하기", th["acc_t"])
	if goals(ph).any(func(w): return w.get("id", "") == id and (w.get("write", false) or S.guide["alarm"])):
		_glow(r.grow(1.0), 10)
	hit(r, _open_cmp.bind(ph))

func chip(x: float, y: float, label: String, on: bool, th: Dictionary, cb: Callable, region := Rect2()) -> float:
	var w := tw(label) + 14
	if on:
		rr(Rect2(x, y, w, 18), 8, th.get("on", th["acc"]))
		tx(x + 7, y + 3.4, label, th.get("on_t", th["acc_t"]))
	else:
		rr(Rect2(x, y, w, 18), 8, th["bg"], 1, th["line"])
		tx(x + 7, y + 3.4, label, th["text"])
	hit(Rect2(x, y, w, 18), cb, region)
	return w

const CMP_H := 206.0

# 언니인 척 답장 조립: 1 뜻 → 2 말 → 3 말투. 한 번에 한 단계만 보인다.
func _composer(ph: String, py: float, id: String) -> void:
	var th: Dictionary = TH[ph]
	var cm: Dictionary = nav[ph]["cmp"]
	var k := S.card(cm["card"])
	fill(Rect2(SX, py, SW + 1, SB - py), th["head"])
	dr(Rect2(SX, py, SW + 1, 0.8), th["line"])
	# 고르는 칸 (굴릴 수 있다): 따로 잘라 그린다
	var oy := py + 80
	var region := Rect2(SX, oy, SW, SB - 40 - oy)
	_regions["cmp"] = sr(region)
	layer(sr(region).intersection(_cr))
	var glass := sr(Rect2(SX, ST, SW + 1, SB - ST))
	th = th.duplicate()
	th["on"] = YELLOW
	th["on_t"] = H("1d1808")
	var y: float = oy + 4 - cm["scroll"]
	var x := SX + 9
	var maxx := SX + SW - 9
	match int(cm["step"]):
		0:
			var cards := S.cards_for(id)
			for it in S.D["intents"]:
				if not cards.any(func(kk): return kk["intent"] == it):
					continue
				var w := tw(it) + 14
				if x + w > maxx:
					x = SX + 9
					y += 23
				x += chip(x, y, it, cm["intent"] == it, th, _pick_intent.bind(cm, it), region) + 4
			y += 23
		1:
			for kk in S.cards_for(id):
				if kk["intent"] != cm["intent"]:
					continue
				var label: String = kk.get("label", kk["f"]["기본"])
				var w := tw(label) + 14
				if x + w > maxx:
					x = SX + 9
					y += 23
				x += chip(x, y, label, cm["card"] == kk["id"], th, _pick_card.bind(cm, kk["id"]), region) + 4
			y += 23
		2:
			var rows := 0
			for slot in Story.SLOTS:
				if k.is_empty() or not S.slot_applies(slot, k):
					continue
				var opts := S.slot_options(slot, k)
				if opts.is_empty():
					continue
				rows += 1
				tx(SX + 10, y + 5.5, slot, th["dim"], 7)
				x = SX + 42
				var base: String = Story.BASE[slot]
				var base_label: String = {"말끝": "그대로", "맞춤법": "됐"}.get(slot, "빼기")
				var all: Array = [base]
				all.append_array(opts)
				for o in all:
					var label: String = base_label if o == base else ("~" + o if slot == "말끝" else o)
					var w := tw(label) + 14
					if x + w > maxx:
						x = SX + 42
						y += 22
					x += chip(x, y, label, cm["s"][slot] == o, th, _pick_slot.bind(cm, slot, o), region) + 3
				y += 24
			if rows == 0:
				var all_no: bool = not k.is_empty() and Story.SLOTS.all(func(sl): return not S.slot_applies(sl, k))
				var msg := "모아 둔 말투가 없습니다. 예전 대화에서 밑줄 친 말을 눌러 보세요."
				if all_no:
					msg = "이 말은 그대로 보냅니다." + (" 문자라서 말풍선에는 남지 않습니다." if k.get("sms", false) else "")
				var lines := wrapt(msg, SW - 20)
				draw_lines(lines, SX + 10, y, th["dim"], th, region)
				y += lines.size() * LH
	var total: float = y + cm["scroll"] - oy
	cm["max"] = maxf(0.0, total - region.size.y + 4)
	layer(glass.intersection(FULL))
	# 아래에 더 있으면 표시 (휠로 내린다)
	if cm["scroll"] < cm["max"] - 1:
		grad(Rect2(SX, region.end.y - 14, SW + 1, 14), Color(th["head"], 0.0), th["head"])
		fill(Rect2(SX, region.end.y - 11, SW + 1, 11), th["head"])
		txc(SX + SW / 2, region.end.y - 8, "▼ 더 보기 (휠)", th["dim"], 7)
	# 주원이 봐 준다 (3막, 주원과 손잡았을 때)
	var cc := S.coach(id, k, cm["s"])
	if cc != "":
		var cw2 := minf(tw(cc, 7) + 14, SW - 12)
		rr(Rect2(SX + 6, py - 19, cw2, 15), 7, H("2b4a78"))
		tx(SX + 13, py - 15, clip(cc, SW - 26, 7), Color.WHITE, 7)
	# 위쪽: 미리보기와 단계
	tx(SX + 10, py + 8, "언니인 척 답장", th["dim"], 7)
	tx(SX + SW - 10 - tw("닫기", 7), py + 8, "닫기", th["dim"], 7)
	hit(Rect2(SX + SW - 36, py + 2, 36, 18), _close_cmp.bind(ph))
	var text := S.build(k, cm["s"])
	var pr := Rect2(SX + 9, py + 21, SW - 18, 36)
	rr(pr, 8, th["bg"], 1, th["acc"] if text != "" else th["line"])
	var lines2 := wrapt(text if text != "" else "고른 말이 여기에 나옵니다", pr.size.x - 18)
	draw_lines(lines2.slice(0, 2), pr.position.x + 9, pr.position.y + (12.0 if lines2.size() == 1 else 5.5), th["text"] if text != "" else th["dim"], th)
	# 단계 표시
	var tabs: Array = ["① 뜻", "② 말", "③ 말투"]
	for i in 3:
		var on: bool = int(cm["step"]) == i
		var ok: bool = i == 0 or (i == 1 and cm["intent"] != "") or (i == 2 and cm["card"] != "")
		var col: Color = th["text"] if on else Color(th["dim"], 1.0 if ok else 0.45)
		var cx := SX + 9 + (SW - 18) * (i + 0.5) / 3.0
		txc(cx, py + 65, tabs[i], col, 7)
		dr(Rect2(cx - (SW - 18) / 6.0, py + 77, (SW - 18) / 3.0, 1.4 if on else 0.6), YELLOW if on else th["line"])
		if ok:
			hit(Rect2(cx - (SW - 18) / 6.0, py + 59, (SW - 18) / 3.0, 18), _pick_step.bind(cm, i))
	# 보내기
	var br := Rect2(SX + 9, SB - 36, SW - 18, 24)
	rr(br, 9, th["acc"] if text != "" else th["line"])
	txc(br.get_center().x, br.position.y + 6, "보내기", Color.WHITE if text != "" else th["dim"])
	if text != "":
		hit(br, _send.bind(ph, id, k, cm))

func _opts_h(ls: Array) -> float:
	var h := 34.0
	for l in ls:
		h += l.size() * LH + 14
	return h

# 초아로 보낼 말 고르기: 아래쪽에 쌓은 큰 말풍선들
func _opts(ph: String, top: float, head: String, ls: Array, cbs: Array) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(SX, top, SW + 1, SB - top), th["head"])
	dr(Rect2(SX, top, SW + 1, 0.8), th["line"])
	tx(SX + 10, top + 8, head, th["dim"], 7)
	var y := top + 21
	for i in ls.size():
		var h: float = ls[i].size() * LH + 10
		var r := Rect2(SX + 9, y, SW - 18, h)
		rr(r, 9, th["me"])
		draw_lines(ls[i], SX + 18, y + 4.5, th["me_t"], th)
		hit(r, cbs[i])
		y += h + 4

func _choice_h(ch: Dictionary) -> float:
	return _opts_h(ch["opts"].map(func(o): return wrapt(o["t"], SW - 36)))

# 초아 휴대폰: 초아 자신의 말이라 조립하지 않고 고른다
func _choices(ph: String, py: float, id: String, ch: Dictionary) -> void:
	_opts(ph, py, "답장 고르기 (안 보내도 됩니다)", ch["opts"].map(func(o): return wrapt(o["t"], SW - 36)), range(ch["opts"].size()).map(func(i): return _choose.bind(ph, id, i)))

# 문자: 상대별 목록 → 대화. 문자는 메신저 계정에 남지 않는다
func _v_sms(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var ct := _content_top(sy)
	var region := Rect2(SX, ct, SW, SB - ct)
	_regions["content"] = sr(region)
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
			_avatar(id, nm, SX + 8, y + 6)
			tx(SX + 36, y + 5, clip(nm, SW - 48, 11), th["text"], 11)
			tx(SX + 36, y + 19, "초아 이름으로 문자 쓰기", th["dim"], 7)
			if _goal(ph, "sms", id):
				_row_goal(Rect2(SX, y, SW, ROW), region)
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
		_avatar(id, name, SX + 8, y + 6)
		var w: String = last.get("w", "")
		tx(SX + 36, y + 5, clip(name, SW - 56 - tw(w, 7), 11), th["text"], 11)
		tx(SX + SW - 9 - tw(w, 7), y + 7, w, th["dim"], 7)
		tx(SX + 36, y + 19, clip(plain(last.get("t", "")), SW - 48 - (18.0 if u > 0 else 0.0)), th["text"] if u > 0 else th["dim"])
		if u > 0:
			badge(SX + SW - 8, y + 19, u)
		elif S.sms_opts(id).size() > 0:
			rr(Rect2(SX + SW - 14, y + 21, 6, 6), 3, th["acc"])   # 보낼 말이 있다
		if _goal(ph, "sms", id):
			_row_goal(Rect2(SX, y, SW, ROW), region)
		hit(Rect2(SX, y, SW, ROW), _goto_sms.bind(ph, id), region)
		y += ROW
	_draw_more(region)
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
	var id: String = nav[ph]["sms"]
	var opts := S.sms_opts(id)
	var th: Dictionary = TH[ph]
	var ls: Array = opts.map(func(i): return wrapt(String(S.sconv[id]["wait"]["opts"][i]["t"]), SW - 36))
	var top := SB - (_opts_h(ls) if opts.size() else 32.0)
	_draw_msgs(ph, S.sms[id]["msgs"], _content_top(sy), top, false)
	if opts.size():
		_opts(ph, top, "초아로 보내기 (가짜 언니는 못 봅니다)", ls, opts.map(func(n): return _sms_pick.bind(id, int(n))))
	else:
		fill(Rect2(SX, top, SW + 1, SB - top), th["head"])
		dr(Rect2(SX, top, SW + 1, 0.8), th["line"])
		txc(SX + SW / 2, top + 10, "답장을 기다리는 중" if S.sms_waiting(id) else "문자는 말풍선에 남지 않습니다", th["dim"], 7)
	_header(ph, sy, String(S.sms[id]["name"]), "sms")

# 초아 휴대폰의 문자: 언니와 (프롤로그에서는 여기서 언니와 이야기한다)
func _v_csms(ph: String, sy: float) -> void:
	S.csms_new = 0
	var opts: Array = S.csms_opts
	var ls: Array = opts.map(func(o): return wrapt(o, SW - 36))
	var top := SB - (_opts_h(ls) if opts.size() else 0.0)
	_draw_msgs(ph, S.csms(), _content_top(sy), top, false)
	if opts.size():
		_opts(ph, top, "보낼 말 고르기", ls, range(opts.size()).map(func(i): return _csms_pick.bind(i)))
	_header(ph, sy, "언니 (문자)", "chats" if S.pro == "" else "")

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
		if _goal(ph, "memo", String(n["title"])):
			_glow(Rect2(SX + 2, y + 1, SW - 4, ROW - 3), 8)
		hit(Rect2(SX, y, SW, ROW), _goto_memo.bind(ph, i))
		y += ROW
	_header(ph, sy, "메모", "home")

func _v_memoth(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	var n: Dictionary = S.D["memo"]["notes"][int(nav[ph].get("memo", 0))]
	fill(Rect2(SX, _content_top(sy), SW + 1, SB), C(30, 29, 24))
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
	var region := Rect2(SX, ct, SW, SB - 42 - ct)
	_regions["content"] = sr(region)
	var y: float = ct + 6 - v["scroll"]
	var x := SX + 9
	tx(SX + 10, y, "어떻게", th["dim"], 7)
	y += 13
	for o in [["call", "전화"], ["sms", "문자"]]:
		x += chip(x, y, o[1], rep["how"] == o[0], th, _rep_how.bind(o[0]), region) + 4
	y += 22
	var note2 := ""
	if rep["how"] == "call":
		note2 = "바로 접수되지만 목소리가 복도까지 들릴 수 있습니다."
	elif rep["how"] == "sms":
		note2 = "소리는 안 나지만 접수가 5분 늦습니다."
	if note2 != "":
		var nl := wrapt(note2, SW - 20)
		draw_lines(nl, SX + 10, y, th["dim"], th, region)
		y += nl.size() * LH + 2
	y += 4
	tx(SX + 10, y, "무슨 말을 할까? (두 개 이상 고르세요)", th["dim"], 7)
	y += 13
	var opts := S.report_options()
	if opts.is_empty():
		tx(SX + 10, y, "아직 말할 게 없네. 방을 좀 더 보자.", th["dim"])
		y += 14
	for c in opts:
		var label: String = S.D["clues"][c]["name"]
		x = SX + 9
		chip(x, y, clip(label, SW - 32), c in rep["facts"], th, _rep_fact.bind(c), region)
		y += 22
	y += 4
	chip(SX + 9, y, "경찰차 없이 조용히 와 주세요", rep["quiet"], th, _rep_quiet, region)
	y += 22
	v["max"] = maxf(0.0, y + v["scroll"] - ct - region.size.y + 6)
	v["scroll"] = clampf(v["scroll"], 0.0, v["max"])
	# 아래: 보내기
	fill(Rect2(SX, SB - 42, SW + 1, 42), th["head"])
	dr(Rect2(SX, SB - 42, SW + 1, 0.8), th["line"])
	var ok: bool = rep["how"] != ""
	var r := Rect2(SX + 9, SB - 36, SW - 18, 24)
	rr(r, 9, RED if ok else th["line"])
	txc(SX + SW / 2, SB - 30, "신고하기" if ok else "전화나 문자를 고르세요", Color.WHITE if ok else th["dim"])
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
		tx(SX + 28, y + 17, "부재중, 마지막 " + String(c[1]), th["dim"], 7)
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
	var region := Rect2(SX, ct, SW, SB - ct)
	_regions["content"] = sr(region)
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
		if _goal(ph, "photos", String(p["cap"])):
			_row_goal(Rect2(x - 1, y - 1, 89, 68), region)
		hit(Rect2(x, y, 87, 68), _photo.bind(i), region)   # 사진 아래 이름을 눌러도 열린다
	_draw_more(region)
	_header(ph, sy, "사진", "home")

func _v_settings(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	if S.flags.has("locked"):
		_v_logged_out(ph, sy)
		_header(ph, sy, "설정", "home")
		return
	var y := _content_top(sy) + 6
	tx(SX + 7, y, "말풍선에 로그인된 기기", th["dim"], 7)
	y += 14
	var icons: Array = [IC_MOBILE, IC_PC, IC_LAPTOP]
	for i in S.D["devices"].size():
		var d: Array = S.D["devices"][i]
		var ic: Array = icons[i]
		icon(ic, SX + 17 - ic[1] / 2.0, y + 7, th["text"])
		tx(SX + 28, y + 2, d[0], th["text"])
		tx(SX + 28, y + 16, String(d[1]).replace("{laptop}", S.laptop_at).replace("{pc}", S.pc_at), th["acc"] if i == 0 else th["dim"], 7)
		y += 30
	y += 4
	var lines := wrapt("기기 종류와 마지막 활동 시각만 표시됩니다.", SW - 14)
	draw_lines(lines, SX + 7, y, th["dim"], th)
	y += lines.size() * LH + 12
	var r := Rect2(SX + 9, y, SW - 18, 23)
	frame(r, RED, 8)
	txc(SX + SW / 2, y + 6, "다른 기기 모두 로그아웃", RED)
	hit(r, _ask_logout)
	_header(ph, sy, "설정", "home")

func _confirm_box(ph: String, sy: float) -> void:
	var th: Dictionary = TH[ph]
	fill(Rect2(SX, sy, SW + 1, SB - sy), Color(0, 0, 0, 0.82))
	var r := Rect2(SX + 10, 130, SW - 20, 88)
	rr(r, 11, th["head"])
	var lines := wrapt("다른 기기에서 모두 로그아웃합니다. 로그아웃된 기기에는 알림이 뜹니다.", r.size.x - 16)
	# 초아의 생각: 고르기 전에 알 수 있게
	var hl := wrapt("로그아웃시키면 그 사람도 바로 눈치챌 텐데.", SW - 20)
	draw_lines(hl, SX + 10, r.end.y + 8, C(29, 24, 23), th)
	draw_lines(lines, r.position.x + 8, r.position.y + 8, th["text"], th)
	var b1 := Rect2(r.position.x + 8, r.end.y - 28, 70, 20)
	var b2 := Rect2(r.end.x - 78, r.end.y - 28, 70, 20)
	rr(b1, 8, RED)
	tx(b1.position.x + 35 - tw("로그아웃") / 2, b1.position.y + 4.5, "로그아웃", Color.WHITE)
	rr(b2, 8, th["line"])
	tx(b2.position.x + 35 - tw("취소") / 2, b2.position.y + 4.5, "취소", th["text"])
	hits.clear()   # 확인 창이 떠 있는 동안 다른 곳은 누를 수 없다
	hit(b1, _logout_do)
	hit(b2, _close_confirm)

# ---------- 수첩 ----------
const BOOK_ROWS := ["cho", "mom", "mj", "hn", "di", "dg", "bt", "fake"]
const PAPER_TH := {"acc": Color(5 / 31.0, 5 / 31.0, 6 / 31.0), "acc_t": Color(29 / 31.0, 27 / 31.0, 22 / 31.0),
	"line": Color(14 / 31.0, 13 / 31.0, 11 / 31.0), "bg": Color(29 / 31.0, 27 / 31.0, 22 / 31.0), "text": Color(5 / 31.0, 5 / 31.0, 6 / 31.0),
	"got": Color(31 / 31.0, 27 / 31.0, 14 / 31.0), "pick": Color(23 / 31.0, 12 / 31.0, 2 / 31.0)}

const COVER := Rect2(13, 14, 281, 212)
const PAGE_L := Rect2(17, 18, 136, 204)
const PAGE_R := Rect2(153, 18, 137, 204)
const BOOK_K := 0.62
const PW2 := 190.0            # 종이 한 쪽의 글 너비 (수첩 좌표)
const PH2 := 300.0            # 종이 한 쪽의 높이
const TABS := [[4, "할 일", "e59a88"], [1, "단서", "9db8a0"], [3, "추리", "e0b13c"], [0, "말투", "8fb0cc"], [2, "생각", "c9b2d6"]]

# 쪽 안으로: 잘라 그리는 층을 열고 수첩 좌표로 바꾼다
func _page(right: bool, scroll := 0.0) -> void:
	var p := PAGE_R if right else PAGE_L
	layer(Rect2(p.position + Vector2(0, 2), p.size - Vector2(0, 4)))
	at(p.position + Vector2(8 if right else 9, 9 - scroll * BOOK_K), BOOK_K)

func _draw_book() -> void:
	hits.clear()   # 펼친 동안에는 뒤의 것을 누를 수 없다
	fill(FULL, Color(0.01, 0.012, 0.02, 0.5 if up == "" else 0.75))
	at(Vector2.ZERO, 0.25)
	rr(Rect2(COVER.position * 4, COVER.size * 4).grow(8), 22, Color(0, 0, 0, 0.35))
	at()
	# 오른쪽 가장자리의 색인표
	for i in TABS.size():
		var on: bool = book_tab == TABS[i][0]
		var r := Rect2(286, 27 + i * 25.5, 31 if on else 28, 22)
		rr(r, 3, YELLOW if on else H(TABS[i][2]))
		if not on and S.guide.get("at", []).any(func(w): return int(w.get("book", -1)) == TABS[i][0]):
			_glow(r, 4)
		at(Vector2((294 + r.end.x) / 2, r.position.y + 7), SM)
		txc(0, 0, TABS[i][1], INK, 11 if on else 9)
		if TABS[i][0] == 3:
			var open_n := S.deductions().filter(func(d): return not S.solved(d)).size()
			if open_n > 0:
				badge(19, -14, open_n)
		at()
		hit(r, _pick_tab.bind(TABS[i][0]))
	rr(COVER, 5, H("5a2a2e"))
	rr(PAGE_L, 2, PAPER)
	rr(PAGE_R, 2, PAPER)
	grad(Rect2(139, 18, 14, 204), Color(0.35, 0.27, 0.18, 0.0), Color(0.35, 0.27, 0.18, 0.38), true)
	grad(Rect2(153, 18, 9, 204), Color(0.35, 0.27, 0.18, 0.3), Color(0.35, 0.27, 0.18, 0.0), true)
	_regions["book"] = Rect2(PAGE_L.position, Vector2(273, 204))
	var tall := 0.0
	match book_tab:
		0: tall = _book_tone()
		1: tall = _book_clues()
		2: tall = _book_thoughts()
		3: tall = _book_deduce()
		4: tall = _book_todo()
	book_max = maxf(0.0, tall - PH2 + 6)
	book_scroll = minf(book_scroll, book_max)
	if _ded_down:        # 단서를 골랐다: 다음 물음이나 틀린 까닭이 보이게 끝까지 내린다
		_ded_down = false
		book_scroll = book_max
	layer()
	at()
	if book_scroll < book_max - 1:
		grad(Rect2(17, 206, 136, 16), Color(PAPER, 0.0), PAPER)
		fill(Rect2(17, 212, 136, 10), PAPER)
		at(Vector2(85, 214), SM)
		txc(0, 0, "▼ 더 보기 (휠)", INK_DIM, 7)
		at()
	var kw := _keycap(17, 228.5, "우클릭", 0.9)
	at(Vector2(20 + kw, 229.3), SM)
	tx(0, 0, "닫기", C(26, 26, 27))
	at()
	hit(Rect2(14, 226, kw + 26, 14), _close_book)

# 두 쪽에 나눠 싣기: 더 짧은 쪽에 다음 것을 놓는다. items의 하나는 [높이, 그리는 함수(x, y)]
func _two(items: Array) -> float:
	var put := [[], []]
	var h := [0.0, 0.0]
	for it in items:
		var p := 0 if h[0] <= h[1] else 1
		put[p].append([h[p], it[1]])
		h[p] += it[0]
	for p in 2:
		_page(p == 1, book_scroll)
		for q in put[p]:
			(q[1] as Callable).call(0.0, q[0])
	return maxf(h[0], h[1])

func _book_tone() -> float:
	var cur := ""
	if up == "unni" and nav["unni"]["view"] == "chat":
		cur = nav["unni"]["chat"]
	var items: Array = []
	var help := wrapt("대화방에서 밑줄 친 말을 누르면 여기에 적힙니다. 언니인 척 답장할 때는 여기 적힌 말만 쓸 수 있습니다.", PW2)
	for p in BOOK_ROWS:
		if p == "fake" and not S.flags.has("solved_d1"):
			continue
		var rows: Array = []
		for cat in S.D["cats"]:
			var t := tone(p, cat)
			if t[0].size() or int(t[1]) > 0:
				rows.append([cat, "  ".join(t[0]) if t[0].size() else "?", t[0].size() > 0])
		if rows.is_empty():
			continue
		var h := 26.0 + rows.size() * 16
		items.append([h, func(x: float, y: float):
			if p == cur:
				rr(Rect2(x - 5, y - 3, PW2 + 6, h - 6), 4, H("f7e6a0"))
			tx(x, y, S.D["pairs"][p], INK, 12)
			dr(Rect2(x, y + 17, PW2 - 6, 0.8), PAPER2)
			for i in rows.size():
				tx(x, y + 21 + i * 16, rows[i][0], INK_DIM)
				tx(x + 58, y + 21 + i * 16, rows[i][1], INK if rows[i][2] else INK_DIM)])
	items.append([help.size() * LH + 8.0, func(x: float, y: float): draw_lines(help, x, y, INK_DIM, PAPER_TH)])
	return _two(items)

func _book_clues() -> float:
	var items: Array = []
	for id in S.clues:
		var c: Dictionary = S.D["clues"][id]
		var ls := wrapt(c["text"], PW2 - 22)
		var nm := wrapt(c["name"], PW2 - 30)
		var h := ls.size() * LH + nm.size() * 15.0 + 24
		items.append([h, func(x: float, y: float):
			_clue_card(Rect2(x, y + 4, PW2 - 2, h - 10), nm, ls, H("fdfaf2"), H("cbbf9f"))])
	if items.is_empty():
		_page(false)
		tx(0, 0, "아직 없습니다.", INK_DIM)
		return 0.0
	return _two(items)

# 단서 카드: 테이프로 붙인 쪽지
func _clue_card(r: Rect2, nm: Array, ls: Array, bg: Color, tape: Color, ink := INK) -> void:
	rr(Rect2(r.position + Vector2(1, 2), r.size), 2, Color(0.3, 0.22, 0.12, 0.2))
	rr(r, 2, bg)
	dr(Rect2(r.get_center().x - 15, r.position.y - 4, 30, 9), Color(tape, 0.85))
	var y := r.position.y + 9
	for l in nm:
		tx(r.position.x + 9, y, "".join(l[0].map(func(q): return q[0])), ink, 11)
		y += 15
	draw_lines(ls, r.position.x + 9, y + 1, Color(ink, 0.78), PAPER_TH)

func _book_thoughts() -> float:
	var items: Array = []
	for i in range(S.thoughts.size() - 1, -1, -1):
		var t: Dictionary = S.thoughts[i]
		var ls := wrapt(t["t"], PW2 - 40)
		items.append([ls.size() * LH + 9.0, func(x: float, y: float):
			tx(x, y + 1.5, t["w"], INK_DIM, 7)
			draw_lines(ls, x + 36, y, INK, PAPER_TH)])
	return _two(items)

# 할 일: 왼쪽에 이 장의 물음과 지금 할 일, 지금까지 한 일. 오른쪽에 큰 목표와 알아 둘 것
func _book_todo() -> float:
	_page(false, book_scroll)
	var y := 0.0
	var k := S.task()
	if S.chap > 0:
		for l in _wrap_hand(Guide.chapter(S, S.chap), PW2 - 6):
			tx(0, y, l, INK, 13)
			y += 20
		y += 6
	if not k.is_empty():
		var lines := wrapt(String(k["t"]), PW2 - 24)
		var sub := wrapt(String(k.get("sub", "")), PW2 - 24) if k.get("sub", "") != "" else []
		var h := 26.0 + (lines.size() + sub.size()) * LH
		rr(Rect2(0, y, PW2 - 4, h), 4, H("f7e6a0"))
		dr(Rect2(0, y + 5, 3, h - 10), H("d9a400"))
		tx(12, y + 7, "지금 할 일" + _task_n(k), H("9a6a00"), 7)
		draw_lines(lines, 12, y + 19, INK, PAPER_TH)
		draw_lines(sub, 12, y + 19 + lines.size() * LH, INK_DIM, PAPER_TH)
		y += h + 12
	var past: Array = S.D["steps"].filter(func(s): return S.guided.has(s["id"]) and S.told.has(s["id"]) and s.has("ch"))
	past.sort_custom(func(a, b): return S.guided[a["id"]] > S.guided[b["id"]])
	for s in past:
		icon(IC_OK, 1.0, y + 2, H("3a8a5a"))
		var ls := wrapt(String(s["t"]), PW2 - 24)
		draw_lines(ls, 16, y, INK_DIM, PAPER_TH)
		y += ls.size() * LH + 4
	var left := y
	_page(true)
	y = 0.0
	tx(0, y, "오늘 밤", INK, 13)
	y += 23
	for a in S.D["aims"]:
		if not S.cond(a.get("show")):
			continue
		var ok: bool = S.flags.has(a.get("done", "-"))
		var bad: bool = S.flags.has(a.get("fail", "-"))
		frame(Rect2(1, y + 1.5, 9, 9), INK, 2)
		if ok or bad:
			icon(IC_OK if ok else IC_DEL, 1.2 if ok else 1.5, y + (1.2 if ok else 2.0), H("3a8a5a") if ok else RED)
		var ls := wrapt(String(a["t"]), PW2 - 24)
		draw_lines(ls, 18, y, INK_DIM if ok or bad else INK, PAPER_TH)
		y += ls.size() * LH + 5
	y += 8
	tx(0, y, "알아 둘 것", INK, 13)
	y += 23
	for t in S.D["howto"]:
		var lines := wrapt(String(t), PW2 - 20)
		rr(Rect2(2, y + 4.5, 4, 4), 2, H("b0763a"))
		draw_lines(lines, 12, y, INK, PAPER_TH)
		y += lines.size() * LH + 5
	return left

# 추리: 왼쪽에 물음과 지금까지 맞힌 것, 지금 풀 작은 물음. 오른쪽에 고를 단서 넉 장
func _book_deduce() -> float:
	var ids := S.deductions()
	if ids.is_empty():
		_page(false)
		var none := wrapt("아직 풀 문제가 없습니다. 할 일을 따라가면 단서가 모이고, 모이면 여기에 질문이 생깁니다.", PW2 - 8)
		draw_lines(none, 0, 0, INK_DIM, PAPER_TH)
		return 0.0
	# 한 번에 한 물음만 펼친다. 고르지 않았으면 할 일이 가리키는 물음, 아니면 아직 못 푼 첫 물음
	if not ded_at in ids:
		var left := ids.filter(func(i): return not S.solved(i))
		var g := String(S.guide.get("ded", ""))
		ded_at = g if g in left else (left[0] if left.size() else ids[-1])
	var id := ded_at
	var d: Dictionary = S.D["deduce"][id]
	var st: Dictionary = S._ded_st(id)
	var done := S.solved(id)
	var link := S.ded_link(id)
	_page(false, book_scroll)
	var y := 0.0
	# 물음은 초아의 손글씨로
	for l in _wrap_hand(String(d["q"]), PW2 - 6):
		tx(0, y, l, INK, 13)
		y += 20
	y += 5
	# 맞힌 작은 물음들
	for l in S.ded_links(id):
		if not st["done"].has(l["id"]):
			break
		var c: String = st["done"][l["id"]]
		icon(IC_OK if c != "" else IC_DEL, 0, y + 2, H("3a8a5a") if c != "" else INK_DIM)
		var yl := wrapt(String(l["yes"]) if c != "" else "모르는 채로 넘어갔다: " + String(l["q"]), PW2 - 20)
		draw_lines(yl, 13, y, INK_DIM, PAPER_TH)
		y += yl.size() * LH + 5
	if done:
		y += 3
		if d.has("answers"):
			var al := wrapt("→ " + String(d["answers"][int(d["correct"])]), PW2 - 8)
			draw_lines(al, 0, y, H("1d6b46"), PAPER_TH)
			y += al.size() * LH + 5
		var ol := wrapt(d["ok"], PW2 - 8)
		draw_lines(ol, 0, y, INK, PAPER_TH)
		y += ol.size() * LH + 8
		if d.has("rule"):
			var rl := wrapt("참고: " + String(d["rule"]), PW2 - 26)
			rr(Rect2(0, y, PW2 - 4, rl.size() * LH + 14), 4, H("f7e6a0"))
			draw_lines(rl, 10, y + 7, INK, PAPER_TH)
			y += rl.size() * LH + 22
	else:
		# 지금 풀 작은 물음
		var ql := wrapt(String(link["q"]) if not link.is_empty() else String(d["last"]), PW2 - 24)
		var help := "오른쪽에서 맞는 단서를 누르세요" if not link.is_empty() else ("이름을 고르세요" if d.get("accuse", false) else "맞는 답을 누르세요")
		var bh := ql.size() * LH + 26
		rr(Rect2(0, y, PW2 - 4, bh), 4, H("f7e6a0"))
		dr(Rect2(0, y + 5, 3, bh - 10), H("d9a400"))
		draw_lines(ql, 12, y + 6, INK, PAPER_TH)
		tx(12, y + 9 + ql.size() * LH, help, H("9a6a00"), 7)
		y += bh + 9
		if link.is_empty():
			var acc: bool = d.get("accuse", false)
			for i in d["answers"].size():
				var no: bool = i in st["aout"]
				var on: bool = acc and ded_name == i
				var ls := wrapt(d["answers"][i], PW2 - 28)
				var h := ls.size() * LH + (3 if acc else 7)
				rr(Rect2(1, y + 0.5, 11, 11), 5, INK if on else Color(0, 0, 0, 0), 1, Color(INK, 0.35 if no else 0.9))
				draw_lines(ls, 20, y, Color(INK, 0.38) if no else INK, PAPER_TH)
				if no:
					for li in ls.size():
						dr(Rect2(20, y + li * LH + 6, ls[li][1], 0.9), Color(RED, 0.7))
				else:
					hit(Rect2(-4, y - 2, PW2, h), _ded_name.bind(i) if acc else _ded_ans.bind(id, i))
				y += h
			y += 5
			if acc:
				var ok := ded_name >= 0
				rr(Rect2(0, y, 122, 24), 6, INK if ok else Color(INK, 0.25))
				txc(61, y + 6, "형사한테 이 이름 말하기", PAPER)
				if ok:
					hit(Rect2(0, y, 122, 24), _ded_ans.bind(id, ded_name))
				y += 32
		var msg: String = st["msg"]
		if msg != "":
			var ml := wrapt(msg, PW2 - 8)
			draw_lines(ml, 0, y, H("a83228"), PAPER_TH)
			y += ml.size() * LH + 8
	# 다른 물음들
	if ids.size() > 1:
		y += 4
		dr(Rect2(0, y, PW2 - 6, 0.8), PAPER2)
		y += 7
		for o in ids:
			if o == id:
				continue
			var ok := S.solved(o)
			var ql := wrapt(String(S.D["deduce"][o]["q"]), PW2 - 44)
			draw_lines(ql, 0, y, INK_DIM if ok else INK, PAPER_TH)
			var s := "풀었음" if ok else "아직"
			tx(PW2 - 8 - tw(s, 7), y + 2, s, INK_DIM if ok else RED, 7)
			hit(Rect2(-4, y - 3, PW2, 2 + ql.size() * LH), _ded_show.bind(o))
			y += 3 + ql.size() * LH
	# 오른쪽: 고를 단서 넉 장. 다 풀었으면 근거로 쓴 단서들
	_page(true)
	var cs: Array = S.ded_cards(id) if not done and not link.is_empty() else st["done"].values().filter(func(c): return c != "")
	var lost: bool = not done and not link.is_empty() and S._ded_have(link).is_empty()
	var cw2 := 92.0
	var ch := 141.0
	for i in cs.size() + (1 if lost else 0):
		var r := Rect2((i % 2) * (cw2 + 6), 5 + int(i / 2) * (ch + 6), cw2, ch)
		if i == cs.size():
			_ded_lost(r, id, link)
			continue
		var c: String = cs[i]
		var pick: bool = not done and not link.is_empty()
		var out: bool = pick and c in st["out"].get(link["id"], [])
		var full: String = S.D["clues"][c]["name"]
		var nm := wrapt(full, cw2 - 18)
		var room := int((ch - 14 - nm.size() * 15) / 10.6)
		var ls := wrapt(S.D["clues"][c]["text"], (cw2 - 14) / 0.82)
		if ls.size() > room:
			ls = ls.slice(0, room)
			ls[-1][0][-1][0] = String(ls[-1][0][-1][0]).left(-1) + "…"
		var ink := Color(INK, 0.35) if out else INK
		_clue_card(r, nm, [], H("ebe5d8") if out else (H("fdfaf2") if pick else H("dcebd3")), H("cbbf9f") if pick else H("7fb48c"), ink)
		var o2 := O
		at(O + (r.position + Vector2(9, 10 + nm.size() * 15)) * K, K * 0.82)
		draw_lines(ls, 0, 0, Color(ink, ink.a * 0.75), PAPER_TH)
		at(o2, BOOK_K)
		if out:
			dr(Rect2(r.position.x + 7, r.position.y + 16, cw2 - 14, 1), Color(RED, 0.8))
		if rec_on:
			rec.append([sr(r), full, 1])   # 점검용: 줄이 바뀐 이름도 통째로 찾을 수 있게
		if pick and not out:
			hit(r, _ded_clue.bind(id, c))
	return y

# 아직 못 찾은 단서의 자리: 어디를 보면 되는지 적혀 있다
func _ded_lost(r: Rect2, id: String, link: Dictionary) -> void:
	frame(r.grow(-1.0), INK_DIM, 4)
	tx(r.position.x + 9, r.position.y + 9, "아직 못 찾았다", INK_DIM, 11)
	var ls := wrapt(String(link.get("miss", "단서가 더 필요하다.")), (r.size.x - 14) / 0.82)
	var o := O
	at(O + (r.position + Vector2(9, 27)) * K, K * 0.82)
	draw_lines(ls, 0, 0, INK_DIM, PAPER_TH)
	at(o, BOOK_K)
	if S.D["deduce"][id].get("accuse", false):
		var b := Rect2(r.position.x + 7, r.end.y - 27, r.size.x - 14, 20)
		rr(b, 5, Color(INK, 0.75))
		txc(b.get_center().x, b.position.y + 5.5, "모른 채 넘어가기", PAPER, 7)
		hit(b, _ded_skip.bind(id))

func _wrap_hand(s: String, w: float) -> Array:
	var out: Array = [""]
	for q in s.split(" "):
		var t: String = q if out[-1] == "" else out[-1] + " " + q
		if tw(t, 13) > w and out[-1] != "":
			out.append(q)
		else:
			out[-1] = t
	return out

# 문 앞의 대화. 문이 닫혀 있으면 위는 인터폰 카메라(방 그림은 main.gd가 복도로 바꾼다), 아래는 글과 고를 말.
# 걸쇠를 건 채 문이 열렸으면 문틈이 보이고, 글은 자막처럼 그 위에 얹힌다.
const CAM_H := 140.0
var _talk_keys: Array = []    # 숫자 키로 고르는 것들
var cam_t := 0.0              # 카메라가 켜진 뒤 흐른 시간

func _draw_talk() -> void:
	var c: Dictionary = S.talk.get("cur", {})
	_talk_keys = []
	if c.is_empty():
		return
	hits.clear()
	if cam_on():
		_draw_cam()
	else:
		grad(Rect2(0, 96, 320, 50), Color(0, 0, 0, 0), Color(0, 0, 0, 0.86))
		fill(Rect2(0, 146, 320, 94), Color(0, 0, 0, 0.86))
	var src := c
	var list: Array = []    # [글, 하는 일, 켜짐]
	var q := ""
	if c.has("opts"):
		for i in S.talk_opts():
			list.append([String(c["opts"][i]["t"]), S.talk_opt.bind(i), false])
		# 바로 앞의 말을 왼쪽에 다시 보여 준다
		var pv: Dictionary = S.talk.get("prev", {})
		if pv.has("say"):
			src = pv
	elif c.has("show"):
		q = c["show"]["q"]
		for cid in S.show_left():
			list.append([String(S.D["clues"][cid]["name"]), S.talk_show.bind(cid), false])
		list.append(["그만 보여 주기", S.talk_show_done, false])
	elif c.has("pick"):
		q = c["pick"]["q"]
		var sel: Array = S.talk.get("sel", [])
		for id in c["pick"]["names"]:
			list.append([String(S.D["names"][id]), S.talk_pick.bind(id), id in sel])
		list.append(["이 사람들" if sel.size() else "잘 모르겠어요", S.talk_pick_done, false])
	# 왼쪽: 누가 무슨 말을 했나. 고를 것이 없으면 넓게
	var wide := list.is_empty()
	var who := ""
	var text := q
	var col := PANEL_T
	var wc := YELLOW
	if src.has("say"):
		who = src["say"]
		text = src["t"]
		if who == "소리":
			who = ""
			text = cc(text)
			col = C(25, 26, 27)
	elif src.has("me"):
		who = "초아"
		text = src["me"]
		wc = PINK
	elif src.has("think"):
		who = "초아"
		text = "(" + String(src["think"]) + ")"
		wc = PINK
		col = C(25, 25, 24)
	var k := 0.8 if wide else 0.7
	at(Vector2(12, 150), SM)
	tx(0, 0, who if who != "" or src.has("say") else "초아", wc, 11)
	at(Vector2(12, 160), k)
	draw_lines(wrapt(text, (290.0 if wide else 118.0) / k), 0, 0, col, TH["unni"], Rect2(), 0.6)
	at()
	if wide:
		hit(FULL, S.talk_next)
		_talk_keys = [S.talk_next]
		at(Vector2(304, 226), SM)
		tx(0, 0, "▼", Color(1, 1, 1, 0.45 + 0.35 * sin(clock * 4.0)), 7)
		at()
		return
	# 오른쪽: 번호를 붙인 줄들. 많으면 두 줄로 세운다
	var two := list.size() > 9
	var colw := 83.0 if two else 170.0
	var per := ceili(list.size() / 2.0) if two else list.size()
	var x0 := 140.0
	var wr: Array = list.map(func(o): return wrapt(o[0], (colw - 14) / SM))
	var need := 0.0
	for w in wr.slice(0, per):
		need += w.size() * 8.0 + 4.0
	var padv := clampf(4.0 - maxf(0.0, need - 88.0) / per, 1.0, 4.0)
	var mp := get_viewport().get_mouse_position()
	var y := 148.0
	for i in list.size():
		if two and i == per:
			y = 148.0
			x0 = 226.0
		var h: float = wr[i].size() * 8.0 + padv
		var r := Rect2(x0, y, colw, h)
		var on: bool = r.has_point(mp)
		if on or list[i][2]:
			dr(r, Color(YELLOW, 0.2) if list[i][2] else Color(1, 1, 1, 0.09))
			dr(Rect2(x0, y, 0.9, h), YELLOW)
		dr(Rect2(x0, y + h, colw, 0.25), Color(1, 1, 1, 0.16))
		at(Vector2(x0 + 4, y + padv / 2), SM)
		if i < 9:
			tx(0, 1.6, str(i + 1), YELLOW if on or list[i][2] else C(15, 17, 18), 7)
		draw_lines(wr[i], 14, 0, Color.WHITE if on or list[i][2] else C(27, 28, 28), TH["unni"])
		if rec_on and wr[i].size() > 1:
			rec.append([r, list[i][0], 1])
		at()
		hit(r, list[i][1])
		_talk_keys.append(list[i][1])
		y += h

# 카메라 화면 위의 표시들
func _draw_cam() -> void:
	fill(Rect2(0, CAM_H, 320, 240 - CAM_H), H("070908"))
	dr(Rect2(0, CAM_H, 320, 0.4), Color(1, 1, 1, 0.2))
	for q in [[7, 7, 1, 1], [313, 7, -1, 1], [7, 133, 1, -1], [313, 133, -1, -1]]:
		dr(Rect2(minf(q[0], q[0] + q[2] * 10), q[1] - 0.25, 10, 0.5), Color(1, 1, 1, 0.75))
		dr(Rect2(q[0] - 0.25, minf(q[1], q[1] + q[3] * 10), 0.5, 10), Color(1, 1, 1, 0.75))
	at(Vector2(14, 12), 0.72)
	tx(0, 0, "%s:%02d" % [Story.hm(S.talk_now()), int(clock) % 60], Color(0.93, 0.97, 0.94), 9, 0.8)
	at(Vector2(306, 13), SM)
	tx(-tw("문 앞 카메라"), 0, "문 앞 카메라", Color(0.93, 0.97, 0.94), 9, 0.8)
	if int(clock * 1.4) % 2 == 0:
		rr(Rect2(-tw("문 앞 카메라") - 11, 3, 6, 6), 3, RED)
	at()

# 대화 중의 키: 숫자로 고르고, E나 스페이스나 엔터로 넘긴다
func talk_key(ev: InputEventKey) -> void:
	var i := ev.unicode - 49
	if _talk_keys.size() == 1 and _talk_keys[0] == S.talk_next:
		if ev.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			S.talk_next()
	elif i >= 0 and i < mini(9, _talk_keys.size()):
		(_talk_keys[i] as Callable).call()
	queue_redraw()

# ---------- 버튼이 하는 일 ----------
func _on_thought(_t: String) -> void:
	thought_until = clock + 7.0
	queue_redraw()

# 문밖의 기척은 귀로 듣는다. 글로 먼저 알려 주면 무섭지 않다
const UNSAID := ["발소리", "노크", "문고리", "차가 멈춘다", "찰칵"]

func _on_heard(t: String) -> void:
	if not captions:
		for w in UNSAID:
			if t.contains(w):
				return
	sound = {"t": cc(t), "until": clock + 6.0}
	queue_redraw()

# 소리는 괄호에, 들리는 말은 따옴표에: (문밖에서) "초아 씨"
static func cc(t: String) -> String:
	var q := t.find("\"")
	if q < 0 or not t.ends_with("\""):
		return "(" + t + ")"
	return "(" + t.substr(0, q).strip_edges().trim_suffix(".") + ") " + t.substr(q)

func _sound_on() -> bool:
	return not sound.is_empty() and clock < sound["until"]

func _photo(i: int) -> void:
	var p: Dictionary = S.D["photos"][i]
	if p.get("lock", false) and S.flags.has("act3") and not S.album_open():
		_pad_open("album")
		return
	S.photo_tap(i)

# ---------- 언니 계정에서 온 전화 (초아 폰) ----------
func _on_chapter(n: int) -> void:
	chap_n = n
	chap_at = clock + 0.6
	_task_show = 0.0
	_task_t = "-"

func _on_rang() -> void:
	banner = {"phone": "choa", "chat": "voice", "who": "언니", "text": "음성 전화가 왔습니다", "until": clock + Voice.RING + 3.0}
	queue_redraw()

var _loud := 0.0              # 전화 너머에서 소리가 나는 동안 (이때까지 물결이 움직인다)

func _on_voiced(t: String, snd: String) -> void:
	_loud = clock + 3.2 if snd != "" and snd != "hangup" else 0.0
	if t != "":
		sound = {"t": "(" + t + ")", "until": clock + 6.0}
	queue_redraw()

func _call_time() -> String:
	var n := int(float(S.voice.get("t", 0.0)))
	return "%d:%02d" % [n / 60, n % 60]

# 초아 폰을 들고 있지 않을 때: 전화가 이어져 있다는 표시
func _call_pill(right: float, y: float) -> void:
	if S.voice.get("st", "") != "on":
		return
	var s := "언니와 통화 중  " + _call_time()
	var w := tw(s, 7) * SM + 14
	dr(Rect2(right - w, y, w, 12), Color(H("1f5a44"), 0.94))
	rr(Rect2(right - w + 4, y + 4.6, 3, 3), 1, H("7be0ae") if fmod(clock, 1.2) < 0.7 else H("3f8f6c"))
	at(Vector2(right - w + 10, y + 3.4), SM)
	tx(0, 0, s, Color.WHITE, 7)
	at()

func _v_voice(sy: float) -> void:
	var v: Dictionary = S.voice
	var on: bool = v["st"] == "on"
	var mid := SX + SW / 2
	fill(Rect2(SX, sy, SW + 1, SB - sy), H("14161c"))
	grad(Rect2(SX, sy, SW + 1, SB - sy), H("1b1f29"), H("0c0d11"))
	txc(mid, sy + 40, "말풍선 음성 통화", C(18, 19, 21), 7)
	if not on:
		var u := fmod(clock * 0.7, 1.0)
		rr(Rect2(mid - 27 - u * 14, sy + 68 - u * 14, 54 + u * 28, 54 + u * 28), 41, Color(1, 1, 1, 0.09 * (1.0 - u)))
	rr(Rect2(mid - 27, sy + 68, 54, 54), 27, H("5f7da6"))
	_big(mid, sy + 82, "언", Color.WHITE, 1.0)
	txc(mid, sy + 134, "언니", Color.WHITE, 12)
	txc(mid, sy + 152, _call_time() if on else "전화가 왔습니다", C(21, 22, 24), 9)
	if on:
		# 들려오는 소리의 크기. 거의 가만히 있다가 무슨 소리가 나면 움직인다
		var loud := 0.0 if v.get("mute", false) else (1.0 if clock < _loud else 0.08)
		for i in 27:
			var h := 1.2 + loud * 15.0 * absf(sin(clock * (3.0 + i % 5) + i * 1.7)) * (1.0 - absf(i - 13) / 15.0)
			rr(Rect2(mid - 54 + i * 4, sy + 186 - h / 2, 2, h), 1, Color(1, 1, 1, 0.55))
	var opts: Array = v["opts"]
	if opts.size():
		var y := SB - 66.0 - opts.size() * 29.0
		for i in opts.size():
			var r := Rect2(SX + 12, y, SW - 24, 24)
			rr(r, 9, H("2c313d"))
			txc(mid, y + 6, String(opts[i]["t"]), Color.WHITE)
			hit(r, _call_pick.bind(i))
			y += 29
	var by := SB - 54.0
	if on:
		_call_btn(mid, by, RED, "끊기", _call_hang)
	else:
		_call_btn(mid - 42, by, RED, "거절", _call_hang)
		_call_btn(mid + 42, by, H("2fa36b"), "받기", _call_answer)
		_glow(Rect2(mid + 42 - 19, by - 3, 38, 38), 19)

func _call_btn(cx: float, y: float, c: Color, t: String, cb: Callable) -> void:
	rr(Rect2(cx - 16, y, 32, 32), 16, c)
	icon(IC_CALL, cx - 8, y + 8, Color.WHITE)
	txc(cx, y + 36, t, C(24, 25, 26), 7)
	hit(Rect2(cx - 22, y - 4, 44, 52), cb)

func _call_answer() -> void:
	banner = {}
	Voice.answer(S)

func _call_hang() -> void:
	banner = {}
	Voice.hangup(S)

func _call_pick(i: int) -> void:
	Voice.pick(S, i)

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
	fill(Rect2(SX, sy + BAR, SW + 1, SB - sy - BAR), H("0d1019"))
	hits.clear()   # 번호 칸이 떠 있는 동안 다른 곳은 누를 수 없다
	var mid := SX + SW / 2
	txc(mid, sy + 52, "잠금 번호" if pad["for"] == "lock" else "'자료' 앨범 잠금 번호", C(28, 29, 30), 11)
	var n := String(pad["in"]).length()
	for i in 4:
		rr(Rect2(mid - 34 + i * 20, sy + 82, 8, 8), 4, Color.WHITE if i < n else Color(0, 0, 0, 0), 1, C(20, 21, 23))
	if String(pad["msg"]) != "":
		txc(mid, sy + 102, pad["msg"], H("ff7a72"), 7)
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "취소", "0", "지움"]
	for i in keys.size():
		var cx := mid + (i % 3 - 1) * 54
		var cy := sy + 146 + int(i / 3) * 50
		var k: String = keys[i]
		if k.length() == 1:
			rr(Rect2(cx - 20, cy - 20, 40, 40), 20, H("262a38"))
			_big(cx, cy - 10.5, k, Color.WHITE, 0.7)
			hit(Rect2(cx - 23, cy - 23, 46, 46), _pad_digit.bind(k))
		else:
			txc(cx, cy - 6, k, C(24, 25, 27))
			hit(Rect2(cx - 23, cy - 23, 46, 46), _pad_close if k == "취소" else _pad_del)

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
	S.ded_answer(id, i)
	ded_name = -1
	_ded_down = true

func _ded_name(i: int) -> void:
	ded_name = i

func _ded_clue(id: String, c: String) -> void:
	S.ded_pick(id, c)
	_ded_down = true

func _ded_skip(id: String) -> void:
	S.ded_skip(id)
	_ded_down = true

func _on_flash(t: String) -> void:
	toast = {"t": t, "until": clock + 3.5}
	queue_redraw()

func _open_book() -> void:
	book = true
	if S.solved(ded_at):
		ded_at = ""
	for w in S.guide.get("at", []):      # 할 일이 수첩에 있으면 그 쪽을 펼친다
		if w.has("book"):
			book_tab = int(w["book"])
			ded_at = String(S.guide.get("ded", ded_at))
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
	if chat == "voice":
		chat = ""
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
	elif up == "choa" and not S.voice.is_empty():
		down()                   # 전화 화면: 끊지 않고 폰만 내린다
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
	if not blocking():
		for it in hud_items():
			if (it[2] as Rect2).has_point(p):
				return it[0]
	return ""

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
const LAP_K := 0.72
const LAP := Rect2(32, 22, 380, 258)     # 화면 (노트북 좌표: 전체 444×333)

func open_laptop() -> void:
	if S.flags.has("gave_laptop"):
		S.say("노트북은 도겸이 가져가고 없어.")
		return
	if up != "":
		down()
	book = false
	laptop = true
	lap_in = ""
	lap_send = false
	if not S.seen_think.has("laptop_look"):
		S.seen_think["laptop_look"] = true
		S.say("언니 노트북. 뚜껑에 포스트잇이 두 장 붙어 있네.")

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
	fill(FULL, Color(0.01, 0.012, 0.02, 0.88))
	at(Vector2.ZERO, LAP_K)
	# 몸체: 화면 테두리와 아래 키보드 판
	rr(LAP.grow(9), 12, H("15161a"), 1, H("3b3d44"))
	rr(Rect2(10, 290, 424, 60), 8, H("8f9196"))
	rr(Rect2(180, 290, 84, 6), 3, H("6d6f75"))
	if S.lap["open"]:
		_lap_desktop()
	else:
		_lap_lock()
	at()
	var kw := _keycap(12, 228, "우클릭", 0.9)
	at(Vector2(15 + kw, 228.8), SM)
	tx(0, 0, "닫기", Color.WHITE)
	at()
	hit(Rect2(8, 225, kw + 28, 15), close_laptop)
	# 아래: 지금 생각 (노트북을 보는 동안에도)
	if clock < thought_until and S.thoughts.size():
		var lines := wrapt(String(S.thoughts[-1]["t"]), 330).slice(0, 2)
		var h := lines.size() * 9.4 + 5
		rr(Rect2(62, 236 - h, 246, h), 4, Color(PANEL, 0.94))
		at(Vector2(185 - wrap_w(lines) * 0.36, 238.5 - h), 0.72)
		draw_lines(lines, 0, 0, PANEL_T, TH["unni"])
		at()

func _lap_lock() -> void:
	var L: Dictionary = S.D["laptop"]
	fill(LAP, H("2a2440"))
	grad(LAP, H("231f3a"), H("5a3f5e"))
	var cx := LAP.position.x + LAP.size.x / 2
	rr(Rect2(cx - 19, 70, 38, 38), 19, C(24, 20, 16))
	tx(cx - tw("초롱", 9) / 2, 83.5, "초롱", C(8, 6, 6))
	tx(cx - tw("한초롱", 11) / 2, 114, "한초롱", C(30, 30, 30), 11)
	var fr := Rect2(cx - 66, 138, 132, 20)
	rr(fr, 4, C(26, 26, 28))
	var dots := "●".repeat(lap_in.length())
	if S.lap_locked():
		var left := int(ceilf((float(S.lap["lock"]) - S.t) / 60.0))
		tx(fr.position.x + 6, fr.position.y + 5, "%d분 뒤에 다시" % left, C(14, 14, 15))
	else:
		tx(fr.position.x + 6, fr.position.y + 5, dots, C(4, 4, 6))
		if int(clock * 2) % 2 == 0:
			fill(Rect2(fr.position.x + 7 + tw(dots), fr.position.y + 5, 1, 10), C(4, 4, 6))
	tx(fr.end.x - 11, fr.position.y + 6, "A", C(12, 12, 14), 7)
	hit(Rect2(fr.end.x + 4, fr.position.y, 20, 20), _lap_enter)
	rr(Rect2(fr.end.x + 4, fr.position.y, 20, 20), 10, C(20, 20, 22))
	tx(fr.end.x + 9, fr.position.y + 5, "→", C(4, 4, 6))
	var hint := "힌트: " + String(L["hint"])
	tx(cx - tw(hint) / 2, 170, hint, C(26, 24, 28))
	var msg: String = S.lap["msg"]
	if msg != "":
		tx(cx - tw(msg) / 2, 188, msg, C(30, 18, 16))
	var ks := "키보드로 입력하고 Enter"
	tx(cx - tw(ks, 7) / 2, 260, ks, C(23, 21, 25), 7)

func _lap_desktop() -> void:
	var L: Dictionary = S.D["laptop"]
	fill(LAP, H("20303f"))
	grad(LAP, H("1d2b3b"), H("41566a"))
	# 메뉴 줄
	fill(Rect2(LAP.position.x, LAP.position.y, LAP.size.x, 13), C(28, 28, 29))
	tx(LAP.position.x + 5, LAP.position.y + 2.5, "파일   편집   보기", C(4, 4, 5), 7)
	tx(LAP.end.x - 5 - tw(S.now(), 7), LAP.position.y + 2.5, S.now(), C(4, 4, 5), 7)
	# '정리' 폴더 창
	var wr := Rect2(LAP.position.x + 6, LAP.position.y + 20, LAP.size.x - 12, LAP.size.y - 27)
	rr(wr, 7, C(28, 28, 29))
	rr(Rect2(wr.position.x, wr.position.y, wr.size.x, 16), 7, C(23, 23, 24))
	tx(wr.position.x + 5, wr.position.y + 4, "정리", C(4, 4, 5), 7)
	var lx := wr.position.x + 4
	var ly := wr.position.y + 22
	var files: Array = L["files"]
	for f in files:
		var on: bool = lap_sel == f["id"]
		var r := Rect2(lx, ly, 130, 18)
		if on:
			rr(r, 4, C(8, 14, 26))
		fill(Rect2(lx + 3, ly + 4.5, 7, 9), C(26, 26, 28) if on else C(18, 18, 20))
		fill(Rect2(lx + 3, ly + 4.5, 7, 2), C(8, 14, 26) if not on else C(30, 30, 30))
		tx(lx + 14, ly + 5, clip(String(f["name"]), 106, 7), Color.WHITE if on else C(4, 4, 5), 7)
		if not S.lap["seen"].has(f["id"]):
			fill(Rect2(lx + 122, ly + 7, 4, 4), C(28, 8, 6))
		hit(r, _lap_pick.bind(String(f["id"])))
		ly += 20
	# 오른쪽: 고른 파일 미리보기
	var pv := Rect2(wr.position.x + 140, wr.position.y + 22, wr.size.x - 146, wr.size.y - 54)
	fill(pv, C(31, 31, 31))
	frame(pv, C(20, 20, 21))
	if lap_sel == "":
		tx(pv.position.x + 6, pv.position.y + 6, "파일을 고르면 여기에 나옵니다", C(14, 14, 15), 7)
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
	var by := wr.end.y - 26
	if lap_send:
		var targets := S.evidence_targets()
		var x := wr.position.x + 6
		tx(x, by + 5.5, "받는 사람:", C(8, 8, 10), 7)
		x += 46
		if targets.is_empty():
			tx(x, by + 5.5, "메일 주소를 아는 사람이 없습니다", C(16, 8, 6), 7)
		for tg in targets:
			var sent: bool = S.flags.has("evidence_" + String(tg[0]))
			var lab: String = String(tg[1]) + (" (보냄)" if sent else "")
			var w := tw(lab) + 12
			var rr2 := Rect2(x, by, w, 20)
			rr(rr2, 4, C(12, 12, 14) if sent else C(8, 14, 26))
			tx(x + 6, by + 4.5, lab, Color.WHITE)
			if not sent:
				hit(rr2, _lap_mail.bind(String(tg[0])))
			x += w + 4
	else:
		var br := Rect2(wr.position.x + 6, by, 118, 20)
		rr(br, 4, C(8, 14, 26))
		tx(br.position.x + 59 - tw("자료 보내기 (메일)") / 2, by + 4.5, "자료 보내기 (메일)", Color.WHITE)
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
	var w := 360.0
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
		who = "초아"
		text = "(" + String(st["think"]) + ")"
		col = C(22, 22, 20)
	if text != "":
		var ls := wrapt(text, w)
		var h := ls.size() * LH + (14.0 if who != "" else 0.0) + 6
		if not h_only:
			if who != "":
				tx(42, y, who, YELLOW if st.has("say") else C(31, 22, 22), 7)
			draw_lines(ls, 42, y + (12.0 if who != "" else 0.0), col, TH["unni"])
		return h
	if st.has("msg") or st.has("sms") or st.has("mom"):
		var mine: bool = st.has("mom")
		var body: String = st.get("msg", st.get("sms", st.get("mom", "")))
		var lab: String = "언니" if st.has("msg") else (String(st.get("who", "")) + " (문자)" if st.has("sms") else "엄마에게")
		var ls2 := wrapt(body, BUB_W + 40)
		var bw := wrap_w(ls2) + PAD_X * 2
		var bh := ls2.size() * LH + PAD_Y * 2
		if not h_only:
			var th: Dictionary = TH["choa"] if not st.has("sms") else TH["unni"]
			tx(42, y, lab, C(16, 17, 18), 7)
			var bx := 402.0 - bw if mine else 42.0
			rr(Rect2(bx, y + 11, bw, bh), 9, th["me"] if mine else th["them"])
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
			tx(42, y, String(st["call"]) + "한테서 전화가 온다", C(24, 25, 26))
			var r := Rect2(172, y + 16, 100, 24)
			rr(r, 8, C(6, 20, 10))
			tx(222 - tw("받기") / 2, y + 22, "받기", Color.WHITE)
			if fresh:
				hit(r, S.ending_next)
		return 44.0
	if st.has("mirror"):
		if not h_only:
			# 두 개의 시계가 나란히 떠 있다가 겹쳐진다
			var k := clampf((clock - _end_clock) / 3.0, 0.0, 1.0) if fresh else 1.0
			var gap := 70.0 * (1.0 - k)
			tx(222 - gap - tw("06:52", 24) / 2, y + 4, "06:52", Color(1, 0.86, 0.86, 0.6 + 0.4 * (1.0 - k)), 24)
			tx(222 + gap - tw("06:52", 24) / 2, y + 4, "06:52", Color(0.86, 0.9, 1, 0.6 + 0.4 * (1.0 - k)), 24)
			if k < 1.0:
				tx(222 - gap - tw("초아", 7) / 2, y + 30, "초아", C(18, 18, 18), 7)
				tx(222 + gap - tw("언니", 7) / 2, y + 30, "언니", C(18, 18, 18), 7)
		return 44.0
	return 0.0

func _draw_ending() -> void:
	hits.clear()
	var E: Dictionary = S.ending
	fill(FULL, H("08090c"))
	at(Vector2.ZERO, 0.72)
	var page := int(E["page"])
	if page == 0:
		var i := int(E["i"])
		if _end_seen != i:
			_end_seen = i
			_end_clock = clock
		var steps: Array = E["steps"]
		# 아래에서 위로 쌓는다: 맨 아래가 지금 단계
		var y := 306.0
		var k := i
		while k >= 0 and y > 12:
			var h := _end_block(steps[k], true, 0, k == i)
			y -= h
			if y < 8 and k != i:
				break
			_end_block(steps[k], false, y, k == i)
			k -= 1
		fill(Rect2(0, 0, 444, 14), H("08090c"))
		if not steps[i].has("call"):
			hit(Rect2(0, 0, 444, 334), S.ending_next)
			if int(clock * 2) % 2 == 0:
				tx(412, 316, "▼", C(20, 22, 24), 7)
		return
	tx(42, 30, "엔딩", C(16, 16, 16), 7)
	tx(42, 42, String(E["title"]), C(30, 30, 29), 24)
	var y2 := 86.0
	if page == 1:
		# 한 쪽에 들어가는 만큼만, 나머지는 다음 쪽
		var epi: Array = E["epi"]
		_epi_more = -1
		for k in range(_epi_at, epi.size()):
			var ls := wrapt(String(epi[k]["t"]), 360)
			if y2 + ls.size() * LH > 306 and k > _epi_at:
				_epi_more = k
				break
			draw_lines(ls, 42, y2, PANEL_T, TH["unni"])
			y2 += ls.size() * LH + 3
		hit(Rect2(0, 0, 444, 334), _epi_next)
		if int(clock * 2) % 2 == 0:
			tx(412, 316, "▼", C(20, 22, 24), 7)
		return
	var R: Dictionary = S.record()
	if String(E["hint"]) != "":
		tx(42, y2, "힌트", C(16, 16, 16), 7)
		y2 += 11
		var hl := wrapt(String(E["hint"]), 360)
		draw_lines(hl, 42, y2, YELLOW, TH["unni"])
		y2 += hl.size() * LH + 8
	tx(42, y2, "모은 말투  %d / %d" % [R["got"], R["all"]], PANEL_T)
	y2 += 18
	tx(42, y2, "추리", C(16, 16, 16), 7)
	y2 += 11
	for d in R["ded"]:
		var at: int = d[1]
		var res := ("%02d:%02d에 풀었음, %d번 틀림" % [at / 60, at % 60, d[2]]) if at >= 0 else "못 풀었음"
		tx(42, y2, clip(String(d[0]).split(" (")[0], 250, 7), C(22, 22, 21), 7)
		tx(402 - tw(res, 7), y2, res, PANEL_T if at >= 0 else C(16, 14, 13), 7)
		y2 += 11
	# 도움 받을 곳 (출시 전에 다시 확인)
	var help := "도움이 필요하다면   긴급신고 112   실종신고 182   공익신고 상담 1398"
	tx(222 - tw(help, 7) / 2, 274, help, C(16, 17, 18), 7)
	# 여기까지 봤으면 '이어 하기'는 지운다. 다른 결말은 시각을 골라 다시 본다
	if saved_hm != "":
		saved_hm = ""
		Save.erase("auto")
		slots = Save.list()
	var bs: Array = [["처음부터 다시", _restart]]
	if _marks().size():
		bs.append(["시각 골라 다시", _restart_marks])
	for i in bs.size():
		var r := Rect2(222 - bs.size() * 63 + i * 126 + 3, 292, 120, 24)
		rr(r, 8, C(8, 10, 14))
		tx(r.get_center().x - tw(bs[i][0]) / 2, 298, bs[i][0], Color.WHITE)
		hit(r, bs[i][1])

func _restart() -> void:
	saving.emit()
	get_tree().reload_current_scene()

func _restart_marks() -> void:
	Save.page = 2
	_restart()

# ---------- 시작 화면 ----------
# 불 꺼진 언니 방에서 책상 위 휴대폰만 이따금 켜진다 (방은 main.gd가 뒤에 그린다)
const T_LOOP := 13.0

func title_glow() -> float:
	var t := fmod(clock + 1.4, T_LOOP)
	return smoothstep(2.4, 2.6, t) * (1.0 - smoothstep(8.6, 9.6, t))

# 큰 '1': 메신저의 안 읽은 표시. 글자 높이는 11k
func _one(cx: float, cy: float, k: float, c: Color) -> void:
	at(Vector2(cx, cy), 11.0 * k / 9.1)
	txc(0, -6.45, "1", c, 12)
	at()

func _btn(r: Rect2, s: String, cb: Callable, main := false) -> void:
	var on := r.has_point(get_viewport().get_mouse_position())
	rr(r, 4, YELLOW if on else (Color(1, 1, 1, 0.1) if main else Color(1, 1, 1, 0.03)))
	at(Vector2(r.position.x + 9, r.get_center().y - 4.6), 0.78)
	tx(0, 0, s, H("1b1706") if on else Color(1, 1, 1, 0.92))
	at()
	hit(r, cb)

func _draw_title() -> void:
	# 왼쪽을 어둡게 눌러 글자 자리를 만든다
	grad(Rect2(0, 0, 210, 240), Color(0, 0, 0.01, 0.92), Color(0, 0, 0.01, 0.0), true)
	grad(Rect2(0, 150, 320, 90), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.7))
	if title_page == 1:
		_draw_title_mode()
		return
	if title_page == 2:
		_draw_title_marks()
		return
	var menu: Array = []
	if slots.has("auto"):
		menu.append(["이어 하기", loading.emit.bind("auto"), slots["auto"]["hm"]])
	menu.append(["처음부터" if slots.has("auto") else "시작", _title_next, ""])
	if _marks().size():
		menu.append(["시각 고르기", _title_marks, ""])
	menu.append(["끝내기", _quit, ""])
	var up_by := maxf(0.0, menu.size() - 2) * 9.0   # 줄이 늘면 제목을 올린다
	_one(47, 78 - up_by, 5.6, YELLOW)
	at(Vector2(23, 120 - up_by), 0.9)
	tx(0, 0, "언니가 나에게", C(29, 30, 30), 9)
	tx(0, 15, "메시지를 보냈다", C(29, 30, 30), 9)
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
		var dots := ".".repeat(1 + int(t * 2.5) % 3)
		at(Vector2(232, 150), 0.72)
		tx_out(0, 0, "언니", C(20, 22, 25), 7)
		tx_out(0, 12, "입력 중" + dots, C(29, 30, 31), 9)
		at()
	at(Vector2(23, 227), SM)
	tx(0, 0, "이어폰이나 헤드폰을 권합니다", C(16, 17, 19), 7)
	at()

func _draw_title_mode() -> void:
	fill(FULL, Color(0, 0, 0.01, 0.74))
	at(Vector2(56, 34), 0.9)
	tx(0, 0, "시작하기 전에", Color.WHITE, 12)
	var ls := wrapt("실종과 감금, 직장 내 비리를 다룹니다. 폭력 장면은 나오지 않고, 갑자기 튀어나와서 놀라게 하는 연출도 없습니다.", 270)
	at(Vector2(56, 54), 0.76)
	draw_lines(ls, 0, 0, C(22, 23, 25), TH["unni"])
	at()
	var y := 54.0 + ls.size() * LH * 0.76 + 12
	for m in [["story", "이야기 모드", "막히면 초아가 혼잣말로 힌트를 줍니다. 처음이라면 추천합니다"], ["basic", "기본 모드", "힌트가 거의 없습니다. 직접 알아내야 합니다"]]:
		var on: bool = title_mode == m[0]
		var r := Rect2(56, y, 208, 30)
		rr(r, 5, Color(1, 1, 1, 0.1) if on else Color(1, 1, 1, 0.03))
		at(Vector2(66, y + 6), 0.76)
		tx(0, 0, m[1], YELLOW if on else C(20, 21, 23), 11)
		tx(0, 14, m[2], C(23, 24, 26) if on else C(15, 16, 18), 7)
		at()
		hit(r, _title_pick.bind(m[0]))
		y += 34
	y += 8
	_btn(Rect2(56, y, 70, 17), "시작하기", _title_start.bind(false), true)
	if seen_pro:
		_btn(Rect2(131, y, 92, 17), "프롤로그 건너뛰기", _title_start.bind(true), true)
	_btn(Rect2(228, y, 36, 17), "뒤로", back)
	if slots.has("auto"):
		at(Vector2(56, y + 23), SM)
		tx(0, 0, "새로 시작하면 %s까지 한 기록은 지워집니다." % slots["auto"]["hm"], C(21, 21, 22), 7)
		at()

# 다시 시작할 시각: 그 시각을 지날 때 저절로 남긴 저장
const MARK_NOTE := {"t2": "사람들에게 답장하기 전", "t3": "문자로 도움을 청하기 전", "t4": "언니가 있는 곳을 찾기 전"}

func _marks() -> Array:
	return Save.MARKS.keys().filter(func(k): return slots.has(k))

func _title_marks() -> void:
	title_page = 2

func _draw_title_marks() -> void:
	fill(FULL, Color(0, 0, 0.01, 0.74))
	at(Vector2(56, 40), 0.9)
	tx(0, 0, "어느 시각부터 다시 할까요?", Color.WHITE, 12)
	at()
	var y := 66.0
	for k in _marks():
		var r := Rect2(56, y, 208, 30)
		var on := r.has_point(get_viewport().get_mouse_position())
		rr(r, 5, Color(1, 1, 1, 0.14) if on else Color(1, 1, 1, 0.05))
		at(Vector2(66, y + 6), 0.76)
		tx(0, 0, Story.spoken(Story.sec(slots[k]["hm"])), YELLOW if on else Color.WHITE, 11)
		tx(0, 14, MARK_NOTE[k], C(22, 23, 25), 7)
		at(Vector2(258, y + 7), SM)
		var day := String(slots[k]["day"])
		var ds := "%d월 %d일 %s" % [int(day.substr(5, 2)), int(day.substr(8, 2)), day.substr(11, 5)]
		tx(-tw(ds, 7), 0, ds, C(16, 17, 19), 7)
		var ms := "이야기 모드" if slots[k]["mode"] == "story" else "기본 모드"
		tx(-tw(ms, 7), 14, ms, C(16, 17, 19), 7)
		at()
		hit(r, loading.emit.bind(k))
		y += 34
	_btn(Rect2(56, y + 8, 36, 17), "뒤로", back)

# 저장을 읽지 못했다
func load_failed() -> void:
	slots = Save.list()
	toast = {"t": "저장한 파일을 읽을 수 없습니다", "until": clock + 4.0}

# 저장한 자리의 화면으로 (휴대폰은 내려놓은 채로)
func restore(u: Dictionary) -> void:
	have_unni = u["have_unni"]
	unlocked = u["unlocked"]
	nav["unni"]["view"] = "home" if unlocked else "lock"
	nav["choa"]["view"] = "chats"
	saved_hm = S.now()
	thought_until = 0.0
	banner = {}
	sound = {}
	prompt = {}
	_task_t = ""

func _title_next() -> void:
	title_page = 1

func _title_pick(m: String) -> void:
	title_mode = m

const SETTINGS := "user://settings.cfg"

func load_settings() -> void:
	slots = Save.list()
	title_page = Save.page if _marks().size() else 0
	Save.page = 0
	var cf := ConfigFile.new()
	if cf.load(SETTINGS) == OK:
		sens = clampf(float(cf.get_value("mouse", "sens", 1.0)), 0.2, 3.0)
		captions = bool(cf.get_value("sound", "captions", false))
		seen_pro = bool(cf.get_value("game", "prologue", false))

func _set_sens(d: float) -> void:
	sens = clampf(snappedf(sens + d, 0.1), 0.2, 3.0)
	_save_settings()

func _set_captions() -> void:
	captions = not captions
	_save_settings()

func save_seen() -> void:
	if not seen_pro:
		seen_pro = true
		_save_settings()

func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("mouse", "sens", sens)
	cf.set_value("sound", "captions", captions)
	cf.set_value("game", "prologue", seen_pro)
	cf.save(SETTINGS)

func _draw_pause() -> void:
	hits.clear()
	fill(FULL, Color(0.01, 0.012, 0.02, 0.9))
	at(Vector2(90, 28), 1.0)
	tx(0, 0, "잠깐 멈춤", Color.WHITE, 12)
	at(Vector2(90, 44), SM)
	tx(0, 0, "프롤로그가 끝나면 자동으로 저장됩니다" if S.pro != "" else ("%s까지 저장했습니다" % saved_hm if saved_hm != "" else "아직 저장하지 않았습니다"), C(20, 21, 23), 7)
	at()
	_btn(Rect2(90, 58, 140, 18), "계속하기", back, true)
	at(Vector2(90, 86), 0.76)
	tx(0, 0, "마우스 빠르기  %.1f" % sens, C(26, 27, 29))
	tx(0, 25, "문밖 소리 자막", C(26, 27, 29))
	at()
	_btn(Rect2(158, 82, 34, 16), "느리게", _set_sens.bind(-0.1), true)
	_btn(Rect2(196, 82, 34, 16), "빠르게", _set_sens.bind(0.1), true)
	_btn(Rect2(158, 101, 72, 16), "켜짐" if captions else "꺼짐", _set_captions, true)
	var keys := [["W A S D", "걷기"], ["마우스", "둘러보기"], ["클릭, E", "보기, 집기"], ["오른쪽 클릭", "뒤로"], ["Tab / Q / N", "언니 폰 / 초아 폰 / 수첩"], ["T", "시간 빨리"], ["F11", "전체 화면"]]
	at(Vector2(90, 124), 0.72)
	for i in keys.size():
		tx(0, i * 15.0, keys[i][0], YELLOW)
		tx(76, i * 15.0, keys[i][1], C(24, 25, 27))
	at()
	var x := 90.0
	if S.pro != "":
		_btn(Rect2(x, 204, 92, 17), "프롤로그 건너뛰기", _skip, true)
		x += 97
	else:
		_btn(Rect2(x, 204, 72, 17), "저장하고 끝내기", _quit, true)
		x += 76
	_btn(Rect2(x, 204, 64, 17), "처음 화면으로", _restart)
	if S.pro != "":
		_btn(Rect2(x + 68, 204, 42, 17), "끝내기", _quit)

func _quit() -> void:
	if not title:
		saving.emit()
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
		at(Vector2(160, 114 + (i - (ls.size() - 1) / 2.0) * 18), 0.86)
		txc(0, 0, ls[i], col)
		at()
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
		_one(lerpf(268, 160, e), lerpf(83, 96, e), lerpf(0.6, 9.0, e), Color(YELLOW, out))
		var sub := "언니가 나에게 메시지를 보냈다"
		at(Vector2(160, 166), 0.9)
		txc(0, 0, sub, Color(0.9, 0.9, 0.88, smoothstep(1.5, 2.4, t) * out))
		at()
		return
	var a := smoothstep(0.0, 0.8, t) if p == 0 else 1.0
	# 언니 휴대폰: 까맣다
	var lit := p == 3
	var body := func(x: float, ph: String, dim: bool, glass: Color):
		at(Vector2(x, 28), 0.25)
		rr(Rect2(-2, -2, 308, 612), 42, Color(TH[ph]["edge"], 1.0).darkened(0.55 if dim else 0.0))
		rr(Rect2(0, 0, 304, 608), 40, Color(TH[ph]["body"], 1.0).darkened(0.6 if dim else 0.0))
		rr(Rect2(13, 13, 278, 582), 29, glass)
		rr(Rect2(114, 24, 76, 20), 10, Color(0, 0, 0, 1))
		at()
	body.call(44.0, "unni", not lit, H("050608"))
	for i in 3:
		at(Vector2(52, 44), 1.0)
		dr(Rect2(i * 9, i * 13, 14, 0.5), Color(1, 1, 1, 0.07 if lit else 0.03))   # 까만 유리에 비친 빛
	at(Vector2(82, 186), 0.7)
	txc(0, 0, "언니 휴대폰", Color(0.85, 0.87, 0.9, a) if lit else Color(0.45, 0.46, 0.5, a))
	# 초아 휴대폰
	var on := p >= 1
	var shake := (0.8 if int(clock * 24) % 2 == 0 else -0.8) if p == 2 and t < 0.5 else 0.0
	body.call(200.0 + shake, "choa", not on, H("131826") if on else H("050608"))
	at(Vector2(238, 186), 0.7)
	txc(0, 0, "내 휴대폰", Color(0.85, 0.87, 0.9, a) if on and not lit else Color(0.45, 0.46, 0.5, a))
	at()
	if on:
		at(Vector2(238 + shake, 50), 0.62)
		txc(0, 0, "01:06", Color.WHITE, 24)
		at(Vector2(206 + shake, 84), SM)
		rr(Rect2(0, 0, 103, 26 if p == 1 else 60), 9, Color(0.97, 0.95, 0.91))
		tx(9, 8, "언니", H("8a7f70"), 7)
		if p == 1:
			tx(32, 8, "입력 중" + ".".repeat(1 + int(t * 3) % 3), H("8a7f70"), 7)
		else:
			draw_lines(wrapt("초아야 미안ㅠ 나 회사 일 터져서…", 84), 9, 22, H("22252b"), TH["choa"])
			badge(106, -6, 1)
		at()
	var cap := ""
	match p:
		2: cap = "언니한테서 메시지가 왔다."
		3: cap = "뭐야. 언니 폰 여기 있는데 어떻게 보낸 거야?"
		4: cap = "그리고 언니가 언제부터 나를 '초아야'라고 불렀다고. 맨날 막내라면서."
		5: cap = String(S.D["pro"]["first_3"])
	if cap != "":
		var ls := wrapt(cap, 290)
		at(Vector2(160 - wrap_w(ls) * 0.4, 202), 0.8)
		draw_lines(ls, 0, 0, Color(PANEL_T, smoothstep(0.1, 0.7, t)), TH["unni"])
		at()
		if t > 1.5 and int(clock * 2) % 2 == 0:
			tx(304, 226, "▼", C(20, 22, 24), 7)
