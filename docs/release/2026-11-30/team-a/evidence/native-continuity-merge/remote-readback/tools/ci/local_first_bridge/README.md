# Supplied Local-First Git Bridge

`git_bridge.py` and `test_git_bridge.py` are unchanged files from the user's
`Local_First_Git_Bridge.zip` (SHA-256
`6ffc19de8e2d237229874a423e82a83d4c2a3408c9ad650f5adeb3ecd65a5350`).
Their bytes are retained so future reviews can compare them with the supplied archive.

For LUMO exports/imports use `../local_first_handoff.py`. That entry point adds
the explicit LUMO repository/commit binding. The generic upstream `sync` action
is not the LUMO remote synchronization entry point: it does not preserve every
destination head/tag before a push. Use the existing, stronger
`../git_transport.py` for that operation and its read-back parity receipt.

A bundle covers Git objects for the selected branch/history. It does not include
external LFS payloads, untracked production resources, toolchains, signing keys
or APK/device evidence. An incremental bundle requires its exact base commit.
This helper is not permission to delete repositories or branches.
