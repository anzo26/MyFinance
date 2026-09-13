# Implementation status — V2.0.1 investment UX candidate

## Trenutno stanje

Projekt temelji na stabilni V1.5.4 osnovi in ima zaključeno V2 jedro za wealth, investicije, broker cash, portfolio analytics ter celotno zgodovino neto premoženja:

- ena trenutna SwiftData schema z avtomatsko lightweight migracijo; brez staged migration plana med neizdanimi V2 milestone-i,
- `Asset` in `Liability` z wealth management UI ter datirano zgodovino vrednosti/stanja,
- `Holding` in `InvestmentTransaction` z auditable buy/sell zgodovino in broker-cash settlementom,
- `InvestmentCalculator` za quantity, moving-average cost basis, realized/unrealized P&L in provizije,
- `InvestmentAnalytics` za allocation, total return, concentration, ranking in price-freshness signal,
- `HoldingPriceSnapshot`, `HoldingPriceHistoryService` in `InvestmentHistory` za datirane cenitve ter historical portfolio value,
- `AssetValueSnapshot`, `LiabilityBalanceSnapshot` in `ManualWealthHistoryService` za zgodovino ročnega premoženja in dolgov,
- `WealthHistory` za zgodovinski full net worth: računi + investicije + assets - liabilities,
- Backup V9 z restore podporo za payload verzije 1–9.

## Tehnični podatki

- Marketing Version `2.0.1`,
- Build `4`,

- iOS deployment target 17.0,
- SwiftUI + SwiftData,
- brez third-party paketov,
- shared scheme `MyFinance`,
- test target `MyFinanceTests`,
- 133 unit test metod,
- payload backup version 9,
- SwiftData current schema `MyFinanceSchema` (`Schema.Version(3, 3, 0)`), brez staged migration plana med neizdanimi V2 milestone-i.

## Ključni finančni invarianti

- prenosi med lastnimi računi niso prihodek ali odhodek,
- buy/sell nista income/expense; settled posli vplivajo na brokerski cash prek ločene settlement logike,
- količina in cost basis se računata iz buy/sell zgodovine, ne iz ročno popravljivega povzetka,
- prodaja ne sme preseči količine, razpoložljive na datum transakcije,
- buy fee je del nabavne vrednosti; sell fee zmanjša realized izkupiček,
- odprte pozicije ni mogoče arhivirati,
- povezan račun mora biti vrste `Investicije`,
- zgodovinske investicijske vrednosti uporabljajo zadnjo znano cenitev ali execution-price fallback; neznane cene se ne izmišljajo,
- zgodovinske Asset/Liability vrednosti uporabljajo zadnjo znano vrednost na ali pred datumom,
- archive/reactivate dogodki ročnega premoženja so sistemski audit dogodki,
- current in historical net worth uporabljata isti finančni pomen komponent in ne podvajata brokerskega casha.

## Release gate

Na macOS/Xcode okolju:

```text
Product → Clean Build Folder
Product → Build
Product → Test
```

Pričakovan rezultat je 133 zelenih testov. Nato izvedi celoten `TEST_CHECKLIST.md` in `V2_0_1_RELEASE_READINESS.md` na simulatorju ter fizičnem iPhonu.

## Znane omejitve

- ni market-data API-ja ali samodejnega osveževanja cen,
- ni FX pretvorb in multi-currency portfelja,
- Asset/Liability cenitve so ročne,
- med dvema cenitvama velja zadnja znana vrednost,
- `isIncludedInNetWorth` ni časovno verzioniran,
- ni dividend, splitov, davčnih lotov, FIFO-specifične davčne analitike ali TWR/IRR.

## Zaključeni V2 milestone-i

- V2 Foundation — Asset/Liability podatkovna osnova.
- Wealth Management — wealth UI in Backup V5.
- Investments — holdings, auditable Buy/Sell in Backup V6.
- Investment Cash Integration — broker settlement in Backup V7.
- Portfolio Analytics — allocation, ranking, concentration in UX polish.
- Historical Valuation — `HoldingPriceSnapshot`, portfolio history, schema 3.2.0 in Backup V8.
- Full Net Worth History — Asset/Liability history, `WealthHistory`, schema 3.3.0 in Backup V9.

## V2.0.1 UX poenostavitev

V2.0.1 ne spreminja podatkovnega modela. Investicijski engine ostane audit-first, uporabniški vnos pa je poenostavljen na skupne zneske, ki jih uporabnik vidi pri brokerju. Broker cash, provizije in druge napredne možnosti so skrite pod `Več možnosti`.

Podrobnosti: `V2_0_1_INVESTMENT_UX.md`.

## Naslednji korak

Zaključni V2.0.1 device QA iz `V2_0_1_RELEASE_READINESS.md`, nato commit in merge po običajnem `develop -> main` workflowu ter tag `v2.0.1`.
