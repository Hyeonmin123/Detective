# 「1」 이야기 진행: 게임 시각, 정해진 사건, 두 휴대폰의 대화방, 읽음 표시, 답장 판정.
# 화면은 phone_ui.gd가 그린다. 이 파일은 그리지 않는다.
# 데이터는 data/act1.json, data/act2.json (시나리오.md 16장을 옮긴 것). 뒤 파일이 앞 파일 위에 덧붙는다.
class_name Story
extends RefCounted

signal changed
signal thought(text: String)
signal flashed(text: String)
signal notified(phone: String, chat: String, who: String, text: String)
signal heard(text: String)                 # [소리] 자막
signal world_changed(changes: Dictionary)  # 방을 바꾼다 (main.gd가 받는다)

const SLOTS := ["대답", "호칭", "말끝", "웃음", "하트", "맞춤법", "마침표"]
const BASE := {"대답": "", "호칭": "", "말끝": "기본", "웃음": "", "하트": "", "맞춤법": "됐", "마침표": ""}
const REPLY_MIN := {"mj": 1, "mom": 2, "hn": 2, "di": 1, "dg": 1, "bt": 3, "sh": 2, "tk": 2, "team": 1}
const PC_WAKES := 2 * 3600 + 3 * 60     # 02:03 회사 PC가 깨어난다 (가림막)

var D: Dictionary
var t := 0.0                 # 게임 시각(초, 자정부터)
var end_t := 0.0
var chats := {"unni": {}, "choa": {}}   # 휴대폰 → 대화방 id → {msgs, last}
var got := {}                # 모은 말투 id → 시각
var clues := {}              # 단서 id → 시각
var thoughts: Array = []     # [{w, t}]
var flags := {}
var sus := {}                # 사람 → 의심도 0..100 (화면에는 기분으로만)
var bm := 0                  # 범인 의심도 (숨김)
var fired := {}
var pending: Array = []      # [{at, k, ...}]
var open_choice := {}        # 휴대폰/대화방 → 고를 수 있는 선택지 id
var laptop_at := "01:12"     # 노트북의 마지막 활동
var pc_at := "목 18:47"      # 회사 PC의 마지막 활동 (02:03에 깨어난다)
var seen_think := {}
var log_lines: Array = []
var mode := "story"          # story(이야기 모드) | basic(기본 모드: story_only 생각을 띄우지 않는다)
var world := {}              # 방의 상태 (main.gd의 state와 같은 사전)
var sms := {}                # 언니 휴대폰 문자: 상대 → {name, msgs}
var calls: Array = []        # 부재중 전화 [이름, 마지막 시각, 횟수]
var talk := {}               # 지금 하는 대화 (문 앞): {id, q, cur, sel, shown, time}
var report := {}             # 112 신고: {how, facts, quiet, w}
var ded := {}                # 추리 정리: id → {tries, msg}

func _init(paths := ["res://data/act1.json", "res://data/act2.json"]) -> void:
	D = {}
	for path in paths:
		if FileAccess.file_exists(path):
			_merge(D, JSON.parse_string(FileAccess.get_file_as_string(path)))
	t = sec(D["start"])
	end_t = sec(D["end"])
	for ph in ["unni", "choa"]:
		for id in D[ph]["chats"]:
			var ms: Array = []
			var last := -3.0 * 86400.0   # '오늘' 대화가 없으면 맨 아래로
			var today := false
			for m in D[ph]["chats"][id]["history"]:
				var x: Dictionary = m.duplicate()
				x["read"] = not m.get("new", false)
				ms.append(x)
				if m["f"] == "day":
					today = m["t"] == "오늘"
				elif today and m.has("w"):
					last = _stamp(m["w"])
			chats[ph][id] = {"msgs": ms, "last": last}
	for p in D["profiles"]:
		sus[p] = 0
	sus["mj"] = 20   # 이별 통보 뒤라 이미 불안하다
	sms["cho"] = {"name": "막내", "msgs": []}
	for m in D["sms"]:
		var x: Dictionary = m.duplicate()
		x["read"] = true
		sms["cho"]["msgs"].append(x)
	for th in D.get("sms_threads", {}):
		sms[th] = {"name": D["sms_threads"][th], "msgs": []}
	calls = D["calls"].duplicate(true)
	pc_at = D.get("devices_pc", pc_at)

