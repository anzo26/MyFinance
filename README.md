# My Finance

Local-first iOS aplikacija za osebne finance, denarni tok, ponavljajoče transakcije, finančne cilje in razvoj premoženja.

**Status:** V2 historical portfolio valuation — development on top of V1.5.4
**Platforma:** iPhone, iOS 17+
**UI:** SwiftUI
**Persistenca:** SwiftData
**Zunanje odvisnosti:** brez third-party paketov
**Backend / bančne povezave:** ne

## Kaj aplikacija omogoča

- račune: TRR, varčevanje, gotovina, investicije in drugo,
- prihodke, odhodke in prenose med lastnimi računi,
- kategorije z lastnimi SF Symbols ikonami in barvami,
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

Trenutni V2 milestone vsebuje **129 unit testov**. Poleg obstoječih finančnih pravil pokrivajo avtomatske migracijske poti, price-history bootstrap, moving-average cost basis, realized/unrealized P&L, historical portfolio valuation, portfolio allocation/ranking/concentration, preprečevanje oversella, broker-cash settlement, vključitev investicij v finančni trend ter Backup V9/restore.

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

Naslednji korak je zaključni V2 release QA, version/build nastavitev in priprava `develop → main`.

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

Stabilna osnova za ta razvojni korak je **V1.5.4**. V2 foundation in wealth management sta razvojna milestone-a; marketing verzije še ni treba dvigniti na 2.0, dokler niso zaključeni holdings, investicijska analiza in V2 release QA.

Ostane:

- Deployment Target: `iOS 17.0`
- Bundle Identifier: `com.anzo.MyFinance`
- Devices: `iPhone`, dokler iPad UI ni posebej preverjen in podprt

### Investment Cash Integration

Buy/Sell se lahko poravna prek investicijskega cash računa. Nakup preveri razpoložljiva sredstva, prodaja pripiše neto izkupiček, oba pa ostaneta izključena iz income/expense analitike. Obstoječa V6 investicijska zgodovina se ob nadgradnji ne odšteje ponovno od casha.


### V2 full net worth history

Current V2 schema 3.3.0 vsebuje tudi `AssetValueSnapshot` in `LiabilityBalanceSnapshot`. Zgodovinski `Napredek` zato računa celotni net worth iz računov, investicij, ročnega premoženja in obveznosti. Backup V9 ohrani celoten valuation audit trail.
