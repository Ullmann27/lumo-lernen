# Actual Android evidence from candidate 2102

These files are exact, unedited bytes from the failed Android-emulator tour.
They are test fixtures for current visible UI labels and screenshot OCR, not
evidence that the complete tour passed.

- Repository: `Ullmann27/lumo-lernen`
- Source: `0354776482013480e889b52c9f1b00a641ac9b45`
- Version: `0.15.19+2102`
- Workflow run: [46272889121](https://github.com/Ullmann27/lumo-lernen/actions/runs/46272889121)
- Android job: [141382320263](https://github.com/Ullmann27/lumo-lernen/actions/runs/46272889121/job/141382320263)
- Artifact: [LUMO-ANDROID-TOUR-46272889121, ID 15317070292](https://github.com/Ullmann27/lumo-lernen/actions/runs/46272889121/artifacts/15317070292)
- Original ZIP size: `34092596` bytes
- Original ZIP SHA-256: `d28c5b25937a924e6a95151b6fa20b4e322b7f6bd40e95b6e48780f9ab10c28b`
- Examined x86_64 APK SHA-256: `627b9ef9ba5ddce849465461799df3c46bdbb3998e09145c4acc9e812d04e73c`
- Godot pin: `76e9da9c572ddfdb050a7e5f7da3479cf8086515`

| Fixture | Original ZIP member | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| `workshop_hub.xml` | `tour/atelier-hub-0.xml` | 23344 | `7b27fca92fb83b78778651867cbe9e5fd71defbf253783185fc49437cc5e2599` |
| `original_campaigns.xml` | `tour/native-starts/work/treasure/treasure-1-3.xml` | 27697 | `8cea681ff3440f0b81468e219a936125f2bdcad3ca9cea87b3d602d50464e885` |
| `skypost_return.png` | `tour/skypost-return-search.png` | 353432 | `c05f3a1b57585be33e61858ebffe1fdb649d2d4af511eb50bb9b25148859b664` |

The XML shows the actual `Lumos Lernwerkstatt` heading, enabled Zehnerbrücke
card, and the three original campaigns as enabled multiline ListTiles. The
PNG is a 1080 × 2400 actual Android frame with a fully visible cyan-bordered
`Zur Spielewelt` button after a completed Sternenpost free flight.

The regressions reject missing model/return evidence and mismatched captions.
In-memory OCR masks only isolate existing pixels; the stored source PNG is
unchanged, and no fixed press coordinate is added to the production probe.
