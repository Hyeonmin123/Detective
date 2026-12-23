# 초아 얼굴과 몸을 방 안에서 확인한다: --proto=look --cam=거리,높이,옆(도) --light=on --out=그림.png [--shape=blink:1] [--walk=걸음] [--eyes=값]
extends Node3D

const Trace := preload("res://scripts/trace.gd")
const Choa := preload("res://proto/choa.gd")

func setup(m: Node) -> void:
	var a := {"cam": "0.7,1.45,0", "out": "look.png", "shape": "", "walk": "", "eyes": "0", "turn": "0", "light": "on", "at": "1.75,3.6"}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	m.ui.visible = false
	m.set_process(false)
	m.dread.set_process(false)
	m.state["light"] = a["light"]
	m.apply_state()
	var c := Choa.new()
	add_child(c)
	c.setup(m)
	var tr := Trace.new()
	var at := (a["at"] as String).split(",")
	var p := Vector3(float(at[0]), 1.5, float(at[1]))
	var sp := 1.0 if a["walk"] != "" else 0.0
	for i in 90:
		tr.rec(1.0 / 30.0, p + Vector3(0, 0, 1) * sp * i / 30.0, PI + deg_to_rad(float(a["turn"])) * smoothstep(20.0, 45.0, i), 0.0)
	c.start(tr)
	c.yaw = PI
	c.no_blink = true
	var n := 60 + int(a["walk"]) if a["walk"] != "" else 70
	for i in n:
		c.step(1.0 / 30.0, tr, i / 30.0)
	c.set_eyes(float(a["eyes"]))
	if a["shape"] != "":
		for s in (a["shape"] as String).split(","):
			c.shape(s.get_slice(":", 0), float(s.get_slice(":", 1)))
	var q := (a["cam"] as String).split(",")
	var ang := deg_to_rad(float(q[2]))
	var aim := Vector3(c.position.x, float(q[1]), c.position.z)
	m.cam.position = aim + Vector3(sin(ang), 0.02, cos(ang)) * float(q[0])
	m.cam.look_at(aim)
	m.cam.fov = 40.0
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a["out"])
	get_tree().quit()