# 데이터 파일 합치기: 사전은 안으로 들어가 합치고, 배열은 이어 붙이고, 나머지는 덮어쓴다
static func _merge(a: Dictionary, b: Dictionary) -> void:
	for k in b:
		if k == "_":
			continue
		if a.has(k) and a[k] is Dictionary and b[k] is Dictionary:
			_merge(a[k], b[k])
		elif a.has(k) and a[k] is Array and b[k] is Array:
			a[k].append_array(b[k])
		else:
			a[k] = b[k]

# 조건: {flag, noflag, world: {키: 값}}
func cond(c) -> bool:
	if c == null or not (c is Dictionary):
		return true
	if c.has("flag") and not flags.has(c["flag"]):
		return false
	if c.has("noflag") and flags.has(c["noflag"]):
		return false
	for k in c.get("world", {}):
		if String(world.get(k, "")) != String(c["world"][k]):
			return false
	return true

# 데이터 안의 alt 가운데 조건이 맞는 첫 것 (없으면 원래 것)
func pick_alt(x: Dictionary) -> Dictionary:
	for a in x.get("alt", []):
		if cond(a.get("cond")):
			var y: Dictionary = x.duplicate()
			y.merge(a, true)
			return y
	return x

# ---------- 시각 ----------
static func sec(s: String) -> float:
	var p := s.split(":")
	var v := int(p[0]) * 3600 + int(p[1]) * 60
	if p.size() > 2:
		v += int(p[2])
	return float(v)

# 대화 기록의 시각(그 전날 밤 포함)을 정렬용 숫자로
func _stamp(w: String) -> float:
	var v := sec(w)
	return v - 86400.0 if v > 12 * 3600 else v

static func hm(s: float) -> String:
	var m := int(s) / 60
	return "%02d:%02d" % [(m / 60) % 24, m % 60]

func now() -> String:
	return hm(t)

func minute() -> int:
	return int(t) / 60

# ---------- 진행 ----------
func tick(dt: float) -> void:
	if not talk.is_empty():
		return   # 문 앞에서 이야기하는 동안은 시간이 멈춘다 (끝나면 정해진 만큼 건너뛴다)
	t += dt
	if flags.has("end"):
		return
	var any := false
	var evs: Array = D["events"]
	for i in evs.size():
		var ev: Dictionary = evs[i]
		var k := "e%d" % i
		if not fired.has(k) and sec(ev["at"]) <= t:
			fired[k] = true
			if cond(ev.get("cond")):
				_fire(pick_alt(ev))
				any = true
	var due := pending.filter(func(p): return p["at"] <= t)
	if due.size():
		pending = pending.filter(func(p): return p["at"] > t)
		for p in due:
			_do_pending(p)
		any = true
	if t >= end_t:
		flags["end"] = true
		say(D.get("end_say", "(여기까지 만들었다.)"))
		any = true
	if any:
		changed.emit()

# 게임 시간을 건너뛴다 (그 사이 사건은 모두 일어난다)
func advance(s: float) -> void:
	var target := t + s
	while t < target and not flags.has("end"):
		tick(1.0)

