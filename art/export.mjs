// 사용법: node export.mjs  → ../godot/assets/ 에 room.glb, street_*.glb, drawer.glb, lights.json, tex/*.png
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

const root = path.dirname(new URL(import.meta.url).pathname);
const dest = path.join(root, '..', 'godot', 'assets');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript' };
const srv = http.createServer((req, res) => {
  const p = path.join(root, decodeURIComponent(req.url.split('?')[0]));
  if (!p.startsWith(root) || !fs.existsSync(p)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'content-type': types[path.extname(p)] || 'application/octet-stream' });
  fs.createReadStream(p).pipe(res);
}).listen(0);
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await browser.newPage();
page.on('pageerror', e => console.error('page error:', e.message));
page.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') console.error('console:', m.text()); });
await page.goto(`http://localhost:${srv.address().port}/scene/export.html`);
await page.waitForFunction(() => window.__done, null, { timeout: 300000 });
const files = await page.evaluate(() => window.__out.files);
for (const [name, b64] of Object.entries(files)) {
  const p = path.join(dest, name);
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, Buffer.from(b64, 'base64'));
  console.log('wrote', name, fs.statSync(p).size);
}
await browser.close();
srv.close();
