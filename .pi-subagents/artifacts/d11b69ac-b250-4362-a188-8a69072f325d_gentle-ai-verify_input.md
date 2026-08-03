# Task for gentle-ai-verify

Validate the generated financial CSVs for Sure. Do not modify files.

Scope:
- temporal/julio/movimientos_julio_sure.csv (primary upload file)
- temporal/julio/Lulo_julio_sure.csv
- temporal/julio/Nequi_julio_sure.csv
- temporal/julio/Rappi_Card_julio_sure.csv
- generator: temporal/julio/generate_julio_csv.py
- rules: docs/financial_csv_import_guide.md
- extraction evidence: temporal/julio/extracted/lulo-julio.txt, temporal/julio/extracted/rappi-junio-julio.txt, temporal/julio/*.jpeg, and .pi-subagents/artifacts/outputs/d832619b-b531-4423-ae4f-ecda409c7ecf/temporal/julio/extraction_check.md

Validation requirements:
1. CSV parses with headers exactly: date,amount,name,currency,category,tags,account,notes.
2. All dates are between 2026-07-01 and 2026-08-02 inclusive.
3. Accounts are exact Sure account names and currency is COP.
4. Cross-account pairs exist for Rappi Card payments and Lulo->Nequi transfer.
5. Totals by account are computed and reported.
6. Spot-check that Rappi excludes pre-2026-07-01 statement rows but includes app screenshot rows through Aug 2.
7. Report blockers vs residual uncertainties. Do not edit files.

If you make important discoveries, save them to Engram via available memory save tool with project: 'sure' before returning.

---
**Output:**
Write your findings to exactly this path: /home/sergio/Escritorio/sure/.pi-subagents/artifacts/outputs/d11b69ac-b250-4362-a188-8a69072f325d/temporal/julio/validation_report.md
This path is authoritative for this run.
Ignore any other output filename or output path mentioned elsewhere, including output destinations in the base agent prompt, system prompt, or task instructions.