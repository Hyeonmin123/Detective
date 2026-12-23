# 사람 모델

사용자가 그림을 보고 좋다고 하기 전에는 게임에 넣지 않는다. **윤도겸, 염기준 형사, 석주원은 확정되어 게임에 들어갔다 [확정].**

## 바탕

- 얼굴과 몸은 마이크로소프트가 공개한 [Rocketbox 아바타](https://github.com/microsoft/Microsoft-Rocketbox)를 바탕으로 한다. **MIT 라이선스**라 고치고 팔아도 된다. 저작권 문구를 게임에 함께 넣어야 한다: `godot/export/Rocketbox_LICENSE.txt` → 실행 파일의 '사용조건' 폴더.
- 직접 빚은 얼굴(0.4.1, 0.4.2)은 부담스러워 보여서 버렸다. 그때 만든 코드는 커밋 `5d4bad2`에 남아 있다.
- 얼굴을 어둠에 숨기는 방법도 생각했지만 쓰지 않기로 했다.

| 사람 | 머리 | 몸 | 바꾼 것 |
|---|---|---|---|
| 윤도겸 (31) | Business_Male_02 | Business_Male_02 | 짙은 정장, 와인색 넥타이. 안경, 가방 끈, 노트북 가방 |
| 염기준 (44) | Male_Adult_09 | Construction_Male_02 | 묶은 머리를 없애고 주름, 수염 자국, 옆머리의 흰머리를 더했다. 카키색 점퍼, 회색 셔츠. 신분증 |
| 석주원 (29) | Male_Adult_10 | Medical_Male_01 | 흰 가운을 짙은 회색 긴 코트로 바꾸고 명찰과 펜을 지웠다. 밤을 새운 눈. 휴대폰 |

## 한초아 (22), 확정 전

'아무도 없네' 장면을 보여 드리려고 만든 시제품이다. **아직 게임에 넣지 않았다.** 파일은 `godot/proto/choa.glb`.

- 바탕: pixiv가 VRoid Studio와 함께 내놓은 공식 견본 **AvatarSample_A**. [이용 조건](https://vroid.pixiv.help/hc/en-us/articles/4402394424089-VRoidPreset-A-Z)이 상업 이용과 고치기를 허락한다(파일 안의 표시도 commercialUssageName: Allow). CC0는 아니므로 견본 파일을 그대로 다시 나눠 주지 않는다.
- 걷기와 서 있기 동작은 Rocketbox(MIT)의 `f_walk_slow_01`, `f_idle_neutral_01`을 옮겨 붙였다.
- 바꾼 것: 짙은 밤색 머리, 고르게 다듬은 살빛, 바랜 우윳빛 카디건(끈과 매듭을 지움), 둥근 목의 짙은 티셔츠, 짙은 스타킹, 갈색 눈. 신발은 벗었다.
- 다시 만들기: `python3 ch_paint.py 견본.vrm 작업폴더` 다음에 `BPY_DIR=… RB_DIR=… python3 ch_make.py 견본.vrm 작업폴더` → `작업폴더/choa.glb`. 그림은 `ch_view.py`, 게임 안의 모습은 `godot --path godot -- --proto=look --cam=0.6,1.42,0 --out=그림.png`.

## 정한 것

- 표정 [확정]: 도겸은 늘 무표정이다. 웃는 얼굴은 "웃으니까 더 별로"여서 쓰지 않는다. 처음부터 범인처럼 보이지 않아야 한다.
- 안경 [확정]: 뿌연 유리(`godot/shaders/lens.gdshader`). 하얗게 번쩍이는 안경은 쓰지 않는다. 문이 열릴 때는 맑고, 휴대폰을 달라고 할 때 뿌예진다.
- 신분증은 읽을 수 없는 글자뿐이다(`yg_id.png`). 실제 경찰 표식은 쓰지 않는다.
- 형사와 주원은 몸이 둘이다: 문이 닫혀 있을 때 물건을 든 몸(`_BODY`), 문이 열렸을 때 손을 내린 몸(`_BODY2`). 머리와 눈은 같이 쓴다.
- 주원의 인터폰 그림은 얼굴이 빛에 번져 보이지 않는다(시나리오 03:05). 문을 열어야 얼굴이 보인다.

## 다시 만들기

```bash
RB_DIR=로켓박스폴더 BPY_DIR=bpy위치 art/people/rb_make.sh 작업폴더
```

- `rb_prep.py`(fbx → blend) → `rb_paint.py`(살빛, 주름, 옷 색) → `rb_build.py`(표정, 자세, 소품, 구석 그늘, glb). 소품은 `rb_props.py`, 그림은 `rb_view.py dg|mj|yg`.
- 결과는 `dogyeom.glb`, `yeom.glb`, `juwon.glb`(하나에 약 3MB) → `godot/assets/`. 이름은 `DG_`·`YG_`·`MJ_` + `HEAD`(눈 감기 모양 `blink`), `BODY`, `BODY2`, `EYE_L`, `EYE_R`.
- 인터폰 그림(`godot/assets/tex/intercom_suit|det|tall|empty|dark.png`, 128×96, 위아래를 뒤집어 저장)은 게임에서 `--ui="talk:dg;dgcam"`(어둠은 `dgcam:dark`, 빈 복도는 `dgcam`만)으로 찍은 화면을 줄인 것이다.
