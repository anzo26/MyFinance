# V2 final release test checklist

## 1. Build gate

- [ ] `Product → Clean Build Folder`.
- [ ] `Product → Build` brez opozoril, ki jih je povzročila nova koda.
- [ ] `Product → Test` — vseh **140 testov** zelenih.
- [ ] Preveri target membership novih app in testnih datotek.

## 2. Core smoke test

- [ ] Ustvari `TRR` z začetnim stanjem `8.500 EUR`.
- [ ] Dodaj odhodek `50 EUR` v kategorijo `Hrana`.
- [ ] Stanje je `8.450 EUR`.
- [ ] Zapri in ponovno odpri aplikacijo.
- [ ] Stanje in transakcija ostaneta shranjena.

## 3. Prenosi

- [ ] Prenos 200 EUR iz TRR na Varčevanje zmanjša/poveča pravilna računa.
- [ ] Neto premoženje se ne spremeni.
- [ ] Prenos ni v income/expense.
- [ ] Izvor in cilj ne moreta biti isti račun.
- [ ] Datum velja za oba računa.

## 4. Ponavljajoče transakcije

- [ ] Ustvari mesečno pravilo z današnjim datumom.
- [ ] Badge na zavihku in toolbar gumbu pokaže čakajočo ponovitev.
- [ ] `Potrdi` ustvari točno eno pravo transakcijo in premakne datum.
- [ ] `Preskoči` ne ustvari transakcije in premakne datum.
- [ ] Pause/activate delujeta.
- [ ] Kategorijska ikona uporablja barvo kategorije.
- [ ] 31. januar nadaljuje na konec februarja in nato 31. marca.
- [ ] Pravila z računom ali kategorijo blokirajo trajno brisanje povezane entitete.

## 5. Finančni cilji

- [ ] Ustvari ročni cilj in posodobi napredek.
- [ ] Ustvari cilj vezan na varčevalni račun.
- [ ] Transfer na račun pravilno spremeni goal progress.
- [ ] 25/50/75/100 % milestones so pravilni.
- [ ] Rok in potreben mesečni prispevek sta pravilna.
- [ ] Povezanega računa ni mogoče trajno izbrisati.
- [ ] Sprememba valute posodobi račune, cilje, premoženje, obveznosti in investicije brez številčne pretvorbe.

## 6. Lokalni vpogledi

- [ ] Mesec brez podatkov prikaže empty insight.
- [ ] Delni trenutni mesec se primerja z enakim delom prejšnjega meseca.
- [ ] Negativen cashflow dobi najvišjo prioriteto.
- [ ] Največji porast kategorije je pravilen.
- [ ] `Vsi` razdeli vpoglede na Pozornost, Dobro ti gre in Pregled.
- [ ] Zgodovinsko obdobje ne prikazuje današnjega stanja ročnega cilja.

## 7. Data integrity

- [ ] Računa s transakcijo ali transferjem ni mogoče izbrisati.
- [ ] Računa s snapshotom ni mogoče izbrisati.
- [ ] Računa z recurring pravilom ni mogoče izbrisati.
- [ ] Računa s povezanim ciljem ni mogoče izbrisati.
- [ ] Računa s povezano investicijsko pozicijo ni mogoče izbrisati.
- [ ] Računu vrste `Investicije` z vezano pozicijo ni mogoče spremeniti vrste.
- [ ] Uporabljene kategorije ni mogoče izbrisati.
- [ ] Vrste uporabljene kategorije ni mogoče spremeniti.
- [ ] Novo ustvarjene kategorije imajo stabilen vrstni red.
- [ ] Arhiviranje ali brisanje privzetega računa počisti nastavitev hitrega vnosa.

## 8. Iskanje in filtri

- [ ] Search ostane viden po poti Transakcije → Ponavljajoče → Nazaj.
- [ ] Iskanje najde opombo, kategorijo in račun.
- [ ] Tip filtri delujejo.
- [ ] Account filter vključuje transfer, kjer je račun izvor ali cilj.
- [ ] Arhivirani račun je na voljo v filtru zgodovinskih transakcij in je označen kot arhiviran.

## 9. Zasebnost in zaklep

- [ ] Skrij zneske na Pregledu.
- [ ] Zneski so skriti tudi v seznamu transakcij in računov.
- [ ] Zneski so skriti v recurring zaslonu.
- [ ] Zneski so skriti na goal kartici in detailu.
- [ ] Občutljivi local insights ne razkrijejo zneskov.
- [ ] VoiceOver pri vrstici transakcije ne prebere skritega zneska.
- [ ] Vklopi Face ID, daj aplikacijo v background in se vrni.
- [ ] Pojavi se samo en biometric prompt.
- [ ] App switcher ne prikazuje finančnih podatkov.

