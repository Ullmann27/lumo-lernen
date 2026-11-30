'use strict';
// Private byte transfer only. No APK transformation, signing or external dependencies.
const http = require('node:http');
const fs = require('node:fs');
const fsp = fs.promises;
const path = require('node:path');
const crypto = require('node:crypto');
const { Transform } = require('node:stream');
const { pipeline } = require('node:stream/promises');

const FILENAME = 'Lumo-Lernen-0.15.23-2110-arm64-preview.apk';
const MAX_CHUNK = 4 * 1024 * 1024;
const REAL_BYTES = 738346182;
const REAL_SHA = '1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608';
const HEX = /^[a-f0-9]{64}$/;
const sha = value => crypto.createHash('sha256').update(value).digest('hex');
const problem = (status, code) => Object.assign(new Error(code), { status, code });

async function digestFile(filename) {
  const hash = crypto.createHash('sha256');
  for await (const block of fs.createReadStream(filename, { highWaterMark: 1024 * 1024 })) hash.update(block);
  return hash.digest('hex');
}

async function createTransferServer(options = {}) {
  const env = options.env || process.env;
  const expectedBytes = Number(env.EXPECTED_BYTES || REAL_BYTES);
  const expectedSha256 = env.EXPECTED_SHA256 || REAL_SHA;
  if (!Number.isSafeInteger(expectedBytes) || expectedBytes < 1 || expectedBytes > REAL_BYTES || !HEX.test(expectedSha256)) throw Error('INVALID_EXPECTED_IDENTITY');
  const uploadHash = env.UPLOAD_TOKEN_SHA256;
  const downloadHash = env.DOWNLOAD_TOKEN_SHA256;
  if (!HEX.test(uploadHash || '') || !HEX.test(downloadHash || '') || uploadHash === downloadHash) throw Error('TWO_DISTINCT_TOKEN_DIGESTS_REQUIRED');
  const uploadDigest = Buffer.from(uploadHash, 'hex'), downloadDigest = Buffer.from(downloadHash, 'hex');
  const root = path.resolve(env.DATA_DIR || '/tmp/lumo-apk-transfer');
  await fsp.mkdir(root, { recursive: true, mode: 0o700 });
  const partial = path.join(root, 'upload.partial'), final = path.join(root, FILENAME), statePath = path.join(root, 'state.json');
  let state = { schema: 1, expectedBytes, expectedSha256, offset: 0, receipts: [], ready: false, error: null };
  let busy = false, stopping = false, activeController = null;

  async function persist(next) {
    const temp = path.join(root, '.state-' + crypto.randomBytes(8).toString('hex'));
    try {
      await fsp.writeFile(temp, JSON.stringify(next), { flag: 'wx', mode: 0o600 });
      const fd = await fsp.open(temp, 'r');
      try { await fd.sync(); } finally { await fd.close(); }
      await fsp.rename(temp, statePath);
      state = next;
    } finally { await fsp.rm(temp, { force: true }).catch(() => {}); }
  }
  try {
    const saved = JSON.parse(await fsp.readFile(statePath, 'utf8'));
    if (saved.schema !== 1 || saved.expectedBytes !== expectedBytes || saved.expectedSha256 !== expectedSha256 || !Array.isArray(saved.receipts)) throw Error('STORED_IDENTITY_MISMATCH');
    let offset = 0;
    for (const r of saved.receipts) {
      if (r.offset !== offset || !Number.isInteger(r.bytes) || r.bytes < 1 || r.bytes > MAX_CHUNK || !HEX.test(r.sha256)) throw Error('INVALID_STORED_RECEIPT');
      offset += r.bytes;
    }
    if (offset !== saved.offset || offset > expectedBytes) throw Error('INVALID_STORED_OFFSET');
    state = saved;
  } catch (error) { if (error.code !== 'ENOENT') throw error; }
  const exists = filename => fsp.stat(filename).catch(error => { if (error.code === 'ENOENT') return null; throw error; });
  const completed = await exists(final);
  if (completed) {
    if (!completed.isFile() || completed.size !== expectedBytes || await digestFile(final) !== expectedSha256) throw Error('STORED_APK_FAILED_VERIFICATION');
    state = { ...state, ready: true, offset: expectedBytes, error: null };
  } else {
    if (state.ready) throw Error('VERIFIED_APK_MISSING');
    const pending = await exists(partial);
    if (!pending) {
      if (state.offset) throw Error('PARTIAL_APK_MISSING');
      await fsp.writeFile(partial, '', { flag: 'wx', mode: 0o600 });
    } else {
      if (!pending.isFile() || pending.size < state.offset) throw Error('PARTIAL_APK_TRUNCATED');
      // Bytes appended before a crashed state commit are not accepted as uploaded.
      if (pending.size > state.offset) await fsp.truncate(partial, state.offset);
    }
  }
  // Only this application's temporary chunk/state files are disposable.
  for (const name of await fsp.readdir(root)) if (/^\.chunk-[a-f0-9]+$|^\.state-[a-f0-9]+$/.test(name)) await fsp.rm(path.join(root, name), { force: true });
  const status = () => ({ offset: state.offset, nextOffset: state.offset, expectedBytes, expectedSha256, ready: state.ready, busy, error: state.error, sha256: state.ready ? expectedSha256 : null });
  function authenticated(value, expected) {
    if (typeof value !== 'string' || value.length > 4096) return false;
    return crypto.timingSafeEqual(crypto.createHash('sha256').update(value).digest(), expected);
  }
  function bearer(req) { const a = req.headers.authorization || ''; return a.startsWith('Bearer ') ? a.slice(7) : ''; }
  function security(res) {
    res.setHeader('Cache-Control', 'no-store, max-age=0');
    res.setHeader('Pragma', 'no-cache');
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Referrer-Policy', 'no-referrer');
    res.setHeader('Content-Security-Policy', "default-src 'none'; frame-ancestors 'none'");
    res.setHeader('X-Frame-Options', 'DENY');
  }
  function json(res, code, body) {
    if (res.destroyed || res.headersSent) return;
    const data = Buffer.from(JSON.stringify(body));
    res.writeHead(code, { 'Content-Type': 'application/json; charset=utf-8', 'Content-Length': data.length });
    res.end(data);
  }
  function emptyBody(req) {
    if (req.headers['transfer-encoding'] || !['0', undefined].includes(req.headers['content-length'])) throw problem(400, 'EMPTY_BODY_REQUIRED');
  }
  async function locked(operation) {
    if (busy || stopping) throw problem(409, 'WRITER_BUSY');
    busy = true;
    try { return await operation(); } finally { busy = false; activeController = null; }
  }
  async function upload(req, res) {
    const rawLength = req.headers['content-length'], rawOffset = req.headers['x-offset'], claimedHash = req.headers['x-chunk-sha256'];
    if (req.headers['transfer-encoding'] || !/^\d+$/.test(rawLength || '')) throw problem(411, 'CONTENT_LENGTH_REQUIRED');
    const count = Number(rawLength), offset = Number(rawOffset);
    if (!Number.isInteger(count) || count < 1 || count > MAX_CHUNK) throw problem(413, 'CHUNK_SIZE_LIMIT');
    if (!/^\d+$/.test(rawOffset || '') || !Number.isSafeInteger(offset) || !HEX.test(claimedHash || '')) throw problem(400, 'INVALID_OFFSET_OR_CHUNK_SHA256');
    if (offset < state.offset) {
      const receipt = state.receipts.find(r => r.offset === offset);
      if (!receipt || receipt.bytes !== count || receipt.sha256 !== claimedHash) throw problem(409, 'OFFSET_CONFLICT');
      req.resume(); return json(res, 200, { ...status(), replayed: true });
    }
    if (state.ready) throw problem(409, 'APK_ALREADY_READY');
    if (offset !== state.offset) throw problem(409, 'OFFSET_CONFLICT');
    if (offset + count > expectedBytes) throw problem(413, 'TOTAL_SIZE_LIMIT');
    await locked(async () => {
      // Offset is checked again after writer acquisition, before any disk write.
      if (offset !== state.offset) throw problem(409, 'OFFSET_CONFLICT');
      const temp = path.join(root, '.chunk-' + crypto.randomBytes(12).toString('hex'));
      let received = 0;
      const hash = crypto.createHash('sha256');
      activeController = new AbortController();
      const timer = setTimeout(() => activeController?.abort(), 60000); timer.unref();
      const meter = new Transform({ transform(block, encoding, callback) {
        received += block.length;
        if (received > count || received > MAX_CHUNK) return callback(problem(413, 'CHUNK_SIZE_LIMIT'));
        hash.update(block); callback(null, block);
      } });
      try {
        await pipeline(req, meter, fs.createWriteStream(temp, { flags: 'wx', mode: 0o600 }), { signal: activeController.signal });
        if (received !== count || hash.digest('hex') !== claimedHash) throw problem(422, 'CHUNK_SHA256_MISMATCH');
        const fd = await fsp.open(partial, 'r+');
        try {
          let at = offset;
          for await (const block of fs.createReadStream(temp)) {
            let used = 0;
            while (used < block.length) {
              const { bytesWritten } = await fd.write(block, used, block.length - used, at);
              if (!bytesWritten) throw Error('ZERO_BYTE_WRITE');
              used += bytesWritten; at += bytesWritten;
            }
          }
          await fd.sync();
        } finally { await fd.close(); }
        await persist({ ...state, offset: offset + count, error: null, receipts: [...state.receipts, { offset, bytes: count, sha256: claimedHash }] });
      } catch (error) {
        // A disconnected, timed-out or failed chunk never advances the receipt.
        await fsp.truncate(partial, state.offset);
        throw error;
      } finally { clearTimeout(timer); await fsp.rm(temp, { force: true }).catch(() => {}); }
    });
    json(res, 200, { ...status(), replayed: false });
  }
  async function complete(req, res) {
    emptyBody(req);
    if (state.ready) return json(res, 200, status());
    await locked(async () => {
      if (state.offset !== expectedBytes) throw problem(409, 'UPLOAD_INCOMPLETE');
      if (await digestFile(partial) !== expectedSha256) {
        await persist({ ...state, error: 'SHA256_MISMATCH' });
        throw problem(422, 'SHA256_MISMATCH');
      }
      await fsp.rename(partial, final);
      // Startup independently verifies the final file if interrupted here.
      await persist({ ...state, ready: true, error: null });
    });
    json(res, 200, status());
  }
  async function download(req, res) {
    if (!state.ready) throw problem(409, 'APK_NOT_READY');
    let start = 0, end = expectedBytes - 1, code = 200;
    const etag = '"' + expectedSha256 + '"';
    const range = req.headers.range;
    if (range && (!req.headers['if-range'] || req.headers['if-range'] === etag)) {
      const match = /^bytes=(\d*)-(\d*)$/.exec(range);
      if (!match || (!match[1] && !match[2])) throw problem(416, 'INVALID_RANGE');
      if (!match[1]) { const suffix = Number(match[2]); if (!Number.isSafeInteger(suffix) || suffix < 1) throw problem(416, 'INVALID_RANGE'); start = Math.max(0, expectedBytes - suffix); }
      else { start = Number(match[1]); if (match[2]) end = Math.min(end, Number(match[2])); }
      if (!Number.isSafeInteger(start) || !Number.isSafeInteger(end) || start >= expectedBytes || end < start) throw problem(416, 'INVALID_RANGE');
      code = 206; res.setHeader('Content-Range', `bytes ${start}-${end}/${expectedBytes}`);
    }
    res.writeHead(code, { 'Content-Type': 'application/vnd.android.package-archive', 'Content-Disposition': `attachment; filename="${FILENAME}"`, 'Content-Length': end - start + 1, 'Accept-Ranges': 'bytes', ETag: etag, 'X-Content-SHA256': expectedSha256 });
    if (req.method === 'HEAD') return res.end();
    try { await pipeline(fs.createReadStream(final, { start, end }), res); } catch { if (!res.destroyed) res.destroy(); }
  }
  const server = http.createServer({ maxHeaderSize: 16384 }, async (req, res) => {
    security(res);
    let uploadAuthorized = false;
    try {
      if (!req.url || req.url.length > 8192) throw problem(414, 'URL_TOO_LONG');
      const url = new URL(req.url, 'http://localhost');
      if ((url.pathname === '/health' || url.pathname === '/healthz') && ['GET', 'HEAD'].includes(req.method)) {
        if (req.method === 'HEAD') { res.writeHead(200, { 'Content-Length': 0 }); return res.end(); }
        return json(res, 200, { ok: !stopping, ready: state.ready });
      }
      if (url.pathname === '/' + FILENAME && ['GET', 'HEAD'].includes(req.method)) {
        if (!authenticated(url.searchParams.get('token') || bearer(req), downloadDigest)) throw problem(401, 'DOWNLOAD_AUTH_REQUIRED');
        return await download(req, res);
      }
      if (url.pathname.startsWith('/api/')) {
        if (!authenticated(bearer(req), uploadDigest)) throw problem(401, 'UPLOAD_AUTH_REQUIRED');
        uploadAuthorized = true;
        if (url.pathname === '/api/status' && req.method === 'GET') return json(res, 200, status());
        if (url.pathname === '/api/upload' && req.method === 'POST') return await upload(req, res);
        if (url.pathname === '/api/complete' && req.method === 'POST') return await complete(req, res);
        if (url.pathname === '/api/reset' && req.method === 'POST') {
          emptyBody(req);
          return await locked(async () => { if (state.ready) throw problem(409, 'VERIFIED_APK_CANNOT_BE_RESET'); await fsp.truncate(partial, 0); await persist({ ...state, offset: 0, receipts: [], error: null }); json(res, 200, status()); });
        }
      }
      throw problem(404, 'NOT_FOUND');
    } catch (error) {
      if (error.status === 416) res.setHeader('Content-Range', 'bytes */' + expectedBytes);
      req.resume();
      if (!res.headersSent) { res.setHeader('Connection', 'close'); json(res, error.status || 500, { ...(uploadAuthorized && error.status !== 404 ? status() : {}), error: error.code && error.status ? error.code : 'TRANSFER_FAILED', errorCode: error.code && error.status ? error.code : 'TRANSFER_FAILED' }); }
    }
  });
  server.requestTimeout = 120000; server.headersTimeout = 15000; server.keepAliveTimeout = 5000;
  server.on('clientError', (error, socket) => { if (socket.writable) socket.end('HTTP/1.1 400 Bad Request\r\nConnection: close\r\n\r\n'); });
  server.shutdown = () => { stopping = true; activeController?.abort(); server.close(); };
  return server;
}

if (require.main === module) {
  createTransferServer().then(server => {
    const port = Number(process.env.PORT || 10000);
    if (!Number.isInteger(port) || port < 1 || port > 65535) throw Error('INVALID_PORT');
    server.listen(port, '0.0.0.0', () => console.log('Private APK transfer server listening; no request URLs or credentials are logged.'));
    const shutdown = () => { server.shutdown(); const timer = setTimeout(() => { server.closeAllConnections(); process.exit(0); }, 10000); timer.unref(); };
    process.on('SIGTERM', shutdown); process.on('SIGINT', shutdown);
  }).catch(() => { console.error('Transfer server startup failed: check pinned identity, token digests and dedicated storage.'); process.exitCode = 1; });
}
module.exports = { createTransferServer, FILENAME, MAX_CHUNK, digestFile };
