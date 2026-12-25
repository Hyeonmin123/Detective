# 저장: user://se/auto.dat. 새 파일을 다 쓴 다음에 이름을 바꾸므로, 쓰다가 꺼져도 먼저 저장한 것이 남는다
class_name Keep
extends RefCounted

const VER := 1
static var dir := "user://se"          # ""이면 저장하지 않는다 (자동 놀이)

static func write(slot: String, d: Dictionary) -> bool:
	if dir == "":
		return false
	DirAccess.make_dir_recursive_absolute(dir)
	var o := d.duplicate(true)
	o["v"] = VER
	var b := var_to_bytes(o)
	var p := dir.path_join(slot + ".dat")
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

static func read(slot: String) -> Dictionary:
	if dir == "":
		return {}
	var p := dir.path_join(slot + ".dat")
	for q in [p, p + ".bak"]:
		var b := FileAccess.get_file_as_bytes(q) if FileAccess.file_exists(q) else PackedByteArray()
		if b.size() < 24 or b.slice(0, 16) != _sum(b.slice(16)):
			continue
		var d: Variant = bytes_to_var(b.slice(16))
		if d is Dictionary and int(d.get("v", 0)) == VER:
			return d
	return {}

# 본 결말을 적어 둔다. 새로 시작해도 남는다
static func see_end(k: String) -> void:
	var d := read("seen")
	d[k] = true
	write("seen", d)

static func ends_seen() -> int:
	return read("seen").keys().filter(func(k): return k != "v").size()

static func _sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish()
