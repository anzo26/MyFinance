# Implementation status — V2 wealth management

## Trenutno stanje

Projekt temelji na stabilni V1.5.4 osnovi in ima zaključena prva dva V2 razvojna milestone-a:

- eksplicitni `VersionedSchema` in migracijski plan V1 → V2,
- modela `Asset` in `Liability`,
- `WealthCalculator`,
- Backup V5 z restore podporo za payload verzije 1–5,
- asset/liability CRUD vmesnik z arhiviranjem in brisanjem,
- Dashboard net worth vključuje ročno premoženje in obveznosti.

## Tehnični podatki

- iOS deployment target 17.0,
- SwiftUI + SwiftData,
- brez third-party paketov,
- shared scheme `MyFinance`,
- test target `MyFinanceTests`,
- 60 unit test metod,
- payload backup version 5,
- SwiftData current schema `MyFinanceSchemaV2`.

## Release gate za ta milestone

Na macOS/Xcode okolju:

```text
Product → Clean Build Folder
Product → Build
Product → Test
```

Nato preveri `V2_WEALTH_MANAGEMENT.md` QA scenarije in celoten `TEST_CHECKLIST.md` na simulatorju ter fizičnem iPhonu.

## Znane omejitve

- ni backenda, bank synca ali iCloud synca,
- ni večvalutnega izračuna in menjalnih tečajev,
- investicijske pozicije/holdings še niso modelirane,
- ročno premoženje nima zgodovine cenitev,
- obseg podatkov se trenutno analizira in filtrira predvsem v pomnilniku.

## Naslednji korak

Holding model, pozicijske transakcije, osnovni P&L in Backup V6.
