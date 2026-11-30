# Initial evidence and its limits

## Current source

GitHub PR577 was read directly. Its product parent is
`083b11b39b15cba265f6ccdad4113b974349ef5e`; the checkout at
`7c2e5b045c1f198fe418792fbb5779237269cc6b` contains that source and production
documentation. Initial `git status --porcelain` is empty. Source commit and
native pin are recorded in the shared coordination document.

## Reproduced reset defect

The unchanged current Kotlin `clearGameEvents` branch was compiled with a
small JVM boundary adapter and the original Java backup ownership policy.
JDK21 and Kotlin2.0.20 were used. Real temporary owned saves were created.
Two legacy examples were removed, ten newer owned examples survived despite
success(true), and the unrelated control was preserved. This demonstrates
file-selection behavior, not an Android UI/device run.

## Existing package, not freshly rebuilt here

Original reports at commit `4231478f1659b253d1cda8d0fe2ef79798cf8bd7`, under
`docs/evidence/local-apk-toolchain-20261130/independent-2109-and-reuse/2110-recovered-package/`,
identify the existing ARM64 2110 preview as 738346182 bytes, SHA-256
`1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608`.
The source is host `2f8c667041303768eedf3cf308c98bc511a7101e`, native
`9616e292c468cea6022351d0eae527248b30d3bf`.
Original device status is not_performed and release_accepted is false.
Reading these reports is not a new binary or device verification.

## Official Android/store sources opened on 30 November 2026

- Target API: https://support.google.com/googleplay/android-developer/answer/11926878?hl=en
  New smartphone apps and updates require API36 from 31 August 2026.
- Play sizes: https://support.google.com/googleplay/android-developer/answer/9859372?hl=en
  Current base-module limit is 500 MB compressed download; bundletool is an
  approximation and Play Console is authoritative. APK file size alone is
  not the corresponding device-specific bundle download measurement.
- 16K: https://developer.android.com/guide/practices/page-sizes
  Includes ELF/ZIP checks and actual 16K runtime verification. Current page
  names 1 February 2027 for blocking unsupported updates; do not substitute
  historical deadlines or infer device compatibility from alignment alone.
- Samsung: https://developer.samsung.com/galaxy-store/faq.html
  Requires a separate package/delivery assessment; its AAB route creates a
  universal APK and does not support PAD/PFD.

No Play Console or Seller Portal account status has been verified here.
No final AAB, store sign-off, physical performance or production key is claimed.
