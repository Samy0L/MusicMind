const {test} = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
function adapter(fail = false) {
  let terminated = 0, closed = 0;
  const context = {Blob, setTimeout, clearTimeout, module: {exports: {}},
    createImageBitmap: async () => ({width: 100, height: 100, close: () => closed++}),
    Tesseract: {createWorker: async () => ({setParameters: async () => {},
      recognize: async () => {if (fail) throw Error('OCR failed'); return {data: {text: 'C\nSing', blocks: [
        {paragraphs: [{lines: [{words: [{text: 'C', bbox: {x0: 1, y0: 2, x1: 11, y1: 12}}]}]}]},
      ]}};}, terminate: async () => {terminated++;}})},
  };
  vm.runInNewContext(fs.readFileSync('web/photo_import.js', 'utf8'), context);
  return {api: context.module.exports, stats: () => ({terminated, closed})};
}
test('browser adapter returns actual engine output and releases worker/image', async () => {
  const {api, stats} = adapter();
  const result = JSON.parse(await api.recognize(new Uint8Array([1,2])));
  assert.equal(result.text, 'C\nSing');
  assert.deepEqual(result.words[0], {text: 'C', left: 1, top: 2, width: 10, height: 10});
  assert.deepEqual(stats(), {terminated: 1, closed: 1});
});
test('browser adapter releases resources after OCR failure', async () => {
  const {api, stats} = adapter(true);
  await assert.rejects(api.recognize(new Uint8Array([1])), /OCR failed/);
  assert.deepEqual(stats(), {terminated: 1, closed: 1});
});
test('oversized images are rejected before decoding or starting OCR', async () => {
  const {api, stats} = adapter();
  await assert.rejects(api.recognize(new Uint8Array(12 * 1024 * 1024 + 1)), /12 MB/);
  assert.deepEqual(stats(), {terminated: 0, closed: 0});
});
