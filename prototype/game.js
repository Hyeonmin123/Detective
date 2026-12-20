// 「1」 1단계 프로토타입 — 게임 규칙과 화면
// 원룸 그림 한 장 + 손에 드는 휴대폰. 대화·사건·판정 데이터는 data.js에 있다.
{
const D = window.DATA;
const app = document.getElementById('app');
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const hm = m => { m = Math.floor(m); return String(Math.floor(m / 60) % 24).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0'); };
const plain = t => String(t).replace(/\[\[\w+\|([^\]]+)\]\]/g, '$1');
const cardOf = id => D.cards.find(c => c.id === id);
const ITEMS = D.room.flatMap(z => z.items);
const PAIR = { mj: 'j>mj', sy: 'j>sy', mom: 'j>mom', boss: 'j>boss' };
const SLOTS = ['대답', '호칭', '말끝', '웃음', '이모티콘', '맞춤법'];
const DELAY = { mj: 1, sy: 2, mom: 2, boss: 3, buyer: 2 };
let S;

function fresh() {
  const chats = {};
  for (const [id, c] of Object.entries(D.chats)) chats[id] = { msgs: c.history.map(m => ({ ...m, read: true })), visible: !c.hidden, last: 0 };
  return {
    sec: D.start * 60, speed: 1, paused: true, started: false, over: null,
    phone: false, got_phone: false, book: false,
    view: 'home', chat: null, confirm: null, compose: null,
    goal: '방을 둘러본다. 책상 위에서 무언가 빛나고 있다.',
    cap: { who: '초아', html: esc('언니? …없네. 불은 켜져 있는데.') },
    got: {}, clues: {}, sus: { mj: 15, sy: 0, mom: 0, boss: 0 }, hitAt: -999,
    feed: [], thoughts: [], log: [], seen: [], coach: {}, chats, fired: {}, pending: [],
    light: true, chain: false, flags: { act: -99, nags: 0 }, toast: null, flash: null,
    inspect: null, tabletAt: '00:58', loggedOut: false, locOff: false, test: null, doorAt: D.door,
    survey: { felt: '', note: '' }
  };
}
const now = () => Math.floor(S.sec / 60);
const rich = t => esc(t).replace(/\[\[(\w+)\|([^\]]+)\]\]/g, (_, id, x) => `<span class="pick${S.got[id] != null ? ' got' : ''}" data-pick="${id}">${x}</span>`);
const log = t => S.log.push(hm(now()) + ' ' + t);
const goal = t => { S.goal = t; log('(목표) ' + t); };
function think(t) { S.thoughts.push({ w: hm(now()), t }); S.cap = { who: '초아', html: esc(t) }; log('(생각) ' + t); }
function clue(id) {
  if (S.clues[id] != null) return;
  S.clues[id] = now();
  const c = D.clues[id];
  S.flash = '단서 · ' + c.name + (c.unlock ? ` — ${c.unlock}가 열렸다` : '');
  log('(단서) ' + c.name);
}
function collect(id) {
  if (S.got[id] != null) return;
  S.got[id] = now();
  const e = D.exprs[id];
  S.flash = `수첩에 적었다 · ${D.pairs[e.pair]} · ${e.cat} ‘${e.text}’`;
  log('(도감) ' + S.flash);
}
function sus(p, d, r) {
  const before = S.sus[p];
  S.sus[p] = Math.max(0, Math.min(100, before + d));
  S.feed.unshift({ w: hm(now()), p, d, r });
  if (d > 0) S.hitAt = S.sec;
  log(`(의심) ${D.people[p]} ${d > 0 ? '+' : ''}${d} → ${S.sus[p]} · ${r}`);
  if (p === 'mj' && before < 60 && S.sus.mj >= 60 && !S.flags.tested) startTest();
  if (p === 'mj' && S.sus.mj >= 90) finish('caught');
}
function incoming(chat, t, q = false) {
  const c = S.chats[chat];
  c.visible = true;
  const open = S.phone && S.view === 'chat' && S.chat === chat;
  c.msgs.push({ f: 'them', t, w: hm(now()), at: now(), read: false, q });
  c.last = S.sec;
  if (open) markOpen(chat);
  else S.toast = { who: D.chats[chat].name, t, until: S.sec + 45 };
  log(`${D.chats[chat].name}: ${t}`);
}
function markOpen(chat) {
  const un = S.chats[chat].msgs.filter(m => m.f === 'them' && !m.read);
  un.forEach(m => { m.read = true; });
  if (chat === 'mj' && un.some(m => m.q)) { S.flags.mjReadAt = now(); S.flags.mjAwait = true; }
  S.flags.act = now();
}
function startTest() {
  S.flags.tested = true;
  S.test = { until: now() + 5 };
  incoming('mj', '우리 처음 만난 데 어디였지?', true);
  think('언니만 아는 걸 묻는다. 5분 안에 답해야 한다. 언니 사진첩에 있을까?');
}
function finish(kind) { if (S.over) return; S.over = kind; S.paused = true; log('— 구간 끝: ' + kind); }

// ───── 사건 ─────
function fire(ev) {
  if (ev.do === 'think') think(ev.t);
  if (ev.do === 'msg') {
    if (ev.chat === 'mj') S.flags.mjAwait = false;
    incoming(ev.chat, ev.t, true);
    if (ev.think) think(ev.think);
    if (ev.tense) S.flags.tense = true;
    if (ev.momNag) S.flags.momNag = true;
    if (ev.fake) { S.flags.fakeAt = now(); goal('하늬 언니가 연락해 왔다. 그런데 뭔가 어색하다.'); }
  }
  if (ev.do === 'tablet' && !S.loggedOut) {
    const un = S.chats[ev.chat].msgs.filter(m => m.f === 'them' && !m.read);
    S.tabletAt = hm(now());
    if (un.length) {
      un.forEach(m => { m.read = true; });
      if (ev.chat === 'mom') {
        think("…엄마 대화방의 '1'이 사라졌다. 나는 열지도 않았는데.");
        clue('one');
        goal('누군가 언니 메신저를 같이 보고 있다. 누구지?');
      } else think('하늬 언니 대화방도 저절로 읽음이 됐다. 누가 보고 있다.');
    }
  }
  if (ev.do === 'car') { S.flags.car = true; think('밖에서 차 소리. 엔진이 꺼진다. 창밖을 볼까.'); }
  if (ev.do === 'watch') {
    const active = now() - S.flags.act <= 10;
    if (active && !S.loggedOut) {
      incoming('mj', '폰 하고 있네. 안 자잖아');
      if (S.flags.saidSleep != null) sus('mj', 10, '자러 간다더니'); else sus('mj', 5, '폰은 하면서');
      think('…어떻게 알았지?');
    } else if (S.light) {
      incoming('mj', '불 켜져 있네. 안 자?');
      sus('mj', 5, '불은 켜져 있는데');
      think('불이 켜진 걸 어떻게 알지? 창밖의 그 차?');
    } else {
      incoming('mj', '자는구나');
      think('불을 꺼 두길 잘했다. 그런데 어떻게 알았지?');
    }
  }
}
function door() {
  incoming('mj', '나 앞이야 문 열어');
  think('초인종이 울린다.' + (S.chain ? ' 걸쇠는 걸려 있다.' : ' 걸쇠는 풀려 있다.'));
  goal('주원 오빠가 문 앞에 있다.');
}

