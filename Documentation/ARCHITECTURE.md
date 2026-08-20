# Arhitektura — My Finance V1.5.3

## 1. Arhitekturni cilj

My Finance je local-first iOS aplikacija. Arhitektura daje prednost pravilnim finančnim pravilom, razumljivemu toku podatkov, lokalni persistenci in varni postopni razširitvi.

```text
App lifecycle / navigation
          │
          ▼
     SwiftUI Views
          │
    ┌─────┴────────────────────┐
    ▼                          ▼
SwiftData Models        Feature analytics
    │                          │
    └───────────┬──────────────┘
                ▼
             Services
                │
                ▼
       Local SwiftData Store
```

Ni backenda, bančnih povezav ali third-party paketov.

## 2. Organizacija kode

### `App/`

- `MyFinanceApp.swift` — `@main`, SwiftData schema in globalni appearance.
- `AppRootView.swift` — onboarding, lokalni zaklep, zaščita app-switcher posnetka in odziv na `scenePhase`.
- `MainTabView.swift` — Pregled, Transakcije, centralni `+`, Napredek in Nastavitve.
- `LockView.swift` — zaklenjeno stanje.

### `Models/`

Persistentni SwiftData modeli:

- `Account`
- `Category`
- `FinanceTransaction`
- `BalanceSnapshot`
- `RecurringTransaction`
- `FinancialGoal`

`LocalInsight` je začasen presentation model in se ne shranjuje.

### `Features/`

Feature-based razdelitev:

```text
Features/
├── Accounts/
├── Dashboard/
├── Onboarding/
├── Progress/
├── Settings/
└── Transactions/
```

### `Services/`

- `FinanceCalculator` — stanje, net worth, prihodki, odhodki, prenosi in savings rate.
- `RecurringTransactionService` — datumski razpored, due rules, potrditev in preskok.
- `GoalService` — napredek, milestones, roki in potreben mesečni prispevek.
- `LocalInsightService` — lokalni, deterministični vpogledi.
- `DataIntegrityService` — preverjanje povezav pred brisanjem računov in kategorij.
- `BackupService` — serializacija, validacija, šifriranje in replace restore.
- `BiometricAuthService` — LocalAuthentication.
- `SeedService` — privzete kategorije.

## 3. Finančni invarianti

- Znesek transakcije je pozitiven; `TransactionType` določi predznak učinka.
- Transfer ima izvorni in ciljni račun, nima kategorije ter ne vpliva na income/expense.
- Začetno stanje ni prihodek.
- Prihodnji dogodki ne vplivajo na trenutno stanje.
- Datum transakcije ali recurring razporeda ne sme biti pred začetkom nobenega povezanega računa.
- Uporabljene kategorije ne smejo spremeniti vrste `income/expense`.
- Računa ali kategorije s povezavami ni dovoljeno trajno izbrisati; uporabnik jih arhivira.
- Aplikacija trenutno uporablja eno osnovno valuto in ne izvaja FX pretvorb.

## 4. Ponavljajoče transakcije

`RecurringTransaction` je razpored oziroma template, ne finančni dogodek. Stanje se spremeni šele, ko uporabnik potrdi zapadlo ponovitev in servis ustvari `FinanceTransaction`.

Razpored ohranja izvorni dan, na primer 31. januar → 28./29. februar → 31. marec.

## 5. Finančni cilji

Cilj podpira:

- ročno stanje,
- sledenje stanju povezanega računa,
- 25/50/75/100 % milestones,
- opcijski rok,
- izračun potrebnega mesečnega prispevka.

Napredek cilja se izračuna sproti. Brisanje povezanega računa je blokirano.

## 6. Napredek in lokalni vpogledi

`ProgressAnalytics` pripravi obdobja, cashflow, kategorije in trend premoženja. `LocalInsightService` iz teh podatkov sestavi prioritizirane vpoglede. Trenutni delni mesec se primerja z enakim delom prejšnjega meseca, ne s celotnim prejšnjim mesecem.

Vpogledi se ne shranjujejo in ne spreminjajo finančnih podatkov.

## 7. Data integrity

`DataIntegrityService` centralizira preverjanje povezav:

- račun → transakcije, transferji, snapshots, recurring pravila, cilji,
- kategorija → transakcije in recurring pravila.

UI pred destruktivno operacijo uporabi summary in uporabnika usmeri v arhiviranje.

## 8. Backup

V4 payload vsebuje:

- vse persistentne finančne modele,
- osnovno valuto,
- opcijski veljaven privzeti račun.

Pred izvozom in pred restore-om se preverijo ID-ji, vrste, zneski, povezave, valute, datumske meje in struktura transferjev. Restore je replace operacija z enim persistence boundaryjem in rollbackom ob napaki.

Stare payload verzije 1–3 ostanejo obnovljive.

## 9. Zasebnost

`amountsHidden` velja za dashboard, sezname transakcij, recurring pravila, račune, cilje in občutljive lokalne vpoglede. App lock uporablja guard pred podvojenim biometric pozivom in privacy cover, ko aplikacija ni aktivna.

## 10. Tehnični dolg pred V2

Pred večjim širjenjem podatkovnega modela je priporočljivo:

1. uvesti eksplicitni `VersionedSchema` in `SchemaMigrationPlan`,
2. razdeliti zelo velike view/service datoteke na manjše enote,
3. določiti strategijo za več valut oziroma FX,
4. omejiti polno nalaganje vseh transakcij, ko bo količina podatkov večja,
5. zamenjati `fatalError` ob odpiranju store-a z uporabniku prijaznim recovery tokom.
