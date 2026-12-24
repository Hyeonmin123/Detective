# 막차. 길과 먼 불빛이 뒤로 흐르고, 가로등 빛이 창으로 쓸고 지나간다. 정류장에 서면 뒷문이 열린다
class_name BusRide
extends Node

const SEAT := Vector3(0.84, 1.18, 0.60)          # 뒷문 바로 뒷자리
const UP := Vector3(0.24, 0.0, 0.52)              # 일어서면 서는 자리
const DOOR := Vector3(1.05, 1.0, -0.68)
const RADIO := Vector3(-0.5, 1.2, -4.6)
const SPEAKER := Vector3(0.72, 2.0, 0.6)
const SPEED := 7.0

var g
var place: Place
var lamp: Light3D
var dist := 0.0
var run := 1.0
var stop_at := 1e9                                # 정류장까지 온 거리
var _straps: Array = []
var _doors: Array = []
var _acc := 0.0
var _was := 1.0

func setup(game) -> void:
	g = game
	place = g.place
	for n in ["LED_B", "LED_C", "STOP"]:
		place.find(n).visible = false
	for n in place._names:
		if String(n).begins_with("STRAP"):
			_straps.append(place._names[n])
	for n in ["DOOR_BUS_A", "DOOR_BUS_B"]:
		var d: Node3D = place.find(n)
		if not d.has_meta("home"):
			d.set_meta("home", d.position)
		d.position = d.get_meta("home")
		_doors.append(d)
	_bell(0.10)
	lamp = Lamps.make({"type": "spot", "color": "#ffb060", "energy": 20.0, "pos": [3.4, 4.6, 0.0], "target": [0.2, 0.7, 0.0], "shadow": true, "range": 11.0, "decay": 1.5, "angle": 1.2, "penumbra": 0.9})
	lamp.shadow_bias = 0.06
	place.add_child(lamp)
	g.ticked.connect(tick)
	tick()

func _exit_tree() -> void:
	if is_instance_valid(lamp):
		lamp.queue_free()

func sign_on(n: String) -> void:
	for k in ["LED_A", "LED_B", "LED_C"]:
		place.find(k).visible = k == n

func _bell(e: float) -> void:
	for m in place.mats("GLOW_BELL"):
		m.set_shader_parameter("emission_energy", e)

func rang() -> void:
	_bell(2.2)
	sign_on("LED_C")

# sec초 동안 줄여서 정류장에 맞춰 선다
func halt(sec: float) -> void:
	stop_at = dist + SPEED * sec * 0.5
	place.find("STOP").visible = true
	await g.act.slide(1.0, 0.0, sec, func(k): run = k)
	run = 0.0

func open_doors() -> void:
	await g.act.slide(0.0, 1.0, 1.1, func(k):
		for i in 2:
			var d: Node3D = _doors[i]
			d.position = d.get_meta("home") + Vector3(0.075 * smoothstep(0.0, 0.3, k), 0, (-0.60 if i == 0 else 0.60) * smoothstep(0.15, 1.0, k)))

func tick() -> void:
	if not is_inside_tree() or g.place != place:
		return
	var dt: float = g.dt
	dist += dt * run * SPEED
	g.bus_run = run
	place.find("ROAD").position.z = fmod(dist, 48.0)
	place.find("FAR").position.z = fmod(dist * 0.35, 80.0)
	place.find("STOP").position.z = dist - stop_at - 0.68 if stop_at < 1e8 else -200.0
	lamp.position.z = fposmod(dist + 6.0 + 12.0, 24.0) - 12.0
	# 손잡이는 버스가 흔들리는 대로 따라 흔들린다
	_acc = lerpf(_acc, (run - _was) / maxf(dt, 0.001), 1.0 - exp(-dt * 3.0))
	_was = run
	var t: float = g.sway
	for i in _straps.size():
		var s: Node3D = _straps[i]
		s.rotation.x = -_acc * 0.35 + run * 0.045 * sin(t * 2.7 + i * 0.5)
		s.rotation.z = run * 0.06 * sin(t * 2.1 + i * 0.37)