function tick() {
  if (!S || S.paused || S.over || !S.started) return;
  S.sec += 6 * S.speed;
  const m = now();
  let changed = false;
  for (const ev of D.events) {
    const k = ev.at + ev.do;
    if (ev.at <= m && !S.fired[k]) { S.fired[k] = 1; fire(ev); changed = true; }
  }
  if (m >= S.doorAt && !S.fired.door) { S.fired.door = 1; door(); changed = true; }
  if (m >= S.doorAt + 2) { finish('door'); changed = true; }
  const due = S.pending.filter(p => p.at <= m);
  if (due.length) {
    S.pending = S.pending.filter(p => p.at > m);
    for (const p of due) {
      if (p.k === 'msg') { incoming(p.chat, p.t); if (p.sus) sus(p.chat, p.sus[0], p.sus[1]); }
      if (p.k === 'read') S.chats[p.chat].msgs.forEach(x => { if (x.f === 'me') x.read = true; });
    }
    changed = true;
  }
  if (S.flags.mjAwait && m - S.flags.mjReadAt >= 3 && S.flags.nags < 2) {
    S.flags.mjAwait = false; S.flags.nags++;
    incoming('mj', '왜 읽고 답이 없어');
    sus('mj', 8, '읽고 답이 없네');
    changed = true;
  }
  if (S.test && m >= S.test.until) {
    S.test = null;
    incoming('mj', '왜 대답을 못 해? 너 초롱이 맞아?');
    sus('mj', 20, '대답을 못 한다');
    changed = true;
  }
  if (S.toast && S.sec >= S.toast.until) { S.toast = null; changed = true; }
  if (S.sec - S.hitAt < 40) changed = true;
  changed ? render() : clock();
}

// ───── 답장 조립과 판정 ─────
function build(c) {
  const k = cardOf(c.card);
  if (!k) return '';
  let body = k.id === 'ans' ? '' : (k.f[c.s.말끝] ?? k.f.기본);
  if (c.s.맞춤법 === '됬') body = body.replace(/됐/g, '됬');
  let t = [c.s.대답, c.s.호칭, body].filter(Boolean).join(' ') + (c.s.웃음 || '');
  if (c.s.이모티콘) t += ' ' + c.s.이모티콘;
  return t.trim();
}
function judge(chat, c, k, text) {
  const out = [], P = D.profiles[chat];
  if (P) for (const slot of SLOTS) {
    const v = c.s[slot];
    if (slot === '말끝' && k.id === 'ans') continue;
    if (slot === '맞춤법' && !/됐/.test(k.f.기본)) continue;
    if (slot === '웃음' && chat === 'mj' && S.flags.tense && v) { out.push(['mj', 15, '아까 그렇게 가 놓고 웃음이 나와?']); continue; }
    const b = P[slot]?.[v];
    if (b) out.push([chat, b[0], b[1]]);
  }
  const e = k.eff?.[chat];
  if (e) out.push([chat, e[0], e[1]]);
  if (chat === 'mom') {
    if (!S.flags.momNag) out.push(['mom', 10, '웬일로 이렇게 빨리 답을 하니?']);
    else if (text.length > 12) out.push(['mom', 5, '(얘가 웬일로 길게 쓰니)']);
  }
  if (chat === 'boss') out.push(['boss', 15, '(평소엔 밤에 답 안 하던데…)']);
  const ch = k.ch?.[chat];
  if (ch && !S.loggedOut) out.push(['mj', ch[0], ch[1], 'ch']);
  return out;
}
function send() {
  const c = S.compose, k = cardOf(c?.card), chat = S.chat;
  const text = c && build(c);
  if (!text) return;
  const m = now(), name = D.chats[chat].name;
  S.chats[chat].msgs.push({ f: 'me', t: text, w: hm(m), at: m, read: false });
  S.chats[chat].last = S.sec;
  S.flags.act = m;
  log(`보냄 → ${name}: ${text}`);
  if (!S.loggedOut) { S.seen.push({ w: hm(m), to: name, t: text }); S.tabletAt = hm(m); }
  const rd = { mj: 0, sy: 1, mom: S.flags.momNag ? 1 : null, boss: 2, buyer: 2 }[chat];
  if (rd != null) S.pending.push({ at: m + rd, k: 'read', chat });
  const res = judge(chat, c, k, text);
  let reply = k.reply?.[chat], worst = 0;
  if (k.test) {
    S.test = null;
    if (k.ok) { res.push(['mj', -15, '맞게 답했다']); reply = '그치 ㅎㅎ 이상한 거 물어서 미안'; }
    else { res.push(['mj', 25, '…진짜 초롱이 맞아?']); reply = '…진짜 초롱이 맞아?'; worst = 99; }
  }
  if (chat === 'mj') { S.flags.mjAwait = false; S.flags.tense = false; }
  if (k.flag) S.flags[k.flag] = m;
  S.compose = null;
  for (const [p, d, r, how] of res) {
    if (S.over) break;
    if (how === 'ch') { S.pending.push({ at: m + 2, k: 'msg', chat: 'mj', t: r, sus: [d, '메신저를 보고 있었다'] }); continue; }
    sus(p, d, r);
    if (p === chat && d >= 10 && d > worst && !r.startsWith('(')) { worst = d; reply = r; }
  }
  if (reply && !S.over) S.pending.push({ at: m + DELAY[chat], k: 'msg', chat, t: reply });
}

