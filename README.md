# My Finance

Local-first iOS aplikacija za osebne finance, pregled denarnega toka in spremljanje razvoja premoženja.

**Status:** V1  
**Platforma:** iOS 17+  
**UI:** SwiftUI  
**Persistenca:** SwiftData  
**Zunanje odvisnosti:** brez third-party paketov  
**Backend / bančne povezave:** ne

## Pregled

My Finance je zasnovan kot preprosta osebna finančna aplikacija, ki uporabniku hitro pokaže:

- koliko denarja ima na svojih računih,
- koliko je v izbranem obdobju prejel in porabil,
- kako se spreminja njegovo neto premoženje,
- kam gre največ denarja,
- kako uspešno varčuje.

V1 je namenoma **local-first**: vsi finančni podatki ostanejo v lokalnem SwiftData store-u na napravi. Aplikacija nima uporabniških računov, strežnika, bančnega synca ali iCloud sinhronizacije.

## Glavne funkcije V1

- računi: TRR, varčevanje, gotovina, investicije in drugo,
- začetno stanje računa,
- prihodki, odhodki in prenosi med lastnimi računi,
- privzete in uporabniško ustvarjene kategorije z ikono in barvo,
- iskanje ter filtriranje transakcij,
- grupiranje transakcij po dnevu, mesecu ali letu,
- urejanje in brisanje transakcij,
- privzeti račun za hitri vnos (`Samodejno (TRR)` ali izbrani račun),
- dashboard z neto premoženjem, spremembo v tekočem mesecu, prihodki, odhodki in stopnjo prihranka,
- napredek po obdobjih: mesec, leto ali celotno obdobje,
- cashflow, trend neto premoženja, poraba po kategorijah in lokalno izračunani vpogledi,
- arhiviranje računov brez izgube finančne zgodovine,
- trajno brisanje samo praznih računov brez povezanih podatkov,
- prikaz aplikacije: sistemski, svetli ali temni način,
- lokalni zaklep z Face ID / Touch ID / geslom naprave,
- šifriran geselsko zaščiten backup in restore,
- lastna ikona aplikacije.

## Finančna pravila

Poslovna logika je centralizirana v `FinanceCalculator`.

```text
stanje računa = začetno stanje
              + prihodki
              - odhodki
              + prejeti prenosi
              - poslani prenosi
```

Ključna pravila:

- začetno stanje računa **ni prihodek**,
- prenos med lastnimi računi **ni prihodek ali odhodek** in ne spremeni skupnega neto premoženja,
- znesek transakcije se shrani kot pozitivna vrednost; vrsta transakcije določa njen finančni učinek,
- prihodnje transakcije ne vplivajo na trenutno stanje,
- transakcija ne more biti pred datumom ustvarjenega računa,
- arhiviranje računa ne spreminja zgodovinskih izračunov ali neto premoženja.

## Arhitektura

Projekt uporablja preprosto feature-based strukturo brez dodatnega arhitekturnega frameworka:

```text
SwiftUI Views
      │
      ├── Features / Components
      │
      ▼
SwiftData Models
      │
      ├── FinanceCalculator
      ├── ProgressAnalytics
      ├── BackupService
      ├── BiometricAuthService
      └── SeedService
      │
      ▼
Local SwiftData Store
```

Glavna odgovornost posameznih plasti:

