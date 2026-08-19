# Varnost — My Finance V1

## 1. Varnostni model

V1 je local-first aplikacija brez strežnika in bančnih povezav. Varnost je razdeljena na:

1. zaščito dostopa do UI aplikacije,
2. zaščito izvoženega backupa,
3. varno validacijo/obnovo podatkov.

## 2. Lokalni zaklep aplikacije

`BiometricAuthService` uporablja Apple `LocalAuthentication`.

Ko je zaklep vklopljen:

- aplikacija se ob prehodu v background ponovno zaklene,
- ob vrnitvi v active stanje zahteva lokalno preverjanje identitete,
- odklep lahko glede na napravo uporablja Face ID, Touch ID ali geslo naprave.

To je **app-level UI lock**. Ne predstavlja dodatnega field-level šifriranja SwiftData store-a.

## 3. Lokalni podatki

SwiftData store ostaja v aplikacijskem sandboxu. V1 ne dodaja lastnega šifriranja posameznih polj v lokalni bazi.

Varnost lokalnih podatkov zato temelji na:

- iOS sandboxu,
- zaščiti naprave in njenem passcode-u,
- platformskih data-protection mehanizmih,
- opcijskem zaklepu aplikacije.

## 4. Šifriran backup

Finančni modeli se najprej serializirajo v `BackupPayload(version: 1)`. Plain payload se ne izvozi neposredno.

Uporabljeni parametri:

- geslo: najmanj 12 znakov,
- KDF: PBKDF2-HMAC-SHA256,
- iteracije: 210.000,
- salt: 16 naključnih bajtov iz `SecRandomCopyBytes`,
- ključ: 32 bajtov / 256 bitov,
- cipher: AES-256-GCM,
- envelope format: `com.myfinance.encrypted-backup`,
- končnica: `.myfinancebackup`.

AES-GCM poleg šifriranja preverja tudi avtentičnost podatkov.

## 5. Geslo backupa

- geslo se ne shrani v aplikaciji,
- geslo ni zapisano v backup datoteki,
- pozabljenega gesla aplikacija ne more obnoviti,
- backup je prenosljiv na drugo napravo, če uporabnik pozna geslo.

## 6. Validacija backupa

Pred restore-om se preveri:

- envelope format in verzija,
- podprt cipher in KDF,
- razumen interval KDF iteracij,
- dolžina salta,
- AES-GCM avtentičnost,
- payload verzija,
- unikatnost ID-jev,
- veljavnost account/category/transaction tipov,
- povezave med transakcijami, računi in kategorijami,
- pozitivnost zneskov,
- pravilna struktura prenosov.

## 7. Restore flow

```text
izberi backup
    ↓
vnesi geslo
    ↓
dešifriraj + preveri AES-GCM
    ↓
decode + validate payload
    ↓
opozorilo uporabniku
    ↓
Obnovi in zamenjaj
    ↓
en kontroliran SwiftData save
```

Napačno geslo, poškodovana datoteka ali neveljaven payload ne smejo sprožiti brisanja trenutnih podatkov.

Restore je **replace**, ne merge.

## 8. Persistence safety

Med restore-om je autosave začasno izključen. Če operacija ne uspe, se izvede rollback na zadnje shranjeno stanje.

Tudi običajne create/update/delete operacije uporabljajo eksplicitno `save()` in `rollback()` ob napaki.

## 9. Kaj V1 ne rešuje

- dodatno šifriranje posameznih polj v SwiftData store-u,
- zaščita pred kompromitiranim/jailbroken OS-om,
- password recovery za backup,
- cloud key management,
- oddaljeno brisanje podatkov.

## 10. Pred App Store izdajo

Pred javno distribucijo preveri aktualne Apple zahteve glede:

- encryption export compliance,
- privacy disclosure,
- data collection deklaracij,
- LocalAuthentication opisov,
- backup dokumentacije za uporabnike.