// ───── 입력 ─────
const ACT = {
  start() { S.started = true; S.paused = false; log('도착'); },
  pause() { S.paused = !S.paused; },
  speed(v) { S.speed = +v; },
  restart() { S = fresh(); },
  book() { S.book = !S.book; S.flash = null; },
  up() {
    S.phone = true; S.inspect = null;
    if (!S.got_phone) {
      S.got_phone = true; S.view = 'smsjia'; clue('sms');
      goal('언니인 척 답장하기. 아무도 언니가 없다는 걸 눈치채지 않게.');
    } else if (S.toast) {
      const id = Object.keys(D.chats).find(k => D.chats[k].name === S.toast.who);
      if (id) ACT.chat(id);
    }
    S.toast = null;
  },
  down() { S.phone = false; S.compose = null; S.confirm = null; },
  go(v) { S.view = v; S.compose = null; S.confirm = null; },
  app(v) {
    S.view = v; S.compose = null; S.confirm = null; S.flags.act = now();
    if (v === 'photos') clue('photo');
    if (v === 'cal') clue('calendar');
    if (v === 'market') clue('airpods');
    if (v === 'settings') { clue('devices'); if (S.clues.one != null) goal("언니 메신저가 '주원의 Tab'에도 로그인돼 있다."); }
    if (v === 'smsjia') clue('sms');
  },
  chat(v) { S.view = 'chat'; S.chat = v; S.compose = null; S.toast = null; markOpen(v); },
  compose() { S.compose = { intent: null, card: null, s: { 대답: '', 호칭: '', 말끝: '기본', 웃음: '', 이모티콘: '', 맞춤법: '됐' } }; },
  cancel() { S.compose = null; },
  intent(v) { S.compose.intent = v; S.compose.card = null; },
  card(v) { S.compose.card = v; if (cardOf(v).f[S.compose.s.말끝] == null) S.compose.s.말끝 = '기본'; },
  slot(v, el) { S.compose.s[el.dataset.s] = v; },
  send() { send(); },
  coach(v) { S.coach[v] = 1; },
  item(v) {
    if (v === 'phone') return ACT.up();
    if (v === 'light' || v === 'chain') return ACT.toggle(v);
    const it = ITEMS.find(i => i.id === v);
    S.inspect = v;
    if (it.clue) clue(it.clue);
    if (v === 'window' && S.flags.car) clue('car');
    S.cap = { who: it.name, html: it.dyn ? esc(DYN[v]()) : rich(it.text) };
    log('(조사) ' + it.name);
  },
  toggle(v) {
    S[v] = !S[v];
    if (v === 'light') think(S.light ? '불을 켰다.' : '불을 껐다. 밖에서 보면 자는 집이다.');
    if (v === 'chain') think(S.chain ? '걸쇠를 걸었다. 비밀번호를 알아도 밖에서는 못 연다.' : '걸쇠를 풀었다.');
  },
  fake() {
    if (S.clues.fake != null) return;
    if (S.got.e_sj_name != null || S.got.e_sj_haess != null) {
      think("하늬 언니는 언니를 '초롱초롱'이라고 부르고 '~했음'을 쓴다. 그런데 이 계정은 '야'라고 부른다. 그건… 언니가 하늬 언니를 부르는 말이다.");
      clue('fake');
      goal('하늬 언니 계정인데, 말투는 언니 말투다.');
    } else think('뭔가 어색한데, 하늬 언니가 원래 어떻게 말하는지 모르겠다. 예전 대화를 보자.');
  },
  ask(v) { S.confirm = v; },
  logout() {
    S.confirm = null;
    if (S.loggedOut) return;
    S.loggedOut = true;
    log('(설정) 태블릿 로그아웃');
    S.pending.push({ at: now() + 1, k: 'msg', chat: 'mj', t: '다른 기기 로그아웃 알림 왔어. 뭐 하는 거야?', sus: [25, '로그아웃 알림이 왔다'] });
    S.doorAt = Math.min(S.doorAt, now() + 10);
    think('태블릿을 로그아웃시켰다. 이제 메신저는 안전할까.');
  },
  locoff() {
    S.confirm = null;
    if (S.locOff) return;
    S.locOff = true;
    log('(설정) 위치 공유 끔');
    S.pending.push({ at: now() + 1, k: 'msg', chat: 'mj', t: '위치 왜 꺼져 있어? 어디야', sus: [20, '위치가 꺼졌다'] });
  },
  felt(v) { S.survey.felt = v; },
  copy() { navigator.clipboard?.writeText(report()).then(() => { S.copied = true; render(); }, () => {}); }
};

document.addEventListener('click', e => {
  const p = e.target.closest('[data-pick]');
  if (p) { collect(p.dataset.pick); render(); return; }
  const el = e.target.closest('[data-act]');
  if (!el || el.disabled) return;
  ACT[el.dataset.act]?.(el.dataset.v, el);
  render();
});
document.addEventListener('keydown', e => {
  const el = e.target.closest?.('g[data-act]');
  if (el && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); el.dispatchEvent(new MouseEvent('click', { bubbles: true })); }
  if (e.key === 'Escape' && S?.phone) { ACT.down(); render(); }
});
document.addEventListener('input', e => { if (e.target.id === 'note') S.survey.note = e.target.value; });

