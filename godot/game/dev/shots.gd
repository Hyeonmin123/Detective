# 확인용: godot game/game.tscn -- --shots=일감.json   일감: [{"place","feet":[x,y,z],"yaw","pitch","out","people":[...],"hide":[],"show":[],"doors":{이름:각도}}]
extends Node

func setup(g, a: Dictionary) -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(a["shots"]))
	for j in list:
		if j["place"] == "bus":
			g.ride()
		else:
			await g.enter(j["place"])
		g.hud.busy_t = ""
		g.hud.black = 0.0
		var f: Array = j["feet"]
		g.feet = Vector3(f[0], f[1], f[2])
		if g.bus_mode and j.get("free", false):
			g.seat["at"] = g.feet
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
			if q.get("look", false):
				p.eyes_on = g.eye()
			for s in q.get("arm", {}):
				var v: Array = q["arm"][s]
				p.reach(s, 1.0, Vector3(v[0], v[1], v[2]))
			p.mood = q.get("mood", p.mood)
			if q.has("hold"):
				var o: Node3D = g.prop(q["hold"])
				g.add_child(o)
				g.layers(o, 4)
				p.hold(o, "R", Person.GRIP)
		g._mood(true)
		for i in int(j.get("frames", 10)):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(j["out"])
		for p in g.cast:
			if p.held:
				print("손 ", p.hand_pos("R"), " 든 것 ", p.held.global_transform)
		print("찍음 ", j["out"])
	get_tree().quit()

func zone_layer(g, p: Vector3) -> int:
	return 16 if g.zone_at(p) == "room402" else 8
