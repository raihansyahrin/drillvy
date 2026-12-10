import siteConfig from '../src/site.config.mjs';
// Builds /releases/ and /id/releases/ from git tags and conventional commits (live mode)
// or from data/releases.snapshot.json when built standalone without the parent app repo.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';

const siteRoot = new URL('../', import.meta.url).pathname;
const defaultAppRoot = resolve(siteRoot, siteConfig.repo.appRepoPath);
const snapshotPath = join(siteRoot, 'data', 'releases.snapshot.json');
const outEn = join(siteRoot, 'src', 'content', 'docs', 'releases');
const outId = join(siteRoot, 'src', 'content', 'docs', 'id', 'releases');

const repoArgIdx = process.argv.indexOf('--repo');
const explicitRepo = repoArgIdx !== -1 ? process.argv[repoArgIdx + 1] : null;
if (repoArgIdx !== -1 && !explicitRepo) {
  console.error('releases: --repo requires a path argument');
  process.exit(1);
}
if (!siteConfig.repo.releases.enabled && !explicitRepo) process.exit(0);
const appRoot = explicitRepo ? resolve(explicitRepo) : defaultAppRoot;
const hasAppRepo = existsSync(join(appRoot, 'pubspec.yaml')) && existsSync(join(appRoot, '.git'));

if (explicitRepo && !hasAppRepo) {
  console.error(`releases: --repo path "${appRoot}" must contain pubspec.yaml and .git`);
  process.exit(1);
}

const SHOW = {
  feat: 'New',
  fix: 'Fixes',
  perf: 'Improvements',
  refactor: 'Improvements',
  content: 'Improvements',
  style: 'Improvements',
};
const ORDER = ['New', 'Fixes', 'Improvements'];
const CAP = 30;

const NOISE_PATTERNS = [
  /^chore\(ci\):\s*bump build number\b/i,
  /^chore:\s*bump build number\b/i,
  /^chore\(release\):\s*bump\b/i,
  /^chore:\s*bump version\b/i,
];

const isNoise = (subject) =>
  subject === 'dev' || NOISE_PATTERNS.some((re) => re.test(subject));

const SENSITIVE_SUBJECT_PATTERNS = [
  /allowlist/i,
  /whitelist/i,
  /bypass/i,
  /backdoor/i,
  /overrid/i,
  /force[_\s-]?premium/i,
  /\bmaster\b/i,
  /\badmin\w*\b/i,
  /secret/i,
  /password/i,
  /credential/i,
  /token[_\s-]?value/i,
  /api[_\s-]?key/i,
  /hardcod/i,
  /debug[_\s-]?flag/i,
  /tester/i,
  /\b(?:raw|payload|stale token|refresh token|token refresh|dev endpoints?|sign(?:ing)? the .*archive|pipeline id)\b/i,
];

const isDeniedSubject = (subject) =>
  SENSITIVE_SUBJECT_PATTERNS.some((re) => re.test(subject));

