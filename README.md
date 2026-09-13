# My Finance

Local-first iOS aplikacija za osebne finance, denarni tok, ponavljajoče transakcije, finančne cilje in razvoj premoženja.

**Status:** V2.0.1 investment UX candidate
**Platforma:** iPhone, iOS 17+
**UI:** SwiftUI
**Persistenca:** SwiftData
**Zunanje odvisnosti:** brez third-party paketov
**Backend / bančne povezave:** ne

## Kaj aplikacija omogoča

- račune: TRR, varčevanje, gotovina, investicije in drugo,
- prihodke, odhodke in prenose med lastnimi računi,
- kategorije z vizualnim izborom SF Symbols ikon, iskanjem in lastnimi barvami,
- iskanje, filtre in grupiranje transakcij,
- ponavljajoče transakcije z ročno potrditvijo ali preskokom,
- dashboard z neto premoženjem, mesečnim cashflowom in stopnjo prihranka,
- Napredek po mesecu, letu ali celotnem obdobju,
- finančne cilje z ročnim sledenjem ali sledenjem stanju računa,
- milestones 25 %, 50 %, 75 % in 100 %,
- lokalno izračunane finančne vpoglede brez AI-ja in brez strežnika,
- Face ID / Touch ID / geslo naprave,
- skrivanje finančnih zneskov,
- ročno premoženje in obveznosti z vključitvijo v neto premoženje,
- investicijske pozicije z nakupi, prodajami, realized/unrealized P&L ter ročno zgodovino cen,
- šifriran, verzioniran backup in restore.

Vsi finančni podatki ostanejo v lokalnem SwiftData store-u. Aplikacija nima uporabniških računov, strežnika, bančnega synca ali iCloud sinhronizacije.

## Finančna pravila

Poslovna logika je centralizirana v servisih, predvsem v `FinanceCalculator`.

```text
stanje računa = začetno stanje
              + prihodki
              - odhodki
              + prejeti prenosi
              - poslani prenosi
```

Ključna pravila:

- začetno stanje računa ni prihodek,
- prenos med lastnimi računi ni prihodek ali odhodek,
- prenos ne spremeni skupnega neto premoženja,
- znesek transakcije je shranjen kot pozitivna magnituda,
- prihodnji zapisi ne vplivajo na trenutno stanje,
- transakcija ali razpored ne more biti pred začetnim datumom povezanega računa,
- ponavljajoče pravilo samo po sebi ne spremeni stanja; pravo transakcijo ustvari šele potrditev,
- analitika in vpogledi se računajo iz osnovnih podatkov in se ne shranjujejo kot podvojeno stanje.

## Arhitektura

Projekt uporablja razumljivo feature-based strukturo:

```text
SwiftUI Views
      │
      ├── Features / Components
      │
      ▼
SwiftData Models
      │
      ├── FinanceCalculator
      ├── RecurringTransactionService
      ├── GoalService
      ├── ProgressAnalytics
      ├── LocalInsightService
      ├── DataIntegrityService
      ├── PersistenceController
      ├── WealthCalculator
      ├── InvestmentCalculator
      ├── InvestmentAnalytics
      ├── InvestmentHistory
      ├── HoldingPriceHistoryService
      ├── ManualWealthHistoryService
      ├── WealthHistory
      ├── BackupService
      └── BiometricAuthService
      │
      ▼
Local SwiftData Store
```

Podrobnosti: [`Documentation/ARCHITECTURE.md`](Documentation/ARCHITECTURE.md).

## Podatkovni model

| Model | Namen |
|---|---|
| `Account` | račun, valuta, začetno stanje in arhiviranost |
| `Category` | kategorija prihodka ali odhodka z ikono in barvo |
| `FinanceTransaction` | prihodek, odhodek ali prenos |
| `BalanceSnapshot` | zgodovinski posnetek stanja |
| `RecurringTransaction` | razpored oziroma predloga ponavljajoče transakcije |
| `FinancialGoal` | finančni cilj z ročnim ali account-based napredkom |
| `Asset` | ročno vrednoteno nefinančno premoženje za V2 |
| `Liability` | dolg oziroma druga finančna obveznost za V2 |
| `Holding` | investicijska pozicija z ročnim trenutnim vrednotenjem |
| `InvestmentTransaction` | audit zgodovina nakupov in prodaj pozicije |
| `HoldingPriceSnapshot` | datirana ročna cenitev ene investicijske enote |
| `AssetValueSnapshot` | datirana vrednost ročnega premoženja |
| `LiabilityBalanceSnapshot` | datirano stanje obveznosti |