// ───── 방 그림 ─────
const DYN = {
  intercom: () => S.fired.door ? '흐릿한 화면. 모자를 눌러 쓴 남자가 문 앞에 서 있다. 말은 할 수 없다. 목소리가 다르니까.' : '복도는 비어 있다. 센서등이 꺼져 있다.',
  window: () => S.flags.car ? '건물 앞 주차장. 시동을 끈 차 한 대가 서 있다. 운전석에 작은 화면 불빛이 보인다.' : '건물 앞 주차장. 빈자리가 많다. 가로등 하나가 깜빡인다.'
};
// 조사 지점 하나: 그림(body) + 반짝임 + 이름표
function spot(id, label, lx, ly, body) {
  const it = ITEMS.find(i => i.id === id);
  const isNew = id === 'phone' ? !S.got_phone : it?.clue ? S.clues[it.clue] == null : id === 'postit' ? S.got.e_post == null : false;
  return `<g class="hs${S.inspect === id ? ' on' : ''}" data-act="item" data-v="${id}" tabindex="0" role="button" aria-label="${esc(label)}">${body}${isNew ? `<circle class="gl" cx="${lx}" cy="${ly - 24}" r="6"/>` : ''}<text class="lbl" x="${lx}" y="${ly}">${esc(label)}</text></g>`;
}
function roomSvg() {
  const car = S.flags.car, door = S.fired.door;
  return `<svg class="room" viewBox="0 0 1200 675" preserveAspectRatio="xMidYMid meet" role="img" aria-label="언니의 원룸">
  <defs>
    <linearGradient id="wall" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3b4542"/><stop offset="1" stop-color="#2c3532"/></linearGradient>
    <linearGradient id="floor" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5b4a3a"/><stop offset="1" stop-color="#3a2f25"/></linearGradient>
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0d1824"/><stop offset="1" stop-color="#1d2b33"/></linearGradient>
    <radialGradient id="lamp" cx=".5" cy="0" r="1"><stop offset="0" stop-color="#fff4d6" stop-opacity=".2"/><stop offset="1" stop-color="#fff4d6" stop-opacity="0"/></radialGradient>
    <radialGradient id="glow" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#bfe9e2" stop-opacity=".6"/><stop offset="1" stop-color="#bfe9e2" stop-opacity="0"/></radialGradient>
  </defs>
  <rect width="1200" height="540" fill="url(#wall)"/>
  <rect y="530" width="1200" height="145" fill="url(#floor)"/>
  <rect y="526" width="1200" height="8" fill="#232a28"/>
  ${[0, 1, 2, 3, 4, 5].map(i => `<line x1="0" y1="${556 + i * 22}" x2="1200" y2="${556 + i * 22}" stroke="#2f261e" stroke-width="2"/>`).join('')}
  <ellipse cx="640" cy="0" rx="560" ry="440" fill="url(#lamp)"/>
  <rect x="112" y="168" width="150" height="360" rx="3" fill="#1e2422"/>
  <rect x="120" y="176" width="134" height="352" fill="#55605c"/>
  <rect x="130" y="188" width="114" height="146" fill="#4b5652"/><rect x="130" y="350" width="114" height="166" fill="#4b5652"/>
  <circle cx="236" cy="350" r="7" fill="#b8bdb9"/>
  <rect x="680" y="402" width="300" height="14" fill="#8a6c4f"/>
  <rect x="690" y="416" width="10" height="112" fill="#6b5440"/><rect x="960" y="416" width="10" height="112" fill="#6b5440"/>
  <rect x="1040" y="160" width="150" height="368" fill="#6e5c49"/><rect x="1048" y="168" width="64" height="352" fill="#7f6b55"/><rect x="1118" y="168" width="64" height="352" fill="#7f6b55"/>

  ${spot('shoes', '신발장', 57, 556, `<rect x="14" y="420" width="86" height="108" rx="4" fill="#6b5a47"/><rect x="20" y="430" width="74" height="40" fill="#4a3d30"/><rect x="20" y="478" width="74" height="40" fill="#4a3d30"/><path d="M26 460h26v8H26zM58 512h28v-8H58z" fill="#d9d4c8"/><rect x="58" y="452" width="28" height="16" fill="none" stroke="#8a7a66" stroke-dasharray="4 3"/>`)}
  ${spot('lock', '도어락', 186, 456, `<rect x="222" y="372" width="24" height="54" rx="4" fill="#15191a"/><rect x="226" y="378" width="16" height="10" fill="${door ? '#ff4b2b' : '#5fd3c2'}"/>`)}
  ${spot('chain', S.chain ? '걸쇠 (걸림)' : '걸쇠', 186, 214, `<rect x="226" y="236" width="14" height="10" fill="#9da3a0"/><path d="${S.chain ? 'M233 246 Q 247 268 258 246' : 'M233 246 Q 236 276 240 286'}" stroke="#c9ced0" stroke-width="3" fill="none"/>`)}
  ${spot('intercom', '인터폰', 300, 236, `<rect x="276" y="254" width="48" height="66" rx="5" fill="#d8dcd6"/><rect x="283" y="262" width="34" height="26" fill="${door ? '#6c7f86' : '#1b2124'}"/>${door ? '<circle cx="300" cy="273" r="7" fill="#2b3134"/>' : ''}`)}
  ${spot('light', S.light ? '전등 스위치' : '전등 스위치 (꺼짐)', 300, 400, `<rect x="288" y="336" width="24" height="36" rx="3" fill="#e5e7e1"/><rect x="295" y="${S.light ? 342 : 354}" width="10" height="12" fill="#b9bdb6"/>`)}
  ${spot('postit', '욕실 거울', 382, 156, `<rect x="340" y="176" width="84" height="352" fill="#262d2b"/><rect x="346" y="182" width="58" height="346" fill="#6c7774"/><rect x="354" y="200" width="40" height="64" rx="18" fill="#9fb2b0"/><rect x="380" y="206" width="16" height="16" fill="#f3d66b" transform="rotate(8 388 214)"/>`)}
  ${spot('fridge', '냉장고 메모', 489, 248, `<rect x="446" y="262" width="86" height="266" rx="8" fill="#d6dad5"/><line x1="446" y1="350" x2="532" y2="350" stroke="#aeb3ad" stroke-width="3"/><rect x="520" y="290" width="5" height="40" fill="#9a9f99"/><rect x="460" y="372" width="34" height="40" fill="#fbf3dc" transform="rotate(-5 477 392)"/><circle cx="477" cy="372" r="4" fill="#ff4b2b"/>`)}
  ${spot('ramen', '컵라면', 595, 372, `<rect x="540" y="416" width="110" height="112" fill="#7d8681"/><rect x="536" y="406" width="118" height="12" fill="#a6aca7"/><rect x="568" y="386" width="22" height="22" rx="3" fill="#e9e3d6"/><rect x="566" y="384" width="26" height="6" fill="#d24b33"/><path d="M620 406v-30h22" stroke="#b9bfba" stroke-width="5" fill="none"/>`)}
  ${spot('calendar', '달력', 762, 180, `<rect x="716" y="196" width="92" height="104" fill="#f2efe7"/><rect x="716" y="196" width="92" height="20" fill="#c94c3a"/>${Array.from({ length: 16 }, (_, i) => `<rect x="${724 + (i % 4) * 20}" y="${224 + Math.floor(i / 4) * 18}" width="14" height="12" fill="#d8d3c7"/>`).join('')}<circle cx="751" cy="248" r="10" fill="none" stroke="#c94c3a" stroke-width="2.5"/>`)}
  ${spot('laptop', '노트북', 808, 330, `<path d="M752 400l12-58h88l12 58z" fill="#58625f"/><path d="M764 396l9-46h70l9 46z" fill="#2a3331"/><rect x="740" y="398" width="136" height="6" rx="2" fill="#9ca3a0"/>`)}
  ${spot('receipt', '영수증', 706, 376, `<rect x="696" y="388" width="30" height="13" fill="#f4f1e8" transform="rotate(-12 711 394)"/>`)}
  ${spot('phone', S.got_phone ? '충전기' : '충전 중인 휴대폰', 924, 370, `${S.got_phone ? '' : `<ellipse cx="918" cy="394" rx="50" ry="24" fill="url(#glow)"/><rect x="902" y="388" width="34" height="12" rx="3" fill="#0c0f0f"/><rect x="905" y="390" width="28" height="8" rx="2" fill="#bfe9e2"/>`}<path d="M936 396q30 6 30 40" stroke="#ddd" stroke-width="2" fill="none"/>`)}
  ${spot('drawer', '서랍', 763, 492, `<rect x="708" y="418" width="110" height="46" fill="#7a5f46"/><rect x="752" y="436" width="22" height="5" rx="2" fill="#c9b79e"/>`)}
  ${spot('trash', '휴지통', 1006, 456, `<path d="M985 470h44l-5 58h-34z" fill="#58625e"/><path d="M995 470l6-10 8 8 9-12" stroke="#e9e5da" stroke-width="5" fill="none"/>`)}
  ${spot('box', '중고거래 상자', 900, 560, `<rect x="860" y="474" width="80" height="58" fill="#b88a58"/><rect x="860" y="494" width="80" height="6" fill="#d8b47c"/><rect x="884" y="508" width="30" height="14" fill="#f3efe4"/>`)}
  ${spot('closet', '옷장', 1115, 556, `<rect x="1048" y="168" width="134" height="352" fill="transparent"/><circle cx="1106" cy="350" r="4" fill="#d8c8a8"/><circle cx="1124" cy="350" r="4" fill="#d8c8a8"/>`)}
  ${spot('window', car ? '창밖 (차 한 대)' : '블라인드 틈', 920, 140, `<rect x="842" y="150" width="160" height="200" fill="#151b1a"/><rect x="850" y="158" width="144" height="184" fill="url(#sky)"/>
    <rect x="850" y="292" width="144" height="50" fill="#20282b"/><line x1="882" y1="244" x2="882" y2="292" stroke="#4a5356" stroke-width="3"/><circle cx="882" cy="242" r="5" fill="#f5e6a8"/>
    ${car ? '<rect x="922" y="304" width="58" height="20" rx="6" fill="#0c1012"/><rect x="932" y="296" width="34" height="12" rx="4" fill="#0c1012"/><rect x="948" y="300" width="7" height="5" fill="#9fe0ff"/>' : ''}
    ${Array.from({ length: 8 }, (_, i) => `<rect x="850" y="${160 + i * 14}" width="144" height="7" fill="#c9c5b8" opacity=".85"/>`).join('')}`)}
  <rect width="1200" height="675" fill="#020404" opacity="${S.light ? 0 : 0.66}" pointer-events="none"/>
  </svg>`;
}

