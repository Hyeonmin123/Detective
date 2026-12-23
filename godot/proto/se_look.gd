# 「세」의 장소, 소품, 사람을 게임 화면 그대로 찍어 본다: --proto=se_look --jobs=일감.json
# 일감: [{"place": 이름, "cam": [x,y,z], "look": [x,y,z], "fov": 70, "out": 그림.png, "people": [{"name","pos","yaw","anim","t"}],
#         "tags": {빛 이름: 세기 배수}, "hide": [이름], "show": [이름], "props": [{"name","pos","yaw"}], "hemi": 배수,
#         "raw": true면 분위기(data/mood.json)를 끈다, "mood": {값 덮어쓰기}}]
extends Node3D

var m: Node
var root := ProjectSettings.globalize_path("res://se/")
var cache := {}

func setup(main: Node) -> void:
	m = main
	var jobs := ""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--jobs="):
			jobs = s.trim_prefix("--jobs=")
	m.ui.visible = false
	m.set_process(false)
	m.dread.set_process(false)
	m.tale.set_process(false)
	for c in m.get_children():
		if c is Node3D and c != self and c != m.cam:
			c.visible = false
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(jobs))
	if OS.has_environment("SE"):
		root = OS.get_environment("SE")
	for j in list:
		await shoot(j)
	get_tree().quit()

func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

# 빌드 전 확인용이라 프로젝트에 들여오지 않고 파일에서 바로 읽는다
func model(path: String, person := false) -> Node3D:
	if not cache.has(path):
		var st := GLTFState.new()
		var d := GLTFDocument.new()
		if d.append_from_file(path, st) != OK:
			push_error("못 읽음: " + path)
			return Node3D.new()
		var n: Node3D = d.generate_scene(st)
		var seen := {}
		for x in n.find_children("*", "", true, false):
			if String(x.name).ends_with("__hide"):
				x.visible = false
			if not x is MeshInstance3D:
				continue
			var mi := x as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
				if src == null:
					continue
				if not seen.has(src):
					for t in [src.albedo_texture, src.emission_texture]:
						if t is ImageTexture and not (t as ImageTexture).get_image().has_mipmaps():
							var im: Image = (t as ImageTexture).get_image()
							im.generate_mipmaps()
							(t as ImageTexture).set_image(im)
					seen[src] = PS1.convert(src, person)
				mi.set_surface_override_material(i, seen[src])
				if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or src.emission_enabled:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if person:
				mi.extra_cull_margin = 2.0
		cache[path] = n
	return (cache[path] as Node3D).duplicate()

func shoot(j: Dictionary) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var pl := model(root + "place/%s.glb" % j["place"])
	add_child(pl)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root + "place/%s.json" % j["place"]))
	var tags: Dictionary = j.get("tags", {})
	var sky := Vector3.ZERO
	var gr := Vector3.ZERO
	var mood := Mood.of(j["place"]) if not j.get("raw", false) else {}
	if not mood.is_empty():
		mood.merge(j.get("mood", {}), true)
		Mood.apply(mood, m.post.material)
	else:
		Mood.clear(m.post.material)
	for d0 in info["lights"]:
		var d: Dictionary = d0
		if not mood.is_empty():
			d = Mood.light(mood, d0)
			if d["type"] == "hemi":
				d = d.duplicate()
				d["energy"] = float(d["energy"]) * float(mood["hemi"])
				if mood.has("sky"):
					d["color"] = mood["sky"]
					d["ground"] = mood["ground"]
		var k: float = tags.get(d["tag"], tags.get("*", 1.0))
		if k <= 0.0:
			continue
		if d["type"] == "hemi":
			var h: Array = m._hemi_of([d])
			sky += h[0] * k
			gr += h[1] * k
		else:
			var l: Light3D = m._make_light(d, Vector3.ZERO)
			l.light_energy *= k
			add_child(l)
	for mi in pl.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var sm := (mi as MeshInstance3D).get_surface_override_material(i) as ShaderMaterial
			if sm and sm.resource_name.begins_with("GLOW_") and tags.has(sm.resource_name.trim_prefix("GLOW_")):
				sm = sm.duplicate()
				sm.set_shader_parameter("emission_energy", float(sm.get_shader_parameter("emission_energy")) * float(tags[sm.resource_name.trim_prefix("GLOW_")]))
				(mi as MeshInstance3D).set_surface_override_material(i, sm)
	RenderingServer.global_shader_parameter_set("hemi_sky", sky * float(j.get("hemi", 1.0)))
	RenderingServer.global_shader_parameter_set("hemi_ground", gr * float(j.get("hemi", 1.0)))
	for h in j.get("hide", []):
		for x in pl.find_children(h, "", true, false):
			x.visible = false
	for h in j.get("show", []):
		for x in pl.find_children(h + "__hide", "", true, false):
			x.visible = true
	for q in j.get("props", []):
		var ps := model(root + "place/props.glb")
		var o: Node3D = ps.find_child(q["name"], true, false)
		o.owner = null
		o.get_parent().remove_child(o)
		add_child(o)
		o.position = v3(q["pos"])
		o.rotation_degrees = v3(q["rot"]) if q.has("rot") else Vector3(0, float(q.get("yaw", 0.0)), 0)
	for p in j.get("people", []):
		var n := model(root + "people/%s.glb" % p["name"], true)
		add_child(n)
		n.position = v3(p["pos"])
		n.rotation.y = deg_to_rad(float(p.get("yaw", 0.0)))
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		ap.play(p.get("anim", "idle"))
		ap.seek(float(p.get("t", 0.3)), true)
		ap.pause()
		for s in (p.get("shapes", {}) as Dictionary):
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				var ix := (mi as MeshInstance3D).find_blend_shape_by_name(s)
				if ix >= 0:
					(mi as MeshInstance3D).set_blend_shape_value(ix, p["shapes"][s])
	var cam: Camera3D = m.cam
	cam.position = v3(j["cam"])
	cam.look_at(v3(j["look"]))
	cam.fov = float(j.get("fov", 68.0))
	cam.far = 160.0
	if not mood.is_empty() and float(mood["eye"]) > 0.0:      # 눈이 어둠에 익은 만큼: 가까운 것만 겨우 보인다
		var el := OmniLight3D.new()
		el.light_energy = float(mood["eye"])
		el.light_color = Color(0.86, 0.95, 1.0)
		el.omni_range = 4.0
		el.omni_attenuation = 1.0
		add_child(el)
		el.position = cam.position + Vector3(0, -0.15, 0)
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(j["out"])
	print("찍음 ", j["out"])
