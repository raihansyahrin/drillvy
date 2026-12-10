// Builds the "Project structure" and "Test reference" pages (EN and ID) from the real repo files.
// Folder and file notes: scripts/file-notes.mjs. Test lines come from the real test names.
import { existsSync, readdirSync, readFileSync, statSync, writeFileSync, mkdirSync } from 'node:fs';
import { join, dirname, basename } from 'node:path';
import { fileNotes, folderNotes, stackNotes, testFolderNotes } from './file-notes.mjs';

const root = new URL('../../', import.meta.url).pathname;
const pages = new URL('../pages/', import.meta.url).pathname;
const walk = (dir, ok) => readdirSync(join(root, dir)).sort().flatMap(n => {
  const rel = `${dir}/${n}`;
  return statSync(join(root, rel)).isDirectory() ? walk(rel, ok) : ok(rel) ? [rel] : [];
});
const libFiles = walk('lib', f => f.endsWith('.dart') && !f.includes('/generated/'));
const testFiles = [...walk('test', f => f.endsWith('_test.dart')), ...walk('integration_test', f => f.endsWith('_test.dart'))];
const allLib = libFiles.map(f => [f, readFileSync(join(root, f), 'utf8')]);
const missing = libFiles.filter(f => !fileNotes[f]);
if (missing.length) { console.error('No note for:', missing.join(', ')); process.exit(1); }

