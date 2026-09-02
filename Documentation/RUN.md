# Zagon projekta — My Finance V2 development

## Zahteve

- macOS,
- Xcode z iOS 17 SDK ali novejšim,
- iPhone Simulator ali fizični iPhone z iOS 17+.

Projekt nima third-party Swift Package odvisnosti.

## Projektni podatki

- scheme: `MyFinance`
- deployment target: `iOS 17.0`
- bundle identifier: `com.anzo.MyFinance`
- stabilna osnova: `V1.5.4`
- trenutni milestone: V2 full net worth history / release candidate; marketing verzijo za končni V2 release določimo pozneje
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

Po vključitvi V2 full net worth history milestone-a pričakuj **129 unit testov**.

## Backup smoke test

1. Ustvari račun, recurring pravilo, cilj, asset, liability in investicijsko pozicijo.
2. Poziciji dodaj vsaj en nakup in eno delno prodajo, več datiranih cenitev ter vsaj dve zgodovinski Asset/Liability vrednotenji.
3. Nastavi valuto in privzeti račun.
4. Izvozi V9 `.myfinancebackup` z najmanj 12-znakovnim geslom.
5. Spremeni ali izbriši podatke.
6. Obnovi backup.
7. Preveri račune, recurring, cilje, asset, liability, holding, buy/sell zgodovino, price history, Asset/Liability history, settlement račune, brokerski cash, P&L, valuto in privzeti račun.
8. Preveri, da Face ID/appearance/privacy nastavitve niso bile prepisane.
9. Dodatno preveri restore starega V5, V6, V7 in V8 backupa na simulatorju/testni kopiji; replace restore namerno odstrani podatke, ki jih zgodovinski format ni vseboval.

## Device family

Projekt je trenutno nastavljen za iPhone in iPad, vendar ima samo portrait orientation in UX ni dokumentirano preverjen na iPadu. Za trenutni V2 development build nastavi **Devices = iPhone**, razen če izvedeš ločen iPad QA in dodaš ustrezne orientation nastavitve.

## Pred distribucijo

- izvedi celoten `TEST_CHECKLIST.md`,
- preveri signing/provisioning,
- preveri privacy metadata,
- preveri aktualne Apple zahteve za encryption export compliance,
- arhiviraj release build na fizičnem macOS/Xcode okolju.

## V2 final validation

Pred merge v `main` zaženi vseh 129 testov in izvedi device QA iz `V2_RELEASE_READINESS.md`.
