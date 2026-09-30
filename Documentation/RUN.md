# Zagon projekta — My Finance V2

## Zahteve

- macOS,
- Xcode z iOS 17 SDK ali novejšim,
- iPhone Simulator ali fizični iPhone z iOS 17+.

Projekt nima third-party Swift Package odvisnosti.

## Projektni podatki

- scheme: `MyFinance`
- deployment target: `iOS 17.0`
- bundle identifier: `com.anzo.MyFinance`
- current candidate: `2.0.1 (4)`
- SwiftData schema: `3.3.0`
- backup payload: `V9`
- app icon: `AppIcon`

## Zagon

1. Odpri `MyFinance.xcodeproj`.
2. Izberi scheme `MyFinance`.
3. Izberi iPhone destination.
4. Zaženi z `Cmd-R`.
5. Zaključi onboarding in dodaj prvi račun.

Za fizično napravo v **Signing & Capabilities** izberi svoj Team.

## Build in testi

```text
Product → Clean Build Folder
Product → Build
Product → Test (Cmd-U)
```

Za V2.0.1 candidate pričakuj **140 unit testov**.

## Backup smoke test

1. Ustvari TRR, investicijski račun, recurring pravilo, cilj, asset in liability.
2. Naredi transfer TRR → Investicije in nato na investicijskem računu uporabi `Posodobi vrednost`.
3. Dodaj vsaj dve datirani vrednosti investicijskega računa ter dve Asset/Liability vrednotenji.
4. Nastavi valuto in privzeti račun.
5. Izvozi V9 `.myfinancebackup` z najmanj 12-znakovnim geslom.
6. Spremeni ali izbriši podatke.
7. Obnovi backup in preveri račune, transakcije, BalanceSnapshot zgodovino investicij, recurring, cilje, Asset/Liability history, valuto in privzeti račun.
8. Preveri, da Face ID/appearance/privacy nastavitve niso bile prepisane.
9. Na testni kopiji preveri tudi restore starega backupa z legacy holdings.

## Device family

Projekt je nastavljen za **iPhone** (`TARGETED_DEVICE_FAMILY = 1`) in portrait orientation. iPad ni del V2.0 release scope-a.

## Pred distribucijo

- izvedi celoten `TEST_CHECKLIST.md`,
- preveri signing/provisioning,
- preveri privacy metadata,
- preveri aktualne Apple zahteve za encryption export compliance,
- arhiviraj release build na fizičnem macOS/Xcode okolju.

## V2 final validation

Pred V2.0.1 merge-em v `main` zaženi vseh 140 testov in izvedi device QA iz `V2_0_1_RELEASE_READINESS.md`.
