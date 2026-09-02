# V2 Milestone 5 — Historical Valuation & Portfolio History

## Namen

Ta milestone doda zgodovinsko vrednotenje investicij brez spreminjanja audit zgodovine nakupov/prodaj. My Finance ostane local-first in brez market-data API-ja: uporabnik ročno shrani ceno na določen datum, aplikacija pa iz cenitev in dejanskih Buy/Sell dogodkov izračuna zgodovinsko vrednost portfelja.

Glavno pravilo je, da aplikacija **ne izmišlja zgodovinskih cen**. Če za določen datum še ni ročne cenitve, lahko kot zadnjo znano opazovano ceno uporabi dejansko execution ceno nakupa ali prodaje. Če tudi te ni, je časovna točka označena kot nepopolna in se tržna vrednost ne prikazuje kot lažna ničla.

## Podatkovni model

### `HoldingPriceSnapshot`

Nova SwiftData entiteta hrani:

- `price` — ceno ene enote,
- `date` — datum cenitve,
- `source` — `baseline` ali `manual`,
- povezavo na `Holding`,
- `createdAt` in `updatedAt` za audit/razreševanje vrstnega reda.

`Holding.currentPrice` in `Holding.priceUpdatedAt` ostaneta denormaliziran current-value cache za hiter današnji UI. `HoldingPriceHistoryService` skrbi, da se vedno ujemata z najnovejšo veljavno cenitvijo.

Povezava je namenoma samo `HoldingPriceSnapshot → Holding`. Obstoječemu `Holding` nismo dodali novega inverse to-many polja, zato je schema sprememba čim bolj aditivna. Ob trajnem brisanju holdinga aplikacija njegove cenitve izbriše eksplicitno.

## Zgodovina cen

`HoldingPriceHistoryService` zagotavlja:

- eno cenitev na koledarski dan,
- `price > 0`,
- brez prihodnjih cenitev,
- starejša cenitev ne prepiše novejše trenutne cene,
- urejanje/brisanje najnovejše cenitve ponovno sinhronizira current price,
- zadnje preostale cenitve ni mogoče izbrisati,
- idempotenten bootstrap za holdings, ki so obstajali pred tem milestone-om.

Ob prvem zagonu po nadgradnji se vsakemu obstoječemu holdingu brez zgodovine ustvari en `baseline` snapshot iz njegove obstoječe `currentPrice` in `priceUpdatedAt`. To ne spremeni njegove današnje vrednosti.

## Historical valuation engine

`InvestmentHistory` združi tri vrste podatkov:

1. Buy/Sell zgodovino za količino in cost basis,
2. eksplicitne `HoldingPriceSnapshot` cenitve,
3. execution ceno zadnjega dejanskega Buy/Sell dogodka kot fallback pred oziroma med ročnimi cenitvami.

Za poljuben `asOf` datum izračuna:

- odprto količino,
- remaining cost basis,
- market value,
- realized P&L,
- unrealized P&L,
- skupni P&L,
- provizije,
- število odprtih pozicij,
- koliko pozicij uporablja transaction-price fallback,
- koliko pozicij nima nobene znane cene.

Če sta ročna cenitev in trade isti koledarski dan, ima prednost ročna cenitev. Sicer se uporabi časovno najnovejša dejansko znana opazovana cena.

## Portfolio history UX

`Investicije → Analitika → Zgodovina portfelja` vsebuje:

- obdobja `1M / 3M / 1L / Vse`,
- tržno vrednost portfelja,
- črtkano linijo preostalega cost basisa,
- današnji market value, cost basis, P&L in število odprtih pozicij,
- quality signal za trade-price fallback in nepopolne zgodovinske točke,
- razlago, da sprememba vrednosti vključuje tudi cash-flow nakupe/prodaje in zato ni TWR.

Pri `Skrij zneske` se skrije celoten graf, ne samo oznake osi. S tem oblika krivulje ne razkrije relativne velikosti ali gibanja portfelja.

## Holding price history UX

Na detailu pozicije je nov zaslon `Zgodovina cene`:

