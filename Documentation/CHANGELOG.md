# Changelog

## 2.0.1 — 2026-09-21

### Changed

- investicije so poenostavljene na navaden račun vrste `Investicije`,
- uporabnik vnese samo začetno oziroma trenutno skupno vrednost, ki jo vidi pri brokerju,
- `Posodobi vrednost` uporablja obstoječi `BalanceSnapshot` in ne ustvarja prihodka ali odhodka,
- prenosi na investicijski račun ostanejo običajni prenosi med lastnimi računi,
- stari Holdings/Buy/Sell/portfolio UI je odstranjen iz uporabniške navigacije,
- legacy investicijski modeli in izračuni ostanejo v projektu zaradi kompatibilnosti obstoječih baz in backupov,
- ob prvi ročni posodobitvi starega investicijskega računa se net worth preklopi na preprost account-value model brez dvojnega štetja holdings,
- centralni `MoneyFormatter` normalizira prikazno ničlo, zato se `-0,00` ne prikazuje več.

### Compatibility

- SwiftData schema ostaja `3.3.0`,
- Backup ostaja `V9`; `BalanceSnapshot` je že del backup formata,
- restore V1–V9 ostaja podprt,
- Marketing Version ostaja `2.0.1`, Build `4`,
- release gate je razširjen na 140 unit testov.

## 2.0.0 — 2026-09-02

### Added

- ročno premoženje in obveznosti z datirano zgodovino vrednosti oziroma stanja,
- investicijske pozicije z auditable Buy/Sell zgodovino, broker-cash settlementom in zaščito pred oversellom,
- portfolio analytics: tržna vrednost, cost basis, realized/unrealized P&L, donos, allocation, ranking in concentration,
- zgodovina cen posameznih holdingov in zgodovina vrednosti portfelja,
- full net-worth history: računi + investicije + premoženje - obveznosti,
- Asset/Liability archive/reactivate audit dogodki,
- Backup V9 z restore podporo za payload verzije 1–9.
- vizualni picker ikon kategorij s predlogi za odhodke/prihodke in iskanjem po slovenskih pojmih.

### Changed

- Dashboard in Napredek uporabljata usklajeno definicijo neto premoženja,
- investicijski račun predstavlja brokerski cash; settled Buy/Sell ne štejeta kot prihodek ali odhodek,
- privacy način skrije zneske, odstotke in obliko finančnih grafov,
- SwiftData uporablja eno trenutno aditivno shemo 3.3.0 brez staged migration plana med neizdanimi V2 milestone-i.

### Quality

- release gate: 129 unit testov,
- podprta je avtomatska migracija iz prejšnje V2 razvojne sheme 3.2.0 na 3.3.0,
- release kandidat uporablja Marketing Version `2.0.0` in Build `3`.

## V2 development history

## V2 Milestone 6 — Full Net Worth History & Final Polish

- dodana `AssetValueSnapshot` in `LiabilityBalanceSnapshot`,
- dodan `ManualWealthHistoryService` z ročnimi cenitvami in sistemskimi archive/reactivate audit dogodki,
- dodan `WealthHistory` za full historical net worth: računi + investicije + premoženje - obveznosti,
- Dashboard in Napredek uporabljata usklajeno zgodovinsko definicijo neto premoženja,
- Backup V9 shrani in obnovi celoten manual-wealth audit trail ter ostane združljiv z V1–V8,
- schema 3.3.0 ostane na avtomatski aditivni migraciji brez staged migration plana,
- privacy skrije tudi obliko full-net-worth in manual-wealth grafov,
- regresijski paket razširjen na 129 testov.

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


## V2 Milestone 3 — Investments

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

## V2 Milestone 2 — Wealth Management

- dodan `WealthView` z bruto sredstvi, obveznostmi in neto premoženjem,
- dodana CRUD vmesnika za `Asset` in `Liability`,
- dodano arhiviranje, ponovna aktivacija in brisanje wealth postavk,
- Dashboard net worth zdaj uporablja `WealthCalculator`,
- dodan Backup payload V5 z assets/liabilities in restore podporo za verzije 1–5,
- dodanih 5 novih wealth backup/restore testov; skupaj 60 unit testov.

## V2 Milestone 1 — Foundation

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
