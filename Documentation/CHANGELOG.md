
## V2 full net worth history — Unreleased

- dodana `AssetValueSnapshot` in `LiabilityBalanceSnapshot`,
- Asset/Liability detail in zgodovinski grafi z audit trailom,
- `Napredek` prikazuje celotni net worth: računi + investicije + premoženje - obveznosti,
- Dashboard mesečna sprememba uporablja isti full-net-worth model,
- Backup V9 shrani in obnovi ročno wealth history ter ostane združljiv z V1-V8,
- schema 3.3.0 ostane na avtomatski aditivni migraciji brez staged migration plana,
- privacy polish skrije tudi obliko net-worth in manual-wealth grafov,
- regresijski paket razširjen na 129 testov.
# Changelog

## V2 Milestone 5 — Historical Valuation & Portfolio History

- dodan `HoldingPriceSnapshot` in schema `3.2.0` kot aditivna lightweight sprememba brez staged migration plana,
- dodan `HoldingPriceHistoryService` z baseline bootstrapom, eno cenitvijo na dan ter sinhronizacijo current cene,
- dodan `InvestmentHistory` za historical quantity/cost basis/market value/P&L z execution-price fallbackom brez izmišljanja cen,
- dodana `Zgodovina cene` za posamezen holding in `Zgodovina portfelja` z 1M/3M/1L/Vse periodami,
- Napredek in mesečna sprememba na Dashboardu zdaj vključujeta zgodovinska stanja računov + investicij; manual assets/liabilities ostajajo samo v current wealth summaryju,
- Backup V8 shrani price history in ohrani restore kompatibilnost V1–V7 z baseline backfillom,
- privacy skrije tudi obliko historical chartov,
- dodanih 19 novih/regresijskih testov; skupno 111 unit testov.

## V2 Milestone 4 — Portfolio Analytics & UX Polish

- dodan read-only `InvestmentAnalytics` brez spremembe SwiftData sheme ali Backup V7,
- portfelj dobi total P&L, simple total return, allocation po pozicijah in vrstah ter Top-3 concentration,
- dodani largest/best/worst indikatorji in stale-price quality signal po 30 dneh,
- Investicije dobijo statusni filter, iskanje, sortiranje in contextual empty states,
- dodan ločen zaslon `Analitika portfelja` ter izboljšan holding detail z deležem portfelja in grupirano zgodovino,
- privacy skriva tudi performance/allocation odstotke in vizualne allocation bare,
- dodanih 8 analytics testov; skupno 92 unit testov.

## V2 Milestone 3.1 — Investment Cash Integration

- Buy/Sell lahko poravnata znesek neposredno prek računa vrste `Investicije`.
- Buy pred shranjevanjem preveri razpoložljiva sredstva in pokaže stanje po nakupu.
- Dodan je hiter predizpolnjen transfer za financiranje brokerskega računa.
- Vsaka poravnava shrani svoj zgodovinski account link; sprememba holdingovega privzetega računa ne prepiše zgodovine.
- V6 investicijska zgodovina ostane cash-neutral po nadgradnji.
- Backup V7 shrani settlement mode in settlement account ter še naprej obnavlja V1–V6.
- Testni paket je razširjen na 84 testnih metod.


## V2 investments — Unreleased

- trenutna V2 SwiftData schema razširjena z `Holding` in `InvestmentTransaction`; uporabljen je avtomatski lightweight migration brez staged V3 plana,
- dodana modela `Holding` in `InvestmentTransaction` z audit-first buy/sell zgodovino,
- dodan `InvestmentCalculator` z moving-average cost basis, provizijami, realized/unrealized P&L in zaščito pred oversellom,
- dodani zasloni za portfelj, pozicijo, nakup/prodajo, urejanje investicije in hitro posodobitev trenutne cene,
- trenutna vrednost investicij je vključena v `WealthCalculator`, Dashboard in Wealth pregled,
- povezani investicijski račun je organizacijski cash račun; UI opozori pred dvojnim štetjem portfelja,
- brisanje računa je blokirano, kadar je nanj vezana pozicija; vrste takega računa ni mogoče spremeniti stran od `Investicije`,
- dodan Backup payload V6 z holdings in investicijskimi transakcijami ter restore podporo za V1–V6,
- dodana validacija celotne investicijske zgodovine, povezanega investicijskega računa in arhiviranih zaprtih pozicij,
- testni paket razširjen na 76 unit testov.

