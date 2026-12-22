# 사람 모델 (도겸 1차안)

사용자가 그림을 보고 좋다고 하기 전에는 게임에 넣지 않는다.

- 몸: MakeHuman 기본 몸(자료는 CC0 1.0, 팔아도 된다). `base.obj`, `targets/macrodetails/*.target`, `rigs/default*.mhskel|mhw`를 `MH_DIR`에 받는다.
- 옷, 머리카락, 안경, 가방, 구두, 자세: 코드로 직접 만든다. 재킷과 바지의 주름은 Blender 천 시뮬레이션.
- 차례: `pip install bpy` → `dg_sim.py`(약 2분) → `dg_detail.py` → `dg_view.py f 이름 24` (f 앞, q 비스듬히, s 옆, b 뒤, h1~h4 얼굴, game 게임 불빛)
- 환경 변수: `MH_DIR`(몸 자료), `OUT_DIR`(결과). 약 12만 삼각형이라 게임에 넣기 전에 줄여야 한다.
