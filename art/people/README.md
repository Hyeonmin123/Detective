# 사람 모델

사용자가 그림을 보고 좋다고 하기 전에는 게임에 넣지 않는다. **윤도겸, 염기준 형사, 석주원, 한초아를 모두 확정했다 [확정].** 도겸은 옛 이야기 6장의 문 카메라에 나온다. 「세」에 나오는 여덟 사람도 확정했다 [확정].

## 바탕

- 얼굴과 몸은 마이크로소프트가 공개한 [Rocketbox 아바타](https://github.com/microsoft/Microsoft-Rocketbox)를 바탕으로 한다. **MIT 라이선스**라 고치고 팔아도 된다. 저작권 문구를 게임에 함께 넣어야 한다: `godot/export/Rocketbox_LICENSE.txt` → 실행 파일의 '사용조건' 폴더.
- 직접 빚은 얼굴(0.4.1, 0.4.2)은 부담스러워 보여서 버렸다. 그때 만든 코드는 커밋 `5d4bad2`에 남아 있다.
- 얼굴을 어둠에 숨기는 방법도 생각했지만 쓰지 않기로 했다.

| 사람 | 머리 | 몸 | 바꾼 것 |
|---|---|---|---|
| 윤도겸 (31) | Business_Male_02 | Business_Male_02 | 짙은 정장, 와인색 넥타이. 안경, 가방 끈, 노트북 가방 |
| 염기준 (44) | Male_Adult_09 | Construction_Male_02 | 묶은 머리를 없애고 주름, 수염 자국, 옆머리의 흰머리를 더했다. 카키색 점퍼, 회색 셔츠. 신분증 |
| 석주원 (29) | Male_Adult_10 | Medical_Male_01 | 흰 가운을 짙은 회색 긴 코트로 바꾸고 명찰과 펜을 지웠다. 밤을 새운 눈. 휴대폰 |

## 한초아 (22) [확정]

'아무도 없네' 장면의 영상으로 보고 확정했다. 파일은 `godot/proto/choa.glb`이고 4장을 만들 때 `godot/assets/`로 옮긴다. 6장 끝에서 자판을 치는 엄지(`godot/assets/ui/thumb.png`)는 이 모델의 왼손을 `thumb.py`로 찍은 것이다.

- 바탕: pixiv가 VRoid Studio와 함께 내놓은 공식 견본 **AvatarSample_A**. [이용 조건](https://vroid.pixiv.help/hc/en-us/articles/4402394424089-VRoidPreset-A-Z)이 상업 이용과 고치기를 허락한다(파일 안의 표시도 commercialUssageName: Allow). CC0는 아니므로 견본 파일을 그대로 다시 나눠 주지 않는다.
- 걷기와 서 있기 동작은 Rocketbox(MIT)의 `f_walk_slow_01`, `f_idle_neutral_01`을 옮겨 붙였다.
- 바꾼 것: 짙은 밤색 머리, 고르게 다듬은 살빛, 바랜 우윳빛 카디건(끈과 매듭을 지움), 둥근 목의 짙은 티셔츠, 짙은 스타킹, 갈색 눈. 신발은 벗었다.
- 다시 만들기: `python3 ch_paint.py 견본.vrm 작업폴더` 다음에 `BPY_DIR=… RB_DIR=… python3 ch_make.py 견본.vrm 작업폴더` → `작업폴더/choa.glb`. 그림은 `ch_view.py`, 게임 안의 모습은 `godot --path godot -- --proto=look --cam=0.6,1.42,0 --out=그림.png`.

## 「세」에 나오는 사람 [확정]

초아와 같은 그림체로 만들었고 게임에 넣기로 했다. 파일은 `godot/se/people/`에 있다. 게임이 켜진 뒤 `game/person.gd`가 직접 읽으므로 옆에 있는 `.glb.import`는 `keep`으로 둔다. 첫 장면에는 이설, 태오, 배상호, 점원이 나온다.

| 사람 | 파일 | 바탕으로 쓴 견본 |
|---|---|---|
| 이설 | `isul` | 확정한 초아 모델(AvatarSample_A). 슬리퍼와 앉는 동작을 더했다 |
| 강태오 | `taeo` | HairSample_Male |
| 문 씨 (문정훈) | `moon` | Sakurada_Fumiriya, 머리는 직접 심었다 |
| 배상호 | `bae` | HairSample_Male, Sakurada_Fumiriya, 머리는 직접 심었다 |
| 엄마 | `mom` | HairSample_Female |
| 편의점 점원 | `clerk` | Sendagaya_Shibu, 머리는 Sendagaya_Shino |
| 이한 | `han` | Sakurada_Fumiriya |
| 집주인 | `lord` | 위 사람들의 옷과 사진 |

다음 사람들은 게임에 넣었지만 아직 [초안]이다.

| 사람 | 파일 | 나오는 곳 |
|---|---|---|
| 새 세입자 | `new` | 결말 '관리인' |
| 전등을 든 사람 | `seek` | 결말 '빈방' |
| 문 씨의 아내, 딸 | `wife`, `girl` | 네 번째 결말 |
| 할머니, 아저씨, 청년 | `halme`, `ajeo`, `chung` | 밤에 아래층 문 앞, 네 번째 결말 |
| 할아버지, 아주머니, 택배 기사, 아이 둘 | `harab`, `ajum`, `worker`, `boy`, `girl2` | '그리고, 오후'의 창밖 골목 |
| 내 손 | `me` | 1인칭 두 팔. 자세는 `godot/game/hands.gd`, 펜을 쥔 손은 `penhand.gd` |

- 초아를 뺀 견본은 pixiv가 VRoid Studio와 함께 내놓은 것이고 모두 **CC0**다. 밝힐 의무는 없지만 만든이 이름은 게임의 '도움 준 것들'에 적는다.
- 동작(걷기, 서 있기, 앉기)은 Rocketbox(MIT)에서 옮겼다.
- 아빠와 어린 나는 사진에만 나온다. 사진은 `se_photo.py`와 `se_album.py`로 만든다.
- 만드는 차례: `se_paint.py`(무늬) → `se_make.py`(조립) → `se_photo.py`, `se_album.py`(사진) → `se_lord.py`(집주인), `se_isul.py`(이설) → `se_soft.py`(얼굴 음영). 모자, 목도리, 가방 같은 소품은 `se_more.py`, 내 손은 `se_hand.py`가 만든다. 생김새와 옷은 모두 `se_cast.py`에 적는다. 쓰는 법은 파일마다 첫 줄에 있다.
- 문 씨와 배상호의 머리는 견본을 쓰지 않는다. 견본을 자르고 눌러 썼더니 이마가 비고 옆이 부풀었다. `se_hair.py`가 머리통 모양을 재고 가마와 가르마에서 한 가닥씩 심는다. 다른 짧은 남자 머리도 여기에 모양을 더하면 된다.
- `se_soft.py`를 빠뜨리면 천장 불빛 아래에서 코 밑에 검은 줄이 생긴다.

## 정한 것

- 표정 [확정]: 도겸은 늘 무표정이다. 웃는 얼굴은 "웃으니까 더 별로"여서 쓰지 않는다. 처음부터 범인처럼 보이지 않아야 한다.
- 안경 [확정]: 뿌연 유리(`godot/shaders/lens.gdshader`). 하얗게 번쩍이는 안경은 쓰지 않는다. 문이 열릴 때는 맑고, 휴대폰을 달라고 할 때 뿌예진다.
- 신분증은 읽을 수 없는 글자뿐이다(`yg_id.png`). 실제 경찰 표식은 쓰지 않는다.
- 형사와 주원은 몸이 둘이다: 문이 닫혀 있을 때 물건을 든 몸(`_BODY`), 문이 열렸을 때 손을 내린 몸(`_BODY2`). 머리와 눈은 같이 쓴다.
- 인터폰은 이제 그림이 아니라 복도를 실제로 찍는 카메라다(`godot/scripts/doorman.gd`).

## 다시 만들기

```bash
RB_DIR=로켓박스폴더 BPY_DIR=bpy위치 art/people/rb_make.sh 작업폴더
```

- `rb_prep.py`(fbx → blend) → `rb_paint.py`(살빛, 주름, 옷 색) → `rb_build.py`(표정, 자세, 소품, 구석 그늘, glb). 소품은 `rb_props.py`, 그림은 `rb_view.py dg|mj|yg`.
- 결과는 `dogyeom.glb`, `yeom.glb`, `juwon.glb`(하나에 약 3MB) → `godot/assets/`. 이름은 `DG_`·`YG_`·`MJ_` + `HEAD`(눈 감기 모양 `blink`), `BODY`, `BODY2`, `EYE_L`, `EYE_R`.
