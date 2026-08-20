# Implementation status — V1.5.3

## Trenutno stanje

Projekt ima zaključeno V1.5 funkcionalnost:

- stabilno finančno jedro,
- ponavljajoče transakcije,
- finančne cilje in milestones,
- lokalne vpoglede,
- šifriran backup,
- data-integrity in privacy polish.

## Tehnični podatki

- iOS deployment target 17.0,
- SwiftUI + SwiftData,
- brez third-party paketov,
- shared scheme `MyFinance`,
- test target `MyFinanceTests`,
- 46 unit test metod po V1.5.3,
- payload backup version 4 z restore podporo za verzije 1–3.

## Zaključni release gate

Na macOS/Xcode okolju:

```text
Product → Clean Build Folder
Product → Build
Product → Test
```

Nato izvedi celoten `TEST_CHECKLIST.md` na simulatorju in vsaj enem fizičnem iPhonu v light/dark načinu.

## Projektne nastavitve pred tagom

- Marketing Version: `1.5.3`
- Build: povečaj iz `1` na naslednjo zaporedno številko
- Bundle identifier aplikacije: `com.anzo.MyFinance`
- Targeted Device Family: priporočeno samo iPhone, dokler iPad ni posebej preverjen

## Znane omejitve

- ni backenda, bank synca ali iCloud synca,
- ni večvalutnega izračuna in menjalnih tečajev,
- ni holdings/liabilities modela,
- SwiftData schema še nima eksplicitnega migration plana,
- obseg podatkov se trenutno analizira in filtrira v pomnilniku.
