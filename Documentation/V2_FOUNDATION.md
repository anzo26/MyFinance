# V2 foundation — schema, assets and liabilities

## Namen tega koraka

Ta sprememba uvaja najmanjši varen podatkovni temelj za V2. Ne dodaja še uporabniških zaslonov in ne spreminja obstoječih finančnih pravil.

## Dodano

- eksplicitni `VersionedSchema` za obstoječi V1/V1.5.4 store,
- `SchemaMigrationPlan` z aditivno lightweight migracijo v V2,
- model `Asset` za ročno vrednoteno nefinančno premoženje,
- model `Liability` za dolgove in druge obveznosti,
- `PersistenceController` kot enotna točka za ustvarjanje SwiftData containerja,
- `WealthCalculator` za ločen prikaz bruto sredstev, obveznosti in neto premoženja,
- unit testi za nove modele, izračune in in-memory V2 container.

## Migracijsko pravilo

- `MyFinanceSchemaV1` je zgodovinska pogodba za obstoječe podatke in se po merge-u ne sme spreminjati brez nove, preverjene migracije.
- Vsaka poznejša sprememba shranjenih polj ali odnosov zahteva novo schema verzijo, nov `MigrationStage` in disk migration test.
- Marketing verzija aplikacije in SwiftData schema verzija sta ločeni stvari.

## Pomembne meje

- `Asset` ni namenjen delnicam, ETF-jem, kriptovalutam ali drugim investicijskim pozicijam.
- Holdings in transakcije pozicij pridejo v naslednjem podatkovnem milestone-u.
- Aplikacija še vedno predpostavlja eno osnovno valuto in ne izvaja FX pretvorb.
- Asset/liability UI in Backup V5 sta dodana v naslednjem milestone-u `V2_WEALTH_MANAGEMENT.md`.
- Zgodovinska analiza ročno vrednotenega premoženja potrebuje valuation history model v kasnejšem koraku.

## Obvezen preizkus migracije

Pred merge-em:

1. Na telefonu ali simulatorju z V1.5.4 ustvari oziroma ohrani realne testne podatke.
2. Naredi šifriran V1.5.4 backup.
3. Namesti build z V2 foundation spremembo čez obstoječo aplikacijo.
4. Preveri račune, transakcije, recurring pravila, cilje in nastavitve.
5. Zaženi vseh obstoječih 46 testov in 9 novih testov.
6. Aplikacijo popolnoma zapri in ponovno odpri.
7. Šele nato merge-aj v `develop`.

## Nadaljevanje

Foundation je potrjen. Naslednji izvedeni korak je dokumentiran v `V2_WEALTH_MANAGEMENT.md`: Backup V5, asset/liability CRUD in priklop `WealthCalculator` na Dashboard.
