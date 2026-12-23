# 할 일 안내: 지금 할 일 하나를 고르고, 그 일을 할 자리(방, 휴대폰, 수첩)를 알려 준다. 자료는 data/guide.json
#
# [확정] 한 번에 하나만 보여 준다. 추리는 플레이어가 하지만, 무엇을 보고 무엇을 풀지는 늘 화면에 있다.
# 끝낸 단계(S.guided)는 되돌아오지 않는다. 시계가 기다려 주는 자리(holds)는 main.gd가 제 빠르기일 때만 지킨다.
class_name Guide
extends RefCounted

static func find(S: Story, id: String) -> Dictionary:
	for s in S.D["steps"]:
		if s["id"] == id:
			return s
	return {}

# ---------- 끝났는가 ----------
static func met(S: Story, a: String) -> bool:
	for one in a.split("|"):
		if _one(S, one):
			return true
	return false

static func _one(S: Story, a: String) -> bool:
	var k := a.get_slice(":", 0)
	var v := a.substr(k.length() + 1)
	match k:
		"open":
			var key := v.get_slice("@", 0)
			if not S.opened.has(key):
				return false
			var when := v.substr(key.length() + 1)
			if when.begins_with("flag:"):
				return S.flags.has(when.substr(5))   # 그 깃발이 서기 전에 본 것은 지운다 (forget)
			return when == "" or float(S.opened[key]) >= Story.sec(when)
		"app": return S.seen_think.has(v)
		"spot": return not S.spot_new(v)
		"clue": return S.clues.has(v)
		"got": return S.got.has(v)
		"flag": return S.flags.has(v)
		"ded": return S.solved(v)
		"chose": return S.flags.has("chose_" + v)
	return false

# 다시 읽어야 하는 대화방: 깃발이 선 다음에 연 것만 친다
static func forget(S: Story, flag: String) -> void:
	for s in S.D["steps"]:
		for a in s["need"]:
			if String(a).begins_with("open:") and String(a).ends_with("@flag:" + flag):
				S.opened.erase(String(a).substr(5).get_slice("@", 0))

static func done(S: Story, s: Dictionary) -> bool:
	if s["need"].is_empty():
		return false
	return S.guided.has(s["id"]) or s["need"].all(func(a): return met(S, a))

# ---------- 지금 할 수 있는가 ----------
static func live(S: Story, s: Dictionary) -> bool:
	if s.has("from") and S.t < Story.sec(s["from"]):
		return false
	if s.has("until") and S.t >= Story.sec(s["until"]):
		return false
	if not S.cond(s.get("if")):
		return false
	if s.get("gate", false) and not (S.flags.has("act3") and (S.solved("d4") or S.flags.has("culprit_sent") or S.t >= Story.sec("05:05"))):
		return false
	if s.get("can", "") == "evidence" and S.evidence_targets().is_empty():
		return false
	# 건넸거나 잠긴 휴대폰으로 하는 일은 시키지 않는다
	for w in where(S, s):
		if w.get("ph", "") == "unni" and (S.flags.has("gave_phone") or (S.flags.has("locked") and w.get("app", "") in ["chats", "settings"])):
			return false
	return true

# ---------- 어디서 하는가 ----------
# [{ph, app, id, expr, write} | {view: [...]} | {book: 쪽}]
static func where(S: Story, s: Dictionary) -> Array:
	if s.has("at"):
		return s["at"] if s["at"] is Array else [s["at"]]
	if s.has("ded"):
		return [{"book": 3}]
	var out: Array = []
	for a in s.get("need", []):
		if met(S, a):
			continue
		var one := String(a).get_slice("|", 0)
		var k := one.get_slice(":", 0)
		var v := one.substr(k.length() + 1)
		match k:
			"open":
				var key := v.get_slice("@", 0)
				out.append({"ph": key.get_slice("/", 0), "app": "chats", "id": key.get_slice("/", 1)})
			"app":
				out.append({"ph": "unni", "app": v, "id": "cho" if v == "sms" else ""})
			"spot":
				out.append({"view": [v]})
			"got":
				var c := room_of(S, v)
				if c != "":
					out.append({"ph": "unni", "app": "chats", "id": c, "expr": v})
	return out

# 밑줄 친 말이 있는 대화방 (언니 폰). 그 사람의 방을 먼저 찾는다
static func room_of(S: Story, id: String) -> String:
	var pair := String(S.D["exprs"][id]["pair"])
	var ids: Array = S.chats["unni"].keys()
	if pair in ids:
		ids.erase(pair)
		ids.push_front(pair)
	for c in ids:
		for m in S.chats["unni"][c]["msgs"]:
			if String(m.get("t", "")).contains("[[" + id + "|"):
				return c
	return ""

# ---------- 매 프레임 ----------
static func current(S: Story) -> Dictionary:
	if S.flags.has("end") or not S.ending.is_empty():
		return {}
	for a in S.D["alarms"]:
		if S.cond(a["if"]):
			return a
	for s in S.D["steps"]:
		if live(S, s) and not done(S, s):
			return s
	return {}

static func tick(S: Story) -> void:
	for s in S.D["steps"]:
		if S.guided.has(s["id"]) or s["need"].is_empty() or not s["need"].all(func(a): return met(S, a)):
			continue
		S.guided[s["id"]] = S.t
		if S.guide.get("id", "") == s["id"]:
			S.guide_last = String(s["t"])
			var k := 0
			for ln in s.get("say", []):
				S.pending.append({"at": S.t + 27.0 + k * 40.0, "k": "think", "t": ln})   # 앞의 생각을 읽을 틈을 둔다
				k += 1
	var s := current(S)
	if s.is_empty():
		S.guide = {}
		return
	var need: Array = s.get("need", [])
	var n := need.filter(func(a): return met(S, a)).size()
	var sub := String(s.get("sub", ""))
	if s.has("ded"):
		sub = String(S.D["deduce"][s["ded"]]["q"]) + " 수첩에서 물음에 맞는 단서를 고르세요."
	S.guide = {"id": s.get("id", s["t"]), "t": s["t"], "sub": sub, "n": n, "all": need.size(), "at": where(S, s), "ded": s.get("ded", ""), "alarm": not s.has("id")}
	if s.has("id") and not S.told.has(s["id"]):
		S.told[s["id"]] = S.t
	if int(s.get("ch", 0)) > S.chap:
		S.chap = int(s["ch"])
		S.chapter.emit(S.chap)

# 시계가 기다려야 하는 시각. 없으면 -1
static func hold(S: Story) -> float:
	for h in S.D["holds"]:
		var at := Story.sec(h["at"])
		if S.t > at:
			continue
		for id in h["steps"]:
			var s := find(S, id)
			if live(S, s) and not done(S, s):
				return at
		return -1.0
	return -1.0

static func chapter(S: Story, n: int) -> String:
	for c in S.D["chapters"]:
		if int(c["n"]) == n:
			return c["q"]
	return ""