func _fire(ev: Dictionary) -> void:
	if ev.get("story_only", false) and mode != "story":
		return
	match ev["do"]:
		"think":
			say(ev["t"])
		"flash":
			flashed.emit(ev["t"])
		"sound":
			hear(ev["t"])
		"read":
			_mark_read(ev["phone"], ev["chat"])
		"seen":
			for m in chats[ev["phone"]][ev["chat"]]["msgs"]:
				if m["f"] == "me":
					m["read"] = true
		"msg":
			incoming(ev["phone"], ev["chat"], ev["t"], ev.get("read", false), ev.get("by", ""), int(ev.get("n", 0)))
			if ev.has("choice"):
				open_choice[ev["phone"] + "/" + ev["chat"]] = ev["choice"]
		"fake":
			_fake(ev["chat"], ev["t"], int(ev.get("n", 0)))
			if ev.has("choice"):
				open_choice["choa/unni"] = ev["choice"]
		"smsin":
			sms_in(ev["th"], ev["t"])
		"device":
			_pc(ev["pc"])
		"pc":
			# 세 번째로 쓰는 사람: 언니 회사 PC에서 언니 계정으로
			_pc(ev["pc"])
			var c: Dictionary = chats["unni"][ev["chat"]]
			c["msgs"].append({"f": "me", "t": ev["t"], "w": now(), "read": false, "pc": true})
			c["last"] = t
			_log("(회사 PC) %s: %s" % [ev["chat"], ev["t"]])
			notified.emit("unni", ev["chat"], chat_name("unni", ev["chat"]), ev["t"])
		"pcread":
			# 회사 PC의 메신저로 안 읽은 대화방을 훑는다: '1'이 한꺼번에 사라진다
			_pc(ev["pc"])
			var n := 0
			for id in chats["unni"]:
				if id != "cho" and _mark_read("unni", id) > 0:
					n += 1
			_log("(회사 PC) 대화방 %d개 읽음" % n)
			if n > 0:
				say("…'1'이 한꺼번에 없어졌어. 내가 안 열었는데." if n > 1 else "…'1'이 없어졌어. 내가 안 열었는데.")
				say("노트북은 아까부터 조용한데.")
				clue("pc_read")
		"det_sms":
			_det_sms()
	if ev.has("world"):
		set_world(ev["world"])
	if ev.has("clue"):
		clue(ev["clue"])
	if ev.has("flag"):
		flags[ev["flag"]] = minute()
	if ev.has("noflag"):
		flags.erase(ev["noflag"])
	for th in ev.get("think", []):
		if not (ev.get("story_only", false) and mode != "story"):
			say(th)

func _do_pending(p: Dictionary) -> void:
	match p["k"]:
		"msg":
			incoming(p["phone"], p["chat"], p["t"])
		"fake":
			_fake(p["chat"], p["t"])
		"seen":
			for m in chats[p["phone"]][p["chat"]]["msgs"]:
				if m["f"] == "me":
					m["read"] = true
		"smsin":
			sms_in(p["th"], p["t"])
		"call":
			missed_call(p["who"])
		"det_arrive":
			_det_arrive()
		"knock":
			if flags.has("det_waiting"):
				hear("다시 노크 두 번.")
				say("누가 문을 두드려. 형사님인가.")
		"det_sms":
			_det_sms()
		"report_ack":
			incoming("choa", "police", D["report"]["ack"])
	if p.has("clue"):
		clue(p["clue"])

func set_world(w: Dictionary) -> void:
	world.merge(w, true)
	world_changed.emit(w)

func hear(text: String) -> void:
	_log("[소리] " + text)
	heard.emit(text)

func _pc(at: String) -> void:
	pc_at = at
	flags["pc_woke"] = minute()

# 상대가 보낸 말이 도착한다
func incoming(ph: String, chat: String, text: String, already_read := false, by := "", n := 0) -> void:
	var c: Dictionary = chats[ph][chat]
	var m := {"f": "them", "t": text, "w": now(), "read": already_read}
	if by != "":
		m["by"] = by
	if n > 0:
		m["n"] = n
	c["msgs"].append(m)
	c["last"] = t
	_log("%s %s: %s" % [ph, chat, text])
	notified.emit(ph, chat, chat_name(ph, chat), text)

# 가짜 언니가 언니 계정으로 말한다. 언니 휴대폰에는 '보낸 말', 받는 사람 쪽에는 '받은 말'
func _fake(chat: String, text: String, n := 0) -> void:
	_mark_read("unni", chat)
	laptop_at = now()
	var c: Dictionary = chats["unni"][chat]
	var m := {"f": "me", "t": text, "w": now(), "read": chat == "dg", "fake": true}
	if n > 0:
		m["n"] = n
	# 단톡방: 가짜 언니가 읽은 만큼 다른 사람 말의 안 읽은 수가 줄어든다
	if D["unni"]["chats"][chat].get("group", false):
		for x in c["msgs"]:
			if x["f"] == "them" and int(x.get("n", 0)) > 0:
				x["n"] = int(x["n"]) - 1
	c["msgs"].append(m)
	c["last"] = t
	if chat == "cho":
		incoming("choa", "unni", text)
	elif chat == "mom":
		pending.append({"at": t + 90, "k": "seen", "phone": "unni", "chat": "mom"})
	_log("(가짜 언니) %s: %s" % [chat, text])
	notified.emit("unni", chat, chat_name("unni", chat), text)

func _mark_read(ph: String, chat: String) -> int:
	var n := 0
	for m in chats[ph][chat]["msgs"]:
		if m["f"] == "them" and not m["read"]:
			m["read"] = true
			n += 1
	return n

