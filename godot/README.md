# 「세」 Godot 프로젝트

Godot 4.3 이상, Compatibility 렌더러. 켜면 `game/game.tscn`이 뜬다. 장소 모델은 커밋하지 않으므로 처음 받으면 먼저 뽑는다.

```
cd art && npm install && node export_se.mjs
```

## 「세」 게임

| 파일 | 하는 일 |
|---|---|
| `game/game.gd` | 장소 불러오기, 걷기, 둘러보기, 가까이 간 것 누르기 |
| `game/act.gd` | 장면의 바탕. 기다리기, 대사(자막과 짧은 소리)와 혼잣말(자막), 소리 자막, 할 일 |
| `game/day0.gd` | 이사 오는 날. 차례는 `STEPS`에 있고, 차례가 바뀔 때마다 저장한다 |
| `game/home.gd` | 빌라에서 벌어지는 장면이 함께 쓰는 것. 402호 문, 방 불, 센서등, 이삿짐 자리 |
| `game/night1.gd` | 첫째 밤. `--at=hour.3`처럼 점을 찍으면 복도의 한 시간을 셋째 토막부터 시작한다 |
| `game/night.gd` | 둘째 날부터 함께 쓰는 바탕. 앞의 밤들에 낸 것(`paid`), 방 안의 물건, 장부, 문이 벽이 되는 것, 흑백 |
| `game/day2.gd` … `day7.gd`, `night2.gd` … `night7.gd` | 둘째 날부터 일곱째 밤까지 [초안] |
| `game/deep.gd` | 다섯째 날의 지하 보관실 [초안] |
| `game/ending.gd` | 결말 1~3(`end1`, `end2`, `end3`)과 '그리고, 오후'(`pm`) [초안]. 네 번째 결말은 `night7.gd`의 `e4`부터다 |
| `game/mirror.gd` | 철문과 유리에 비치는 모습 |
| `game/lord.gd` | 집주인. 걸음마다 신발이 바뀌고, 몸은 까맣게 보인다. `Lord.black(사람)`은 다른 모델도 같은 까만 덩어리로 만들고, `rim`과 `tint`는 테두리의 밝기와 빛깔이다 |
| `game/bus.gd` | 막차. 흐르는 길, 흔들리는 손잡이, 벨, 뒷문 |
| `game/place.gd`, `lamps.gd` | 장소 모델, 빛, 걸을 수 있는 바닥, 길 찾기 |
| `game/door.gd` | 여닫는 문 |
| `game/person.gd` | 사람의 걸음(평지, 계단), 고개, 입, 앉기, 손에 든 것 |
| `game/hands.gd`, `penhand.gd` | 내 손. `g.arms.do("palm", 자리)`처럼 부르면 그 자리로 뻗는다. 장부에 적을 때는 펜을 쥔 손이 글자를 따라간다 |
| `game/hud.gd` | 자막, 할 일, 처음 화면, 멈춤, 설정, 계약서 |
| `game/air.gd` | 장소 소리. 장소마다 텔레비전과 바람을 놓고 문이 닫히면 멀어지게 한다. 형광등, 냉장고, 보일러처럼 웅웅거리는 소리는 넣지 않는다 [확정 2026-12-25]. `sfx.cut_air(true)`로 한꺼번에 끊는다 |
| `game/sfx.gd` | 소리. `game/snd/`의 파일은 `art/sound_se/cut.py`가, `game/voice/`의 목소리는 `art/voice/`가 만든다 |
| `game/keep.gd` | 저장 (`user://se/auto.dat`) |

