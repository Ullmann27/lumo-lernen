# LUMO B – „Rechnen visuell erklärt“: Animations- und Stimm-Ebene (WIP)

Stand: 01.12.2026, Lumo B. Branch `lumo-b/rechnen-visuell`, Basis
`integration/lumo-grok-20261201` @ `29c16a35`. Draft-PR, nicht mergen ohne Freigabe.

## Abgrenzung

- **Didaktik (Rechenwege, Schrittmodell, Sprechtexte, Mitmach-Fragen) liefert Bot A.**
  B erfindet keine Rechenwege.
- Beim Start dieses Branches gab es **keinen offenen PR von A** mit einem neuen
  Schrittmodell (`gh pr list --base integration/lumo-grok-20261201`, 01.12.2026
  15:17 Wien: nur #593). `lumo-a/didaktik-motion` enthält nur Dokumente.
- Im Repo gibt es aber bereits ein eingechecktes Schrittmodell der modernen
  Nachhilfe: `NachhilfePlan` / `NachhilfeSchritt` / `NachhilfeAktion` in
  `lib/domain/tutoring/lumo_nachhilfe.dart` (+ `nachhilfe_rechenwege.dart`).
  B baut **darauf** auf und erfindet keine eigenen Aktionstypen.
- Die vorhandene Nachhilfe (`lumo_nachhilfe_screen.dart`, `fach_nachhilfe_screen.dart`,
  `guided_*` usw.) bleibt vollständig erhalten. B **ergänzt** nur.

## Schnittstelle (schmal, für A)

Siehe `lib/features/tutoring/rechnen_visuell/lumo_rechenweg_player.dart`.
Wird im Laufe des PRs ergänzt.
