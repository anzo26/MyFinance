# V2 investments test checklist

## 1. Build gate

- [ ] `Product → Clean Build Folder`.
- [ ] `Product → Build` brez opozoril, ki jih je povzročila nova koda.
- [ ] `Product → Test` — vseh **84 testov** zelenih.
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

## 11. Investicije

- [ ] Dodaj investicijo z začetnim nakupom; quantity je izpeljan iz transakcije, ne ročno shranjen.
- [ ] Več nakupov pravilno izračuna weighted-average cost basis, vključno z buy fees.
- [ ] Delna prodaja pravilno zmanjša quantity in izračuna realized P&L.
- [ ] Full sell zapre pozicijo in resetira remaining cost basis na 0.
- [ ] Oversell je blokiran tudi pri urejanju zgodovinske transakcije.
- [ ] Brisanje stare transakcije je blokirano, če bi poznejši sell postal neveljaven.
- [ ] Posodobitev current price ne spremeni quantity/cost basis.
- [ ] Open holding ni mogoče arhivirati; zaprtega je mogoče arhivirati in ponovno aktivirati.
- [ ] Arhivirana zaprta pozicija še vedno ohrani realized P&L v portfeljskem povzetku.
- [ ] Current market value vključenih holdings se pravilno prišteje current net worth.
- [ ] `Vključi v neto premoženje` izključi holding iz wealth summary brez brisanja zgodovine.
- [ ] Povezan račun je lahko samo vrste `Investicije`; arhiviran že povezan račun ostane v editorju viden.
- [ ] Če ima povezani investicijski račun cash stanje, UI opozori na možno dvojno štetje.
- [ ] Hidden amounts prikrije portfolio, P&L in opozorilni znesek brokerskega računa.

## 12. Backup V7

- [ ] Izvoz z geslom pod 12 znaki ni dovoljen.
- [ ] V7 izvoz vključuje assets, liabilities, holdings in investment transactions.
- [ ] V7 zavrne holding, povezan z računom, ki ni vrste `Investicije`.
- [ ] V7 zavrne oversold investicijsko zgodovino in odprt arhiviran holding.
- [ ] Restore z napačnim geslom ne spremeni podatkov.
- [ ] Restore poškodovane datoteke ne spremeni podatkov.
- [ ] V7 obnovi recurring pravila, cilje, wealth podatke, holdings, buy/sell zgodovino, osnovno valuto in privzeti račun.
- [ ] Face ID, appearance in hidden-amount nastavitev po restore-u ostanejo lokalne.
- [ ] Stari V1–V5 backup se še vedno obnovi.
- [ ] V5 replace restore odstrani trenutne holdings/investment transactions.
- [ ] Neveljavni podatki so zavrnjeni že pri pripravi izvoza.

## 13. UI matrika

- [ ] iPhone SE / manjši zaslon.
- [ ] sodoben 6,1-palčni iPhone.
- [ ] light mode.
- [ ] dark mode.
- [ ] Dynamic Type vsaj do Accessibility 1.
- [ ] prazni, dolgi in zelo veliki zneski.
- [ ] najmanj 100+ transakcij za osnovni performance smoke test.

## 14. Milestone gate

- [ ] Vseh **84 unit testov** je uspešnih.
- [ ] Targeted Device Family je iPhone, razen če je iPad posebej testiran.
- [ ] Commit vključuje `project.pbxproj`, nove `Investments` view/model/service datoteke ter investicijske teste.
- [ ] V7 backup + restore sta preverjena na fizičnem telefonu.
- [ ] V1–V5 restore kompatibilnost je smoke-testana.
- [ ] Milestone commit/push na `develop` naredi po uspešnem QA; `develop → main` šele ob končnem V2 release gate-u.

## 13. Investment cash settlement

- [ ] Settled Buy zmanjša brokerski cash za `quantity × price + fee`.
- [ ] Settled Sell poveča brokerski cash za `quantity × price − fee`.
- [ ] Buy z nezadostnimi sredstvi je blokiran in pokaže manjkajoči znesek.
- [ ] Hiter transfer predizpolni ciljni brokerski račun in manjkajoči znesek.
- [ ] External/legacy Buy/Sell ne vpliva na stanje računa.
- [ ] Buy/Sell ne spremeni income, expense, savings-rate ali category analytics.
- [ ] Menjava holdingovega privzetega računa ne spremeni account linka starih poravnav.
- [ ] Account detail prikaže investicijske poravnave ločeno od običajnih transakcij.
- [ ] V6 restore ohrani investicijsko zgodovino cash-neutral.
