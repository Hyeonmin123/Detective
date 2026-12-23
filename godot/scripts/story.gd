# 「1」 이야기 진행: 게임 시각, 정해진 사건, 두 휴대폰의 대화방, 읽음 표시, 답장 판정.
# 화면은 phone_ui.gd가 그린다. 이 파일은 그리지 않는다.
# 데이터는 data/act1.json ~ act4.json (시나리오.md 16장을 옮긴 것). 뒤 파일이 앞 파일 위에 덧붙는다.
class_name Story
extends RefCounted

signal cue(k: String)          # 자막 없이 일어나는 기척
signal changed
signal thought(text: String)
signal flashed(text: String)
signal notified(phone: String, chat: String, who: String, text: String)
signal heard(text: String)                 # [소리] 자막
signal sfx(text: String)                   # 소리만 (문 앞 대화의 '소리' 줄도)
signal cine(id: String)                    # 이야기를 멈추고 보여 줄 장면 (phone_ui.gd의 cine)
signal csms_sent(text: String)             # 초아가 자기 폰으로 언니에게 문자를 보냈다 (프롤로그)
signal chapter(n: int)                     # 새 장이 열렸다 (guide.gd)
signal rang                                # 초아 폰이 울린다 (voice.gd)
signal voiced(text: String, snd: String)   # 전화 너머의 소리
signal world_changed(changes: Dictionary)  # 방을 바꾼다 (main.gd가 받는다)

const SLOTS := ["대답", "호칭", "말끝", "웃음", "하트", "맞춤법"]
const BASE := {"대답": "", "호칭": "", "말끝": "기본", "웃음": "", "하트": "", "맞춤법": "됐"}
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
var sconv := {}              # 문자로 나누는 대화 (3막): 상대 → {q, wait, sleep, used, tok}
var lap := {"tries": 0, "lock": 0.0, "open": false, "msg": "", "seen": {}}   # 언니 노트북
var det_q: Array = []        # 형사가 아직 연락이 닿지 않아 미뤄 둔 문자
var ca_next := 0.0           # 범인의 반격: 다음 반격이 올 수 있는 시각
var pro := ""                # 프롤로그: "" | bus | hall (이 동안 시간은 흐르지 않는다)
var csms_opts: Array = []    # 초아 폰: 언니에게 보낼 수 있는 문자
var csms_new := 0            # 초아 폰: 언니에게서 온 안 읽은 문자
var typing := false          # 초아 폰의 언니 대화방에 '입력 중'이 떠 있다 (dread.gd)
var _skip_sfx: Array = []
var skipping := false        # 시간을 건너뛰는 중: 그 자리에서 겪어야 하는 기척(live)은 일어나지 않는다
var opened := {}             # 대화방을 마지막으로 연 시각: "unni/mj" → t
var guided := {}             # 끝낸 단계 → 시각 (guide.gd)
var told := {}               # 할 일로 알려 준 단계 → 시각. 수첩에는 이것만 적힌다 (먼저 해 버린 일이 앞일을 알려 주지 않게)
var guide := {}              # 지금 할 일 {id, t, sub, n, all, at}
var guide_last := ""         # 방금 끝낸 일
var chap := 0                # 지금까지 열린 장
var voice := {}              # 언니 계정에서 온 전화 (voice.gd)
var tones := {}              # 언니인 척 보낼 때 쓴 말투 {웃음: ...}. 가짜 언니가 보고 배운다
var ending := {}             # 엔딩: {id, title, steps, i, epi, hint, page}

func _init(paths := ["res://data/act0.json", "res://data/act1.json", "res://data/act2.json", "res://data/act3.json", "res://data/act4.json", "res://data/guide.json", "res://data/voice.json"]) -> void:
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
			# old: 오늘 나눈 말이 없는 방의 옛 대화 길이. 새 말이 오면 그 앞에 '오늘' 줄을 넣는다
			chats[ph][id] = {"msgs": ms, "last": last, "old": -1 if today or ms.is_empty() else ms.size()}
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

# ---------- 저장 ----------
# 문 앞 대화(talk)와 엔딩은 담지 않는다: 그동안에는 저장하지 않는다 (main.gd의 can_save)
const KEEP := ["t", "mode", "chats", "sms", "calls", "got", "clues", "thoughts", "flags", "sus", "bm", "pending", "open_choice",
	"laptop_at", "pc_at", "seen_think", "report", "ded", "sconv", "lap", "det_q", "ca_next", "csms_opts", "csms_new", "task_force",
	"opened", "guided", "told", "guide_last", "chap", "tones"]

