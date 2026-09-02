# Varnost — My Finance V2 development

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

- dashboardu, wealth/investicijskem pregledu in seznamu računov,
- portfolio analytics: money, P&L, return %, allocation %, concentration in allocation progress bari,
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

## 5. Payload version 7

V7 vsebuje:

- račune, kategorije, transakcije in snapshots,
- recurring pravila,
- finančne cilje,
- ročno premoženje (`Asset`) in obveznosti (`Liability`),
- investicijske pozicije (`Holding`) in celotno buy/sell zgodovino (`InvestmentTransaction`),
- osnovno valuto,
- opcijski veljaven aktivni privzeti račun.

Face ID, appearance in skrivanje zneskov ostanejo napravi specifične nastavitve in niso del backupa.

Restore podpira payload verzije 1–7. Pri starih backupih se osnovna valuta varno inferira iz razpoložljivih podatkov, privzeti račun pa se ponastavi na samodejno izbiro. Ker je restore replace operacija, V1–V5 backup obnovi točno zgodovinsko stanje in zato odstrani holdings, ki jih stari backup ni vseboval.

## 6. Validacija

Payload se validira dvakrat:

1. pred izvozom, da aplikacija ne ustvari neobnovljivega backupa,
2. po dešifriranju in pred restore-om.

Preveri se:

- verzija in unikatnost ID-jev,
- veljavnost enum vrednosti,
- pozitivni zneski,
- povezave računov, kategorij, transferjev, recurring pravil in ciljev,
- veljavnost assets/liabilities, njihovih enumov, zneskov, datumov in valute,
- veljavnost holdings, bazne valute in opcijskega povezanega računa vrste `Investicije`,
- buy/sell količine, cene, provizije, povezave ter kronološko zaščito pred oversellom,
- pravilo, da je arhivirana investicijska pozicija zaprta (količina 0),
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

Trenutni V2 development build ne zagotavlja:

- dodatnega field-level šifriranja SwiftData store-a,
- zaščite pred kompromitiranim/jailbroken OS-om,
- password recovery,
- oddaljenega brisanja,
- cloud key managementa.

Pred App Store objavo preveri aktualne Apple zahteve za encryption export compliance, privacy disclosure in LocalAuthentication.

## Backup V7 settlement podatki

V7 šifrira tudi način poravnave investicijske transakcije in ID settlement računa. Stari V6 backupi ostanejo obnovljivi in se obravnavajo kot cash-neutral investicijska zgodovina.
