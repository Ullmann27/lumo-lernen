# External local Flutter phase checkpoint

This checkpoint preserves an external, environment-specific adapter for the existing LUMO APK builder. It is not installed into the application's build scripts or workflow. The source copies deliberately have a `.txt` suffix and are inactive here.

## Exact tested bytes

- Adapter SHA-256: `ab30554f12f589caf19833ce4cd5791ab7a1d996cb5fd459430329d329402a7a` (13002 bytes).
- Test SHA-256: `ee1269a99b241655fdf61e75d986edc172a8324319737286a0309e55b02a66f2` (10129 bytes).
- Original test log SHA-256: `6ae7bfa18a5aac64021b49332932426d7d027b225cb4fa13d8751644c5af0492`.
- Executed result: 11 focused Python tests passed, no failures, errors or skips, in 0.173 seconds. The original output is included without alteration.

## Scope

The adapter invokes the original Flutter executable and preserves non-pub arguments and exit status. For the exact existing `pub get --enforce-lockfile` step it first waits for the real successful command, then requires the final original exporter stdout receipt after bundled notices, bound source identities and actual shared regular PCK bytes. A distinct explicit phase SHA and nonce are required to resume. The original NDK preflight still runs. Before returning success, it rechecks the candidate, receipt, manifest, both sidecars, PCK identity and bytes, original notices, and original build-log prefix. Later log append is permitted. The adapter deletes no source and starts no substitute build route.

## Limit of this checkpoint

The actual APK build and the actual pause/resume handshake have not been executed. These fixture tests and the independent static review are not an APK, Android-device, save-upgrade, native audio or complete quality acceptance. The original APK package and authorized signer remain mandatory. The host product source stays at `9508a2938cf76ea1dd1e90d1971df30dfedc9266`; this branch changes no active pin or workflow.

The observed native bd7 candidate has a separately investigated actual motor-audio regression result. No native checkout may be removed and no APK compilation should resume while that investigation is pending. Shared filesystem capacity must also be measured again before any execution. All paths and identities in a future private adapter configuration must match the actually agreed source at execution time.
