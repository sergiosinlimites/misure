# Financial CSV validation report — temporal/julio

Status: **PASS**

## Commands run

- `python3 - <<'PY' ... PY` — read scoped CSV/evidence-derived paths and wrote only this report artifact. Observed: validation completed and report file written.
- `python3 - <<'PY' ... PY` — updated this report artifact after inspecting the remaining scoped Nequi screenshots (`nequi-1.jpeg`, `nequi-2.jpeg`).

## CSV parse/header/date/account/currency results

| File | Rows | Header exact | Date range | Accounts | Currencies | Result |
|---|---:|---|---|---|---|---|
| `temporal/julio/movimientos_julio_sure.csv` | 89 | True | 2026-07-01..2026-08-02 | {'Lulo': 43, 'Rappi Card': 32, 'Nequi': 14} | {'COP': 89} | OK |
| `temporal/julio/Lulo_julio_sure.csv` | 43 | True | 2026-07-01..2026-08-01 | {'Lulo': 43} | {'COP': 43} | OK |
| `temporal/julio/Nequi_julio_sure.csv` | 14 | True | 2026-07-04..2026-07-31 | {'Nequi': 14} | {'COP': 14} | OK |
| `temporal/julio/Rappi_Card_julio_sure.csv` | 32 | True | 2026-07-01..2026-08-02 | {'Rappi Card': 32} | {'COP': 32} | OK |

Expected header: `date,amount,name,currency,category,tags,account,notes`. Valid Sure account names used for this scope: `Lulo`, `Nequi`, `Rappi Card`; guide also permits `IBKR`.

## Totals by account from primary upload file

| Account | Rows | Total COP |
|---|---:|---:|
| Lulo | 43 | -1579522.94 |
| Nequi | 14 | -61898.20 |
| Rappi Card | 32 | 444608.41 |
| **Grand total** | 89 | **-1196812.73** |

Per-account split files were compared to the corresponding primary-file subsets: **OK**.

## Cross-account pair checks

| Date | Pair | Category | Result |
|---|---|---|---|
| 2026-07-01 | `Lulo -755064.64` ↔ `Rappi Card +755064.64` | `Pago de deuda` | OK |
| 2026-07-13 | `Lulo -504815.68` ↔ `Rappi Card +504815.68` | `Pago de deuda` | OK |
| 2026-08-01 | `Lulo -2147214.58` ↔ `Rappi Card +2147214.58` | `Pago de deuda` | OK |
| 2026-07-31 | `Lulo -300000.00` ↔ `Nequi +300000.00` | `Transferencia entre cuentas` | OK |

## Rappi statement/app window spot-check

- Rappi statement evidence `temporal/julio/extracted/rappi-junio-julio.txt` contains pre-window rows dated 2026-06-18 through 2026-06-28; no `Rappi Card` row in the primary CSV is earlier than 2026-07-01.
- First included statement rows are 2026-07-01 (`ChatGPT Plus`, `Pago PSE`, `Multiplex Villacentro`).
- App screenshot evidence `temporal/julio/rappi-julio-2.jpeg` / `rappi-julio-3.jpeg` shows post-statement rows through 2026-08-02; primary CSV includes:
  - 2026-08-02 -81000.00 `ChatGPT Plus`: OK
  - 2026-08-02 -59900.00 `Rappi - KFC Alitas Plaza De Las Américas 2`: OK

## Blockers

- None found in the requested mechanical validation checks.

## Residual uncertainties

- Merchant/category ambiguity remains where source evidence masks or omits merchant details: Lulo `Compra presencial nacional`, Nequi masked/person transfers, and Rappi `CROUSGCHMDENET 2741776`.
- Rappi pending app rows through 2026-08-02 may settle later with changed posting dates/labels; this validation only confirms current inclusion against screenshot evidence.
- Rappi installment purchases (`AliExpress`, `Studyassur`) are represented at full transaction value per current generated CSV; no independent statement-balance reconciliation was performed beyond row/window and pair checks.
- No Engram memory save was performed because no Engram memory tool is exposed in this verifier toolset.

## Supporting paths inspected

- `docs/financial_csv_import_guide.md`
- `temporal/julio/generate_julio_csv.py`
- `temporal/julio/movimientos_julio_sure.csv`
- `temporal/julio/Lulo_julio_sure.csv`
- `temporal/julio/Nequi_julio_sure.csv`
- `temporal/julio/Rappi_Card_julio_sure.csv`
- `temporal/julio/extracted/lulo-julio.txt`
- `temporal/julio/extracted/rappi-junio-julio.txt`
- `temporal/julio/lulo-julio-2.jpeg`
- `temporal/julio/nequi-1.jpeg`
- `temporal/julio/nequi-2.jpeg`
- `temporal/julio/nequi-3.jpeg`
- `temporal/julio/rappi-julio-2.jpeg`
- `temporal/julio/rappi-julio-3.jpeg`
- `.pi-subagents/artifacts/outputs/d832619b-b531-4423-ae4f-ecda409c7ecf/temporal/julio/extraction_check.md`