# Savings reconciliation diagnosis — read-only planning

## Scope notes

- CodeGraph was attempted first but unavailable (`codegraph binary was not found`), so I used read/search fallback only.
- No files were edited and no mutation commands were run by this explorer.
- Engram save tools were not available in this child tool namespace, so no Engram write was possible.

## Key observed UI / data facts

Screenshot `/tmp/pi-clipboard-7c6d5436-b64f-4e33-988f-89334006a5c9.png` shows Reports `Año en curso`:

- Period label: `Jan 1, 2026` to `Aug 2, 2026`
- Summary:
  - Income: `COP 28,382,636.09`
  - Expenses: `COP 21,609,502.26`
  - Net savings: `COP 6,773,133.83`
- Activity breakdown visible income header: `COP 28,372,240.90`, not equal to summary income.
- Income breakdown includes:
  - `Income` `COP 26,719,280.56`
  - `Personal Transfers` `COP 1,110,200.00`
  - `Refunds` `COP 489,463.38`
  - `Uncategorized` `COP 53,296.96`

Prior known corrected balance sheet:

- Assets: `COP 9,679,856.87`
- Liabilities: `COP 226,290.63`
- Net worth: `COP 9,453,566.24`

Prior read-only DB audit artifact observed the same YTD report totals:

- `.pi-subagents/artifacts/d2180bcc-7cab-4017-860f-f8f5cd2704eb_gentle-ai-verify_output.md`
  - YTD income: `28382636.09342`
  - YTD expenses: `21609502.26`
  - YTD net: `6773133.83342`
  - Feb-to-Aug-2 income: `25591256.72342`
  - Feb-to-Aug-2 expenses: `17556327.19`
  - Feb-to-Aug-2 net: `8034929.53342`
  - January alone: income `2791379.37`, expenses `4053175.07`, net `-1261795.7`
  - Net worth current: `9453566.241200304`
  - Net-worth series first: `3075131.9907`
  - Net-worth series current: `9458351.6814`

## Source trace

### Reports period setup

`app/controllers/reports_controller.rb`

- `setup_report_data` reads `period_type` and chooses default dates when params are absent: lines `92-99`.
- `default_start_date` sets `:ytd` to `Date.current.beginning_of_year`: lines `227-235`.
- `default_end_date` sets `:ytd` to `Date.current`: lines `247-253`.
- The period object is `Period.custom(start_date: @start_date, end_date: @end_date)`: line `101`.

`app/models/period.rb`

- `date_range` is inclusive `start_date..end_date`: lines `165-166`.

**Implication:** the current YTD report intentionally includes January. If the user says “the account began in February,” the current UI still computes calendar YTD, not “since account/family start.”

### Summary income / expense / net savings

`app/controllers/reports_controller.rb`

- Summary source:
  - `@current_income_totals = Current.family.income_statement.income_totals(period: @period)`: line `105`
  - `@current_expense_totals = ...expense_totals(...)`: line `106`
- `build_summary_metrics` sets:
  - `current_income = ensure_money(@current_income_totals.total)`: line `269`
  - `current_expenses = ensure_money(@current_expense_totals.total)`: line `270`
  - `net_savings = current_income - current_expenses`: line `271`

`app/views/reports/_summary_dashboard.html.erb`

- Renders summary income: line `15`
- Renders summary expenses: line `52`
- Renders net savings: lines `88-89`

### IncomeStatement classification / exclusions

`app/models/income_statement.rb`

- `income_totals` and `expense_totals` delegate to `build_period_total`: lines `33-38`.
- `build_period_total` scopes to `family.transactions.visible.excluding_pending.in_period(period)`: line `130`.
- It computes category totals and then total as root category totals: lines `138-171`.
- `net_category_totals` exists and nets income/expense by category: lines `41-87`, but this is not the summary metric used in Reports.

`app/models/income_statement/totals.rb`

- Sign classification:
  - `CASE WHEN ae.amount < 0 THEN 'income' ELSE 'expense'`: lines `92-93`.
- Excludes budget-excluded transaction kinds:
  - `WHERE at.kind NOT IN (...)`: line `105`.
- Excludes internal investment labels:
  - `investment_activity_label NOT IN ('Transfer', 'Sweep In', 'Sweep Out', 'Exchange')`: lines `106-108`.
