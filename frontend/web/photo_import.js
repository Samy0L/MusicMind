/* On-demand, local OCR. The CDN supplies code/models; images are not uploaded. */
(function (root) {
  'use strict';
  const maxBytes = 12 * 1024 * 1024;
  let scriptPromise;
  function engine() {
    if (root.Tesseract) return Promise.resolve(root.Tesseract);
    if (!scriptPromise) scriptPromise = new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = 'https://cdn.jsdelivr.net/npm/tesseract.js@6.0.1/dist/tesseract.min.js';
      script.onload = () => resolve(root.Tesseract);
      script.onerror = () => { scriptPromise = null; script.remove(); reject(new Error('OCR engine could not load. Check your connection and retry.')); };
      document.head.appendChild(script);
    });
    return scriptPromise;
  }
  function wordsFromBlocks(blocks) {
    const words = [];
    for (const block of blocks || []) for (const paragraph of block.paragraphs || [])
      for (const line of paragraph.lines || []) for (const word of line.words || []) {
        const b = word.bbox;
        words.push({text: word.text, left: b.x0, top: b.y0, width: b.x1 - b.x0, height: b.y1 - b.y0});
      }
    return words;
  }
  async function recognize(bytes) {
    if (bytes.byteLength > maxBytes) throw new Error('Choose an image smaller than 12 MB.');
    let worker, bitmap, timeout, expired = false;
    const work = (async () => {
      bitmap = await createImageBitmap(new Blob([bytes]));
      if (bitmap.width * bitmap.height > 24000000) throw new Error('Image exceeds 24 megapixels. Crop or resize it first.');
      const ocr = await engine();
      if (expired) throw new Error('Photo import cancelled.');
      worker = await ocr.createWorker(['eng', 'ron'], 1);
      if (expired) { await worker.terminate(); throw new Error('Photo import cancelled.'); }
      await worker.setParameters({preserve_interword_spaces: '1'});
      const {data} = await worker.recognize(new Blob([bytes]), {}, {text: true, blocks: true});
      return JSON.stringify({text: data.text, words: wordsFromBlocks(data.blocks)});
    })();
    try {
      return await Promise.race([work, new Promise((_, reject) => {
        timeout = setTimeout(() => { expired = true; if (worker) worker.terminate(); reject(new Error('Recognition timed out. Try a smaller photo.')); }, 90000);
      })]);
    } finally { clearTimeout(timeout); if (bitmap) bitmap.close(); if (worker) await worker.terminate(); }
  }
  function database() {
    return new Promise((resolve, reject) => {
      const request = indexedDB.open('musicmind.photos.v1', 1);
      request.onupgradeneeded = () => request.result.createObjectStore('photos');
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(new Error('Photo storage is unavailable. Enable browser storage and retry.'));
      request.onblocked = () => reject(new Error('Photo storage is blocked by another tab. Close other MusicMind tabs and retry.'));
    });
  }
  async function transaction(mode, action) {
    const db = await database();
    try { return await new Promise((resolve, reject) => {
      const tx = db.transaction('photos', mode);
      let value;
      tx.oncomplete = () => resolve(value);
      tx.onerror = tx.onabort = () => reject(new Error('Could not save or read the original photo. Check browser storage.'));
      action(tx.objectStore('photos'), result => { value = result; }, tx);
    }); } finally { db.close(); }
  }
  async function retain(id, bytes) {
    if (bytes.byteLength > maxBytes) throw new Error('Photo exceeds 12 MB.');
    return transaction('readwrite', (store, done, tx) => {
      let total = 0;
      const request = store.openCursor();
      request.onsuccess = () => {
        const cursor = request.result;
        if (cursor) {
          if (cursor.key !== id) total += cursor.value.byteLength;
          if (total + bytes.byteLength > 100 * 1024 * 1024) { tx.abort(); return; }
          cursor.continue();
        } else { store.put(bytes, id); }
      };
    });
  }
  const load = id => transaction('readonly', (store, done) => {
    const request = store.get(id); request.onsuccess = () => done(request.result || null);
  });
  const remove = id => transaction('readwrite', store => store.delete(id));
  root.musicMindPhotos = {recognize, retain, load, remove, wordsFromBlocks};
  if (typeof module !== 'undefined') module.exports = root.musicMindPhotos;
})(globalThis);
