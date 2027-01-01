// Keeps the source excerpts in docs/concepts true to the code.
//
//   node docs/refresh-excerpts.mjs          report what moved or changed
//   node docs/refresh-excerpts.mjs --write  also correct the line numbers
//
// An excerpt is a link with a line range followed by a code block. When the
// quoted lines are elsewhere in the file now, only the numbers need an update.
// When they are gone the guide needs a person to read it again: exit code 1.
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const docs = dirname(fileURLToPath(import.meta.url));
const write = process.argv.includes('--write');
const excerpt =
  /\[([^\]]+?) · L(\d+)(?:–(\d+))?\]\(([^)#]+)#L(\d+)(?:-L(\d+))?\)(\r?\n\r?\n```\w*\r?\n)([\s\S]*?)(\r?\n```)/g;
const withoutIndent = (lines) => {
  const indents = lines.filter((l) => l.trim()).map((l) => l.match(/^\s*/)[0].length);
  const common = indents.length ? Math.min(...indents) : 0;
  return lines.map((l) => l.slice(common).trimEnd());
};
const counts = { same: 0, moved: 0, changed: 0 };
const pages = readdirSync(join(docs, 'concepts'))
  .filter((name) => name.endsWith('.md'))
  .map((name) => join('concepts', name));

for (const page of ['concepts.md', ...pages]) {
  const path = join(docs, page);
  const text = readFileSync(path, 'utf8');
  const updated = text.replace(excerpt, (all, label, from, _to, file, _a, _b, open, code, close) => {
    const source = resolve(dirname(path), file);
    const quoted = withoutIndent(code.split(/\r?\n/));
    const lines = existsSync(source) ? readFileSync(source, 'utf8').split(/\r?\n/) : [];
    const starts = [];
    for (let i = 0; i + quoted.length <= lines.length; i++) {
      if (lines[i].trim() !== quoted[0].trim()) continue;
      const here = withoutIndent(lines.slice(i, i + quoted.length));
      if (here.every((line, n) => line === quoted[n])) starts.push(i + 1);
    }
    if (starts.length === 0) {
      counts.changed++;
      console.log(`changed  ${page}: ${label} L${from}`);
      return all;
    }
    const start = starts.reduce((a, b) => (Math.abs(b - from) < Math.abs(a - from) ? b : a));
    if (start === Number(from)) {
      counts.same++;
      return all;
    }
    counts.moved++;
    const end = start + quoted.length - 1;
    const shown = end > start ? `L${start}–${end}` : `L${start}`;
    const anchor = end > start ? `L${start}-L${end}` : `L${start}`;
    return `[${label} · ${shown}](${file}#${anchor})${open}${code}${close}`;
  });
  if (write && updated !== text) writeFileSync(path, updated);
}
console.log(`${counts.same} in place, ${counts.moved} moved, ${counts.changed} changed`);
process.exitCode = counts.changed ? 1 : 0;
