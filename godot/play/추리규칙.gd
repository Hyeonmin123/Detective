# 추리 정리의 규칙만 확인한다: godot --headless --path . -s play/추리규칙.gd
extends SceneTree
func st() -> Story:
	var s := Story.new()
	s.start("story") if s.has_method("start") else null
	s.flags["go_first"] = 1
	return s
func ck(n: String, ok: bool) -> void:
	print("%s %s" % ["맞음" if ok else "틀림!!", n])
func _init() -> void:
	var s := st(); s.flags["d"] = 1
	for c in ["first", "fast", "phone", "ramen", "slipper", "hn_call", "fri10", "sundol", "sos", "peek", "laptop"]: s.clue(c)
	ck("여섯 장", s.ded_cards("d1").size() == 6)
	s.deduce("d1", -1, ["first", "ramen"])
	ck("맞는 것은 남고 틀린 것은 지워진다", s.ded["d1"]["kept"] == ["first"] and s.ded["d1"]["out"] == ["ramen"])
	ck("여섯 장이 그대로", s.ded_cards("d1").size() == 6 and "first" in s.ded_cards("d1") and "ramen" in s.ded_cards("d1"))
	s.deduce("d1", -1, ["slipper"])
	ck("두 번째에 힌트", String(s.ded["d1"]["msg"]).contains("힌트"))
	var t0: float = s.t
	s.deduce("d1", -1, ["hn_call"])
	ck("세 번째에 풀리고 15분", s.flags.has("solved_d1") and s.t - t0 >= 899)
	# 범인: 틀린 이름, 고치기
	s = st()
	for c in ["readnow", "pool_car", "mj_car", "car", "old_code"]: s.clue(c)
	s.deduce("d4", 0, ["mj_car", "car", "old_code"])
	ck("틀린 이름이 형사에게", s.flags.get("culprit") != "윤도겸" and s.flags.has("culprit"))
	s.deduce("d4", 1, ["mj_car", "car", "old_code"]); s.deduce("d4", 2, ["mj_car", "car", "old_code"])
	ck("근거가 모자라면 답을 짚지 않는다", not s.flags.has("solved_d4"))
	s.deduce("d4", 3, ["readnow", "pool_car", "car"])
	ck("모자라다고 말한다", String(s.ded["d4"]["msg"]).contains("모자라다"))
	s.clue("tk_sticker"); s.deduce("d4", 3, ["readnow", "pool_car", "tk_sticker"])
	ck("고치면 풀린다", s.flags.has("solved_d4") and s.flags["culprit"] == "윤도겸")
	# 위치
	s = st()
	for c in ["yulli", "memo_bus", "sigol", "hn_cafe", "sh_jeju", "card_pay", "wh_key", "loc_log", "persimmon"]: s.clue(c)
	var cs := s.ded_cards("d5")
	ck("지역, 길, 표지가 다 있다 " + str(cs), cs.size() == 6 and "memo_bus" in cs and ("yulli" in cs or "loc_log" in cs))
	for i in 5: s.deduce("d5", -1, ["yulli", "hn_cafe", "card_pay"])
	ck("위치는 짚어 주지 않는다", not s.flags.has("solved_d5"))
	s.deduce("d5", -1, ["memo_bus", "sigol"])
	ck("남은 것에 보태면 풀린다", s.flags.has("solved_d5"))
	quit()
