# 화면 글을 사진으로 확인한다: godot game/game.tscn -- --pages=폴더
extends Node

func setup(g, a: Dictionary) -> void:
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
	get_tree().quit()

func shot(p: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(p)
