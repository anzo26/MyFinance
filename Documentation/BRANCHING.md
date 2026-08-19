# Git workflow

## Osnovno pravilo

`main` naj vedno predstavlja stanje, ki se lahko zgradi in zažene. Večje spremembe razvijaj na kratkoživih feature/fix branchih.

## Imena branchov

```text
feature/<kratko-ime>
fix/<kratko-ime>
refactor/<kratko-ime>
docs/<kratko-ime>
```

Primeri:

```text
feature/goals
fix/transfer-date-validation
docs/readme-refresh
```

## Tipičen potek

```bash
git switch main
git pull
git switch -c feature/goals
```

Po spremembah:

```bash
git add .
git commit -m "feat: add savings goals"
git push -u origin feature/goals
```

Nato odpri Pull Request v `main`.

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

## Pred merge

Najmanj:

1. `./Scripts/verify.sh`,
2. `Cmd-U` v Xcode,
3. smoke test spremenjene funkcije,
4. pri spremembi finančne logike preveri prenose, net worth in persistence,
5. pri spremembi backupa preveri napačno geslo, poškodovano datoteko in restore confirmation.

## Repo higiena

Ne commitaj:

- `.DS_Store`,
- `xcuserdata/`,
- `DerivedData/`,
- build outputa,
- `.ipa`/`.dSYM` artefaktov,
- lokalnih backup datotek z realnimi finančnimi podatki.
