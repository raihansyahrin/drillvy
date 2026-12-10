// Security scanner for public documentation builds.
// Runs gitleaks (when available) with .gitleaks.toml and built-in pattern checks on source and dist/.
import { spawnSync } from 'node:child_process';
import siteConfig from '../src/site.config.mjs';
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { extname, join, relative } from 'node:path';

const siteRoot = new URL('../', import.meta.url).pathname;
const configPath = join(siteRoot, '.gitleaks.toml');

const TEXT_EXTENSIONS = new Set([
  '.md', '.mdx', '.mjs', '.js', '.ts', '.astro', '.css',
  '.json', '.html', '.svg', '.txt', '.xml', '.yaml', '.yml',
]);

const SKIP_DIRS = new Set(['node_modules', '.astro', '.verify', 'src/content']);

function walkTextFiles(dir, { isDist = false } = {}) {
  if (!existsSync(dir)) return [];
  const results = [];
  for (const entry of readdirSync(dir)) {
    const full = join(dir, entry);
    const rel = relative(siteRoot, full).replaceAll('\\', '/');
    if (SKIP_DIRS.has(rel) || SKIP_DIRS.has(entry)) continue;
    const st = statSync(full);
    if (st.isDirectory()) {
      results.push(...walkTextFiles(full, { isDist }));
    } else if (st.isFile()) {
      if (TEXT_EXTENSIONS.has(extname(entry).toLowerCase())) {
        results.push({ full, rel });
      }
    }
  }
  return results;
}