- Excludes `entries.excluded = false`: line `110`.
- Scopes to active/draft family accounts: lines `111-112`.
- Scopes to current user finance accounts when provided: lines `158-160`.
- Trades are now fully excluded from income/expense budgets: lines `119-127`.

`app/models/transaction.rb`

- Transfer-like kinds:
  - `funds_movement`, `cc_payment`, `loan_payment`, `investment_contribution`: lines `31-38`.
- `BUDGET_EXCLUDED_KINDS = TRANSFER_KINDS + one_time`: lines `42-46`.
- Internal movement labels: `Transfer`, `Sweep In`, `Sweep Out`, `Exchange`: line `55`.

### Activity breakdown mismatch risk

`app/controllers/reports_controller.rb`

- `build_transactions_breakdown` queries transactions and excludes `Transaction::BUDGET_EXCLUDED_KINDS`: lines `348-353`.
- It then separately queries `Trade` rows: lines `360-367`.
- It classifies any transaction/trade by entry sign: line `390`.
- It converts with `Money.new(...).exchange_to(..., fallback_rate: 1)`: line `391`.
- It processes trades into the same income/expense grouped result: lines `428-430`.

`app/views/reports/_transactions_breakdown.html.erb`

- UI breakdown totals are recomputed from `@transactions`, not from `IncomeStatement`: lines `35-40`.

`app/views/reports/_breakdown_table.html.erb`

- Renders breakdown total with `Money.new(total, Current.family.currency)`: line `14`.

**Observed issue:** screenshot summary income `28,382,636.09` differs from breakdown income `28,372,240.90` by `10,395.19`. Code has two independent calculation paths. That is a likely bug surface even if it is not the root reason net savings does not equal net worth.

### Transfers / personal transfers / refunds

`app/models/transfer.rb`

- Destination account determines outflow kind:
  - loan → `loan_payment`
  - credit card/liability → `cc_payment`
  - investment/crypto → `investment_contribution`
  - else → `funds_movement`
  - lines `16-27`.

`app/models/family/auto_transfer_matchable.rb`

- Auto-matching sets inflow kind to `funds_movement` and outflow kind via `Transfer.kind_for_account`: lines `75-77`.
- Investment destination transfers can be assigned investment contribution category: lines `79-85`.

**Implication:** category name alone does not exclude a row. `Personal Transfers` and `Refunds` shown in the screenshot are included because their rows are probably `kind = standard` and `excluded = false`. That may be correct for external money/refunds, but a data issue if they are actually internal account transfers or contra-expenses the product intends to net differently.

### Balance sheet / net-worth series

`app/models/balance_sheet.rb`

- Assets: lines `14-20`.
- Liabilities: lines `22-28`.
- Net worth is `assets.total - liabilities.total`: lines `38-39`.
- Net worth series delegates to `NetWorthSeriesBuilder`: lines `42-43`.

`app/models/balance_sheet/account_totals.rb`

- Visible accounts are family visible, accessible by user: lines `29-33`.
- Included-in-finances status is calculated separately: lines `37-52`.
- Current balance conversion uses account balance and current exchange rate: lines `93-97`.

`app/models/balance_sheet/net_worth_series_builder.rb`

- Series includes visible accounts and, if user exists, `included_in_finances_for(user)`: lines `24-28`.
- Builds through `Balance::ChartSeriesBuilder`: lines `9-15`.

`app/models/balance/chart_series_builder.rb`

- Series uses latest persisted `balances` row where `b.date <= d.date`: lines `131-136`.
- Uses `flows_factor` for asset/liability signs: lines `102-113`.
- Exchange-rate lookup uses latest prior rate or first future rate: lines `139-153`.

`app/models/account/opening_balance_manager.rb`

- Opening date comes from opening anchor valuation if present, otherwise first valuation or day before oldest non-valuation entry: lines `13-20`.
- Opening balance comes from opening anchor valuation amount or `0`: lines `22-23`.
- Default opening date may predate oldest entry or fall back to two years ago: lines `57-61`.
- Opening anchor valuation is created as an entry: lines `65-72`.

## Root-cause hypotheses

### 1. Expected semantics: YTD is calendar YTD, not “since February”

**Type:** expected accounting/UI semantics, possibly UX issue.

Evidence:

