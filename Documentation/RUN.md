# Zagon projekta — My Finance V2 foundation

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
- V2 foundation: razvojni milestone; marketing verzijo za končni V2 release določimo pozneje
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

Po vključitvi V2 foundation pričakuj 55 unit testov: 46 obstoječih + 9 novih.

## Backup smoke test

1. Ustvari račun, recurring pravilo in cilj.
2. Nastavi valuto in privzeti račun.
3. Izvozi `.myfinancebackup` z najmanj 12-znakovnim geslom.
4. Spremeni podatke.
5. Obnovi backup.
6. Preveri podatke, valuto in privzeti račun.
7. Preveri, da Face ID/appearance/privacy nastavitve niso bile prepisane.

## Device family

Projekt je trenutno nastavljen za iPhone in iPad, vendar ima samo portrait orientation in UX ni dokumentirano preverjen na iPadu. Za V1.5.4/V2 foundation nastavi **Devices = iPhone**, razen če izvedeš ločen iPad QA in dodaš ustrezne orientation nastavitve.

## Pred distribucijo

- izvedi celoten `TEST_CHECKLIST.md`,
- preveri signing/provisioning,
- preveri privacy metadata,
- preveri aktualne Apple zahteve za encryption export compliance,
- arhiviraj release build na fizičnem macOS/Xcode okolju.