- 대사는 `art/voice/lines.json`에 적고 `say("bus_me1")`, `line("office_b1", bae)`처럼 이름으로 부른다. 말로 읽는 것은 라디오와 안내 방송뿐이고, 다른 사람은 `lines.json`의 `s`에 적은 짧은 소리(`art/voice/short.py`)만 낸다. 글을 고친 뒤에는 `make.py`를 돌린다. 내 말(`me`)은 목소리 없이 자막만 나온다.
- 밤에 집주인이 등 뒤에 있는 동안은 `at_back = true`로 둔다. 그때 고개를 끝까지 밀면 `turned()`가 불려 뒤를 보게 되고, 같은 밤에 두 번이면 `g.again("n2.1")`처럼 그 밤의 앞 토막(`back_to`)으로 되돌아간다. 붙잡힐 수 있는 자리마다 `back_to`를 바꿔서 되풀이하는 시간이 1분을 넘지 않게 한다. 다음 일로 넘어가기 전에는 `await settled()`로 돌아보기가 끝나기를 기다린다. 붙잡는 모습은 모두 `loom()` 하나로 만든다.
- 화면을 이끄는 것(`g.lead`)은 몇 초짜리 중요한 순간에만 쓴다(냉장고 앞, 뛰쳐나온 태오, 붙잡힐 때, 지하 문 앞). 나머지는 늘 `g.free = true`로 두고, 할 일과 혼잣말로 이끈다.
- 장소 모델을 고치면 바닥도 다시 뽑는다: `godot --headless --path godot -s game/dev/walk.gd -- villa`
- 「세」의 글꼴: 제목과 계약서는 Nanum Myeongjo, 손으로 쓴 이름은 Nanum Pen Script. 둘 다 SIL OFL 1.1이고 조건은 `game/fonts/`에 있다.

점검하는 도구는 `game/dev/`에 있다. 실행 파일에는 들어가지 않는다. 앞에 `GODOT=고도`를 붙인다.

| 명령 | 하는 일 |
|---|---|
| `game/dev/play.sh 기록파일` | 화면 없이 처음부터 끝까지 논다. 막히면 어디서 막혔는지 적는다 |
| `game/dev/look.sh 폴더 이름 초` | 놀면서 몇 초마다 사진을 남긴다 |
| `game/dev/film.sh 폴더 이름` | 놀면서 영상으로 뽑는다 (소리 포함) |
| `game/dev/see.sh 일감.json` | 정한 자리에서 한 장 찍는다 |
| `godot --headless --fixed-fps 30 res://game/game.tscn -- --keys --savedir=빈폴더` | 진짜 키와 마우스 신호로 처음 화면, 멈춤, 걷기를 확인한다 |
| 위 명령에서 `--keys=ledger` | 저장한 것을 이어 해서 장부 단추를 진짜 마우스로 눌러 본다 |
| 위 명령에서 `--keys=own` | 마지막 밤의 장부에 '세 시'를 진짜 글자로 쳐 본다 |
| `game/dev/resume.sh 빈폴더 --at=bus "--own=세 시"` 다음에 `game/dev/resume.sh --each 그폴더` | 저장되는 자리마다 '이어 하기'로 켜서 다음 저장까지 가 본다 |

앞의 셋은 뒤에 `--at=office --to=stairs`처럼 차례를 적으면 그만큼만 한다. `--pick=color,noname,seven`처럼 장부에 낼 것을, `--none=3`처럼 아무것도 안 적을 밤을, `"--own=세 시"`처럼 마지막 밤에 직접 쓸 글을 정할 수 있다. `--put=color,isul`은 앞의 밤에 낸 것을 정해 두고 시작한다. 물건은 `--spots=clock:bath1,photo:closet2`로 자리를, `--lost=clock`으로 잃은 것을 정하고, `--hide`는 이삿짐을 옷장과 욕실에 놓고, `--move=clock`은 저녁에 하나를 옮겨 본다. `--back=2`는 등 뒤에 집주인이 있을 때 일부러 돌아보고, `--face`는 턱이 들리는 대로 두고, `--ear`는 205호 벽에 귀를 대고, `--caught`와 `--caught=lock`은 지하에서 일부러 잡힌다. `--at=n3.3`처럼 점 뒤에 숫자를 붙이면 그 밤의 중간 토막부터 한다.

목소리와 효과음을 한꺼번에 들어 보려면 `python art/sound_se/bundle.py 폴더`로 묶는다. `들어보기.html` 하나로 모두 들을 수 있다.

아래는 모델을 뽑는 법과 옛 이야기(`main.tscn`)의 설명이다.

## 방 다시 내보내기

방은 `art/scene/`의 three.js 코드가 원본이다. 방을 고친 뒤:

```
cd art && node export.mjs
```

`godot/assets/`에 `room.glb`, `hall.glb`, `bus.glb`, `street_{night,blue,dawn,morning}.glb`, `drawer.glb`, `lights.json`, `tex/*.png`가 새로 생긴다. 다시 내보낼 때마다 파일이 조금씩 달라지므로 고치지 않은 것은 `git checkout`으로 되돌린다. Godot 편집기를 열면 다시 불러온다.

