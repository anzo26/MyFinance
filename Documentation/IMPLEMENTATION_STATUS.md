# Implementation status — V2.0.1 simple investments candidate

## Trenutno stanje

My Finance ostaja local-first osebni finance tracker. V2.0.1 poenostavlja investicije na raven, ki je primerna za vsakdanjo uporabo:

- račun vrste `Investicije` predstavlja skupno trenutno vrednost pri brokerju,
- uporabnik ne vnaša ETF-jev, tickerjev, količin, Buy/Sell poslov ali cost basisa,
- `Posodobi vrednost` zapiše `BalanceSnapshot`,
- prenos TRR → Investicije je navaden transfer in ni odhodek,
- sprememba tržne vrednosti ni prihodek/odhodek,
- Dashboard, Računi, Premoženje in Napredek uporabljajo isto zgodovinsko vrednost investicijskega računa.

Stari modeli `Holding`, `InvestmentTransaction` in `HoldingPriceSnapshot` ostajajo v trenutni shemi zaradi backward compatibility. Njihov UI ni več dosegljiv iz aplikacije. Če stari investicijski račun še nima ročne account-value cenitve, obstoječi holdings ostanejo legacy fallback. Prva ročna posodobitev skupne vrednosti preklopi ta račun na novi preprosti način brez brisanja starih podatkov.

## Tehnični podatki

- Marketing Version `2.0.1`,
- Build `4`,
- iOS deployment target 17.0,
- SwiftUI + SwiftData,
- brez third-party paketov,
- 140 unit test metod,
- Backup `V9`,
- SwiftData current schema `3.3.0`,
- brez nove migracije za V2.0.1.

## Ključni finančni invarianti

- začetno stanje ni prihodek,
- prenos med lastnimi računi ni prihodek ali odhodek,
- ročna posodobitev investicijske vrednosti ni transakcija,
- po ročni cenitvi se upoštevajo samo kasnejši prenosi/transakcije do naslednje cenitve,
- investicijski račun se v wealth summary prikazuje kot `Investicije`, ne kot običajen cash račun,
- legacy holdings se ne štejejo dvakrat po preklopu računa na simple mode,
- assets/liabilities in full net-worth history ostanejo nespremenjeni,
- `-0,00` se pri prikazu zneskov normalizira na `0,00`.

## Release gate

Pred merge-em v `main`:

1. Clean Build Folder.
2. Build.
3. Vseh 140 testov zelenih.
4. V2.0.1 namesti čez obstoječo aplikacijo brez brisanja.
5. Preveri investicijski račun, transfer, `Posodobi vrednost`, zgodovino in net-worth.
6. Izvozi in obnovi Backup V9.
