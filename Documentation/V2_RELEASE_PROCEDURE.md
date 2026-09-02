# V2.0.0 Release Procedure

Ta postopek uporabi šele, ko je `V2_RELEASE_READINESS.md` v celoti zaključen.

## 1. Potrdi `develop`

```bash
git checkout develop
git pull origin develop
git status
```

Working tree mora biti čist. V Xcode preveri, da aplikacija kaže **2.0.0 (3)**.

Nato:

```text
Product → Clean Build Folder
Product → Build
Product → Test
```

Gate: **129/129 testov uspešnih**.

## 2. Fizični device QA

Na iPhonu brez brisanja aplikacije preveri migracijo, ključne finančne scenarije in Backup V9 restore po `V2_RELEASE_READINESS.md`.

Pred testom naredi šifriran backup obstoječih podatkov.

## 3. Release commit na `develop`

Če ta release-prep patch še ni commital:

```bash
git add -A
git commit -m "chore: prepare V2.0.0 release"
git push origin develop
```

## 4. Merge `develop` v `main`

Priporočen postopek prek GitHub Pull Requesta:

```text
develop → main
```

Pred merge-em preveri, da PR vsebuje samo pričakovane V2 spremembe in da je CI zelen, če je nastavljen.

Po merge-u lokalno:

```bash
git checkout main
git pull origin main
git status
```

## 5. Tag release-a

Tag naredi na točno merge-anem `main` commitu:

```bash
git tag -a v2.0.0 -m "My Finance 2.0.0"
git push origin v2.0.0
```

Preveri:

```bash
git show --no-patch --decorate v2.0.0
```

## 6. Sinhroniziraj `develop`

Če je GitHub merge ustvaril merge commit samo na `main`, sinhroniziraj `develop`, da naslednji razvoj ne kaže, da je veja za `main`:

```bash
git checkout develop
git pull origin develop
git merge main
git push origin develop
```

Če sta `develop` in `main` že na istem release commitu, dodatni merge ni potreben.

## 7. Po release-u

- Ne spreminjaj taga `v2.0.0`.
- Naslednja koda gre ponovno na `develop`.
- Za hotfix V2.0 uporabi novo verzijo (`2.0.1`) in nov build number.
- Za vsak naslednji distribuiran build mora biti `CURRENT_PROJECT_VERSION` višji od prejšnjega distribuiranega builda.

## Rollback

Če release QA pred tagom odkrije kritično napako, ne merge-aj v `main`. Popravek naredi na `develop`, ponovi vseh 129 testov in device QA, nato šele nadaljuj release postopek.