`LocalInsight` je presentation model in ni SwiftData entiteta. Vpogledi se vedno izračunajo sproti.

## Zagon

1. Odpri `MyFinance.xcodeproj`.
2. Izberi scheme **MyFinance**.
3. Izberi iPhone Simulator z iOS 17+.
4. Zaženi z **Cmd-R**.
5. Zaključi onboarding.
6. Dodaj prvi račun v **Nastavitve → Računi**.

Za fizični iPhone izberi svoj signing Team. Bundle identifier aplikacije je `com.anzo.MyFinance`.

Podrobnosti: [`Documentation/RUN.md`](Documentation/RUN.md).

## Build in testi

V Xcode zaženi:

```text
Product → Clean Build Folder
Product → Build
Product → Test (Cmd-U)
```

V2.0.1 candidate vsebuje **133 unit testov**. Poleg obstoječih finančnih pravil pokrivajo avtomatske migracijske poti, price-history bootstrap, moving-average cost basis, realized/unrealized P&L, historical portfolio valuation, portfolio allocation/ranking/concentration, preprečevanje oversella, broker-cash settlement, vključitev investicij v finančni trend ter Backup V9/restore.

Ročni regresijski scenariji: [`Documentation/TEST_CHECKLIST.md`](Documentation/TEST_CHECKLIST.md).

## Varnost in backup

Backup uporablja:

- geslo z najmanj 12 znaki,
- PBKDF2-HMAC-SHA256 z 210.000 iteracijami,
- 16-bajtni naključni salt,
- 256-bitni ključ,
- AES-256-GCM,
- format `.myfinancebackup`,
- payload version 9 z restore podporo za payload verzije 1–9.

V9 backup vsebuje finančne modele, vključno z `Asset`, `Liability`, `Holding`, zgodovino `InvestmentTransaction`, `HoldingPriceSnapshot`, `AssetValueSnapshot` in `LiabilityBalanceSnapshot`, osnovno valuto ter veljaven privzeti račun za hiter vnos. Face ID, videz in nastavitev skritih zneskov ostanejo nastavitve posamezne naprave. Payload se validira že pred izvozom in ponovno pred restore-om.

Podrobnosti: [`Documentation/SECURITY.md`](Documentation/SECURITY.md).

## Trenutne omejitve

- samo iOS/iPhone,
- brez bančnega synca,
- brez backenda in uporabniških računov,
- brez iCloud synca,
- brez menjalnih tečajev in večvalutnega net worth izračuna,
- investicijski račun predstavlja brokerski cash; settled Buy/Sell vplivata na cash stanje, vendar ne na income/expense analitiko,
- tržne cene in zgodovinske cenitve se vnašajo ročno; ni market-data API-ja,
- brez widgetov in Apple Watch podpore.

Naslednji korak je V2.0.1 investment UX device QA in nato `develop → main` ter tag `v2.0.1`.

## Projektna struktura

```text
MyFinance/
├── MyFinance.xcodeproj/
├── MyFinance/
│   ├── App/
│   ├── Components/
│   ├── Features/
│   ├── Models/
│   ├── Services/
│   └── Utilities/
├── MyFinanceTests/
├── Documentation/
├── Scripts/
└── README.md
```

## Verzija

Trenutni V2.0.1 candidate je pripravljen kot:

- Marketing Version: `2.0.1`
- Build: `4`
- Deployment Target: `iOS 17.0`
- Bundle Identifier: `com.anzo.MyFinance`
- Devices: `iPhone`
- SwiftData schema: `3.3.0`
- Backup payload: `V9`

Podrobnosti poenostavitve: [`Documentation/V2_0_1_INVESTMENT_UX.md`](Documentation/V2_0_1_INVESTMENT_UX.md). Release QA: [`Documentation/V2_0_1_RELEASE_READINESS.md`](Documentation/V2_0_1_RELEASE_READINESS.md).
