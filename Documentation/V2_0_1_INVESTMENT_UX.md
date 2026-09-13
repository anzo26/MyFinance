# V2.0.1 — Investment UX Simplification

## Namen

V2.0.0 je uvedel zanesljivo investicijsko jedro, vendar je bil vsakdanji vnos preveč podoben brokerskemu računovodstvu. V2.0.1 ohrani isto podatkovno arhitekturo in finančne invariante, uporabniku pa pokaže samo informacije, ki jih dejansko potrebuje za osebni pregled financ.

Glavno UX načelo je:

> My Finance naj bo personal finance aplikacija, ki zna tudi investicije — ne portfolio accounting aplikacija, ki zna tudi osebne finance.

## Kaj uporabnik vpisuje

### Nova investicija

Privzeti vnos zahteva samo:

- naziv,
- opcijski ticker,
- vrsto investicije,
- količino,
- vloženi znesek,
- trenutno vrednost.

Iz teh podatkov My Finance sam izračuna:

- nabavno ceno na enoto,
- trenutno ceno na enoto,
- cost basis,
- trenutni P&L,
- donos v odstotkih.

Vnos je privzeto cash-neutral, zato pri uvozu obstoječe pozicije ne spremeni stanja brokerskega računa.

### Nakup

Privzeti vnos zahteva:

- količino,
- skupni vloženi znesek,
- datum.

Cena na enoto se izračuna samodejno. Provizija, brokerski cash račun in opomba so pod `Več možnosti`.

### Prodaja

Privzeti vnos zahteva:

- prodano količino,
- neto prejeti znesek,
- datum.

Cena na enoto se izračuna iz prejetega zneska in opcijske provizije. Oversell zaščita ostaja nespremenjena.

### Posodobitev vrednosti

Uporabnik vpiše skupno vrednost pozicije. My Finance iz trenutne količine izračuna ceno na enoto in jo shrani v obstoječi `HoldingPriceSnapshot` sistem.

Če na izbrani zgodovinski datum ni odprte količine, editor kot varen fallback pokaže vnos cene na enoto.

## Glavni zaslon investicij

Privzeto so prikazane samo odprte pozicije. Stalni segmented filter je odstranjen.

Glavni povzetek pokaže samo:

- vrednost portfelja,
- vloženo,
- donos.

Zaprte in arhivirane pozicije ter razvrščanje so dostopni v toolbar meniju. Podrobna allocation/ranking/concentration analitika ostaja na ločenem zaslonu `Analitika portfelja`.

## Detail pozicije

Prva raven pokaže:

- trenutno vrednost,
- vloženo,
- donos,
- količino,
- `Dodaj nakup`, `Prodaj`, `Posodobi vrednost`.

Tehnični podatki so prestavljeni v `Več podrobnosti`:

- povprečna nabavna cena,
- trenutna cena na enoto,
- delež portfelja,
- realized/unrealized P&L,
- provizije,
- brokerski račun,
- zgodovina vrednosti.

## Napredna brokerska poravnava

Cash settlement ni odstranjen. Je samo neobvezen in skrit pod `Več možnosti`.

Ko je vključen:

- buy zmanjša brokerski cash,
- sell poveča brokerski cash,
- preverjanje razpoložljivih sredstev ostane aktivno,
- shortcut za financiranje brokerja ostane na voljo,
- buy/sell še vedno nista income/expense.

## Podatkovni model in kompatibilnost

V2.0.1 ne spreminja SwiftData modelov:

- schema ostaja `3.3.0`,
- Backup ostaja `V9`,
- restore V1–V9 ostaja nespremenjen,
- obstoječi holdings, transakcije, settlement account povezave in price history se ne migrirajo ali prepisujejo.

Poenostavitev je pretežno presentation-layer sprememba. `InvestmentCalculator` dobi samo dve čisti helper funkciji za izračun cene na enoto iz uporabniku prijaznih skupnih zneskov.

## Finančni invarianti

Nespremenjeno ostaja:

- quantity in cost basis se računata iz `InvestmentTransaction` zgodovine,
- buy fee je del nabavne vrednosti,
- sell fee zmanjša neto izkupiček,
- prodaja ne sme preseči razpoložljive količine,
- buy/sell ne vplivata na income/expense analitiko,
- broker cash in market value holdings se ne štejeta dvakrat,
- price history ostane datiran in audit-friendly.

## Release gate

- Marketing Version: `2.0.1`
- Build: `4`
- SwiftData schema: `3.3.0`
- Backup payload: `V9`
- pričakovano: `133` zelenih unit testov