## 「세」의 장소와 사람 보기

```
cd art && npm install && node export_se.mjs
```

`art/scene/se/`의 코드가 `godot/se/place/`에 `장소.glb`와 `장소.json`(빛)으로 나온다. 1분이 안 걸리므로 커밋하지 않는다. 장소 이름을 주면 그것만 내보낸다. 사람은 `godot/se/people/`에 있다.

모델만 찍어 보려면 `godot --path godot res://main.tscn -- --proto=se_look --jobs=일감.json`을 쓴다. 일감을 적는 법은 `proto/se_look.gd` 첫머리에 있다.

골목과 옥상의 물건은 `yard.js`, 실내의 물건은 `indoor.js`에 모여 있다. `yardsheet`와 `indoorsheet`를 뽑으면 한 판에 늘어놓은 것을 볼 수 있다. 게임에는 쓰지 않으니 이름을 주고 `OUT=다른폴더`로 뽑는다. 장소에 물건을 더하면 걷는 바닥도 다시 굽는다.

### 분위기

「세」의 장소는 `data/mood.json`에 적은 값으로 어둡고 낡게 보인다. `scripts/mood.gd`가 이 값을 읽는다. 처음 만든 화면이 어린이 만화 같다는 말을 듣고 넣었다.

| 값 | 하는 일 |
|---|---|
| `wash` | 물건과 옷의 색을 뺀다 |
| `grime` | 벽과 바닥에 얼룩, 물때, 긁힌 자국을 낸다. 무늬는 `art/grime.py`로 만든다 |
| `hemi`, `sky`, `ground` | 사방에서 고르게 들어오는 빛의 세기와 색. 낮출수록 구석이 어둡다 |
| `lights` | 등마다 세기와 색을 바꾼다 |
| `fog` | 먼 곳을 묻는 색(앞의 셋), 진하기, 시작하는 거리 |
| `face`, `eye` | 사람이 받는 빛, 눈이 어둠에 익은 만큼 보이는 둘레 |
| `lo`, `hi`, `sat`, `toe`, `gain`, `grain`, `vign` | 필름 느낌: 어두운 곳과 밝은 곳의 빛깔, 채도, 검은색의 깊이, 밝기, 입자, 가장자리 어둠 |

값을 넣지 않으면 모두 0이라 옛 이야기의 화면은 달라지지 않는다. 일감에 `"raw": true`를 적으면 분위기를 끄고 찍는다.

간판과 쪽지의 글씨는 Nanum Pen Script, Gaegu, Do Hyeon, Black Han Sans로 그린 그림이다. 모두 SIL OFL 1.1이고 조건은 `art/scene/se/fonts/`에 있다.

## 실행 파일 만들기

```
cd art && npm install && cd ..
GODOT=godot TPL=받은곳/templates godot/export/export.sh
```

`TPL`은 Godot 4.3-stable의 export templates(.tpz)를 푼 폴더다. 저장소 맨 위 `build/`(커밋하지 않는다)에 `se_windows.zip`, `se_macos.zip`, `se_linux.zip`이 생긴다. 안내문(`export/읽어보세요.txt`)과 Godot, 글꼴의 사용 조건이 함께 들어간다. 윈도우판의 아이콘은 `art/exe_icon.mjs`가 틀에 미리 넣는다. 서명은 하지 않아서 윈도우와 맥에서 처음 켤 때 경고가 뜬다.

- 켜면 창을 화면에 들어가는 가장 큰 정수 배(320×240의 몇 배)로 맞춘다.

## 어떻게 이어지나

