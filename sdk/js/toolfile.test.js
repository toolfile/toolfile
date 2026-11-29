'use strict';

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { test } = require('node:test');
const { load, parse } = require('./toolfile.js');

const cases = JSON.parse(fs.readFileSync(path.join(__dirname, '../../tests/cases.json'), 'utf8'));

// Writes a case's files under a new directory whose home/ stands in for $HOME.
function withCase(files, run) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'toolfile-'));
  const home = process.env.HOME;
  try {
    for (const [file, text] of Object.entries(files)) {
      fs.mkdirSync(path.dirname(path.join(root, file)), { recursive: true });
      fs.writeFileSync(path.join(root, file), text);
    }
    fs.mkdirSync(path.join(root, 'home'), { recursive: true });
    process.env.HOME = path.join(root, 'home');
    return run(root);
  } finally {
    process.env.HOME = home;
    fs.rmSync(root, { recursive: true, force: true });
  }
}

for (const each of cases) {
  test(each.name, () =>
    withCase(each.files, (root) => {
      const dir = path.join(root, each.dir);
      fs.mkdirSync(dir, { recursive: true });
      if (each.error) assert.throws(() => load(dir));
      else assert.deepStrictEqual(load(dir), each.expected);
    }),
  );
}

test('a refused value names the file and the line', () => {
  assert.throws(() => parse('a = 1\nb = 1.5\n', 'f'), /^Error: f:2: /);
});

test('the CLI prints a value as JSON and exits 1 for an unset key', () =>
  withCase({ 'home/repo/.toolfile': '[dialogue]\ndecisions = false\n' }, (root) => {
    const get = (...args) =>
      spawnSync(process.execPath, [path.join(__dirname, 'cli.js'), 'get', ...args, '--dir', path.join(root, 'home/repo')], {
        encoding: 'utf8',
        env: process.env,
      });
    assert.deepEqual([get('dialogue.decisions').stdout, get('dialogue.decisions').status], ['false\n', 0]);
    assert.equal(get('dialogue.missing').status, 1);
    assert.equal(get('dialogue.decisions.deeper').status, 1);
  }));
