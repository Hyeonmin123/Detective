# 「1」

사라진 언니의 휴대폰을 손에 쥔 동생이, 언니인 척 답장하며 하룻밤 사이에 진실을 캐는 1인칭 스릴러 추리 게임.

- `기획서.md` — 세부 기획서 (원본 `「1」 세부 기획서.pdf`)
- `prototype/` — 1단계 웹 프로토타입 (`index.html`, `data.js`, `game.js`)

## 프로토타입 실행

```
python -m http.server 8765 --directory prototype
```

브라우저에서 http://localhost:8765 를 연다. 주소 끝에 `#fast`를 붙이면 ×20 속도 버튼이 생긴다.
