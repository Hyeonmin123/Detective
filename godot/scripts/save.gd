# 저장. 자리마다 파일 하나(user://save/*.dat). 무엇을 담는지는 main.gd의 save_now()에 있다.
#   auto        이어 하기. 노는 동안 저절로 덮어쓴다
#   t2 t3 t4    새벽 2시, 3시 40분, 5시 20분을 지날 때 한 번씩 남는다. 다른 결말을 볼 때 여기로 돌아간다
# 새 파일을 다 쓴 다음에 이름을 바꾸므로, 쓰다가 꺼져도 먼저 저장한 것이 남는다. 깨진 파일은 .bak으로 읽는다.
extends RefCounted
class_name Save

const VER := 2              # 0.7.0: 추리와 할 일을 담는 방식이 바뀌어 0.6.0의 저장은 읽지 않는다
const MARKS := {"t2": "02:00", "t3": "03:40", "t4": "05:20"}

static var dir := "user://save"      # ""이면 저장하지 않는다 (화면 찍기, 클릭 점검)
static var page := 0                 # 장면을 새로 연 뒤 시작 화면에서 펼칠 쪽

static func path(slot: String) -> String:
	return dir.path_join(slot + ".dat")

static func write(slot: String, d: Dictionary) -> bool:
	if dir == "":
		return false
	DirAccess.make_dir_recursive_absolute(dir)
	var b := var_to_bytes(d)
	var p := path(slot)
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(_sum(b))
	f.store_buffer(b)
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	if FileAccess.file_exists(p):
		DirAccess.rename_absolute(p, p + ".bak")
	return DirAccess.rename_absolute(p + ".tmp", p) == OK

# 없거나 못 읽으면 빈 사전
static func read(slot: String) -> Dictionary:
	if dir == "":
		return {}
	for p in [path(slot), path(slot) + ".bak"]:
		var b := FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray()
		if b.size() < 24 or b.slice(0, 16) != _sum(b.slice(16)):
			continue
		var d = bytes_to_var(b.slice(16))
		if d is Dictionary and int(d.get("v", 0)) == VER:
			return d
	return {}

static func erase(slot: String) -> void:
	if dir == "":
		return
	for p in [path(slot), path(slot) + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

# 시작 화면에 보일 것: 자리 → {hm, mode, day}
static func list() -> Dictionary:
	var out := {}
	for s in ["auto"] + MARKS.keys():
		var d := read(s)
		if not d.is_empty():
			out[s] = {"hm": d["hm"], "mode": d["mode"], "day": d["day"]}
	return out

static func _sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish()
