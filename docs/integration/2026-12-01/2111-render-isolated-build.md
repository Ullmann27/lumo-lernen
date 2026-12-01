# Render isolated checkout for LUMO 2111

Production rule: compare GitHub, GitLab and Render before further development or packaging; reconcile product changes on an isolated integration branch, bind every build provider to the identical host commit/tree and native pin, and do not deliver an older APK as a newer version. Preserve signing, profiles, existing modules and main; publish only verified actual bytes. GitLab CI configuration and Render infrastructure commits may differ, but must fetch and verify the same immutable product source.

Canonical host commit: b19ae6e02e8d19e521a9eef15f52c0cad941dd4d
Canonical host tree: 4a43ec5f08b39e9ca745240875be1268bf585961
Native Godot commit: c1468c5bccabf61eae1cb50920d47f685f40180e

Render deploys dep-dc7ba1cipgvc738k9b50 and dep-dc7balh7lnhs73b4mvs0 both stopped at the original clean-source check; clearing the cache did not resolve it. The adapter uses a separate detached worktree and invokes the untouched canonical render-android.sh. It records the actual Render infrastructure commit separately, preserves all existing tests and refuses replacement of an existing publication directory.

Local synthetic fixture checks: bash syntax passed; dirty outer tracked and untracked files preserved, clean inner source verified, fixture hash mismatch rejected, pre-existing output preserved. These fixtures were not Flutter, Godot or APK acceptance tests. No real APK is claimed.

GitLab source-provenance job 18525919499 passed 24 tests and verified the above commit/tree (10,026 tracked entries); child pipeline 3137485483 is the actual build path. A separate Kart cinematic draft requires its matching native implementation and remains excluded from the canonical candidate.

## Follow-up
GitLab child job 18525959205 fetched the exact previous source but failed on unreachable historical host baseline 549b9259608bb7b04cacccd65dcbab979bb2467d before tests. The canonical successor 1407cb669dbd7f3d115bd8ed2457649fdc6d93a0 / 6ec45364d64609b6726f9d603284f0faed8e0dd4 changes only the GitLab source-contract.json: refreshed exact source baseline, workflow hashes, native pin and request numbers. Original QA and test signing remain unchanged. GitLab pipeline 3137517412 now targets this successor. Render deployment dep-dc7bd14ipgvc738keasg failed before printing its canonical checkout marker, with no explicit cause in provider logs. The adapter now checks actual script blob bytes rather than incidental file mode changes and provides an explicit failure message. Synthetic fixture checks repeated with outer file mode modified (3/3 pass). All real build/runtime acceptance is pending.
