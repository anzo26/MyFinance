# V2.0.1 Release Readiness

## Build in testi

- `Product -> Clean Build Folder` uspe.
- `Product -> Build` uspe.
- `Product -> Test` izvede vseh **140 testov** in vsi so zeleni.
- Xcode prikazuje `2.0.1 (4)`.
- SwiftData schema ostaja `3.3.0`.
- Backup ostaja `V9`.

## Upgrade iz V2.0.0 / prejšnjega V2.0.1 kandidata

Na telefonu novi build namesti čez obstoječo aplikacijo brez brisanja.

Pred nadgradnjo naredi Backup V9. Po nadgradnji preveri, da so nespremenjeni:

- TRR, varčevanje, gotovina in transakcije,
- assets/liabilities,
- cilji in recurring pravila,
- obstoječi legacy investment podatki v store-u,
- full net worth.

## Simple investments smoke test

### Nov investicijski račun

1. V `Računi` dodaj račun vrste `Investicije`.
2. Kot začetno vrednost vnesi npr. `1000 EUR`.
3. Na Dashboardu, v Računih in Premoženju mora biti vrednost `1000 EUR`.

### Prenos

1. Naredi transfer `TRR -> Investicije` za `500 EUR`.
2. TRR se zmanjša za 500 EUR.
3. Investicijski račun se poveča za 500 EUR.
4. Skupni net worth se ne spremeni.
5. Prihodki, odhodki in savings rate se ne spremenijo.

### Posodobi vrednost

1. Odpri investicijski račun.
2. Izberi `Posodobi vrednost`.
3. Vpiši npr. `1560 EUR`.
4. Trenutna vrednost mora biti 1560 EUR.
5. Ne sme nastati income/expense transakcija.
6. Zgodovina mora dobiti novo datirano vrednost.

### Prenos po cenitvi

1. Po cenitvi prenesi dodatnih `100 EUR` na investicijski račun.
2. Stanje mora postati `1660 EUR`.
3. Nato v `Posodobi vrednost` vpiši dejansko broker vrednost, npr. `1645 EUR`.
4. Nova referenčna vrednost mora biti `1645 EUR`.

### Legacy compatibility

Če ima naprava stare holdings:

1. Preveri net worth pred ročno account-value cenitvijo.
2. Na starem investicijskem računu izberi `Posodobi vrednost` in vnesi skupno broker vrednost.
3. Net worth ne sme dvojno šteti starega holdinga in nove account value.
4. Stari podatki se ne smejo fizično izbrisati.

### Zero formatting

Preveri račun z vrednostjo zelo blizu nič. UI mora prikazati `0,00`, nikoli `-0,00`.

## Backup

1. Po zgornjem testu izvozi Backup V9.
2. Spremeni investicijsko vrednost.
3. Obnovi V9 backup.
4. Preveri, da se povrnejo `BalanceSnapshot` vrednosti in trenutno stanje.
5. Na testni kopiji preveri tudi starejši backup z legacy holdings.