// ───── 휴대폰 ─────
const btn = (act, v, label, cls = '') => `<button class="${cls}" data-act="${act}"${v != null ? ` data-v="${esc(v)}"` : ''}>${label}</button>`;
const unread = id => S.chats[id].msgs.filter(m => m.f === 'them' && !m.read).length;
const unreadAll = () => Object.keys(S.chats).reduce((a, id) => a + unread(id), 0);
const mood = v => v >= 90 ? ['확신', 'r4'] : v >= 60 ? ['의심', 'r3'] : v >= 30 ? ['떠보는 중', 'r2'] : ['평소', 'r1'];

function coach() {
  const tips = [];
  if (S.view === 'smsjia') tips.push(['sms', '언니가 문자로 부탁했다. 언니 휴대폰으로 연락이 오면 언니인 척 답해야 한다.']);
  if (S.view === 'chat' && S.chat === 'mom') tips.push(['mom', '언니가 엄마한테 어떻게 답했는지 보자. 밑줄 친 말을 누르면 수첩에 적힌다. 답장한 시각도 단서다.']);
  if (S.view === 'chat' && S.compose) tips.push(['cmp', '무슨 뜻으로 → 뭐라고 → 언니 말투로, 순서대로 고른다. 수첩에 적어 둔 말투만 쓸 수 있다.']);
  if (S.view === 'chat' && S.chat === 'mj' && S.flags.tense && S.clues.receipt == null) tips.push(['mj', "'아까' 무슨 일이 있었던 걸까? 휴대폰을 내리고 방을 뒤져 보자."]);
  if (S.view === 'chat' && S.chat === 'sy' && S.flags.fakeAt != null) tips.push(['sy', '하늬 언니의 예전 말투와 비교해 보자. 이상하면 위의 버튼을 누른다.']);
  const t = tips.find(([id]) => !S.coach[id]);
  return t ? `<div class="coach"><p>${esc(t[1])}</p>${btn('coach', t[0], '알겠다', 'ok')}</div>` : '';
}

