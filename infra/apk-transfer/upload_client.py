#!/usr/bin/env python3
"""Transfer the exact, already signed LUMO 2110 APK to its Render handoff.

Secrets enter only through an owner-private JSON file. The public CLI accepts
only HTTPS origins on onrender.com and never follows redirects. The configured
environment proxy is respected; TLS certificate verification remains enabled.
"""

from __future__ import annotations

import argparse
from email.message import Message
import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import socket
import ssl
import stat
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import httpx


EXPECTED_BYTES = 738346182
EXPECTED_SHA256 = "1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608"
APK_NAME = "Lumo-Lernen-0.15.23-2110-arm64-preview.apk"
APK_MIME = "application/vnd.android.package-archive"
CHUNK_BYTES = 4 * 1024 * 1024
CONTROL_LIMIT = 64 * 1024
READ_BYTES = 64 * 1024
CONNECT_TIMEOUT = 30
SOCKET_TIMEOUT = 90
MAX_ATTEMPTS = 3
ORIGIN_HOST = re.compile(r"[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.onrender\.com\Z")
TOKEN = re.compile(r"[A-Za-z0-9._~+/=-]{32,512}\Z")


class TransferError(Exception):
    def __init__(self, code: str, *, status: int | None = None, retryable: bool = False):
        super().__init__(code)
        self.code, self.status, self.retryable = code, status, retryable


def require(condition, code):
    if not condition:
        raise TransferError(code)


def emit(event, **fields):
    print(json.dumps({"event": event, **fields}, sort_keys=True), flush=True)


def read_config(path: Path):
    flags = os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0)
    descriptor = os.open(path, flags)
    with os.fdopen(descriptor, "r", encoding="utf-8") as source:
        info = os.fstat(source.fileno())
        require(stat.S_ISREG(info.st_mode) and info.st_uid == os.getuid(), "config_not_owned_regular_file")
        require(info.st_mode & 0o077 == 0, "config_requires_private_permissions")
        raw = source.read(8193)
    require(len(raw) <= 8192, "config_too_large")
    try:
        config = json.loads(raw)
    except (ValueError, UnicodeError):
        raise TransferError("config_invalid_json") from None
    required = {"base_url", "upload_token", "download_token"}
    optional = {"expected_bytes", "expected_sha256", "apk_path", "filename"}
    require(isinstance(config, dict) and required <= set(config) <= required | optional, "config_fields_invalid")
    require(all(isinstance(config[key], str) for key in required), "config_types_invalid")
    require(config.get("expected_bytes", EXPECTED_BYTES) == EXPECTED_BYTES
            and config.get("expected_sha256", EXPECTED_SHA256) == EXPECTED_SHA256
            and config.get("filename", APK_NAME) == APK_NAME, "config_apk_identity_mismatch")
    require("apk_path" not in config or isinstance(config["apk_path"], str), "config_apk_path_invalid")
    require(TOKEN.fullmatch(config["upload_token"]) and TOKEN.fullmatch(config["download_token"]), "token_format_invalid")
    parsed = urllib.parse.urlsplit(config["base_url"])
    require(parsed.scheme == "https" and parsed.hostname and ORIGIN_HOST.fullmatch(parsed.hostname), "render_origin_required")
    require(parsed.username is None and parsed.password is None and parsed.port in (None, 443)
            and parsed.path in ("", "/") and not parsed.query and not parsed.fragment, "origin_invalid")
    config["base_url"] = "https://" + parsed.hostname
    return config


def private_receipt(path: Path, value):
    # Never overwrite an existing receipt, symlink, config, or original APK.
    flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_NOFOLLOW", 0)
    descriptor = os.open(path, flags, 0o600)
    with os.fdopen(descriptor, "w", encoding="utf-8") as output:
        output.write(json.dumps(value, indent=2, sort_keys=True) + "\n")
        output.flush()
        os.fsync(output.fileno())


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, request, fp, code, message, headers, new_url):
        return None


class BoundedHTTPSConnection(http.client.HTTPSConnection):
    def connect(self):
        self.timeout = CONNECT_TIMEOUT
        super().connect()
        self.sock.settimeout(SOCKET_TIMEOUT)


