// Reads coverage/lcov.info (made by `flutter test --coverage`) and writes data/coverage.json.
// Skipped when lcov.info is missing, so the last committed numbers stay. Same exclusions as tool/check_coverage.dart.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';

const root = new URL('../../', import.meta.url).pathname;
const lcov = root + 'coverage/lcov.info';
if (!existsSync(lcov)) { console.log('Coverage: no lcov.info, keeping data/coverage.json'); process.exit(0); }
const excluded = f => f.endsWith('.g.dart') || f.startsWith('lib/l10n/generated/') || ['lib/main.dart', 'lib/injection_container.dart', 'lib/features/settings/data/sample_assets.dart'].includes(f);
const files = {};
let file = '';
for (const line of readFileSync(lcov, 'utf8').split('\n')) {
  if (line.startsWith('SF:')) file = line.slice(3);
  else if (line.startsWith('DA:') && file.startsWith('lib/') && !excluded(file)) {
    const f = (files[file] ??= { hit: 0, total: 0 });
    f.total++; if (Number(line.split(',')[1]) > 0) f.hit++;
  }
}
const folders = {};
let hit = 0, total = 0;
for (const [f, v] of Object.entries(files)) {
  const d = dirname(f).split('/').slice(0, f.startsWith('lib/features/') ? 4 : 2).join('/');
  const g = (folders[d] ??= { hit: 0, total: 0 });
  g.hit += v.hit; g.total += v.total; hit += v.hit; total += v.total;
}
const date = new Date().toISOString().slice(0, 10);
writeFileSync(new URL('../data/coverage.json', import.meta.url), JSON.stringify({ date, hit, total, percent: Math.round(10000 * hit / total) / 100, folders }, null, 2) + '\n');
console.log(`Coverage: ${hit}/${total} lines`);
