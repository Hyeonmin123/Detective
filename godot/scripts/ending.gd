# 결말 화면. 아직 만들지 않은 장에 닿았을 때의 안내도 여기 있다
class_name Ending
extends Chapter

const BED := Vector3(0.52, 0.74, 0.62)

func can(_k: String) -> bool:
	return false

# 만든 데까지 왔다
func soon(n: int) -> void:
	tale.free = false
	ui.black = 1.0
	ui.no_phone = true
	await wait(1.0)
	await card("digit", str(n), 3.4)
	await wait(0.6)
	await card("line", "여기까지 만들었습니다. 다음은 '%s'입니다." % PhoneUI.CH_NAME[n], 5.0)
	Save.erase("auto")
	tale.home()

# 숨은 결말 '먼저 자': 아침이 온다. 새소리가 난다. 언니는 없다. '1'이 그대로 있다
func sleep() -> void:
	tale.free = false
	ui.no_phone = true
	ui.up = ""
	ui.black = 1.0
	ui.say_c = {}
	S.call.clear()
	sfx.fridge = true
	dread.calm()
	m.man.stand(false)
	S.set_time("07:12", "07:20")
	await wait(3.0)
	sfx.muffle = 0.0
	m.state["light"] = "off"
	m.sky_force = 3.0
	m.apply_state()
	m.pp = BED
	m.yaw = -2.5
	m.pitch = 0.10
	m.tilt = 1.05
	m.frozen = true
	m._jump("W")
	ui.lids = 1.0
	ui.black = 0.0
	await wait(2.0)
	await lids(0.55, 1.8)
	await lids(0.8, 0.9)
	await lids(0.0, 2.2)
	await wait(4.0)
	say("언니 아직 안 왔네.")
	await wait(5.0)
	ui.nav["choa"] = {"view": "lock", "id": "", "scroll": 0.0, "max": 0.0}
	ui.lock_card = {"who": "언니", "t": "새 문자 1통"}
	ui.no_phone = false
	ui.open("choa")
	ui.held = true
	await wait(4.6)
	say("이따 볼래.")
	await wait(2.6)
	ui.held = false
	ui.down()
	ui.no_phone = true
	sfx.play("scuff", -24.0, 1.4)
	await wait(3.4)
	await fade(1.0, 3.0)
	await wait(1.0)
	await card("line", "먼저 자", 5.0)
	await wait(0.8)
	tale.home()