const sanitizeSubject = (text) =>
  text
    .replace(/[a-zA-Z][a-zA-Z\d+.-]*:\/\/[^\s/@]+@[^\s]+/g, '[redacted-url]')
    .replace(/[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/g, '[redacted-email]')
    .replace(/\b[0-9a-fA-F]{13,}\b/g, '[redacted-hash]');

const escHtml = (s) =>
  s
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');

const capitalize = (s) => (s ? s[0].toUpperCase() + s.slice(1) : s);

function buildSnapshotFromAppRepo(repoDir) {
  const git = (...a) =>
    execFileSync('git', a, { cwd: repoDir, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 }).trim();

  const resolveAnchor = (tag) => {
    const ver = tag.replace(/^v/, '');
    const found = git('log', '--reverse', '--format=%H', `-Sversion: ${ver}`, '--', 'pubspec.yaml')
      .split('\n')
      .filter(Boolean)[0];
    const anchor = found || git('rev-list', '-n', '1', tag);
    const [ctStr, date] = git('log', '-1', '--format=%ct\t%as', anchor).split('\t');
    return { tag, anchor, shortAnchor: anchor.slice(0, 8), ct: Number(ctStr), date };
  };

  const groupCommits = (commits) => {
    const groups = { New: [], Fixes: [], Improvements: [] };
    let other = 0;
    for (const c of commits) {
      if (isDeniedSubject(c.subject)) {
        other++;
        continue;
      }
      const m = c.subject.match(/^(\w+)(?:\(([^)]+)\))?!?:\s+(.+)$/);
      const group = m && SHOW[m[1].toLowerCase()];
      if (!group) {
        other++;
        continue;
      }
      groups[group].push({
        scope: m[2] ? m[2].trim() : '',
        text: capitalize(sanitizeSubject(m[3].trim())),
        hash: c.short,
      });
    }
    return { groups, other };
  };

  const tags = git('tag', '--list', 'v*').split('\n').filter(Boolean);
  const resolved = tags.map(resolveAnchor).sort((a, b) => b.ct - a.ct);

  const rawCommits = git('log', '--no-merges', '--format=%H\t%h\t%ct\t%s', 'HEAD')
    .split('\n')
    .filter(Boolean)
    .map((line) => {
      const [hash, short, ctStr, ...rest] = line.split('\t');
      return { hash, short, ct: Number(ctStr), subject: rest.join('\t').trim() };
    })
    .filter((c) => !isNoise(c.subject));

  const version = readFileSync(join(repoDir, 'pubspec.yaml'), 'utf8').match(/^version:\s*(\S+)/m)?.[1] ?? 'unknown';
  const branch = git('rev-parse', '--abbrev-ref', 'HEAD');
  const sourceCommit = git('rev-parse', '--short', 'HEAD');
  const generatedAt = new Date().toISOString().slice(0, 10);
  const latestDate = resolved[0]?.date ?? 'unknown';

  const unreleasedCommits = resolved.length
    ? rawCommits.filter((c) => c.ct > resolved[0].ct)
    : rawCommits;
  const unreleased = groupCommits(unreleasedCommits);

  const releases = resolved.map((rel, i) => {
    const prev = resolved[i + 1];
    const isFirstTag = i === resolved.length - 1;
    const slice = isFirstTag
      ? []
      : rawCommits.filter((c) => c.ct > prev.ct && c.ct <= rel.ct);
    const grouped = groupCommits(slice);
    return {
      tag: rel.tag,
      anchor: rel.shortAnchor,
      date: rel.date,
      isFirstTag,
      groups: grouped.groups,
      other: grouped.other,
    };
  });

  return {
    generatedAt,
    sourceCommit,
    version,
    branch,
    latestDate,
    unreleased,
    releases,
  };
}

const I18N = {
  en: {
    title: 'Releases',
    description: `Version history of ${siteConfig.name}, generated from git tags.`,
    groups: { New: 'New', Fixes: 'Fixes', Improvements: 'Improvements' },
    unreleasedHeading: (branch) => `Unreleased on ${branch}`,
    unreleasedMaint: (branch, n) =>
      ` Unreleased on \`${branch}\`: ${n} maintenance ${n === 1 ? 'commit' : 'commits'} not listed.`,
    intro: (version, latestDate, maintNote) =>
      `Current version \`${version}\` (latest tag ${latestDate}). Versions follow \`x.y.z+build\` with \`vX.Y.Z+build\` tags on \`main\`; see [Versioning and branches](/reference/versioning-and-branches/). Each release lists the commits made after the previous version bump in \`pubspec.yaml\`, up to its own version bump.${maintNote}`,
    firstTag: '_First tagged release._',
    andMore: (n) => `- and ${n} more`,
    maintRelease: (n) => `_Maintenance release: ${n} internal ${n === 1 ? 'commit' : 'commits'}._`,
    maintHidden: (n) => `_${n} maintenance ${n === 1 ? 'commit' : 'commits'} not listed._`,
  },
  id: {
    title: 'Rilis',
    description: `Riwayat versi ${siteConfig.name}, dibuat dari tag git.`,
    groups: { New: 'Baru', Fixes: 'Perbaikan', Improvements: 'Peningkatan' },
    unreleasedHeading: (branch) => `Belum dirilis di ${branch}`,
    unreleasedMaint: (branch, n) =>
      ` Belum dirilis di \`${branch}\`: ${n} commit pemeliharaan tidak ditampilkan.`,
    intro: (version, latestDate, maintNote) =>
      `Versi saat ini \`${version}\` (tag terbaru ${latestDate}). Versi mengikuti \`x.y.z+build\` dengan tag \`vX.Y.Z+build\` di \`main\`; lihat [Versi dan cabang](/id/reference/versioning-and-branches/). Setiap rilis memuat commit yang dibuat setelah pembaruan versi sebelumnya di \`pubspec.yaml\`, hingga pembaruan versinya sendiri.${maintNote}`,
    firstTag: '_Rilis bertag pertama._',
    andMore: (n) => `- dan ${n} lainnya`,
    maintRelease: (n) => `_Rilis pemeliharaan: ${n} commit internal._`,
    maintHidden: (n) => `_${n} commit pemeliharaan tidak ditampilkan._`,
  },
};

