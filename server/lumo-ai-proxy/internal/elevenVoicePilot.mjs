import { parsePilotTurn } from '../src/adultTutorPilot.js';

export const websiteVoice = Object.freeze({voiceId: 'AVYJxaX5Uon5HKPfdVo9', model: 'eleven_v4'});
const endpoint = `https://api.elevenlabs.io/v1/text-to-speech/${websiteVoice.voiceId}?output_format=mp3_44100_128`;
const maxBytes = 512 * 1024;
const strategies = Object.freeze({
  count_equal_steps: ['skip_count', 'Zähle mit mir in gleich großen Schritten.'],
  point_each_row: ['separate_rows', 'Schau auf die Tafel. Zähle jede Reihe genau einmal.'],
  add_one_known_row: ['build_from_known', 'Du hast schon Reihen gezählt. Schau, welche Reihe noch fehlt.'],
});

function lessonSpeech(taskInput, turn) {
  const task = parsePilotTurn(taskInput);
  const cue = typeof turn?.speechCue === 'string' && Object.hasOwn(strategies, turn.speechCue)
    ? strategies[turn.speechCue] : null;
  const rows = task.stage === 'practice' ? 3 : 4;
  if (!cue || turn.version !== 1 || turn.board?.kind !== 'array' ||
      turn.board.mode !== cue[0] || turn.board.rows !== rows || turn.board.cols !== task.factor) {
    throw new TypeError('Keine zugelassene synthetische Tafel.');
  }
  const amount = task.factor === 1 ? 'eine Kugel' : `${task.factor} Kugeln`;
  return `${cue[1]} In jeder Reihe liegt die gleiche Menge: ${amount}. Wie viele siehst du zusammen?`;
}

export function createWebsiteVoicePilot({enabled = false, apiKey, requestLimit = 1, fetchImpl = globalThis.fetch} = {}) {
  if (!Number.isInteger(requestLimit) || requestLimit < 0 || requestLimit > 3) {
    throw new RangeError('Ungültiges Sprachtest-Limit.');
  }
  if (enabled === true && (typeof apiKey !== 'string' || apiKey.length < 20 || /\s/.test(apiKey))) {
    throw new TypeError('Kein serverseitiger ElevenLabs-Testschlüssel.');
  }
  let remaining = requestLimit;
  return {
    get remaining() { return remaining; },
    async speak(task, turn, signal) {
      const text = lessonSpeech(task, turn);
      signal?.throwIfAborted();
      if (enabled !== true || remaining === 0) return {speech: 'unavailable', text};
      remaining--; // Reserve before awaiting; never retry implicitly.
      const controller = new AbortController();
      const cancel = () => controller.abort();
      signal?.addEventListener('abort', cancel, {once: true});
      const timer = setTimeout(cancel, 12000);
      try {
        const response = await fetchImpl(endpoint, {
          method: 'POST', redirect: 'error', signal: controller.signal,
          headers: {'xi-api-key': apiKey, 'content-type': 'application/json', accept: 'audio/mpeg'},
          body: JSON.stringify({text, model_id: websiteVoice.model, language_code: 'de'}),
        });
        if (!response.ok || response.headers.get('content-type')?.split(';')[0] !== 'audio/mpeg' ||
            !response.body?.getReader) {
          await response.body?.cancel().catch(() => {});
          return {speech: 'unavailable', text};
        }
        const reader = response.body.getReader();
        const chunks = [];
        let size = 0;
        try {
          while (true) {
            controller.signal.throwIfAborted();
            const {done, value} = await reader.read();
            if (done) break;
            size += value.byteLength;
            if (size > maxBytes) { await reader.cancel(); return {speech: 'unavailable', text}; }
            chunks.push(Buffer.from(value));
          }
        } finally {
          reader.releaseLock();
        }
        controller.signal.throwIfAborted();
        const audio = Buffer.concat(chunks, size);
        if (audio.length < 4 || !(audio.subarray(0, 3).toString() === 'ID3' ||
            (audio[0] === 255 && (audio[1] & 224) === 224))) {
          return {speech: 'unavailable', text};
        }
        return {speech: 'website_voice_test', text, mimeType: 'audio/mpeg', audio};
      } catch {
        signal?.throwIfAborted();
        return {speech: 'unavailable', text};
      } finally {
        clearTimeout(timer);
        signal?.removeEventListener('abort', cancel);
      }
    },
  };
}