# ---------- 문자와 전화 (언니 휴대폰) ----------
# 문자는 메신저 계정에 남지 않는다: 가짜 언니도, 회사 PC도 볼 수 없다
func sms_in(th: String, text: String) -> void:
	var s: Dictionary = sms[th]
	s["msgs"].append({"f": "them", "t": text, "w": now(), "read": false})
	_log("(문자) %s: %s" % [th, text])
	notified.emit("unni", "sms:" + th, s["name"] + " · 문자", text)

func sms_out(th: String, text: String) -> void:
	sms[th]["msgs"].append({"f": "me", "t": text, "w": now(), "read": true})
	_log("(문자 보냄) %s: %s" % [th, text])

func sms_unread(th := "") -> int:
	var n := 0
	for k in sms:
		if th != "" and k != th:
			continue
		for m in sms[k]["msgs"]:
			if m["f"] == "them" and not m["read"]:
				n += 1
	return n

func open_sms(th: String) -> void:
	for m in sms[th]["msgs"]:
		if m["f"] == "them":
			m["read"] = true
	if th == "cho":
		app_opened("sms")
	changed.emit()

func missed_call(who: String) -> void:
	for c in calls:
		if c[0] == who:
			c[1] = now()
			c[2] = int(c[2]) + 1
			calls.erase(c)
			calls.push_front(c)
			_log("(부재중) " + who)
			notified.emit("unni", "calls", who, "부재중 전화")
			return
	calls.push_front([who, now(), 1])
	notified.emit("unni", "calls", who, "부재중 전화")

func missed_total() -> int:
	var n := 0
	for c in calls:
		n += int(c[2])
	return n

# ---------- 플레이어가 하는 일 ----------
# 대화방을 연다: 안 읽은 말이 읽음이 된다. 언니 휴대폰이면 범인도 그걸 본다.
func open_chat(ph: String, chat: String) -> void:
	var n := _mark_read(ph, chat)
	if ph == "unni" and n > 0 and t < PC_WAKES:
		_bm(2, "%s 대화방의 '1'이 지워졌다" % chat)
	# 두 휴대폰이 마주 보는 대화방: 한쪽에서 읽으면 다른 쪽의 '1'이 사라진다
	if ph == "unni" and chat == "cho":
		for m in chats["choa"]["unni"]["msgs"]:
			if m["f"] == "me":
				m["read"] = true
	if ph == "choa" and chat == "unni":
		for m in chats["unni"]["cho"]["msgs"]:
			if m["f"] == "me":
				m["read"] = true
	var key := ph + "/" + chat
	if not seen_think.has(key):
		seen_think[key] = true
		if ph == "unni":
			for th in D["unni"]["chats"][chat].get("think", []):
				say(th)
	changed.emit()

func unread(ph: String, chat: String) -> int:
	var n := 0
	for m in chats[ph][chat]["msgs"]:
		if m["f"] == "them" and not m["read"]:
			n += 1
	return n

func unread_all(ph: String) -> int:
	var n := 0
	for id in chats[ph]:
		n += unread(ph, id)
	return n

func chat_name(ph: String, chat: String) -> String:
	return D[ph]["chats"][chat]["name"]

func say(text: String) -> void:
	thoughts.append({"w": now(), "t": text})
	_log("(생각) " + text)
	thought.emit(text)

func clue(id: String) -> void:
	if clues.has(id):
		return
	clues[id] = minute()
	flashed.emit("단서 · " + D["clues"][id]["name"])
	_log("(단서) " + id)

# 가짜 언니의 말은 1막 추리(d1)를 정리한 뒤에야 따로 모을 수 있다
func can_collect(id: String) -> bool:
	var e: Dictionary = D["exprs"].get(id, {})
	return not e.is_empty() and (e["pair"] != "fake" or flags.has("solved_d1"))

func collect(id: String) -> void:
	if got.has(id) or not can_collect(id):
		return
	got[id] = minute()
	var e: Dictionary = D["exprs"][id]
	flashed.emit("수첩에 적었다 · %s · %s '%s'" % [D["pairs"][e["pair"]], e["cat"], e["text"]])
	_log("(수첩) " + id)
	changed.emit()

