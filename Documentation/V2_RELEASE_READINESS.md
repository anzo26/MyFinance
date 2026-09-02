# V2 Release Readiness

## Release gate

V2 je kandidat za merge `develop -> main` šele, ko so izpolnjeni vsi spodnji pogoji.

### Build in testi

- `Product -> Clean Build Folder` uspe.
- `Product -> Build` uspe brez warningov, ki kažejo na podatkovno izgubo ali deprecated persistence API.
- `Product -> Test` izvede vseh 129 testov in vsi so zeleni.

### Migracija na realnih podatkih

- Na telefonu je nameščena prejšnja stabilna verzija z realnim testnim datasetom.
- Pred nadgradnjo je narejen šifriran backup.
- Novi build se namesti čez obstoječo aplikacijo brez brisanja local store-a.
- Računi, transakcije, cilji, recurring pravila, Asset/Liability, holdings, trades in broker cash ostanejo pravilni.
- Po ponovnem zagonu aplikacije so podatki identični.

### Backup V9

- V9 export uspe.
- V9 restore povrne celotno stanje in vse zgodovinske valuation snapshot-e.
- En starejši V8 backup je testno obnovljen in dobi baseline Asset/Liability history.
- Napačno geslo in poškodovan backup se zavrneta brez spremembe lokalnih podatkov.

### Finančni scenariji

- Transfer med lastnimi računi ne spremeni neto premoženja.
- Buy zmanjša broker cash in poveča investicijsko premoženje; fee zmanjša net worth.
- Sell poveča broker cash in zmanjša količino holdinga.
- Asset nova cenitev vpliva na net worth od datuma cenitve naprej.
- Liability novo stanje vpliva na net worth od datuma stanja naprej.
- Archive/Reactivate ustvari pravilno zgodovinsko prelomnico.

### UX / privacy

- `Skrij zneske` skrije zneske in tudi obliko finančnih grafov.
- Dynamic Type ne odreže glavnih naslovov, zneskov ali akcij.
- VoiceOver labels obstajajo na icon-only `+` akcijah in ključnih navigacijah.
- Empty states pojasnijo naslednji korak.
- Destruktivne akcije imajo confirmation dialog, kjer bi lahko povzročile trajno izgubo podatkov.

### Pred merge v main

- `git status` je čist.
- `develop` je pushan in CI (če je nastavljen) zelen.
- Marketing Version / Build Number se spremeni šele v Xcode na release commitu, da patch ne prepisuje lokalnih signing nastavitev.
- Ustvari se finalni V2 tag šele po fizičnem device QA.