- **App/** — lifecycle aplikacije, onboarding, zaklep in glavna navigacija.
- **Models/** — SwiftData domenski modeli.
- **Features/** — posamezni zasloni in feature-specific logika.
- **Services/** — finančni izračuni, backup, biometrija in začetni podatki.
- **Components/** — ponovno uporabne SwiftUI komponente.
- **Utilities/** — formatiranje, datumi, predstavitvene razširitve in `AppStorage` ključi.

Podrobneje: [`Documentation/ARCHITECTURE.md`](Documentation/ARCHITECTURE.md).

## Podatkovni model

| Model | Namen | Ključna polja |
|---|---|---|
| `Account` | finančni račun | ime, tip, valuta, začetno stanje, datum nastanka, vrstni red, arhiviranost |
| `Category` | kategorija prihodka/odhodka | ime, SF Symbol, tip, barva, vrstni red, arhiviranost |
| `FinanceTransaction` | prihodek, odhodek ali prenos | tip, znesek, datum, opomba, račun, ciljni račun, kategorija |
| `BalanceSnapshot` | model za zgodovinske posnetke | račun, datum, stanje |

`BalanceSnapshot` je v shemi in backupu, vendar trenutni V1 trend premoženja izračunava iz začetnih stanj in zgodovine transakcij.

## Zahteve

- macOS,
- Xcode z iOS 17 SDK ali novejšim,
- iOS 17+ simulator ali fizični iPhone,
- za fizično napravo ustrezen Apple signing team.

Projekt uporablja Apple frameworke `SwiftUI`, `SwiftData`, `CryptoKit`, `Security`, `LocalAuthentication` in `Charts`; zunanjih Swift Package odvisnosti ni.

## Hiter zagon

1. Odpri `MyFinance.xcodeproj` v Xcode.
2. Izberi scheme **MyFinance**.
3. Izberi iPhone Simulator z iOS 17+.
4. Zaženi aplikacijo z **Cmd-R**.
5. Zaključi onboarding.
6. V **Nastavitve → Računi** dodaj prvi račun.

Za fizični iPhone v targetu **MyFinance → Signing & Capabilities** izberi svoj Team in po potrebi spremeni privzeti bundle identifier `com.example.MyFinance`.

Podrobna navodila: [`Documentation/RUN.md`](Documentation/RUN.md).

## Preverjanje builda in testi

Iz korenske mape projekta:

```bash
./Scripts/verify.sh
```

Skript izvede `xcodebuild ... build-for-testing` za generični iOS Simulator in preveri build aplikacije ter testnega targeta.

Za dejanski zagon testov v Xcode:

```text
Product → Test
Cmd-U
```

Projekt trenutno vsebuje **15 unit testov** v `MyFinanceTests/FinanceCalculatorTests.swift`, ki pokrivajo ključna finančna pravila, datumske robne primere in osnovna backup/restore scenarija.

Ročni regresijski scenariji: [`Documentation/TEST_CHECKLIST.md`](Documentation/TEST_CHECKLIST.md).

## Prvi smoke test

Minimalni V1 milestone:

1. ustvari račun `TRR` z začetnim stanjem `8.500 EUR`,
2. dodaj odhodek `50 EUR` v kategorijo `Hrana`,
3. preveri stanje `8.450 EUR`,
4. popolnoma zapri aplikacijo,
5. ponovno jo odpri,
6. preveri, da sta stanje in transakcija še vedno pravilno shranjena.

## Varnost in backup

Zaklep aplikacije uporablja lokalno avtentikacijo naprave.

Backup uporablja:

- geslo z najmanj 12 znaki,
- PBKDF2-HMAC-SHA256 z 210.000 iteracijami,
- 16-bajtni naključni salt,
- 256-bitni ključ,
- AES-256-GCM za šifriranje in preverjanje avtentičnosti,
- format `.myfinancebackup`.

Geslo se ne shrani. Restore najprej dešifrira in validira backup, šele nato uporabniku ponudi zamenjavo trenutnih lokalnih podatkov.

Podrobnosti: [`Documentation/SECURITY.md`](Documentation/SECURITY.md).

## Projektna struktura

```text
MyFinance/
├── MyFinance.xcodeproj/
├── MyFinance/
│   ├── App/
│   ├── Assets.xcassets/
│   ├── Components/
│   ├── Features/
│   │   ├── Accounts/
│   │   ├── Dashboard/
│   │   ├── Onboarding/
│   │   ├── Progress/
│   │   ├── Settings/
│   │   └── Transactions/
│   ├── Models/
│   ├── Services/
│   └── Utilities/
├── MyFinanceTests/
├── Documentation/
├── Scripts/
└── README.md
```

## Trenutne omejitve V1

- samo iOS,
- brez bančnega synca,
- brez backenda in uporabniških računov,
- brez iCloud synca,
- brez samodejnih menjalnih tečajev,
- sprememba prikazne valute spremeni oznako valute, ne preračuna številčnih zneskov,
- brez recurring transactions,
- brez finančnih ciljev in milestones,
- investicijski račun je navaden račun; holdings in donosnost niso modelirani,
- brez ločenega liability modela,
- brez widgetov in Apple Watch podpore.

Celoten obseg: [`Documentation/V1_SCOPE.md`](Documentation/V1_SCOPE.md).

## Dokumentacija

- [`Documentation/README.md`](Documentation/README.md) — kazalo dokumentacije
- [`Documentation/ARCHITECTURE.md`](Documentation/ARCHITECTURE.md) — arhitektura, podatkovni tok in finančna pravila
- [`Documentation/RUN.md`](Documentation/RUN.md) — zagon na simulatorju in fizični napravi
- [`Documentation/V1_SCOPE.md`](Documentation/V1_SCOPE.md) — implementiran obseg in meje V1
- [`Documentation/SECURITY.md`](Documentation/SECURITY.md) — zaklep, šifriranje backupa in restore flow
- [`Documentation/TEST_CHECKLIST.md`](Documentation/TEST_CHECKLIST.md) — ročni regresijski scenariji
- [`Documentation/BRANCHING.md`](Documentation/BRANCHING.md) — Git workflow
- [`Documentation/CHANGELOG.md`](Documentation/CHANGELOG.md) — zgodovina pomembnih sprememb
- `Documentation/MyFinance_Product_Blueprint_V1.docx` — izvorni Product & UX Blueprint
- `Documentation/MyFinance_Project_Documentation_V1.docx` — aktualna projektna dokumentacija

## Verzija

- Marketing version: `1.0`
- Build: `1`
- Deployment target: `iOS 17.0`
- Bundle identifier v projektu: `com.example.MyFinance`

Pred distribucijo v App Store je treba nastaviti lasten bundle identifier, signing in preveriti aktualne Apple zahteve glede uporabe kriptografije.
