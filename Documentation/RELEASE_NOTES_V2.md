# My Finance 2.0.0 — Release notes

My Finance V2 nadgradi lokalno osebno finančno jedro z upravljanjem celotnega premoženja in investicij, pri tem pa ohrani local-first pristop brez bančnih povezav ali strežnika.

## Glavne novosti

- **Premoženje in obveznosti** — dodaj, uredi, arhiviraj in zgodovinsko vrednoti assets ter liabilities.
- **Investicijski portfelj** — holdings, Buy/Sell zgodovina, quantity, moving-average cost basis, realized/unrealized P&L in provizije.
- **Broker cash integration** — nakup preveri razpoložljiva sredstva; prodaja vrne neto izkupiček na brokerski cash račun.
- **Portfolio analytics** — allocation, donos, ranking, concentration in opozorila za zastarele cene.
- **Historical valuation** — ročna zgodovina cen holdingov in graf vrednosti portfelja.
- **Full net worth history** — zgodovinski pregled računov + investicij + premoženja - obveznosti.
- **Backup V9** — šifriran backup celotne V2 finančne in valuation zgodovine z restore podporo za payload V1–V9.
- **Privacy polish** — `Skrij zneske` skrije tudi občutljive odstotke in obliko finančnih grafov.
- **Vizualni izbor ikon kategorij** — pri ustvarjanju ali urejanju kategorije izbereš ikono iz kuriranega, iskalnega seznama brez poznavanja imen SF Symbols.

## Finančna pravila

- Prenos med lastnimi računi ni prihodek ali odhodek.
- Buy/Sell nista income/expense dogodka.
- Investicijski račun predstavlja brokerski cash; vrednost holdingov se pri net worthu prišteva ločeno.
- Neznane zgodovinske tržne cene se ne izmišljajo.

## Omejitve V2.0

- tržne cene in cenitve so ročne; ni market-data API-ja,
- ni FX pretvorb oziroma multi-currency net worth izračuna,
- ni dividend, splitov, tax lotov, FIFO davčne analitike ali TWR/IRR,
- ni iCloud synca, backend računa, widgetov ali Apple Watch aplikacije,
- iPad ni del preverjenega V2.0 release scope-a.

## Tehnični release podatki

- Marketing Version: `2.0.0`
- Build: `3`
- Minimum iOS: `17.0`
- SwiftData schema: `3.3.0`
- Backup payload: `V9`
- Release test gate: `129` unit testov
