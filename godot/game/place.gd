# 장소 하나: 모델을 읽고, 빛을 달고, 걸을 수 있는 바닥을 깐다.
# 모델은 se/place/*.glb를 게임이 켜진 뒤 뒤쪽 일꾼(스레드)이 읽는다. 걷는 바닥은 data/walk/*.res (game/dev/walk.gd가 뽑는다)
class_name Place
extends Node3D

# 옥상에서 내려다보는 동네: 골목 모델을 빌라 지붕(골목 높이 13.32)에 맞춰 내린다
const TOWN := Vector3(0, -13.32, 14.0)
const TOWN_TINT := {"roof_sunset": Color(0.50, 0.235, 0.16), "roof_dawn": Color(0.74, 0.62, 0.58)}

const DEF := {
	"bus": {"parts": [["bus", Vector3.ZERO, 1]]},
	"alley": {"parts": [["alley_night", Vector3.ZERO, 1]]},
	"villa": {"parts": [["villa", Vector3.ZERO, 1], ["room402", Vector3(3.45, 8.22, -7.1), 4]]},
	"alley_day": {"parts": [["alley_day", Vector3.ZERO, 1]]},
	"alley_morning": {"parts": [["alley_morning", Vector3.ZERO, 1]]},
	"roof_sunset": {"parts": [["roof_sunset", Vector3.ZERO, 1], ["alley_day", TOWN, 1]]},
	"roof_dawn": {"parts": [["roof_dawn", Vector3.ZERO, 1], ["alley_day", TOWN, 1]]},
	"basement": {"parts": [["basement", Vector3.ZERO, 1]]},
	"home": {"parts": [["home", Vector3.ZERO, 1]]},
}
# 빌라에 나중에 붙이는 방: 이름 → [자리, 겹]. 부품과 재질 이름 앞에 "401:"처럼 호수가 붙는다
const ROOMS := {"401": [Vector3(0, 8.22, -7.1), 64], "403": [Vector3(6.9, 8.22, -7.1), 256], "302": [Vector3(3.45, 5.52, -7.1), 1024]}
# 겹(layer): 1 바깥과 복도, 4 402호 안. 벽 너머로 빛이 새지 않게 나눈다. 사람은 8(복도) 또는 16(방)
const PEOPLE := {1: 8, 4: 16, 64: 128, 256: 512, 1024: 2048}

var key := ""
var parts := {}                  # 이름 → Node3D
var lamps: Array = []            # {l, tag, part, base, sh}
var hemis := {}                  # 이름 → [하늘, 땅]
var info := {}
var map := RID()
var region := RID()
var gates := {}                  # 닫힌 문: 이름 → [Vector2, Vector2, 아래 높이]
var _mats := {}                  # 재질 이름 → [ShaderMaterial]
var _names := {}
var outside: Outside             # 창밖의 골목 (빌라만)

# ---------- 읽기 (다른 스레드에서 불러도 된다) ----------
static func read(path0: String, person := false) -> Node3D:
	var path := path0.get_slice("#", 0)            # #out이 붙으면 창밖에 이어 붙일 골목이다
	var out := path0.ends_with("#out")
	var b := FileAccess.get_file_as_bytes(path)
	var st := GLTFState.new()
	var d := GLTFDocument.new()
	if d.append_from_buffer(b, path, st) != OK:
		push_error("모델을 읽지 못했다: " + path)
		return Node3D.new()
	var own := _pictures(b, path)
	var ms := st.get_materials()
	for i in ms.size():                              # 그림은 따로 읽어서 끼운다
		var e: Array = own[1][i]
		var m := ms[i] as BaseMaterial3D
		if e[0] >= 0:
			m.albedo_texture = own[0][e[0]]
		if e[1] >= 0:
			m.emission_enabled = true
			m.emission = Color.BLACK
			m.emission_texture = own[0][e[1]]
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
				seen[src] = PS1.convert(src, person, out)
			mi.set_surface_override_material(i, seen[src])
			if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or src.emission_enabled or src.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if person:
			mi.extra_cull_margin = 2.0
	return n

# glb에 따로 적어 둔 그림(art/pack.py)에 밉맵을 붙여 만든다. 이미 올라간 그림을 그래픽 장치에서 되읽으면 일꾼이 프레임마다 멈춘다
# → [그림들, 재질마다 [무늬, 빛나는 무늬] (없으면 -1)]
static func _pictures(b: PackedByteArray, path: String) -> Array:
	var jn := b.decode_u32(12)
	var j: Dictionary = JSON.parse_string(b.slice(20, 20 + jn).get_string_from_utf8())
	var also: FileAccess = null                      # 여러 장소가 함께 쓰는 덩어리
	if j["buffers"].size() > 1:
		also = FileAccess.open(path.get_base_dir().path_join(j["buffers"][1]["uri"]), FileAccess.READ)
	var out := []
	for im: Dictionary in j["x"]["images"]:
		var raw: PackedByteArray
		if im["b"] > 0:
			also.seek(int(im["o"]))
			raw = also.get_buffer(int(im["n"]))
		else:
			var o := 28 + jn + int(im["o"])
			raw = b.slice(o, o + int(im["n"]))
		var g := Image.new()
		g.load_webp_from_buffer(raw)
		g.generate_mipmaps()
		out.append(ImageTexture.create_from_image(g))
	return [out, j["x"]["mats"].map(func(e): return [int(e[0]), int(e[1])])]