function msgs(list) {
  return list.map(m => {
    const w = m.pick ? `<span class="pick${S.got[m.pick] != null ? ' got' : ''}" data-pick="${m.pick}">${m.w}</span>` : (m.w || '');
    if (m.f === 'day') return `<div class="day">${esc(m.t)}</div>`;
    if (m.f === 'note') return `<div class="mnote">${rich(m.t)}</div>`;
    if (m.f === 'them') return `<div class="m them"><div class="b">${rich(m.t)}</div><span class="tm">${w}</span></div>`;
    return `<div class="m me"><span class="tm">${m.read ? '' : '<b class="one">1</b>'}${w}</span><div class="b">${rich(m.t)}</div></div>`;
  }).join('');
}

function composer() {
  const chat = S.chat, c = S.compose;
  if (!c) return `<div class="cmp">${btn('compose', null, '답장하기', 'go')}</div>`;
  const cards = D.cards.filter(k => k.to.includes(chat) && (!k.test || S.test));
  const intents = D.intents.filter(i => cards.some(k => k.intent === i));
  const chip = (act, v, on, label, s) => `<button class="chip${on ? ' on' : ''}" data-act="${act}" data-v="${esc(v)}"${s ? ` data-s="${s}"` : ''}>${esc(label)}</button>`;
  let h = `<div class="cmp open"><p class="st">무슨 뜻으로</p><div class="chips">${intents.map(i => chip('intent', i, c.intent === i, i)).join('')}</div>`;
  if (c.intent) {
    const ks = cards.filter(k => k.intent === c.intent), open = ks.filter(k => !k.need || S.clues[k.need] != null), lk = ks.length - open.length;
    h += `<p class="st">뭐라고</p><div class="chips">${open.map(k => chip('card', k.id, c.card === k.id, k.label || k.f.기본)).join('')}${lk ? `<span class="lock">단서를 찾으면 열리는 말 ${lk}개</span>` : ''}</div>`;
  }
  if (c.card) {
    const k = cardOf(c.card);
    let rows = '';
    for (const slot of SLOTS) {
      if (slot === '말끝' && k.id === 'ans') continue;
      if (slot === '맞춤법' && !/됐/.test(k.f.기본)) continue;
      let opts = Object.keys(D.slots[slot]).filter(o => D.slots[slot][o].some(id => S.got[id] != null));
      if (slot === '말끝') opts = opts.filter(o => k.f[o] != null);
      if (!opts.length) continue;
      const base = slot === '말끝' ? '기본' : slot === '맞춤법' ? '됐' : '';
      const bl = slot === '말끝' ? '그대로' : slot === '맞춤법' ? '됐' : '빼기';
      rows += `<div class="srow2"><span>${slot}</span><div class="chips">${chip('slot', base, c.s[slot] === base, bl, slot)}${opts.map(o => chip('slot', o, c.s[slot] === o, slot === '말끝' ? '~' + o : o, slot)).join('')}</div></div>`;
    }
    h += `<p class="st">언니 말투로</p>${rows || '<p class="lock">수첩에 적어 둔 말투가 없다. 예전 대화에서 밑줄 친 말을 눌러 모으자.</p>'}`;
  }
  const t = c.card ? build(c) : '';
  return h + `<div class="foot">${c.card ? `<div class="pv"><div class="b">${t ? esc(t) : '…'}</div></div>` : ''}<div class="cact">${btn('cancel', null, '그만두기', 'sm')}<button class="sm send" data-act="send"${t ? '' : ' disabled'}>보내기</button></div></div></div>`;
}

function phoneBody() {
  const v = S.view, back = to => `<button class="bk" data-act="go" data-v="${to}" aria-label="뒤로">‹</button>`;
  const head = (to, t, extra = '') => `<div class="ph">${back(to)}<b>${t}</b>${extra}</div>`;
  if (v === 'home') {
    const apps = [['chats', '말풍선', '말', unreadAll()], ['sms', '문자', '문'], ['photos', '사진첩', '사'], ['memo', '메모', '메'], ['cal', '캘린더', '캘'], ['market', '중고마켓', '중'], ['settings', '설정', '설']];
    return `<div class="home"><div class="wall">${hm(now())}<small>금요일</small></div><div class="apps">${apps.map(([id, n, g, b]) => `<button class="appi a-${id}" data-act="app" data-v="${id}"><i>${g}${b ? `<em>${b}</em>` : ''}</i>${n}</button>`).join('')}</div></div>`;
  }
  if (v === 'chats') {
    const ids = Object.keys(S.chats).filter(id => S.chats[id].visible).sort((a, b) => S.chats[b].last - S.chats[a].last);
    return head('home', '말풍선') + `<div class="scr list">${ids.map(id => {
      const ms = S.chats[id].msgs.filter(m => m.f === 'me' || m.f === 'them'), l = ms[ms.length - 1], u = unread(id);
      return `<button class="row" data-act="chat" data-v="${id}"><span class="av">${esc(D.chats[id].name[0])}</span><span class="rt"><b>${esc(D.chats[id].name)}</b><small>${l ? esc(plain(l.t)) : ''}</small></span><span class="rm"><time>${l ? l.w || '' : ''}</time>${u ? `<em>${u}</em>` : ''}</span></button>`;
    }).join('')}</div>`;
  }
  if (v === 'chat') {
    const id = S.chat;
    const fk = id === 'sy' && S.flags.fakeAt != null ? btn('fake', null, S.clues.fake != null ? '말투 어긋남 ✓' : '말투가 이상해', 'fk') : '';
    const md = D.people[id] ? (([t, c]) => `<span class="md ${c}">${t}</span>`)(mood(S.sus[id])) : '';
    return head('chats', esc(D.chats[id].name), md + fk) + coach() + `<div class="scr msgs">${msgs(S.chats[id].msgs)}</div>${composer()}`;
  }
  if (v === 'sms') {
    const l = D.sms[D.sms.length - 1];
    return head('home', '문자') + `<div class="scr list"><button class="row" data-act="app" data-v="smsjia"><span class="av">지</span><span class="rt"><b>초아</b><small>${esc(l.t)}</small></span><span class="rm"><time>${l.w}</time></span></button></div>`;
  }
  if (v === 'smsjia') return head('sms', '초아 (문자)') + coach() + `<div class="scr msgs">${msgs(D.sms.map(m => ({ ...m, read: true })))}</div><div class="cmp"><p class="dim">언니는 문자를 거의 안 쓴다. 메신저가 있는데 왜 이것만 문자로 보냈을까.</p>${btn('go', 'chats', '말풍선 열기', 'go')}</div>`;
  if (v === 'photos') return head('home', '사진첩') + `<div class="scr pad">
    <figure class="ph1"><div></div><figcaption><b>2년 전 · 성수동</b>주원이랑 처음 만난 날. 파스타 맛집</figcaption></figure>
    <figure class="ph2"><div></div><figcaption><b>작년 여름 · 제주</b>하늬랑 드디어 휴가</figcaption></figure>
    <figure class="ph3"><div></div><figcaption><b>지난달 · 이사 갈 동네</b>조용하고 좋다</figcaption></figure></div>`;
  if (v === 'memo') return head('home', '메모') + `<div class="scr pad memo"><b>이번 달 할 일</b><p>· 이사 계약 ${rich('[[e_memo|됬다!!]]')}</p><p>· 에어팟 팔기</p><p>· 금요일 반차</p><p>· 비밀번호 바꾸기</p></div>`;
  if (v === 'cal') return head('home', '캘린더') + `<div class="scr pad"><p class="cd">오늘 · 금요일</p><p class="ev">오후 반차</p><p class="ev">14:00 상담</p><p class="cd">내일</p><p class="dim">일정 없음</p></div>`;
  if (v === 'market') return head('home', '중고마켓') + `<div class="scr pad"><p class="cd">내 판매 글</p><div class="sale"><b>에어팟 (상태 좋음)</b><span>판매 중 · 직거래</span><p>이사 정리합니다. 연락 주세요.</p></div></div>`;
  if (v === 'settings') {
    const cf = S.confirm === 'logout' ? `<div class="cf">다른 기기에서 로그아웃합니다. 상대 기기에 알림이 표시될 수 있습니다.<p>${btn('logout', null, '로그아웃', 'sm red')}${btn('ask', '', '취소', 'sm')}</p></div>`
      : S.confirm === 'locoff' ? `<div class="cf">위치 공유를 끕니다. 공유 대상은 더 이상 위치를 볼 수 없습니다.<p>${btn('locoff', null, '끄기', 'sm red')}${btn('ask', '', '취소', 'sm')}</p></div>` : '';
    return head('home', '설정') + `<div class="scr pad set">
      <p class="cd">위치 공유</p><div class="srow"><span>${S.locOff ? '꺼짐' : '켜짐 · 공유 대상: 주원'}</span>${S.locOff ? '' : btn('ask', 'locoff', '끄기', 'sm')}</div>
      <p class="cd">말풍선 · 로그인된 기기</p><div class="srow"><span>이 휴대폰 · 현재 기기</span></div>
      <div class="srow"><span>${S.loggedOut ? '태블릿 · 로그아웃됨' : `태블릿 '주원의 Tab' · 마지막 활동 ${S.tabletAt}`}</span>${S.loggedOut ? '' : btn('ask', 'logout', '로그아웃', 'sm')}</div>${cf}</div>`;
  }
  return '';
}

