> **V2.0.1:** Ta dokument opisuje legacy holding engine, ki ostaja v shemi zaradi backward compatibility. Uporabniški V2.0.1 flow uporablja preprost račun vrste `Investicije` in `BalanceSnapshot`; glej `V2_0_1_INVESTMENT_UX.md`.\n\n# V2 Milestone 3 — Investments & Holdings

## Namen

Ta milestone uvede prvo pravo investicijsko plast My Finance. Cilj ni market-data terminal, ampak zanesljivo lokalno jedro: uporabnik vodi pozicijo, beleži nakupe/prodaje, ročno posodablja trenutno ceno ter dobi ponovljiv izračun količine, nabavne vrednosti in P&L.

## V2.0.1 — poenostavljen vsakdanji UX

V2.0.1 ne spreminja modelov `Holding` ali `InvestmentTransaction`. Spremeni samo način vnosa:

- nova investicija: količina + vloženo + trenutna vrednost,
- nakup: količina + skupni vloženi znesek,
- prodaja: količina + neto prejeti znesek,
- posodobitev vrednosti: skupna vrednost pozicije.

Cena na enoto se izračuna samodejno. Provizija, broker-cash settlement, račun in opomba so pod `Več možnosti`. Glavni portfelj privzeto kaže samo odprte pozicije, napredna analitika in realized/unrealized metrike pa ostanejo eno raven globlje.

Podrobnosti: `V2_0_1_INVESTMENT_UX.md`.

## Podatkovni model

### `Holding`

Hrani identiteto pozicije in trenutno vrednotenje:

- naziv in opcijski ticker/simbol,
- vrsta: delnica, ETF, kripto, sklad, obveznica ali drugo,
- trenutna cena in datum vrednotenja,
- osnovna valuta aplikacije,
- opcijski povezan račun vrste `Investicije`,
- opomba, vključitev v neto premoženje, sort order in arhiviranje.

### `InvestmentTransaction`

Hrani auditable dogodke, ki spreminjajo pozicijo:

- `buy` ali `sell`,
- količina,
- cena na enoto,
- provizija/strošek,
- datum,
- opomba,
- povezava na `Holding`.

Količina, povprečna nabavna cena in cost basis se namenoma **ne shranjujejo** v `Holding`. Vedno se izračunajo iz zgodovine, s čimer se prepreči razhajanje summary polj od dejanskih transakcij.

## Izračuni

`InvestmentCalculator` uporablja moving-average cost basis:

- buy poveča količino in cost basis za `quantity × price + fee`,
- povprečna nabavna cena = preostali cost basis / količina,
- sell odstrani sorazmeren cost basis po trenutni povprečni nabavni ceni,
- realized P&L = `sell proceeds − sell fee − removed cost basis`,
- market value = `quantity × currentPrice`,
- unrealized P&L = `market value − remaining cost basis`.

Prodaja, ki bi na svojem datumu presegla razpoložljivo količino, je zavrnjena. Enaka validacija se uporabi tudi pri urejanju ali brisanju zgodovinske transakcije.

## UX

### Portfelj

`InvestmentsView` prikazuje:

- trenutno vrednost portfelja,
- preostali vloženi kapital,
- nerealizirani P&L in donos %,
- realizirani P&L,
- odprte, zaprte in arhivirane pozicije.

Arhivirati je mogoče samo zaprto pozicijo. Arhiviranje skrije zgodovinsko pozicijo iz glavnega seznama, ne izbriše pa njenega realized P&L iz skupnega portfeljskega povzetka.

### Detail pozicije

Ločena dejanja preprečijo zamenjavo konceptov:

- **Nakup** spremeni količino in cost basis,
- **Prodaja** spremeni količino in realized P&L,
- **Posodobi ceno** spremeni samo current market value in unrealized P&L.

Nova pozicija zahteva začetni nakup, ki se shrani kot pravi `InvestmentTransaction`; količine ni mogoče ročno prepisati.

## Investicijski račun in preprečevanje dvojnega štetja

Povezava na `Account(type: .investments)` je opcijska in organizacijska. V tem milestone-u buy/sell **ne ustvari** `FinanceTransaction`, ker bi nakup kot expense oziroma prodaja kot income pokvarila cash-flow analitiko.

Zato velja:

- stanje investicijskega računa predstavlja samo cash pri brokerju,
- vrednost holdings se v net worth prišteje ločeno,
- če je uporabnik v V1 račun `Investicije` uporabljal kot celotno vrednost portfelja, mora pred povezovanjem holdings stanje tega računa urediti na dejanski cash, sicer bi prišlo do dvojnega štetja,
- editor ob nepraznem povezanem računu to izrecno opozori,
- računa z vezanimi holdings ni mogoče izbrisati, vrste takega investicijskega računa pa ni mogoče spremeniti.

## SwiftData migracija

