extends Node
class_name Sfx
# 소리: 파일 없이 처음에 한 번 합성해 둔다 (22050Hz, 16비트, 모노).
# 이야기의 [소리] 자막을 글자로 알아보고 맞는 소리를 낸다.
# 늘 깔리는 소리: 방의 웅웅거림(냉장고), 창밖 공회전(주원의 차), 아침의 차 소리와 새.
# 소리마다 자리가 있다(POS). 이어폰을 끼면 문, 창, 계단 쪽이 구별된다. 문밖(Out)과 창밖(Win)의 소리는 벽을 지나 먹먹하다.

const RATE := 22050

const POS := {
	"door": Vector3(2.35, 1.1, 7.0), "lever": Vector3(2.73, 0.95, 7.0), "front": Vector3(2.2, 0.0, 7.9), "stair": Vector3(-3.9, -0.6, 8.3),
	"bell": Vector3(1.42, 1.5, 6.45), "switch": Vector3(1.41, 1.2, 6.86), "window": Vector3(1.65, 1.3, -1.5), "alley": Vector3(-6.0, -4.0, -5.0),
	"desk": Vector3(3.0, 0.8, 0.95), "fridge": Vector3(3.0, 0.6, 5.75), "bath": Vector3(0.6, 0.9, 5.2),
}

const OUT_HZ := 1500.0               # 닫힌 문 너머의 소리: 이보다 높은 소리는 벽에 막힌다

var bank := {}                       # 이름 → AudioStreamWAV
var pool: Array[AudioStreamPlayer] = []
var pool3: Array[AudioStreamPlayer3D] = []   # 자리가 있는 소리
var ear: AudioListener3D             # 초아의 귀 (main.gd가 매 프레임 옮긴다)
var hum: AudioStreamPlayer3D
var pad: AudioStreamPlayer
var engine: AudioStreamPlayer3D
var traffic: AudioStreamPlayer
var rng := RandomNumberGenerator.new()

# main.gd가 매 프레임 알려 준다
var car_idle := false                # 창밖에 시동 걸린 차
var sky := 0.0                       # 0 밤 ~ 3 아침
var place := "room"                  # title | bus | hall | room
var hush := false                    # 까만 화면: 깔리는 소리를 낮춘다
var fridge := true                   # 냉장고가 돌고 있다 (dread.gd가 끄고 켠다)
var ajar := false                    # 문이 열려 있다: 문밖 소리가 또렷해진다
var shut_in := false                 # 옷장 안: 모든 소리가 먹먹하다
var fear := 0.0                      # 낮은 울림의 세기 (dread.gd)
var line := ""                       # 전화 너머에 깔리는 소리: "" | line_room | line_wind (main.gd)
var line_p: AudioStreamPlayer
var phone_desk := true               # 언니 폰이 책상 위에 있다
var road: AudioStreamPlayer
var still: AudioStreamPlayer

var _clock := 0.0
var _buzz_at := -10.0
var _bird_in := 8.0
var _out_hz := OUT_HZ
var _out_lp: AudioEffectLowPassFilter
var _room_lp: AudioEffectLowPassFilter
var _room_i := 0

func _ready() -> void:
	rng.seed = 4170
	_buses()
	_build()
	ear = AudioListener3D.new()
	add_child(ear)
	ear.make_current()
	for i in 14:
		pool3.append(_p3("Room"))
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	hum = _loop3("hum", -80.0, "fridge", "Room")
	hum.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	hum.unit_size = 2.5
	engine = _loop3("engine", -80.0, "window", "Room")
	traffic = _loop("traffic", -80.0)
	road = _loop("road", -80.0)
	still = _loop("still", -80.0)
	pad = _loop("pad", -80.0)
	line_p = _loop("line_room", -80.0)

