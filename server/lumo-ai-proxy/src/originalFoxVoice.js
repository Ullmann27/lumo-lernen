import { inspectChildSafety } from './childSafetyPolicy.js';

// Pin from assets/audio/voice/lumo_free/{website,website_lessons}.json and
// internal/elevenVoicePilot.mjs, never from a client or display name alone.
export const originalFoxVoice = Object.freeze({
  voiceId: 'AVYJxaX5Uon5HKPfdVo9',
  model: 'eleven_v4',
  language: 'de',
});
const voiceEndpoint = `https://api.elevenlabs.io/v1/text-to-speech/${originalFoxVoice.voiceId}`;
const pcmRate = 24000;
const pcmFrameBytes = 2;
const pcmBytesPerSecond = pcmRate * pcmFrameBytes;
export const originalFoxWavMaxBytes = 44 + 20 * pcmBytesPerSecond;
const formats = Object.freeze({
  mp3: Object.freeze({query: 'mp3_44100_128', mimeType: 'audio/mpeg', maxBytes: 512 * 1024}),
  wav: Object.freeze({query: 'pcm_24000', mimeType: 'audio/wav', maxBytes: originalFoxWavMaxBytes - 44}),
});
const safeLine = /^[\p{Script=Latin}\p{M}0-9 .,!?:;'"’„“”()\-–—+×÷=≤≥%°€]+$/u;
const contact = /(?:www\.|https?:|@|\b[A-Z]{2}\d{10,}\b|\+?\d(?:[ ().-]*\d){6,})/iu;

function normalizedLine(raw) {
  if (typeof raw !== 'string' || raw.length > 240) return null;
  const line = raw.normalize('NFC').trim();
  if (!line || !safeLine.test(line) || contact.test(line) || !inspectChildSafety(line).allowed) {
    return null;
  }
  return line;
}

function looksLikeCompleteMp3(audio) {
  let offset = 0;
  if (audio.subarray(0, 3).toString('ascii') === 'ID3') {
    if (audio.length < 10 || audio.subarray(6, 10).some((n) => n > 127) ||
        (audio[3] !== 3 && audio[3] !== 4)) return false;
    const tagSize = audio[6] * 2 ** 21 + audio[7] * 2 ** 14 + audio[8] * 2 ** 7 + audio[9];
    offset = 10 + tagSize + (audio[3] === 4 && (audio[5] & 16) ? 10 : 0);
  }
  const rates = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 0];
  let frames = 0;
  while (offset + 4 <= audio.length) {
    const first = audio[offset];
    const second = audio[offset + 1];
    const third = audio[offset + 2];
    // MPEG-1, layer III, 44.1 kHz, nonfree valid bitrate.
    if (first !== 255 || (second & 254) !== 250 || (third & 12) !== 0) break;
    const bitrate = rates[third >> 4];
    if (bitrate === 0) break;
    const bytes = Math.floor((144000 * bitrate) / 44100) + ((third & 2) >> 1);
    if (offset + bytes > audio.length) return false;
    offset += bytes;
    frames++;
  }
  return frames > 0 && (offset === audio.length ||
    (offset + 128 === audio.length && audio.subarray(offset, offset + 3).toString('ascii') === 'TAG'));
}

// ElevenLabs documents pcm_24000 as raw mono PCM signed 16-bit LE.
// Raw samples cannot self-report sample rate or channels. Enforce the fixed
// provider request, raw MIME, any declared parameters and frame boundaries.
function audioMetadata(response, output, maxBytes) {
  const header = response.headers.get('content-type')?.toLowerCase();
  const [type, ...parameters] = (header ?? '').split(';').map((part) => part.trim());
  const length = response.headers.get('content-length');
  if (length !== null && (!/^\d+$/.test(length) || Number(length) > maxBytes)) return null;
  if (output === 'mp3') {
    return type === formats.mp3.mimeType ? {length: null} : null;
  }
  if (type !== 'audio/pcm' && type !== 'application/octet-stream') return null;
  const encoding = response.headers.get('content-encoding');
  if (encoding != null && encoding.trim().toLowerCase() !== 'identity') return null;
  const known = new Map([
    ['rate', String(pcmRate)], ['sample-rate', String(pcmRate)],
    ['channels', '1'], ['bits', '16'], ['format', 's16le'], ['encoding', 's16le'],
  ]);
  const seen = new Set();
  for (const parameter of parameters) {
    const pieces = parameter.split('=').map((part) => part.trim());
    const [name, value] = pieces;
    if (pieces.length !== 2 || !known.has(name) || seen.has(name) ||
        value.replace(/^"(.*)"$/, '$1') !== known.get(name)) return null;
    seen.add(name);
  }
  return {length: length === null ? null : Number(length)};
}

