# LUMO 2110 direct APK handoff

This free Render image service transfers the existing signed ARM64 APK without rebuilding or modifying it. The Node image runs the exact server bytes embedded in the Blueprint. No build command, paid instance, disk, or manual signing input is configured.

Only SHA-256 digests of newly generated upload/download capabilities are in the Blueprint. Raw tokens stay in the private client configuration. Upload uses bounded 4 MiB chunks, strict offsets, chunk hashes, retained acknowledgements, one writer, and whole-file verification before publication. Download requires its separate capability and supports HTTP ranges.

The Python client uses httpx 0.28.1 for a persistent TLS connection and verifies the original before upload and the complete remote download afterward. It refuses redirects, uses normal TLS verification and the configured proxy, and never prints access tokens. Its private receipt is the evidence for successful delivery.

A free Render filesystem is temporary and can be lost on idle shutdown, restart, or redeploy. This service is an immediate handoff, not the independent source/APK backup. Those original backups remain separate. The image-deployment path still needs to be accepted by the workspace despite its exhausted build minutes; configuration alone is not proof of deployment or upload.

Run focused checks with `node --test test-server.cjs` and `python3 -m unittest test_upload_client.py`.
