# 문밖에 선 윤도겸. 문 앞 카메라로만 보인다. 표정은 늘 같고 [확정], 숨 쉬고 눈을 깜빡이며 문을 본다
class_name Doorman
extends Node3D

const AT := Vector3(2.5, -0.12, 7.95)

var m
var body: Node3D
var head: Node3D
var eyes: Array[Node3D] = []
var here := false            # 문 앞에 서 있다
var at_lens := 0.0           # 눈이 문에서 카메라로 옮겨 온 정도
var t := 0.0

func setup(main) -> void:
	m = main

func stand(on: bool) -> void:
	here = on
	if on and body == null:
		_load()

func _load() -> void:
	body = m._load_glb("res://assets/dogyeom.glb", 0.16, true)
	var lens := ShaderMaterial.new()
	lens.shader = load("res://shaders/lens.gdshader")
	lens.render_priority = 1
	lens.set_shader_parameter("lit", 0.3)
	lens.set_shader_parameter("opacity", 0.5)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 2                # 방 안의 등은 닿지 않는다
		for i in mi.mesh.get_surface_count():
			var mt := mi.get_surface_override_material(i) as ShaderMaterial
			mt.set_shader_parameter("vcol", 1.0)
			if mt.resource_name == "DG_LENS":
				mi.set_surface_override_material(i, lens)
			elif mt.resource_name == "DG_FACE":
				mt.set_shader_parameter("roughness", 0.72)
	# 눈을 머리에 붙인다
	head = m._find(body, "DG_HEAD")
	for e in ["DG_EYE_L", "DG_EYE_R"]:
		var en: Node3D = m._find(body, e)
		var at := en.position - head.position
		en.get_parent().remove_child(en)
		en.owner = null
		head.add_child(en)
		en.position = at
		eyes.append(en)
	add_child(body)

func _process(delta: float) -> void:
	visible = here and m.place == "room" and m.cam_feed
	if not visible:
		return
	t += delta
	body.transform = Transform3D(Basis(Vector3.UP, PI - 0.12).scaled(Vector3(1.0, 1.0 + sin(t * 1.5) * 0.0012, 1.0)), AT)
	head.rotation = Vector3(0.08 + sin(t * 0.43) * 0.02, sin(t * 0.29) * 0.05, sin(t * 0.37 + 1.0) * 0.02)
	# 3~5초에 한 번 눈을 깜빡인다
	var k := fposmod(t + sin(floorf(t / 4.1) * 7.3) * 0.7 + 1.0, 4.1)
	(head as MeshInstance3D).set("blend_shapes/blink", smoothstep(0.0, 0.07, k) * (1.0 - smoothstep(0.11, 0.24, k)))
	var to := Vector3(2.35, 1.3, 7.0).lerp(m.DOOR_CAM, smoothstep(0.0, 1.0, at_lens))
	for e in eyes:
		var d: Vector3 = (head.global_basis.inverse() * (to - e.global_position)).normalized()
		e.rotation = Vector3(clampf(-asin(d.y), -0.2, 0.3), clampf(atan2(d.x, d.z), -0.4, 0.4), 0.0)