## 10. Premoženje

- [ ] Dodaj asset in preveri, da se Dashboard net worth poveča.
- [ ] Dodaj liability in preveri, da se Dashboard net worth zmanjša.
- [ ] Izklop `Vključi v neto premoženje` odstrani vpliv, postavke pa ne izbriše.
- [ ] Arhiviranje in ponovna aktivacija delujeta za asset in liability.
- [ ] Urejanje current value/current balance takoj osveži wealth summary.

## 11. Preproste investicije

- [ ] Ustvari račun vrste `Investicije` z začetno vrednostjo.
- [ ] Račun se v seznamu računov in Dashboardu prikaže s pravilno vrednostjo.
- [ ] `Prenesi sredstva` odpre navaden transfer med lastnimi računi.
- [ ] Prenos TRR → Investicije zmanjša TRR, poveča Investicije in ne spremeni net worth.
- [ ] Prenos ni vključen v income/expense ali savings rate.
- [ ] `Posodobi vrednost` sprejme samo skupno vrednost in datum.
- [ ] Posodobitev vrednosti ne ustvari prihodka ali odhodka.
- [ ] Po ročni cenitvi se upoštevajo samo poznejši prenosi/transakcije.
- [ ] Nova cenitev ponovno nastavi skupno referenčno vrednost.
- [ ] Zgodovina vrednosti prikaže datirane `BalanceSnapshot` zapise.
- [ ] `Premoženje` prikaže investicijske račune ločeno od običajnih računov.
- [ ] `Napredek → Neto premoženje` uporablja zgodovinske vrednosti investicijskih računov.
- [ ] `Skrij zneske` skrije tudi vrednosti investicijskega računa.
- [ ] Znesek, ki se na dve decimalki zaokroži na nič, se ne prikaže kot `-0,00`.

## 12. Legacy investment compatibility

- [ ] Stari `Holding`, `InvestmentTransaction` in `HoldingPriceSnapshot` podatki po nadgradnji ostanejo v store-u.
- [ ] Če star investicijski račun še nima `BalanceSnapshot`, legacy holdings ostanejo fallback za net worth.
- [ ] Prva ročna `Posodobi vrednost` preklopi račun na simple mode.
- [ ] Po preklopu legacy holdings niso dvojno prišteti.
- [ ] Stari Buy/Sell settlement podatki ostanejo obnovljivi iz Backup V9.
- [ ] Legacy investment UI ni več dosegljiv iz Nastavitev ali Premoženja.

## 13. Backup V9

- [ ] Izvoz z geslom pod 12 znaki ni dovoljen.
- [ ] V9 izvoz vključuje račune, `BalanceSnapshot`, recurring, cilje, assets/liabilities in njihove zgodovine.
- [ ] V9 še vedno ohrani legacy holdings/investment transactions/price history, če obstajajo.
- [ ] Restore z napačnim geslom ne spremeni podatkov.
- [ ] Restore poškodovane datoteke ne spremeni podatkov.
- [ ] V9 restore povrne točno zgodovino investicijskega računa.
- [ ] Face ID, appearance in hidden-amount nastavitev po restore-u ostanejo lokalne.
- [ ] Stari V1–V8 backup se še vedno obnovi.

## 14. Full net worth history

- [ ] Asset nova cenitev ustvari zgodovinsko točko.
- [ ] Liability novo stanje deluje enako za dolg.
- [ ] Archive/Reactivate ročnega premoženja pravilno spremeni zgodovino.
- [ ] `Napredek → Neto premoženje` vključuje običajne račune + investicijske račune + assets − liabilities.
- [ ] Historical investicijski snapshot pred datumom ne vpliva na prejšnje stanje.
- [ ] `Skrij zneske` skrije občutljive vrednosti in grafe.

## 15. UI matrika

- [ ] iPhone SE / manjši zaslon.
- [ ] sodoben 6,1-palčni iPhone.
- [ ] light mode.
- [ ] dark mode.
- [ ] Dynamic Type vsaj do Accessibility 1.
- [ ] prazni, dolgi in zelo veliki zneski.
- [ ] najmanj 100+ finančnih transakcij in več deset snapshotov za performance smoke test.

## 16. Release gate

- [ ] Vseh **140 unit testov** je uspešnih.
- [ ] Targeted Device Family je iPhone, razen če je iPad posebej testiran.
- [ ] Schema ostaja 3.3.0 brez nove migracije.
- [ ] V9 backup + restore sta preverjena na fizičnem telefonu.
- [ ] Vsaj en starejši backup z legacy investments je smoke-testan.
- [ ] `Skrij zneske`, Dynamic Type in ključne VoiceOver poti so preverjene.
- [ ] `git status` je čist in `develop` je pushan.
