// 사용법: node export_se.mjs [장소 이름 ...]  → ../godot/se/place/ 에 이름.glb, 이름.json (빛)
// 다 내보낸 다음 python3 art/pack.py로 줄여야 게임이 읽는다 (골목 셋과 옥상 둘은 함께 내보낸다)
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');
const root = path.dirname(new URL(import.meta.url).pathname), dest = process.env.OUT || path.join(root, '..', 'godot', 'se', 'place');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.jpg': 'image/jpeg', '.woff2': 'font/woff2' };
const srv = http.createServer((req, res) => {
  const p = path.join(root, decodeURIComponent(req.url.split('?')[0]).replace(/^\/art\//, '/'));
  if (!p.startsWith(root) || !fs.existsSync(p)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'content-type': types[path.extname(p)] || 'application/octet-stream' }); fs.createReadStream(p).pipe(res);
}).listen(0);
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await browser.newPage(); let bad = 0;
page.on('pageerror', e => { bad = 1; console.error('page error:', e.message); });
page.on('console', m => { if (m.type() === 'error') { if (!/404/.test(m.text())) bad = 1; console.error(m.text()); } else if (m.type() === 'log') console.log(m.text()); });
await page.goto(`http://localhost:${srv.address().port}/scene/se/export.html?only=${process.argv.slice(2).join(',')}`);
await page.waitForFunction(() => window.__done, null, { timeout: 300000 });
const files = await page.evaluate(() => window.__out);
fs.mkdirSync(dest, { recursive: true });
for (const [name, b64] of Object.entries(files)) {
  fs.writeFileSync(path.join(dest, name), Buffer.from(b64, 'base64'));
  if (name.endsWith('.glb')) fs.writeFileSync(path.join(dest, name + '.import'), '[remap]\n\nimporter="keep"\n');      // 게임이 켜진 뒤 직접 읽는다
}
await browser.close(); srv.close(); process.exit(bad);