Ker V2 še ni izdan na `main`, Foundation in Wealth nista produkcijski schema release različici, ampak razvojna milestone-a. Investments uporablja **eno trenutno SwiftData shemo**; po Milestone 5 je to `MyFinanceSchema` version `3.2.0` z enajstimi persistentnimi modeli in brez `SchemaMigrationPlan`.

Sprememba je aditivna: obstoječim modelom se dodata samo `Holding` in `InvestmentTransaction`. SwiftData/ModelContainer za takšne spremembe uporablja avtomatsko lightweight migracijo.

Disk testi pokrivajo oba pomembna prehoda:

```text
V1.5.4-style store (6 modelov)
        ↓ automatic lightweight migration
Current V2 schema (10 modelov)

Internal Wealth store (8 modelov)
        ↓ automatic lightweight migration
Current V2 schema (10 modelov)
```

Tako se izognemo nepotrebnim staged schema checksumom med internim V2 razvojem. Ko bo V2 prvič izdan na `main`, se takrat zamrzne njegova release schema kot izhodišče za vse prihodnje V2.x/V3 migracije.

## Backup V7

V7 payload vedno vsebuje:

- `holdings`,
- `investmentTransactions`.

Polji sta Codable-optional samo zaradi dekodiranja V1–V5 backupov. Pred izvozom in restore-om se preverijo:

- veljavna vrsta holdinga, ime, cena in osnovna valuta,
- opcijski linked account obstaja in je vrste `Investicije`,
- buy/sell količina, cena in fee,
- referenca transakcije na obstoječ holding,
- kronološka zgodovina brez oversella,
- arhiviran holding ima količino 0.

Restore ostaja **replace**, ne merge. Obnovitev V5 backupa zato namerno odstrani investicijske podatke, ker jih zgodovinski backup ni vseboval. V6 restore ohrani investicijsko zgodovino, vendar jo obravnava kot cash-neutral.

## Current net worth

`WealthCalculator` current summary uporablja:

```text
pozitivna stanja računov
+ manual assets
+ market value vključenih aktivnih holdings
- negativna stanja računov
- manual liabilities
= current net worth
```

Trenutna cena holdinga je ročna in v osnovni valuti aplikacije.

## Namenoma izven tega milestone-a

- samodejni market-data feed,
- FX/multi-currency,
- samodejni market-data feed in intraday price history,
- dividendni dogodki, split/reverse split,
- tax lots/FIFO davčna analiza,
- avtomatsko knjiženje brokerskega casha v `FinanceTransaction`.

Price history in zgodovinski finančni trend sta dodana v Milestone 5; `Asset`/`Liability` še vedno nimata lastne zgodovine vrednotenj.

## Obvezen QA

1. Na obstoječo V2 wealth namestitev namesti build brez brisanja aplikacije; preveri stare račune, assete in liabilities.
2. Ustvari investicijski račun `Broker` in poskrbi, da njegovo stanje predstavlja samo cash.
3. Dodaj `VWCE`: 10 enot × 100 EUR, fee 5 EUR, current price 120 EUR.
4. Preveri: quantity 10, cost basis 1.005 EUR, market value 1.200 EUR, unrealized P&L 195 EUR.
5. Dodaj drugi nakup in preveri weighted average.
6. Dodaj delno prodajo in preveri quantity, realized P&L ter nespremenjeno moving-average ceno preostanka.
7. Poskusi prodati več, kot je na voljo; shranjevanje mora biti blokirano.
8. Uredi oziroma izbriši starejši buy tako, da bi kasnejši sell postal neveljaven; aplikacija mora spremembo zavrniti.
9. Posodobi samo current price in preveri, da quantity/cost basis ostaneta enaka.
10. Zapri pozicijo z full sell, nato jo arhiviraj in ponovno aktiviraj.
11. Preveri current net worth na Dashboardu/Wealth pred in po spremembi cene.
12. Izvozi V7 backup, spremeni investicijske podatke in restore-aj; holding, account link in celotna buy/sell zgodovina se morajo povrniti.
13. Na simulatorju/testni kopiji restore-aj V5 backup in preveri, da se holdings odstranijo kot del replace restore semantike.
14. Zaženi vseh 92 unit testov.

## Milestone 3.1

Povezava Buy/Sell z brokerskim cash stanjem, legacy kompatibilnost in Backup V7 so podrobno opisani v `V2_INVESTMENT_CASH_INTEGRATION.md`.


## Milestone 4 — Portfolio Analytics & UX Polish

Read-only analytics, allocation, performance ranking, concentration, stale-price signal, search/sort/filter in izboljšan holding detail so podrobno opisani v `V2_PORTFOLIO_ANALYTICS.md`. Milestone ne spreminja SwiftData sheme ali Backup V7 formata.


## Milestone 5 — Historical Valuation & Portfolio History

Datirane cene, portfolio history, historical financial wealth trend in Backup V8 so dokumentirani v `V2_HISTORICAL_VALUATION.md`.
