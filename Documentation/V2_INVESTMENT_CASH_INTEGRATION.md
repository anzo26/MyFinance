# V2 Milestone 3.1 — Investment Cash Integration

Ta milestone poveže investicijske nakupe in prodaje z denarnim stanjem brokerskega računa, ne da bi jih napačno obravnaval kot prihodek ali odhodek.

## Finančno pravilo

- `Holding.account` je privzeti brokerski račun za nove posle.
- Vsak `InvestmentTransaction` lahko shrani svoj settlement account.
- **Buy**: cash račun se zmanjša za `quantity × price + fee`.
- **Sell**: cash račun se poveča za `quantity × price − fee`.
- Buy/Sell nikoli ne vstopata v income/expense ali category analytics.
- Sprememba privzetega računa na holdingu ne spremeni zgodovinskih settlement računov.

## Obstoječe pozicije in kompatibilnost

Transakcije, ustvarjene pred tem milestone-om (Backup V6 / schema 3.0), nimajo settlement načina. Po avtomatski migraciji se obravnavajo kot **external** in zato ne spremenijo cash stanja. S tem nadgradnja ne odšteje obstoječih nakupov še enkrat.

Pri novi poziciji sta na voljo dve poti:

1. **Obstoječa pozicija** — priporočeno pri prvem uvozu portfelja; shrani cost basis, ne spremeni cash računa.
2. **Nov nakup** — zahteva aktivni račun vrste `Investicije`, preveri razpoložljiva sredstva in spremeni cash stanje.

## UX pravila

- Buy editor pokaže skupni strošek, razpoložljivo stanje in stanje po nakupu.
- Če sredstev ni dovolj, je `Shrani` onemogočen in prikazan je manjkajoči znesek.
- Ponujen je hiter prehod v predizpolnjen prenos sredstev na brokerski račun.
- Sell editor pokaže neto izkupiček in stanje po prodaji.
- Možno je izbrati `Brez vpliva na račun` za uvoženo zgodovino.
- Podrobnosti investicijskega računa imajo ločeno sekcijo `Investicijske poravnave`.
- Arhiviran račun ostane veljaven za zgodovinsko transakcijo, novih poravnav pa nanj ni mogoče ustvariti.
- `Skrij zneske` skrije tudi strošek posla, razpoložljivi cash, projected cash in manjkajoča sredstva.

## Backup V7

Backup V7 poleg V6 investicijskih podatkov shrani še:

- `settlementModeRawValue`,
- `accountID` za posamezen Buy/Sell.

Restore ostaja združljiv z V1–V6. V6 investicijske transakcije se ob restore-u obravnavajo kot external/cash-neutral.

## QA scenarij

1. Broker račun: 1.000 EUR cash.
2. Buy: 10 × 90 EUR + 5 EUR fee.
3. Po nakupu mora biti cash 95 EUR in market value pri ceni 90 EUR = 900 EUR.
4. Neto premoženje mora biti 995 EUR; izguba 5 EUR je samo fee.
5. Poskus novega Buy > 95 EUR mora biti blokiran.
6. Prenesi sredstva na Broker iz drugega računa in preveri, da Buy postane dovoljen.
7. Sell 2 × 120 EUR − 5 EUR fee mora cash povečati za 235 EUR.
8. Income/expense analytics se zaradi Buy/Sell ne smejo spremeniti.
9. Spremeni holdingov privzeti broker in preveri, da stare poravnave ostanejo na originalnem računu.
10. Naredi Backup V7, restore in preveri settlement account ter cash balance.