## V2 wealth management — Unreleased

- dodan `WealthView` z bruto sredstvi, obveznostmi in neto premoženjem,
- dodana CRUD vmesnika za `Asset` in `Liability`,
- dodano arhiviranje, ponovna aktivacija in brisanje wealth postavk,
- Dashboard net worth zdaj uporablja `WealthCalculator`,
- dodan Backup payload V5 z assets/liabilities in restore podporo za verzije 1–5,
- dodanih 5 novih wealth backup/restore testov; skupaj 60 unit testov.

## V2 foundation — Unreleased

- dodana eksplicitna SwiftData schema verzija in migracijski plan,
- dodana modela `Asset` in `Liability`,
- dodan `WealthCalculator` za bruto sredstva, obveznosti in neto premoženje,
- dodan testljiv `PersistenceController`,
- dodani unit testi za V2 podatkovni temelj.

## V1.5.4 — UX polish

### Improved

- opomba pri vnosu transakcije uporablja naravno levo poravnavo, zato so presledki med tipkanjem jasno vidni,
- kategorije je mogoče ročno razvrstiti z drag & drop ločeno za odhodke in prihodke,
- seznam transakcij podpira filter po kategoriji poleg obstoječega filtra računa,
- aktivni filtri so vidni in jih je mogoče posamezno odstraniti oziroma ponastaviti,
- pritisk na kategorijo v Napredku odpre Transakcije filtrirane na izbrano kategorijo, obdobje in odhodke.

## V1.5.3 — Stability, data integrity & privacy

### Fixed

- brisanje računa zdaj upošteva recurring pravila in finančne cilje,
- brisanje kategorije upošteva recurring pravila,
- vrste uporabljene kategorije ni več mogoče spremeniti,
- nove kategorije dobijo stabilen `sortOrder`,
- sprememba osnovne valute posodobi tudi finančne cilje,
- skrivanje zneskov velja tudi za vrstice transakcij, recurring zaslone in cilje,
- filter transakcij omogoča pregled zgodovine arhiviranega računa,
- biometric authentication je zaščiten pred podvojenimi pozivi,
- vsebina je prekrita v app switcherju, kadar je zaklep vklopljen.

### Backup

- payload version 4,
- backup vključuje osnovno valuto in veljaven privzeti račun,
- payload se validira že pred izvozom,
- dodana validacija enotne valute, datumov in povezanih računov,
- restore ostaja združljiv z payload verzijami 1–3.

### Tests

- dodani testi za data-integrity povezave in backup nastavitve,
- skupno 46 unit testov.

## V1.5.2 — Local insights

- primerjava porabe s prejšnjim primerljivim obdobjem,
- cashflow in savings-rate vpogledi,
- spremembe kategorij, top kategorija in povprečna poraba,
- goal-based lokalni vpogledi,
- brez podvajanja starega insight prikaza.

## V1.5.1 — Financial goals

- ročni in account-based cilji,
- milestones 25/50/75/100 %, roki in projekcija mesečnega prispevka,
- goals vključeni v šifriran backup.

## V1.5.0 — Recurring transactions

- tedenska, dvotedenska, mesečna, četrtletna in letna pravila,
- ročna potrditev oziroma preskok,
- due badge in barve kategorij,
- pravilna obravnava 31. dneva ter prestopnega leta.

## V1 — Core

- računi, transakcije, transferji, dashboard, progress, Face ID in šifriran backup.
