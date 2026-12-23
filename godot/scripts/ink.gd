# 그리기 도구. 화면 좌표는 320×240이고, 글씨와 선은 창 해상도 그대로 또렷하게 그린다. 디더링은 방에만 건다.
# 버튼은 그릴 때 hits에 자리를 남기고, 클릭은 그 자리로 찾는다.
# 층(layer): 휴대폰 화면 밖으로 글이 새지 않게 잘라 그리는 캔버스 조각.
class_name Ink
extends Control

var FR: Font                  # 본문
var FM: Font                  # 이름, 제목, 작은 글씨
var FB: Font                  # 굵은 제목

static func C(r: int, g: int, b: int, a := 1.0) -> Color:
	return Color(r / 31.0, g / 31.0, b / 31.0, a)

static func H(s: String, a := 1.0) -> Color:
	return Color(Color.html(s), a)

# 휴대폰 둘의 색: 언니 것은 어둡고 초아 것은 밝다
var TH := {
	"unni": {"body": H("0b0c10"), "edge": H("3f424d"), "bg": H("16171e"), "head": H("1b1d26"),
		"text": H("f1f1ee"), "dim": H("8d91a0"), "them": H("2b2d3a"), "them_t": H("eeeeec"),
		"me": H("2a6f63"), "me_t": H("f4f7f5"), "acc": H("3a9080"), "acc_t": H("ffffff"), "line": H("2f323f")},
	"choa": {"body": H("dd9aa2"), "edge": H("f6ccd0"), "bg": H("f0e9dd"), "head": H("faf5ec"),
		"text": H("22252b"), "dim": H("7c766d"), "them": H("ffffff"), "them_t": H("22252b"),
		"me": H("ffd86a"), "me_t": H("332a12"), "acc": H("c25568"), "acc_t": H("ffffff"), "line": H("d9d0c2")},
}
const YELLOW := Color(1.0, 0.84, 0.13)
const RED := Color(0.9, 0.24, 0.22)
const PANEL := Color(0.04, 0.045, 0.06)
const PANEL_T := Color(0.96, 0.95, 0.91)
const PINK := Color(0.93, 0.62, 0.66)       # 초아

const LH := 13.0         # 본문 줄 간격
const SM := 0.62         # 작은 글씨 배율 (본문 11 → 약 7)
const FULL := Rect2(0, 0, 320, 240)

var hits: Array = []          # [Rect2, Callable]
var rec_on := false           # 자동 놀이(playtest.gd): 그린 글자와 상자를 순서대로 적는다
var rec: Array = []           # [Rect2, 글자] (상자는 글자가 "")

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

# 글씨: k = 7(시각·표시), 9(본문), 11(이름·제목), 12(굵은 제목), 24(큰 시계)
func _font(k: int) -> Font:
	match k:
		7, 11: return FM
		12: return FB
	return FR

const SIZES := {7: 8.0, 9: 11.0, 11: 12.0, 12: 13.0, 24: 26.0}
# 줄 위쪽에서 글자 밑선까지. 한글이 줄 칸 한가운데 오게 맞춘 값
const BASE := {7: 7.0, 9: 9.0, 11: 10.5, 12: 11.0, 24: 21.0}
const REF := 64               # 너비를 잴 때 쓰는 글자 크기 (창 크기와 상관없이 같은 자리에서 줄이 바뀌게)

# 창 픽셀에 딱 맞는 크기로 글자를 떠서 1:1로 얹는다 (늘리거나 줄이지 않아 또렷하다)
func tx(x: float, y: float, s: String, c: Color, k := 9, edge := 0.0) -> void:
	if rec_on:
		_rec(Rect2(x, y, tw(s, k), {7: 8, 9: 10, 11: 12, 12: 12, 24: 24}[k]), s)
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

# ---------- 글 줄바꿈: 어절 단위로 자른다 ----------
func cw(ch: String) -> float:
	return FR.get_char_size(ch.unicode_at(0), REF).x * SIZES[9] / REF

# 줄마다 [글, 너비]. \n에서는 꼭 바꾼다
func wrapt(s: String, maxw: float) -> Array:
	var out: Array = []
	for para in s.split("\n"):
		var cur := ""
		var w := 0.0
		for word in para.split(" "):
			var ww := 0.0
			for c in word:
				ww += cw(c)
			if cur != "" and w + cw(" ") + ww > maxw:
				out.append([cur, w])
				cur = ""
				w = 0.0
			if cur != "":
				cur += " "
				w += cw(" ")
			for c in word:                 # 한 줄보다 긴 낱말은 글자에서 자른다
				if w + cw(c) > maxw and cur != "":
					out.append([cur, w])
					cur = ""
					w = 0.0
				cur += c
				w += cw(c)
		out.append([cur, w])
	return out

func wrap_w(lines: Array) -> float:
	var m := 0.0
	for l in lines:
		m = maxf(m, l[1])
	return m

func draw_lines(lines: Array, x: float, y: float, c: Color, edge := 0.0) -> void:
	for i in lines.size():
		tx(x, y + i * LH, lines[i][0], c, 9, edge)
