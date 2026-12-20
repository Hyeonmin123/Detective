# 「1」 Godot 프로젝트

Godot 4.3 이상, Compatibility 렌더러.

## 방 다시 내보내기

방은 `art/scene/`의 three.js 코드가 원본이다. 방을 고친 뒤:

```
cd art && node export.mjs
```

`godot/assets/`에 `room.glb`, `street_{night,blue,dawn,morning}.glb`, `drawer.glb`, `lights.json`, `tex/*.png`가 새로 생긴다. Godot 편집기를 열면 다시 불러온다.

## 조작

| 입력 | 동작 |
|---|---|
| 마우스를 화면 가장자리로 | 둘러보기 |
| 왼쪽 클릭 (이름이 뜨는 곳) | 그 지점이나 클로즈업으로 이동 |
| 아래쪽 '돌아서기', 오른쪽 클릭, Esc | 이전 지점으로 |

개발용 키: `1`~`5` 빛(켬, 끔, 05:30, 06:30, 06:50), `D` 문틈, `G` 걸쇠, `C` 창밖 차, `I` 인터폰, `O` 옷장, `F` 서랍 사진 뒤집기.

## 게임 코드에서 상태 바꾸기

`main.gd`의 `set_state({...})`.

| 키 | 값 |
|---|---|
| light | on, off, blue, dawn, morning |
| latch | on, off |
| door | closed, crack |
| car | none, juwon, police |
| intercom | 0, empty, tall, suit, police |
| closet | closed, open |
| phone | desk, none |
| drawer_side | front, back |

`go("V4")`로 지점을 옮긴다.

## 확인용 스크린샷

```
GODOT=/path/to/godot ./shot.sh out "V2 light=off" "V5 light=off car=juwon" "V4 hs=1"
```

`hs=1`은 클릭 자리를 빨간 동그라미로 보여 준다. `go=V4`는 이동 중간을 찍는다. `look=0.8,0.2`는 둘러본 상태를 찍는다.

## 글꼴

`fonts/`의 **갈무리(Galmuri) 2.40.3** (quiple, SIL Open Font License 1.1, 라이선스 전문은 `fonts/OFL.md`). 게임에 넣어 팔아도 되며, 글꼴 파일만 따로 팔 수는 없다.

| 파일 | 쓰는 곳 | 크기 |
|---|---|---|
| Galmuri11.ttf | 이름표, 기본 글꼴 | 12px |
| Galmuri11-Bold.ttf | (메신저 이름 등에 쓸 예정) | 12px |
| Galmuri9.ttf | 아래쪽 '돌아서기' 같은 작은 글씨 | 10px |

픽셀 글꼴이라 정해진 크기(12px, 10px)나 그 정수배로만 쓴다. `main.gd`의 `pixel_font()`가 번짐(안티에일리어싱)과 힌팅을 끈다.
