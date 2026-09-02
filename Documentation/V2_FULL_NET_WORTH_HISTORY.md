# V2 Full Net Worth History

## Namen

Ta milestone zaključi zgodovinski net-worth model. Zgodovinski graf ne prikazuje več samo računov in investicij, ampak uporablja vse štiri komponente:

`računi + investicije + ročno premoženje - ročne obveznosti = neto premoženje`

## Novi modeli

- `AssetValueSnapshot` — datirana vrednost ročno vodenega premoženja.
- `LiabilityBalanceSnapshot` — datirano neodplačano stanje obveznosti.

Oba modela uporabljata `ManualWealthSnapshotSource`:

- `baseline` — začetna točka pri nadgradnji starejših podatkov,
- `manual` — uporabnikova ročna cenitev/stanje,
- `archived` — sistemski dogodek, ki od tega trenutka prispevek postavi na 0,
- `reactivated` — sistemski dogodek, ki ponovno aktivira zadnjo trenutno vrednost.

Sistemski dogodki so namenoma read-only, ker predstavljajo audit trail.

## Pravilo carry-forward

Za zgodovinski datum se uporabi zadnja znana vrednost na ali pred tem datumom. My Finance ne interpolira in ne ugiba vmesnih vrednosti.

`isIncludedInNetWorth` ostaja globalna uporabnikova odločitev: če je postavka izključena iz neto premoženja, je izključena tudi iz zgodovinskega net-worth izračuna.

## UX

`Premoženje -> postavka -> Zgodovina vrednosti` omogoča:

- graf vrednosti,
- datirane cenitve,
- opombo pri cenitvi,
- dodajanje starejših cenitev,
- urejanje in brisanje ročnih cenitev,
- privacy placeholder, kadar je vključeno `Skrij zneske`.

`Obveznosti -> postavka -> Zgodovina dolga` ponuja enak vzorec za stanje dolga.

Glavni seznam premoženja odpre detail zaslon namesto neposrednega editorja. Urejanje ostane dosegljivo iz toolbara ali swipe akcije.

## Full net worth

`WealthHistory` združi:

1. zgodovinsko stanje računov, vključno z investicijskimi cash poravnavami,
2. zgodovinsko tržno vrednost holdings,
3. zgodovinske Asset valuation snapshot-e,
4. zgodovinske Liability balance snapshot-e.

Dashboard uporablja isti zgodovinski model za spremembo neto premoženja v tekočem mesecu. `Napredek` zdaj prikazuje pravi `Neto premoženje` trend.

## SwiftData

Current schema: `3.3.0`.

Sprememba je aditivna: dodana sta nova modela, brez staged `SchemaMigrationPlan`. Ob prvem zagonu `ManualWealthHistoryService.bootstrapIfNeeded` obstoječim Asset/Liability zapisom doda baseline zgodovino.

## Backup V9

V9 doda:

- `assetValueSnapshots`,
- `liabilityBalanceSnapshots`.

Restore V1–V8 ostaja podprt. Stari backupi dobijo baseline zgodovino iz `currentValue/valuationDate` oziroma `currentBalance/balanceDate`. Za že arhivirano postavko se doda tudi sistemski zero-point, da aktualni zgodovinski net worth ostane skladen.

## Znane omejitve

- Ni samodejnih zunanjih cenitev nepremičnin ali dolgov.
- Med dvema ročnima vrednostma velja zadnja znana vrednost.
- Izključitev iz neto premoženja je globalna nastavitev in ni časovno verzionirana.
