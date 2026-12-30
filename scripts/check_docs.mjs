// Checks the documents: links, headings that links point to, pictures, and the
// file names in `code` marks. With --online it also asks every web address, in
// the documents and in the app.
//
//   node scripts/check_docs.mjs [--online]
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { basename, dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));
const git = (...args) => spawnSync('git', args, { cwd: root, encoding: 'utf8' });

// Git is asked, and not the disk, so that every computer gives the same answer.
const listed = git('ls-files', '-z', '--cached', '--others', '--exclude-standard').stdout;
/** Every file and folder of the project, also new ones. */
const project = new Set(['']);
for (let path of listed.split('\0').filter(Boolean)) {
  for (; path !== '.'; path = dirname(path)) project.add(path);
}
/** Whether a build or a test makes this path. It is in .gitignore then. */
const isMade = (path) => git('check-ignore', '--quiet', `${path}/`).status === 0;

const files = [...project].filter((path) => /^(README|(docs|tools)\/.+)\.md$/.test(path));

/** Folders that a path in `code` marks may start from. */
const bases = ['.', 'bb_app', 'bb_app/lib', 'bb_app/lib/v2'];
const looksLikePath = /^[\w.[\]-]+(\/[\w.[\]*-]+)+\/?$/;
const topFolders = new Set(
  [...project].filter((path) => bases.includes(dirname(path))).map((path) => basename(path)),
);

const withoutCode = (text) =>
  text.replace(/^(```|~~~)[\s\S]*?^\1/gm, '').replace(/`[^`\n]*`/g, '');

/** The names GitHub gives to headings, so that links can point to them. */
function anchors(text) {
  const seen = new Map();
  return new Set(
    [...text.replace(/^```[\s\S]*?^```/gm, '').matchAll(/^#+ (.+)$/gm)].map(([, title]) => {
      const name = title
        .replace(/\[([^\]]*)\]\([^)]*\)/g, '$1')
        .toLowerCase()
        .replace(/[^\p{L}\p{N}\s_-]/gu, '')
        .trim()
        .replace(/\s/g, '-');
      const count = seen.get(name) ?? 0;
      seen.set(name, count + 1);
      return count ? `${name}-${count}` : name;
    }),
  );
}

const problems = files.length ? [] : ['No documents found. This needs a clone made with git.'];
const web = new Map();
const linked = new Set();

for (const file of files) {
  const text = readFileSync(join(root, file), 'utf8');
  const plain = withoutCode(text);
  const targets = [
    ...[...plain.matchAll(/\]\(\s*<?([^)\s>]+)>?(?:\s+"[^"]*")?\s*\)/g)].map((m) => m[1]),
    ...[...plain.matchAll(/\b(?:src|href)="([^"]+)"/g)].map((m) => m[1]),
  ];
  for (const target of targets) {
    if (/^https?:/.test(target)) {
      web.set(target, file);
      continue;
    }
    if (target.startsWith('mailto:')) continue;
    const [path, anchor] = target.split('#');
    const full = path ? join(root, dirname(file), decodeURI(path)) : join(root, file);
    if (!project.has(relative(root, full))) {
      problems.push(`${file}: no such file: ${target}`);
    } else {
      linked.add(relative(root, full));
      if (anchor && full.endsWith('.md') && !anchors(readFileSync(full, 'utf8')).has(anchor)) {
        problems.push(`${file}: no such heading: ${target}`);
      }
    }
  }
  for (const [, code] of text.replace(/^```[\s\S]*?^```/gm, '').matchAll(/`([^`\n]+)`/g)) {
    if (!looksLikePath.test(code) || code.includes('*')) continue;
    if (!topFolders.has(code.split('/')[0])) continue;
    const places = bases.map((base) => relative(root, join(root, base, code)));
    if (!places.some((path) => project.has(path) || isMade(path))) {
      problems.push(`${file}: no such file in the project: ${code}`);
    }
  }
}

for (const file of files) {
  if (file.startsWith('docs/') && file !== 'docs/README.md' && !linked.has(file)) {
    problems.push(`${file}: no document links to it`);
  }
}

if (process.argv.includes('--online')) {
  // Photos, sources and menus. YouTube has a page for deleted videos too, so
  // tools/recipes/check_videos.py asks about those.
  for (const file of project) {
    if (!/^bb_app\/lib\/v2\/(data|screens)\/.+\.dart$/.test(file)) continue;
    const code = readFileSync(join(root, file), 'utf8');
    for (const [, url] of code.matchAll(/'(https:\/\/[^'$\s{}]+)'/g)) {
      if (!url.startsWith('https://www.youtube.com/')) web.set(url, file);
    }
  }
  for (const [url, file] of web) {
    const problem = await fetch(url, {
      headers: { 'user-agent': 'Mozilla/5.0 (link check)' },
      signal: AbortSignal.timeout(20_000),
    }).then(
      // Some sites refuse scripts. That does not mean that the page is gone.
      ({ status }) => ([404, 410].includes(status) || status >= 500 ? status : null),
      (error) => error.cause?.code ?? error.name,
    );
    if (problem) problems.push(`${file}: ${url} answered ${problem}`);
  }
}

console.log(problems.join('\n') || `${files.length} documents and ${web.size} web addresses: no problems`);
process.exitCode = problems.length ? 1 : 0;