const usedBy = f => {
  const name = basename(f);
  const users = allLib.filter(([p, t]) => p !== f && new RegExp(`import\\s+['"][^'"]*${name.replace('.', '\\.')}['"]`).test(t)).map(([p]) => basename(p, '.dart'));
  return users.length ? users.slice(0, 3).map(u => `\`${u}\``).join(', ') + (users.length > 3 ? ` +${users.length - 3}` : '') : '-';
};
const esc = s => s.split('`').map((part, k) => k % 2 ? part : part.replace(/\|/g, '\\|').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/\{/g, '&#123;').replace(/\}/g, '&#125;')).join('`').replace(/(`[^`]*)\|([^`]*`)/g, '$1\\|$2');
const testCases = f => {
  const t = readFileSync(join(root, f), 'utf8');
  return [...t.matchAll(/\b(?:test|testWidgets|testGoldens)\(\s*(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)")/g)].map(m => (m[1] ?? m[2]).replace(/\\'/g, "'").replace(/\$\{?[\w.]+\}?/g, '…'));
};
const tr = {
  en: { fileCol: 'File', doesCol: 'What it does', usedCol: 'Used by', checks: 'What it checks', count: 'Cases',
    ps: { title: 'Project structure and file reference', description: 'Every folder and file in lib/ with one line on what it does and who uses it.',
      intro: 'This page is built from the real files by `docs-site/scripts/gen-reference.mjs`. The build fails if a file has no note.' },
    tr: { title: 'Test reference', description: 'How the tests are grouped, how to run each kind, and what each test file guards.',
      intro: 'The case names below are read from the test files, so they match the code.',
      kinds: [
        ['Unit', 'Plain Dart logic: models, cubits, helpers, services.', '`flutter test test/core test/features`'],
        ['Widget', 'One widget or screen in a test harness. Checks what the user sees and taps.', '`flutter test test/features`'],
        ['Golden', 'Screenshot compare of real screens at phone and tablet sizes (`test/golden`).', '`flutter test test/golden`; update with `tool/update_goldens.sh`'],
        ['Screen size matrix', 'Every screen at 364 phone, tablet and landscape sizes (`screen_size_matrix_test`). Catches overflow.', '`flutter test test/features/drilling/ui`'],
        ['Integration', 'Full flow on a real device (`integration_test/app_flow_test.dart`).', '`flutter test integration_test/app_flow_test.dart -d DEVICE_ID`'],
        ['Performance', 'Frame time on Home and the form (`integration_test/perf_scroll_test.dart`).', '`flutter drive --profile -d DEVICE_ID --driver=test_driver/perf_driver.dart --target=integration_test/perf_scroll_test.dart`'],
      ], run: 'How to run', kind: 'Kind', what: 'What it covers', cmd: 'Command', all: 'All tests', allCmd: '`flutter test` (all), `bash tool/verify.sh` (analyze, tests, coverage, secret scan)' } },
  id: { fileCol: 'Berkas', doesCol: 'Fungsi', usedCol: 'Dipakai oleh', checks: 'Yang diperiksa', count: 'Kasus',
    ps: { title: 'Struktur proyek dan referensi berkas', description: 'Setiap folder dan berkas di lib/ dengan satu baris fungsi dan pemakainya.',
      intro: 'Halaman ini dibuat dari berkas nyata oleh `docs-site/scripts/gen-reference.mjs`. Build gagal kalau ada berkas tanpa catatan.' },
    tr: { title: 'Referensi tes', description: 'Cara tes dikelompokkan, cara menjalankan tiap jenis, dan apa yang dijaga tiap berkas tes.',
      intro: 'Nama kasus di bawah dibaca dari berkas tes, jadi sama dengan kode.',
      kinds: [
        ['Unit', 'Logika Dart murni: model, cubit, helper, layanan.', '`flutter test test/core test/features`'],
        ['Widget', 'Satu widget atau layar di wadah tes. Memeriksa yang dilihat dan diketuk pengguna.', '`flutter test test/features`'],
        ['Golden', 'Bandingkan screenshot layar asli di ukuran ponsel dan tablet (`test/golden`).', '`flutter test test/golden`; perbarui dengan `tool/update_goldens.sh`'],
        ['Matriks ukuran layar', 'Setiap layar di 364 ukuran ponsel, tablet dan landscape (`screen_size_matrix_test`). Menangkap overflow.', '`flutter test test/features/drilling/ui`'],
        ['Integrasi', 'Alur penuh di perangkat nyata (`integration_test/app_flow_test.dart`).', '`flutter test integration_test/app_flow_test.dart -d DEVICE_ID`'],
        ['Performa', 'Waktu frame di Home dan form (`integration_test/perf_scroll_test.dart`).', '`flutter drive --profile -d DEVICE_ID --driver=test_driver/perf_driver.dart --target=integration_test/perf_scroll_test.dart`'],
      ], run: 'Cara menjalankan', kind: 'Jenis', what: 'Yang dicakup', cmd: 'Perintah', all: 'Semua tes', allCmd: '`flutter test` (semua), `bash tool/verify.sh` (analyze, tes, coverage, pindai rahasia)' } },
};
const note = (map, k, i) => map[k]?.[i] ?? '';

function structure(lang) {
  const i = lang === 'en' ? 0 : 1, t = tr[lang], out = [`---\ntitle: ${t.ps.title}\ndescription: ${t.ps.description}\n---\n\n${t.ps.intro}\n`];
  const dirs = [...new Set(libFiles.map(dirname))].sort();
  for (const d of dirs) {
    out.push(`\n## \`${d}/\`\n\n${note(folderNotes, d, i)}\n\n| ${t.fileCol} | ${t.doesCol} | ${t.usedCol} |\n| --- | --- | --- |`);
    for (const f of libFiles.filter(f => dirname(f) === d)) out.push(`| \`${basename(f)}\` | ${esc(note(fileNotes, f, i))} | ${usedBy(f)} |`);
  }
  return out.join('\n') + '\n';
}
function tests(lang) {
  const i = lang === 'en' ? 0 : 1, t = tr[lang].tr, h = tr[lang];
  const out = [`---\ntitle: ${t.title}\ndescription: ${t.description}\n---\n\n${t.intro}\n\n## ${t.run}\n\n| ${t.kind} | ${t.what} | ${t.cmd} |\n| --- | --- | --- |`];
  for (const [a, b, c] of t.kinds) out.push(`| ${a} | ${b} | ${c} |`);
  out.push(`| ${t.all} | | ${t.allCmd} |`);
  const cov = JSON.parse(readFileSync(new URL('../data/coverage.json', import.meta.url), 'utf8'));
  const pass = cov.hit === cov.total;
  const c = lang === 'en'
    ? { h: 'Coverage', p: `Line coverage of \`lib/\` is **${cov.percent}%** (${cov.hit} of ${cov.total} lines, measured ${cov.date}). Generated code, \`main.dart\`, \`injection_container.dart\` and \`sample_assets.dart\` are not counted. The check \`dart run tool/check_coverage.dart coverage/lcov.info\` demands no uncovered line, ${pass ? 'and it passes. Lines that cannot run by design (the drift table DSL and one dead painter branch) carry a \`coverage:ignore\` comment.' : 'so it does not pass yet. The lines below are the gap.'}`, a: 'Folder', b: 'Lines covered', d: 'Percent' }
    : { h: 'Coverage', p: `Coverage baris \`lib/\` adalah **${cov.percent}%** (${cov.hit} dari ${cov.total} baris, diukur ${cov.date}). Kode hasil generate, \`main.dart\`, \`injection_container.dart\` dan \`sample_assets.dart\` tidak dihitung. Pemeriksaan \`dart run tool/check_coverage.dart coverage/lcov.info\` menuntut nol baris tak tercakup, ${pass ? 'dan lulus. Baris yang memang tidak bisa jalan (DSL tabel drift dan satu cabang painter mati) diberi komentar \`coverage:ignore\`.' : 'jadi belum lulus. Selisih ada di tabel berikut.'}`, a: 'Folder', b: 'Baris tercakup', d: 'Persen' };
  out.push(`\n## ${c.h}\n\n${c.p}\n\n| ${c.a} | ${c.b} | ${c.d} |\n| --- | --- | --- |`);
  for (const [k, v] of Object.entries(cov.folders).sort()) out.push(`| \`${k}/\` | ${v.hit} / ${v.total} | ${(100 * v.hit / v.total).toFixed(1)}% |`);
  const groups = [...new Set(testFiles.map(f => f.split('/').slice(0, f.startsWith('test/') ? 2 : 1).join('/')))].sort();
  for (const g of groups) {
    const files = testFiles.filter(f => f === g || f.startsWith(g + '/'));
    out.push(`\n## \`${g}/\`\n\n${note(testFolderNotes, g, i)}\n\n| ${h.fileCol} | ${h.checks} | ${h.count} |\n| --- | --- | --- |`);
    for (const f of files) {
      const c = testCases(f);
      const sample = c.slice(0, 3).map(s => esc(s)).join('; ') + (c.length > 3 ? '; …' : '');
      out.push(`| \`${f.slice(g.length + 1) || basename(f)}\` | ${sample || '-'} | ${c.length} |`);
    }
  }
  return out.join('\n') + '\n';
}
function stack(lang) {
  const i = lang === 'en' ? 0 : 2;
  const pub = readFileSync(join(root, 'pubspec.yaml'), 'utf8');
  const rows = [];
  let section = '';
  for (const line of pub.split('\n')) {
    if (/^(dependencies|dev_dependencies):/.test(line)) { section = line.replace(':', ''); continue; }
    if (/^\S/.test(line)) { section = ''; continue; }
    const m = line.match(/^  (\w+):\s*(.*)$/);
    if (!section || !m) continue;
    rows.push({ name: m[1], version: m[2] || 'SDK', dev: section === 'dev_dependencies' });
  }
  const missing = rows.filter(r => !stackNotes[r.name]);
  if (missing.length) { console.error('No stack note for:', missing.map(r => r.name).join(', ')); process.exit(1); }
  const en = lang === 'en';
  const t = en
    ? { title: 'Tech stack', description: 'Every package, what it does, why Drillvy needs it, and what was rejected.', intro: 'The versions are read from `pubspec.yaml` and are pinned exactly. Package choices come from the package audit in `docs/riset/`; where the code later changed (get_it), the ADR says so.', cols: ['Package', 'Version', 'What it does', 'Why we need it', 'Rejected instead'], app: 'App packages', dev: 'Development and test packages', no: 'Packages we chose not to use', nolist: [['google_fonts', 'Downloads fonts at run time and fails offline. Fonts are bundled as assets.'], ['sizer, flutter_screenutil', 'Scaling by screen width breaks the 200% text size support.'], ['Firebase, Supabase', 'No server yet. The app makes no network call (ADR-011, ADR-015).']] }
    : { title: 'Stack teknologi', description: 'Setiap paket, fungsinya, mengapa Drillvy membutuhkannya, dan apa yang ditolak.', intro: 'Versi dibaca dari `pubspec.yaml` dan dikunci tepat. Pilihan paket berasal dari audit paket di `docs/riset/`; bila kode berubah kemudian (get_it), ADR menjelaskannya.', cols: ['Paket', 'Versi', 'Fungsi', 'Mengapa dibutuhkan', 'Alternatif yang ditolak'], app: 'Paket aplikasi', dev: 'Paket pengembangan dan tes', no: 'Paket yang sengaja tidak dipakai', nolist: [['google_fonts', 'Mengunduh font saat berjalan dan gagal saat offline. Font dibundel sebagai aset.'], ['sizer, flutter_screenutil', 'Penskalaan menurut lebar layar merusak dukungan ukuran teks 200%.'], ['Firebase, Supabase', 'Belum ada server. Aplikasi tidak memanggil jaringan (ADR-011, ADR-015).']] };
  const table = list => [`| ${t.cols.join(' | ')} |`, '| --- | --- | --- | --- | --- |', ...list.map(r => { const n = stackNotes[r.name]; return `| \`${r.name}\` | ${r.version} | ${esc(n[i])} | ${esc(n[i + 1])} | ${esc(i === 0 ? n[4] : n[4])} |`; })].join('\n');
  return `---\ntitle: ${t.title}\ndescription: ${t.description}\n---\n\n${t.intro}\n\n## ${t.app}\n\n${table(rows.filter(r => !r.dev))}\n\n## ${t.dev}\n\n${table(rows.filter(r => r.dev))}\n\n## ${t.no}\n\n${t.nolist.map(([a, b]) => `- \`${a}\`: ${b}`).join('\n')}\n\n${en ? 'Source' : 'Sumber'}: \`pubspec.yaml\`; \`docs/riset/2026-12-08-audit-paket.md\`; ADR-018\n`;
}
for (const [lang, base] of [['en', ''], ['id', 'id/']]) {
  const q = join(pages, base, 'tech-stack', 'index.mdx');
  mkdirSync(dirname(q), { recursive: true });
  writeFileSync(q, stack(lang));
  for (const [slug, body] of [['project-structure', structure(lang)], ['test-reference', tests(lang)]]) {
    const p = join(pages, base, slug, 'index.mdx');
    mkdirSync(dirname(p), { recursive: true });
    writeFileSync(p, body);
  }
}
console.log(`Reference pages: ${libFiles.length} lib files, ${testFiles.length} test files`);
