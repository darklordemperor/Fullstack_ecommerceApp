import { readFileSync, readdirSync } from 'node:fs';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const appRoot = join(projectRoot, 'src', 'app');
const sourceFiles = collectTypeScript(appRoot).filter((file) => !file.endsWith('.spec.ts'));
const violations = [];

for (const file of sourceFiles) {
  const source = readFileSync(file, 'utf8');
  const filePath = normalize(relative(appRoot, file));
  for (const imported of relativeImports(source)) {
    const target = normalize(relative(appRoot, resolve(dirname(file), imported)));
    validateDependency(filePath, target);
  }
  if (source.includes('@Component') && !source.includes('ChangeDetectionStrategy.OnPush')) {
    violations.push(`${filePath}: standalone components must use OnPush change detection`);
  }
}

for (const legacy of ['api.service.ts', 'auth.interceptor.ts']) {
  if (sourceFiles.some((file) => normalize(relative(appRoot, file)) === legacy)) {
    violations.push(`${legacy}: legacy root-level application file returned`);
  }
}

if (violations.length > 0) {
  console.error(`Angular architecture violations:\n${violations.join('\n')}`);
  process.exitCode = 1;
} else {
  console.log(`Angular architecture check passed for ${sourceFiles.length} source files.`);
}

function validateDependency(file, target) {
  if (file.startsWith('core/') && target.startsWith('features/')) {
    violations.push(`${file}: core cannot import feature code (${target})`);
  }
  if (
    file.startsWith('shared/') &&
    (target.startsWith('core/') || target.startsWith('features/'))
  ) {
    violations.push(
      `${file}: shared domain code must remain framework/feature independent (${target})`,
    );
  }

  const match = /^features\/([^/]+)\/(domain|data-access|application|presentation)\//.exec(file);
  if (!match) return;
  const [, feature, layer] = match;
  if (layer === 'domain' && /\/(data-access|application|presentation)\//.test(`/${target}`)) {
    violations.push(`${file}: domain imports an outer layer (${target})`);
  }
  if (layer === 'data-access' && /\/(application|presentation)\//.test(`/${target}`)) {
    violations.push(`${file}: data-access imports state or presentation (${target})`);
  }
  if (layer === 'application' && target.includes('/presentation/')) {
    violations.push(`${file}: application imports presentation (${target})`);
  }

  const targetFeature = /^features\/([^/]+)\//.exec(target)?.[1];
  if (layer === 'presentation' && targetFeature && targetFeature !== feature) {
    violations.push(`${file}: presentation reaches into feature ${targetFeature} (${target})`);
  }
}

function collectTypeScript(directory) {
  return readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const path = join(directory, entry.name);
    if (entry.isDirectory()) return collectTypeScript(path);
    return entry.isFile() && entry.name.endsWith('.ts') ? [path] : [];
  });
}

function relativeImports(source) {
  const imports = [];
  const pattern = /(?:from\s+|import\s*)['"](\.[^'"]+)['"]/g;
  for (const match of source.matchAll(pattern)) imports.push(match[1]);
  return imports;
}

function normalize(path) {
  return path.split(sep).join('/');
}
