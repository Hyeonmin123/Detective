# 움직임 기록: 걸은 길, 고개의 방향, 연 문을 고르게(초당 30번) 적어 두었다가 그 시각의 것을 돌려준다.
# 6장에서 적은 것을 4장에서 되살린다
class_name Trace
extends RefCounted

const RATE := 30.0

var pos := PackedVector3Array()      # 눈의 자리
var yaw := PackedFloat32Array()      # 끊기지 않게 이어 적는다
var pitch := PackedFloat32Array()
var events: Array = []               # [시각, 이름]
var t := 0.0

func clear() -> void:
	pos.clear(); yaw.clear(); pitch.clear(); events.clear()
	t = 0.0

func rec(delta: float, p: Vector3, yw: float, pt: float) -> void:
	t += delta
	while pos.size() <= int(t * RATE):
		if yaw.size() > 0:
			yw = yaw[-1] + wrapf(yw - yaw[-1], -PI, PI)
		pos.append(p)
		yaw.append(yw)
		pitch.append(pt)

func mark(name: String) -> void:
	events.append([t, name])

func length() -> float:
	return maxf(0.0, (pos.size() - 1) / RATE)

func when(name: String) -> float:
	for e in events:
		if e[1] == name:
			return e[0]
	return -1.0

func at(tt: float) -> Dictionary:
	var f := clampf(tt, 0.0, length()) * RATE
	var i := mini(int(f), pos.size() - 1)
	var j := mini(i + 1, pos.size() - 1)
	var k := f - i
	return {"pos": pos[i].lerp(pos[j], k), "yaw": lerpf(yaw[i], yaw[j], k), "pitch": lerpf(pitch[i], pitch[j], k)}

func pack() -> Dictionary:
	return {"t": t, "pos": pos, "yaw": yaw, "pitch": pitch, "events": events.duplicate(true)}

func unpack(d: Dictionary) -> void:
	t = d["t"]
	pos = d["pos"]
	yaw = d["yaw"]
	pitch = d["pitch"]
	events = d["events"].duplicate(true)