const SOURCE_RULES = [
  {
    id: 'firebase-app-id',
    re: /1:[0-9]{8,}:(?:ios|android|web):[0-9a-fA-F]{16,}/g,
  },
  {
    id: 'firebase-project-number',
    re: /\bproject[^0-9\n]{0,30}[0-9]{10,14}\b/gi,
  },
  {
    id: 'google-api-key',
    re: /AIza[0-9A-Za-z_-]{35}/g,
  },
  {
    id: 'google-oauth-client-id',
    re: /(?:[0-9]{8,}-[a-z0-9]+\.apps\.googleusercontent\.com|com\.googleusercontent\.apps\.[0-9]{8,}-[a-z0-9]+)/g,
  },
  {
    id: 'admob-unit-id',
    re: /ca-app-pub-[0-9]{16}[~/][0-9]{10}/g,
  },
  {
    id: 'ipv4-address',
    re: /\b(?:(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\b/g,
    allow: (m) => m === '127.0.0.1' || m === '0.0.0.0' || m === '10.0.2.2',
  },
  {
    id: 'email-address',
    re: /[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/g,
    allow: (m) => /@(?:2x|3x)\.(?:png|jpe?g|webp|svg)$/i.test(m),
  },
  {
    id: 'git-ssh-url',
    re: /git@[a-zA-Z0-9._-]+:[a-zA-Z0-9._/-]+/g,
  },
  {
    id: 'private-repo-org-url',
    re: new RegExp(siteConfig.repo.privateRepoPattern || 'gitlab\\.com\\/[^/]+\\/', 'gi'),
  },
  {
    id: 'jwt-token',
    re: /eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}/g,
  },
  {
    id: 'private-key-header',
    re: /-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----/g,
  },
  {
    id: 'long-hex-secret',
    re: /\b[0-9a-fA-F]{32,}\b/g,
  },
  {
    id: 'base64-blob',
    re: /(?<![A-Za-z0-9_./-])(?=[A-Za-z0-9+/]{41,}={0,2}\b)(?=[A-Za-z0-9+/]*[+=])[A-Za-z0-9+/]{41,}={0,2}(?![A-Za-z0-9_./-])/g,
  },
  {
    id: 'signing-file-path',
    re: /(?:\/?[A-Za-z0-9_.-]+\/)+[A-Za-z0-9_.-]+\.(?:p12|p8|jks|keystore|mobileprovision)\b/gi,
    allow: (m) => m === 'android/app/upload-keystore.jks',
  },
  {
    id: 'signing-identity',
    re: /(?:Apple Distribution|iPhone Distribution):\s*[A-Za-z][^\n()]{2,}\([A-Z0-9]{10}\)/g,
  },
  {
    id: 'apple-team-id',
    re: /\bteam(?:\s+id|\s*[:=]|_id)?[\s"'`:=]{1,6}[A-Z0-9]{10}\b/gi,
  },
  {
    id: 'uuid-near-key',
    re: /\bkey\b[^0-9a-f\n]{0,20}[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/gi,
  },
  {
    id: 'local-user-path',
    re: /\/(?:Users|home)\/[A-Za-z0-9._-]+/g,
  },
];

const RELEASE_DENY_PATTERNS = [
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

function redactPreview(str) {
  if (str.length <= 8) return `${str.slice(0, 4)}...`;
  return `${str.slice(0, 4)}...[len=${str.length}]`;
}

const findings = [];

function scanFiles(files, rules) {
  for (const { full, rel } of files) {
    const content = readFileSync(full, 'utf8');
    const lines = content.split('\n');
    for (let idx = 0; idx < lines.length; idx++) {
      const line = lines[idx];
      for (const rule of rules) {
        if ((rel.startsWith('dist/_astro/') || /^dist\/pagefind\/[^/]+\.js$/.test(rel)) &&
            ['base64-blob', 'long-hex-secret', 'email-address'].includes(rule.id)) continue;
        rule.re.lastIndex = 0;
        let match;
        while ((match = rule.re.exec(line)) !== null) {
          if (rule.allow && rule.allow(match[0], line, rel)) continue;
          findings.push({
            file: rel,
            line: idx + 1,
            rule: rule.id,
            preview: redactPreview(match[0]),
          });
        }
      }
    }
  }
}

const sourceDirs = ['pages', 'data', 'scripts', 'src', 'public'];
const sourceFiles = sourceDirs.flatMap((d) => walkTextFiles(join(siteRoot, d)));
scanFiles(sourceFiles, SOURCE_RULES);

// Scan dist HTML/JSON/XML output (excluding bundled vendor JS in dist/_astro and search index chunks in dist/pagefind).
const distDir = join(siteRoot, 'dist');
if (existsSync(distDir)) {
  const distFiles = walkTextFiles(distDir, { isDist: true });
  scanFiles(distFiles, SOURCE_RULES);
}

// Check releases snapshot for deny-listed commit subject terms.
const snapshotPath = join(siteRoot, 'data', 'releases.snapshot.json');
if (existsSync(snapshotPath)) {
  const snap = JSON.parse(readFileSync(snapshotPath, 'utf8'));
  const buckets = [snap.unreleased, ...(snap.releases || [])];
  for (const bucket of buckets) {
    if (!bucket?.groups) continue;
    for (const items of Object.values(bucket.groups)) {
      for (const item of items) {
        for (const re of RELEASE_DENY_PATTERNS) {
          if (re.test(item.text) || (item.scope && re.test(item.scope))) {
            findings.push({
              file: 'data/releases.snapshot.json',
              line: 0,
              rule: 'release-deny-list',
              preview: redactPreview(item.text),
            });
          }
        }
      }
    }
  }
}

// Run gitleaks if installed.
const glCheck = spawnSync('gitleaks', ['version'], { encoding: 'utf8' });
if (glCheck.error) {
  console.warn('security-scan: gitleaks not installed; ran built-in regex checks only.');
} else {
  const gl = spawnSync(
    'gitleaks',
    ['dir', '.', '--config', configPath, '--no-banner', '--redact'],
    { cwd: siteRoot, encoding: 'utf8' },
  );
  if (gl.status !== 0) {
    console.error(gl.stdout || gl.stderr);
    findings.push({
      file: '.',
      line: 0,
      rule: 'gitleaks',
      preview: `exit=${gl.status}`,
    });
  } else {
    console.log('security-scan: gitleaks clean (0 findings)');
  }
}

if (findings.length > 0) {
  console.error(`security-scan: FAILED with ${findings.length} finding(s):`);
  for (const f of findings) {
    console.error(`  ${f.file}:${f.line} [${f.rule}] ${f.preview}`);
  }
  process.exit(1);
}

console.log(`security-scan: PASSED (${sourceFiles.length} source files scanned, 0 findings)`);
