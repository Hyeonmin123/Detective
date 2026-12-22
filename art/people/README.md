# 사람 모델

사용자가 그림을 보고 좋다고 하기 전에는 게임에 넣지 않는다. **윤도겸과 염기준 형사는 확정되어 게임에 들어갔다 [확정].**

- 몸: MakeHuman 기본 몸(자료는 CC0 1.0, 팔아도 된다). `base.obj`, `targets/macrodetails/*.target`, `rigs/default*.mhskel|mhw`를 `MH_DIR`에 받는다.
- 얼굴: MakeHuman 얼굴 자료(`makehuman/data/targets`, CC0)를 섞어 만들고(`fc_base.py`), 피부·눈썹·입술·눈동자는 코드로 직접 그린다(`fc_paint.py`). 실제 사람의 사진은 쓰지 않는다.
- 옷, 머리카락, 안경, 가방, 구두, 자세: 코드로 직접 만든다. 재킷과 바지의 주름은 Blender 천 시뮬레이션.
- 차례: `pip install bpy` → `dg_sim.py`(약 2분) → `dg_detail.py 1536` → `dg_view.py f 이름 24` (f 앞, q 비스듬히, s 옆, b 뒤, h1~h4 얼굴, game 게임 불빛)
- 환경 변수: `MH_DIR`(몸 자료), `MH_TARGETS`(얼굴 자료 `data/targets`), `OUT_DIR`(결과), `BPY_DIR`(bpy 위치).
- 게임용: `dg_export.py` → `dogyeom.glb`(약 7만 삼각형, 3.5MB. 머리 `DG_HEAD`, 몸 `DG_BODY`, 눈 `DG_EYE_L`·`DG_EYE_R`, 구석 그늘은 정점 색) → `godot/assets/`에 넣는다.
- 표정 [확정]: 늘 무표정이다. 웃는 얼굴(`fc2.py`)은 만들어 봤지만 "웃으니까 더 별로"여서 쓰지 않는다.
- 안경 [확정]: 뿌연 유리(`godot/shaders/lens.gdshader`). 하얗게 번쩍이는 안경은 쓰지 않는다. 문이 열릴 때는 맑고, 휴대폰을 달라고 할 때 뿌예진다.

## 염기준 형사 [확정]

- 마흔넷. 카키색 점퍼, 회색 목폴라, 짙은 바지, 낡은 운동화. 피곤하지만 믿음이 가는 얼굴. 옆머리에 흰머리가 섞였다.
- 신분증은 읽을 수 없는 글자뿐이다. 실제 경찰 표식은 쓰지 않는다.
- 자세 둘: 문이 닫혀 있으면 신분증을 든 몸(`YG_BODY`), 문이 열리면 손을 내린 몸(`YG_BODY2`). 머리(`YG_HEAD`)와 눈은 같이 쓴다.
- 몸·얼굴 코드는 도겸과 같이 쓰고 환경 변수 `WHO=yg`로 가른다. `POSE=down`이면 손을 내린다.
- 차례: `WHO=yg python3 fc1.py`(얼굴 그림) → `yg_make.sh`(약 3분) → `yeom.glb`(약 11만 삼각형, 7.3MB) → `godot/assets/`. 그림은 `yg_view.py f 이름 24`.
