# V1 test checklist

## 1. Obvezni smoke test

- [ ] Zaženi čisto aplikacijo.
- [ ] Zaključi onboarding.
- [ ] Dodaj `TRR` z začetnim stanjem `8500 EUR`.
- [ ] Preveri neto premoženje `8500 EUR`.
- [ ] Dodaj odhodek `50 EUR`, kategorija `Hrana`, račun `TRR`.
- [ ] Preveri stanje `8450 EUR`.
- [ ] Popolnoma zapri aplikacijo.
- [ ] Ponovno jo odpri.
- [ ] Preveri, da transakcija obstaja in stanje ostane `8450 EUR`.

## 2. Prenosi

- [ ] Ustvari TRR 1000 EUR in Varčevanje 0 EUR.
- [ ] Prenesi 200 EUR iz TRR na Varčevanje.
- [ ] TRR = 800 EUR.
- [ ] Varčevanje = 200 EUR.
- [ ] Neto premoženje = 1000 EUR.
- [ ] Prenos ne poveča prihodkov ali odhodkov.
- [ ] Izvorni in ciljni račun ne moreta biti ista.

## 3. Prihodki in odhodki

- [ ] Dodaj prihodek 1500 EUR in preveri stanje ter dashboard prihodke.
- [ ] Dodaj odhodek in preveri stanje ter dashboard odhodke.
- [ ] Preveri, da je shranjeni znesek vedno pozitivna magnituda.

## 4. Datumske omejitve

- [ ] Nova transakcija ne dovoli prihodnjega datuma.
- [ ] Transakcija pred datumom odprtja računa je zavrnjena.
- [ ] Prenos je časovno veljaven za oba računa.
- [ ] Prihodnji zapis ne vpliva na trenutno stanje.

## 5. Urejanje in brisanje transakcij

- [ ] Uredi znesek obstoječe transakcije.
- [ ] Uredi datum/opombo/kategorijo.
- [ ] Stanje se po urejanju pravilno preračuna.
- [ ] Izbriši transakcijo s swipe akcijo.
- [ ] Stanje se pravilno povrne.

## 6. Iskanje, filtri in grupiranje

- [ ] Filter Odhodek prikaže samo odhodke.
- [ ] Filter Prihodek prikaže samo prihodke.
- [ ] Filter Prenos prikaže samo prenose.
- [ ] Filter po računu vključuje prenos, kjer je račun izvor ali cilj.
- [ ] Iskanje najde opombo, kategorijo in ime računa.
- [ ] Grupiranje Dan deluje pravilno.
- [ ] Grupiranje Mesec deluje pravilno.
- [ ] Grupiranje Leto deluje pravilno.

## 7. Računi

- [ ] Ustvari in uredi račun.
- [ ] Arhiviraj račun z zgodovino.
- [ ] Neto premoženje se zaradi arhiviranja ne spremeni.
- [ ] Arhivirani račun ni na voljo za nove transakcije.
- [ ] Ponovno aktiviraj račun.
- [ ] Prazen račun je mogoče trajno izbrisati po potrditvi.
- [ ] Računa s transakcijami/snapshoti ni mogoče trajno izbrisati.
- [ ] Arhiviranje/brisanje privzetega računa počisti nastavitev hitrega vnosa.

## 8. Kategorije

- [ ] Privzete kategorije obstajajo po prvem zagonu.
- [ ] Ustvari lastno kategorijo.
- [ ] Spremeni ime, SF Symbol in barvo.
- [ ] Arhiviraj kategorijo.
- [ ] Arhivirana kategorija ni ponujena za nov vnos.

## 9. Hiter vnos

- [ ] `Samodejno (TRR)` predizbere TRR, če obstaja.
- [ ] Če TRR ne obstaja, se uporabi prvi aktivni račun.
- [ ] Uporabniško izbrani privzeti račun se predizbere.
- [ ] Pri prenosu se privzeti račun uporabi samo kot izvor.
- [ ] Urejanje obstoječe transakcije ohrani njen račun.

## 10. Dashboard

- [ ] Neto premoženje je pravilno.
- [ ] Sprememba tekočega meseca je pravilna.
- [ ] Prihodki in odhodki tekočega meseca so pravilni.
- [ ] Savings rate je pravilen.
- [ ] Prikaže največ štiri aktivne račune.
- [ ] Prikaže največ pet zadnjih transakcij.

## 11. Napredek

- [ ] Obdobje Mesec deluje in omogoča premik nazaj/naprej do trenutnega meseca.
- [ ] Obdobje Leto deluje.
- [ ] Obdobje Vse deluje.
- [ ] Pregled net worth je pravilen.
- [ ] Cashflow ne vključuje prenosov.
- [ ] Poraba po kategorijah vključuje samo odhodke iz obdobja.
- [ ] Lokalni insight se spremeni glede na podatke obdobja.

## 12. Videz

- [ ] Sistemski appearance sledi napravi.
- [ ] Svetli način se prisilno uporabi.
- [ ] Temni način se prisilno uporabi.
- [ ] Semantične barve so berljive v light/dark načinu.
- [ ] App icon je pravilno prikazan na Home Screenu.

## 13. Valuta

- [ ] Izberi EUR/USD/GBP/CHF.
- [ ] Potrditveno opozorilo jasno pove, da ni FX konverzije.
- [ ] Vsi računi dobijo novo oznako valute.
- [ ] Številčne vrednosti ostanejo nespremenjene.

## 14. Zaklep

- [ ] Vklopi Face ID / zaklep naprave.
- [ ] Daj aplikacijo v background.
- [ ] Ponovno jo odpri.
- [ ] Aplikacija zahteva lokalno avtentikacijo.

## 15. Šifriran backup

- [ ] Geslo krajše od 12 znakov ne omogoči izvoza.
- [ ] Geslo in potrditev se morata ujemati.
- [ ] Izvozi `.myfinancebackup`.
- [ ] Preveri, da finančni podatki niso berljivi v plaintextu.
- [ ] Po izvozu dodaj testno transakcijo.
- [ ] Restore z napačnim geslom ne spremeni trenutnih podatkov.
- [ ] Restore poškodovane datoteke ne spremeni trenutnih podatkov.
- [ ] Restore s pravilnim geslom najprej pokaže potrditev.
- [ ] Preklic potrditve ne spremeni podatkov.
- [ ] Potrjen restore zamenja trenutne podatke z backupom.

## 16. Avtomatski testi in build gate

- [ ] `./Scripts/verify.sh` konča z `App + test build OK`.
- [ ] `Product → Test` (`Cmd-U`) je zelen.

Trenutni test target vsebuje **15 unit testov** za stanje/net worth, prenose, arhiviranje, datumske meje, mesečni cashflow, prestopni dan, porabo po kategorijah, savings rate, pozitivno magnitudo zneska ter dva backup/restore scenarija.
