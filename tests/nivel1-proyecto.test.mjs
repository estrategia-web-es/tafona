// NIVEL: 1
// nivel1.sh usa la orden del propio proyecto (scripts.test:1, o test si no hay
// ficheros «// NIVEL: 1») y acepta «// level: <n>» (SPA del Armazón, vitest).
import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const script = fileURLToPath(new URL('../.github/actions/nivel1/nivel1.sh', import.meta.url));
function run(files, pkg) {
  const repo = mkdtempSync(join(tmpdir(), 'nivel1p-'));
  const temp = mkdtempSync(join(tmpdir(), 'nivel1p-tmp-'));
  for (const [f, c] of Object.entries(files)) {
    mkdirSync(join(repo, f, '..'), { recursive: true });
    writeFileSync(join(repo, f), c);
  }
  writeFileSync(join(repo, 'package.json'), JSON.stringify(pkg));
  return spawnSync('bash', [script, repo], { env: { ...process.env, RUNNER_TEMP: temp }, encoding: 'utf8' });
}

// 1. test:1 declared: its exit code decides; src/ tests with «// level:» are not unlevelled.
let r = run({ 'src/a.test.js': '// level: 1 — a\n', 'src/b.test.js': 'no level\n' },
  { devDependencies: { vitest: '1' }, scripts: { 'test:1': 'node -e "process.exit(0)"' } });
assert.match(r.stdout, /1 en verde, 0 en rojo\*\* \(1 suite/);
assert.match(r.stdout, /`src\/b\.test\.js`/);
assert.doesNotMatch(r.stdout, /`src\/a\.test\.js`\n/);
assert.equal(r.status, 1, 'unlevelled file still fails');

// 2. test only, no NIVEL files: npm test, red on a non-zero exit.
r = run({ 'src/a.test.js': '// level: 3 — browser\n' },
  { devDependencies: { vitest: '1' }, scripts: { test: 'node -e "process.exit(2)"' } });
assert.match(r.stdout, /0 en verde, 1 en rojo/);
assert.equal(r.status, 1);

// 3. no scripts: the classic rule is unchanged.
r = run({ 'tests/x.test.mjs': '// NIVEL: 1\nconsole.log("ok");\n' }, {});
assert.match(r.stdout, /1 en verde, 0 en rojo\*\* \(1 ficheros/);
assert.equal(r.status, 0);
// 4. vitest + test, no test:1, files carry «// level: 1»: npm test as one suite, never node <file>.
r = run({ 'src/a.test.js': '// level: 1\nthrow new Error("node must not run this");\n' },
  { devDependencies: { vitest: '1' }, scripts: { test: 'node -e "process.exit(0)"' } });
assert.match(r.stdout, /1 en verde, 0 en rojo\*\* \(1 suite/);
assert.match(r.stdout, /`npm test`/);
assert.equal(r.status, 0);

// 5. no vitest, test + «// NIVEL: 1» files: files run one by one (unchanged).
r = run({ 'tests/x.test.mjs': '// NIVEL: 1\nconsole.log("ok");\n' },
  { scripts: { test: 'node -e "process.exit(2)"' } });
assert.match(r.stdout, /1 en verde, 0 en rojo\*\* \(1 ficheros/);
console.log('ok');