- trenutna cena,
- sprememba od prve eksplicitne cenitve,
- graf shranjenih cen,
- seznam cenitev z datumom in izvorom,
- dodajanje, urejanje in varno brisanje cenitev.

Uporabnik lahko vnese tudi starejšo ceno. Če obstaja novejša cenitev, trenutna cena ostane novejša.

## Progress in Dashboard

Zgodovinski finančni trend zdaj uporablja:

```text
stanje računov na datum
+ tržna vrednost holdings, vključenih v net worth, na datum
= finančno premoženje na datum
```

Buy/Sell cash settlement je upoštevan v zgodovinskem stanju brokerskega računa, zato se isti denar ne šteje dvakrat.

Pomembna meja: `Asset` in `Liability` trenutno še nimata lastne zgodovine vrednotenj. Zato zgodovinski graf v Napredku predstavlja **račune + investicije**, ne popolnega zgodovinskega net worth-a z današnjo vrednostjo nepremičnine ali dolga. Današnji Dashboard/Wealth net worth še vedno uporablja vse current vrednosti.

## SwiftData migracija

Current schema je `Schema.Version(3, 2, 0)` in vsebuje 11 persistentnih modelov. Dodana je samo nova entiteta `HoldingPriceSnapshot`; `Holding`, `InvestmentTransaction` in Buy/Sell settlement struktura ostanejo nespremenjeni.

Še vedno ni `SchemaMigrationPlan`. Ker V2 še ni izdan na `main`, uporabljamo eno trenutno shemo in avtomatsko lightweight migracijo. Regresijski disk test ustvari interni 3.1.0 Investments store brez price-history modela, ga odpre s current shemo in nato preveri varen, idempotenten bootstrap začetne cenitve.

## Backup V8

V8 doda `holdingPriceSnapshots` v šifriran payload.

- V8 vedno izvozi vsaj eno cenitev za vsak holding.
- V8 restore povrne točno zgodovino cen.
- V1–V7 ostanejo obnovljivi.
- V1–V7 restore za vsak holding ustvari eno baseline cenitev iz takratne `currentPrice`/`priceUpdatedAt`.
- Restore ostaja replace, ne merge.

Validacija zavrne neveljavno ceno, neznan source, orphan holding reference, prihodnji datum, podvojen ID in nepopoln V8 holding price-history payload.

## Namenoma izven milestone-a

- samodejni market-data API,
- intraday price history,
- FX/multi-currency zgodovina,
- TWR/IRR performance engine,
- dividendni/split dogodki,
- zgodovinske cenitve `Asset` in `Liability`.

## Obvezen QA

1. Na obstoječi V7 build namesti novi build brez brisanja aplikacije; današnje vrednosti holdings se ne smejo spremeniti.
2. Odpri `Zgodovina cene`; obstoječ holding mora imeti eno baseline cenitev.
3. Dodaj starejšo ceno in preveri, da current price ostane najnovejša cenitev.
4. Dodaj današnjo ceno; current price in P&L se morata osvežiti.
5. Uredi starejšo cenitev; current vrednost se ne sme spremeniti, če obstaja novejša.
6. Izbriši najnovejšo cenitev; current price mora pasti nazaj na prejšnjo.
7. Poskusi izbrisati edino preostalo cenitev; operacija mora biti blokirana.
8. Odpri `Zgodovina portfelja` in preveri `1M / 3M / 1L / Vse`.
9. Preveri, da pred prvo ročno cenitvijo graf uporablja zadnjo dejansko trade ceno kot fallback.
10. Preveri, da `Skrij zneske` skrije oba zgodovinska grafa.
11. Preveri Napredek: brokerski cash + historical holding value se ne smeta dvojno šteti.
12. Izvozi V8 backup, spremeni/izbriši cenitve in restore-aj; zgodovina mora biti identična.
13. Na simulatorju obnovi V7 backup; holdings morajo dobiti baseline history brez spremembe current value.
14. `Product → Test`: pričakovanih **111 testov**.
