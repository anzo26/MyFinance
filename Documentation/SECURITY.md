# Varnost — My Finance V1.5.3

## 1. Model zaščite

My Finance je local-first aplikacija. Finančni podatki se shranjujejo v lokalni SwiftData store in se ne pošiljajo na strežnik.

Zaščita temelji na:

- iOS data-protection mehanizmih,
- opcijskem LocalAuthentication zaklepu,
- skrivanju zneskov v uporabniškem vmesniku,
- šifriranem prenosljivem backupu.

## 2. Zaklep aplikacije

Ko je zaklep vklopljen:

- aplikacija ob vrnitvi iz backgrounda zahteva preverjanje identitete,
- guard prepreči več hkratnih biometric pozivov,
- ko aplikacija ni aktivna, privacy cover prekrije finančno vsebino v app switcherju.

LocalAuthentication lahko glede na napravo uporabi Face ID, Touch ID ali geslo naprave.

## 3. Skrivanje zneskov

Nastavitev `amountsHidden` prikrije zneske na:

- dashboardu in seznamu računov,
- vrsticah transakcij,
- recurring pravilih,
- karticah in detailu finančnih ciljev,
- občutljivih lokalnih vpogledih.

Odstotki ciljev in nesenzitivni statusi ostanejo vidni.

## 4. Šifriran backup

Uporabljeni parametri:

- geslo: najmanj 12 znakov,
- KDF: PBKDF2-HMAC-SHA256,
- 210.000 iteracij,
- 16-bajtni salt iz `SecRandomCopyBytes`,
- 256-bitni ključ,
- AES-256-GCM authenticated encryption,
- envelope format `com.myfinance.encrypted-backup`,
- končnica `.myfinancebackup`.

Geslo ni shranjeno. Pozabljenega gesla aplikacija ne more obnoviti.

## 5. Payload version 4

V4 vsebuje:

- račune, kategorije, transakcije in snapshots,
- recurring pravila,
- finančne cilje,
- osnovno valuto,
- opcijski veljaven aktivni privzeti račun.

Face ID, appearance in skrivanje zneskov ostanejo napravi specifične nastavitve in niso del backupa.

Restore podpira payload verzije 1–4. Pri starih backupih se osnovna valuta varno inferira iz računov/ciljev, privzeti račun pa se ponastavi na samodejno izbiro.

## 6. Validacija

Payload se validira dvakrat:

1. pred izvozom, da aplikacija ne ustvari neobnovljivega backupa,
2. po dešifriranju in pred restore-om.

Preveri se:

- verzija in unikatnost ID-jev,
- veljavnost enum vrednosti,
- pozitivni zneski,
- povezave računov, kategorij, transferjev, recurring pravil in ciljev,
- ujemanje vrste kategorije s transakcijo,
- enotna osnovna valuta,
- veljavnost privzetega računa,
- datumi glede na začetek računov,
- struktura recurring razporeda.

## 7. Restore safety

Restore je replace, ne merge:

```text
izberi datoteko
    ↓
vnesi geslo
    ↓
AES-GCM preverjanje
    ↓
decode + validate
    ↓
uporabniška potrditev
    ↓
en SwiftData save
```

Autosave je med restore-om začasno izključen. Napaka sproži rollback na zadnje shranjeno stanje.

## 8. Omejitve

V1.5.3 ne zagotavlja:

- dodatnega field-level šifriranja SwiftData store-a,
- zaščite pred kompromitiranim/jailbroken OS-om,
- password recovery,
- oddaljenega brisanja,
- cloud key managementa.

Pred App Store objavo preveri aktualne Apple zahteve za encryption export compliance, privacy disclosure in LocalAuthentication.
