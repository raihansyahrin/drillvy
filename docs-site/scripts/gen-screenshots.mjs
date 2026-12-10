// Builds the Screenshots page (EN and ID). Phone images come from the real phone
// (docs/screenshots/device, taken with adb). Tablet and landscape images are the golden PNGs of the real screens.
import { cpSync, mkdirSync, readdirSync, rmSync, writeFileSync, existsSync } from 'node:fs';
import { join } from 'node:path';

const root = new URL('../../', import.meta.url).pathname;
const pub = new URL('../public/screenshots/', import.meta.url).pathname;
const pages = new URL('../pages/', import.meta.url).pathname;
rmSync(pub, { recursive: true, force: true });
mkdirSync(join(pub, 'device'), { recursive: true });
mkdirSync(join(pub, 'golden'), { recursive: true });
cpSync(join(root, 'docs/screenshots/device'), join(pub, 'device'), { recursive: true });
const goldens = readdirSync(join(root, 'test/golden/goldens')).filter(f => /_id_.*\.png$/.test(f));
for (const f of goldens) cpSync(join(root, 'test/golden/goldens', f), join(pub, 'golden', f));

const T = {
  en: { title: 'Screenshots', description: 'Drillvy on a real phone (dark and light), landscape, tablet and small phones.',
    intro: 'Phone images come from a Samsung Galaxy A50 (SM-A507FN), taken with adb. Tablet images are also real: the same phone with its window set to a tablet size (`wm density 200`, about 864 dp wide), so the two-panel layout runs on a real device. The "golden" galleries at the end are test renders with fixed data.',
    h: { 'dark': 'Phone, dark', 'light': 'Phone, light', 'land': 'Phone, landscape', 'tabrd': 'Tablet size on the real phone, portrait, dark', 'tabrl': 'Tablet size on the real phone, portrait, light', 'tabld': 'Tablet size on the real phone, landscape, dark', 'tabll': 'Tablet size on the real phone, landscape, light', 'tabp': 'Golden render: tablet portrait (iPad Pro 11)', 'tabl': 'Golden render: tablet landscape', 'se': 'Small phone (iPhone SE size)' },
    n: { 'home-grid': 'Home, grid', 'home-list': 'Home, list', 'filter': 'Filter', 'home-online': 'Online tab', 'detail': 'Detail', 'form-top': 'Form, top', 'form-middle': 'Form, sensors', 'form-bottom': 'Form, bottom', 'settings': 'Settings' } },
  id: { title: 'Tangkapan layar', description: 'Drillvy di ponsel nyata (gelap dan terang), landscape, tablet dan ponsel kecil.',
    intro: 'Gambar ponsel berasal dari Samsung Galaxy A50 (SM-A507FN), diambil dengan adb. Gambar tablet juga nyata: ponsel yang sama dengan jendela diatur ke ukuran tablet (`wm density 200`, lebar sekitar 864 dp), jadi tata letak dua panel berjalan di perangkat nyata. Galeri "golden" di bagian akhir adalah hasil render tes dengan data tetap.',
    h: { 'dark': 'Ponsel, gelap', 'light': 'Ponsel, terang', 'land': 'Ponsel, landscape', 'tabrd': 'Ukuran tablet di ponsel nyata, potret, gelap', 'tabrl': 'Ukuran tablet di ponsel nyata, potret, terang', 'tabld': 'Ukuran tablet di ponsel nyata, landscape, gelap', 'tabll': 'Ukuran tablet di ponsel nyata, landscape, terang', 'tabp': 'Render golden: tablet potret (iPad Pro 11)', 'tabl': 'Render golden: tablet landscape', 'se': 'Ponsel kecil (ukuran iPhone SE)' },
    n: { 'home-grid': 'Home, grid', 'home-list': 'Home, daftar', 'filter': 'Filter', 'home-online': 'Tab Online', 'detail': 'Detail', 'form-top': 'Form, atas', 'form-middle': 'Form, sensor', 'form-bottom': 'Form, bawah', 'settings': 'Pengaturan' } },
};
const dev = (theme, names, n) => names.filter(k => existsSync(join(pub, 'device', `${theme}-${k}.png`))).map(k => ({ src: `/screenshots/device/${theme}-${k}.png`, alt: n[k] }));
const gold = (device, theme, names, n) => names.map(k => ({ src: `/screenshots/golden/${k}_id_${device}_${theme}.png`, alt: n[k] ?? k }));

for (const [lang, t] of Object.entries(T)) {
  const rel = lang === 'id' ? '../../../../' : '../../../';
  const sets = [
    ['dark', dev('dark', ['home-grid', 'home-list', 'filter', 'home-online', 'detail', 'form-top', 'form-middle', 'form-bottom', 'settings'], t.n)],
    ['light', dev('light', ['home-grid', 'home-list', 'filter', 'home-online', 'detail', 'form-top', 'form-middle', 'form-bottom', 'settings'], t.n)],
    ['land', [['landscape-home', 'Home'], ['landscape-online', 'Online'], ['landscape-form', 'Form']].map(([k, a]) => ({ src: `/screenshots/device/light-${k}.png`, alt: a }))],
    ['tabrd', [['home-grid', 'Home'], ['draft-form', 'Draft detail'], ['form-new', 'New activity'], ['settings', 'Settings']].map(([k, a]) => ({ src: `/screenshots/device/dark-tablet-${k}.png`, alt: a }))],
    ['tabrl', [['home-grid', 'Home, grid'], ['home-list', 'Home, list'], ['draft-form', 'Draft detail'], ['filter', 'Filter'], ['detail', 'Submitted detail'], ['form-new', 'New activity'], ['settings', 'Settings']].map(([k, a]) => ({ src: `/screenshots/device/light-tablet-${k}.png`, alt: a }))],
    ['tabld', [['home', 'Home'], ['draft-form', 'Draft detail'], ['form-new', 'New activity'], ['settings', 'Settings']].map(([k, a]) => ({ src: `/screenshots/device/dark-tabletland-${k}.png`, alt: a }))],
    ['tabll', [['home', 'Home'], ['draft-form', 'Draft detail'], ['detail', 'Submitted detail'], ['form-new', 'New activity'], ['theme-sheet', 'Theme sheet'], ['settings', 'Settings']].map(([k, a]) => ({ src: `/screenshots/device/light-tabletland-${k}.png`, alt: a }))],
    ['tabp', gold('ipad_pro_11', 'dark', ['home_list', 'home_grid', 'form_top', 'detail', 'settings'], {})],
    ['tabl', gold('tablet_landscape', 'dark', ['home_list', 'home_grid', 'form_top', 'detail', 'settings'], {})],
    ['se', gold('iphone_se', 'dark', ['home_list', 'form_top', 'detail', 'settings'], {})],
  ];
  let out = `---\ntitle: ${t.title}\ndescription: ${t.description}\n---\n\nimport ScreenshotStrip from '${rel}components/ui/ScreenshotStrip.astro';\n\n${t.intro}\n`;
  for (const [key, items] of sets) {
    const fixed = items.map(i => ({ ...i, src: i.src.replace(/\/(\w+)_id_/, '/$1_id_') }));
    out += `\n## ${t.h[key]}\n\n<ScreenshotStrip items={${JSON.stringify(fixed)}} />\n`;
  }
  const p = join(pages, lang === 'id' ? 'id/screenshots' : 'screenshots', 'index.mdx');
  writeFileSync(p, out);
}
console.log('Screenshots page written');