function userFacingCount(groups) {
  return ORDER.reduce((sum, g) => sum + groups[g].length, 0);
}

function renderSections({ groups, other }, isFirstTag, t) {
  if (isFirstTag) return t.firstTag;
  const parts = [];
  for (const g of ORDER) {
    const items = groups[g];
    if (!items.length) continue;

    const lines = items.slice(0, CAP).map((item) => {
      const prefix = item.scope ? `<span class="rel-scope">${escHtml(item.scope)}:</span> ` : '';
      return `- ${prefix}${escHtml(item.text)} <code class="rel-hash">${escHtml(item.hash)}</code>`;
    });
    if (items.length > CAP) {
      lines.push(t.andMore(items.length - CAP));
    }
    parts.push(`### ${t.groups[g]}\n\n${lines.join('\n')}`);
  }
  if (!parts.length) {
    return t.maintRelease(other);
  }
  if (other > 0) {
    parts.push(t.maintHidden(other));
  }
  return parts.join('\n\n');
}

function renderMarkdown(snapshot, lang) {
  const t = I18N[lang];
  const unreleasedUserFacing = userFacingCount(snapshot.unreleased.groups) > 0;
  const maintNote =
    !unreleasedUserFacing && snapshot.unreleased.other > 0
      ? t.unreleasedMaint(snapshot.branch, snapshot.unreleased.other)
      : '';

  let md = `---
title: ${t.title}
description: ${t.description}
---

${t.intro(snapshot.version, snapshot.latestDate, maintNote)}
`;

  if (unreleasedUserFacing) {
    md += `\n## ${t.unreleasedHeading(snapshot.branch)}\n\n${renderSections(snapshot.unreleased, false, t)}\n`;
  }

  snapshot.releases.forEach((rel, i) => {
    const body = renderSections({ groups: rel.groups, other: rel.other }, rel.isFirstTag, t);
    if (i > 0) md += `\n---\n`;
    if (i === 0) {
      md += `\n## ${rel.tag}\n\n<p class="rel-date">${escHtml(rel.date)}</p>\n\n${body}\n`;
    } else {
      md += `\n## ${rel.tag}\n\n<details class="rel-older">\n<summary>${escHtml(rel.tag)} - ${escHtml(rel.date)}</summary>\n\n${body}\n\n</details>\n`;
    }
  });

  return md;
}

let snapshot;
if (hasAppRepo) {
  snapshot = buildSnapshotFromAppRepo(appRoot);
  mkdirSync(join(siteRoot, 'data'), { recursive: true });
  writeFileSync(snapshotPath, `${JSON.stringify(snapshot, null, 2)}\n`);
  console.log(`releases: ${snapshot.releases.length} tags (snapshot updated from ${snapshot.sourceCommit})`);
} else {
  if (!existsSync(snapshotPath)) {
    console.error(`releases: missing snapshot at ${snapshotPath}. Run inside the app repo or via "npm run releases:refresh -- <path-to-app-repo>" to generate it.`);
    process.exit(1);
  }
  snapshot = JSON.parse(readFileSync(snapshotPath, 'utf8'));
  console.log(`releases: snapshot (generated ${snapshot.generatedAt} from ${snapshot.sourceCommit})`);
}

mkdirSync(outEn, { recursive: true });
mkdirSync(outId, { recursive: true });
writeFileSync(join(outEn, 'index.md'), renderMarkdown(snapshot, 'en'));
writeFileSync(join(outId, 'index.md'), renderMarkdown(snapshot, 'id'));
