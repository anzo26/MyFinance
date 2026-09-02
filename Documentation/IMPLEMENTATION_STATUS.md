# Implementation status — V2 historical valuation

## Trenutno stanje

Projekt temelji na stabilni V1.5.4 osnovi in ima zaključeno trenutno V2 jedro za wealth, investicije, broker cash, portfolio analytics in historical valuation:

- ena trenutna SwiftData schema z avtomatsko lightweight migracijo iz V1.5.4 in internega Wealth store-a,
- `Asset` in `Liability` z wealth management UI,
- `Holding` in `InvestmentTransaction` z auditable buy/sell zgodovino,
- `InvestmentCalculator` za quantity, moving-average cost basis, realized/unrealized P&L in provizije,
- `InvestmentAnalytics` za allocation, total return, concentration, ranking in price-freshness signal,
- `HoldingPriceSnapshot`, `HoldingPriceHistoryService` in `InvestmentHistory` za datirane cenitve ter historical portfolio value,
- current net worth vključuje račune + ročno premoženje + investicije − obveznosti,
- Backup V8 z restore podporo za payload verzije 1–8.

## Tehnični podatki

- iOS deployment target 17.0,
- SwiftUI + SwiftData,
- brez third-party paketov,
- shared scheme `MyFinance`,
- test target `MyFinanceTests`,
- 111 unit test metod,
- payload backup version 8,
- SwiftData current schema `MyFinanceSchema` (`Schema.Version(3, 2, 0)`), brez staged migration plana med neizdanimi V2 milestone-i.

## Ključni investicijski invarianti

- količina in cost basis se ne shranjujeta kot ročno popravljiv povzetek, temveč se izračunata iz buy/sell zgodovine,
- prodaja ne sme preseči količine, razpoložljive na datum transakcije,
- buy fee je del nabavne vrednosti; sell fee zmanjša realized izkupiček,
- odprte pozicije ni mogoče arhivirati,
- arhiviranje zaprte pozicije ne izbriše realized P&L zgodovine,
- povezan račun mora biti vrste `Investicije`,
- stanje povezanega računa predstavlja brokerski cash in se šteje ločeno od tržne vrednosti pozicij,
- tržna cena je ročno vnesena v osnovni valuti aplikacije,
- zgodovinska tržna vrednost uporablja zadnjo znano ročno cenitev oziroma dejansko execution ceno kot fallback; neznane cene se ne izmišljajo.

## Release gate za ta milestone

Na macOS/Xcode okolju:

```text
Product → Clean Build Folder
Product → Build
Product → Test
```

Nato izvedi investicijske scenarije v `V2_INVESTMENTS.md` in celoten `TEST_CHECKLIST.md` na simulatorju ter fizičnem iPhonu.

## Znane omejitve

- ni market-data API-ja ali samodejnega osveževanja cen,
- ni FX pretvorb in multi-currency portfelja,
- ni samodejnega market-data feed-a; price history je ročen,
- zgodovinski Progress trend vključuje račune + investicije, ne pa še preteklih vrednosti ročnih `Asset`/`Liability` postavk,
- buy/sell dogodki ne ustvarjajo `FinanceTransaction`; settled posli vplivajo na brokerski cash prek ločene investicijske settlement logike,
- ni dividend, splitov, davčnih lotov ali FIFO-specifične davčne analitike.

## Naslednji korak

Zaključni V2 polish: po potrebi zgodovina vrednotenj za `Asset`/`Liability`, nato celoten release QA, dokumentacija/versioning in `develop → main`.

## V2 Milestone 3.1 — Investment Cash Integration

Implementirano: settlement account na Buy/Sell, preverjanje sredstev, projected cash UX, hiter transfer, account-integrity, cash-neutral V6 kompatibilnost in Backup V7.


## V2 Milestone 4 — Portfolio Analytics & UX Polish

Implementirano: portfolio allocation, total/simple return, largest/best/worst, Top-3 concentration, stale-price quality signal, status filter, search/sort, izboljšan holding detail in 92-testni regresijski paket.


## V2 Milestone 5 — Historical Valuation & Portfolio History

Implementirano: `HoldingPriceSnapshot`, varen price-history CRUD/bootstrap, historical portfolio chart, historical financial wealth trend (accounts + investments), Backup V8 in regresijski paket s 111 testi.