| 파일 | 하는 일 |
|---|---|
| `scripts/main.gd` | 방, 걷기, 바라보기, 빛, 카메라, 장소 바꾸기(방, 복도, 버스) |
| `scripts/tale.gd` | 이야기의 차례. 장은 7에서 1로 내려가고, 장면이 바뀔 때마다 저장한다. 움직임 적기를 켜고 끈다 |
| `scripts/chapter.gd` | 장의 바탕. 기다리기, 생각, 할 일, 휴대폰, 통화, 장면이 초아를 움직이는 도구 |
| `scripts/ch7.gd`, `ch6.gd` | 장. 장면 하나가 함수 하나다 |
| `scripts/ending.gd` | 결말, 아직 만들지 않은 장의 안내 |
| `scripts/story.gd` | 두 휴대폰에 든 것. 메시지, 통화, 고를 말, 시각 |
| `scripts/ink.gd`, `phone_ui.gd` | 글씨와 휴대폰 그림, 자막, 할 일, 멈춤 화면 |
| `scripts/closet.gd` | 옷장과 옷 열 벌 |
| `scripts/dread.gd` | 문밖의 기척: 발 그림자, 센서등, 문고리, 두드리는 문 |
| `scripts/doorman.gd` | 문 카메라에 보이는 도겸 |
| `scripts/sound.gd` | 소리 |
| `scripts/trace.gd` | 플레이어의 움직임 기록 (4장에서 되살린다) |
| `scripts/save.gd` | 저장 파일 |
| `scripts/playtest.gd` | 자동 놀이 (개발용) |
| `data/phones.json` | 두 휴대폰에 처음부터 들어 있는 것 |
| `proto/` | 4장 끝에 넣을 '아무도 없네'와 초아 모델. 실행 파일에는 아직 들어가지 않는다 |

추리 게임이던 때의 코드는 커밋 `28a7c36`에 있다.

## 장면 쓰기

장면은 위에서 아래로 읽히는 함수 하나다. 기다리는 곳마다 `await`를 쓴다. 멈춤 화면에서는 저절로 멈춘다.

```gdscript
func door() -> void:
	await cut("02:15", "02:28")               # 까만 화면에 시각을 띄우고 건너뛴다
	say("경찰인가?")                           # 초아의 생각
	hear("계단을 올라오는 발소리")               # 소리 자막 (괄호는 저절로 붙는다)
	task("인터폰 보기", ["C3"])                 # 할 일과 그 일을 하는 자리
	await until(func(): return m.cam_feed, 45.0)   # 될 때까지, 길어도 45초
	done()
```

| 도구 | 하는 일 |
|---|---|
| `wait(초)`, `until(조건, 초)` | 기다리기 |
| `say`, `said`, `line(누구, 말)`, `hear` | 생각, 생각을 다 읽을 때까지, 들리는 말, 소리 자막 |
| `task(말, [자리], 앱, 방)`, `done()` | 할 일. 자리가 `unni`나 `choa`면 그 휴대폰을 들라는 뜻이고 앱과 방을 주면 바로 열린다 |
| `to_room`, `choose`, `them`, `gone` | 대화방을 열 때까지, 보낼 말 고르기, 언니의 답, 읽음 |
| `speak`, `hang_up` | 통화 중에 할 말 고르기, 끊기 |
| `card`, `cut`, `fade`, `lids` | 까만 화면의 글, 시간 건너뛰기, 어둠, 눈꺼풀 |
| `m.lead(true)`, `walk`, `look` | 장면이 초아를 걷게 하고 보게 한다 |

- 장마다 `beats()`에 장면의 차례를, `opens()`에 까만 화면에서 스스로 시작하는 장면을 적는다. `pretend(장면)`에는 그 장면을 건너뛰었을 때 남아 있어야 할 것을 적는다(확인용 `--at`이 쓴다).
- 이어 하면 그 장면의 처음부터 다시 한다. 장면을 넘어 기억할 것은 `S.flags`, 고른 말은 `S.picks`에 둔다.
- 물건을 누르면 `act(이름)`, 가까이 보면 `saw(이름, 처음인지)`, 대화방을 열면 `entered(폰, 앱, 방)`이 불린다.
- 볼 수 있는 자리는 `main.gd`의 `HOTSPOTS`, 부딪히는 가구는 `SOLID`에 있다. `art/scene/room.js`에서 가구를 옮기면 둘 다 고친다.

## 방의 상태

`main.gd`의 `set_state({...})`.

| 키 | 값 |
|---|---|
| light | dim, on, off |
| latch | on, off |
| phone | desk, hand (언니 폰이 책상 위에 있는지) |
| drawer_side | front, back (서랍 속 사진) |
| car, police | 창밖의 차. 지금은 쓰지 않는다 |

## 저장

- `scripts/save.gd`가 `user://save/`에 쓴다. `auto`(이어 하기)와 장마다 하나씩 `ch7`…`ch1`(장 고르기). 새 파일을 다 쓴 다음 이름을 바꾸고 바로 앞의 것은 `.bak`으로 남긴다.
- 담는 것은 `tale.gd`의 `_save()`에 있다. 담는 것을 바꾸면 `save.gd`의 `VER`를 올린다.
- 화면 찍기와 자동 놀이는 저장하지 않는다. `--savedir=폴더`를 주면 그 폴더에 저장한다.

