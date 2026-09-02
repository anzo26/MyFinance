# Git workflow

## Trenutni workflow projekta

Za trenutni solo razvoj V2 projekt uporablja dve dolgoročni veji:

```text
develop  → aktivni razvoj in milestone commiti
main     → zadnja stabilna/release različica
```

Med V2 razvojem se spremembe commitajo neposredno na `develop`. `main` se ne posodablja po vsakem milestone-u, ampak šele ko je celoten V2 release gate uspešen.

## Tipičen potek milestone-a

Pred spremembami:

```bash
git switch develop
git pull
```

Po spremembah:

```bash
git status
git add .
git commit -m "feat: add V2 investment portfolio"
git push origin develop
```

Vsak večji milestone naj ima svoj jasen commit oziroma majhno skupino logičnih commitov. Ne mešaj nepovezanih popravkov v isti commit.

## Prehod v `main`

Ko je V2 funkcionalno zaključen:

1. `develop` je čist in pushan,
2. celoten test suite je zelen,
3. opravljen je simulator + fizični iPhone QA,
4. preverjena je migracija obstoječega store-a,
5. preverjena sta aktualni backup/restore in kompatibilnost starejših backupov,
6. dokumentacija in changelog sta posodobljena,
7. nato merge `develop → main` in po potrebi release tag.

`main` naj vedno predstavlja stanje, ki ga je mogoče zgraditi, zagnati in varno namestiti kot stabilno različico.

## Commit konvencije

Priporočeni Conventional Commit prefixi:

```text
feat: nova funkcija
fix: popravek napake
refactor: preureditev brez spremembe vedenja
docs: dokumentacija
test: testi
chore: projektne ali build spremembe
```

## Pred vsakim pushom večjega milestone-a

Najmanj:

1. `./Scripts/verify.sh`, če je skripta na voljo in aktualna,
2. `Product → Clean Build Folder`,
3. `Product → Build`,
4. `Product → Test`,
5. smoke test spremenjene funkcije,
6. pri spremembi finančne logike preveri net worth, persistence in ključne izračune,
7. pri spremembi backupa preveri napačno geslo, poškodovano datoteko in restore confirmation.

## Repo higiena

Ne commitaj:

- `.DS_Store`,
- `xcuserdata/`,
- `DerivedData/`,
- build outputa,
- `.ipa`/`.dSYM` artefaktov,
- lokalnih backup datotek z realnimi finančnimi podatki.
