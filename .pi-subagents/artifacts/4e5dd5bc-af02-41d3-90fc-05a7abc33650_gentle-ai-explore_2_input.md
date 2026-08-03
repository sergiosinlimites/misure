# Task for gentle-ai-explore

Read-only diagnosis for planning only. Do not edit files or run mutation commands.

Focus: dashboard Investments card shows COP 5,719,248.08 but the visible holding table lists only BTC/USD ~COP 473,532.85; Balance Sheet separately shows Investment COP 5,244,577.81 and Crypto COP 474,670.27. Screenshot: `/tmp/pi-clipboard-926d1dd2-cb8b-4b55-bbc0-13dcb05891f6.png`.

Inspect InvestmentStatement and Totals, investment account/holding/trade/cash balance behavior, dashboard `_investment_summary`, BalanceSheet classification/account grouping, Investment/Crypto accountable models, multi-currency conversion, and related tests. Determine whether 5,719,248 is intentionally investment+crypto total while table only shows holdings, and why the cash/investment-account component is absent from the table. Propose correct product semantics and a minimal plan so total, account groups, cash, and holdings reconcile visibly without double counting.

Deliver exact source evidence, likely data audit, implementation files, and tests. Preserve dirty worktree and do not implement. Skill resolution: none. Save significant discoveries to Engram project `sure` if available.

---
**Output:**
Write your findings to exactly this path: /home/sergio/Escritorio/sure/.pi-subagents/artifacts/outputs/4e5dd5bc-af02-41d3-90fc-05a7abc33650/planning/investment-reconciliation.md
This path is authoritative for this run.
Ignore any other output filename or output path mentioned elsewhere, including output destinations in the base agent prompt, system prompt, or task instructions.