class BoundedHTTPSHandler(urllib.request.HTTPSHandler):
    def https_open(self, request):
        return self.do_open(BoundedHTTPSConnection, request, context=self._context)


class StreamResponse:
    """Bounded raw-body adapter; closing returns the connection to the pool."""
    def __init__(self, response):
        self.response = response
        self.status = response.status_code
        self.headers = Message()
        for key, value in response.headers.items():
            self.headers[key] = value
        self.blocks = iter(response.iter_raw(chunk_size=READ_BYTES))
        self.pending = bytearray()
        self.finished = False

    def read(self, amount):
        require(type(amount) is int and 0 < amount <= CONTROL_LIMIT + 1, "bounded_read_required")
        try:
            while len(self.pending) < amount and not self.finished:
                block = next(self.blocks, None)
                if block is None:
                    self.finished = True
                else:
                    self.pending.extend(block)
        except httpx.HTTPError:
            raise TransferError("network_failure", retryable=True) from None
        result = bytes(self.pending[:amount])
        del self.pending[:amount]
        return result

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.response.close()


class Transport:
    def __init__(self, origin, upload_token, *, _local_fixture=False):
        if _local_fixture:
            p = urllib.parse.urlsplit(origin)
            require(p.scheme == "http" and p.hostname == "127.0.0.1" and p.port and not p.username
                    and p.path == "" and not p.query and not p.fragment, "fixture_origin_invalid")
            proxy_url = None
        else:
            p = urllib.parse.urlsplit(origin)
            require(p.scheme == "https" and p.hostname and ORIGIN_HOST.fullmatch(p.hostname)
                    and p.netloc == p.hostname and p.path == "" and not p.query and not p.fragment,
                    "render_origin_required")
            # Explicitly select the environment's HTTPS proxy. This avoids
            # constructing an unused SOCKS mount from ALL_PROXY when its
            # optional dependency is absent. The destination is HTTPS-only.
            proxy_url = urllib.request.getproxies().get("https")
        self.origin, self.upload_token = origin, upload_token
        self.session = httpx.Client(
            proxy=proxy_url, trust_env=not _local_fixture, verify=True,
            follow_redirects=False, http2=False,
            timeout=httpx.Timeout(SOCKET_TIMEOUT, connect=CONNECT_TIMEOUT, pool=CONNECT_TIMEOUT),
            limits=httpx.Limits(max_connections=1, max_keepalive_connections=1, keepalive_expiry=90),
        )

    def open(self, method, path, *, data=None, headers=None, upload_auth=True):
        require(path.startswith("/") and not path.startswith("//") and "\r" not in path and "\n" not in path, "path_invalid")
        parsed = urllib.parse.urlsplit(path)
        require(not parsed.scheme and not parsed.netloc and not parsed.fragment, "path_invalid")
        fields = {"User-Agent": "LUMO-Render-Transfer/2110", "Accept-Encoding": "identity",
                  "Cache-Control": "no-cache", "Origin": self.origin}
        if upload_auth:
            fields["Authorization"] = "Bearer " + self.upload_token
        fields.update(headers or {})
        if data is not None:
            fields["Content-Length"] = str(len(data))
        try:
            request = self.session.build_request(method, self.origin + path, content=data, headers=fields)
            response = self.session.send(request, stream=True, follow_redirects=False)
            code = response.status_code
            if code >= 300:
                response.close()
                raise TransferError("http_response", status=code, retryable=code in {409, 423, 429, 500, 502, 503, 504})
            return StreamResponse(response)
        except (httpx.HTTPError, OSError, TimeoutError, http.client.HTTPException):
            raise TransferError("network_failure", retryable=True) from None

    def json(self, method, path, *, data=None, headers=None):
        try:
            with self.open(method, path, data=data, headers=headers) as response:
                require(response.status in (200, 201), "unexpected_status")
                require(response.headers.get_content_type() == "application/json", "control_not_json")
                require(response.headers.get("Content-Encoding", "identity") == "identity", "response_encoded")
                raw = response.read(CONTROL_LIMIT + 1)
                require(len(raw) <= CONTROL_LIMIT, "control_response_too_large")
                value = json.loads(raw)
                require(isinstance(value, dict), "control_response_invalid")
                return value
        except (ValueError, UnicodeError):
            raise TransferError("control_invalid_json") from None
        except (OSError, TimeoutError, http.client.HTTPException):
            raise TransferError("network_failure", retryable=True) from None