# 소리의 길: 방(Room) ← 문밖(Out), 창밖(Win)
func _buses() -> void:
	if AudioServer.get_bus_index("Room") >= 0:
		_room_i = AudioServer.get_bus_index("Room")   # '처음부터 다시': 이미 만들어 두었다
		_room_lp = AudioServer.get_bus_effect(_room_i, 0)
		_out_lp = AudioServer.get_bus_effect(AudioServer.get_bus_index("Out"), 0)
		return
	for n in ["Room", "Out", "Win"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master" if n == "Room" else "Room")
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = {"Room": 750.0, "Out": OUT_HZ, "Win": 1600.0}[n]
		AudioServer.add_bus_effect(i, lp)
		match n:
			"Room":
				_room_i = i
				_room_lp = lp
				AudioServer.set_bus_effect_enabled(i, 0, false)
			"Out":
				_out_lp = lp
				# 타일 깔린 빈 복도의 울림
				var rv := AudioEffectReverb.new()
				rv.room_size = 0.55
				rv.damping = 0.6
				rv.wet = 0.22
				rv.dry = 0.95
				rv.hipass = 0.1
				AudioServer.add_bus_effect(i, rv)

func _p3(bus: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED   # 크기는 부르는 쪽이 정하고, 자리는 방향만 정한다
	p.attenuation_filter_cutoff_hz = 20500.0
	p.panning_strength = 0.75     # 한쪽 귀로만 쏠리지 않게
	p.max_db = 6.0
	p.bus = bus
	add_child(p)
	return p

func _loop3(n: String, db: float, at: String, bus: String) -> AudioStreamPlayer3D:
	var p := _p3(bus)
	p.stream = bank[n]
	p.volume_db = db
	p.position = POS[at]
	p.play()
	return p

func _loop(n: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = bank[n]
	p.volume_db = db
	add_child(p)
	p.play()
	return p

func _process(delta: float) -> void:
	_clock += delta
	# 장소마다 깔리는 소리: 방은 냉장고, 버스는 엔진과 바퀴, 복도는 형광등과 바람
	var low := 14.0 if hush else 0.0
	var hm := -17.0 if place == "room" else (-20.0 if place == "title" else -60.0)
	hum.volume_db = move_toward(hum.volume_db, (hm if fridge or place != "room" else -64.0) - low, delta * (30.0 if fridge else 55.0))
	_out_hz = move_toward(_out_hz, 7500.0 if ajar else OUT_HZ, delta * 12000.0)
	_out_lp.cutoff_hz = _out_hz
	AudioServer.set_bus_effect_enabled(_room_i, 0, shut_in)
	# 겁이 날수록 낮은 울림이 아주 작게 차오른다. 심장 소리는 쓰지 않는다: 조용한 것이 더 무섭다
	var fr := 0.0 if hush else fear
	pad.volume_db = move_toward(pad.volume_db, lerpf(-50.0, -29.0, clampf(fr * 1.2, 0.0, 1.0)) if fr > 0.05 else -80.0, delta * 16.0)
	if line != "" and line_p.stream != bank[line]:
		line_p.stream = bank[line]
		line_p.play()
	line_p.volume_db = move_toward(line_p.volume_db, -6.0 if line != "" else -80.0, delta * (160.0 if line != "" else 400.0))
	road.volume_db = move_toward(road.volume_db, (-14.0 if place == "bus" else -70.0) - low, delta * 30.0)
	still.volume_db = move_toward(still.volume_db, {"hall": -19.0, "title": -23.0}.get(place, -70.0) - low, delta * 25.0)
	# 공회전: 차가 있으면 천천히 커지고, 떠나면 잦아든다
	var eg := -25.0 if car_idle else -80.0
	engine.volume_db = move_toward(engine.volume_db, eg, delta * (12.0 if car_idle else 30.0))
	# 아침으로 갈수록 바깥이 깨어난다
	var day := clampf((sky - 1.0) / 2.0, 0.0, 1.0)
	traffic.volume_db = linear_to_db(0.004 + 0.07 * day * day)
	if sky > 2.2:
		_bird_in -= delta
		if _bird_in <= 0.0:
			_bird_in = rng.randf_range(3.0, 9.0) / clampf(sky - 1.8, 0.4, 1.2)
			play("bird%d" % rng.randi_range(0, 2), rng.randf_range(-22.0, -15.0), rng.randf_range(0.9, 1.12), "window")

# ---------- 내기 ----------
# at: 자리 (POS의 이름이나 좌표). 없으면 귀 바로 곁에서 난다. bus: Room | Out(문밖) | Win(창밖)
func play(n: String, db := 0.0, pitch := 1.0, at: Variant = null, bus := "Room") -> void:
	if not bank.has(n):
		return
	if at != null:
		for p in pool3:
			if not p.playing:
				p.stream = bank[n]
				p.volume_db = db
				p.pitch_scale = pitch
				p.position = POS[at] if at is String else at
				p.bus = bus
				p.play()
				return
		return
	for p in pool:
		if not p.playing:
			p.stream = bank[n]
			p.volume_db = db
			p.pitch_scale = pitch
			p.play()
			return

# 발소리 여러 번: a에서 b로 걸으며 소리 크기가 db0에서 db1로 (다가오거나 멀어진다)
func steps(n: int, gap: float, db0: float, db1: float, delay := 0.0, many := false, a := "front", b := "stair") -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	for i in n:
		var k := float(i) / maxf(1.0, float(n - 1))
		var at: Vector3 = (POS[a] as Vector3).lerp(POS[b], k) + Vector3(0, 0, 0.12 if i % 2 else -0.12)
		play("step%d" % (i % 3), lerpf(db0, db1, k), rng.randf_range(0.93, 1.05), at, "Out")
		if many:
			play("step%d" % ((i + 1) % 3), lerpf(db0, db1, k) - 4.0, rng.randf_range(0.85, 0.98), at + Vector3(-0.8, 0, 0), "Out")
		await get_tree().create_timer(gap * rng.randf_range(0.9, 1.1)).timeout

func later(n: String, delay: float, db := 0.0, at: Variant = null, bus := "Room") -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	play(n, db, 1.0, at, bus)

# 휴대폰 알림: 진동 한 번 (너무 잦으면 거른다)
func notify(ph: String, chat: String) -> void:
	if _clock - _buzz_at < 1.5:
		return
	_buzz_at = _clock
	var db := -9.0 if ph == "choa" else -13.0   # 초아 폰은 주머니, 언니 폰은 책상 위
	play("ring" if chat == "calls" else "buzz", db, 1.0, "desk" if ph == "unni" and phone_desk else null)

# [소리] 자막 → 소리
const WALK_IN := 3.4                # 계단에서 문 앞까지 걸어오는 시간 (dread.gd의 발 그림자와 맞춘다)
func play_text(s: String) -> void:
	if s.contains("진동"):
		play("buzz2", -7.0)
	if s.begins_with("초인종"):
		play("doorbell", -6.0, 1.0, "bell")
	if s.contains("도어락") or s.contains("오류음"):
		play("keypad" if s.contains("도어락") else "keypad_short", -9.0, 1.0, "lever", "Out")
	var kd := 3.6 if s.contains("복도 발소리") else 0.0   # 발소리가 다가온 뒤에 두드린다
	if s.contains("노크 세 번"):
		later("knock3", kd, -3.0, "door")
	elif s.contains("노크 두 번"):
		later("knock2", kd, -3.0, "door")
	if s.contains("걸쇠"):
		play("latch", -6.0, 1.0, "lever")
	elif s.begins_with("철컥"):
		play("latch", -6.0, 1.0, "lever")
	if s.contains("딸깍"):
		play("click", -8.0, 1.0, "switch")
	if s.contains("문이 닫히"):
		play("door", -6.0, 1.0, "door")
	if s.contains("차 문"):
		play("cardoor", -15.0, 1.0, "window", "Win")
	if s.contains("엔진"):
		play("start", -16.0, 1.0, "window", "Win")
	if s.contains("차가 멈춘다"):
		play("carstop", -12.0, 1.0, "alley", "Win")
		later("cardoor", 5.2, -17.0, "alley", "Win")
	if s.contains("자판"):
		play("keys", -7.0, 1.0, "front", "Out")
	if s.begins_with("툭"):
		play("thud", -3.0, 1.0, Vector3(2.9, -0.1, 8.5), "Out")
		later("shutter", 1.7, -4.0, Vector3(2.6, 1.0, 8.2), "Out")
	if s.contains("발소리"):
		if s.contains("올라오는") and s.contains("멈춘다"):
			if s.contains("빠른"):
				steps(10, 0.29, -15.0, 2.0, 0.0, false, "stair", "front")
			else:
				steps(7, 0.5, -15.0, 2.0, 0.0, false, "stair", "front")
		elif s.contains("여러 사람"):
			if s.contains("아래층"):
				steps(8, 0.22, -20.0, -24.0, 0.0, true, "stair", "stair")
			else:
				steps(12, 0.24, -18.0, -3.0, 0.0, true, "stair", "front")
		elif s.contains("뛰어"):
			steps(9, 0.17, -3.0, -22.0)
		elif s.contains("다가오다가"):
			steps(5, 0.5, -20.0, -8.0, 0.0, false, "stair", "front")
			steps(5, 0.5, -8.0, -22.0, 4.2)
		elif s.contains("멀어") or s.contains("내려간다"):
			steps(7, 0.48, 1.0, -18.0, 0.4)
		elif s.contains("복도 발소리"):
			steps(7, 0.48, -15.0, 1.0, 0.0, false, "stair", "front")
		else:
			steps(6, 0.48, -6.0, -18.0)

# ---------- 합성 ----------
func _buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	b.fill(0.0)
	return b

# 사인파 (배음 목록, 지수 감쇠, 짧은 시작)
func _tone(b: PackedFloat32Array, at: float, dur: float, f: float, amp: float, decay: float, harm := [1.0]) -> void:
	var i0 := int(at * RATE)
	var n := mini(int(dur * RATE), b.size() - i0)
	for i in n:
		var tt := float(i) / RATE
		var env := minf(1.0, tt / 0.003) * exp(-tt / decay) if decay > 0.0 else minf(1.0, tt / 0.01) * minf(1.0, (dur - tt) / 0.02)
		var v := 0.0
		for h in harm.size():
			v += harm[h] * sin(TAU * f * (h + 1) * tt)
		b[i0 + i] += amp * env * v

# 높이가 미끄러지는 소리 (새)
func _sweep(b: PackedFloat32Array, at: float, dur: float, f0: float, f1: float, amp: float) -> void:
	var i0 := int(at * RATE)
	var n := mini(int(dur * RATE), b.size() - i0)
	var ph := 0.0
	for i in n:
		var k := float(i) / n
		ph += TAU * lerpf(f0, f1, k) / RATE
		b[i0 + i] += amp * sin(PI * k) * sin(ph)

# 걸러 낸 잡음 (lp: 낮은 통과 주파수)
func _noise(b: PackedFloat32Array, at: float, dur: float, amp: float, decay: float, lp: float) -> void:
	var i0 := int(at * RATE)
	var n := mini(int(dur * RATE), b.size() - i0)
	var a := 1.0 - exp(-TAU * lp / RATE)
	var y := 0.0
	var gain := sqrt(1.0 / a) * 0.7   # 거르면 작아지는 만큼 키운다
	for i in n:
		var tt := float(i) / RATE
		y += a * (rng.randf_range(-1.0, 1.0) - y)
		var env := minf(1.0, tt / 0.002) * exp(-tt / decay) if decay > 0.0 else 1.0
		b[i0 + i] += amp * env * y * gain

func _wav(b: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var d := PackedByteArray()
	d.resize(b.size() * 2)
	for i in b.size():
		d.encode_s16(i * 2, int(clampf(b[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = d
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = b.size()
	return w

# 되풀이 소리의 이음매: 끝 0.3초를 처음과 섞는다
func _seam(b: PackedFloat32Array) -> void:
	var n := int(0.3 * RATE)
	var s := b.size() - n
	for i in n:
		var k := float(i) / n
		b[i] = b[i] * k + b[s + i] * (1.0 - k)
	b.resize(s)

func _click(b: PackedFloat32Array, at: float, amp := 1.0) -> void:
	_noise(b, at, 0.03, 0.45 * amp, 0.004, 6000.0)
	_tone(b, at, 0.06, 2600.0, 0.1 * amp, 0.01)

func _build() -> void:
	var b: PackedFloat32Array

	# 방의 웅웅거림: 냉장고 50Hz와 배음, 아주 낮은 바람 소리
	b = _buf(4.3)
	_tone(b, 0, 4.3, 50.0, 0.06, 0.0, [1.0, 1.2, 0.35, 0.15])
	_noise(b, 0, 4.3, 0.05, 0.0, 300.0)
	_noise(b, 0, 4.3, 0.08, 0.0, 70.0)
	_seam(b)
	bank["hum"] = _wav(b, true)

	# 창밖 공회전
	b = _buf(4.3)
	var n := b.size()
	_noise(b, 0, 4.3, 0.35, 0.0, 140.0)
	_tone(b, 0, 4.3, 27.0, 0.25, 0.0, [1.0, 0.8, 0.3])
	for i in n:
		b[i] *= 0.75 + 0.25 * sin(TAU * 2.5 * i / RATE)
	_seam(b)
	bank["engine"] = _wav(b, true)

	# 아침의 먼 차 소리
	b = _buf(6.3)
	n = b.size()
	_noise(b, 0, 6.3, 0.5, 0.0, 220.0)
	for i in n:
		b[i] *= 0.6 + 0.4 * sin(TAU * i / n)
	_seam(b)
	bank["traffic"] = _wav(b, true)

	# 버스 안: 낮은 엔진과 바퀴 구르는 소리
	b = _buf(5.3)
	n = b.size()
	_noise(b, 0, 5.3, 0.4, 0.0, 160.0)
	_noise(b, 0, 5.3, 0.06, 0.0, 900.0)
	_tone(b, 0, 5.3, 41.0, 0.16, 0.0, [1.0, 0.7, 0.35, 0.2])
	for i in n:
		b[i] *= 0.82 + 0.18 * sin(TAU * 2.0 * i / n)
	_seam(b)
	bank["road"] = _wav(b, true)

	# 빈 복도: 멀리서 웅 하는 바람과 아주 낮은 울림
	b = _buf(7.3)
	n = b.size()
	_noise(b, 0, 7.3, 0.35, 0.0, 95.0)
	_tone(b, 0, 7.3, 36.7, 0.14, 0.0, [1.0, 0.5])
	_tone(b, 0, 7.3, 38.9, 0.1, 0.0)
	for i in n:
		b[i] *= 0.65 + 0.35 * sin(TAU * i / n - 1.2)
	_seam(b)
	bank["still"] = _wav(b, true)

	# 도어락: 숫자 하나, 틀림, 열림, 저절로 잠김
	b = _buf(0.12)
	_tone(b, 0.0, 0.09, 1320.0, 0.2, 0.0, [1.0, 0.0, 0.2])
	bank["beep"] = _wav(b)
	b = _buf(0.8)
	for i in 3:
		_tone(b, i * 0.2, 0.12, 620.0, 0.22, 0.0, [1.0, 0.4, 0.3])
	bank["lockno"] = _wav(b)
	b = _buf(1.4)
	for i in 4:
		_tone(b, i * 0.13, 0.12, [1047.0, 1319.0, 1568.0, 2093.0][i], 0.17, 0.0, [1.0, 0.0, 0.15])
	_noise(b, 0.62, 0.4, 0.1, 0.0, 2400.0)
	_tone(b, 0.62, 0.4, 190.0, 0.12, 0.0, [1.0, 0.6, 0.4])
	_click(b, 1.04)
	_tone(b, 1.04, 0.2, 130.0, 0.35, 0.04)
	bank["unlock"] = _wav(b)
	b = _buf(1.2)
	_noise(b, 0.0, 0.35, 0.1, 0.0, 2400.0)
	_tone(b, 0.0, 0.35, 170.0, 0.12, 0.0, [1.0, 0.6, 0.4])
	_click(b, 0.36)
	for i in 3:
		_tone(b, 0.5 + i * 0.13, 0.12, [1568.0, 1319.0, 1047.0][i], 0.15, 0.0, [1.0, 0.0, 0.15])
	bank["relock"] = _wav(b)

	# 철문 경첩: 길게 끄는 소리
	b = _buf(1.6)
	for i in 5:
		_sweep(b, i * 0.27, 0.34, 330.0 + i * 38.0, 390.0 + i * 52.0, 0.07)
		_sweep(b, i * 0.27 + 0.05, 0.3, 700.0 + i * 60.0, 640.0 + i * 80.0, 0.035)
	_noise(b, 0.0, 1.5, 0.05, 0.0, 700.0)
	bank["creak"] = _wav(b)

	# 제목: 낮게 떨어지는 울림
	b = _buf(4.5)
	_tone(b, 0.0, 4.4, 41.2, 0.55, 1.5, [1.0, 0.5, 0.2])
	_tone(b, 0.0, 4.4, 43.6, 0.3, 1.7, [1.0, 0.4])
	_noise(b, 0.0, 3.0, 0.4, 0.5, 120.0)
	_tone(b, 0.02, 4.0, 311.0, 0.035, 1.4, [1.0, 0.0, 0.5])
	bank["boom"] = _wav(b)

	# 시동
	b = _buf(1.8)
	n = b.size()
	_noise(b, 0, 1.8, 0.5, 0.0, 180.0)
	_tone(b, 0, 1.8, 32.0, 0.3, 0.0, [1.0, 0.6])
	for i in n:
		var k := float(i) / n
		b[i] *= minf(1.0, k * 5.0) * (1.0 - 0.5 * k)
	bank["start"] = _wav(b)

	# 철문을 두드리는 소리, 두꺼비집: 셈이 무거워 미리 만들어 둔 파일을 쓴다 (art/sound/steel_door.py)
	for f in ["knock2", "knock3", "pound", "press", "lid", "cut"]:
		bank[f] = load("res://assets/snd/%s.wav" % f)

	# 말 없는 전화 (art/sound/voice_call.py)
	for f in ["breath", "iron", "buzz_far", "hangup", "keys", "line_room", "line_wind"]:
		bank[f] = load("res://assets/snd/%s.wav" % f)
	for f in ["line_room", "line_wind"]:
		var w: AudioStreamWAV = bank[f]
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = w.data.size() / 2

	# 초인종: 딩-동
	b = _buf(2.4)
	_tone(b, 0.0, 1.4, 659.0, 0.3, 0.7, [1.0, 0.25, 0.08])
	_tone(b, 0.55, 1.8, 523.0, 0.3, 0.9, [1.0, 0.25, 0.08])
	bank["doorbell"] = _wav(b)

	# 도어락: 번호 여섯, 그리고 오류음
	b = _buf(2.3)
	for i in 6:
		var at := 0.0 + i * 0.19 + (0.05 if i > 2 else 0.0)
		_tone(b, at, 0.07, 1320.0, 0.18, 0.0, [1.0, 0.0, 0.2])
	_tone(b, 1.35, 0.7, 880.0, 0.2, 0.0, [1.0, 0.0, 0.3, 0.0, 0.1])
	bank["keypad"] = _wav(b)
	b = _buf(1.6)
	for i in 4:
		_tone(b, i * 0.16, 0.07, 1320.0, 0.18, 0.0, [1.0, 0.0, 0.2])
	_tone(b, 0.75, 0.7, 880.0, 0.2, 0.0, [1.0, 0.0, 0.3, 0.0, 0.1])
	bank["keypad_short"] = _wav(b)

	# 문고리: 덜컥거림 몇 번
	b = _buf(2.0)
	for at in [0.0, 0.32, 0.41, 0.9, 1.25, 1.33, 1.6]:
		_noise(b, at, 0.05, 0.3, 0.007, 3500.0)
		_tone(b, at, 0.08, 2300.0 + rng.randf_range(-200, 200), 0.06, 0.02)
		_tone(b, at, 0.1, 140.0, 0.22, 0.03)
	bank["rattle"] = _wav(b)

	# 걸쇠: 철컥
	b = _buf(0.5)
	_click(b, 0.0)
	_tone(b, 0.09, 0.3, 1800.0, 0.15, 0.06, [1.0, 0.0, 0.4])
	_tone(b, 0.09, 0.2, 120.0, 0.3, 0.04)
	_noise(b, 0.09, 0.05, 0.3, 0.008, 4000.0)
	bank["latch"] = _wav(b)

	# 스위치: 딸깍
	b = _buf(0.15)
	_click(b, 0.0)
	_click(b, 0.035, 0.5)
	bank["click"] = _wav(b)

	# 문 닫힘
	b = _buf(0.8)
	_tone(b, 0.0, 0.6, 58.0, 0.6, 0.12, [1.0, 0.5])
	_noise(b, 0.0, 0.4, 0.5, 0.07, 400.0)
	_click(b, 0.04, 0.7)
	bank["door"] = _wav(b)

	# 창밖 차 문 (두꺼운 유리 너머)
	b = _buf(0.7)
	_tone(b, 0.0, 0.6, 52.0, 0.6, 0.14)
	_noise(b, 0.0, 0.5, 0.5, 0.09, 260.0)
	bank["cardoor"] = _wav(b)

	# 발소리 셋 (조금씩 다르게)
	for k in 3:
		b = _buf(0.3)
		_tone(b, 0.0, 0.25, 68.0 + k * 9.0, 0.4, 0.035)
		_noise(b, 0.0, 0.2, 0.35, 0.028, 550.0 + k * 120.0)
		_noise(b, 0.015, 0.06, 0.06, 0.01, 3000.0)
		bank["step%d" % k] = _wav(b)

	# 진동: 책상 위에서 드르륵 (짧게 / 두 번 / 전화)
	for spec in [["buzz", [[0.0, 0.32]]], ["buzz2", [[0.0, 0.35], [0.5, 0.35]]], ["ring", [[0.0, 0.8], [1.3, 0.8]]]]:
		var segs: Array = spec[1]
		var last: Array = segs[segs.size() - 1]
		b = _buf(float(last[0]) + float(last[1]) + 0.05)
		for sg in segs:
			_tone(b, sg[0], sg[1], 152.0, 0.22, 0.0, [1.0, 0.7, 0.45, 0.25, 0.15])
			_noise(b, sg[0], sg[1], 0.06, 0.0, 2000.0)
		bank[spec[0]] = _wav(b)

	# ---------- 겁 ----------
	# 낮은 울림: 어긋난 음 둘이 맥놀이를 만든다. 가락은 없다
	b = _buf(9.3)
	n = b.size()
	_tone(b, 0, 9.3, 55.0, 0.17, 0.0, [1.0, 0.35, 0.12])
	_tone(b, 0, 9.3, 58.4, 0.13, 0.0, [1.0, 0.35])
	_tone(b, 0, 9.3, 164.6, 0.025, 0.0)
	_tone(b, 0, 9.3, 174.9, 0.022, 0.0)
	_noise(b, 0, 9.3, 0.2, 0.0, 130.0)
	for i in n:
		b[i] *= 0.7 + 0.3 * sin(TAU * 2.0 * i / n)
	_seam(b)
	bank["pad"] = _wav(b, true)

	# 냉장고가 멎는다: 몸을 떨고, 조용해진다 / 다시 돈다
	b = _buf(1.5)
	n = b.size()
	_tone(b, 0, 1.4, 50.0, 0.4, 0.0, [1.0, 0.9, 0.4, 0.2])
	_noise(b, 0, 1.4, 0.2, 0.0, 260.0)
	for i in n:
		var k := float(i) / n
		b[i] *= (1.0 - k) * (1.0 - k) * (0.6 + 0.4 * sin(TAU * lerpf(13.0, 5.0, k) * i / RATE))
	_click(b, 0.02, 0.5)
	bank["fridge_off"] = _wav(b)
	b = _buf(1.2)
	n = b.size()
	_tone(b, 0.05, 1.1, 50.0, 0.4, 0.0, [1.0, 0.9, 0.4, 0.2])
	_noise(b, 0.05, 1.1, 0.2, 0.0, 260.0)
	for i in n:
		var k := float(i) / n
		b[i] *= sin(PI * minf(1.0, k * 1.6)) * (0.7 + 0.3 * sin(TAU * 11.0 * i / RATE)) if k < 0.62 else 0.0
	_click(b, 0.0, 0.8)
	bank["fridge_on"] = _wav(b)

	# 욕실 수도꼭지: 똑
	b = _buf(0.3)
	_sweep(b, 0.0, 0.035, 900.0, 2100.0, 0.4)
	_sweep(b, 0.05, 0.06, 1300.0, 700.0, 0.12)
	_noise(b, 0.0, 0.02, 0.1, 0.004, 5000.0)
	bank["drip"] = _wav(b)

	# 벽 속의 배관: 텅, 텅
	b = _buf(1.6)
	for q in [[0.0, 1.0], [0.42, 0.6], [0.71, 0.35]]:
		_tone(b, q[0], 0.8, 218.0, 0.22 * q[1], 0.12, [1.0, 0.0, 0.5, 0.3])
		_tone(b, q[0], 0.5, 587.0, 0.07 * q[1], 0.07)
		_noise(b, q[0], 0.05, 0.2 * q[1], 0.008, 1500.0)
	bank["pipe"] = _wav(b)

	# 창을 미는 바람
	b = _buf(5.0)
	n = b.size()
	_noise(b, 0, 5.0, 0.5, 0.0, 420.0)
	_noise(b, 0, 5.0, 0.25, 0.0, 130.0)
	for i in n:
		var k := float(i) / n
		b[i] *= pow(sin(PI * k), 2.0) * (0.75 + 0.25 * sin(TAU * 0.9 * k * 5.0 + 1.0))
	bank["gust"] = _wav(b)

	# 지나가는 차 / 다가와 멈추고 시동이 꺼지는 차
	for spec in [["pass", 6.0], ["carstop", 5.0]]:
		b = _buf(spec[1])
		n = b.size()
		_noise(b, 0, spec[1], 0.5, 0.0, 480.0)
		_noise(b, 0, spec[1], 0.4, 0.0, 120.0)
		_tone(b, 0, spec[1], 44.0, 0.16, 0.0, [1.0, 0.7, 0.4, 0.2])
		for i in n:
			var k := float(i) / n
			b[i] *= pow(sin(PI * k), 2.4) if spec[0] == "pass" else (pow(k / 0.62, 1.8) if k < 0.62 else (0.42 if k < 0.9 else 0.42 * (1.0 - k) / 0.1 * (0.6 + 0.4 * sin(TAU * 9.0 * i / RATE))) if k > 0.7 else lerpf(1.0, 0.42, (k - 0.62) / 0.08))
		bank[spec[0]] = _wav(b)

	# 문고리가 천천히 내려갔다 올라온다: 용수철 눌리는 소리와 작은 딸깍
	b = _buf(1.5)
	_sweep(b, 0.0, 0.55, 520.0, 610.0, 0.05)
	_sweep(b, 0.1, 0.4, 1240.0, 1390.0, 0.02)
	_noise(b, 0.0, 0.5, 0.05, 0.0, 900.0)
	_click(b, 0.55, 0.7)
	_tone(b, 0.55, 0.15, 150.0, 0.2, 0.03)
	_sweep(b, 0.95, 0.4, 600.0, 500.0, 0.04)
	_click(b, 1.33, 0.4)
	bank["lever"] = _wav(b)

	# 센서등 계전기: 틱
	b = _buf(0.08)
	_noise(b, 0.0, 0.02, 0.4, 0.003, 4500.0)
	_tone(b, 0.0, 0.05, 1900.0, 0.12, 0.008)
	bank["relay"] = _wav(b)

	# 문 앞에 선 사람이 발을 옮긴다: 신발 밑창이 끌린다
	b = _buf(0.7)
	n = b.size()
	_noise(b, 0.0, 0.32, 0.4, 0.0, 1500.0)
	_noise(b, 0.4, 0.2, 0.3, 0.0, 1100.0)
	for i in n:
		var tt := float(i) / RATE
		b[i] *= sin(PI * clampf(tt / 0.32, 0.0, 1.0)) if tt < 0.36 else sin(PI * clampf((tt - 0.4) / 0.2, 0.0, 1.0)) * 0.7
	_tone(b, 0.44, 0.15, 74.0, 0.25, 0.03)
	bank["scuff"] = _wav(b)

	# 상자를 내려놓는 소리, 휴대폰 사진 찍는 소리
	b = _buf(0.6)
	_tone(b, 0.0, 0.3, 84.0, 0.5, 0.045)
	_noise(b, 0.0, 0.25, 0.5, 0.03, 700.0)
	_noise(b, 0.09, 0.3, 0.12, 0.08, 2600.0)
	bank["thud"] = _wav(b)
	b = _buf(0.35)
	_click(b, 0.0, 0.9)
	_noise(b, 0.01, 0.07, 0.25, 0.02, 7000.0)
	_click(b, 0.11, 0.8)
	_noise(b, 0.12, 0.09, 0.2, 0.025, 5000.0)
	bank["shutter"] = _wav(b)

	# 새 세 가지
	for k in 3:
		b = _buf(0.7)
		var notes := 2 + k
		for i in notes:
			var f0 := 3600.0 + k * 500.0 - i * 150.0
			_sweep(b, i * (0.12 + k * 0.03), 0.08, f0, f0 - 1100.0, 0.16)
		bank["bird%d" % k] = _wav(b)

# 확인용: 모든 소리를 wav 파일로
func dump(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for k in bank:
		if bank[k] is AudioStreamWAV:
			(bank[k] as AudioStreamWAV).save_to_wav(dir.path_join(k + ".wav"))
