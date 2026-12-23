# 소리. 모두 실제로 녹음된 것(CC0)을 잘라 쓴다 (art/sound_se, 소리_출처.md). 합성한 소리는 없다.
#   play     한 번 나는 소리. 이름 뒤에 번호가 붙은 것이 여럿이면 앞에 낸 것과 다른 것을 고른다
#   bed      늘 깔리는 소리 {이름: 크기}. 바뀌면 천천히 섞인다
#   near     자리에서 이어지는 소리 (냉장고, 시계)
class_name Snd
extends Node

const DIR := "res://game/snd/"
var bank := {}
var last := {}
var pool: Array[AudioStreamPlayer] = []
var pool3: Array[AudioStreamPlayer3D] = []
var beds := {}                        # 이름 → [player, 목표 dB, 섞는 빠르기]
var nears := {}
var ear: AudioListener3D
var cut := 0.0                        # 1이면 모든 소리를 줄인다 (까만 화면)

func _ready() -> void:
	for n in ["Room", "Hall", "Out"]:
		if AudioServer.get_bus_index(n) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master")
		if n != "Out":
			var rv := AudioEffectReverb.new()
			rv.room_size = 0.22 if n == "Room" else 0.62
			rv.damping = 0.75 if n == "Room" else 0.55
			rv.wet = 0.06 if n == "Room" else 0.20
			rv.dry = 0.96
			rv.hipass = 0.12
			AudioServer.add_bus_effect(i, rv)
	for f in DirAccess.get_files_at(DIR):
		f = f.trim_suffix(".import").trim_suffix(".remap")
		if f.ends_with(".ogg"):
			bank[f.get_basename()] = null
	ear = AudioListener3D.new()
	add_child(ear)
	ear.make_current()
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	for i in 14:
		pool3.append(_p3())

func _p3() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.unit_size = 2.2
	p.max_db = 3.0
	p.attenuation_filter_cutoff_hz = 9000.0
	p.attenuation_filter_db = -10.0
	p.panning_strength = 0.7
	add_child(p)
	return p

func get_stream(n: String) -> AudioStream:
	if bank.get(n) == null:
		bank[n] = load(DIR + n + ".ogg")
	return bank[n]

func pick(n: String) -> String:
	if bank.has(n):
		return n
	var c := 0
	while bank.has(n + str(c)):
		c += 1
	if c == 0:
		push_warning("없는 소리: " + n)
		return ""
	var i := randi() % c
	if c > 1 and last.get(n, -1) == i:
		i = (i + 1 + randi() % (c - 1)) % c
	last[n] = i
	return n + str(i)

# at: 자리(Vector3). 없으면 내 몸에서 나는 소리
func play(n: String, db := 0.0, at: Variant = null, bus := "", pitch := 1.0) -> void:
	var k := pick(n)
	if k == "":
		return
	var vary := pitch * randf_range(0.97, 1.03)
	if at == null:
		for p in pool:
			if not p.playing:
				p.stream = get_stream(k)
				p.volume_db = db
				p.pitch_scale = vary
				p.bus = bus if bus != "" else "Room"
				p.play()
				return
		return
	for p in pool3:
		if not p.playing:
			p.stream = get_stream(k)
			p.volume_db = db
			p.pitch_scale = vary
			p.bus = bus if bus != "" else "Room"
			p.position = at
			p.play()
			return

func bed(d: Dictionary, sec := 1.5) -> void:
	for n in d:
		if not beds.has(n):
			var s: AudioStreamOggVorbis = (get_stream(n) as AudioStreamOggVorbis).duplicate()
			s.loop = true
			var p := AudioStreamPlayer.new()
			p.stream = s
			p.volume_db = -70.0
			add_child(p)
			p.play(randf() * s.get_length())
			beds[n] = [p, -70.0, 30.0]
		beds[n][1] = d[n]
		beds[n][2] = 45.0 / maxf(sec, 0.05)
	for n in beds:
		if not d.has(n):
			beds[n][1] = -80.0
			beds[n][2] = 45.0 / maxf(sec, 0.05)

func near(id: String, n: String, at: Vector3, db: float, unit := 1.0) -> void:
	hush_near(id)
	var s: AudioStreamOggVorbis = (get_stream(n) as AudioStreamOggVorbis).duplicate()
	s.loop = true
	var p := _p3()
	p.stream = s
	p.volume_db = db
	p.unit_size = unit
	p.position = at
	p.bus = "Room"
	p.play(randf() * s.get_length())
	nears[id] = p

func hush_near(id := "") -> void:
	for k in nears.keys():
		if id == "" or k == id:
			(nears[k] as Node).queue_free()
			nears.erase(k)

func _process(delta: float) -> void:
	for n in beds.keys():
		var b: Array = beds[n]
		var p: AudioStreamPlayer = b[0]
		p.volume_db = move_toward(p.volume_db, b[1], delta * b[2])
		if p.volume_db <= -75.0:
			p.queue_free()
			beds.erase(n)
