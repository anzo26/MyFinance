# V2 final release test checklist

## 1. Build gate

- [ ] `Product → Clean Build Folder`.
- [ ] `Product → Build` brez opozoril, ki jih je povzročila nova koda.
- [ ] `Product → Test` — vseh **129 testov** zelenih.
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

## 12. Backup V8

- [ ] Izvoz z geslom pod 12 znaki ni dovoljen.
- [ ] V8 izvoz vključuje assets, liabilities, holdings, investment transactions in price history.
- [ ] V8 zavrne holding, povezan z računom, ki ni vrste `Investicije`.
- [ ] V8 zavrne oversold investicijsko zgodovino in odprt arhiviran holding.
- [ ] Restore z napačnim geslom ne spremeni podatkov.
- [ ] Restore poškodovane datoteke ne spremeni podatkov.
- [ ] V8 obnovi recurring pravila, cilje, wealth podatke, holdings, buy/sell zgodovino, price history, settlement račune, osnovno valuto in privzeti račun.
- [ ] Face ID, appearance in hidden-amount nastavitev po restore-u ostanejo lokalne.
- [ ] Stari V1–V7 backup se še vedno obnovi.
- [ ] V5 replace restore odstrani trenutne holdings/investment transactions.
- [ ] V6 restore ohrani investicijsko zgodovino cash-neutral.
- [ ] V7 restore ustvari baseline price history iz shranjene current cene.
- [ ] Neveljavni podatki so zavrnjeni že pri pripravi izvoza.

## 13. Investment cash settlement

- [ ] Settled Buy zmanjša brokerski cash za `quantity × price + fee`.
- [ ] Settled Sell poveča brokerski cash za `quantity × price − fee`.
- [ ] Buy z nezadostnimi sredstvi je blokiran in pokaže manjkajoči znesek.
- [ ] Hiter transfer predizpolni ciljni brokerski račun in manjkajoči znesek.
- [ ] External/legacy Buy/Sell ne vpliva na stanje računa.
- [ ] Buy/Sell ne spremeni income, expense, savings-rate ali category analytics.
- [ ] Menjava holdingovega privzetega računa ne spremeni account linka starih poravnav.
- [ ] Account detail prikaže investicijske poravnave ločeno od običajnih transakcij.

## 14. Portfolio analytics

- [ ] Glavni portfolio header pokaže market value, total P&L, total return in current cost basis.
- [ ] `Odprte / Zaprte / Arhiv.` filter pokaže pravilne pozicije.
- [ ] Iskanje deluje po imenu, tickerju, vrsti in brokerskem računu.
- [ ] Sortiranje po vrednosti, donosu, P&L in imenu je pravilno.
- [ ] Allocation po pozicijah sešteje približno 100 % odprte market value.
- [ ] Allocation po vrstah sešteje približno 100 % in ne vključuje zaprtih/arhiviranih pozicij.
- [ ] Largest/best/worst pozicija ustreza ročno preverjenim podatkom.
- [ ] Top-3 concentration ustreza vsoti treh največjih allocation deležev.
- [ ] Cena, stara 30 dni ali več, sproži stale-price opozorilo samo pri odprti poziciji.
- [ ] Holding detail pokaže delež portfelja, total P&L/return in datum cene.
- [ ] Buy/Sell zgodovina na detailu je združena po datumu in ohrani edit/delete swipe actions.
- [ ] `Skrij zneske` skrije money, return %, allocation %, concentration ter allocation progress bare.
- [ ] Empty state je smiseln za prazen portfelj, prazne statusne filtre in search brez rezultatov.


## 15. Historical valuation

- [ ] Po nadgradnji obstoječ V7 holding dobi eno baseline cenitev brez spremembe current market value.
- [ ] Dodaj starejšo ročno ceno; current price ostane najnovejša cenitev.
- [ ] Dodaj novo najnovejšo ceno; current price, market value in P&L se osvežijo.
- [ ] Urejanje starejše cenitve ne spremeni current price, če obstaja novejša.
- [ ] Brisanje najnovejše cenitve vrne current price na prejšnjo cenitev.
- [ ] Zadnje preostale cenitve ni mogoče izbrisati.
- [ ] Dve cenitvi za isti koledarski dan se ne podvojita; vnos posodobi obstoječo cenitev.
- [ ] Pred prvo ročno cenitvijo portfolio history uporablja zadnjo dejansko Buy/Sell execution ceno kot fallback.
- [ ] `Zgodovina portfelja` pravilno preklaplja `1M / 3M / 1L / Vse`.
- [ ] Tržna vrednost in remaining cost basis na znanem zgodovinskem datumu se ujemata z ročnim izračunom.
- [ ] Progress `Finančno premoženje` vključuje historical account cash + investments brez dvojnega štetja Buy/Sell settlementa.
- [ ] Current Dashboard net worth še vedno vključuje tudi current `Asset` in `Liability`.
- [ ] `Skrij zneske` skrije celotno obliko price-history in portfolio-history grafov.
- [ ] V8 backup/restore povrne točno vse cenitve in njihove datume.

## 16. Full net worth history / Backup V9

- [ ] Asset nova cenitev ustvari zgodovinsko točko in posodobi current value samo, če je najnovejša.
- [ ] Liability novo stanje deluje enako za dolg.
- [ ] Starejša cenitev ne prepiše novejše trenutne vrednosti.
- [ ] Archive ustvari zero-point, Reactivate ponovno aktivira vrednost.
- [ ] Sistemski history dogodki niso ročno izbrisljivi.
- [ ] `Napredek -> Neto premoženje` vključuje račune, investicije, assets in liabilities.
- [ ] Buy/Sell settlement se v full net worthu ne šteje dvakrat.
- [ ] `Skrij zneske` skrije tudi obliko manual wealth in net-worth grafov.
- [ ] V9 backup vsebuje obe novi history kolekciji.
- [ ] V9 restore povrne točno zgodovino.
- [ ] V8 restore ustvari baseline history.
- [ ] Nadgradnja schema 3.2.0 -> 3.3.0 ohrani obstoječe podatke.
- [ ] Vseh 129 XCTest testov je zelenih.
- [ ] Zaključni device QA sledi `V2_RELEASE_READINESS.md`.

## 17. UI matrika

- [ ] iPhone SE / manjši zaslon.
- [ ] sodoben 6,1-palčni iPhone.
- [ ] light mode.
- [ ] dark mode.
- [ ] Dynamic Type vsaj do Accessibility 1.
- [ ] prazni, dolgi in zelo veliki zneski.
- [ ] najmanj 100+ finančnih transakcij ter 50+ holdings za performance smoke test.

## 18. Release gate

- [ ] Vseh **129 unit testov** je uspešnih.
- [ ] Targeted Device Family je iPhone, razen če je iPad posebej testiran.
- [ ] Migracija iz obstoječega schema 3.2.0 store-a na 3.3.0 je preverjena brez brisanja aplikacije.
- [ ] V9 backup + restore sta preverjena na fizičnem telefonu.
- [ ] Vsaj en starejši V8 restore je smoke-testan in ustvari baseline Asset/Liability history.
- [ ] `Skrij zneske`, Dynamic Type in ključne VoiceOver poti so preverjene.
- [ ] `git status` je čist in `develop` je pushan.
- [ ] Zaključni device QA sledi `V2_RELEASE_READINESS.md`.
- [ ] `develop → main` šele po vseh zgornjih gate-ih.
