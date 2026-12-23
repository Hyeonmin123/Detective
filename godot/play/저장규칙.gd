# 저장이 진행을 빠짐없이 담는지 확인한다: godot --headless --path . -s play/저장규칙.gd
# 같은 순서로 두 번 논다. 한 번은 끊지 않고, 한 번은 10분마다 파일에 저장하고 새로 불러온다. 끝까지 기록이 같아야 한다.
extends SceneTree

func ck(n: String, ok: bool) -> void:
	print("%s %s" % ["맞음" if ok else "틀림!!", n])

func fresh() -> Story:
	var s := Story.new()
	s.world = {"light": "on", "latch": "off", "door": "closed", "car": "none", "police": "off", "intercom": "0"}
	return s

# 정해진 시각에 하는 일. 문 앞 대화는 첫 답만 고른다
func act(s: Story, hm: String, way: int) -> void:
	match hm:
		"01:00": s.flags["go_first"] = 60
		"01:14":
			for c in ["slipper", "phone", "fast"]: s.clue(c)
			s.open_chat("unni", "mj"); s.open_chat("unni", "di"); s.collect("mj_ung")
			s.choose("choa", "unni", 0)
		"01:35": s.send("mj", s.card("ok"), Story.BASE.duplicate())
		"01:58": if way == 0: s.do_report("sms", ["slipper", "first"], true)
		"02:00": if way == 1: s.do_report("call", ["slipper"], false)
		"03:22": s.ded_pick("d1", "slipper"); s.ded_pick("d1", "phone")
		"03:45": for th in ["mj", "hn", "di", "tk"]: s.sms_opts(th)
		"04:12": s.lap_try("wrong"); s.lap_try("sundol0417"); s.album_unlock()
		"04:55": if way == 1: s.logout_all()
	if int(hm.substr(3)) % 3 == 0:
		for th in s.sconv.keys():
			var o: Array = s.sms_opts(th)
			if o.size(): s.sms_pick(th, o[0])
	if hm.ends_with("7") and s.talk.is_empty():
		var id: String = "det" if s.flags.has("det_waiting") else ("mj" if s.flags.has("mj_door") and not s.flags.has("met_mj") else "")
		if id != "":
			s.talk_start(id)
			for i in 200:
				if s.talk.is_empty(): break
				var c: Dictionary = s.talk["cur"]
				if c.has("opts"): s.talk_opt(s.talk_opts()[0])
				elif c.has("show"): s.talk_show_done()
				elif c.has("pick"): s.talk_pick_done()
				else: s.talk_next()

func play(way: int, cut: bool) -> Story:
	var s := fresh()
	var last := ""
	while s.ending.is_empty() and s.t < s.end_t + 5:
		# 전화가 온 동안에는 시계가 멈추고 저장하지 않는다 (main.gd와 같다). way 0은 받고, 1은 받지 않는다
		if not s.voice.is_empty():
			if way == 0 and s.voice["st"] == "ring": Voice.answer(s)
			elif s.voice["opts"].size(): Voice.pick(s, 0)
			Voice.tick(s, 0.5)
			s.hold_tick(3.0)
			continue
		Guide.tick(s)
		if s.now() != last:
			last = s.now()
			act(s, last, way)
			if cut and last.ends_with("5") and s.talk.is_empty() and s.ending.is_empty():
				Save.write("auto", {"v": Save.VER, "hm": last, "mode": s.mode, "day": "", "story": s.snapshot(), "world": s.world.duplicate()})
				var d := Save.read("auto")
				var log: Array = s.log_lines
				s = fresh()
				s.restore(d["story"])
				s.world.merge(d["world"], true)
				s.log_lines = log
		s.tick(1.0)
	return s

func _init() -> void:
	Save.dir = "user://save_check"
	for way in 2:
		var a := play(way, false)
		var b := play(way, true)
		ck("%d: 끝이 같다 (%s, 단서 %d, 기록 %d줄)" % [way, a.ending.get("id", "?"), a.clues.size(), a.log_lines.size()], a.ending.get("id") == b.ending.get("id"))
		var sa := a.snapshot()
		var sb := b.snapshot()
		for k in Story.KEEP:
			if str(sa[k]) != str(sb[k]):
				ck("%d: %s\n   %s\n   %s" % [way, k, str(sa[k]).right(400), str(sb[k]).right(400)], false)
		ck("%d: 기록이 한 줄도 다르지 않다" % way, a.log_lines == b.log_lines)
	# 쓰다가 꺼지거나 파일이 깨져도 바로 앞의 저장이 남는다
	Save.write("t2", {"v": Save.VER, "hm": "02:00", "mode": "story", "day": ""})
	Save.write("t2", {"v": Save.VER, "hm": "02:01", "mode": "story", "day": ""})
	ck("새것을 읽는다", Save.read("t2").get("hm") == "02:01")
	var f := FileAccess.open(Save.path("t2"), FileAccess.READ_WRITE)
	f.seek(20); f.store_8(7); f.store_8(7); f.close()
	ck("깨지면 바로 앞의 것을 읽는다", Save.read("t2").get("hm") == "02:00")
	Save.erase("t2"); Save.erase("auto")
	ck("지우면 없다", Save.list().is_empty())
	quit()
