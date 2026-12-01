import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

const cli = fileURLToPath(new URL('./bidcheck.mjs', import.meta.url));
const example = fileURLToPath(new URL('./examples/bids.jsonl', import.meta.url));
const run = (args, input = '') => spawnSync(process.execPath, [cli, ...args], { input, encoding: 'utf8' });

test('the five example rows preserve provenance and distinguish amount errors from uncertainty', () => {
  const {status, stdout} = run([example]);
  assert.equal(status, 2);
  const rows = stdout.trim().split('\n').map(line => JSON.parse(line));
  assert.deepEqual(rows.map(r => r.status), ['一致', '不一致', '一致', '需要复核', '需要复核']);
  assert.equal(rows[0].original.fen, '12080000');
  assert.equal(rows[0].entered.fen, '12080000');
  assert.equal(rows[1].original.raw, '12.08 元');
  assert.equal(rows[1].page, '报价表 p.7');
  assert.ok(rows[4].original.reason);
});

test('stream input can report an invalid row and still process the following row', () => {
  const good = JSON.stringify({page:'附表', original:'1,000.00元', entered:'壹仟元正'});
  assert.equal(run(['-'], good).status, 0);
  const result = run([], 'bad json\n' + good);
  assert.equal(result.status, 1);
  assert.match(result.stderr, /第 1 行/);
  assert.equal(JSON.parse(result.stdout).line, 2);
  assert.equal(JSON.parse(result.stdout).status, '一致');
});

test('invalid field types or missing files do not silently become valid monetary comparisons', () => {
  assert.equal(run([], '{"page":"p.1","original":12,"entered":"12元"}').status, 1);
  assert.equal(run([example + '.missing']).status, 1);
});

test('empty batches and duplicate root keys cannot report success', () => {
  assert.match(run([], '\n \n').stderr, /没有可核对/);
  assert.equal(run([], '').status, 1);
  const duplicate = String.raw`{"page":"p1","original":"1元","\u006friginal":"2元","entered":"2元"}`;
  assert.equal(run([], duplicate).status, 1);
  assert.match(run([], duplicate).stderr, /字段重复/);
  const nested = JSON.stringify({page:'p1', original:'1元', entered:'1元', other:{original:'{ "x":'}});
  assert.equal(run([], nested).status, 0);
});
