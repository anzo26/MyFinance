# V1.5.3 test checklist

## 1. Build gate

- [ ] `Product → Clean Build Folder`.
- [ ] `Product → Build` brez opozoril, ki jih je povzročila nova koda.
- [ ] `Product → Test` — vseh 46 testov zelenih.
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
- [ ] Sprememba valute posodobi tudi cilj.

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

## 10. Backup V4

- [ ] Izvoz z geslom pod 12 znaki ni dovoljen.
- [ ] Izvoz veljavnih podatkov uspe.
- [ ] Restore z napačnim geslom ne spremeni podatkov.
- [ ] Restore poškodovane datoteke ne spremeni podatkov.
- [ ] V4 obnovi recurring pravila in cilje.
- [ ] V4 obnovi osnovno valuto.
- [ ] V4 obnovi veljaven privzeti račun.
- [ ] Face ID, appearance in hidden-amount nastavitev po restore-u ostanejo lokalne.
- [ ] Stari V1/V2/V3 backup se še vedno obnovi.
- [ ] Neveljavni podatki so zavrnjeni že pri pripravi izvoza.

## 11. UI matrika

- [ ] iPhone SE / manjši zaslon.
- [ ] sodoben 6,1-palčni iPhone.
- [ ] light mode.
- [ ] dark mode.
- [ ] Dynamic Type vsaj do Accessibility 1.
- [ ] prazni, dolgi in zelo veliki zneski.
- [ ] najmanj 100+ transakcij za osnovni performance smoke test.

## 12. Release

- [ ] Marketing Version `1.5.3`.
- [ ] Build številka povečana.
- [ ] Targeted Device Family je iPhone, razen če je iPad posebej testiran.
- [ ] Commit vključuje `project.pbxproj`, ker sta dodana service in test file.
- [ ] PR `develop → main`, merge, nato `main → develop` sync.
- [ ] Ustvari tag `v1.5.3` po uspešnem release gate-u.