func spot(view: String) -> void:
	var s0: Dictionary = D["spots"].get(view, {})
	if s0.is_empty():
		return
	var s := pick_alt(s0)
	var key: String = view + "|" + String(s["think"])
	if not seen_think.has(key):
		seen_think[key] = true
		say(s["think"])
	if s.has("clue"):
		clue(s["clue"])
	if s.has("expr"):
		collect(s["expr"])
	if s.has("flag"):
		flags[s["flag"]] = minute()
	changed.emit()

func photo_tap(i: int) -> void:
	var p0: Dictionary = D["photos"][i]
	if not p0.has("think"):
		return
	var p := pick_alt(p0)
	var key := "photo|" + String(p["think"])
	if not seen_think.has(key):
		seen_think[key] = true
		say(p["think"])
	if p.has("clue"):
		clue(p["clue"])
	changed.emit()

func app_opened(app: String) -> void:
	match app:
		"sms":
			if not seen_think.has("sms"):
				seen_think["sms"] = true
				for th in D["sms_think"]:
					say(th)
			for c in D["sms_clues"]:
				clue(c)
		"calls":
			if not seen_think.has("calls"):
				seen_think["calls"] = true
				say(D["calls_think"])
			clue(D["calls_clue"])
		"settings":
			if not seen_think.has("settings"):
				seen_think["settings"] = true
				say("노트북 하나가 있다. 이게 언니 노트북인가? 아니, 언니 노트북은 여기 있잖아.")
			clue("laptop")
			if flags.has("pc_woke") and not seen_think.has("pc_woke"):
				seen_think["pc_woke"] = true
				say("PC도 깨어 있어. 언니 회사 자리 PC가, 이 새벽에?")
				clue("pc_device")
	changed.emit()

func mood(p: String) -> Array:
	var v: int = sus.get(p, 0)
	if v >= 90: return ["확신", 3]
	if v >= 60: return ["의심", 2]
	if v >= 30: return ["떠보는 중", 1]
	return ["평소", 0]

func _sus(p: String, d: int, why: String) -> void:
	sus[p] = clampi(sus.get(p, 0) + d, 0, 100)
	_log("(의심) %s %+d → %d %s" % [p, d, sus[p], why])

func _bm(d: int, why: String) -> void:
	bm = clampi(bm + d, 0, 100)
	_log("(범인) %+d → %d %s" % [d, bm, why])

func _log(s: String) -> void:
	log_lines.append(now() + " " + s)
	print("[story] ", now(), " ", s)

# ---------- 초아 휴대폰: 정해진 답 고르기 ----------
func choice_for(ph: String, chat: String) -> Dictionary:
	var id: String = open_choice.get(ph + "/" + chat, "")
	return {} if id == "" else D["choices"][id]

func choose(ph: String, chat: String, i: int) -> void:
	var ch := choice_for(ph, chat)
	if ch.is_empty():
		return
	open_choice.erase(ph + "/" + chat)
	var o: Dictionary = ch["opts"][i]
	var c: Dictionary = chats[ph][chat]
	c["msgs"].append({"f": "me", "t": o["t"], "w": now(), "read": false})
	c["last"] = t
	_log("(초아) %s: %s" % [chat, o["t"]])
	if chat == "unni":
		chats["unni"]["cho"]["msgs"].append({"f": "them", "t": o["t"], "w": now(), "read": false})
		# 가짜 언니가 노트북에서 곧바로 읽는다
		pending.append({"at": t + 20, "k": "seen", "phone": "choa", "chat": "unni"})
		_mark_read("unni", "cho")
		if o.has("reply"):
			pending.append({"at": t + 60, "k": "fake", "chat": "cho", "t": o["reply"]})
	else:
		pending.append({"at": t + 30, "k": "seen", "phone": ph, "chat": chat})
		if o.has("reply"):
			pending.append({"at": t + 60, "k": "msg", "phone": ph, "chat": chat, "t": o["reply"]})
	if o.has("bm"):
		_bm(int(o["bm"]), o["t"])
	if o.has("sus"):
		_sus(o["sus"][0], int(o["sus"][1]), o["t"])
	if o.has("flag"):
		flags[o["flag"]] = minute()
	if o.has("then"):
		var th: Dictionary = o["then"]
		pending.append({"at": t + 60.0 * float(th["after"]) + 70, "k": "msg", "phone": th["phone"], "chat": th["chat"], "t": th["t"]})
	changed.emit()

