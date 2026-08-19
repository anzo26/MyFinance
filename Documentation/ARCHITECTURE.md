# Arhitektura — My Finance V1

## 1. Cilj arhitekture

V1 je namenoma preprosta **local-first** iOS aplikacija. Arhitektura daje prednost razumljivosti, pravilnim finančnim izračunom, lokalni persistenci in možnosti postopne nadgradnje brez zgodnje uvedbe backenda ali kompleksnega arhitekturnega frameworka.

```text
App lifecycle / navigation
          │
          ▼
     SwiftUI Views
          │
    ┌─────┴───────────────┐
    ▼                     ▼
SwiftData Models     Feature analytics
    │                     │
    └──────────┬──────────┘
               ▼
            Services
               │
               ▼
      Local SwiftData Store
```

Aplikacija nima strežnika, bančnih povezav ali third-party paketov.

## 2. Organizacija source kode

### `App/`

- `MyFinanceApp.swift` — `@main`, SwiftData `ModelContainer`, globalni appearance.
- `AppRootView.swift` — onboarding, app lock in odziv na `scenePhase`.
- `MainTabView.swift` — glavna navigacija: Pregled, Transakcije, centralni `+`, Napredek, Nastavitve.
- `LockView.swift` — zaklenjeno stanje aplikacije.

### `Models/`

- `Account.swift`
- `Category.swift`
- `FinanceTransaction.swift`
- `BalanceSnapshot.swift`

Modeli vsebujejo persistentna domenska polja. Predstavitvena SwiftUI logika je iz modelov odstranjena in živi v `Utilities/`.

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

`Progress` ima dodatno ločeno analitično plast (`ProgressAnalytics`) in presentation modele, da se izračuni ne podvajajo po posameznih karticah.

### `Services/`

- `FinanceCalculator` — centralna finančna pravila in agregacije.
- `BackupService` — serializacija, validacija, šifriranje, dešifriranje in restore.
- `BiometricAuthService` — LocalAuthentication wrapper.
- `SeedService` — inicializacija privzetih kategorij in migracija manjkajočih barv.

### `Components/`

Ponovno uporabne UI komponente, npr. `SummaryCard`, `TransactionRow`, `CategoryIconBadge`, `AccountIconBadge`, `EmptyStateView`.

### `Utilities/`

- centralizirani `AppStorageKeys`,
- datumskie helper funkcije,
- formatiranje denarja,
- SwiftUI presentation razširitve za modele/enume.

## 3. SwiftData schema

`MyFinanceApp` registrira štiri modele:

```swift
Schema([
    Account.self,
    Category.self,
    FinanceTransaction.self,
    BalanceSnapshot.self
])
```

Store je persistenten (`isStoredInMemoryOnly: false`).

### Account

Glavna polja:

- `id: UUID`
- `name: String`
- `typeRawValue: String`
- `currencyCode: String`
- `openingBalance: Decimal`
- `createdAt: Date`
- `sortOrder: Int`
- `isArchived: Bool`

Tipi računov: TRR, varčevanje, gotovina, investicije, drugo.

### Category

Glavna polja:

- `id: UUID`
- `name: String`
- `icon: String` (SF Symbol)
- `typeRawValue: String`
- `sortOrder: Int`
- `isArchived: Bool`
- `colorKey: String?`

`colorKey` je opcijski zaradi združljivosti z že obstoječimi SwiftData store-i, ki so nastali pred uvedbo barv kategorij.

### FinanceTransaction

Glavna polja:

- `id: UUID`
- `typeRawValue: String`
- `amount: Decimal`
- `date: Date`
- `note: String`
- `createdAt: Date`
- `updatedAt: Date`
- `account: Account?`
- `transferAccount: Account?`
- `category: Category?`

Relacije uporabljajo `.nullify`, zato aplikacijska logika dodatno preprečuje brisanje računov, ki imajo povezane transakcije ali posnetke.

### BalanceSnapshot

Model vsebuje:

- `id`
- `account`
- `date`
- `balance`

