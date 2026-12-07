// NIVEL: 1
// nivel1.sh aparta las browser-*.test.mjs (también en modules/*/tests/) como
// «pendientes de navegador» sin correrlas, y corre las demás de nivel 1.
import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const script = fileURLToPath(new URL('../.github/actions/nivel1/nivel1.sh', import.meta.url));
const repo = mkdtempSync(join(tmpdir(), 'nivel1-'));
const temp = mkdtempSync(join(tmpdir(), 'nivel1-tmp-'));
mkdirSync(join(repo, 'tests'));
mkdirSync(join(repo, 'modules/m/tests'), { recursive: true });
writeFileSync(join(repo, 'tests/browser-x.test.mjs'), '// NIVEL: 1\nthrow new Error("Nothing saved of the scenario");\n');
writeFileSync(join(repo, 'modules/m/tests/browser-y.test.mjs'), '// NIVEL: 1\nthrow new Error("Nothing saved of the scenario");\n');
writeFileSync(join(repo, 'tests/normal.test.mjs'), '// NIVEL: 1\nconsole.log("ok");\n');

const r = spawnSync('bash', [script, repo], { env: { ...process.env, RUNNER_TEMP: temp }, encoding: 'utf8' });
assert.equal(r.status, 0, r.stdout + r.stderr);
const out = r.stdout;
assert.match(out, /1 en verde, 0 en rojo/);
assert.match(out, /Pendientes de navegador\*\* \(2/);
assert.match(out, /`tests\/browser-x\.test\.mjs`/);
assert.match(out, /`modules\/m\/tests\/browser-y\.test\.mjs`/);
assert.match(readFileSync(join(temp, 'tafona-medidas.jsonl'), 'utf8'), /"tests\.browser\.pending","value":2|"name":"tests.browser.pending","value":2/);
console.log('ok');
