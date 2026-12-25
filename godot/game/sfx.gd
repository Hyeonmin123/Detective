# 소리. 효과음은 모두 실제로 녹음된 것(CC0)을 잘라 쓴다 (art/sound_se, 소리_출처.md). 목소리만 AI로 만들었다 (art/voice).
#   play     한 번 나는 소리. 이름 뒤에 번호가 붙은 것이 여럿이면 앞에 낸 것과 다른 것을 고른다
#   bed      늘 깔리는 소리 {이름: 크기}. 바뀌면 천천히 섞인다
#   near     자리에서 이어지는 소리 (냉장고, 시계)
#   speak    대사의 목소리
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
const VDIR := "res://game/voice/"
var fx_db := 0.0                      # 설정에서 정한 크기: 말소리 말고 나머지
var voice_db := 0.0                   # 말소리
var vox3: AudioStreamPlayer3D         # 목소리: 말하는 사람의 입에서 들린다. 내 말은 소리가 없다
var vox_at: Variant = null            # 목소리가 나는 자리 (Vector3나 Callable)
var air := 0.0                        # 장소 소리(bed, near) 전체를 줄인 만큼 (dB)
var _air := [0.0, 0.0]                # [목표, 빠르기]
const LIFT := 6.0                     # 말소리가 없는 만큼 한 번 나는 소리를 모두 키운다. 놀라는 장면의 소리는 그만큼 빼고 부른다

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
	_dull("Deep", 1500.0, 0.85, 0.34)          # 다른 층에서 올라오는 소리
	_dull("Wall", 1050.0, 0.30, 0.10)          # 닫힌 문 너머의 소리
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
	vox3 = _p3()
	vox3.unit_size = 2.6
	vox3.max_db = 1.0
	vox3.attenuation_filter_db = -3.0
	vox3.panning_strength = 0.5
	if AudioServer.get_bus_effect_count(0) == 0:
		var lm := AudioEffectHardLimiter.new()
		lm.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, lm)

func _dull(n: String, hz: float, size: float, wet: float) -> void:
	if AudioServer.get_bus_index(n) >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, n)
	AudioServer.set_bus_send(i, "Master")
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = hz
	AudioServer.add_bus_effect(i, lp)
	var rv := AudioEffectReverb.new()
	rv.room_size = size
	rv.damping = 0.5
	rv.wet = wet
	rv.dry = 0.9
	AudioServer.add_bus_effect(i, rv)

func _p3() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.unit_size = 2.2
	p.max_db = 3.0 + LIFT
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
	db += LIFT
	if at == null:
		for p in pool:
			if not p.playing:
				p.stream = get_stream(k)
				p.volume_db = db + fx_db
				p.pitch_scale = vary
				p.bus = bus if bus != "" else "Room"
				p.play()
				return
		return
	for p in pool3:
		if not p.playing:
			p.stream = get_stream(k)
			p.volume_db = db + fx_db
			p.pitch_scale = vary
			p.bus = bus if bus != "" else "Room"
			p.position = at
			p.play()
			return

# 비워서 부르면 장소가 모두 고요해진다 (air.gd의 소리도 함께 멎는다)
var still := false
func bed(d: Dictionary, sec := 1.5) -> void:
	still = d.is_empty()
	for n in d:
		if not beds.has(n):
			var s: AudioStreamOggVorbis = (get_stream(n) as AudioStreamOggVorbis).duplicate()
			s.loop = true
			var p := AudioStreamPlayer.new()
			p.stream = s
			p.volume_db = -70.0
			add_child(p)
			p.play(randf() * s.get_length())
			beds[n] = [p, -70.0, 30.0, -70.0]
		beds[n][1] = d[n]
		beds[n][2] = 45.0 / maxf(sec, 0.05)
	for n in beds:
		if not d.has(n):
			beds[n][1] = -80.0
			beds[n][2] = 45.0 / maxf(sec, 0.05)

func near(id: String, n: String, at: Vector3, db: float, unit := 1.0, bus := "Room", pitch := 1.0) -> void:
	hush_near(id)
	var s: AudioStreamOggVorbis = (get_stream(n) as AudioStreamOggVorbis).duplicate()
	s.loop = true
	var p := _p3()
	p.stream = s
	p.volume_db = db + fx_db + air
	p.set_meta("db", db)
	p.unit_size = unit
	p.position = at
	p.bus = bus
	p.max_db = 3.0
	p.pitch_scale = pitch
	p.play(randf() * s.get_length())
	nears[id] = p

# 설정한 소리 크기 (0~1). 전체, 말소리, 나머지
func volumes(all: float, voice: float, fx: float) -> void:
	AudioServer.set_bus_mute(0, all <= 0.0)
	AudioServer.set_bus_volume_db(0, _db(all))
	voice_db = _db(voice)
	fx_db = _db(fx)
	for k in nears:
		nears[k].volume_db = float(nears[k].get_meta("db")) + fx_db + air

static func _db(v: float) -> float:
	return -80.0 if v <= 0.0 else 20.0 * log(v) / log(10.0) * 1.6

# 장소 소리를 뚝 끊거나(on) 천천히 되돌린다
func cut_air(on: bool, sec: float) -> void:
	if not on:
		air = maxf(air, -30.0)
	_air = [-34.0 if on else 0.0, (34.0 if on else 30.0) / maxf(sec, 0.02)]

func hush_near(id := "") -> void:
	for k in nears.keys():
		if id == "" or k == id:
			(nears[k] as Node).queue_free()
			nears.erase(k)

func speak(id: String, at: Variant, bus := "Room", db := 0.0) -> void:
	if _cut:
		_cut.kill()
	vox_at = at
	vox3.stream = load(VDIR + id + ".ogg")
	vox3.volume_db = db + voice_db
	vox3.max_db = 1.0 if not id.begins_with("s_") else 1.0 + LIFT
	vox3.bus = bus
	vox3.position = at.call() if at is Callable else at
	vox3.play()

# 말을 끊는다. 뚝 끊기지 않게 짧게 줄인다
func hush_voice() -> void:
	if not vox3.playing:
		return
	_cut = create_tween()
	_cut.tween_property(vox3, "volume_db", -60.0, 0.09)
	_cut.tween_callback(vox3.stop)

var _cut: Tween

func _process(delta: float) -> void:
	if vox3.playing and vox_at is Callable and vox_at.is_valid() and (vox_at.get_object() as Node).is_inside_tree():
		vox3.position = vox_at.call()
	if air != _air[0]:
		air = move_toward(air, _air[0], delta * _air[1])
		for k in nears:
			nears[k].volume_db = float(nears[k].get_meta("db")) + fx_db + air
	for n in beds.keys():
		var b: Array = beds[n]
		var p: AudioStreamPlayer = b[0]
		b[3] = move_toward(b[3], b[1], delta * b[2])
		p.volume_db = b[3] + fx_db + air
		if b[3] <= -75.0:
			p.queue_free()
			beds.erase(n)
