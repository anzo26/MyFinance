# My Finance

Local-first iOS aplikacija za osebne finance, denarni tok, ponavljajoče transakcije, finančne cilje in razvoj premoženja.

**Status:** V1.5.3 — stability, data integrity & privacy polish  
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

Projekt po V1.5.3 vsebuje **46 unit testov**. Pokriti so finančni izračuni, prenosi, datumske meje, recurring schedule, cilji, lokalni vpogledi, data-integrity povezave ter backup/restore.

Ročni regresijski scenariji: [`Documentation/TEST_CHECKLIST.md`](Documentation/TEST_CHECKLIST.md).

## Varnost in backup

Backup uporablja:

- geslo z najmanj 12 znaki,
- PBKDF2-HMAC-SHA256 z 210.000 iteracijami,
- 16-bajtni naključni salt,
- 256-bitni ključ,
- AES-256-GCM,
- format `.myfinancebackup`,
- payload version 4 z združljivostjo za stare payload verzije 1–3.

V4 backup vsebuje finančne modele, osnovno valuto in veljaven privzeti račun za hiter vnos. Face ID, videz in nastavitev skritih zneskov ostanejo nastavitve posamezne naprave. Payload se validira že pred izvozom in ponovno pred restore-om.

Podrobnosti: [`Documentation/SECURITY.md`](Documentation/SECURITY.md).

## Trenutne omejitve

- samo iOS/iPhone,
- brez bančnega synca,
- brez backenda in uporabniških računov,
- brez iCloud synca,
- brez menjalnih tečajev in večvalutnega net worth izračuna,
- investicijski račun je še navaden račun; holdings in donosnost niso modelirani,
- brez ločenega liability modela,
- brez widgetov in Apple Watch podpore.

Naslednji večji sklop po stabilizaciji V1.5 je V2: holdings, assets/liabilities in naprednejša analiza premoženja.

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

Pred zaključkom V1.5.3 v Xcode nastavi:

- Marketing Version: `1.5.3`
- Build: naslednja zaporedna številka, npr. `2`
- Deployment Target: `iOS 17.0`
- Bundle Identifier: `com.anzo.MyFinance`
- Devices: `iPhone`, dokler iPad UI ni posebej preverjen in podprt
