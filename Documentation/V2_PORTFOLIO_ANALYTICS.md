# V2 Milestone 4 — Portfolio Analytics & UX Polish

## Namen

Ta milestone nadgradi že stabilno investicijsko jedro brez novega persistentnega modela. Vsi podatki so **izračunani** iz `Holding`, `InvestmentTransaction` in ročno vnesenih trenutnih cen, zato ni nove SwiftData migracije in Backup V7 ostane nespremenjen.

Cilj je profesionalen, vendar pošten local-first pregled portfelja: uporabnik hitro razume trenutno vrednost, donos, razporeditev, koncentracijo in kakovost vhodnih cen.

## Analytics layer

Nov `InvestmentAnalytics` je read-only servis nad `InvestmentCalculator`.

Izračuna:

- trenutno vrednost portfelja,
- preostali cost basis odprtih pozicij,
- realized, unrealized in total P&L,
- bruto vrednost vseh zgodovinskih nakupov,
- enostavni skupni donos `% = total P&L / bruto nakupi`,
- status pozicije: odprta, zaprta ali arhivirana,
- delež odprte pozicije v trenutni market value portfelja,
- razporeditev po `HoldingType`,
- največjo, najboljšo in najslabšo odprto pozicijo,
- koncentracijo treh največjih pozicij,
- število odprtih pozicij z ročno ceno, starejšo od 30 dni.

`Skupni donos` namenoma ni predstavljen kot TWR ali IRR. Brez zgodovine vrednotenj/cen teh naprednejših metrik ni mogoče pošteno izračunati.

## Portfolio UX

### Glavni zaslon Investicije

- hero povzetek: market value, total P&L, skupni donos in current cost basis,
- direkten link `Odpri analitiko portfelja`,
- segmentiran filter `Odprte / Zaprte / Arhiv.`,
- iskanje po imenu, simbolu, vrsti in povezanem računu,
- sortiranje po vrednosti, donosu, P&L ali imenu,
- contextual empty states za vsak filter in iskanje,
- vrstice pozicij pokažejo market value ter total P&L + donos,
- stale-price signal v podnaslovu odprte pozicije.

### Analitika portfelja

Ločen zaslon vsebuje:

1. povzetek portfelja,
2. razporeditev po odprtih pozicijah,
3. razporeditev po vrstah sredstev,
4. largest/best/worst in Top-3 concentration,
5. opozorilo, ko so ročne cene starejše od 30 dni,
6. transparentno razlago metodologije simple return.

Razporeditev uporablja samo **odprte pozicije z market value > 0**. Zaprte/arhivirane pozicije ohranijo historical realized P&L, vendar nimajo trenutnega deleža portfelja.

### Detail pozicije

- market value in total P&L sta primarna,
- prikazana sta total return in delež v trenutnem portfelju,
- valuation sekcija pokaže trenutno ceno in datum zadnje posodobitve,
- stale cena dobi jasno opozorilo,
- Buy/Sell zgodovina je združena po datumu,
- obstoječa edit/delete validacija in broker-cash settlement ostaneta nespremenjena.

## Privacy

`Skrij zneske` prikrije:

- denarne vrednosti,
- P&L,
- donos %,
- allocation %,
- koncentracijo in performance metrike.

Allocation progress bars se pri skritih zneskih ne rišejo, ker bi same razkrivale približno strukturo portfelja.

## Persistence in backup

Ta milestone:

- ne dodaja `@Model` tipov,
- ne spreminja SwiftData sheme,
- ne spreminja Backup V7 formata,
- ne spreminja Buy/Sell settlement pravil,
- ne spreminja income/expense/cashflow analitike.

Zato ni migracijskega koraka.

## Testi

Dodanih je 8 testov za `InvestmentAnalytics`:

- simple total return,
- allocation po pozicijah in vrstah,
- largest/best/worst in Top-3 concentration,
- status counts,
- archived realized P&L brez current allocation,
- stale-price threshold,
- partial-sale total return,
- empty position brez umetnega return %.

Skupni pričakovani paket po milestone-u: **92 unit testov**.

## Obvezen QA

1. `Product → Clean Build Folder`, `Build`, `Test`; vseh 92 testov zelenih.
2. Odpri Investicije in preveri `Odprte / Zaprte / Arhiv.` filter.
3. Preveri iskanje po tickerju, nazivu, vrsti in brokerskem računu.
4. Preveri sortiranje po vrednosti, donosu, P&L in imenu.
5. Odpri `Analitika portfelja` in ročno preveri allocation odstotke za 2–3 znane pozicije.
6. Preveri largest/best/worst in Top-3 concentration.
7. Nastavi eni odprti poziciji datum cene >30 dni nazaj in preveri stale-price opozorilo.
8. Na detailu preveri total P&L, delež portfelja in grupirano Buy/Sell zgodovino.
9. Vklopi `Skrij zneske`; denar, performance %, allocation % in progress bari ne smejo razkrivati strukture.
10. Naredi Buy/Sell in preveri, da broker cash, P&L in analytics ostanejo konsistentni.
11. Backup V7 export/restore smoke test mora še vedno delovati brez spremembe formata.
