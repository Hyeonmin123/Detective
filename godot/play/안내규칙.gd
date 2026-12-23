# 할 일 안내를 그대로 따라가는 사람: 안내가 끊기지 않는지, 끝까지 가면 '새벽의 자매'가 되는지 확인한다.
#   godot --headless --path . -s play/안내규칙.gd            신고까지 다 하는 사람
#   godot --headless --path . -s play/안내규칙.gd -- noreport  중간에 신고하지 않고, 전화도 받지 않는 사람
extends SceneTree
var s: Story
var bad := 0
var seen: Array = []

func ck(n: String, ok: bool) -> void:
	print("%s %s" % ["맞음" if ok else "틀림!!", n])
	bad += 0 if ok else 1

func talk_through() -> void:
	for i in 200:
		if s.talk.is_empty():
			return
		var c: Dictionary = s.talk["cur"]
		if c.has("opts"):
			var o := s.talk_opts()
			s.talk_opt(o[mini(i % 3, o.size() - 1)] if s.talk["id"] == "dg" else o[0])
		elif c.has("show"):
			var l := s.show_left()
			if l.size(): s.talk_show(l[0])
			else: s.talk_show_done()
		elif c.has("pick"):
			for n in ["dg", "bt"]:
				if n in c["pick"]["names"]: s.talk_pick(n)
			s.talk_pick_done()
		else:
			s.talk_next()

func sms_through(th: String) -> void:
	var o := s.sms_opts(th)
	if o.size():
		s.sms_pick(th, o[0])

# 지금 할 일을 한 가지 한다
func act(g: Dictionary) -> void:
	if g["alarm"]:
		if s.flags.has("det_waiting"): s.talk_start("det"); talk_through()
		elif s.flags.has("dg_door") and not s.flags.has("dg_gone"): s.talk_start("dg"); talk_through()
		elif s.flags.has("mj_door"): s.talk_start("mj"); talk_through()
		elif s.flags.has("on_c2_wait"): s.send("dg", s.card("ans"), {"대답": "넵", "호칭": "", "말끝": "기본", "웃음": "", "하트": "", "맞춤법": "됐"})
		return
	if g["id"] == "report":
		if not "noreport" in OS.get_cmdline_user_args():
			s.do_report("sms", ["first", "fast"], true)
		return
	if g["id"] == "loc":
		if s.flags.has("reported"): return
		s.do_report("call", ["first", "fast"], true)
		return
	if g["ded"] != "":
		var d: String = g["ded"]
		for i in 6:
			var l := s.ded_link(d)
			if l.is_empty(): break
			var have := s._ded_have(l)
			if have.is_empty():
				print("   못 찾은 단서로 막힘: ", d, "/", l["id"])
				s.ded_skip(d)
				return
			s.ded_pick(d, have[0])
		if not s.solved(d): s.ded_answer(d, int(s.D["deduce"][d]["correct"]))
		return
	for w in g["at"]:
		if w.has("view"):
			for v in w["view"]:
				if v == "!laptop":
					if g["id"] == "lap": s.lap_try(s.D["laptop"]["pw"])
					else: s.send_evidence(s.evidence_targets()[0][0])
				elif not String(v).begins_with("!"): s.spot(v)
			continue
		var app: String = w.get("app", "")
		var id: String = w.get("id", "")
		match app:
			"":
				if g["id"] == "unlock": s.flags["unni_open"] = s.minute()
			"calls", "settings": s.app_opened(app)
			"memo":
				for i in s.D["memo"]["notes"].size():
					if s.D["memo"]["notes"][i]["title"] == id: s.memo_open(i)
			"photos":
				if "자료" in id.split("|"): s.album_unlock()
				for i in s.D["photos"].size():
					if s.D["photos"][i]["cap"] in id.split("|") and not s.D["photos"][i].get("lock", false): s.photo_tap(i)
			"sms":
				if id != "cho": sms_through(id)
				s.open_sms(id)
			"chats":
				s.open_chat(w["ph"], id)
				if w.has("expr"): s.collect(w["expr"])
				if w["ph"] == "choa" and not s.choice_for("choa", id).is_empty() and g["id"] in ["c106", "c131"]: s.choose("choa", id, 0)
				if w.get("write", false): s.send(id, s.card("fine") if not s.card("fine").is_empty() else s.D["cards"][1], {"대답": "웅", "호칭": "", "말끝": "기본", "웃음": "ㅋㅋㅋㅋ", "하트": "", "맞춤법": "됐"})

func _init() -> void:
	s = Story.new()
	s.world.merge({"light": "on", "car": "none", "door": "closed", "latch": "on", "intercom": "0", "police": "off"}, true)
	s.chapter.connect(func(n): print("%s  === %d장: %s" % [s.now(), n, Guide.chapter(s, n)]))
	var last := ""
	var stuck := 0.0
	var worst := 0.0
	var worst_id := ""
	var held := 0.0
	var idle := 0.0
	var runs := {}
	for i in 60000:
		if not s.ending.is_empty(): break
		# main.gd의 _story_time과 같다 (한 걸음 0.5초)
		if not s.flags.has("go_first") and i > 6: 
			s.flags["go_first"] = s.minute()
			s.spot("C9"); s.clue("phone")       # 언니 폰을 집는다 (main.gd, prologue.gd)
		Voice.tick(s, 0.5)
		var dt := 3.0
		if not s.voice.is_empty():
			s.hold_tick(dt)
			if s.voice.get("st", "") == "ring" and float(s.voice["t"]) > 6.0 and not "noreport" in OS.get_cmdline_user_args(): Voice.answer(s)
			elif s.voice.get("opts", []).size(): Voice.pick(s, 1)
		else:
			var h := Guide.hold(s)
			if h >= 0.0 and s.t + dt >= h:
				s.tick(maxf(0.0, h - s.t)); s.hold_tick(dt)
				held += 0.5
			else: s.tick(dt)
		Guide.tick(s)
		var g := s.guide
		if g.is_empty(): continue
		if g["id"] != last:
			last = g["id"]
			stuck = 0.0
			print("%s  %-8s %s%s" % [s.now(), "!" if g["alarm"] else last, g["t"], "" if g["at"].size() or last in ["wait", "dawn"] else "   <- 자리 없음"])
			seen.append(last)
			runs[last] = int(runs.get(last, 0)) + 1
		stuck += 0.5
		if stuck > 1500.0:
			print("막힘: ", g)
			break
		if last in ["wait", "dawn"]: idle += 0.5
		elif stuck > worst:
			worst = stuck
			worst_id = last
		if i % 12 == 0: act(g)      # 6초에 한 가지씩
	print("시계가 기다린 시간 %.0f초, 할 일 없이 기다린 시간 %.0f초, 가장 오래 걸린 일 %.0f초 (%s)" % [held, idle, worst, worst_id])
	ck("엔딩: " + String(s.ending.get("title", "없음")), s.ending.get("id", "") == "sisters")
	for id in ["unlock", "three", "logs", "device", "c106", "mom", "tone", "reply", "room", "c131", "d1", "pc", "third", "team", "fake", "d2", "hn", "di", "memo", "d3", "sundol", "d4", "album", "bus", "d5"]:
		if not s.guided.has(id): ck("끝낸 일: " + id, false)
	ck("추리 다섯", ["d1", "d2", "d3", "d4", "d5"].all(func(d): return s.solved(d)))
	ck("근거를 다 찾고 이름을 말했다", not s._ded_st("d4")["done"].values().has(""))
	print("안내규칙: 틀림 %d" % bad)
	quit()
