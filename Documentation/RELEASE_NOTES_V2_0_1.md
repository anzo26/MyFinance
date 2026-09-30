# My Finance 2.0.1 — Release notes

V2.0.1 bistveno poenostavi investicije.

## Investicije kot preprost račun

Namesto posameznih ETF-jev, nakupov, prodaj, količin in cen na enoto zdaj dodaš samo račun vrste `Investicije`.

Vpišeš vrednost, ki jo vidiš pri brokerju, na primer:

```text
Investicije
1.086,42 €
```

Ko želiš stanje osvežiti, odpreš račun in izbereš `Posodobi vrednost`.

## Prenosi ostanejo finančno pravilni

Če nakažeš 500 € iz TRR na brokerja, zabeležiš navaden prenos:

```text
TRR → Investicije
500 €
```

To ni odhodek in ne spremeni skupnega neto premoženja.

Kasneje v `Posodobi vrednost` vpišeš dejansko skupno vrednost pri brokerju. Ta posodobitev prav tako ni prihodek ali odhodek.

## Zgodovina

Vsaka ročna posodobitev ustvari zgodovinsko točko. Napredek in net-worth zato poznata zgodovinsko vrednost investicijskega računa brez vodenja posameznih poslov.

## Združljivost

- SwiftData schema ostaja 3.3.0.
- Backup ostaja V9.
- Stari investicijski podatki se ne izbrišejo.
- Legacy holding engine ostane samo zaradi kompatibilnosti.
- `-0,00` je pri prikazu zneskov popravljeno v `0,00`.
