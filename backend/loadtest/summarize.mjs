// Turns the k6 summary exports and probes of one perf run (scripts/
// perf-run.ps1) into a Markdown section for docs/perf-log.md, and a compact
// JSON next to them that later runs are compared against.
//
//   node loadtest/summarize.mjs <results-dir> <label> [<baseline-label>]
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const [dir, label, baselineLabel] = process.argv.slice(2);
if (!dir || !label) {
  console.error('usage: node summarize.mjs <results-dir> <label> [<baseline-label>]');
  process.exit(2);
}

// Windows PowerShell 5.1 writes UTF-8 with a byte-order mark; JSON.parse rejects it.
const read = (file) => JSON.parse(readFileSync(join(dir, file), 'utf8').replace(/^\uFEFF/, ''));
const optional = (file) => (existsSync(join(dir, file)) ? read(file) : null);
const ms = (value) => (value === undefined ? '' : value >= 100 ? value.toFixed(0) : value.toFixed(1));

function scenario(file) {
  const summary = optional(file);
  if (!summary) return null;
  const metrics = summary.metrics;
  const names = {};
  for (const [key, metric] of Object.entries(metrics)) {
    const match = /^http_req_duration\{name:(.+)\}$/.exec(key);
    if (match) {
      names[match[1]] = {
        med: metric.med,
        p95: metric['p(95)'],
        p99: metric['p(99)'],
        max: metric.max,
      };
    }
  }
  const failed = metrics.http_req_failed;
  return {
    requests: metrics.http_reqs?.count ?? 0,
    rps: metrics.http_reqs?.rate ?? 0,
    failedRate: failed?.value ?? failed?.rate ?? 0,
    receivedBytes: metrics.data_received?.count ?? 0,
    overall: {
      med: metrics.http_req_duration?.med,
      p95: metrics.http_req_duration?.['p(95)'],
      p99: metrics.http_req_duration?.['p(99)'],
    },
    names,
  };
}

// Per (command, collection) MongoDB latency from the API's /metrics
// snapshot (task 3 onward): the commands that cost the most time in total.
function mongoCommands(file) {
  if (!existsSync(join(dir, file))) return null;
  const text = readFileSync(join(dir, file), 'utf8');
  const rows = {};
  for (const line of text.split('\n')) {
    const match = /^mongodb_command_duration_seconds_(sum|count)\{command="([^"]*)",collection="([^"]*)"\} (\S+)$/.exec(line.trim());
    if (!match) continue;
    const key = `${match[2]} ${match[3]}`;
    rows[key] ??= { command: match[2], collection: match[3], sum: 0, count: 0 };
    rows[key][match[1]] = Number(match[4]);
  }
  return Object.values(rows)
    .filter((row) => row.count > 0)
    .sort((a, b) => b.sum - a.sum)
    .slice(0, 10)
    .map((row) => ({ ...row, meanMs: (row.sum / row.count) * 1000, totalS: row.sum }));
}

const run = {
  label,
  at: new Date().toISOString(),
  scenarios: {
    checkout: scenario(`${label}-checkout.json`),
    stress: scenario(`${label}-stress.json`),
    reads: scenario(`${label}-reads.json`),
  },
  slowQueries: optional(`${label}-slow-queries.json`),
  resources: optional(`${label}-resources.json`),
  mongoCommands: mongoCommands(`${label}-metrics.txt`),
};
writeFileSync(join(dir, `${label}-run.json`), JSON.stringify(run, null, 1));

const baseline = baselineLabel ? optional(`${baselineLabel}-run.json`) : null;
const delta = (now, before) => {
  if (before === undefined || now === undefined || !before) return '';
  const change = ((now - before) / before) * 100;
  return ` (${change > 0 ? '+' : ''}${change.toFixed(0)}%)`;
};

const lines = [`### ${label}`, '', `Recorded ${run.at}.`, ''];
for (const [key, data] of Object.entries(run.scenarios)) {
  if (!data) continue;
  const before = baseline?.scenarios?.[key];
  lines.push(
    `**${key}**: ${data.requests} requests, ${data.rps.toFixed(1)}/s, ` +
      `${(data.failedRate * 100).toFixed(2)}% failed, ` +
      `${(data.receivedBytes / 1048576).toFixed(1)} MB received${delta(data.receivedBytes, before?.receivedBytes)}; ` +
      `overall median ${ms(data.overall.med)} ms, p95 ${ms(data.overall.p95)} ms${delta(data.overall.p95, before?.overall?.p95)}, ` +
      `p99 ${ms(data.overall.p99)} ms.`,
    '',
    '| Request | median ms | p95 ms | p99 ms | max ms |',
    '|---|---|---|---|---|',
  );
  for (const [name, stats] of Object.entries(data.names).sort()) {
    const was = before?.names?.[name];
    lines.push(
      `| ${name} | ${ms(stats.med)} | ${ms(stats.p95)}${delta(stats.p95, was?.p95)} | ` +
        `${ms(stats.p99)}${delta(stats.p99, was?.p99)} | ${ms(stats.max)} |`,
    );
  }
  lines.push('');
}
if (run.slowQueries) {
  const slow = run.slowQueries;
  lines.push(
    `**Slow queries** (MongoDB profiler, over ${slow.slowms} ms during the read run): ${slow.count}` +
      `${delta(slow.count, baseline?.slowQueries?.count)}.`,
    '',
  );
  if (slow.top?.length) {
    lines.push('| Collection | operation | count | max ms | plan |', '|---|---|---|---|---|');
    for (const row of slow.top) {
      lines.push(`| ${row.ns} | ${row.op} | ${row.count} | ${row.maxMillis} | ${row.plan} |`);
    }
    lines.push('');
  }
}
if (run.mongoCommands?.length) {
  lines.push(
    '**MongoDB commands** (the API\'s own timing over all three runs, most total time first):',
    '',
    '| Command | collection | count | mean ms | total s |',
    '|---|---|---|---|---|',
  );
  for (const row of run.mongoCommands) {
    lines.push(`| ${row.command} | ${row.collection || '—'} | ${row.count} | ${row.meanMs.toFixed(1)} | ${row.totalS.toFixed(1)} |`);
  }
  lines.push('');
}
if (run.resources) {
  lines.push('**Containers** (peak sampled during the runs):', '', '| Container | CPU % | memory |', '|---|---|---|');
  for (const [name, usage] of Object.entries(run.resources)) {
    lines.push(`| ${name} | ${usage.cpu} | ${usage.memory} |`);
  }
  lines.push('');
}
process.stdout.write(lines.join('\n'));
