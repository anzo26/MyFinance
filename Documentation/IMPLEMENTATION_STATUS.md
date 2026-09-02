# Implementation status — V2 investments

## Trenutno stanje

Projekt temelji na stabilni V1.5.4 osnovi in ima zaključeno trenutno V2 jedro za wealth, investicije, broker cash in portfolio analytics:

- ena trenutna SwiftData schema z avtomatsko lightweight migracijo iz V1.5.4 in internega Wealth store-a,
- `Asset` in `Liability` z wealth management UI,
- `Holding` in `InvestmentTransaction` z auditable buy/sell zgodovino,
- `InvestmentCalculator` za quantity, moving-average cost basis, realized/unrealized P&L in provizije,
- `InvestmentAnalytics` za allocation, total return, concentration, ranking in price-freshness signal,
- current net worth vključuje račune + ročno premoženje + investicije − obveznosti,
- Backup V7 z restore podporo za payload verzije 1–7.

## Tehnični podatki

- iOS deployment target 17.0,
- SwiftUI + SwiftData,
- brez third-party paketov,
- shared scheme `MyFinance`,
- test target `MyFinanceTests`,
- 92 unit test metod,
- payload backup version 7,
- SwiftData current schema `MyFinanceSchema` (`Schema.Version(3, 1, 0)`), brez staged migration plana med neizdanimi V2 milestone-i.

## Ključni investicijski invarianti

- količina in cost basis se ne shranjujeta kot ročno popravljiv povzetek, temveč se izračunata iz buy/sell zgodovine,
- prodaja ne sme preseči količine, razpoložljive na datum transakcije,
- buy fee je del nabavne vrednosti; sell fee zmanjša realized izkupiček,
- odprte pozicije ni mogoče arhivirati,
- arhiviranje zaprte pozicije ne izbriše realized P&L zgodovine,
- povezan račun mora biti vrste `Investicije`,
- stanje povezanega računa predstavlja brokerski cash in se šteje ločeno od tržne vrednosti pozicij,
- tržna cena je ročno vnesena v osnovni valuti aplikacije.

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
- ni zgodovine cen oziroma valuation snapshots za holdings,
- historical Progress net-worth trend zato še ne more pravilno prikazati pretekle tržne vrednosti portfelja,
- buy/sell dogodki ne ustvarjajo `FinanceTransaction`; brokerski račun je v tem milestone-u cash-only organizacijska povezava,
- ni dividend, splitov, davčnih lotov ali FIFO-specifične davčne analitike.

## Naslednji korak

Valuation/price history za zgodovinski graf portfelja in net worth trend. Current analytics ostane read-only nad obstoječim buy/sell jedrom.

## V2 Milestone 3.1 — Investment Cash Integration

Implementirano: settlement account na Buy/Sell, preverjanje sredstev, projected cash UX, hiter transfer, account-integrity, cash-neutral V6 kompatibilnost in Backup V7.


## V2 Milestone 4 — Portfolio Analytics & UX Polish

Implementirano: portfolio allocation, total/simple return, largest/best/worst, Top-3 concentration, stale-price quality signal, status filter, search/sort, izboljšan holding detail in 92-testni regresijski paket.
