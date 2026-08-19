# Changelog

Pomembne spremembe projekta so dokumentirane tukaj. Projekt je trenutno v V1 razvojnem ciklu in še nima javno izdanih semantično verzioniranih releaseov.

## Unreleased — V1 polish

### Added

- app icon (`AppIcon`),
- sistemski, svetli in temni appearance način,
- izbira barve kategorije,
- grupiranje transakcij po dnevu/mesecu/letu,
- obdobja Napredka: mesec, leto, vse,
- varno trajno brisanje praznih računov.

### Changed

- UI uporablja semantične barve za prihodke, odhodke, prenose, račune in kategorije,
- privzeti račun za hitri vnos lahko uporabnik izbere; fallback je TRR oziroma prvi aktivni račun,
- arhiviranje računa ne vpliva na net worth ali zgodovino,
- Progress logika je ločena v `ProgressAnalytics` in presentation modele,
- `AppStorage` ključi so centralizirani,
- persistence operacije imajo ekspliciten error handling in rollback.

### Security

- plaintext JSON export je zamenjan z geselsko zaščitenim `.myfinancebackup`,
- PBKDF2-HMAC-SHA256, 210.000 iteracij, 16-byte salt, 256-bit key,
- AES-256-GCM authenticated encryption,
- restore validira payload pred zamenjavo trenutnih podatkov.

### Tests

- test target pokriva 15 unit testov za stanje, net worth, prenose, datumske meje, cashflow, kategorije, savings rate, pozitivne zneske in backup/restore.
