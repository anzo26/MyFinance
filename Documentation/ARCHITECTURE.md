# Arhitektura — My Finance V2 development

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
- `Asset`
- `Liability`
- `Holding`
- `InvestmentTransaction`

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
├── Transactions/
├── Investments/
└── Wealth/
```

### `Services/`

- `FinanceCalculator` — stanje računov, prihodki, odhodki, prenosi in savings rate.
- `WealthCalculator` — bruto sredstva, obveznosti in neto premoženje iz računov + `Asset` + current holdings − `Liability`.
- `InvestmentCalculator` — količina, moving-average cost basis, realized/unrealized P&L, provizije in zaščita pred oversellom.
- `InvestmentAnalytics` — read-only portfolio allocation, total/simple return, performance ranking, concentration in price-freshness signal.
- `RecurringTransactionService` — datumski razpored, due rules, potrditev in preskok.
- `GoalService` — napredek, milestones, roki in potreben mesečni prispevek.
- `LocalInsightService` — lokalni, deterministični vpogledi.
- `DataIntegrityService` — preverjanje povezav pred brisanjem računov in kategorij.
- `BackupService` — V1–V7 serializacija, validacija, šifriranje in replace restore.
- `PersistenceController` — enotna konfiguracija trenutne SwiftData sheme in avtomatske lightweight migracije.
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
- Količina in cost basis investicijske pozicije sta izpeljana iz buy/sell zgodovine in nista ročno popravljiva summary polja.
- Prodaja ne sme preseči količine, ki je bila na izbrani datum na voljo.
- Povezan investicijski račun predstavlja cash pri brokerju; njegova vrednost se šteje ločeno od tržne vrednosti holdings.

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

## 6. Premoženje in obveznosti

`Asset` predstavlja ročno vrednoteno premoženje, `Liability` pa trenutno stanje dolga. Obe entiteti lahko uporabnik izključi iz neto premoženja ali arhivira. `WealthCalculator` uporablja pozitivna stanja računov in assete kot sredstva, negativna stanja računov ter liabilities pa kot obveznosti.

Investicijske pozicije namenoma niso `Asset`. `Holding` hrani identiteto in current-price cache, `InvestmentTransaction` auditable nakupe/prodaje, `HoldingPriceSnapshot` pa eksplicitne datirane cenitve. `InvestmentCalculator` iz zgodovine izračuna količino, cost basis in P&L, `InvestmentHistory` pa zgodovinsko tržno vrednost.

`Asset`/`Liability` še nimata zgodovine vrednotenj. Zato historical Progress trend prikazuje račune + investicije; današnji Wealth summary pa še naprej vključuje tudi current asset/liability vrednosti.

## 7. Napredek in lokalni vpogledi

`ProgressAnalytics` pripravi obdobja, cashflow, kategorije in trend premoženja. `LocalInsightService` iz teh podatkov sestavi prioritizirane vpoglede. Trenutni delni mesec se primerja z enakim delom prejšnjega meseca, ne s celotnim prejšnjim mesecem.

Vpogledi se ne shranjujejo in ne spreminjajo finančnih podatkov.

## 8. Data integrity

`DataIntegrityService` centralizira preverjanje povezav:

- račun → transakcije, transferji, snapshots, recurring pravila, cilji, povezane investicijske pozicije in settlement zgodovina,
- kategorija → transakcije in recurring pravila.

Računa z vezano investicijsko pozicijo ni mogoče trajno izbrisati. Če gre za račun vrste `Investicije`, vrste ni mogoče spremeniti, dokler povezave ne odstraniš ali pozicije ne prestaviš.

UI pred destruktivno operacijo uporabi summary in uporabnika usmeri v arhiviranje.

## 9. Backup

V8 payload vsebuje:

- vse persistentne finančne modele, vključno z `Asset`, `Liability`, `Holding`, `InvestmentTransaction` in `HoldingPriceSnapshot`,
- settlement mode in settlement account za posamezen Buy/Sell,
- datirano zgodovino cen vsakega holdinga,
- osnovno valuto,
- opcijski veljaven privzeti račun.

Pred izvozom in pred restore-om se preverijo ID-ji, vrste, zneski, povezave, valute, datumske meje, struktura transferjev ter veljavnost investicijske poravnave. Restore je replace operacija z enim persistence boundaryjem in rollbackom ob napaki.

Stare payload verzije 1–7 ostanejo obnovljive. V6 investicijske transakcije so ob restore-u cash-neutral, V7 ohrani settlement podatke, V1–V7 pa ob restore-u dobijo baseline price snapshot iz shranjene current cene.

## 10. Zasebnost

`amountsHidden` velja za dashboard, sezname transakcij, recurring pravila, račune, cilje, investicijske zneske ter portfolio performance/allocation metrike. App lock uporablja guard pred podvojenim biometric pozivom in privacy cover, ko aplikacija ni aktivna.

## 11. Tehnični dolg za naslednje V2 korake

1. po potrebi dodati valuation history še za ročno premoženje/obveznosti,
2. določiti strategijo za več valut oziroma FX,
3. dodati TWR/IRR šele, ko bo metodologija in vhodni podatki dovolj zanesljivi,
4. omejiti polno nalaganje vseh transakcij, ko bo količina podatkov večja,
5. zamenjati `fatalError` ob odpiranju store-a z uporabniku prijaznim recovery tokom.

## Investment cash settlement

`Holding.account` je privzeti broker za nove posle, medtem ko `InvestmentTransaction.account` shrani dejanski račun posamezne poravnave. `FinanceCalculator.balance` združi običajne `FinanceTransaction` dogodke in samo tiste investicijske transakcije, ki imajo `settlementMode == .cashAccount`. External/legacy posli so cash-neutral.

To prepreči dve napaki: Buy/Sell se ne pojavita med prihodki/odhodki, sprememba privzetega brokerja pa ne spremeni zgodovinskih stanj računov.


## Portfolio analytics

`InvestmentAnalytics` ne shranjuje novih podatkov. Iz trenutnih holdings in buy/sell zgodovine izračuna portfolio allocation, status odprta/zaprta/arhivirana, simple total return, largest/best/worst, Top-3 concentration ter starost ročno vnesene cene. Allocation temelji samo na odprtih market-value pozicijah; realized P&L zaprtih/arhiviranih pozicij pa ostane v lifetime summaryju.


## Historical investment valuation

`HoldingPriceSnapshot` je eksplicitna datirana cenitev ene enote. `HoldingPriceHistoryService` zagotavlja eno cenitev na dan in sinhronizira denormalizirano current ceno. `InvestmentHistory` za poljuben datum združi Buy/Sell quantity/cost basis z zadnjo znano cenitvijo; pred prvo oziroma med redkimi ročnimi cenitvami lahko uporabi samo dejansko execution ceno posla kot transparenten fallback. Neznane cene niso interpolirane ali izmišljene.

Zgodovinski `ProgressAnalytics` uporablja account cash zgodovino + investment market value. Ročni `Asset`/`Liability` podatki so iz tega trenda izključeni, dokler ne dobijo lastnega zgodovinskega modela.