# ---------- 언니 휴대폰: 언니인 척 답장 조립 ----------
func card(id: String) -> Dictionary:
	for k in D["cards"]:
		if k["id"] == id:
			return k
	return {}

func cards_for(chat: String) -> Array:
	return D["cards"].filter(func(k): return chat in k["to"] and (not k.has("need_flag") or flags.has(k["need_flag"])))

# 그 칸에 쓸 수 있는 말(수첩에 모은 것만)
func slot_options(slot: String, k: Dictionary) -> Array:
	var out: Array = []
	for v in D["slots"][slot]:
		for id in D["slots"][slot][v]:
			if got.has(id):
				if slot != "말끝" or k["f"].has(v):
					out.append(v)
				break
	return out

func slot_applies(slot: String, k: Dictionary) -> bool:
	if slot in k.get("no", []):
		return false
	if slot == "말끝":
		return k["id"] != "ans"
	if slot == "맞춤법":
		return String(k["f"]["기본"]).contains("됐")
	return true

func build(k: Dictionary, s: Dictionary) -> String:
	if k.is_empty():
		return ""
	var body: String = "" if k["id"] == "ans" else String(k["f"].get(s["말끝"], k["f"]["기본"]))
	if s["맞춤법"] == "됬":
		body = body.replace("됐", "됬")
	var parts: Array = []
	for x in [s["대답"], s["호칭"], body]:
		if x != "":
			parts.append(x)
	var out := " ".join(parts) + String(s["웃음"])
	if s["하트"] != "":
		out += s["하트"]
	if s["마침표"] == "." and out != "" and not out.ends_with("?"):
		out += "."
	return out.strip_edges()

func judge(chat: String, k: Dictionary, s: Dictionary) -> Array:
	var out: Array = []
	var P: Dictionary = D["profiles"].get(chat, {})
	var ok: Dictionary = P.get("ok", {})
	var bad: Dictionary = P.get("bad", {})
	for slot in SLOTS:
		if not slot_applies(slot, k):
			continue
		var v: String = s[slot]
		var fine: bool = (v in ok[slot]) if ok.has(slot) else (v == BASE[slot])
		if not fine and bad.has(slot):
			out.append([chat, int(bad[slot][0]), String(bad[slot][1])])
	if k.has("eff") and k["eff"].has(chat):
		out.append([chat, int(k["eff"][chat][0]), String(k["eff"][chat][1])])
	return out

func send(chat: String, k: Dictionary, s: Dictionary) -> void:
	var text := build(k, s)
	if text == "":
		return
	for a in k.get("after", []):
		var p: Dictionary = a.duplicate()
		p["at"] = t + float(a["in"])
		pending.append(p)
	if k.get("sms", false):
		# 문자로 보낸다: 메신저 계정에 남지 않아 범인은 모른다
		sms_out(chat, text)
		changed.emit()
		return
	var c: Dictionary = chats["unni"][chat]
	c["msgs"].append({"f": "me", "t": text, "w": now(), "read": false})
	c["last"] = t
	_log("(보냄) %s: %s" % [chat, text])
	var delay: float = 60.0 * REPLY_MIN.get(chat, 2)
	pending.append({"at": t + delay * 0.5, "k": "seen", "phone": "unni", "chat": chat})
	# 범인은 언니 계정에 생긴 낯선 말풍선을 본다
	if chat in D["company"]:
		_bm(15 if t < PC_WAKES else 3, "회사 사람에게 보냄")
	if k.has("bm") and k["bm"].has(chat):
		_bm(int(k["bm"][chat]), "가짜 언니의 말과 어긋남")
	var res := judge(chat, k, s)
	var reply: String = k.get("reply", {}).get(chat, "")
	var worst := 0
	for r in res:
		_sus(r[0], r[1], r[2])
		if r[1] >= 10 and r[1] > worst and not String(r[2]).begins_with("("):
			worst = r[1]
			reply = r[2]
	if reply != "":
		pending.append({"at": t + delay, "k": "msg", "phone": "unni", "chat": chat, "t": reply})
	changed.emit()

# ---------- 112 신고 (초아 휴대폰, 시나리오 1-9) ----------
func report_options() -> Array:
	return D["report"]["facts"].keys().filter(func(c): return clues.has(c))

func report_text(facts: Array, quiet: bool) -> String:
	var out: String = D["report"]["head"]
	for f in facts:
		out += " " + String(D["report"]["facts"][f])
	if quiet:
		out += " " + String(D["report"]["quiet"])
	return out

