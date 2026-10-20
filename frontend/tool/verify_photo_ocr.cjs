// Real OCR on an authored synthetic image; not a device/camera benchmark.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {createWorker} = require('../../.tooling/photo-ocr-validation/node_modules/tesseract.js');
const {wordsFromBlocks} = require('../web/photo_import.js');
(async () => {
  const worker = await createWorker(['eng', 'ron'], 1, {
    cachePath: path.resolve(__dirname, '../../.tooling/photo-ocr-validation'),
  });
  try {
    const {data} = await worker.recognize(path.join(__dirname, 'fixtures/song_photo.png'), {}, {text: true, blocks: true});
    const result = {text: data.text, words: wordsFromBlocks(data.blocks)};
    assert.match(result.text, /Morning light/);
    assert.ok(result.words.some(w => w.text === 'C'));
    assert.ok(result.words.some(w => w.text === 'G/B'));
    fs.writeFileSync(path.join(__dirname, '../../.tooling/photo-ocr-validation/result.json'), JSON.stringify(result, null, 2));
    console.log(JSON.stringify({engine: 'Tesseract.js 6.0.1 eng+ron', text: result.text, wordCount: result.words.length}));
  } finally { await worker.terminate(); }
})().catch(error => { console.error(error); process.exitCode = 1; });
