# 화면 글을 사진으로 확인한다: godot game/game.tscn -- --pages=폴더
extends Node

var only := ""                       # --only=name 이면 그 화면만 찍는다

func setup(g, a: Dictionary) -> void:
	only = String(a.get("only", ""))
	while not g.hud.title:
		await get_tree().process_frame
	for i in [["title", 0], ["before", 1], ["options", 2], ["credits", 3]]:
		g.hud.page = i[1]
		await shot(a["pages"] + "/" + i[0] + ".png")
	g.hud.title = false
	g.hud.pause = true
	await shot(a["pages"] + "/pause.png")
	g.hud.pause = false
	get_tree().paused = false
	g.hud.black = 0.0
	g.hud.line_c = {"who": "점원", "t": "네, 900원이요.", "at": -5.0, "until": 1e9, "wait": true}
	await shot(a["pages"] + "/line.png")
	g.hud.line_c = {}
	g.hud.say_c = {"t": "계단이 이렇게 길었나. 이제 3층인데 벌써 숨이 차네. 짐은 내일 풀까.", "at": -5.0, "until": 1e9, "wait": true}
	await shot(a["pages"] + "/mind.png")
	g.hud.say_c = {}
	# 계약서: 전체, 한 조항씩, 이름 쓰기. 장부: 다른 결말을 본 뒤의 맨 아랫줄
	g.hud.paper = {"a": 1.0, "zoom": 0.0, "name": "", "write": false}
	await shot(a["pages"] + "/paper.png")
	g.hud.paper = {"a": 1.0, "zoom": 0.0, "name": "", "write": false, "near": 1.0, "focus": 1.0}
	g.hud.prompt = {"keys": ["클릭"], "t": "다음 줄"}
	await shot(a["pages"] + "/term.png")
	g.hud.prompt = {}
	g.hud.paper = {"a": 1.0, "zoom": 1.0, "name": "", "write": false}
	g.hud.write(true)
	g.hud.edit.text = "한지우"
	for i in 12:
		await get_tree().process_frame
	await shot(a["pages"] + "/name.png")
	g.hud.write(false)
	var d := ["첫날", "둘째 날", "셋째 날", "넷째 날", "다섯째 날", "여섯째 날"]
	var t := ["파란 컵", "열쇠", "가족사진", "웃음소리", "노을", "문정훈"]
	var rows := []
	for i in 6:
		rows.append({"d": d[i], "t": t[i], "k": 1.0, "s": "영수함.", "sk": 1.0})
	g.hud.paper = {"kind": "ledger", "a": 1.0, "rows": rows, "opts": [["일곱 밤 적기", "", ""]], "choose": true, "own": true, "lit": true}
	await shot(a["pages"] + "/book.png")
	get_tree().quit()

func shot(p: String) -> void:
	if only != "" and not p.ends_with("/" + only + ".png"):
		return
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(p)
