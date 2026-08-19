# Zagon projekta

## Zahteve

- macOS,
- Xcode z iOS 17 SDK ali novejšim,
- iPhone Simulator ali fizični iPhone z iOS 17+.

Projekt nima third-party Swift Package odvisnosti.

## Osnovni projektni podatki

- scheme: `MyFinance`
- deployment target: `iOS 17.0`
- Swift language version: `5.0`
- marketing version: `1.0`
- build: `1`
- privzeti bundle identifier: `com.example.MyFinance`
- app icon asset: `AppIcon`

## Zagon v Simulatorju

1. Odpri `MyFinance.xcodeproj`.
2. Preveri, da je izbran scheme `MyFinance`.
3. Izberi iPhone Simulator z iOS 17+.
4. Zaženi z **Cmd-R**.
5. Zaključi onboarding.
6. V **Nastavitve → Računi** dodaj prvi račun.

## Zagon na fizičnem iPhonu

1. Poveži iPhone z Macom.
2. V Xcode odpri target `MyFinance`.
3. Odpri **Signing & Capabilities**.
4. Izberi svoj Apple Developer Team.
5. Če je potrebno, spremeni `com.example.MyFinance` v lasten unikaten bundle identifier.
6. Izberi iPhone kot run destination.
7. Zaženi z **Cmd-R**.

Za osebno testiranje na lastni napravi je dovolj tudi običajen Apple ID z omejitvami brezplačnega provisioning profila; za App Store distribucijo je potreben ustrezen Apple Developer program.

## Build preverjanje iz Terminala

Iz korena projekta:

```bash
./Scripts/verify.sh
```

Skript izvede `build-for-testing` za generični iOS Simulator brez code-signing zahteve.

## Unit testi

V Xcode:

```text
Product → Test
Cmd-U
```

Test target je `MyFinanceTests` in je vključen v shared scheme.

## SwiftData in persistence

Podatki se shranjujejo lokalno v persistenten SwiftData store. Po prvem buildu izvedi obvezni persistence smoke test iz `TEST_CHECKLIST.md`.

## Face ID / Touch ID / geslo naprave

Zaklep vklopi v **Nastavitve → Varnost**. Naprava mora imeti konfigurirano ustrezno lokalno avtentikacijo.

Za Face ID ima projekt nastavljen `NSFaceIDUsageDescription`.

## Backup

### Izvoz

1. Odpri **Nastavitve → Backup in podatki**.
2. Izberi **Izvozi šifriran backup**.
3. Vnesi geslo z najmanj 12 znaki in ga potrdi.
4. Shrani `.myfinancebackup` datoteko.
5. Geslo shrani ločeno na varno mesto.

### Obnova

1. Izberi **Obnovi iz šifriranega backupa**.
2. Izberi `.myfinancebackup` datoteko.
3. Vnesi pravilno geslo.
4. Aplikacija preveri šifriranje, avtentičnost in strukturo payload-a.
5. Po validaciji potrdi **Obnovi in zamenjaj**.

Restore je **replace**, ne merge.

## Pogoste težave

### Signing napaka

Na fizični napravi preveri Team in unikaten bundle identifier. Simulator praviloma ne zahteva code signing nastavitev.

### Testi se ne pojavijo

Preveri, da je izbran shared scheme `MyFinance` in da `MyFinanceTests` ni izključen v `Edit Scheme → Test`.

### App icon se ne prikaže

V target Build Settings mora biti `Asset Catalog App Icon Set Name = AppIcon`. V projektu je `Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` že vključen.

## Pred distribucijo

Pred App Store izdajo:

- zamenjaj `com.example.MyFinance`,
- nastavi signing/provisioning,
- preveri app metadata in privacy informacije,
- preveri aktualne Apple zahteve glede encryption export compliance,
- izvedi celoten regresijski checklist na fizični napravi.