## 자동 놀이 (점검)

`scripts/playtest.gd`가 사람처럼 마우스와 키보드만으로 논다. 화면에 보이는 할 일과 고를 말만 따라간다. 안 눌리는 버튼, 막힌 길, 겹치거나 잘린 글을 찾고, 들은 말을 시각과 함께 적는다.

```
GODOT=godot play/run.sh                      # 네 가지를 동시에
GODOT=godot play/run.sh 끝까지                # 하나만
GODOT=godot AT=ch6.door LIMIT=60 play/run.sh 끝까지      # 그 장면부터 1분만
GODOT=godot AT=ch6.pound RES=1280x960 RL=480 SNAP=1 FAST=3 play/run.sh 끝까지   # 말이 바뀔 때마다 찍기
```

| 이름 | 하는 일 |
|---|---|
| 끝까지 | 할 일만 따라 만든 데까지 간다 |
| 딴짓 | 다른 물건을 누르고 폰을 뒤지면서 간다 |
| 이어하기 | 장면이 바뀔 때마다 처음 화면으로 나갔다가 이어 한다 |
| 누움 | 침대에 누워 숨은 결말까지 간다 |

- 코어가 넷이면 두셋씩 나눠 돌린다.
- **영상으로 뽑기:** `GODOT=godot play/film.sh 이름 시작장면 끝장면 폴더`. 자동 놀이가 천천히 둘러보고 읽으면서 놀고, 소리까지 `폴더/이름.avi`에 담는다. 예: `play/film.sh a ch7.hall empty /tmp/film`

## 확인용 스크린샷

```
GODOT=/path/to/godot ./shot.sh out "V2 light=off" "W pose=2.2,6.4,5,-7" "W place=hall pose=1.4,8.0,-60,-8"
```

- `V1`~`V7`은 방을 보는 고정 자리다. 걷는 화면은 `W`에 자리(x, z)와 방향(좌우, 위아래 도)을 준다. `place=hall|bus`로 장소를 바꾼다.
- `--at=ch6.door --wait=9 --shot=그림.png`는 그 장면을 시작하고 9초 뒤에 찍는다.
- `--title=1` 처음 화면, `--sens=012` 센서등 켜 두기, `--dooropen=1.45` 문 열기, `--rl=120` 방을 거칠게 그려 빨리 돌리기.

## 빛과 소리

**빛** (`scripts/main.gd`의 `sky_at`, `_apply_sky`)

- 방의 불은 `light=dim|on|off`다. 밤에는 `dim`(스탠드와 싱크대 등, `_dim_lights`)을 쓴다. 하늘은 0(밤), 1(푸른빛), 2(새벽), 3(아침) 사이의 값이고 시각을 따라 매 프레임 조금씩 오른다. `sky_force`로 고정할 수 있다.
- `assets/lights.json`의 단계별 빛 목록(`states.off|blue|dawn|morning`, `street.night|blue|dawn|morning`)에서 같은 자리의 빛끼리 짝지어 세기와 색을 섞는다. 어느 단계에 없는 빛은 그 단계에서 세기 0(가로등은 새벽에 꺼지고, 해는 푸른빛부터 켜진다). 반구광도 섞는다.
- **그림자 있는 `OmniLight3D`는 쓰지 않는다.** 호환 렌더러(4.3)가 spot 그림자와 저장 칸을 뒤섞어, 불을 켜고 끈 차례에 따라 천장 등이 엉뚱한 그림자를 쓴다. 욕실 등, 복도 센서등, 버스 가로등은 `_wide_spot`(아래로 80도)으로 대신한다.
- 복도는 센서등으로 밝힌다(`_build_places`). 움직임이 없으면 7초 뒤에 꺼지고 창에서 드는 밤빛만 남는다(`_apply_sky`의 `place == "hall"`).
- 불을 켜면 'on' 목록의 천장 · 스탠드 빛과 반구광 차이를 더한다. 창밖 가로등 빛은 불 켠 방에서는 뺀다.
- 창밖 거리 모형(`street_*.glb`)은 가까운 단계의 것을 보인다.
- 확인용 `--light=blue|dawn|morning`은 불을 끄고 하늘을 그 단계에 고정한다.