V V1 je pripravljen v shemi in backupu, trenutni graf zgodovine neto premoženja pa se izračuna iz začetnih stanj in transakcij.

## 4. Finančna pravila

### Stanje računa

```text
opening balance
+ income
- expense
- outgoing transfers
+ incoming transfers
```

`FinanceCalculator.balance` upošteva samo transakcije do izbranega `upTo` datuma ter ignorira zapise pred dnevom odprtja računa.

### Neto premoženje

Neto premoženje je vsota stanj vseh računov. Arhivirani računi ostanejo vključeni, ker arhiviranje predstavlja samo stanje UI/upravljanja in ne finančnega dogodka.

### Prenos

Prenos:

- zmanjša stanje izvornega računa,
- poveča stanje ciljnega računa,
- ne šteje med prihodke,
- ne šteje med odhodke,
- ne spremeni skupnega neto premoženja.

### Začetno stanje

Začetno stanje je izhodiščna vrednost računa in nikoli ne šteje kot prihodek.

### Zneski

`FinanceTransaction.amount` se vedno shrani kot pozitivna magnituda. `TransactionType` določa finančni predznak in pomen.

### Datumske omejitve

Pri novem ali urejenem vnosu:

- datum ne sme biti v prihodnosti,
- datum ne sme biti pred dnevom odprtja izbranega računa,
- prenos mora biti časovno veljaven za izvorni in ciljni račun.

## 5. Dashboard in analitika

### Dashboard

`DashboardView` prikazuje:

- trenutno neto premoženje,
- spremembo neto premoženja v tekočem mesecu,
- prihodke tekočega meseca,
- odhodke tekočega meseca,
- stopnjo prihranka,
- do štiri aktivne račune,
- do pet zadnjih transakcij.

### Progress

`ProgressView` omogoča obdobja:

- mesec,
- leto,
- vse.

Sekcije:

- Pregled,
- Cashflow,
- Kategorije.

`ProgressAnalytics` iz osnovnih podatkov izračuna obdobje, prihodke, odhodke, prihranek, savings rate, net worth, spremembo net worth, porabo po kategorijah, zgodovino grafov in lokalni insight.

## 6. Upravljanje računov

Račun je mogoče:

- ustvariti,
- urediti,
- arhivirati,
- ponovno aktivirati,
- trajno izbrisati samo, če nima transakcij ali `BalanceSnapshot` povezav.

Če je izbris blokiran, aplikacija uporabnika usmeri v arhiviranje. Če je izbrisan ali arhiviran privzeti račun za hitri vnos, se nastavitev privzetega računa počisti.

## 7. Persistenca in error handling

Ročna shranjevanja uporabljajo `do/try/catch`. Ob napaki se izvede `modelContext.rollback()` in uporabniku se prikaže sporočilo.

Pri restore-u backupa se payload najprej validira. Autosave je med zamenjavo začasno izklopljen, končni persistence boundary pa je en kontroliran `save()`.

## 8. Nastavitve

`@AppStorage` ključi so centralizirani v `AppStorageKeys`:

- onboarding completed,
- biometric lock enabled,
- base currency,
- default transaction account,
- appearance mode.

Podprti appearance načini so sistemski, svetli in temni.

## 9. Seed podatki

`SeedService` ob prvem zagonu doda privzete kategorije prihodkov in odhodkov. Če obstoječa kategorija iz starejšega store-a še nima veljavne barve, ji servis dodeli predlagano barvo brez brisanja uporabniških podatkov.

## 10. Razširljivost

Sedanja razdelitev omogoča kasnejšo uvedbo:

- ciljev in milestones,
- recurring transactions,
- holdings in investicijske analitike,
- liabilities,
- iCloud synca,
- widgetov,
- dodatnih platformskih integracij.

Pred večjo V2 širitvijo je smiselno ponovno oceniti, ali feature complexity že upraviči eksplicitne repository/use-case plasti ali ločene persistence DTO-je. Za trenutni V1 dodatna abstrakcija ni potrebna.