static func files(k: String) -> Array:
	return DEF[k]["parts"].map(func(p): return "res://se/place/%s.glb" % p[0] + ("#" + k if p[1] == TOWN else ""))      # 옥상마다 제 동네를 따로 읽는다

func build(k: String, models: Array) -> void:
	key = k
	name = k
	var ps: Array = DEF[k]["parts"]
	for i in ps.size():
		if i > 0 and k.begins_with("roof"):
			_town(models[i])
		else:
			_part(ps[i][0], models[i], ps[i][1], ps[i][2], "")
	_floor()
	if k == "villa":
		outside = Outside.new()
		add_child(outside)

# 옥상 둘레의 동네. 하늘은 옥상의 것을 쓴다
func _town(n: Node3D) -> void:
	n.position = TOWN
	n.name = "TOWN"
	add_child(n)
	var done := {}
	for x in n.find_children("*", "", true, false):
		if String(x.name) in ["VF_BODY", "ENTRY"]:
			(x as Node3D).visible = false
		if x is MeshInstance3D:
			for s in (x as MeshInstance3D).mesh.get_surface_count():
				var m := (x as MeshInstance3D).get_surface_override_material(s) as ShaderMaterial
				if m == null or done.has(m):
					continue
				done[m] = true
				var q := m.resource_name.get_slice(".", 0)
				if q == "SKY":
					(x as MeshInstance3D).visible = false
				elif q == "FAR":
					m.set_shader_parameter("albedo_color", (m.get_shader_parameter("albedo_color") as Color) * (TOWN_TINT[key] as Color))

func _part(nm: String, n: Node3D, pos: Vector3, layer: int, pre: String) -> void:
	n.position = pos
	n.name = nm
	add_child(n)
	parts[nm] = n
	for x in n.find_children("*", "", true, false):
		_names[pre + String(x.name)] = x
		if x is Node3D and not x is MeshInstance3D:
			x.set_meta("shut", (x as Node3D).transform)      # 문짝이 닫혔을 때의 자리 (door.gd)
		if x is MeshInstance3D:
			(x as MeshInstance3D).layers = layer
			for s in (x as MeshInstance3D).mesh.get_surface_count():
				var m := (x as MeshInstance3D).get_surface_override_material(s) as ShaderMaterial
				if m and m.resource_name != "":
					var mn := pre + m.resource_name
					if not _mats.has(mn):
						_mats[mn] = []
					if not m in _mats[mn]:
						_mats[mn].append(m)
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://se/place/%s.json" % nm))
	info[nm] = j
	var mood := Mood.of(nm)
	var hs := []
	for d0 in j["lights"]:
		var d := Mood.light(mood, d0)
		if d["type"] == "hemi":
			d = d.duplicate()
			d["energy"] = float(d["energy"]) * float(mood["hemi"])
			if mood.has("sky"):
				d["color"] = mood["sky"]
				d["ground"] = mood["ground"]
			hs.append(d)
			continue
		var l := Lamps.make(d)
		l.position += pos
		l.light_cull_mask = layer | int(PEOPLE[layer])
		add_child(l)
		lamps.append({"l": l, "tag": d["tag"], "part": nm, "base": l.light_energy, "sh": l.shadow_enabled, "k": 1.0})
	hemis[nm] = Lamps.hemi(hs)

# 빌라에 방 하나를 붙인다. n은 room401.glb처럼 읽어 둔 모델
func join(no: String, n: Node3D) -> void:
	if not parts.has("room" + no):
		_part("room" + no, n, ROOMS[no][0], ROOMS[no][1], no + ":")

var floor_name := ""

# 걷는 바닥을 바꾼다 (방을 붙인 빌라는 villa_all)
func use_floor(n: String) -> void:
	floor_name = n
	NavigationServer3D.region_set_navigation_mesh(region, load("res://data/walk/%s.res" % n))
	NavigationServer3D.map_force_update(map)

func _floor() -> void:
	map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(map, 0.05)
	NavigationServer3D.map_set_cell_height(map, 0.025)
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(map, 0.02)      # 가까운 꼭짓점이 하나로 뭉쳐 길이 끊기지 않게
	NavigationServer3D.map_set_active(map, true)
	region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.region_set_navigation_mesh(region, load("res://data/walk/%s.res" % (floor_name if floor_name != "" else key)))
	NavigationServer3D.map_force_update(map)

# 떠났다가 다시 오면 바닥을 새로 깐다
func _enter_tree() -> void:
	if key != "" and not region.is_valid():
		_floor()