**소리** (`scripts/sound.gd`)

- 거의 모든 소리는 게임을 켤 때 코드로 한 번 합성한다(22050Hz 모노). 셈이 무거운 것은 미리 만든 파일을 쓴다: `assets/snd/*.wav`. 만드는 법은 `art/sound/steel_door.py`(철문), `art/sound/voice_call.py`(전화), `art/proto/sounds.py`(이름이 `n_`으로 시작하는 옷장, 양말 신은 발, 숨).
- 외부 음원은 하나뿐이다. 노크와 쾅쾅의 바탕: "door metal knock heavy bang from other side.flac", kyles, https://freesound.org/s/637480/ , CC0 1.0(출처를 적지 않아도 자유롭게 쓸 수 있다). 원본은 `art/sound/src/`.
- 소리의 자리: `play(이름, dB, 빠르기, 자리, 길)`의 자리는 `POS`의 이름이나 좌표다. 거리로는 줄이지 않고 방향만 준다(크기는 부르는 쪽이 정한다). 듣는 자리는 `main.gd`의 `_ear()`가 매 프레임 옮긴다.
- 소리의 길: `Room` ← `Out`(문밖: 먹먹하게, 빈 복도의 울림. 문이 열리면 또렷해진다), `Win`(창밖: 먹먹하게). 졸거나 누워 잠들 때는 `muffle`이 `Room` 전체를 먹먹하게 한다.
- 늘 깔리는 소리: 방은 냉장고와 방의 공기, 버스는 엔진과 바퀴, 복도는 형광등과 바람. 아침이 되면 새가 운다.
- 확인용 `--sfxdump=폴더`: 합성한 소리를 모두 wav로 저장한다.

**문밖의 기척** (`scripts/dread.gd`, `shaders/gap.gdshader`)

- [확정] 모든 기척에는 주인이 있다. 언제 무엇이 일어나는지는 장의 코드가 정하고 `dread.gd`는 보여 주기만 한다.
- `out`은 문밖에 선 발(방에서 본다), `ins`는 문 안쪽에 선 발(복도에서 본다). `come(빨리)` 올라와 선다, `leave()` 사라진다, `stir(초)` 센서등이 켜진다, `lever(빠르기, dB)` 문고리, `pound(dB)` 두드리기, `hold_lamp` 센서등을 켜 둔다.
- 겁(`fear_to` 0~1): 아주 작은 낮은 울림, 어두워지는 가장자리(`post.gdshader`의 `dread`), 조금 좁아지는 시야.
- 인터폰(`C3`)에 다가가면 화면이 문 카메라로 바뀐다(`cam_feed`). 카메라는 실제 복도를 찍는다. 도겸은 `doorman.gd`가 세우고 `at_lens`로 카메라를 보게 한다.

## 글꼴

`fonts/`의 **IBM Plex Sans KR** (IBM, SIL Open Font License 1.1, 전문은 `fonts/OFL_IBMPlex.txt`). 게임에 넣어 팔아도 되며, 글꼴 파일만 따로 팔 수는 없다.

| 굵기 | 쓰는 곳 | `tx()`의 k |
|---|---|---|
| Regular | 본문, 말풍선 | 9 (11px), 24 (26px 시계) |
| Medium | 이름, 시각, 표시 | 7 (8px), 11 (12px) |
| SemiBold | 큰 제목 | 12 (13px) |

- 크기는 320×240 기준이지만 `tx()`가 **창 픽셀에 맞는 크기로 떠서 1:1로** 얹는다(`use_oversampling`은 끈다). 창은 640×480 아래로 줄지 않는다.
- 그리기는 `ink.gd`의 층(`layer`)과 자리(`at(위치, 배율)`)로 한다. 층은 밖으로 넘치는 그림을 자른다.
- UI는 후처리(`post`) 다음에 그린다. 방만 15비트 색과 디더링을 거치고 글씨에는 잡음이 없다. 장면 전환의 어둠은 `_set_fade()`가 둘에 함께 건다.
- 한 글자처럼 좁은 말은 `draw_lines()`가 밑줄과 누르는 자리를 7px까지 넓힌다.
- 대본의 🤍은 ♡로 적는다(그림 문자가 없다).
