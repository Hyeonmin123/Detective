# 말 없는 전화: 언니 계정으로 초아 폰에 걸려 오는 음성 통화. 자료는 data/voice.json
#
# 시나리오 3-13. 목소리를 들려줄 수 없는 사람이 건다. 통화하는 동안 게임 시계는 멈추고(main.gd), 밀려 있던
# 답장만 제때 온다(Story.hold_tick). 두 번째 전화에서는 언니 폰으로 누구한테 보내면 저쪽에서 진동이 울리는지 듣는다.
class_name Voice
extends RefCounted

const RING := 24.0            # 이만큼 울리고 끊긴다 (현실 초)

# 지금 걸 수 있는가: 문 앞에 누가 있으면 조금 뒤에 다시 건다
static func ring(S: Story, id: String) -> void:
	var k := "call_" + id
	if S.flags.has(k) or S.flags.has("locked") or S.flags.has("told_dg"):
		return
	if id == "c1" and (S.flags.has("pushed") or S.flags.has("laptop_quiet")):
		return
	var f := S.flags
	if not S.talk.is_empty() or f.has("det_waiting") or f.has("dg_early") or (f.has("dg_door") and not f.has("dg_gone")) or f.has("mj_door") or f.has("box_man"):
		if S.t < Story.sec("05:10"):
			S.pending.append({"at": S.t + 60.0, "k": "ring", "id": id})
		return
	f[k] = S.minute()
	S._log("(전화) 언니 계정에서 초아 폰으로 " + id)
	S.laptop_at = S.now()
	S.voice = {"id": id, "st": "ring", "t": 0.0, "q": [], "wait": 0.0, "opts": [], "hear": {}}
	if S.skipping:
		_miss(S)
		return
	f["ringing"] = S.minute()
	S.rang.emit()
	S.changed.emit()

static func answer(S: Story) -> void:
	if S.voice.get("st", "") != "ring":
		return
	S.flags.erase("ringing")
	S.flags["on_" + String(S.voice["id"])] = S.minute()
	S.voice["st"] = "on"
	S.voice["t"] = 0.0
	S.voice["q"] = S.D["voice"][S.voice["id"]]["steps"].duplicate(true)
	S._log("(전화) 받았다")
	S.changed.emit()

static func hangup(S: Story) -> void:
	match S.voice.get("st", ""):
		"ring":
			_miss(S)
		"on":
			S._log("(전화) 초아가 끊었다")
			_end(S, false)

static func pick(S: Story, i: int) -> void:
	var o: Dictionary = S.voice["opts"][i]
	S.voice["opts"] = []
	S._log("(초아) " + String(o["t"]))
	if o.has("bm"):
		S._bm(int(o["bm"]), "(전화) " + String(o["t"]))
	S.voice["said"] = String(o["t"])
	S.voice["q"] = o.get("then", []).duplicate(true) + S.voice["q"]
	S.changed.emit()

# 언니 폰으로 누구한테 보냈다: 저쪽 방에서 울리는가
static func sent(S: Story, to: String) -> void:
	var h: Dictionary = S.voice.get("hear", {})
	if h.is_empty():
		return
	if to == h["who"]:
		S.voice["hear"] = {}
		S.flags.erase("on_c2_wait")
		S.voice["q"] = h["then"].duplicate(true) + S.voice["q"]
	else:
		var q: Array = [{"wait": 1.6}] + h["quiet"].duplicate(true)
		S.voice["q"] = q + S.voice["q"]
	S.voice["wait"] = 0.0

# delta는 현실 초
static func tick(S: Story, delta: float) -> void:
	var v: Dictionary = S.voice
	if v.is_empty():
		return
	v["t"] = float(v["t"]) + delta
	if v["st"] == "ring":
		if float(v["t"]) > RING:
			_miss(S)
		return
	if float(v["wait"]) > 0.0:
		v["wait"] = float(v["wait"]) - delta
		return
	if v["opts"].size():
		return
	if v["q"].is_empty():
		var h: Dictionary = v["hear"]
		if h.is_empty():
			_end(S, true)
			return
		h["hear"] = float(h["hear"]) - delta
		if float(h["hear"]) <= 0.0:
			v["hear"] = {}
			S.flags.erase("on_c2_wait")
			v["q"] = h.get("left", []).duplicate(true)
		return
	var st: Dictionary = v["q"].pop_front()
	if st.has("wait"):
		v["wait"] = float(st["wait"])
	elif st.has("when"):
		v["q"] = (st.get("then", []) if S.cond(st["when"]) else st.get("else", [])).duplicate(true) + v["q"]
	elif st.has("opts"):
		v["opts"] = st["opts"]
	elif st.has("hear"):
		v["hear"] = st
		S.flags["on_c2_wait"] = S.minute()
	elif st.has("end"):
		if v["hear"].is_empty():
			_end(S, true)
		else:
			v["q"] = []
			v["last"] = st
	else:
		if st.has("mute"):
			v["mute"] = true
		if st.has("sound"):
			S._log("[전화] " + String(st["sound"]))
			S.voiced.emit(String(st["sound"]), String(st.get("sfx", "")))
		if st.has("msg"):
			S._fake("cho", st["msg"])
			if st.has("choice"):
				S.open_choice["choa/unni"] = st["choice"]
		if st.has("clue"):
			S.clue(st["clue"])
		if st.has("flag"):
			S.flags[st["flag"]] = S.minute()
		if st.has("think"):
			S.say(st["think"])
	S.changed.emit()

static func _clear(S: Story) -> void:
	for f in ["ringing", "on_c1", "on_c2", "on_c2_wait"]:
		S.flags.erase(f)
	S.voice = {}

static func _miss(S: Story) -> void:
	var id: String = S.voice["id"]
	_clear(S)
	S._log("(전화) 받지 않았다")
	_after(S, S.D["voice"][id].get("missed", {}))
	S.changed.emit()

static func _end(S: Story, theirs: bool) -> void:
	var id: String = S.voice["id"]
	var d: Dictionary = S.D["voice"][id]
	var long := float(S.voice["t"]) > 8.0
	_clear(S)
	S.voiced.emit("전화가 끊긴다" if theirs else "", "hangup")
	if d.has("clue") and (theirs or long):
		S.clue(d["clue"])
	if S.clues.has("ring_dg") and d.has("heard"):
		_after(S, S.pick_alt(d["heard"]))
	elif not theirs:
		_after(S, {"msg": d.get("missed", {}).get("msg", "")})
	S.changed.emit()

# 끊긴 뒤에 오는 메시지
static func _after(S: Story, x: Dictionary) -> void:
	if String(x.get("msg", "")) != "":
		S.pending.append({"at": S.t + 60.0, "k": "fake", "chat": "cho", "t": x["msg"]})
	if x.has("think"):
		S.pending.append({"at": S.t + 85.0, "k": "think", "t": x["think"]})
