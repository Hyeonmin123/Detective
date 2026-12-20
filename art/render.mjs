// 사용법: node render.mjs V1:light=on V1:light=off,latch=on ...
// 결과: raw/<이름>.png (320x240 원본) → post.py가 renders/에 PS1 처리본을 만든다
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

const root = path.dirname(new URL(import.meta.url).pathname);
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript' };
const srv = http.createServer((req, res) => {
  const p = path.join(root, decodeURIComponent(req.url.split('?')[0]));
  if (!p.startsWith(root) || !fs.existsSync(p)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'content-type': types[path.extname(p)] || 'application/octet-stream' });
  fs.createReadStream(p).pipe(res);
}).listen(0);
const port = srv.address().port;

fs.mkdirSync(path.join(root, 'raw'), { recursive: true });
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await browser.newPage();
page.on('pageerror', e => console.error('page error:', e.message));
page.on('console', m => { if (m.type() === 'error') console.error('console:', m.text()); });
for (const job of process.argv.slice(2)) {
  const [view, opts = ''] = job.split(':');
  const params = new URLSearchParams({ view, ...Object.fromEntries(opts.split(',').filter(Boolean).map(kv => kv.split('='))) });
  await page.goto(`http://localhost:${port}/scene/index.html?${params}`);
  await page.waitForFunction(() => window.__done, null, { timeout: 30000 });
  const data = await page.evaluate(() => window.__png);
  const name = [view, ...opts.split(',').filter(Boolean).map(kv => kv.replace('=', '-'))].join('_');
  fs.writeFileSync(path.join(root, 'raw', name + '.png'), Buffer.from(data.split(',')[1], 'base64'));
  console.log('rendered', name);
}
await browser.close();
srv.close();
