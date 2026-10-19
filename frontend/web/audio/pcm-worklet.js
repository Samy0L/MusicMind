class MusicMindPCM extends AudioWorkletProcessor {
  constructor() { super(); this.buffer = new Float32Array(sampleRate > 48000 ? 8192 : 4096); this.offset = 0; }
  process(inputs, outputs) {
    for (const output of outputs) for (const channel of output) channel.fill(0);
    const input = inputs[0]?.[0];
    if (input) for (let i = 0; i < input.length; i++) {
      this.buffer[this.offset++] = input[i];
      if (this.offset === this.buffer.length) {
        this.port.postMessage(this.buffer, [this.buffer.buffer]);
        this.buffer = new Float32Array(sampleRate > 48000 ? 8192 : 4096); this.offset = 0;
      }
    }
    return true;
  }
}
registerProcessor('musicmind-pcm', MusicMindPCM);