- Reports `:ytd` starts at Jan 1 by code: `app/controllers/reports_controller.rb:227-235`.
- Screenshot confirms Jan 1–Aug 2 period.
- Prior audit found January contributes:
  - income `2,791,379.37`
  - expenses `4,053,175.07`
  - net `-1,261,795.70`
- Therefore:
  - YTD net: `6,773,133.83`
  - Feb-to-Aug-2 net: `8,034,929.53`
  - Difference is January net loss.

If the user means “my financial history begins in February,” current YTD behavior is not wrong by calendar definition, but it does not match the user’s mental model.

### 2. Expected accounting: net savings is a flow; net worth is a stock

**Type:** expected accounting semantics.

`ReportsController#build_summary_metrics` defines net savings as period income minus period expenses only: `app/controllers/reports_controller.rb:267-281`.

Current net worth is a balance-sheet stock: assets minus liabilities: `app/models/balance_sheet.rb:38-39`.

Correct identity is not:

```text
period net savings == ending net worth
```

Correct identity is closer to:

```text
ending net worth
= beginning net worth
+ income_statement_net_savings
+ balance-sheet-only changes
+ valuation / market / FX changes
+ external excluded flows / opening-balance adjustments
```

If the user began in February and expects reconciliation, use:

```text
net worth change since Feb 1
= ending net worth on Aug 2 - beginning net worth on Jan 31 or Feb 1
```

Then reconcile that delta to:

```text
income - expenses
+ investment market movement
+ valuation/reconciliation adjustments
+ FX movement
+ debt principal effects excluded from income statement
+ one-time/excluded external flows
+ opening anchor corrections
+ finance-scope changes
```

Given prior audit:

- Ending net worth: `9,453,566.24`
- Feb-to-Aug-2 net savings: `8,034,929.53`
- Difference: `1,418,636.71`

That difference is not automatically a bug; it may be opening net worth plus non-income-statement balance-sheet changes.

### 3. Bug candidate: report summary and activity breakdown use divergent calculators

**Type:** likely bug.

Evidence:

- Summary uses `IncomeStatement`: `app/controllers/reports_controller.rb:105-106`, `267-271`.
- Activity breakdown uses `build_transactions_breakdown`: `app/controllers/reports_controller.rb:345-430`.
- Breakdown includes `Trade` rows: lines `360-367`, `428-430`.
- `IncomeStatement::Totals` explicitly excludes trades: `app/models/income_statement/totals.rb:119-127`.
- Screenshot summary income and breakdown income differ by `10,395.19`.

Likely fix direction: make breakdown/export/summary share one accounting source or ensure identical filters, classification, exchange-rate lookup, pending/excluded logic, and trade treatment.

### 4. Data issue candidate: January rows exist despite “account began in February”

**Type:** data issue or user expectation issue.

Evidence:

- Prior audit found nonzero January income/expenses.
- Reports correctly includes January for YTD.
- Need DB audit of January entries and account opening anchors to determine whether January rows are real imported transactions, opening-anchor artifacts, stale provider data, or records on accounts not expected to be included.

### 5. Data/semantics candidate: `Personal Transfers` and `Refunds` are included as income

**Type:** data issue or product semantics decision.

Evidence:

- Screenshot shows `Personal Transfers` and `Refunds` under income.
- Code excludes by `transaction.kind`, not category name.
- Any negative amount with `kind = standard` and `excluded = false` becomes income: `app/models/income_statement/totals.rb:92-105`.

Possible interpretations:

- Correct: external personal transfer/refund increases cash and should appear as income or contra-expense.
- Data issue: internal transfers remained `standard`, were not matched, and inflate income/expenses.
- Product issue: refunds should net against expense categories instead of grossing up income. `IncomeStatement#net_category_totals` can net categories, but Reports summary uses gross income/expense.

### 6. Series/current net-worth mismatch remains an audit risk

**Type:** possible bug/data staleness.

Evidence:

- Corrected current balance sheet is `9,453,566.24`.
- Prior audit artifact saw `net_worth.current = 9453566.2412` but `series_current = 9458351.6814`.
- `BalanceSheet#net_worth` uses current account balances, while series uses persisted `balances` rows via latest `b.date <= d.date`.
- If persisted balance materialization lags or has stale generated components, trend/series can diverge from current net worth.

## Required read-only DB audit fields

For a decisive audit, collect:

1. **Context**
   - `family_id`, `user_id`, family currency, user finance account ids.
   - requested `period_type`, computed `start_date`, `end_date`.

2. **Per-account scope**
   - account id/name/type/status/currency/owner.
   - account share `include_in_finances`.
   - account `balance`, `cash_balance`, classification.
   - first/last entry date; first/last balance date.
   - opening anchor date/amount/kind; current anchor date/amount/kind.

3. **IncomeStatement raw rows**
   - entry id, transaction id, date, name, amount, currency.
   - converted amount and exchange-rate date/rate used.
   - account id/name/type.
   - transaction `kind`, `investment_activity_label`, pending flags in `extra`.
   - entry `excluded`, `parent_entry_id`, `user_modified`, `import_locked`.
   - category id/name/parent.
   - grouped totals by month, kind, category, sign.

4. **Transfers**
   - transfer id/status, inflow/outflow transaction ids.
   - both side entries: dates, accounts, amounts, currencies, kinds.
   - unmatched opposite-sign candidates.
   - rejected transfers.
   - standard rows with transfer-like names/categories.

5. **Refunds / personal transfers**
   - all rows in categories `Refunds`, `Personal Transfers`, uncategorized income.
   - kind/excluded/account/source/merchant/import/external ids.
   - whether they match prior expenses or internal transfer candidates.

6. **Balances / valuations**
   - balances per account at period start and end:
     - `start_cash_balance`
     - `start_non_cash_balance`
     - `cash_inflows`
     - `cash_outflows`
     - `non_cash_inflows`
     - `non_cash_outflows`
     - `net_market_flows`
     - `cash_adjustments`
     - `non_cash_adjustments`
     - `flows_factor`
     - `end_balance`
   - valuation entries by kind/date/amount.

7. **Holdings / trades**
   - trades in period: qty, price, amount, fee, label, excluded.
   - holdings latest per account/security/currency.
   - cost basis and market value deltas.

8. **Reconciliation outputs**
   - `BalanceSheet#assets.total`
   - `BalanceSheet#liabilities.total`
   - `BalanceSheet#net_worth`
   - `net_worth_series.first/current/trend`
   - comparison:
     - YTD net savings
     - Feb-to-date net savings
     - net-worth delta over same period
     - unexplained residual.

## Minimal implementation/testing plan

1. **Decide semantics first**
   - Keep YTD as calendar Jan 1, or add/select “Since start” / default custom Feb 1 when account history begins.
   - Decide whether refunds are gross income or contra-expense.
   - Decide whether personal transfers category can ever count as income.

2. **Unify Reports calculations**
   - Make activity breakdown use the same source/filtering as `IncomeStatement`, or extract one shared query object.
   - Ensure summary, breakdown, CSV export, monthly trends, and print all agree.
   - Remove or explicitly separate trades from income/expense breakdown unless product wants investment activity there.

3. **Add reconciliation panel/model**
   - Show:
     - beginning net worth
     - ending net worth
     - net-worth change
     - income minus expenses
     - market/valuation/FX/adjustment/excluded-flow residual
   - Do not label income minus expenses as equal to current net worth.

4. **Data cleanup plan**
   - After read-only audit, correct only confirmed bad rows:
     - internal transfers still `standard`
     - January rows that should not exist or should be excluded
     - stale opening anchors/balances
     - incorrect refund/personal-transfer categories.

5. **Tests**
   - `test/models/income_statement_test.rb`
     - all transfer kinds excluded.
     - trades excluded from income/expense.
     - refunds/personal transfers behavior locked to chosen semantics.
   - `test/controllers/reports_controller_test.rb`
     - YTD period starts Jan 1.
     - custom Feb 1 period gives Feb-to-date numbers.
     - summary totals equal breakdown/export totals for same scope.
   - `test/models/balance_sheet_test.rb`
     - current net worth equals assets minus liabilities.
     - net-worth series current matches current balance sheet or explicitly documents allowed staleness.
   - Add fixture cases for missing exchange rates and foreign-currency transactions to prevent summary/breakdown conversion drift.

## Remaining uncertainty

- I did not run a new DB audit in this child session; DB numeric evidence comes from prior read-only artifacts observed in the worktree.
- Exact January entries, refund rows, and personal-transfer rows still need the read-only audit fields above.
- The current dirty worktree appears to include transfer-exclusion fixes, but I did not run `git status` because no shell tool was available here.