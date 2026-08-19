# V1 scope

## Namen V1

V1 mora zagotoviti stabilno lokalno jedro osebnih financ: računi, transakcije, pravilni prenosi, pregled stanja, osnovna analitika, varnost in prenosljiv backup.

## Implementirano

### Pregled

- neto premoženje,
- sprememba neto premoženja v tekočem mesecu,
- prihodki tekočega meseca,
- odhodki tekočega meseca,
- stopnja prihranka,
- do štiri aktivne račune,
- do pet zadnjih transakcij.

### Računi

- tipi: TRR, varčevanje, gotovina, investicije, drugo,
- ustvarjanje in urejanje,
- začetno stanje,
- trenutno izračunano stanje,
- pregled transakcij računa,
- arhiviranje in ponovna aktivacija,
- trajno brisanje samo praznega računa brez transakcij/snapshotov,
- skupno stanje aktivnih računov v seznamu računov.

### Transakcije

- odhodek,
- prihodek,
- prenos med lastnimi računi,
- kategorija, datum in opomba,
- urejanje,
- brisanje,
- iskanje po opombi, kategoriji in računih,
- filter po vrsti,
- filter po aktivnem računu,
- grupiranje po dnevu, mesecu ali letu,
- privzeti račun za hitri vnos,
- datumska validacija proti prihodnosti in datumu odprtja računa.

### Kategorije

- privzete seed kategorije,
- lastne kategorije,
- tip prihodka ali odhodka,
- SF Symbol ikona,
- izbira barve,
- urejanje,
- arhiviranje.

### Napredek

- obdobja: mesec, leto, celotno obdobje,
- pregled neto premoženja,
- sprememba neto premoženja,
- prihodki in odhodki,
- savings rate,
- cashflow zgodovina,
- poraba po kategorijah,
- lokalno izračunan insight.

### Nastavitve in UX

- valuta: EUR, USD, GBP, CHF,
- opozorilo, da sprememba valute ne izvaja FX pretvorbe,
- sistemski / svetli / temni videz,
- privzeti račun za hitri vnos,
- lokalni zaklep,
- šifriran backup in restore,
- semantične barve prihodkov/odhodkov/prenosov,
- barvne ikone računov in kategorij,
- lastna app ikona.

### Varnost

- LocalAuthentication app lock,
- password-based encrypted backup,
- validacija pred destructive restore korakom,
- rollback ob persistence napakah.

### Testi

- 15 unit testov za ključna finančna pravila in backup scenarije,
- `Scripts/verify.sh` za `build-for-testing`,
- ročni smoke/regresijski checklist.

## Zavestno ni v V1

- bančni sync,
- backend,
- uporabniški računi,
- iCloud sync,
- samodejni menjalni tečaji,
- recurring transactions,
- finančni cilji in milestones,
- holdings in investicijske pozicije,
- izračun investicijske donosnosti,
- liabilities kot ločen model,
- widgeti,
- Apple Watch,
- napredni AI insights.

## Predlagano nadaljevanje

### V1.5

- finančni cilji,
- milestones,
- recurring transactions,
- izboljšani lokalni insights.

### V2

- holdings,
- assets/liabilities,
- naprednejša investicijska analiza.

### V3

- opcijski iCloud sync,
- widgeti,
- dodatne Apple integracije.
