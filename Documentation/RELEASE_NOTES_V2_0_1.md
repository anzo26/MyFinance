# My Finance 2.0.1 — Release notes

V2.0.1 poenostavi investicije za vsakdanjo uporabo, brez spremembe obstoječih podatkov ali finančne logike.

## Investicije so zdaj hitrejše

Pri dodajanju investicije vpišeš samo količino, koliko je vloženo in koliko je pozicija trenutno vredna. My Finance sam izračuna ceno na enoto in donos.

Nakup in prodaja uporabljata skupni znesek, ki ga dejansko vidiš pri brokerju. Provizija, brokerski cash račun in druge napredne možnosti so skrite pod `Več možnosti`.

## Čistejši portfelj

Glavni zaslon prikazuje odprte pozicije ter tri bistvene podatke: vrednost portfelja, vloženo in donos. Zaprte/arhivirane pozicije, sortiranje in napredna analitika ostanejo dostopni, vendar ne obremenjujejo osnovnega pogleda.

## Preprostejši detail pozicije

Na vrhu so trenutna vrednost, vloženo, donos in količina. Glavna dejanja so `Dodaj nakup`, `Prodaj` in `Posodobi vrednost`. Tehnični podatki, kot so cena na enoto, realized/unrealized P&L in provizije, so pod `Več podrobnosti`.

## Brez migracije

- SwiftData schema ostaja 3.3.0.
- Backup ostaja V9.
- Obstoječi V2.0.0 podatki ostanejo nespremenjeni.