func do_report(how: String, facts: Array, quiet: bool) -> void:
	if not report.is_empty():
		return
	report = {"how": how, "facts": facts.duplicate(), "quiet": quiet, "w": now()}
	flags["reported"] = minute()
	var strong := 0
	for f in facts:
		if f in D["report"]["strong"]:
			strong += 1
	if strong >= 2:
		flags["rep_strong"] = minute()
	if quiet:
		flags["rep_quiet"] = minute()
	var c: Dictionary = chats["choa"]["police"]
	if how == "call":
		c["msgs"].append({"f": "note", "t": "112에 전화했다 · %s · 2분" % now()})
		# 02:20 이후라면 복도와 창밖으로 목소리가 샌다
		if String(world.get("car", "none")) == "juwon" or flags.has("mj_door"):
			flags["mj_heard"] = minute()
			_sus("mj", 10, "(초아의 통화를 들었다)")
	else:
		c["msgs"].append({"f": "me", "t": report_text(facts, quiet), "w": now(), "read": false})
		pending.append({"at": t + 60, "k": "seen", "phone": "choa", "chat": "police"})
		pending.append({"at": t + 300, "k": "report_ack"})
	c["last"] = t
	var arrive := t + (30.0 if how == "call" else 35.0) * 60.0
	# 주원이 문 앞에 오는 03:05~03:15와 겹치지 않게
	if arrive >= sec("02:52") and arrive < sec("03:20"):
		arrive = sec("03:20")
	pending.append({"at": arrive, "k": "det_arrive"})
	_log("(신고) %s, 조각 %s, 조용히 %s → 형사 %s" % [how, facts, quiet, hm(arrive)])
	flashed.emit("신고했다 · 형사가 오기로 했다")
	changed.emit()

func _det_arrive() -> void:
	flags["det_waiting"] = minute()
	hear("노크 두 번.")
	var w := {"intercom": "det"}
	if not flags.has("rep_quiet"):
		w["police"] = "on"
	set_world(w)
	incoming("choa", "det", D["report"]["knock_sms"])
	pending.append({"at": t + 240, "k": "knock"})

# 03:00 경찰의 첫 단서. 형사가 늦게 왔으면 이야기를 마친 10분 뒤
func _det_sms() -> void:
	if not flags.has("det_done") or flags.has("det_sms"):
		return
	flags["det_sms"] = minute()
	for i in D["det_sms"].size():
		incoming("choa", "det", D["det_sms"][i])
	for th in D["det_sms_think"]:
		say(th)
	for c in D["det_sms_clues"]:
		clue(c)
	if world.get("car", "none") == "juwon":
		clue("car")

# ---------- 문 앞의 대화 (형사, 주원) ----------
# 단계: say/me/think(한 줄), opts(고르기), show(단서 보여 주기), pick(이름 고르기),
#       when(깃발에 따라 갈래), set(깃발·방·단서), time(끝난 뒤 건너뛸 분)
func talk_start(id: String) -> void:
	if not talk.is_empty() or not D["talks"].has(id):
		return
	talk = {"id": id, "q": D["talks"][id].duplicate(true), "cur": {}, "sel": [], "shown": [], "time": 0}
	_log("(대화 시작) " + id)
	_talk_step()

func _talk_step() -> void:
	var q: Array = talk["q"]
	while q.size():
		var st: Dictionary = q.pop_front()
		if st.has("set"):
			_apply_set(st["set"])
			continue
		if st.has("when"):
			var br: Array = st.get("then", []) if flags.has(st["when"]) else st.get("else", [])
			talk["q"] = br.duplicate(true) + q
			q = talk["q"]
			continue
		if st.has("time"):
			talk["time"] += int(st["time"])
			continue
		if st.has("show") and _show_left(st).is_empty():
			if talk["shown"].is_empty():
				talk["q"] = st["show"].get("none", []).duplicate(true) + q
				q = talk["q"]
			talk["shown"] = []
			continue
		if st.has("think"):
			say(st["think"])
		elif st.has("say"):
			_log("(%s) %s" % [st["say"], st["t"]])
		elif st.has("me"):
			_log("(초아) " + String(st["me"]))
		var prev: Dictionary = talk.get("cur", {})
		if prev.has("say") or prev.has("me"):
			talk["prev"] = prev   # 고를 때 바로 앞의 말을 같이 보여 준다
		talk["cur"] = st
		talk["sel"] = []
		changed.emit()
		return
	_talk_end()

