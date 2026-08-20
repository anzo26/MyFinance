# V1.5 scope

## Implementirano jedro

### Računi in transakcije

- računi, začetna stanja in arhiviranje,
- prihodki, odhodki in prenosi,
- urejanje, brisanje, iskanje, filtri in grupiranje,
- pregled zgodovine aktivnih in arhiviranih računov,
- zaščita pred brisanjem povezanih podatkov.

### Ponavljajoče transakcije

- tedensko, na 2 tedna, mesečno, četrtletno in letno,
- aktivno/zaustavljeno stanje,
- potrditev oziroma preskok,
- zaradi pravila se stanje ne spremeni samodejno,
- badge za čakajoče potrditve.

### Finančni cilji

- ročno sledenje,
- sledenje stanju računa,
- milestones,
- rok in mesečna projekcija,
- aktivni, doseženi in arhivirani cilji.

### Napredek in vpogledi

- mesec, leto in vse,
- net worth, cashflow, savings rate in kategorije,
- primerjava primerljivih obdobij,
- lokalni vpogledi brez AI-ja ali strežnika.

### Nastavitve, varnost in backup

- EUR, USD, GBP in CHF brez FX pretvorbe,
- sistemski/svetli/temni videz,
- privzeti račun,
- Face ID / Touch ID / device passcode,
- skrivanje zneskov,
- AES-GCM šifriran backup in replace restore,
- backup osnovne valute in privzetega računa.

## Zavestno zunaj V1.5

- bančni sync,
- backend in uporabniški računi,
- iCloud sync,
- menjalni tečaji in hkratna večvalutna analitika,
- investment holdings in donosnost,
- assets/liabilities kot ločena modela,
- widgeti, Apple Watch in druge Apple integracije,
- AI-generirani nasveti.

## Naslednji večji sklop

V2 naj se začne šele po stabilnem V1.5.3 release gate-u. Predlagani vrstni red:

1. eksplicitna SwiftData migracijska strategija,
2. assets/liabilities podatkovni model,
3. holdings in transakcije pozicij,
4. vrednotenje in donosnost,
5. šele nato zunanji cenovni podatki.
