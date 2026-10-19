// Only transports real microphone PCM. No audio is uploaded or played back.
window.musicmindAudio = {
  create() { return { cancelled: false }; },
  async start(session, onFrame, onError) {
    if (!window.isSecureContext || !navigator.mediaDevices?.getUserMedia || !window.AudioWorkletNode) {
      throw new Error('Microphone requires HTTPS/localhost and AudioWorklet support.');
    }
    const context = new AudioContext();
    session.context = context;
    const resume = context.resume();
    resume.catch(() => {}); // Must be called during the user gesture.
    try {
      const stream = await navigator.mediaDevices.getUserMedia({audio: {channelCount: 1, echoCancellation: false, noiseSuppression: false, autoGainControl: false}, video: false});
      session.stream = stream;
      if (session.cancelled) { await window.musicmindAudio.stop(session); return; }
      await resume;
      await context.audioWorklet.addModule(new URL('audio/pcm-worklet.js', document.baseURI));
      if (session.cancelled) { await window.musicmindAudio.stop(session); return; }
      const source = context.createMediaStreamSource(stream);
      const node = new AudioWorkletNode(context, 'musicmind-pcm');
      session.source = source; session.node = node;
      node.port.onmessage = event => { if (!session.cancelled) onFrame(event.data, context.sampleRate); };
      node.onprocessorerror = () => { onError('Audio processing stopped. Restart the tuner.'); window.musicmindAudio.stop(session); };
      source.connect(node);
      // The worklet writes zeros to output; microphone is never monitored.
      node.connect(context.destination);
      session.visibility = () => { if (document.hidden) { onError('Tuner stopped while the tab was hidden. Press Start to resume.'); window.musicmindAudio.stop(session); } };
      document.addEventListener('visibilitychange', session.visibility);
      for (const track of stream.getAudioTracks()) track.onended = () => { if (!session.cancelled) { onError('Microphone disconnected. Check your input device and restart.'); window.musicmindAudio.stop(session); } };
    } catch (error) { await window.musicmindAudio.stop(session); throw error; }
  },
  async stop(session) {
    session.cancelled = true;
    if (session.visibility) document.removeEventListener('visibilitychange', session.visibility);
    session.stream?.getTracks().forEach(track => track.stop());
    session.source?.disconnect(); session.node?.disconnect();
    if (session.node) session.node.port.onmessage = null;
    if (session.context && session.context.state !== 'closed') { try { await session.context.close(); } catch (_) {} }
  }
};
