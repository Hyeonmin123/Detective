# 확인용: godot game/game.tscn -- --shots=일감.json   일감: [{"place","feet":[x,y,z],"yaw","pitch","out","people":[...],"hide":[],"show":[],"doors":{이름:각도}}]
extends Node

func setup(g, a: Dictionary) -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(a["shots"]))
	for j in list:
		await g.enter(j["place"])
		for no in j.get("rooms", []):
			g.place.join(no, await g.fetch("res://se/place/room%s.glb" % no))
		if j.has("sky"):
			var o: Outside = g.place.outside
			o.add(j["sky"], await g.fetch(Outside.file(j["sky"])))
			o.set_time(j["sky"])
			o.sink(float(j.get("sink", 0.0)))
			g.sun = {"night": 0.0, "day": 1.0, "dusk": 0.5, "dawn": 0.3}[j["sky"]]
		if j["place"] == "bus":
			var r := BusRide.new()
			add_child(r)
			r.setup(g)
			if j.get("stop", false):
				r.run = 0.0
				r.stop_at = 0.0
				g.place.find("STOP").visible = true
				await r.open_doors()
			else:
				r.dist = float(j.get("dist", 0.0))
				r.run = 0.0
		g.hud.busy_t = ""
		g.hud.black = 0.0
		var f: Array = j["feet"]
		g.feet = Vector3(f[0], f[1], f[2])
		g.seat = null
		if j.has("seat"):
			g.seat = {"at": Vector3(j["seat"][0], j["seat"][1], j["seat"][2])}
		for q in j.get("props", []):
			var o: Node3D = g.prop(q["name"])
			g.layers(o, int(q.get("layer", 1)))
			g.add_child(o)
			o.position = Vector3(q["at"][0], q["at"][1], q["at"][2])
			o.rotation_degrees = Vector3(q.get("rx", 0.0), q.get("yaw", 0.0), 0)
		g.eye_y = g.feet.y + float(j.get("up", 0.0))
		g.yaw = deg_to_rad(float(j.get("yaw", 0.0)))
		g.pitch = deg_to_rad(float(j.get("pitch", 0.0)))
		g.fov = float(j.get("fov", 62.0))
		g.fov_to = g.fov
		g.still = true
		for h in j.get("hide", []):
			g.place.find(h).visible = false
		for h in j.get("show", []):
			g.place.find(h).visible = true
		for it in Home.ITEMS:                 # "put": {물건: 자리}
			if j.get("put", {}).has(it[0]):
				for i in (it[2] as Array).size():
					(g.place.find(it[2][i]) as Node3D).global_transform = Home.rest_at(it, i, j["put"][it[0]])
		for h in j.get("doors", {}):
			(g.place.find(h) as Node3D).rotate_y(deg_to_rad(float(j["doors"][h])))
		for q in j.get("people", []):
			var at := Vector3(q["at"][0], q["at"][1], q["at"][2])
			var p: Person = await g.bring(q["name"], at, deg_to_rad(float(q.get("yaw", 0.0))))
			p.pose = q.get("pose", "idle")
			p.lift = float(q.get("lift", 0.0))
			p.sit_k = 1.0 if p.pose == "sit" else 0.0
			if zone_layer(g, at) == 16:
				p.set_layer(16)
			if q.has("layer"):
				p.set_layer(int(q["layer"]))
			if q.get("look", false):
				p.eyes_on = g.eye()
			for s in q.get("hand", {}):         # 손끝 방향, 손바닥 방향, 구부린 만큼
				var v: Array = q["hand"][s]
				p.hand_to[s] = [Vector3(v[0][0], v[0][1], v[0][2]), Vector3(v[1][0], v[1][1], v[1][2]), float(v[2])]
			for s in q.get("arm", {}):
				var v: Array = q["arm"][s]
				p.reach(s, 1.0, Vector3(v[0], v[1], v[2]))
			p.mood = q.get("mood", p.mood)
			p.stoop = float(q.get("stoop", 0.0))
			p.scale = Vector3.ONE * float(q.get("scale", 1.0))
			if q.get("black", false):         # 까만 덩어리로만 보이는 집주인
				Lord.black(p, q.get("legs", false))
				Lord.shod(p)
			if q.has("hold"):
				var o: Node3D = g.prop(q["hold"])
				g.add_child(o)
				g.layers(o, 4)
				p.hold(o, "R", Person.GRIP)
		for t in j.get("dim", {}):            # 등을 끈다 {"d3": 0}
			g.place.dim(t, float(j["dim"][t]))
		if j.has("dark"):
			g.hall_dark = float(j["dark"])
		if j.has("dread"):
			g.dread = float(j["dread"])
		for l in j.get("lamps", []):
			var lp := Lamps.make(l)
			lp.light_cull_mask = int(l.get("mask", 9))
			g.place.add_child(lp)
		g._mood(true)
		for k in j.get("post", {}):          # 화면 효과 값을 바꿔 견주어 볼 때
			(g.post.material as ShaderMaterial).set_shader_parameter(k, j["post"][k])
		if j.has("seq"):
			await _seq(g, j)
			continue
		for i in int(j.get("frames", 10)):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(j["out"])
		for p in g.cast:
			if p.held:
				print("손 ", p.hand_pos("R"), " 든 것 ", p.held.global_transform)
		print("찍음 ", j["out"])
	get_tree().quit()

# 걷는 모습을 이어 찍기: "seq": {"go": [x,y,z], "speed": 0.9, "n": 12, "every": 0.1, "skip": 0.0, "rail": true}
func _seq(g, j: Dictionary) -> void:
	var q: Dictionary = j["seq"]
	var p: Person = g.cast[-1]
	p.eyes_on = null
	p.rail = q.get("rail", false)
	p.go(Vector3(q["go"][0], q["go"][1], q["go"][2]), float(q.get("speed", 1.0)))
	var t := 0.0
	var i := 0
	g.lit(p, float(q.get("lit", 0.9)))
	for k in 12:
		await get_tree().process_frame
	g.set_process(false)
	while i < int(q["n"]):
		g.dt = 1.0 / 60.0
		p.tick(g.dt)
		t += g.dt
		if t >= float(q.get("skip", 0.0)) + i * float(q["every"]):
			var c := fposmod(p.phase - p.ph0, 1.0)
			var tx := []
			for sd in ["L", "R"]:
				tx.append("%s %.2f%s" % [p.soles[sd].get("tread", "-"), (p.soles[sd]["at"].x - p.at.x) if p.soles[sd].size() else 0.0, "^" if p.soles[sd].get("up", false) else "_"])
			print("걸음 %.2f c %.2f 몸 x %.2f y %.2f(%.2f) 발 %s 내림 %.2f st %.2f" % [t, c, p.at.x, p.position.y, p.at.y, tx, p._drop, p.st_k])
			for k in 2:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(String(j["out"]).replace(".png", "_%02d.png" % i))
			i += 1
	print("발 ", p.soles, " 자리 ", p.at, " 내림 ", p._drop)
	g.set_process(true)

func zone_layer(g, p: Vector3) -> int:
	return 16 if g.zone_at(p) == "room402" else 8
