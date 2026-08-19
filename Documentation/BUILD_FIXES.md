# Build & compatibility notes

Ta dokument hrani samo pomembne tehnične popravke, ki pojasnijo trenutne projektne odločitve.

## iOS 17+

- `onChange(of:)` uporablja iOS 17 združljivo obliko closure-a.
- `Section` inicializatorji v formah so zapisani z veljavno header/footer strukturo.
- deployment target je `iOS 17.0`.

## Shared scheme in testi

- scheme `MyFinance` je shared,
- test target `MyFinanceTests` je vključen v `TestAction`,
- `Scripts/verify.sh` uporablja `build-for-testing`.

## App icon

Target uporablja `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`; ikona je v `Assets.xcassets/AppIcon.appiconset`.

## Opomba

Za zgodovino funkcionalnih sprememb uporabljaj `CHANGELOG.md`; tega dokumenta ne uporabljaj kot release notes.