func _exit_tree() -> void:
	if region.is_valid():
		NavigationServer3D.free_rid(region)
		NavigationServer3D.free_rid(map)
		region = RID()

# ---------- 찾기 ----------
func find(n: String) -> Node3D:
	return _names.get(n)

func has(n: String) -> bool:
	return _names.has(n)

func mats(prefix: String) -> Array:
	var out := []
	for k in _mats:
		if String(k).begins_with(prefix):
			out.append_array(_mats[k])
	return out

# 꼬리표가 같은 빛의 세기 (1 = 원래대로)
var _lit := {}                       # 꼬리표 → 지금 세기
func lit_k(tag: String) -> float:
	return _lit.get(tag, 1.0)

func dim(tag: String, k: float, part := "") -> void:
	_lit[tag] = k
	for q in lamps:
		if q["tag"] == tag and (part == "" or q["part"] == part):
			q["k"] = k
			(q["l"] as Light3D).light_energy = q["base"] * k
			(q["l"] as Light3D).visible = k > 0.001

# 먼 등은 끄고, 그림자는 가까운 등만 드리운다
func near(p: Vector3) -> void:
	for q in lamps:
		var l: Light3D = q["l"]
		var d := l.global_position.distance_to(p)
		var r := (l as SpotLight3D).spot_range if l is SpotLight3D else ((l as OmniLight3D).omni_range if l is OmniLight3D else 5.0)
		l.visible = q["k"] > 0.001 and (not key in ["villa", "basement"] or l is DirectionalLight3D or (d < 9.0 + minf(r, 5.0) and absf(l.global_position.y - p.y - 1.0) < 5.6))
		l.shadow_enabled = q["sh"] and d < 12.0

# ---------- 계단 ----------
# 곧은 계단 한 줄: [시작 x, 오르는 쪽(±1), z 아래, z 위, 시작 높이, 단 수, 디딤판 너비, 단 높이]. 모델은 art/scene/se/villa.js의 flight()
static func _flights() -> Array:
	var out := []
	for f in 4:
		var y := 2.7 * f
		out.append([0.0, -1.0, 3.6, 5.1, y, 8, 0.28, 0.16875])
		out.append([-2.24, 1.0, 1.5, 3.0, y + 1.35, 8, 0.28, 0.16875])
	return out

static var FLIGHTS := {"villa": _flights()}

# p가 있는 계단과 그 안의 자리(단으로 센 거리). 없으면 빈 배열
func stair(p: Vector3, more := 0.0) -> Array:
	for f in FLIGHTS.get(key, []):
		var u: float = (p.x - f[0]) * f[1] / f[6]
		if p.z > f[2] - 0.15 and p.z < f[3] + 0.15 and u > -more and u < f[5] + more and absf(p.y - (f[4] + clampf(u, 0.0, f[5]) * f[7])) < 0.75:
			return [f, u]
	return []

# ---------- 걷기 ----------
const UP := Vector3.UP

# p에서 d만큼 (수평으로) 옮긴 자리. 벽에 닿으면 벽을 따라 미끄러진다
func step(p: Vector3, d: Vector3) -> Vector3:
	var n := maxi(1, ceili(d.length() / 0.045))
	for i in n:
		var q := p + d / n
		q = _gate(p, q)
		var h := NavigationServer3D.map_get_closest_point_to_segment(map, q + UP * 0.45, q - UP * 0.45, true)
		if Vector2(h.x - q.x, h.z - q.z).length() < 0.012 and absf(h.y - p.y) < 0.4:
			p = h
			continue
		var c := NavigationServer3D.map_get_closest_point(map, q)
		if c.distance_to(p) < 0.35:
			p = c
	return p

func ground(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(map, p)

# 뽑은 바닥은 진짜 바닥보다 조금 높다. 사람의 발은 이만큼 내려 딛는다
const SINK := 0.04
func sole(p: Vector3) -> Vector3:
	return ground(p) - UP * SINK

func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(map, a, b, true)

# 닫힌 문은 지나갈 수 없다
func gate(n: String, on: bool, a := Vector3.ZERO, b := Vector3.ZERO) -> void:
	if on:
		gates[n] = [Vector2(a.x, a.z), Vector2(b.x, b.z), a.y]
	else:
		gates.erase(n)

func _gate(p: Vector3, q: Vector3) -> Vector3:
	for k in gates:
		var g: Array = gates[k]
		if absf(q.y - float(g[2])) > 1.2:
			continue
		var w := Vector2(q.x, q.z)
		var c := Geometry2D.get_closest_point_to_segment(w, g[0], g[1])
		var was := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), g[0], g[1])
		var off := Vector2(p.x, p.z) - was
		if w.distance_to(c) < 0.26 and off.length() > 0.01 and w.distance_to(c) < off.length():
			var nrm := off.normalized()
			var o := c + nrm * maxf(0.26, 0.0)
			q.x = o.x
			q.z = o.y
	return q