function phone() {
  if (!S.phone) return '';
  const ban = S.toast ? `<div class="ban">${esc(S.toast.who)}: ${esc(S.toast.t)}</div>` : '';
  return `<div class="hand"><div class="dev"><div class="scrn"><div class="bar"><span>${hm(now())}</span><span>언니 휴대폰</span></div>${ban}${phoneBody()}</div></div>${btn('down', null, '휴대폰 내리기', 'downb')}</div>`;
}

// ───── 수첩 ─────
function book() {
  if (!S.book) return '';
  const total = Object.keys(D.exprs).length, got = Object.keys(S.got).length;
  const groups = Object.entries(D.pairs).map(([pk, pn]) => {
    const all = Object.entries(D.exprs).filter(([, e]) => e.pair === pk), have = all.filter(([id]) => S.got[id] != null);
    return `<div class="grp"><h4>${pn}</h4>${have.map(([, e]) => `<p><span class="cat">${e.cat}</span> <b>${esc(e.text)}</b>${e.note ? ` <small>${esc(e.note)}</small>` : ''}</p>`).join('')}${all.length - have.length ? `<p class="miss">아직 못 찾은 말 ${all.length - have.length}개</p>` : ''}</div>`;
  }).join('');
  const cl = Object.entries(D.clues).filter(([id]) => S.clues[id] != null);
  const ppl = Object.entries(D.people).map(([p, n]) => { const [t, c] = mood(S.sus[p]); return `<p class="ppl"><b>${n}</b><span class="md ${c}">${t}</span><small>${S.sus[p]}</small></p>`; }).join('');
  const th = S.thoughts.slice(-8).reverse().map(x => `<p><time>${x.w}</time> ${esc(x.t)}</p>`).join('');
  return `<aside class="book"><div class="bh"><h2>초아의 수첩</h2>${btn('book', null, '닫기', 'sm')}</div>
  <h3>언니 말투 <small>${got} / ${total}</small></h3>${groups}
  <h3>단서 <small>${cl.length} / ${Object.keys(D.clues).length}</small></h3>${cl.map(([, c]) => `<p><b>${esc(c.name)}</b><br><small>${esc(c.text)}</small></p>`).join('') || '<p class="miss">아직 없다.</p>'}
  <h3>상대의 눈치</h3>${ppl}
  <h3>생각</h3><div class="ths">${th}</div></aside>`;
}

