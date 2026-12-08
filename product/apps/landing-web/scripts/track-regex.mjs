#!/usr/bin/env node
// Caddy route regex of the anonymous visit counting C+ (FB-INV-014, DATA-spec A2), GENERATED from the single source
// src/lib/track-allowlist.json (SEC FB-R3-SEC-DATA-04 (e)). RE2, anchored both ends, lower-case ASCII constants only.
// The regex checks each segment; the valid event × pos PAIRS are the `events` lists of the JSON (browser module and
// the daily script).
//
// Usage:
//   node scripts/track-regex.mjs                      print the regex (paste it into Caddyfile.landing – OPS)
//   node scripts/track-regex.mjs --check <Caddyfile>  exit 0 when every `^/e/1/…$` regex in the file equals the
//                                                     generated one (and there is at least one); 1 otherwise
// OPS runs the --check form from infra/ci/check-caddy-landing.sh (DATA-spec E2 task 3); src/lib/track.test.ts runs
// the same comparison in the landing unit tests.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const SEGMENT = /^[a-z0-9_-]+$/;

export function loadAllowlist(
  file = fileURLToPath(new URL('../src/lib/track-allowlist.json', import.meta.url)),
) {
  return JSON.parse(readFileSync(file, 'utf8'));
}

/** `q1 … q12` → `q[1-9]|q1[0-2]` (DATA-spec A2); any other list is written out value by value. */
function alternation(values) {
  const qs = Array.from({ length: 12 }, (_, i) => `q${i + 1}`);
  const at = values.indexOf('q1');
  if (at >= 0 && qs.every((q, i) => values[at + i] === q) && !values.includes('q13'))
    return [...values.slice(0, at), 'q[1-9]', 'q1[0-2]', ...values.slice(at + 12)].join('|');
  return values.join('|');
}

/** The route regex of DATA-spec A2, built from the allowlist. Throws on a value that is not a plain constant. */
export function trackRegex(allow = loadAllowlist()) {
  if (allow.version !== 1) throw new Error(`track-allowlist version ${allow.version} ≠ 1`);
  const parts = [Object.keys(allow.events), allow.positions, allow.langs, allow.srcs, allow.devs];
  for (const list of parts)
    for (const v of list)
      if (!SEGMENT.test(v)) throw new Error(`track-allowlist: "${v}" is not a lower-case constant`);
  return `^/e/${allow.version}/${parts.map((p) => `(${alternation(p)})`).join('/')}$`;
}

/** Every `^/e/1/…$` regex written in a Caddyfile (quotes and backticks around it are not part of it). */
export function caddyTrackRegexes(source) {
  return [...source.matchAll(/\^\/e\/1\/[^\s"`']+\$/g)].map((m) => m[0]);
}

/** Problems of a Caddyfile against the generated regex – empty = equal. */
export function checkCaddyfile(source, want = trackRegex()) {
  const found = caddyTrackRegexes(source);
  if (!found.length) return ['no ^/e/1/…$ route regex in the Caddyfile'];
  return found
    .filter((r) => r !== want)
    .map((r) => `Caddyfile regex differs:\n  have ${r}\n  want ${want}`);
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const i = process.argv.indexOf('--check');
  if (i < 0) {
    console.log(trackRegex());
  } else {
    const file = process.argv[i + 1];
    if (!file) {
      console.error('usage: track-regex.mjs --check <Caddyfile>');
      process.exit(2);
    }
    const problems = checkCaddyfile(readFileSync(file, 'utf8'));
    for (const p of problems) console.error(p);
    console.log(problems.length ? 'FAIL track regex' : 'ok   track regex = track-allowlist.json');
    process.exit(problems.length ? 1 : 0);
  }
}
