# V2.0.1 Release Readiness

## Build in testi

- `Product -> Clean Build Folder` uspe.
- `Product -> Build` uspe.
- `Product -> Test` izvede vseh **133 testov** in vsi so zeleni.
- Xcode prikazuje `2.0.1 (4)`.

## Upgrade iz V2.0.0

Na telefonu V2.0.1 namesti čez stabilni V2.0.0 build brez brisanja aplikacije.

Pred nadgradnjo naredi Backup V9. Po nadgradnji preveri, da so nespremenjeni:

- računi in cash stanja,
- holdings in količine,
- cost basis in P&L,
- broker settlement povezave,
- price history,
- assets/liabilities in full net worth.

## Investment UX smoke test

### Nova investicija

1. Dodaj ETF z nazivom `VWCE`.
2. Vnesi količino `10`, vloženo `1005 EUR`, trenutno vrednost `1200 EUR`.
3. Shrani brez odpiranja `Več možnosti`.
4. Preveri: quantity 10, cost basis 1005 EUR, market value 1200 EUR, donos 195 EUR.
5. Preveri, da se noben brokerski cash račun ni spremenil.

### Napredna začetna poravnava

1. Dodaj investicijo z vloženim zneskom 500 EUR.
2. Pod `Več možnosti` izberi broker in vključi cash poravnavo.
3. Preveri shortfall zaščito in cash po nakupu.
4. Shrani in preveri, da buy ni prikazan med prihodki/odhodki.

### Nakup

1. Na obstoječem holdingu izberi `Dodaj nakup`.
2. Vnesi samo količino, vloženi znesek in datum.
3. Preveri, da se cena na enoto izračuna sama.
4. Ponovi s provizijo pod `Več možnosti`.

### Prodaja

1. Izberi `Prodaj`.
2. Vnesi količino in neto prejeti znesek.
3. Preveri realized P&L in količino.
4. Poskusi prodati več od razpoložljive količine; Save mora ostati onemogočen.

### Posodobi vrednost

1. Izberi `Posodobi vrednost`.
2. Vnesi samo skupno vrednost pozicije.
3. Preveri market value in unrealized P&L.
4. Preveri, da quantity in cost basis ostaneta nespremenjena.

### Navigacija

- Glavni Investments zaslon privzeto ne prikazuje segmented status filtra.
- Zaprte/arhivirane pozicije so dostopne iz toolbar menija.
- `Analitika portfelja` ostane dostopna iz povzetka.
- Detail pozicije pokaže napredne metrike šele pod `Več podrobnosti`.

## Backup

Po UX testu naredi nov V9 export in restore smoke test. Format se v V2.0.1 ne spreminja.
