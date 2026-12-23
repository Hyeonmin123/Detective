# 추리 정리의 규칙만 확인한다: godot --headless --path . -s play/추리규칙.gd
extends SceneTree
var bad := 0
func st() -> Story:
	var s := Story.new()
	s.flags["go_first"] = 1
	return s
func ck(n: String, ok: bool) -> void:
	print("%s %s" % ["맞음" if ok else "틀림!!", n])
	bad += 0 if ok else 1
func _init() -> void:
	# 자료: 작은 물음마다 맞는 단서와 헷갈리는 단서가 실제로 있고, 틀린 답마다 까닭이 있다
	var s := st()
	for id in s.D["deduce"]:
		var d: Dictionary = s.D["deduce"][id]
		for l in d["links"]:
			var all: Array = l["ok"] + l["with"] + l.get("no", {}).keys()
			ck("%s/%s 단서 이름" % [id, l["id"]], all.all(func(c): return s.D["clues"].has(c)))
		if d.has("answers") and not d.get("accuse", false):
			var ok := true
			for i in d["answers"].size():
				ok = ok and (String(d["no"][i]) == "") == (i == int(d["correct"]))
			ck("%s 틀린 답의 까닭" % id, ok)
	# 하나씩 풀기
	s = st()
	for c in ["phone", "slipper", "ramen", "sos", "fast", "hn_call", "peek", "fri10"]: s.clue(c)
	ck("단서 넉 장", s.ded_cards("d1").size() == 4 and "phone" in s.ded_cards("d1"))
	var t0: float = s.t
	ck("틀리면 까닭을 말한다", not s.ded_pick("d1", "ramen") and String(s.ded["d1"]["msg"]).contains("급하게"))
	ck("틀린 단서만 지워진다", s.ded["d1"]["out"]["phone"] == ["ramen"] and s.ded_cards("d1").size() == 4)
	ck("답은 물음을 다 풀어야 고른다", not s.ded_answer("d1", 1) and not s.solved("d1"))
	ck("맞으면 다음 물음", s.ded_pick("d1", "phone") and s.ded_link("d1")["id"] == "habit")
	ck("앞의 단서는 다시 나오지 않는다", not "phone" in s.ded_cards("d1"))
	s.ded_pick("d1", "fast")
	ck("틀린 답도 까닭이 있다", not s.ded_answer("d1", 0) and String(s.ded["d1"]["msg"]).contains("회사 폰"))
	ck("틀려도 시간은 가지 않는다", s.t == t0)
	ck("풀린다", s.ded_answer("d1", 1) and s.solved("d1"))
	# 못 찾은 단서
	s = st()
	for c in ["laptop", "phone", "car", "slipper", "ramen", "sos"]: s.clue(c)
	ck("맞는 단서가 없으면 석 장과 빈자리", s.ded_cards("d2").size() == 3 and s._ded_have(s.ded_link("d2")).is_empty())
	s.ded_skip("d2")
	ck("이름을 고르는 물음이 아니면 넘어갈 수 없다", s.ded_link("d2")["id"] == "pc")
	# 범인: 틀린 이름, 고치기
	s = st()
	for c in ["old_code", "fri10", "laptop"]: s.clue(c)
	ck("듣지 못한 진동은 묻지 않는다", s.ded_link("d4")["id"] == "tone")
	for i in 3: s.ded_skip("d4")
	ck("모르는 채로 이름을 고를 수 있다", s.ded_link("d4").is_empty())
	t0 = s.t
	s.ded_answer("d4", 0)
	ck("틀린 이름이 형사에게", s.flags.get("culprit") == "석주원" and not s.solved("d4") and s.t - t0 >= 599)
	s.ded_answer("d4", 3)
	ck("고치면 풀린다", s.solved("d4") and s.flags["culprit"] == "윤도겸")
	s = st(); s.clue("ring_dg")
	ck("진동을 들었으면 그것부터", s.ded_link("d4")["id"] == "ring")
	# 위치
	s = st()
	for c in ["loc_log", "memo_bus", "persimmon", "hn_cafe", "card_pay", "car", "sundol"]: s.clue(c)
	s.ded_pick("d5", "loc_log"); s.ded_pick("d5", "memo_bus")
	ck("마지막 물음까지는 안 풀린다", not s.solved("d5"))
	s.ded_pick("d5", "persimmon")
	ck("지역, 길, 표지를 다 맞히면 위치", s.solved("d5") and s.flags.has("loc_ready"))
	print("추리규칙: 틀림 %d" % bad)
	quit()
