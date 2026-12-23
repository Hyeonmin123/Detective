# 장소마다의 분위기: 빛의 세기와 색, 바랜 정도, 때, 안개, 필름 느낌. 값은 data/mood.json에 있다
class_name Mood
extends RefCounted

static var _all := {}

static func of(place: String) -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://data/mood.json"))
	var d: Dictionary = (_all["base"] as Dictionary).duplicate(true)
	var p: Variant = _all.get(place, {})
	if p is String:
		p = _all[p]
	d.merge(p, true)
	return d

static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

# 화면 전체에 거는 것들
static func apply(d: Dictionary, post: ShaderMaterial) -> void:
	var f: Array = d["fog"]
	RenderingServer.global_shader_parameter_set("look_wash", float(d["wash"]))
	RenderingServer.global_shader_parameter_set("look_grime", float(d["grime"]))
	RenderingServer.global_shader_parameter_set("look_face", float(d["face"]))
	RenderingServer.global_shader_parameter_set("look_fog", Vector4(f[0], f[1], f[2], f[3]))
	RenderingServer.global_shader_parameter_set("look_fog_from", float(f[4]))
	post.set_shader_parameter("film", 1.0)
	post.set_shader_parameter("film_lo", _v3(d["lo"]))
	post.set_shader_parameter("film_hi", _v3(d["hi"]))
	for k in ["sat", "toe", "gain", "grain", "vign"]:
		post.set_shader_parameter("film_" + k, float(d[k]))

# 분위기를 끈다
static func clear(post: ShaderMaterial) -> void:
	for k in ["look_wash", "look_grime", "look_fog_from"]:
		RenderingServer.global_shader_parameter_set(k, 0.0)
	RenderingServer.global_shader_parameter_set("look_face", 1.0)
	RenderingServer.global_shader_parameter_set("look_fog", Vector4.ZERO)
	post.set_shader_parameter("film", 0.0)

# 빛 하나: lights의 꼬리표가 맞으면 세기를 곱하고 색을 바꾼다. [세기] 또는 [세기, "#색"]
static func light(d: Dictionary, l: Dictionary) -> Dictionary:
	var t: Dictionary = d["lights"]
	var key: String = l["tag"] if t.has(l["tag"]) else ("*" if t.has("*") else "")
	if key == "":
		return l
	var o := l.duplicate()
	var a: Array = t[key]
	o["energy"] = float(l["energy"]) * float(a[0])
	if a.size() > 1:
		o["color"] = a[1]
	return o
