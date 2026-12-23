# 막차 안. 길과 먼 불빛이 뒤로 흐르고, 가로등 빛이 창으로 쓸고 지나간다
class_name BusRide
extends Node3D

const SEAT := Vector3(0.84, 1.30, 0.04)
var g
var model: Node3D
var lamp: Light3D
var t := 0.0
var run := 1.0

func setup(game) -> void:
	g = game
	model = (load("res://assets/bus.glb") as PackedScene).instantiate()
	add_child(model)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			var pm := PS1.convert(src)
			if pm:
				mi.set_surface_override_material(i, pm)
				if pm.resource_name == "BUS_CLOCK":
					pm.set_shader_parameter("emission_energy", 0.0)
			var bm := src as BaseMaterial3D
			if bm and (bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.emission_enabled):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 6:
		(model.find_child("Rider%d" % i, true, false) as Node3D).visible = false      # 손님은 나 하나다
	# 천장 등은 절반만 켜져 있다
	_omni(Vector3(0.0, 1.95, -0.7), "#c4d0c2", 3.6, 4.4)
	_omni(Vector3(0.0, 1.95, -3.0), "#aebccb", 4.0, 4.8)
	_omni(Vector3(0.0, 1.95, -5.2), "#aebccb", 2.8, 3.8)
	_omni(Vector3(0.4, 1.6, -4.6), "#ff5030", 0.5, 1.8)
	_omni(Vector3(0.75, 1.85, 0.2), "#cdd6c0", 2.1, 2.6)
	lamp = Lamps.make({"type": "spot", "color": "#ffb060", "energy": 24.0, "pos": [3.4, 3.4, 0.0], "target": [0.4, 0.8, 0.0], "shadow": true, "range": 10.0, "decay": 1.6, "angle": 1.35, "penumbra": 0.9})
	lamp.shadow_bias = 0.06
	add_child(lamp)

func _omni(p: Vector3, c: String, e: float, r: float) -> void:
	add_child(Lamps.make({"type": "omni", "color": c, "energy": e, "pos": [p.x, p.y, p.z], "shadow": false, "range": r, "decay": 1.6}))

func tick(dt: float) -> void:
	t += dt * run
	g.bus_run = run
	(model.find_child("Road", true, false) as Node3D).position.z = fmod(t * 7.0, 24.0)
	(model.find_child("Far", true, false) as Node3D).position.z = fmod(t * 3.0, 40.0)
	var z := fmod(t * 7.0, 24.0)
	lamp.position.z = z - 24.0 if z > 12.0 else z
