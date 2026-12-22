// 윈도우 실행 파일 틀에 아이콘과 이름을 넣는다: node exe_icon.mjs 틀.exe 아이콘.ico 나갈.exe
import fs from 'node:fs';
import * as RE from 'resedit';
const [, , src, ico, out] = process.argv;
const exe = RE.NtExecutable.from(fs.readFileSync(src));
const res = RE.NtExecutableResource.from(exe);
const groups = RE.Resource.IconGroupEntry.fromEntries(res.entries);
const icons = RE.Data.IconFile.from(fs.readFileSync(ico)).icons.map((i) => i.data);
for (const g of groups.length ? groups : [{ id: 1, lang: 1033 }])
  RE.Resource.IconGroupEntry.replaceIconsForResource(res.entries, g.id, g.lang, icons);
const old = RE.Resource.VersionInfo.fromEntries(res.entries);
const vi = old[0] ?? RE.Resource.VersionInfo.createEmpty();
const lang = vi.getAllLanguagesForStringValues()[0] ?? { lang: 1042, codepage: 1200 };
vi.setStringValues(lang, { ProductName: '1', FileDescription: '1', InternalName: '1', OriginalFilename: '1.exe', CompanyName: '', LegalCopyright: '' });
vi.setFileVersion(0, 1, 0, 0, lang.lang);
vi.setProductVersion(0, 1, 0, 0, lang.lang);
vi.outputToResourceEntries(res.entries);
res.outputResource(exe);
fs.writeFileSync(out, Buffer.from(exe.generate()));
