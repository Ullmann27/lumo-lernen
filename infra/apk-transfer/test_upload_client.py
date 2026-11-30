import contextlib
import hashlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import io
import json
import os
from pathlib import Path
import socket
import tempfile
import threading
import unittest
from unittest.mock import patch

import upload_client as client


DATA = b"LUMO-fixture-original-bytes:" * 17
SHA = hashlib.sha256(DATA).hexdigest()
TOKEN = "a" * 64
DOWNLOAD = "b" * 64


class Model:
    def __init__(self):
        self.body = bytearray()
        self.ready = False
        self.drop_ack = False
        self.redirect = False
        self.corrupt_download = False
        self.foreign_digest = False
        self.posts = 0
        self.downloads = 0

    def status(self):
        return {"offset": len(self.body), "nextOffset": len(self.body), "expectedBytes": len(DATA),
                "expectedSha256": "0" * 64 if self.foreign_digest else SHA,
                "ready": self.ready, "busy": False, "error": None}


@contextlib.contextmanager
def fixture(model):
    class Handler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def log_message(self, *_):
            pass

        def reply(self, code, value):
            body = json.dumps(value).encode()
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def auth(self):
            return self.headers.get("Authorization") == "Bearer " + TOKEN

        def do_GET(self):
            if self.path == "/api/status":
                if not self.auth():
                    return self.reply(401, {})
                if model.redirect:
                    self.send_response(302)
                    self.send_header("Location", "/credential-capture")
                    self.send_header("Content-Length", "0")
                    self.end_headers()
                    return
                return self.reply(200, model.status())
            if self.path == "/credential-capture":
                model.downloads += 100
                return self.reply(200, {})
            if self.path == "/" + client.APK_NAME + "?token=" + DOWNLOAD and model.ready:
                model.downloads += 1
                body = bytes(model.body)
                if model.corrupt_download:
                    body = b"X" + body[1:]
                self.send_response(200)
                self.send_header("Content-Type", client.APK_MIME)
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)
                return
            self.reply(404, {})

        def do_POST(self):
            if not self.auth():
                return self.reply(401, {})
            body = self.rfile.read(int(self.headers["Content-Length"]))
            if self.path == "/api/upload":
                model.posts += 1
                offset = int(self.headers["X-Offset"])
                if offset != len(model.body):
                    return self.reply(409, {"nextOffset": len(model.body)})
                if hashlib.sha256(body).hexdigest() != self.headers["X-Chunk-SHA256"]:
                    return self.reply(422, {})
                model.body.extend(body)
                if model.drop_ack:
                    model.drop_ack = False
                    self.connection.shutdown(socket.SHUT_RDWR)
                    self.connection.close()
                    return
                return self.reply(200, {**model.status(), "replayed": False})
            if self.path == "/api/complete":
                if bytes(model.body) != DATA:
                    return self.reply(422, {})
                model.ready = True
                return self.reply(200, {"ready": True, "nextOffset": len(DATA), "sha256": SHA})
            self.reply(404, {})

    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    worker = threading.Thread(target=server.serve_forever, kwargs={"poll_interval": 0.01}, daemon=True)
    worker.start()
    try:
        yield "http://127.0.0.1:" + str(server.server_port)
    finally:
        server.shutdown()
        server.server_close()
        worker.join()


class ClientTests(unittest.TestCase):
    def run_model(self, model, data=DATA):
        with tempfile.TemporaryDirectory() as directory, fixture(model) as origin:
            apk = Path(directory) / "fixture.apk"
            apk.write_bytes(data)
            with patch.multiple(client, EXPECTED_BYTES=len(DATA), EXPECTED_SHA256=SHA, CHUNK_BYTES=64):
                transfer = client.Transfer(apk, client.Transport(origin, TOKEN, _local_fixture=True), DOWNLOAD)
                try:
                    output = io.StringIO()
                    with contextlib.redirect_stdout(output):
                        result = transfer.run()
                    self.assertNotIn(TOKEN, output.getvalue())
                    self.assertNotIn(DOWNLOAD, output.getvalue())
                    self.assertEqual(result["sha256"], SHA)
                    return result
                finally:
                    transfer.source.close()
                    transfer.transport.session.close()

    def test_success_streams_exact_download(self):
        model = Model()
        result = self.run_model(model)
        self.assertTrue(result["full_download_verified"])
        self.assertEqual(bytes(model.body), DATA)
        self.assertEqual(model.downloads, 1)

    def test_lost_committed_ack_is_resumed_without_duplicate(self):
        model = Model()
        model.drop_ack = True
        self.run_model(model)
        self.assertEqual(model.posts, (len(DATA) + 63) // 64)

    def test_existing_committed_prefix_is_resumed(self):
        model = Model()
        model.body.extend(DATA[:128])
        self.run_model(model)
        self.assertEqual(model.posts, (len(DATA) - 128 + 63) // 64)

    def test_existing_ready_download_requires_full_sha(self):
        model = Model()
        model.body.extend(DATA)
        model.ready = True
        model.corrupt_download = True
        with self.assertRaisesRegex(client.TransferError, "download_sha256_mismatch"):
            self.run_model(model)
        self.assertEqual(model.posts, 0)

    def test_foreign_server_identity_stops_before_post(self):
        model = Model()
        model.foreign_digest = True
        with self.assertRaisesRegex(client.TransferError, "server_identity_mismatch"):
            self.run_model(model)
        self.assertEqual(model.posts, 0)

    def test_redirect_is_never_followed(self):
        model = Model()
        model.redirect = True
        with self.assertRaises(client.TransferError) as caught:
            self.run_model(model)
        self.assertEqual(caught.exception.status, 302)
        self.assertEqual(model.downloads, 0)
        self.assertEqual(model.posts, 0)

    def test_wrong_original_stops_before_network_mutation(self):
        model = Model()
        with self.assertRaisesRegex(client.TransferError, "original_sha256_mismatch"):
            self.run_model(model, b"X" + DATA[1:])
        self.assertEqual(model.posts, 0)

    def test_private_config_accepts_root_metadata_and_rejects_other_hosts(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "config.json"
            cfg = {"base_url": "https://verified-service.onrender.com", "upload_token": TOKEN,
                   "download_token": DOWNLOAD, "expected_bytes": client.EXPECTED_BYTES,
                   "expected_sha256": client.EXPECTED_SHA256, "apk_path": "/local/original.apk",
                   "filename": client.APK_NAME}
            path.write_text(json.dumps(cfg))
            path.chmod(0o600)
            self.assertEqual(client.read_config(path)["base_url"], cfg["base_url"])
            cfg["base_url"] = "https://unrelated.example"
            path.write_text(json.dumps(cfg))
            with self.assertRaisesRegex(client.TransferError, "render_origin_required"):
                client.read_config(path)
            path.chmod(0o644)
            with self.assertRaisesRegex(client.TransferError, "config_requires_private_permissions"):
                client.read_config(path)

    def test_receipt_private_and_not_overwritten(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "receipt.json"
            client.private_receipt(path, {"download_url": "private"})
            self.assertEqual(path.stat().st_mode & 0o777, 0o600)
            with self.assertRaises(FileExistsError):
                client.private_receipt(path, {})


if __name__ == "__main__":
    unittest.main()
