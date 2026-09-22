# V2.0.1 — Simple Investment Accounts

## Namen

My Finance ni brokerska aplikacija. Broker že hrani količine, nakupe, prodaje, provizije in davčno zgodovino. My Finance potrebuje predvsem odgovor na vprašanje: koliko je investicijski del mojega premoženja trenutno vreden?

## Uporabniški model

Uporabnik ustvari račun vrste `Investicije` in vnese začetno skupno vrednost.

Na detailu sta dve dejanji:

- `Prenesi sredstva`
- `Posodobi vrednost`

### Prenesi sredstva

Gre za navaden `FinanceTransaction.transfer` med lastnimi računi. Ne vpliva na prihodke, odhodke ali savings rate.

### Posodobi vrednost

Uporabnik prepiše skupno vrednost iz brokerske aplikacije. My Finance shrani `BalanceSnapshot` z datumom in vrednostjo.

Posodobitev vrednosti ni finančna transakcija.

## Izračun stanja

Pred prvo ročno cenitvijo velja običajna account logika:

```text
začetna vrednost + prenosi/transakcije
```

Po cenitvi:

```text
zadnja ročna vrednost
+ transakcije/prenosi po tej cenitvi
```

Naslednja ročna cenitev ponovno postane nova referenčna skupna vrednost.

## Zgodovina in net worth

`WealthCalculator` in `WealthHistory` investicijske račune prikazujeta ločeno kot investicije, vendar njihov znesek vstopa v isti skupni net worth.

`BalanceSnapshot` je že del trenutne sheme in Backup V9, zato V2.0.1 ne potrebuje nove SwiftData migracije ali nove backup verzije.

## Legacy compatibility

`Holding`, `InvestmentTransaction`, `HoldingPriceSnapshot` in povezani servisi ostajajo v kodi in shemi.

- če star investicijski račun še nima ročne `BalanceSnapshot` cenitve, legacy holdings ostanejo fallback,
- ko uporabnik na tem računu prvič izbere `Posodobi vrednost`, račun preklopi na simple account-value model,
- legacy holdings se od tega trenutka ne prištejejo dodatno,
- stari podatki se fizično ne izbrišejo.

S tem je prehod varen in brez destruktivne migracije.
