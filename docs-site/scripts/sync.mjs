import siteConfig from '../src/site.config.mjs';
// Copies curated docs into Starlight. Repo docs remain the source of truth.
import { cpSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { basename, dirname, extname, join, relative, resolve } from 'node:path';

const root = new URL('../../', import.meta.url).pathname;
const out = new URL('../src/content/docs/', import.meta.url).pathname;
const pages = new URL('../pages/', import.meta.url).pathname;
const map = []; // repo docs are no longer copied: every page is written and validated in pages/
const slug = value => value.toLowerCase().replace(/&/g, ' ').replace(/[^\p{L}\p{N}]+/gu, '-').replace(/^-|-$/g, '');
const englishNames = {};
const entries = [];
for (const [section, path] of map) {
  const source = join(root, path);
  if (!existsSync(source)) { console.warn('missing:', path); continue; }
  for (const file of statSync(source).isDirectory() ? readdirSync(source).map(name => join(source, name)) : [source]) {
    if (statSync(file).isFile()) entries.push({ file, dest: join(out, section, englishNames[basename(file)] ?? basename(file)) });
  }
}

const readme = join(root, 'README.md');
const sections = [];
const anchorRoutes = new Map();
const destinations = new Map(entries.filter(entry => entry.file !== readme).map(entry => [entry.file, entry.dest]));
function rewrite(text, entry) {
  const link = url => {
    if (/^(?:[a-z][a-z\d+.-]*:|\/\/)/i.test(url)) return url;
    if (url.startsWith('#')) return entry.file === readme ? (anchorRoutes.get(url.slice(1)) ?? url) : url;
    const [path, fragment = ''] = url.split('#', 2);
    if (!path) return url;
    const target = resolve(dirname(entry.file), decodeURIComponent(path));
    const dest = destinations.get(target);
    if (!dest) return url;
    const suffix = fragment ? `#${fragment}` : '';
    if (extname(target) === '.md') return `/${relative(out, dest).replace(/\.md$/, '').toLowerCase()}/${suffix}`;
    return `${relative(dirname(entry.dest), dest).replaceAll('\\', '/')}${suffix}`;
  };
  text = text.replace(/(!?\[[^\]]*\]\()([^\s)]+)(\))/g, (_, open, url, close) => `${open}${link(url)}${close}`);
  return text.replace(/```plantuml\n([\s\S]*?)\n```/g, (_, code) => `<details><summary>Source diagram (PlantUML not rendered)</summary>\n\n\`\`\`text\n${code}\n\`\`\`\n\n</details>`);
}

rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
if (existsSync(pages)) cpSync(pages, out, { recursive: true });
for (const lang of ['en', 'id']) {
  const landing = join(out, lang === 'id' ? 'id/index.mdx' : 'index.mdx');
  if (!existsSync(landing)) continue;
  const text = readFileSync(landing, 'utf8')
    .replaceAll('__SITE_HERO_TITLE__', siteConfig.hero.title[lang])
    .replaceAll('__SITE_TAGLINE__', siteConfig.tagline[lang])
    .replaceAll('__SITE_DOWNLOAD__', lang === 'id' ? 'Unduh APK' : 'Download APK')
    .replaceAll('__SITE_BUTTON__', siteConfig.hero.primaryButton[lang])
    .replaceAll('__SITE_BUTTON_TARGET__', lang === 'id' ? `/id${siteConfig.hero.primaryButton.target}` : siteConfig.hero.primaryButton.target);
  writeFileSync(landing, text);
}
function files(dir) {
  return readdirSync(dir).flatMap(name => {
    const path = join(dir, name);
    return statSync(path).isDirectory() ? files(path) : [path];
  });
}
for (const entry of entries) {
  mkdirSync(dirname(entry.dest), { recursive: true });
  if (extname(entry.file) !== '.md') { cpSync(entry.file, entry.dest); continue; }
  let text = rewrite(entry.body ?? readFileSync(entry.file, 'utf8'), entry);
  if (!text.startsWith('---')) {
    const title = entry.title ?? text.match(/^#\s+(.+)$/m)?.[1]?.replace(/["`]/g, '') ?? basename(entry.file, '.md');
    const order = entry.order ?? Number(basename(entry.file).match(/^ADR-(\d+)/)?.[1]);
    text = `---\ntitle: ${JSON.stringify(title)}\n${Number.isFinite(order) ? `sidebar:\n  order: ${order}\n` : ''}---\n\n${text.replace(/^#\s+.+\n/, '')}`;
  }
  text = text.replace(/^---\n/, '---\nbanner:\n  content: "Copied from repo docs. May be outdated; verify against the code."\n');
  writeFileSync(entry.dest, text);
}
const allFiles = files(out);
const routes = new Set(allFiles.filter(file => ['.md', '.mdx'].includes(extname(file))).map(file => {
  const path = relative(out, file).replace(/\.mdx?$/, '').toLowerCase();
  return `/${path.replace(/\/index$/, '')}/`.replace('//', '/');
}));
const publicDir = new URL('../public/', import.meta.url).pathname;
const missing = [];
for (const file of allFiles.filter(file => ['.md', '.mdx'].includes(extname(file)))) {
  const text = readFileSync(file, 'utf8');
  for (const match of text.matchAll(/!?\[[^\]]*\]\(([^\s)]+)\)|\b(?:src|href)=["']([^"']+)["']/g)) {
    const url = match[1] ?? match[2];
    if (/^(?:[a-z][a-z\d+.-]*:|\/\/|#)/i.test(url)) continue;
    const path = decodeURIComponent(url.split('#')[0].split('?')[0]);
    if (!path) continue;
    const valid = path.startsWith('/')
      ? [path, path.replace(/^\/id(?=\/)/, '')].some(candidate => routes.has(`/${candidate.replace(/^\/|\/$/g, '').toLowerCase()}/`.replace('//', '/'))) || existsSync(join(out, path.slice(1))) || existsSync(join(publicDir, path.slice(1)))
      : existsSync(resolve(dirname(file), path));
    if (!valid) missing.push(`${relative(out, file)} -> ${url}`);
  }
}
console.log(`README sections: ${sections.length}`);
console.log(`Unresolved internal links: ${missing.length}`);
for (const item of missing) console.log(`  ${item}`);

const escapeHtml = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/\{/g, '&#123;').replace(/\}/g, '&#125;').replace(/\*/g, '&#42;').replace(/_/g, '&#95;');
const stripItem = s => s.trim().replace(/^`+|`+$/g, '').replace(/\.$/, '').replace(/^`+|`+$/g, '').trim();
const isPathLike = raw => {
  const trimmed = raw.trim().replace(/\.$/, '').trim();
  if (/^`[^`]+`$/.test(trimmed)) return true;
  const cleaned = stripItem(raw);
  return cleaned.length > 0 && !/\s/.test(cleaned);
};

function transformLines(text, isIndonesian) {
  const lines = text.split('\n');
  const outLines = [];
  let fenceChar = '';
  let fenceLen = 0;
  let transformed = 0;
  let unchanged = 0;
  let apiTransformed = 0;
  let apiUnchanged = 0;

  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    const fenceMatch = line.match(/^\s*(`{3,}|~{3,})/);
    if (fenceMatch) {
      const ch = fenceMatch[1][0];
      const len = fenceMatch[1].length;
      if (!fenceChar) {
        fenceChar = ch;
        fenceLen = len;
      } else if (ch === fenceChar && len >= fenceLen && /^\s*(`{3,}|~{3,})\s*$/.test(line)) {
        fenceChar = '';
        fenceLen = 0;
      }
      outLines.push(line);
      continue;
    }
    if (fenceChar) {
      outLines.push(line);
      continue;
    }

    const apiMatch = line.match(/^(?:\*\*API:\*\*|\*\*API\*\*:|API:)\s*(.+)$/);
    if (apiMatch) {
      const apiParts = apiMatch[1].trim().split(';').map(p => stripItem(p)).filter(Boolean);
      const parsed = apiParts.map(p => p.match(/^(GET|POST|PUT|PATCH|DELETE|HEAD|OPTIONS)\s+(\/\S*)$/i));
      if (apiParts.length > 0 && parsed.every(Boolean)) {
        const itemsHtml = parsed.map(pm => {
          const method = pm[1].toUpperCase();
          const path = escapeHtml(pm[2]);
          return `<li><span class="api-method api-method--${method.toLowerCase()}">${method}</span><code>${path}</code></li>`;
        }).join('\n');
        const block = [
          `<div class="api-list">`,
          `<div class="api-list-title">API</div>`,
          `<ul class="api-list-items">`,
          itemsHtml,
          `</ul>`,
          `</div>`,
        ].join('\n');
        if (outLines.length > 0 && outLines[outLines.length - 1].trim() !== '') outLines.push('');
        outLines.push(block);
        if (i + 1 < lines.length && lines[i + 1].trim() !== '') outLines.push('');
        apiTransformed++;
        continue;
      }
      apiUnchanged++;
      outLines.push(line);
      continue;
    }

    const m = line.match(/^(Source|Sources|Sumber)\s*:\s*(.+)$/);
    if (!m) {
      outLines.push(line);
      continue;
    }

    const prefix = m[1];
    const payload = m[2].trim();
    let rawParts;
    if (payload.includes(';')) {
      rawParts = payload.split(';');
    } else if (payload.includes(', ')) {
      const commaParts = payload.split(', ');
      rawParts = commaParts.every(isPathLike) ? commaParts : [payload];
    } else {
      rawParts = [payload];
    }

    const nonEmptyParts = rawParts.map(p => p.trim()).filter(Boolean);
    const items = nonEmptyParts.map(stripItem).filter(Boolean);
    if (!items.length) {
      unchanged++;
      outLines.push(line);
      continue;
    }

    const label = prefix === 'Sumber' ? 'Sumber' : 'Source';
    const countText = items.length > 1 ? `${items.length} ${prefix === 'Sumber' || isIndonesian ? 'berkas' : 'files'}` : '';
    const chipsHtml = items.map(item => `<code>${escapeHtml(item)}</code>`).join('');
    const countHtml = countText ? `<span class="source-count">${countText}</span>` : '';
    const listHtml = items.map(item => `<li><code>${escapeHtml(item)}</code></li>`).join('');
    const block = [
      `<details class="source-line">`,
      `<summary><span class="source-label">${label}</span><span class="source-chips">${chipsHtml}</span>${countHtml}</summary>`,
      `<ul>${listHtml}</ul>`,
      `</details>`,
    ].join('\n');

    if (outLines.length > 0 && outLines[outLines.length - 1].trim() !== '') outLines.push('');
    outLines.push(block);
    if (i + 1 < lines.length && lines[i + 1].trim() !== '') outLines.push('');
    transformed++;
  }

  return { text: outLines.join('\n'), transformed, unchanged, apiTransformed, apiUnchanged };
}

let transformedFiles = 0;
let unchangedLines = 0;
let apiTransformedFiles = 0;
let apiUnchangedLines = 0;
for (const file of allFiles) {
  if (!['.md', '.mdx'].includes(extname(file))) continue;
  const rel = relative(out, file).replaceAll('\\', '/');
  if (rel.startsWith('releases/')) continue;
  const original = readFileSync(file, 'utf8');
  const res = transformLines(original, rel.startsWith('id/'));
  unchangedLines += res.unchanged;
  apiUnchangedLines += res.apiUnchanged;
  if ((res.transformed > 0 || res.apiTransformed > 0) && res.text !== original) {
    writeFileSync(file, res.text);
    if (res.transformed > 0) transformedFiles++;
    if (res.apiTransformed > 0) apiTransformedFiles++;
  }
}
console.log(`Source lines transformed in ${transformedFiles} files (${unchangedLines} left unchanged)`);
console.log(`API lines transformed in ${apiTransformedFiles} files (${apiUnchangedLines} left unchanged)`);
console.log('synced');
if (siteConfig.repo.releases.enabled) await import('./releases.mjs');
