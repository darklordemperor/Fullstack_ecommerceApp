// Fails when a label colour drops below WCAG AA (4.5:1) on a gradient stop.
// White labels sit on the brand and accent gradients; ink text on the hero
// gradient. Stops are read from src/styles.css so the check follows edits.
import { readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const css = readFileSync(join(projectRoot, 'src', 'styles.css'), 'utf8');

function token(name) {
  const match = css.match(new RegExp(`--color-${name}:\\s*(#[0-9a-fA-F]{6})`));
  if (!match) throw new Error(`--color-${name} is missing from styles.css`);
  return match[1];
}

function utilityStops(name) {
  const block = css.match(new RegExp(`@utility ${name} \\{([\\s\\S]*?)\\n\\}`));
  if (!block) throw new Error(`@utility ${name} is missing from styles.css`);
  const stops = [...block[1].matchAll(/#[0-9a-fA-F]{6}|var\(--color-([a-z-]+)\)/g)].map((stop) =>
    stop[1] ? token(stop[1]) : stop[0],
  );
  return [...new Set(stops)];
}

function luminance(hex) {
  const [r, g, b] = [1, 3, 5].map((i) => {
    const channel = parseInt(hex.slice(i, i + 2), 16) / 255;
    return channel <= 0.03928 ? channel / 12.92 : ((channel + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

function contrast(a, b) {
  const [light, dark] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (light + 0.05) / (dark + 0.05);
}

const failures = [];
const checks = [
  ['bg-brand-gradient', '#ffffff', 'white label'],
  ['bg-accent-gradient', '#ffffff', 'white label'],
  ['bg-danger-gradient', '#ffffff', 'white label'],
  ['bg-hero-gradient', token('ink'), 'ink text'],
];
for (const [utility, label, description] of checks) {
  for (const stop of utilityStops(utility)) {
    const ratio = contrast(label, stop);
    if (ratio < 4.5)
      failures.push(`${utility}: ${description} on ${stop} is ${ratio.toFixed(2)}:1`);
  }
}

if (failures.length > 0) {
  console.error(`Contrast below 4.5:1:\n${failures.join('\n')}`);
  process.exitCode = 1;
} else {
  console.log(`Gradient contrast check passed for ${checks.length} gradients.`);
}