func snapshot() -> Dictionary:
	var d := {}
	for k in KEEP:
		var v = get(k)
		d[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return d

func restore(d: Dictionary) -> void:
	for k in KEEP:
		if not d.has(k):
			continue
		var v = d[k]
		if v is Dictionary or v is Array:
			v = v.duplicate(true)
		# 저장한 뒤에 새로 생긴 대화방이나 사람은 처음 상태로 둔다
		if k == "chats":
			for ph in chats:
				v[ph].merge(chats[ph])
		elif k in ["sms", "sus"]:
			v.merge(get(k))
		set(k, v)
	# 지나간 사건은 차례 번호가 아니라 시각으로 가린다 (자료가 고쳐져도 옛 저장이 어긋나지 않게)
	fired.clear()
	for i in D["events"].size():
		if sec(D["events"][i]["at"]) <= t:
			fired["e%d" % i] = true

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
	for f in c.get("noflags", []):
		if flags.has(f):
			return false
	if c.has("clue") and not clues.has(c["clue"]):
		return false
	if c.has("noclue") and clues.has(c["noclue"]):
		return false
	if c.has("seen") and not seen_think.has(c["seen"]):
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

# '새벽 3시 12분'
static func spoken(s: float) -> String:
	var m := int(s) / 60
	return ("새벽" if m < 6 * 60 else "아침") + " %d시" % (m / 60) + (" %d분" % (m % 60) if m % 60 else "")

func now() -> String:
	return hm(t)

func minute() -> int:
	return int(t) / 60

# ---------- 진행 ----------
func tick(dt: float) -> void:
	if not talk.is_empty():
		return   # 문 앞에서 이야기하는 동안은 시간이 멈춘다 (끝나면 정해진 만큼 건너뛴다)
	if not flags.has("go_first"):
		dt = clampf(sec("01:04:50") - t, 0.0, dt)   # 첫 메시지는 언니 휴대폰을 집을 때까지 기다린다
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
	if flags.has("act3") and t >= ca_next and _counter():
		any = true
	var due := pending.filter(func(p): return p["at"] <= t)
	if due.size():
		pending = pending.filter(func(p): return p["at"] > t)
		for p in due:
			_do_pending(p)
		any = true
	if flags.has("dg_door") and not flags.has("dg_gone") and talk.is_empty():
		_door_watch()
	if t >= end_t:
		flags["end"] = true
		if D.has("endings"):
			start_ending(judge_ending())
		else:
			say(D.get("end_say", "(여기까지 만들었다.)"))
		any = true
	if any:
		changed.emit()

# 시계가 기다리는 동안(할 일을 마칠 때까지, 통화 중): 이미 보낸 말의 답장과 초아의 생각은 제때 온다
const SHORT := ["msg", "fake", "seen", "smsin", "call", "report_ack", "sc", "sc_to", "think", "relogin"]

func hold_tick(dt: float) -> void:
	for p in pending:
		if p["k"] in SHORT:
			p["at"] = float(p["at"]) - dt
	ca_next -= dt
	lap["lock"] = float(lap["lock"]) - dt
	tick(0.0)

# 게임 시간을 건너뛴다 (그 사이 사건은 모두 일어난다)
func advance(s: float) -> void:
	var target := t + s
	skipping = true
	while t < target and not flags.has("end"):
		var was := t
		tick(1.0)
		if t <= was:
			break   # 시간이 멈춰 있는 동안(문 앞 대화, 첫 메시지 전)에는 기다리지 않는다
	skipping = false
	if _skip_sfx.size() and t - float(_skip_sfx[1]) < 90.0:
		sfx.emit(_skip_sfx[0])
	_skip_sfx = []

func _fire(ev: Dictionary) -> void:
	if ev.get("story_only", false) and mode != "story":
		return
	if ev.get("live", false) and skipping:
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
				say("어? '1'이 한꺼번에 없어졌어. 나 안 열었는데." if n > 1 else "어? '1'이 없어졌어. 나 안 열었는데.")
				say("가짜 언니는 아까부터 조용했는데. 그럼 누가 읽은 거야.")
				clue("pc_read")
		"det_sms":
			_det_sms()
		"det_clue":
			_det_clue(ev["id"], true)
		"quiet":
			flags["laptop_quiet"] = minute()   # 도겸이 집을 나서 창고로 간다: 노트북이 조용해진다
		"sundol":
			_sundol()
		"ring":
			Voice.ring(self, ev["id"])
		"mimic":
			_mimic()
		"window":
			_window()
		"dg_visit":
			_dg_visit()
		"cue":
			cue.emit(ev["k"])   # 자막 없는 기척 (dread.gd)
		"dg_car":
			if _dg_comes() and not flags.has("det_waiting"):
				hear("골목에서 차가 멈춘다")
		"dg_early":
			# 노크하기 3분 전부터 문 앞에 서 있다
			if _dg_comes() and not flags.has("det_waiting"):
				flags["dg_early"] = minute()
				hear("계단을 올라오는 발소리가 문 앞에서 멈춘다")
		"light":
			# 창밖이 밝아진다 (방 불을 켜 두었으면 그대로)
			if String(world.get("light", "")) != "on":
				set_world({"light": ev["v"]})
		"sisters_call":
			if judge_ending() == "sisters":
				flags["end"] = true
				start_ending("sisters")
	if ev.has("cine"):
		cine.emit(ev["cine"])
	if ev.has("offer"):
		open_choice[ev["offer"]["key"]] = ev["offer"]["id"]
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
				hear("다시 노크 두 번")
				say("누가 문 두드리는데. 형사님인가?")
		"det_sms":
			_det_sms()
		"report_ack":
			incoming("choa", "police", D["report"]["ack"])
		"sc":
			if sconv.has(p["th"]):
				sconv[p["th"]]["sleep"] = false
				_sc_run(p["th"])
		"sc_to":
			var c: Dictionary = sconv.get(p["th"], {})
			if not c.is_empty() and int(c["tok"]) == int(p["tok"]) and not c["wait"].is_empty():
				c["q"] = c["wait"].get("timeout_then", []).duplicate(true) + c["q"]
				_sc_run(p["th"])
		"sundol":
			_sundol()
		"ring":
			Voice.ring(self, p["id"])
		"det_clue":
			_det_clue(p["id"], false, p.get("name", ""))
		"think":
			say(p["t"])
		"relogin":
			if not flags.has("locked"):
				say("1분도 안 돼서 다시 들어왔네. 비밀번호가 저장돼 있나 봐.")
				_lockout()
		"end_open":
			flags["end"] = true
			start_ending("open")
		"det_or":
			# 신고했으면 형사가, 안 했으면 본인이 문자로 알려 준다
			if flags.has("reported"):
				_det_clue(p["id"], false)
			else:
				if String(p["th"]) != "":
					sms_in(p["th"], p["t"])
				clue(String(D["det_clues"][p["id"]].get("clue", "")))
	if p.has("clue") and String(p["clue"]) != "":
		clue(p["clue"])

func set_world(w: Dictionary) -> void:
	world.merge(w, true)
	world_changed.emit(w)

func hear(text: String) -> void:
	_log("[소리] " + text)
	heard.emit(text)
	if skipping:
		_skip_sfx = [text, t]   # 건너뛴 시간의 소리가 한꺼번에 쏟아지지 않게, 마지막 것만 낸다
	else:
		sfx.emit(text)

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
	notified.emit("unni", "sms:" + th, s["name"] + " (문자)", text)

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
		sundol_check()
	if sms_can_start(th):
		sms_start(th)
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

# 대화방의 말들 (옛 대화 뒤에 오늘 온 말이 있으면 사이에 '오늘' 줄)
func msgs(ph: String, id: String) -> Array:
	var c: Dictionary = chats[ph][id]
	var k := int(c["old"])
	if k > 0 and c["msgs"].size() > k:
		c["msgs"].insert(k, {"f": "day", "t": "오늘", "read": true})
		c["old"] = -1
	return c["msgs"]

# 목록에 적는 때: 오늘 것이면 시각, 아니면 날짜
func last_when(ph: String, id: String, w: String) -> String:
	var ms := msgs(ph, id)
	if int(chats[ph][id]["old"]) > 0:
		for i in range(ms.size() - 1, -1, -1):
			if ms[i]["f"] == "day":
				return ms[i]["t"]
	return w

# ---------- 초아 폰의 문자 (언니와) ----------
# 언니 폰의 '막내' 문자를 맞은편에서 본 것. 기록은 하나뿐이다
func csms() -> Array:
	var out: Array = []
	for m in sms["cho"]["msgs"]:
		var x: Dictionary = m.duplicate()
		x["f"] = {"me": "them", "them": "me"}.get(m["f"], m["f"])
		x["read"] = true
		var s := ""
		for r in PhoneUI.runs_of(String(m["t"])):
			s += r[0]
		x["t"] = s.replace("초아가 전화를", "내가 전화를")
		out.append(x)
	return out

func csms_in(text: String) -> void:
	sms["cho"]["msgs"].append({"f": "me", "t": text, "w": now(), "read": true})
	csms_new += 1
	notified.emit("choa", "csms", "언니 (문자)", text)

func csms_pick(i: int) -> void:
	var text: String = csms_opts[i]
	csms_opts = []
	sms["cho"]["msgs"].append({"f": "them", "t": text, "w": now(), "read": pro != "hall"})
	csms_sent.emit(text)
	changed.emit()

# ---------- 할 일 ----------
var task_force := {}         # 프롤로그가 정하는 할 일

func task() -> Dictionary:
	if not task_force.is_empty():
		return task_force
	return guide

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
	opened[key] = t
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
	if id == "" or clues.has(id):
		return
	clues[id] = minute()
	flashed.emit("새 단서: " + D["clues"][id]["name"])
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
	flashed.emit("수첩에 적었습니다: %s, %s '%s'" % [D["pairs"][e["pair"]], e["cat"], e["text"]])
	_log("(수첩) " + id)
	if got.has("fk_nep") and got.has("fk_hh"):
		clue("work_tone")
	changed.emit()

# 이 자리에서 아직 못 본 것이 있는가 (방의 노란 '1')
func spot_new(view: String) -> bool:
	var s0: Dictionary = D["spots"].get(view, {})
	return not s0.is_empty() and not seen_think.has(view + "|" + String(pick_alt(s0)["think"]))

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
	if view in ["C5", "C6"]:
		sundol_check()
	changed.emit()

func photo_tap(i: int) -> void:
	var p0: Dictionary = D["photos"][i]
	if p0.get("lock", false):
		album_tap()
		return
	if not p0.has("think"):
		return
	var p := pick_alt(p0)
	var key := "photo|" + String(p["think"])
	if not seen_think.has(key):
		seen_think[key] = true
		say(p["think"])
	if p.has("clue"):
		clue(p["clue"])
	for c in p.get("clues", []):
		clue(c)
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
		"memo":
			if not seen_think.has("memo"):
				seen_think["memo"] = true
				say("언니는 뭐든 메모해 놓으니까 여기 뭐가 있을 거야.")
		"settings":
			if not seen_think.has("settings"):
				seen_think["settings"] = true
				say("노트북이 로그인돼 있네. 근데 언니 노트북은 여기 있잖아. 그럼 이건 누구 거지?")
			clue("laptop")
			if flags.has("pc_woke") and not seen_think.has("pc_woke"):
				seen_think["pc_woke"] = true
				say("PC도 켜져 있어. 이거 언니 회사 자리에 있는 건데 이 새벽에 누가 쓰는 거지?")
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
	flags["chose_" + String(open_choice[ph + "/" + chat])] = minute()
	open_choice.erase(ph + "/" + chat)
	var o: Dictionary = ch["opts"][i]
	var c: Dictionary = chats[ph][chat]
	var lines: Array = [o["t"]]
	lines.append_array(o.get("more", []))
	for ln in lines:
		c["msgs"].append({"f": "me", "t": ln, "w": now(), "read": false})
		_log("(초아) %s: %s" % [chat, ln])
	c["last"] = t
	if chat == "unni":
		for ln in lines:
			chats["unni"]["cho"]["msgs"].append({"f": "them", "t": ln, "w": now(), "read": false})
		# 가짜 언니가 노트북에서 곧바로 읽는다 (차로 움직이는 동안은 못 읽는다)
		if not (flags.has("laptop_quiet") and not flags.has("sundol_in")):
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
	if o.get("push", false):
		_push()
	# 3막: 가짜 언니를 밀어붙일 기회는 다른 답을 고른 뒤에도 남아 있다
	var key := ph + "/" + chat
	if key == "choa/unni" and flags.has("act3") and not flags.has("pushed") and not flags.has("sundol_in") and not open_choice.has(key):
		open_choice[key] = "c_push2"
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
	if k.has("flag"):
		flags[k["flag"]] = minute()
	if k.get("sms", false):
		# 문자로 보낸다: 메신저 계정에 남지 않아 범인은 모른다
		sms_out(chat, text)
		Voice.sent(self, chat)
		changed.emit()
		return
	var c: Dictionary = chats["unni"][chat]
	c["msgs"].append({"f": "me", "t": text, "w": now(), "read": false})
	c["last"] = t
	_log("(보냄) %s: %s" % [chat, text])
	flags["sent_any"] = minute()
	if String(s["웃음"]) != "" and slot_applies("웃음", k):
		tones["웃음"] = s["웃음"]
	Voice.sent(self, chat)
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
	if flags.has("loc_ready"):
		# 위치를 알아낸 뒤의 신고: 형사는 원룸에 오지 않고 전화로만 받는다 (4-2)
		c["msgs"].append({"f": "note", "t": "%s 112에 위치를 알렸다" % now()})
		c["last"] = t
		flags["det_done"] = minute()
		_log("(신고) 위치를 알고 신고: 형사는 오지 않는다")
		flashed.emit("신고했습니다. 언니가 있는 곳을 알렸습니다")
		_det_clue("report_loc", false)
		_det_flush(60.0)
		changed.emit()
		return
	if how == "call":
		c["msgs"].append({"f": "note", "t": "%s 112에 전화해서 2분 동안 통화했다" % now()})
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
	flashed.emit("신고했습니다. 형사가 오기로 했습니다")
	changed.emit()

func _det_arrive() -> void:
	if flags.has("dg_early") or (flags.has("dg_door") and not flags.has("dg_gone")):
		flags.erase("dg_early")
		# 도겸이 문 앞에 있을 때 형사가 오면 도겸이 먼저 자리를 뜬다
		hear("누가 계단을 올라오는 소리에 문 앞의 발소리가 급히 멀어진다")
		flags["dg_saw_det"] = minute()
		flags["dg_gone"] = minute()
	flags["det_waiting"] = minute()
	hear("복도 발소리, 노크 두 번")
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
	talk = {"id": id, "q": D["talks"][id].duplicate(true), "cur": {}, "sel": [], "shown": [], "time": 0, "used": {}}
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
			var ok: bool = cond(st["when"]) if st["when"] is Dictionary else flags.has(st["when"])
			var br: Array = st.get("then", []) if ok else st.get("else", [])
			talk["q"] = br.duplicate(true) + q
			q = talk["q"]
			continue
		if st.has("time"):
			talk["time"] += int(st["time"])
			continue
		if st.has("stall"):
			# 문 앞에서 시간 끌기: 대화 속 시각이 흐른다. 경찰이 오거나 도겸이 떠날 수 있다
			talk["time"] += int(st["stall"])
			if st.get("keep", false):
				flags["dg_engaged"] = talk_now()   # 대답해 주면 도겸은 조금 더 기다린다
			_stall_check()
			q = talk["q"]
			continue
		if st.has("opts") and st.has("until") and flags.has(st["until"]):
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
			if st["say"] == "소리":
				sfx.emit(String(st["t"]))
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
	if id == "dg":
		flags["dg_quit"] = t
	changed.emit()
	if mins > 0:
		advance(mins * 60.0)
	if id == "det" and t >= sec("03:00"):
		pending.append({"at": t + 300, "k": "det_sms"})
	if id == "dg" and flags.has("told_dg") and flags.has("gave_laptop") and not flags.has("door_open"):
		_apply_set({"door_open": true})   # 도겸에게 정체를 밝힌 뒤 문을 열었다
	if id == "det":
		# 형사가 오기 전에 생긴 일은 이야기를 마친 뒤 차례로 문자로 온다
		_det_flush(420.0)

func _apply_set(x: Dictionary) -> void:
	var tn := talk_now() if not talk.is_empty() else t
	if x.has("flag2"):
		flags[x["flag2"]] = minute()
	if x.has("fake"):
		_fake(x["fake"][0], x["fake"][1])
	if x.has("door_open"):
		# 언니 휴대폰까지 건넸다 (또는 도겸에게 정체를 밝힌 뒤 문을 열었다): 열린 문
		flags["door_open"] = minute()
		var at41 := maxf(tn + 60.0, sec("05:41"))
		pending.append({"at": at41, "k": "fake", "chat": "cho", "t": "막내야 고마워"})
		pending.append({"at": at41 + 60.0, "k": "end_open"})
	if x.has("spook"):
		flags["dg_spooked"] = tn
	if x.has("eta"):
		flags["police_eta"] = minf(float(flags.get("police_eta", 1e9)), tn + float(x["eta"]) * 60.0)
	if x.has("name_dg"):
		flags["culprit_sent"] = "윤도겸"
		flags["culprit_at"] = int(tn) / 60
		flags["det_on_dg"] = int(tn) / 60
	if x.has("accuse"):
		# 정체를 들켰다: 도겸이 달아난다. 경찰이 근처에 있으면 붙잡힌다
		if float(flags.get("police_eta", 1e9)) <= tn + 600.0:
			talk["q"] = D["talks"]["dg_caught"].duplicate(true) + talk["q"]
		else:
			flags["dg_fled"] = minute()
			flags["dg_gone"] = minute()
			flags["talk_out"] = minute()
			set_world({"intercom": "0"})
	if x.has("arrest"):
		_arrest()
	if x.has("call"):
		missed_call(x["call"])
	if x.has("det_later"):
		var dl: Dictionary = x["det_later"]
		pending.append({"at": t + float(dl["in"]), "k": "det_or", "id": dl["id"], "th": dl.get("th", ""), "t": dl.get("t", "")})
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

# 지금 고를 수 있는 답 (번호). cond, once를 거른다
func talk_opts() -> Array:
	var c: Dictionary = talk.get("cur", {})
	var out: Array = []
	if not c.has("opts"):
		return out
	for i in c["opts"].size():
		var o: Dictionary = c["opts"][i]
		if o.get("once", false) and talk["used"].has(o["t"]):
			continue
		if cond(o.get("cond")):
			out.append(i)
	return out

func talk_now() -> float:
	return t + float(talk.get("time", 0)) * 60.0

func talk_opt(i: int) -> void:
	var cur: Dictionary = talk["cur"]
	var o: Dictionary = cur["opts"][i]
	talk["used"][o["t"]] = true
	_log("(초아) " + String(o["t"]))
	if o.has("flag"):
		flags[o["flag"]] = minute()
	if o.has("sus"):
		_sus(o["sus"][0], int(o["sus"][1]), o["t"])
	if o.has("bm"):
		_bm(int(o["bm"]), o["t"])
	var nq: Array = o.get("then", []).duplicate(true)
	if cur.get("loop", false):
		nq.append(cur)
	talk["q"] = nq + talk["q"]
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

const DED_CARDS := 4          # 작은 물음 하나에 늘어놓는 단서 수

func _ded_st(id: String) -> Dictionary:
	if not ded.has(id):
		ded[id] = {"tries": 0, "msg": "", "done": {}, "out": {}, "aout": []}
	return ded[id]

# 이 물음을 이루는 작은 물음들. 가진 단서에 따라 빠지는 것이 있다
func ded_links(id: String) -> Array:
	return D["deduce"][id]["links"].filter(func(l): return cond(l.get("if")))

# 지금 풀 작은 물음. 다 풀었으면 빈 사전 (마지막 답을 고를 차례)
func ded_link(id: String) -> Dictionary:
	var st := _ded_st(id)
	for l in ded_links(id):
		if not st["done"].has(l["id"]):
			return l
	return {}

func _ded_have(l: Dictionary) -> Array:
	return l["ok"].filter(func(c): return clues.has(c))

# 작은 물음에 늘어놓을 단서 넉 장: 맞는 것 하나와 헷갈리는 것 셋. 모은 단서에서만 고른다
func ded_cards(id: String) -> Array:
	var l := ded_link(id)
	if l.is_empty():
		return []
	var out: Array = _ded_have(l).slice(0, 1)
	var st := _ded_st(id)
	var most := DED_CARDS - (1 if out.is_empty() else 0)      # 맞는 단서를 못 찾았으면 한 자리는 '아직 못 찾았다'
	for c in l["with"].filter(func(c): return clues.has(c)) + clues.keys():
		if out.size() >= most:
			break
		if not c in out and not c in l["ok"] and not c in st["done"].values():
			out.append(c)
	var salt := id + String(l["id"])
	out.sort_custom(func(x, y): return (x + salt).hash() < (y + salt).hash())
	return out

# 작은 물음에 단서 하나로 답한다. 맞으면 다음 물음으로, 틀리면 그 단서만 지워지고 까닭을 말해 준다. 시간은 가지 않는다
func ded_pick(id: String, c: String) -> bool:
	var l := ded_link(id)
	if l.is_empty() or solved(id):
		return false
	var st := _ded_st(id)
	if c in l["ok"]:
		st["done"][l["id"]] = c
		st["msg"] = ""
		_log("(추리) %s %s 맞음: %s" % [id, l["id"], c])
		if ded_link(id).is_empty() and not D["deduce"][id].has("answers"):
			_ded_solve(id)
		changed.emit()
		return true
	if not st["out"].has(l["id"]):
		st["out"][l["id"]] = []
	if not c in st["out"][l["id"]]:
		st["out"][l["id"]].append(c)
		st["tries"] = int(st["tries"]) + 1
	st["msg"] = String(l.get("no", {}).get(c, "이 물음이랑은 상관없는 것 같아. 다른 걸 보자."))
	_log("(추리) %s %s 틀림: %s" % [id, l["id"], c])
	changed.emit()
	return false

# 단서를 못 찾은 채 넘어간다 (이름을 고르는 물음에서만)
func ded_skip(id: String) -> void:
	var l := ded_link(id)
	if l.is_empty() or not D["deduce"][id].get("accuse", false):
		return
	_ded_st(id)["done"][l["id"]] = ""
	_ded_st(id)["msg"] = ""
	changed.emit()

func _ded_solve(id: String) -> void:
	var d: Dictionary = D["deduce"][id]
	flags["solved_" + id] = minute()
	_ded_st(id)["msg"] = ""
	flashed.emit("추리를 풀었습니다")
	say(String(d["ok"]))
	_log("(추리) %s 맞힘" % id)
	Guide.forget(self, "solved_" + id)
	if d.get("accuse", false):
		flags["culprit"] = d["answers"][int(d["correct"])]
		_det_clue("culprit_dg", false)
	if d.get("place", false):
		_loc_found()
	changed.emit()

# 마지막 답. 틀리면 왜 아닌지 말해 준다. 이름을 고르는 물음은 틀린 이름도 형사에게 간다
func ded_answer(id: String, i: int) -> bool:
	var d: Dictionary = D["deduce"][id]
	if solved(id) or not ded_link(id).is_empty() or not d.has("answers"):
		return false
	if i == int(d["correct"]):
		_ded_solve(id)
		return true
	var st := _ded_st(id)
	st["tries"] = int(st["tries"]) + 1
	if not i in st["aout"]:
		st["aout"].append(i)
	if d.get("accuse", false):
		# 고치지 않으면 '엇갈림'으로 간다
		var name: String = d["answers"][i]
		flags["culprit"] = name
		flags["culprit_at"] = minute()
		flags["misled"] = int(st["tries"])
		_det_clue("culprit_wrong", false, name)
		st["msg"] = "형사한테 %s 이름을 말했다. 근데 단서랑은 잘 안 맞는 것 같다. 이름은 고칠 수 있다." % name
		advance(600.0)
	else:
		st["msg"] = String(d["no"][i])
	_log("(추리) %s 틀린 답: %s" % [id, d["answers"][i]])
	changed.emit()
	return false

# ---------- 문자로 나누는 대화 (3막: 정체를 밝히고 손잡기, 목소리 ③) ----------
# 범인은 문자를 못 본다. 그러나 정체를 밝힌 상대가 범인이거나 범인에게 말을 옮기면 그 말은 범인에게 간다.
func sms_can_start(th: String) -> bool:
	var st: Dictionary = D.get("sms_talks", {}).get(th, {})
	return not st.is_empty() and not sconv.has(th) and cond(st.get("cond"))

func sms_start(th: String) -> void:
	sconv[th] = {"q": D["sms_talks"][th]["steps"].duplicate(true), "wait": {}, "sleep": false, "used": {}, "tok": 0}
	_sc_run(th)

func _sc_run(th: String) -> void:
	var c: Dictionary = sconv[th]
	c["wait"] = {}
	while c["q"].size():
		var st: Dictionary = c["q"][0]
		if st.has("in"):
			if not st.get("_ready", false):
				st["_ready"] = true
				c["sleep"] = true
				pending.append({"at": t + float(st.get("after", 20)), "k": "sc", "th": th})
				changed.emit()
				return
			c["q"].pop_front()
			sms_in(th, st["in"])
			if st.has("clue"):
				clue(st["clue"])
			continue
		c["q"].pop_front()
		if st.has("set"):
			_apply_set(st["set"])
		elif st.has("when"):
			var ok: bool = cond(st["when"]) if st["when"] is Dictionary else flags.has(st["when"])
			c["q"] = (st.get("then", []) if ok else st.get("else", [])).duplicate(true) + c["q"]
		elif st.has("think"):
			say(st["think"])
		elif st.has("opts"):
			if st.has("until") and flags.has(st["until"]):
				continue
			c["wait"] = st
			c["tok"] = int(c["tok"]) + 1
			if st.has("timeout"):
				pending.append({"at": t + float(st["timeout"]), "k": "sc_to", "th": th, "tok": c["tok"]})
			changed.emit()
			return
	changed.emit()

# 지금 고를 수 있는 답 (번호)
func sms_opts(th: String) -> Array:
	if sms_can_start(th):
		sms_start(th)   # 창을 열어 둔 채 3막이 시작돼도 대화가 열린다
	var c: Dictionary = sconv.get(th, {})
	if c.is_empty() or c["sleep"] or c["wait"].is_empty():
		return []
	var out: Array = []
	var w: Dictionary = c["wait"]
	for i in w["opts"].size():
		var o: Dictionary = w["opts"][i]
		if o.get("once", false) and c["used"].has(o["t"]):
			continue
		if cond(o.get("cond")):
			out.append(i)
	return out

func sms_waiting(th: String) -> bool:
	return sconv.has(th) and sconv[th]["sleep"]

func sms_pick(th: String, i: int) -> void:
	var c: Dictionary = sconv[th]
	var w: Dictionary = c["wait"]
	var o: Dictionary = w["opts"][i]
	c["used"][o["t"]] = true
	sms_out(th, o["t"])
	Voice.sent(self, th)
	if o.has("bm"):
		_bm(int(o["bm"]), "(문자) " + String(o["t"]))
	if o.has("flag"):
		flags[o["flag"]] = minute()
	var nq: Array = o.get("then", []).duplicate(true)
	if w.get("loop", false):
		nq.append(w)
	c["q"] = nq + c["q"]
	_sc_run(th)

# ---------- 범인의 반격 (시나리오 3-8) ----------
func _counter() -> bool:
	for lv in [30, 60, 90, 100]:
		var k := "ca%d" % lv
		if bm < lv or flags.has(k):
			continue
		if flags.has("told_dg"):
			flags[k] = minute()   # 도겸은 조력자인 척한다. 반격하지 않고 05:30을 기다린다
			continue
		if lv < 100 and flags.has("laptop_quiet") and not flags.has("sundol_in"):
			return false          # 운전 중: 노트북을 볼 수 없다
		flags[k] = minute()
		ca_next = t + 180.0
		_log("(반격) 범인 의심도 %d" % lv)
		var F: Dictionary = D["fake_lines"]
		match lv:
			30:
				_fake("cho", F["ca30_maknae"] if flags.has("fake_learned_maknae") else F["ca30"])
				open_choice["choa/unni"] = "c_ca30"
			60:
				_fake("hn", F["ca60"])
			90:
				_fake("cho", F["ca90"])
				say("내가 언니 폰 들고 있는 거 다 알고 있어.")
			100:
				_lockout()
		return true
	return false

# 초아가 설정에서 '다른 기기 모두 로그아웃'을 눌렀다 (15-1).
# 노트북은 쫓겨나지만, 노트북에 저장된 비밀번호로 1분도 안 돼 다시 들어와 비밀번호를 바꾼다.
func logout_all() -> void:
	if flags.has("logout_self") or flags.has("locked"):
		return
	flags["logout_self"] = minute()
	_log("(로그아웃) 초아가 다른 기기를 모두 로그아웃시켰다")
	say("됐다. 노트북도 회사 PC도 다 로그아웃됐어.")
	pending.append({"at": t + 50.0, "k": "relogin"})
	changed.emit()

func _lockout() -> void:
	flags["locked"] = minute()
	pending = pending.filter(func(p): return p["k"] != "sundol")
	_log("(잠금) 언니 계정 비밀번호가 바뀌었다")
	notified.emit("unni", "chats", "말풍선", "다른 기기에서 로그아웃했습니다.")
	say("뭐야, 로그아웃됐어. 비밀번호를 바꿨나 봐. 이제 말풍선은 아예 못 쓰잖아.")
	say("그래도 문자랑 사진, 메모는 볼 수 있어. 노트북도 있고.")

# ---------- 밀어붙이기와 순돌이 문장 (3-9, 4-1) ----------
func _push() -> void:
	if flags.has("pushed"):
		return
	flags["pushed"] = minute()
	flags["laptop_quiet"] = minute()
	var at := clampf(t + 45.0 * 60.0, sec("03:50"), sec("04:40"))
	pending.append({"at": at, "k": "sundol"})
	_log("(밀어붙임) 순돌이 문장 %s" % hm(at))
	if mode == "story":
		pending.append({"at": t + 240, "k": "think", "t": "왜 갑자기 조용하지. 어디 가는 건가."})

func _sundol() -> void:
	if flags.has("sundol_in") or flags.has("locked"):
		return
	flags["sundol_in"] = minute()
	hear("내 폰에서 진동 소리, 책상 위 언니 폰도 짧게 울린다")
	_fake("cho", D["fake_lines"]["sundol"])
	open_choice["choa/unni"] = "c_sundol"
	pending.append({"at": t + 180.0, "k": "ring", "id": "c2"})   # 창고에서, 언니 폰이 어디 있는지 들어 보려고 건다

# 03:45 가짜 언니의 말투가 바뀐다. 플레이어가 언니인 척 쓴 웃음을 보고 따라 한다. 쓴 적이 없으면 옛 대화를 보고 배운다
func _mimic() -> void:
	var w := String(tones.get("웃음", ""))
	_fake("cho", "막내 안 자지 " + (w if w != "" else "ㅋㅋ"))
	flags["mimic"] = minute()
	pending.append({"at": t + 40.0, "k": "think", "t": ("웃는 게 바뀌었어. 아까 내가 언니인 척 보낼 때 '%s'라고 썼는데. 내가 쓴 걸 보고 배우는 거야." % w)
		if w.begins_with("ㅋ") else "계속 'ㅎㅎ'만 쓰더니 갑자기 'ㅋㅋ'래. 언니가 나한테 쓰던 말투야. 옛날 대화를 올려다보고 있는 거야."})

# 05:26 골목에 선 차에서 창을 올려다본다. 불이 켜졌는지를 아는 사람이 보낸 말이다
func _window() -> void:
	if not _dg_comes() or flags.has("det_waiting") or flags.has("told_dg"):
		return
	var lit := String(world.get("light", "")) == "on"
	flags["window"] = minute()
	_fake("cho", "막내 아직 안 자네" if lit else "막내 이제 자네")
	pending.append({"at": t + 26.0, "k": "think", "t": "안 자는 걸 어떻게 알아. 우리 집 불 켜진 걸 보고 있는 거야?" if lit else "불 꺼진 걸 어떻게 알아. 밖에서 우리 집 창문을 보고 있는 거야?"})

# 스스로 알아챘을 때 (1-4 문자를 다시 열거나, 순돌이 사진을 다시 보면) 생각이 한꺼번에 터진다
func sundol_check() -> void:
	if not flags.has("sundol_in") or flags.has("sundol_real"):
		return
	flags["sundol_real"] = minute()
	flags["d5_open"] = minute()
	for th in D["sundol_real"]:
		say(th)
	clue("sundol_alive")
	for th in D["sundol_sigol"]:
		say(th)

# ---------- 형사의 문자 (신고했을 때) ----------
# timed: 정해진 시각의 경찰 단서. 신고하지 않았으면 오지 않고, 형사를 아직 못 만났으면 만난 뒤로 미룬다
func _det_clue(id: String, timed: bool, name := "") -> void:
	if timed and not flags.has("reported"):
		return
	if not flags.has("det_done"):
		det_q.append([id, name])
		return
	var x: Dictionary = D["det_clues"][id]
	for line in x["t"]:
		incoming("choa", "det", String(line).replace("{name}", name))
	for th in x.get("think", []):
		say(th)
	clue(String(x.get("clue", "")))
	if id == "culprit_dg" or id == "culprit_wrong":
		flags["culprit_sent"] = "윤도겸" if id == "culprit_dg" else name
		flags["culprit_at"] = minute()
	if id == "culprit_dg":
		flags["det_on_dg"] = minute()
		if t < sec("05:45"):
			# 형사가 원룸 근처에서 기다린다: 도겸이 오면 05:38쯤 (늦게 넘겼으면 8분 뒤)
			flags["police_eta"] = maxf(sec("05:38"), t + 480.0)
	if id == "loc" or id == "report_loc":
		flags["loc_at"] = minute()
		_log("(위치) 형사에게 넘김 → 구조 %s" % hm(t + 3000.0))

# ---------- 언니 노트북 (3-7) ----------
func lap_locked() -> bool:
	return t < float(lap["lock"])

func lap_try(pw: String) -> bool:
	if lap["open"] or lap_locked():
		return lap["open"]
	var L: Dictionary = D["laptop"]
	if pw.strip_edges().to_lower().replace(" ", "") == String(L["pw"]):
		lap["open"] = true
		lap["msg"] = ""
		flags["lap_open"] = minute()
		_log("(노트북) 열림")
		for th in L["open_think"]:
			say(th)
		changed.emit()
		return true
	lap["tries"] = int(lap["tries"]) + 1
	var n: int = lap["tries"]
	lap["msg"] = L["wrong"][mini(n, 3) - 1]
	_log("(노트북) 틀림 %d: %s" % [n, pw])
	if n >= 3:
		lap["lock"] = t + 300.0
		lap["tries"] = 0
	if n == 2 and mode == "story":
		say(L["story_hint"])
	changed.emit()
	return false

func lap_file(id: String) -> void:
	for f in D["laptop"]["files"]:
		if f["id"] == id:
			lap["seen"][id] = true
			clue(f["clue"])
			if id == "fri" and not seen_think.has("lap_fri"):
				seen_think["lap_fri"] = true
				say("시골집 B열? 다인 씨가 말하던 그 시골집인가 봐.")
	changed.emit()

# 고발 자료 보내기: 형사(만났으면 언제든), 하늬(메일 주소를 들었으면)
func evidence_targets() -> Array:
	var out: Array = []
	if flags.has("det_done") or flags.has("reported"):
		out.append(["det", "염기준 형사"])
	if flags.has("hn_mail"):
		out.append(["hn", "하늬"])
	return out

func send_evidence(to: String) -> void:
	var key := "evidence_" + to
	if flags.has(key):
		return
	flags[key] = minute()
	flags["evidence_sent"] = minute()
	_log("(자료 보냄) " + to)
	flashed.emit(("형사" if to == "det" else "하늬") + "한테 자료를 보냈습니다")
	if to == "det":
		_det_clue("evidence", false)
	else:
		pending.append({"at": t + 90, "k": "smsin", "th": "hn", "t": "다 받았음 이제 폰이랑 노트북 뺏겨도 자료는 남음"})
	changed.emit()

# ---------- 메모와 '자료' 앨범 ----------
func memo_open(i: int) -> void:
	var n: Dictionary = D["memo"]["notes"][i]
	if n.has("clue"):
		clue(n["clue"])
	var key := "memo%d" % i
	if not seen_think.has(key) and i < D["memo"]["think"].size():
		seen_think[key] = true
		say(D["memo"]["think"][i])
	changed.emit()

func album_open() -> bool:
	return flags.has("jaryo_open")

func album_tap() -> void:
	if album_open():
		return
	if not flags.has("act3"):
		if not seen_think.has("album_locked"):
			seen_think["album_locked"] = true
			say(D["album_locked_think"])
		return
	album_unlock()

# '자료' 앨범: 잠금 번호를 맞히면 연다 (번호 칸은 phone_ui가 그린다)
func album_unlock() -> void:
	if album_open():
		return
	flags["jaryo_open"] = minute()
	for th in D["album_open_think"]:
		say(th)
	changed.emit()

# 주원이 답장 미리보기에 한 줄 평을 붙인다 (3-2, 주원과 손잡았을 때)
const COACH := {"대답": "초롱이는 대답 그렇게 안 해", "호칭": "그 사람한텐 그렇게 안 불러", "말끝": "말끝이 이상해 초롱이는 그렇게 안 써",
	"웃음": "초롱이는 그렇게 안 웃어", "하트": "하트는 빼", "맞춤법": "초롱이는 그거 맨날 틀리게 써"}
const COACH_MJ := {"대답": "초롱이는 그럴 때 웅이라고 해", "호칭": "나한텐 주원아라고 불러", "말끝": "그건 너무 딱딱해", "웃음": "ㅋ는 네 개 써"}

func coach(chat: String, k: Dictionary, s: Dictionary) -> String:
	if not flags.has("mj_coach") or k.is_empty() or k.get("sms", false):
		return ""
	var P: Dictionary = D["profiles"].get(chat, {})
	if P.is_empty():
		return ""
	var ok: Dictionary = P.get("ok", {})
	for slot in SLOTS:
		if not slot_applies(slot, k) or not P.get("bad", {}).has(slot):
			continue
		var v: String = s[slot]
		var fine: bool = (v in ok[slot]) if ok.has(slot) else (v == BASE[slot])
		if not fine:
			return "주원: " + String(COACH_MJ.get(slot, COACH[slot]) if chat == "mj" else COACH[slot])
	if build(k, s).length() > 24:
		return "주원: 너무 길어"
	return "주원: 오 초롱이 같아"

func _det_flush(after: float) -> void:
	for i in det_q.size():
		var q: Array = det_q[i]
		if q[0] == "loc" and flags.has("loc_at"):
			continue
		pending.append({"at": t + after + i * 60, "k": "det_clue", "id": q[0], "name": q[1]})
	det_q = []

# ---------- 4막: 위치를 넘긴다 (4-2) ----------
func _loc_found() -> void:
	flags["loc_ready"] = minute()
	if flags.has("det_done"):
		_det_clue("loc", false)
	elif flags.has("reported"):
		det_q.append(["loc", ""])   # 형사를 만난 뒤 넘긴다
	else:
		say("빨리 경찰에 알려야 돼. 내 폰으로 112에 신고하면 돼.")

# ---------- 4막: 05:30 문 앞 (4-3) ----------
# 계정을 잠갔거나 순돌이 문장이 들켰으면 오지 않는다
func _dg_comes() -> bool:
	return not (flags.has("locked") or flags.has("sundol_blown") or flags.has("door_open"))

func _dg_visit() -> void:
	var early := flags.has("dg_early")
	flags.erase("dg_early")
	if not _dg_comes():
		if early:
			hear("발소리가 계단을 내려가며 멀어진다")   # 서 있는 동안 계정이 잠겼다
		return
	if flags.has("det_waiting") and not flags.has("det_done"):
		# 형사가 문 앞에 서 있다: 도겸은 복도 끝에서 돌아선다
		hear("복도 발소리가 다가오다가 멈추고 다시 멀어진다")
		flags["dg_saw_det"] = minute()
		flags["dg_gone"] = minute()
		return
	flags["dg_door"] = minute()
	flags["dg_at"] = t
	hear("노크 세 번" if early else "복도 발소리, 노크 세 번")
	set_world({"intercom": "suit"})
	if flags.has("det_on_dg") and not flags.has("police_eta"):
		flags["police_eta"] = sec("05:38")

# 도겸이 떠나는 시각: 05:45. 초아가 대답해 주면 마지막 대답 뒤 6분까지 (06:00을 넘지 않는다).
# 언니한테 전화하겠다고 하면 3분 뒤에 떠난다.
func _dg_leave_at() -> float:
	var leave := sec("05:45")
	if flags.has("dg_engaged"):
		leave = clampf(float(flags["dg_engaged"]) + 360.0, leave, sec("06:00"))
	if flags.has("dg_spooked"):
		leave = minf(leave, float(flags["dg_spooked"]) + 180.0)
	return leave

func _stall_check() -> void:
	var now := talk_now()
	var eta := float(flags.get("police_eta", 1e9))
	var leave := _dg_leave_at()
	if now >= eta and eta <= leave:
		talk["q"] = D["talks"]["dg_arrest"].duplicate(true)
	elif now >= leave:
		talk["q"] = D["talks"]["dg_leave"].duplicate(true)

# 문 앞 대화 밖에서도: 기다리는 도겸에게 경찰이 오거나, 05:45에 떠난다
func _door_watch() -> void:
	var eta := float(flags.get("police_eta", 1e9))
	var leave := _dg_leave_at()
	if t >= eta and eta <= leave:
		hear("계단을 올라오는 여러 사람의 발소리. \"윤도겸 씨.\"")
		_arrest()
	elif t >= leave:
		hear("문 앞의 발소리가 멀어진다")
		flags["dg_gone"] = minute()
		set_world({"intercom": "0"})
	elif not flags.has("dg_lever") and not skipping and leave - t > 60.0 and t - _dg_since() >= 150.0:
		# 문을 열어 주지 않으면 한 번, 있는 힘껏 두드린다. 그리고 다시 정중해진다
		flags["dg_lever"] = minute()
		flags["dg_pound"] = t
		cue.emit("pound")
	elif flags.has("dg_pound") and not flags.has("dg_voice") and t - float(flags["dg_pound"]) >= 40.0:
		flags["dg_voice"] = minute()
		hear("문밖에서 \"초아 씨, 안에 계신 거 알아요.\"")

# 도겸이 마지막으로 말을 걸거나 노크한 때
func _dg_since() -> float:
	return maxf(float(flags.get("dg_at", 1e9)), float(flags.get("dg_quit", 0.0)))

func _arrest() -> void:
	if flags.has("dg_arrested"):
		return
	flags["dg_arrested"] = minute()
	flags["dg_gone"] = minute()
	flags["talk_out"] = minute()
	set_world({"intercom": "0"})
	_log("(체포) 윤도겸")
	if flags.has("det_done"):
		pending.append({"at": t + 60.0, "k": "det_clue", "id": "arrest", "name": ""})

# ---------- 엔딩 (17장) ----------
func evidence_kept() -> bool:
	return flags.has("evidence_sent") or not (flags.has("gave_laptop") or flags.has("gave_phone"))

func judge_ending() -> String:
	if flags.has("door_open") or (flags.has("told_dg") and flags.has("gave_laptop")):
		return "open"
	var loc_ok: bool = flags.has("loc_at") and int(flags["loc_at"]) <= 6 * 60 + 10
	if flags.has("locked") and not loc_ok:
		return "locked"
	var c := str(flags.get("culprit_sent", ""))
	if c != "" and c != "윤도겸":
		return "cross"
	if loc_ok and c == "윤도겸" and evidence_kept():
		return "sisters"
	return "late"

func start_ending(id: String) -> void:
	if not ending.is_empty():
		return
	talk = {}
	# 갈래를 고르는 깃발
	var c := str(flags.get("culprit_sent", ""))
	if flags.has("loc_at"):
		flags["v_loc"] = 1
	if id == "late":
		if flags.has("loc_at"):
			if int(flags["loc_at"]) > 6 * 60 + 10:
				flags["v_late_loc"] = 1
			elif c == "":
				flags["v_no_culprit"] = 1
			else:
				flags["v_lost_ev"] = 1
		else:
			flags["v_no_loc"] = 1
	if id == "cross":
		flags["v_x_" + String(D["names_id"].get(c, ""))] = 1
	if flags.has("dg_arrested") or int(flags.get("culprit_at", 9999)) < 5 * 60 + 30:
		flags["v_early"] = 1
	var E: Dictionary = D["endings"][id]
	ending = {"id": id, "title": E["title"], "i": 0, "page": 0, "hint": E["hint"], "at": now(),
		"steps": E["steps"].filter(func(x): return cond(x.get("cond"))),
		"epi": E["epi"].filter(func(x): return cond(x.get("cond")))}
	_log("(엔딩) " + String(E["title"]))
	changed.emit()

func ending_next() -> void:
	if ending.is_empty():
		return
	if int(ending["page"]) == 0:
		ending["i"] = int(ending["i"]) + 1
		if int(ending["i"]) >= ending["steps"].size():
			ending["i"] = ending["steps"].size() - 1
			ending["page"] = 1 if ending["epi"].size() else 2
	elif int(ending["page"]) == 1:
		ending["page"] = 2
	changed.emit()

# 엔딩 뒤 성적표: 말투 수집률, 추리 정리 기록
func record() -> Dictionary:
	var dd: Array = []
	for id in D["deduce"]:
		var st: Dictionary = ded.get(id, {})
		dd.append([D["deduce"][id]["q"], flags.get("solved_" + id, -1), int(st.get("tries", 0))])
	return {"got": got.size(), "all": D["exprs"].size(), "ded": dd}
