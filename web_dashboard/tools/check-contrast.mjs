// Fails when text drops below WCAG AA on the dashboard's colours, in light
// and dark mode. Values are read from src/styles.css: the @theme block holds
// light values and the prefers-color-scheme: dark block overrides them.
import { readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const css = readFileSync(join(projectRoot, 'src', 'styles.css'), 'utf8');

function block(pattern, name) {
  const match = css.match(pattern);
  if (!match) throw new Error(`${name} block is missing from styles.css`);
  return match[1];
}

function colours(text) {
  return Object.fromEntries(
    [...text.matchAll(/--color-([a-z0-9-]+):\s*(#[0-9a-fA-F]{6})/g)].map((m) => [m[1], m[2]]),
  );
}

const light = colours(block(/@theme \{([\s\S]*?)\n\}/, '@theme'));
const dark = {
  ...light,
  ...colours(block(/@media \(prefers-color-scheme: dark\) \{([\s\S]*?)\n\}/, 'dark')),
};
const modes = { light, dark };

function stops(utility, palette) {
  const body = block(new RegExp(`@utility ${utility} \\{([\\s\\S]*?)\\n\\}`), utility);
  const image = body.slice(body.indexOf('background-image'));
  const found = [...image.matchAll(/#[0-9a-fA-F]{6}|var\(--color-([a-z0-9-]+)\)/g)].map((m) => {
    if (!m[1]) return m[0];
    if (!palette[m[1]]) throw new Error(`--color-${m[1]} is missing`);
    return palette[m[1]];
  });
  return [...new Set(found)];
}

function luminance(hex) {
  const [r, g, b] = [1, 3, 5].map((i) => {
    const channel = parseInt(hex.slice(i, i + 2), 16) / 255;
    return channel <= 0.03928 ? channel / 12.92 : ((channel + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

function contrast(a, b) {
  const [high, low] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (high + 0.05) / (low + 0.05);
}

const failures = [];
let checked = 0;
function expect(mode, fg, bg, minimum, description) {
  checked += 1;
  const ratio = contrast(fg, bg);
  if (ratio < minimum) {
    failures.push(`${mode}: ${description} is ${ratio.toFixed(2)}:1, needs ${minimum}:1`);
  }
}

// Text and background token pairs the templates use. Status tints are
// Tailwind's own colours in light mode, so they are checked where defined.
const textPairs = [
  ['ink', 'surface'],
  ['ink', 'canvas'],
  ['ink', 'subtle'],
  ['muted', 'surface'],
  ['muted', 'subtle'],
  ['brand', 'surface'],
  ['brand-dark', 'surface'],
  ['mint', 'surface'],
  ['info', 'info-soft'],
  ['red-700', 'red-50'],
  ['red-700', 'surface'],
  ['emerald-700', 'emerald-50'],
  ['amber-700', 'amber-50'],
  ['amber-800', 'amber-50'],
  ['slate-700', 'slate-50'],
];

for (const [mode, palette] of Object.entries(modes)) {
  for (const utility of ['bg-brand-gradient', 'bg-accent-gradient', 'bg-danger-gradient']) {
    for (const stop of stops(utility, palette)) {
      expect(mode, '#ffffff', stop, 4.5, `white label on ${utility} stop ${stop}`);
    }
  }
  for (const stop of stops('bg-hero-gradient', palette)) {
    expect(mode, palette.ink, stop, 4.5, `ink on bg-hero-gradient stop ${stop}`);
  }
  // The gradient headline is large text (3:1) on the hero panel.
  for (const stop of stops('text-brand-gradient', palette)) {
    expect(mode, stop, palette['hero-mid'], 3, `headline stop ${stop} on the hero panel`);
  }
  for (const [fg, bg] of textPairs) {
    if (!palette[fg] || !palette[bg]) continue;
    expect(mode, palette[fg], palette[bg], 4.5, `${fg} on ${bg}`);
  }
}

if (failures.length > 0) {
  console.error(`Contrast below WCAG AA:\n${failures.join('\n')}`);
  process.exitCode = 1;
} else {
  console.log(`Contrast check passed: ${checked} colour pairs in light and dark mode.`);
}
