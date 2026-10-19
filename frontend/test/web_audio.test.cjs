const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const audioDir = path.join(__dirname, '..', 'web', 'audio');

test('worklet emits exact PCM frames and zero speaker output at 48 and 96 kHz', () => {
  for (const rate of [48000, 96000]) {
    let Processor;
    const frames = [];
    const context = { sampleRate: rate, Float32Array, AudioWorkletProcessor: class { constructor() { this.port = {postMessage: data => frames.push(Array.from(data))}; } }, registerProcessor: (_, processor) => Processor = processor };
    vm.runInNewContext(fs.readFileSync(path.join(audioDir, 'pcm-worklet.js'), 'utf8'), context);
    const instance = new Processor();
    const count = rate > 48000 ? 8192 : 4096;
    for (let position = 0; position < count; position += 128) {
      const input = Float32Array.from({length:128}, (_, i) => Math.sin((position + i) / 20));
      const output = new Float32Array(128).fill(1);
      instance.process([[input]], [[output]]);
      assert.ok(output.every(value => value === 0));
    }
    assert.equal(frames.length, 1);
    assert.equal(frames[0].length, count);
    assert.equal(frames[0][129], Math.fround(Math.sin(129 / 20)));
  }
});

function browser(getUserMedia) {
  const state = {closed:0, stopped:0, removed:0};
  const stream = {getTracks: () => [track], getAudioTracks: () => [track]};
  const track = {stop: () => state.stopped++};
  class Context {
    constructor() { this.state='running'; this.sampleRate=48000; this.destination={}; this.audioWorklet={addModule:async () => {}}; }
    resume() { return Promise.resolve(); }
    async close() { this.state='closed'; state.closed++; }
    createMediaStreamSource() { return {connect() {}, disconnect() {}}; }
  }
  class Node { constructor() { this.port={}; } connect() {} disconnect() {} }
  const window = {isSecureContext:true, AudioWorkletNode:Node};
  const context = {window, navigator:{mediaDevices:{getUserMedia: () => getUserMedia(stream)}}, AudioContext:Context, AudioWorkletNode:Node, URL, document:{baseURI:'http://localhost/', addEventListener() {}, removeEventListener() {state.removed++;}}};
  vm.runInNewContext(fs.readFileSync(path.join(audioDir, 'capture.js'), 'utf8'), context);
  return {api:window.musicmindAudio, state, stream};
}

test('cancelling permission wait releases a stream that arrives later', async () => {
  let allow;
  const b = browser(stream => new Promise(resolve => allow = () => resolve(stream)));
  const session = b.api.create();
  const start = b.api.start(session, () => assert.fail('No cancelled session frames'), () => {});
  await b.api.stop(session);
  allow();
  await start;
  assert.equal(b.state.stopped, 1);
  assert.equal(b.state.closed, 1);
});

test('denied microphone closes context and rejects without fake frames', async () => {
  const b = browser(async () => {throw Error('denied');});
  await assert.rejects(b.api.start(b.api.create(), () => assert.fail(), () => {}), /denied/);
  assert.equal(b.state.closed, 1);
});

test('active session forwards PCM and stops tracks on explicit stop', async () => {
  const b = browser(async stream => stream);
  const session = b.api.create();
  let received;
  await b.api.start(session, (pcm, rate) => received = {pcm,rate}, () => {});
  const pcm = new Float32Array([0.1, -0.2]);
  session.node.port.onmessage({data:pcm});
  assert.equal(received.pcm, pcm);
  assert.equal(received.rate, 48000);
  await b.api.stop(session);
  assert.equal(b.state.stopped, 1);
  assert.equal(b.state.closed, 1);
  assert.equal(session.node.port.onmessage, null);
});
