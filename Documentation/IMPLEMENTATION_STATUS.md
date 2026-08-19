# Implementation status — V1

## Trenutno stanje

Projekt vsebuje delujočo V1 source strukturo, Xcode projekt, shared scheme, test target, build verification skript, app icon in projektno dokumentacijo.

### Tehnični podatki

- 37 Swift source datotek skupaj z unit testi,
- 15 unit test metod,
- iOS deployment target 17.0,
- SwiftUI + SwiftData,
- brez third-party Swift Package odvisnosti,
- shared scheme `MyFinance`,
- `MyFinanceTests` je vključen v TestAction,
- `AppIcon` asset je konfiguriran v targetu.

## Implementirane V1 izboljšave

- centralizirana finančna pravila v `FinanceCalculator`,
- zaščita pred vplivom prihodnjih/prezgodnjih transakcij,
- arhivirani računi ostanejo del finančne zgodovine,
- varno brisanje samo praznih računov,
- `ProgressAnalytics` loči analitiko od view kode,
- stabilni identifikatorji za grafe/agregate,
- centralizirani `AppStorageKeys`,
- barve kategorij so persistentne in migracijsko združljive,
- persistence napake uporabljajo `rollback`,
- šifriran backup z validacijo pred restore-om,
- light/dark/system appearance,
- app icon.

## Preverjanje

Na macOS/Xcode okolju je priporočeni gate pred merge/release:

```bash
./Scripts/verify.sh
```

Nato:

```text
Product → Test (Cmd-U)
```

in ročni scenariji iz `TEST_CHECKLIST.md`.

## Znane omejitve

Tehnični scope ostaja V1: brez backenda, bank synca, iCloud synca, FX konverzije, recurring transactions, ciljev in naprednega investment modela.