func _talk_end() -> void:
	var mins: int = talk["time"]
	var id: String = talk["id"]
	talk = {}
	_log("(대화 끝) " + id)
	changed.emit()
	if mins > 0:
		advance(mins * 60.0)
	if id == "det" and t >= sec("03:00"):
		pending.append({"at": t + 300, "k": "det_sms"})

func _apply_set(x: Dictionary) -> void:
	if x.has("world"):
		set_world(x["world"])
	if x.has("flag"):
		flags[x["flag"]] = minute()
	if x.has("noflag"):
		flags.erase(x["noflag"])
	if x.has("clue"):
		clue(x["clue"])

func talk_next() -> void:
	var c: Dictionary = talk.get("cur", {})
	if c.has("say") or c.has("me") or c.has("think"):
		_talk_step()

func talk_opt(i: int) -> void:
	var o: Dictionary = talk["cur"]["opts"][i]
	_log("(초아) " + String(o["t"]))
	if o.has("flag"):
		flags[o["flag"]] = minute()
	if o.has("sus"):
		_sus(o["sus"][0], int(o["sus"][1]), o["t"])
	if o.has("bm"):
		_bm(int(o["bm"]), o["t"])
	talk["q"] = o.get("then", []).duplicate(true) + talk["q"]
	_talk_step()

func _show_left(st: Dictionary) -> Array:
	if talk["shown"].size() >= int(st["show"].get("max", 3)):
		return []
	return st["show"]["clues"].keys().filter(func(c): return clues.has(c) and not c in talk["shown"])

func show_left() -> Array:
	var c: Dictionary = talk.get("cur", {})
	return _show_left(c) if c.has("show") else []

func talk_show(cid: String) -> void:
	var st: Dictionary = talk["cur"]
	talk["shown"].append(cid)
	_log("(보여 줌) " + cid)
	talk["q"] = st["show"]["clues"][cid].duplicate(true) + [st] + talk["q"]
	_talk_step()

func talk_show_done() -> void:
	talk["shown"] = []
	_talk_step()

func talk_pick(id: String) -> void:
	var sel: Array = talk["sel"]
	if id in sel:
		sel.erase(id)
	elif sel.size() < int(talk["cur"]["pick"].get("max", 3)):
		sel.append(id)
	changed.emit()

func talk_pick_done() -> void:
	var pk: Dictionary = talk["cur"]["pick"]
	flags[pk["flag"]] = talk["sel"].duplicate()
	_log("(고름) %s" % [talk["sel"]])
	_talk_step()

# ---------- 추리 정리 (수첩) ----------
func deductions() -> Array:
	return D.get("deduce", {}).keys().filter(func(id): return flags.has(D["deduce"][id]["open"]))

func solved(id: String) -> bool:
	return flags.has("solved_" + id)

func deduce(id: String, answer: int, picked: Array) -> bool:
	var d: Dictionary = D["deduce"][id]
	var st: Dictionary = ded.get(id, {"tries": 0, "msg": ""})
	ded[id] = st
	var right := 0
	var wrong := 0
	for c in picked:
		if c in d["pieces"]:
			right += 1
		else:
			wrong += 1
	var ok_ans: bool = not d.has("answers") or answer == int(d["correct"])
	if ok_ans and wrong == 0 and right >= int(d["need"]):
		flags["solved_" + id] = minute()
		st["msg"] = ""
		flashed.emit("정리했다")
		say(d["ok"])
		_log("(추리) %s 맞힘" % id)
		changed.emit()
		return true
	st["tries"] = int(st["tries"]) + 1
	if d.has("answers") and answer < 0:
		st["msg"] = "답을 먼저 골라야 한다."
	elif not ok_ans:
		st["msg"] = "아니야. 그렇게 보면 맞지 않는 게 있어."
	elif wrong > 0:
		st["msg"] = "상관없는 조각이 섞여 있다."
	else:
		st["msg"] = "조각이 모자라다. %d개는 있어야 한다." % int(d["need"])
	if int(st["tries"]) >= 2:
		st["msg"] += " · 힌트: " + String(d["hint"])
	_log("(추리) %s 틀림: %s" % [id, st["msg"]])
	changed.emit()
	return false