class Transfer:
    def __init__(self, apk: Path, transport: Transport, download_token: str):
        self.source = apk.open("rb", buffering=0)
        self.transport, self.download_token = transport, download_token
        self.fingerprint = self._fingerprint()
        require(stat.S_ISREG(os.fstat(self.source.fileno()).st_mode), "apk_not_regular_file")
        require(self.fingerprint[2] == EXPECTED_BYTES, "original_size_mismatch")
        self.started = time.monotonic()

    def _fingerprint(self):
        st = os.fstat(self.source.fileno())
        return st.st_dev, st.st_ino, st.st_size, st.st_mtime_ns, st.st_ctime_ns

    def unchanged(self):
        require(self._fingerprint() == self.fingerprint, "original_apk_changed")
        require(time.monotonic() - self.started < 3600, "transfer_deadline")

    def preflight(self):
        digest = hashlib.sha256()
        self.source.seek(0)
        while block := self.source.read(CHUNK_BYTES):
            self.unchanged()
            digest.update(block)
        require(digest.hexdigest() == EXPECTED_SHA256, "original_sha256_mismatch")
        self.unchanged()
        emit("original_verified", bytes=EXPECTED_BYTES, sha256=EXPECTED_SHA256)

    def validate_status(self, value):
        require(value.get("expectedBytes") == EXPECTED_BYTES and value.get("expectedSha256") == EXPECTED_SHA256, "server_identity_mismatch")
        offset = value.get("nextOffset")
        require(type(offset) is int and 0 <= offset <= EXPECTED_BYTES and value.get("offset") == offset, "server_offset_invalid")
        require(type(value.get("ready")) is bool and type(value.get("busy")) is bool, "server_status_flags_invalid")
        require(not value["ready"] or offset == EXPECTED_BYTES, "server_ready_incomplete")
        require(offset == EXPECTED_BYTES or offset % CHUNK_BYTES == 0, "server_offset_unaligned")
        require(not value.get("error"), "server_reports_error")
        return value

    def status(self):
        for attempt in range(MAX_ATTEMPTS):
            self.unchanged()
            try:
                value = self.validate_status(self.transport.json("GET", "/api/status"))
                if value["busy"]:
                    raise TransferError("server_busy", retryable=True)
                return value
            except TransferError as error:
                if not error.retryable or attempt == MAX_ATTEMPTS - 1:
                    raise
                time.sleep(attempt + 1)
        raise TransferError("status_attempts_exhausted")

    def upload(self):
        state = self.status()
        offset = state["offset"]
        emit("upload_resume", bytes=offset, total=EXPECTED_BYTES)
        while offset < EXPECTED_BYTES:
            self.unchanged()
            self.source.seek(offset)
            chunk = self.source.read(min(CHUNK_BYTES, EXPECTED_BYTES - offset))
            end = offset + len(chunk)
            require(chunk and end <= EXPECTED_BYTES, "original_short_read")
            digest = hashlib.sha256(chunk).hexdigest()
            confirmed = False
            for attempt in range(MAX_ATTEMPTS):
                self.unchanged()
                try:
                    ack = self.transport.json("POST", "/api/upload", data=chunk,
                                              headers={"Content-Type": "application/octet-stream", "X-Offset": str(offset), "X-Chunk-SHA256": digest})
                    # The server returns its full status only after durable
                    # receipt persistence, temporary cleanup, and writer unlock.
                    # This authenticated ACK is the committed-state readback;
                    # uncertain responses still require a separate status GET.
                    committed = self.validate_status(ack)
                    require(committed["offset"] == committed["nextOffset"] == end,
                            "chunk_ack_offset_mismatch")
                    require(committed["busy"] is False, "chunk_ack_writer_busy")
                    confirmed = True
                    break
                except TransferError as error:
                    if not error.retryable:
                        raise
                    observed = self.status()["offset"]
                    require(observed in (offset, end), "uncertain_chunk_offset_conflict")
                    if observed == end:
                        confirmed = True
                        break
                    if attempt == MAX_ATTEMPTS - 1:
                        raise
                    time.sleep(attempt + 1)
            require(confirmed, "chunk_attempts_exhausted")
            offset = end
            emit("upload_progress", bytes=offset, total=EXPECTED_BYTES)

    def complete(self):
        for attempt in range(MAX_ATTEMPTS):
            state = self.status()
            require(state["offset"] == EXPECTED_BYTES, "completion_missing_bytes")
            if state["ready"]:
                return
            try:
                ack = self.transport.json("POST", "/api/complete", data=b"")
                require(ack.get("ready") is True and ack.get("sha256") == EXPECTED_SHA256
                        and ack.get("nextOffset") == EXPECTED_BYTES, "completion_ack_mismatch")
                require(self.status()["ready"], "completion_not_persisted")
                return
            except TransferError as error:
                if not error.retryable:
                    raise
                if self.status()["ready"]:
                    return
                if attempt == MAX_ATTEMPTS - 1:
                    raise
                time.sleep(attempt + 1)
        raise TransferError("completion_attempts_exhausted")

    def verify_download(self):
        path = "/" + APK_NAME + "?token=" + urllib.parse.quote(self.download_token, safe="")
        for attempt in range(MAX_ATTEMPTS):
            digest, count, last_progress = hashlib.sha256(), 0, 0
            try:
                with self.transport.open("GET", path, upload_auth=False) as response:
                    require(response.status == 200, "download_status_invalid")
                    require(response.headers.get_content_type() == APK_MIME, "download_not_apk")
                    require(response.headers.get("Content-Length") == str(EXPECTED_BYTES), "download_length_header_invalid")
                    require(response.headers.get("Content-Encoding", "identity") == "identity", "download_encoded")
                    while block := response.read(READ_BYTES):
                        self.unchanged()
                        count += len(block)
                        require(count <= EXPECTED_BYTES, "download_overlong")
                        digest.update(block)
                        if count - last_progress >= 64 * 1024 * 1024:
                            emit("download_verification_progress", bytes=count, total=EXPECTED_BYTES)
                            last_progress = count
                require(count == EXPECTED_BYTES, "download_truncated")
                require(digest.hexdigest() == EXPECTED_SHA256, "download_sha256_mismatch")
                require(self.status()["ready"], "readiness_changed_after_download")
                return {"schema": "lumo.render.transfer/v1", "bytes": count, "sha256": digest.hexdigest(),
                        "full_download_verified": True, "download_url": self.transport.origin + path,
                        "filename": APK_NAME, "release_accepted": False, "device_tested": False,
                        "saved_local_apk_copy": False, "completed_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}
            except (OSError, TimeoutError, http.client.HTTPException):
                error = TransferError("download_network_failure", retryable=True)
            except TransferError as failure:
                error = failure
            if not error.retryable or attempt == MAX_ATTEMPTS - 1:
                raise error
            time.sleep(attempt + 1)
        raise TransferError("download_attempts_exhausted")

    def run(self):
        self.preflight()
        self.upload()
        self.complete()
        emit("upload_complete", bytes=EXPECTED_BYTES, sha256=EXPECTED_SHA256)
        return self.verify_download()


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path, required=True)
    parser.add_argument("--apk", type=Path, required=True)
    parser.add_argument("--receipt", type=Path, required=True)
    args = parser.parse_args(argv)
    transfer = None
    try:
        require(not args.receipt.exists() and not args.receipt.is_symlink(), "receipt_already_exists")
        config = read_config(args.config)
        transfer = Transfer(args.apk, Transport(config["base_url"], config["upload_token"]), config["download_token"])
        receipt = transfer.run()
        private_receipt(args.receipt, receipt)
        emit("finished", bytes=receipt["bytes"], sha256=receipt["sha256"], full_download_verified=True)
        return 0
    except KeyboardInterrupt:
        emit("failed", error="interrupted")
        return 130
    except TransferError as error:
        emit("failed", error=error.code, http_status=error.status)
        return 1
    except Exception as error:
        # Arbitrary exception text can contain a credential-bearing URL.
        emit("failed", error="local_" + type(error).__name__)
        return 1
    finally:
        if transfer is not None:
            transfer.source.close()
            transfer.transport.session.close()


if __name__ == "__main__":
    raise SystemExit(main())