function wrapRawPcm(pcm) {
  const first = pcm.subarray(0, 32).toString('latin1');
  // Reject implausibly short/silent speech, incomplete samples, or a
  // mislabeled container or error page; do not interpret arbitrary bodies.
  if (pcm.length < pcmBytesPerSecond * 0.04 || pcm.length % pcmFrameBytes ||
      /^(?:RIFF|RIFX|RF64|ID3|OggS|fLaC)/.test(first) ||
      /^\s*(?:[<{]|\[\s*[[{"\]])/.test(first) ||
      looksLikeCompleteMp3(pcm) ||
      !pcm.some((value) => value !== 0)) return null;
  const header = Buffer.alloc(44);
  header.write('RIFF', 0);
  header.writeUInt32LE(36 + pcm.length, 4);
  header.write('WAVEfmt ', 8);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20); // linear PCM
  header.writeUInt16LE(1, 22); // mono
  header.writeUInt32LE(pcmRate, 24);
  header.writeUInt32LE(pcmBytesPerSecond, 28);
  header.writeUInt16LE(pcmFrameBytes, 32);
  header.writeUInt16LE(16, 34);
  header.write('data', 36);
  header.writeUInt32LE(pcm.length, 40);
  return Buffer.concat([header, pcm], header.length + pcm.length);
}

function bounded(promise, signal) {
  return new Promise((resolve, reject) => {
    const aborted = () => reject(new DOMException('Aborted', 'AbortError'));
    signal.addEventListener('abort', aborted, {once: true});
    Promise.resolve(promise).then(
      (value) => { signal.removeEventListener('abort', aborted); resolve(value); },
      (error) => { signal.removeEventListener('abort', aborted); reject(error); },
    );
    if (signal.aborted) aborted();
  });
}

function discard(cancel) {
  try { Promise.resolve(cancel()).catch(() => {}); } catch { /* do not expose upstream errors */ }
}

/**
 * Private adult QA only, not enabled by importing or hosting this module.
 * A trusted server-side callback authorizes the requester AND picks the clean,
 * already-approved speech line by session/turn/cue; no arbitrary request text.
 * The callback must bind authorizations to the account, device and active
 * session, and return no retained audio/text outside this request.
 *
 * The REST call is to a single pinned official ElevenLabs route. No redirect,
 * fallback provider, key in payload/logs, implicit retry or public audio URL.
 */
export function createOriginalFoxVoice({
  enabled = false,
  apiKey,
  authorizePlayback,
  requestLimit = 3,
  timeoutMs = 8000,
  output = 'mp3',
  fetchImpl = globalThis.fetch,
} = {}) {
  if (output !== 'mp3' && output !== 'wav') throw new RangeError('Ungültiges Sprachformat.');
  const format = formats[output];
  const endpoint = `${voiceEndpoint}?output_format=${format.query}`;

  if (!Number.isInteger(requestLimit) || requestLimit < 0 || requestLimit > 12 ||
      !Number.isInteger(timeoutMs) || timeoutMs < 10 || timeoutMs > 20000) {
    throw new RangeError('Ungültige Grenze für den privaten Stimmtest.');
  }
  if (enabled === true &&
      (typeof authorizePlayback !== 'function' || typeof fetchImpl !== 'function' ||
        typeof apiKey !== 'string' || !/^[\x21-\x7e]{20,256}$/.test(apiKey))) {
    throw new TypeError('Der private Stimmtest braucht einen verifizierten Zugang.');
  }

  let remaining = requestLimit;
  return Object.freeze({
    async speak({authorization, turnId, cue, signal} = {}) {
      const canceled = () => new DOMException('Abgebrochen', 'AbortError');
      if (signal?.aborted) throw canceled();
      if (enabled !== true || remaining === 0 || typeof turnId !== 'string' ||
          !/^[\w.:-]{1,120}$/u.test(turnId) || !Number.isInteger(cue) || cue < 0 || cue > 7) {
        return null;
      }

      const controller = new AbortController();
      const cancel = () => controller.abort();
      signal?.addEventListener('abort', cancel, {once: true});
      const timer = setTimeout(cancel, timeoutMs);
      let reader;
      let consumed = false;
      try {
        const approved = await bounded(authorizePlayback(
          authorization, {turnId, cue, signal: controller.signal},
        ), controller.signal);
        controller.signal.throwIfAborted();
        if (approved?.parentVerified !== true || approved.adultTesterVerified !== true ||
            approved.speechConsentVerified !== true || remaining === 0) return null;
        const text = normalizedLine(approved.text);
        if (!text) return null;

        remaining--; // Reserve before awaiting to cap concurrent billable requests.
        const response = await bounded(fetchImpl(endpoint, {
          method: 'POST',
          redirect: 'error',
          signal: controller.signal,
          headers: {
            'xi-api-key': apiKey,
            'content-type': 'application/json',
            accept: output === 'wav' ? 'audio/pcm, application/octet-stream' : format.mimeType,
            'accept-encoding': 'identity',
          },
          body: JSON.stringify({text, model_id: originalFoxVoice.model, language_code: originalFoxVoice.language}),
        }), controller.signal);

        const metadata = audioMetadata(response, output, format.maxBytes);
        if (!response.ok || !metadata || !response.body?.getReader) {
          discard(() => response.body?.cancel());
          return null;
        }

        reader = response.body.getReader();
        const chunks = [];
        let size = 0;
        while (true) {
          const {done, value} = await bounded(reader.read(), controller.signal);
          if (done) { consumed = true; break; }
          if (!(value instanceof Uint8Array)) return null;
          size += value.byteLength;
          if (size > format.maxBytes) return null;
          chunks.push(Buffer.from(value));
        }
        controller.signal.throwIfAborted();
        if (metadata.length !== null && metadata.length !== size) return null;
        const buffer = Buffer.concat(chunks, size);
        const audio = output === 'wav' ? wrapRawPcm(buffer)
          : looksLikeCompleteMp3(buffer) ? buffer : null;
        return audio ? {audio, mimeType: format.mimeType, voice: originalFoxVoice} : null;
      } catch {
        if (signal?.aborted) throw canceled();
        return null;
      } finally {
        if (reader) {
          if (!consumed) discard(() => reader.cancel());
          reader.releaseLock();
        }
        clearTimeout(timer);
        signal?.removeEventListener('abort', cancel);
      }
    },
  });
}