// ───── 전체 ─────
function clock() {
  const c = document.getElementById('clock');
  if (c) c.textContent = hm(now());
}
function top() {
  const sp = (location.hash === '#fast' ? [1, 2, 4, 20] : [1, 2, 4]).map(v => btn('speed', v, '×' + v, 'ctl' + (S.speed === v ? ' on' : ''))).join('');
  return `<header><span id="clock">${hm(now())}</span><p class="goal">${esc(S.goal)}</p>
  <div class="ctls">${btn('book', null, '수첩' + (S.flash ? ' •' : ''), 'ctl bk2')}${btn('pause', null, S.paused ? '계속' : '멈춤', 'ctl')}<span class="spd">${sp}</span></div></header>`;
}
function stage() {
  const hit = Math.max(0, 1 - (S.sec - S.hitAt) / 40);
  const n = unreadAll();
  const ring = !S.phone && S.got_phone && S.toast;
  const cap = S.cap && !S.phone ? `<div class="cap"><b>${esc(S.cap.who)}</b><div>${S.cap.html}</div></div>` : '';
  const flash = S.flash && !S.book ? `<div class="flash">${esc(S.flash)}</div>` : '';
  const note = !S.phone && S.toast && S.got_phone ? `<button class="note" data-act="up"><b>${esc(S.toast.who)}</b> ${esc(S.toast.t)}</button>` : '';
  return `<main class="stage${S.phone ? ' dim' : ''}"><div class="rw" data-keep="rw">${roomSvg()}</div>
  <div class="hit" style="opacity:${hit.toFixed(2)}"></div>${note}${flash}${cap}
  ${S.got_phone && !S.phone ? `<button class="pbtn${ring ? ' ring' : ''}" data-act="up" aria-label="휴대폰 보기"><span></span>${n ? `<em>${n}</em>` : ''}</button>` : ''}
  ${phone()}${book()}</main>`;
}
function intro() {
  return `<div class="ov"><div class="card"><p class="kick">「1」 · 1단계 프로토타입</p><h1>언니가 사라졌다.</h1>
  <p>금요일 새벽 1시. 언니 초롱의 원룸에 도착했다. 언니는 없고, 책상 위에서 언니 휴대폰이 충전되고 있다.</p>
  <p class="how">물건을 눌러 살펴본다 · 휴대폰이 울리면 언니인 척 답한다 · 시간은 멈추지 않는다</p>
  ${btn('start', null, '들어간다', 'go big')}</div></div>`;
}
function report() {
  const two = Object.entries(D.clues).filter(([, c]) => c.two);
  return [
    '「1」 1단계 프로토타입 결과', `끝난 이유: ${S.over === 'caught' ? '주원이 눈치챔' : '03:05 초인종'}`,
    `의심도: ${Object.entries(D.people).map(([p, n]) => `${n} ${S.sus[p]}`).join(', ')}`,
    `말투 수집: ${Object.keys(S.got).length}/${Object.keys(D.exprs).length}`,
    `단서: ${Object.keys(S.clues).length}/${Object.keys(D.clues).length}`,
    `두 채널 단서: ${two.filter(([id]) => S.clues[id] != null).map(([, c]) => c.name).join(', ') || '없음'}`,
    `어긋난 말투 발견: ${S.clues.fake != null ? '예' : '아니오'}`,
    `들킬 뻔한 순간: ${S.survey.felt || '응답 없음'}`, `메모: ${S.survey.note || ''}`,
    '', '[주원이 본 메시지]', ...S.seen.map(x => `${x.w} → ${x.to}: ${x.t}`),
    '', '[전체 기록]', ...S.log
  ].join('\n');
}
function ending() {
  const two = Object.entries(D.clues).filter(([, c]) => c.two);
  const caught = S.over === 'caught';
  return `<div class="ov"><div class="card wide"><p class="kick">1단계 구간 끝</p><h1>${caught ? '주원이 눈치챘다' : '03:05, 초인종이 울렸다'}</h1>
  <p>${caught ? '주원 오빠는 언니가 집에 없다는 걸 확신했다.' : '"나 앞이야 문 열어." 문 너머에 주원 오빠가 서 있다.'}</p>
  <h3>그날 밤 주원 오빠가 본 것</h3><p class="dim">언니 메신저로 보낸 답장은 주원 오빠의 태블릿에도 그대로 떴다.${S.loggedOut ? ' 로그아웃한 뒤로는 보지 못했다.' : ''}</p>
  <ul class="seen">${S.seen.map(x => `<li><time>${x.w}</time> → ${esc(x.to)}: ${esc(x.t)}</li>`).join('') || '<li class="dim">보낸 답장이 없다.</li>'}</ul>
  <div class="stats"><div><b>${Object.keys(S.got).length}<small>/${Object.keys(D.exprs).length}</small></b>모은 말투</div><div><b>${Object.keys(S.clues).length}<small>/${Object.keys(D.clues).length}</small></b>단서</div><div><b>${two.filter(([id]) => S.clues[id] != null).length}<small>/${two.length}</small></b>'누가 보고 있다' 단서</div><div><b>${S.clues.fake != null ? '찾음' : '놓침'}</b>어긋난 말투</div></div>
  <h3>테스트 질문</h3><p>플레이 중 '들킬 뻔했다'고 느낀 순간이 있었나요?</p>
  <p>${['있었다', '없었다'].map(v => btn('felt', v, v, 'chip' + (S.survey.felt === v ? ' on' : ''))).join(' ')}</p>
  <label for="note">언제, 왜 그랬는지</label><textarea id="note" rows="3">${esc(S.survey.note)}</textarea>
  <p class="cact">${btn('copy', null, S.copied ? '복사했다' : '결과 복사', 'sm send')}${btn('restart', null, '처음부터', 'sm')}</p>
  <details><summary>전체 기록</summary><pre>${esc(S.log.join('\n'))}</pre></details></div></div>`;
}

let lastKey = '';
function render() {
  const keep = {};
  app.querySelectorAll('[data-keep]').forEach(el => { keep[el.dataset.keep] = [el.scrollTop, el.scrollLeft]; });
  app.innerHTML = top() + stage() + (!S.started ? intro() : S.over ? ending() : '');
  const tag = (sel, k) => { const el = app.querySelector(sel); if (el) el.dataset.keep = k; return el; };
  const sc = tag('.scr', 'scr'); tag('.book', 'book'); tag('.cmp.open', 'cmp');
  const key = S.phone + S.view + S.chat + (S.view === 'chat' ? S.chats[S.chat].msgs.length : '');
  app.querySelectorAll('[data-keep]').forEach(el => { const k = keep[el.dataset.keep]; if (k) { el.scrollTop = k[0]; el.scrollLeft = k[1]; } });
  if (sc && key !== lastKey && S.view === 'chat') sc.scrollTop = sc.scrollHeight;
  lastKey = key;
}

const H = window.claude?.hot;
H?.snapshot(() => S);
const boot = d => {
  S = d && d.sec && d.cap ? d : fresh();
  render();
  setInterval(tick, 1000);
};
H?.ready ? H.ready(boot) : boot(H?.data ?? {});
}
