# 두 휴대폰에 든 것과 지금 시각. 무엇이 언제 오는지는 장마다의 코드(ch7.gd, ch6.gd)가 정하고, 여기서는 담아 둔다.
# 자매는 문자(sms)와 메신저(chats) 두 곳에서 이야기한다. 진짜 언니는 문자로만 말한다 [확정]
class_name Story
extends RefCounted

signal notified(ph: String, app: String, id: String, who: String, text: String)
signal refused(ph: String)      # 안 읽은 그 문자를 누르려고 했다

const OTHER := {"choa/unni": "unni/cho", "unni/cho": "choa/unni"}

var t := 0.0                    # 오늘 밤의 시각 (초). 자정이 지나면 24시부터 이어 센다
var t_max := 1e9                # 다음 일이 일어나기 전까지는 이 시각을 넘지 않는다
var box := {}                   # {"choa": {"sms": {id: {name, msgs, new}}, "chats": {...}}, "unni": {...}}
var opts := {}                  # 지금 고를 수 있는 답장 {ph, app, id, list}
var picked := -1
var picks := {}                 # 고른 답장. 4장에서 저쪽에 그대로 도착한다
var flags := {}
var draft := {}                 # 입력칸에 찍히는 글: "choa/chats/unni" → 글
var typing := {}                # 저쪽이 쓰고 있다: "choa/unni" → true
var call := {}                  # 통화 {휴대폰: {who, st: ring|dial|on, at, opts, picked, loud, can_hang}}
var watched := Callable()       # (ph, app, id) → 지금 그 방을 보고 있나 (phone_ui.gd)

func _init() -> void:
	box = (JSON.parse_string(FileAccess.get_file_as_string("res://data/phones.json")) as Dictionary)
	box.erase("_")
	for ph in box:
		for app in box[ph]:
			for id in box[ph][app]:
				var r: Dictionary = box[ph][app][id]
				r["new"] = (r["msgs"] as Array).filter(func(x): return x.get("new", false)).size()
				r["last"] = _last_of(r["msgs"])

static func sec(hm: String) -> float:
	var p := hm.split(":")
	var s := int(p[0]) * 3600.0 + int(p[1]) * 60.0
	return s + 86400.0 if s < 12 * 3600.0 else s

static func hm(tt: float) -> String:
	var n := int(tt) % 86400
	return "%02d:%02d" % [n / 3600, n / 60 % 60]

func now() -> String:
	return hm(t)

func set_time(s: String, until := "") -> void:
	t = sec(s)
	t_max = sec(until) - 1.0 if until != "" else t + 59.0

static func _last_of(ms: Array) -> float:
	var day := -100.0
	var out := -100.0
	for m in ms:
		if m["f"] == "day":
			day = 0.0 if m["t"] == "오늘" else -100.0
		elif m.has("w"):
			out = sec(m["w"]) if day == 0.0 or m["t"] == "보낸 문자" else -1.0
	return out

func room(ph: String, app: String, id: String) -> Dictionary:
	return box[ph][app][id]

# 말 하나를 더한다. 상대가 보낸 것이면 알림이 뜬다
func add(ph: String, app: String, id: String, m: Dictionary) -> Dictionary:
	var r := room(ph, app, id)
	if not m.has("w"):
		m["w"] = now()
	(r["msgs"] as Array).append(m)
	r["last"] = t if m["w"] == now() else sec(m["w"])
	if m["f"] == "them":
		if watched.is_valid() and watched.call(ph, app, id):
			pass
		else:
			r["new"] = int(r["new"]) + 1
			notified.emit(ph, app, id, r["name"], "" if r.get("shut", false) else String(m["t"]))
	return m

# 자매 사이의 말은 두 휴대폰에 같이 남는다. from: 말한 사람의 휴대폰
func between(from: String, text: String, n := 1, w := "") -> Dictionary:
	var at := w if w != "" else now()
	var a := add(from, "chats", "cho" if from == "unni" else "unni", {"f": "me", "t": text, "n": n, "w": at})
	add("choa" if from == "unni" else "unni", "chats", "unni" if from == "unni" else "cho", {"f": "them", "t": text, "w": at})
	return a

# 대화방을 열었다: 안 읽은 표시가 사라지고, 저쪽 화면의 '1'도 사라진다
func opened(ph: String, app: String, id: String) -> void:
	room(ph, app, id)["new"] = 0
	var o: String = OTHER.get(ph + "/" + id, "")
	if app == "chats" and o != "" and not flags.has("keep_n"):
		for m in room(o.get_slice("/", 0), app, o.get_slice("/", 1))["msgs"]:
			if m["f"] == "me":
				m["n"] = 0

func unread(ph: String, app: String) -> int:
	var n := 0
	for id in box[ph][app]:
		n += int(box[ph][app][id]["new"])
	return n

func snapshot() -> Dictionary:
	return {"t": t, "t_max": t_max, "box": box, "picks": picks, "flags": flags}.duplicate(true)

func restore(d: Dictionary) -> void:
	d = d.duplicate(true)
	t = d["t"]
	t_max = d["t_max"]
	box = d["box"]
	picks = d["picks"]
	flags = d["flags"]
	opts = {}
	draft = {}
	typing = {}
	call = {}
