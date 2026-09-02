# V2 Milestone 2 — Wealth Management

## Namen

Ta milestone prvič izpostavi V2 `Asset` in `Liability` modela uporabniku. V času tega milestone-a je uporabljal foundation V2 shemo. Investments milestone pozneje poenostavi še neizdane razvojne schema korake v eno trenutno shemo z avtomatsko lightweight migracijo; podatkovni model `Asset`/`Liability` pri tem ostane nespremenjen.

## Dodano

- `WealthView` kot centralni pregled premoženja in obveznosti,
- `AssetEditorView` za dodajanje in urejanje ročno vrednotenega premoženja,
- `LiabilityEditorView` za dodajanje in urejanje dolgov oziroma drugih obveznosti,
- arhiviranje, ponovna aktivacija in varno brisanje wealth postavk,
- Dashboard net worth uporablja `WealthCalculator`, zato vključuje račune + ročno premoženje − obveznosti,
- pritisk na kartico Neto premoženje odpre `WealthView`,
- dodatna povezava v Nastavitve → Premoženje in obveznosti,
- Backup payload V5 z `Asset` in `Liability`,
- restore V1–V5; starejši backupi ostanejo berljivi,
- pet novih backup/restore testov za wealth podatke.

## Pravila vrednotenja

- `Asset.currentValue` je pozitivna ročna ocena vrednosti.
- `Liability.currentBalance` je pozitivna magnituda dolga; `WealthCalculator` jo odšteje.
- Postavka z `isIncludedInNetWorth == false` se vodi v aplikaciji, vendar se ne všteva v neto premoženje.
- Arhivirana postavka se privzeto ne všteva v current wealth summary.
- Vse V2 wealth postavke morajo biti v osnovni valuti aplikacije. FX pretvorbe še niso podprte.
- Investicije, ETF-ji, delnice in kriptovalute ne uporabljajo `Asset`; ločeni `Holding` modeli so implementirani v naslednjem milestone-u `V2_INVESTMENTS.md`.

## Pomembna omejitev zgodovine

`Asset` in `Liability` trenutno hranita samo trenutno ročno vrednost oziroma trenutno stanje dolga. Zato Dashboard mesečno spremembo pod naslovom Neto premoženje izrecno označi kot **Računi ta mesec**. Zgodovinske spremembe ročnega premoženja bodo zahtevale valuation-history model v kasnejšem V2 koraku.

## Backup V5

V5 payload vedno vsebuje `assets` in `liabilities`, tudi kadar sta seznama prazna. Polji sta v Codable modelu optional samo zato, da lahko trenutna aplikacija še vedno dekodira stare V1–V4 datoteke.

Restore ostaja replace operacija. Ob obnovi starega V1–V4 backupa se trenutne V2 wealth postavke odstranijo, ker v zgodovinskem backupu niso obstajale. To je namerno in sledi obstoječi semantiki »obnovi in zamenjaj«.

## Obvezen QA

1. Dodaj vsaj eno nepremičnino ali vozilo in preveri Dashboard net worth.
2. Dodaj obveznost in preveri, da se net worth zmanjša za trenutno stanje dolga.
3. Izklopi »Vključi v neto premoženje« in preveri, da postavka ostane v seznamu, summary pa se spremeni.
4. Arhiviraj in ponovno aktiviraj asset ter liability.
5. Uredi vrednost in preveri takojšen preračun Dashboarda.
6. Izvozi V5 backup, spremeni/izbriši wealth podatke in jih obnovi.
7. Obnovi še en starejši V4 backup in preveri, da aplikacija ostane stabilna.
8. Zaženi vseh 60 unit testov.

## Naslednji milestone

Investicijski milestone je implementiran in dokumentiran v `V2_INVESTMENTS.md`: `Holding`, auditable `InvestmentTransaction`, moving-average cost basis, realized/unrealized P&L, current wealth integracija; cash settlement in Backup V7 sta dokumentirana v `V2_INVESTMENT_CASH_INTEGRATION.md`.
