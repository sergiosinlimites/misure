# Finance totals diagnosis — read-only handoff

## Scope / tool limitations

- CodeGraph was attempted first, but unavailable: `codegraph binary was not found`; I used read/grep/find fallback only.
- I did not edit files and did not run commands.
- I could not run `git diff` because this subagent has no shell/git tool. Current-file evidence below may include user-owned dirty changes, but I could not distinguish committed vs uncommitted state.
- Engram tools are not available in this subagent, so I could not save discoveries to project `sure`.

## Screenshots observed

- Reports screenshot shows custom period **Feb 1, 2026–Aug 31, 2026**:
  - Income: **COP 26,403,856.72**
  - Expenses: **COP 23,912,411.19**
  - Net savings: **COP 2,491,445.53**
  - This net savings exactly equals income minus expenses.
- Dashboard screenshot shows:
  - Net worth chart headline: **COP 9,458,351.68**
  - Balance sheet assets: **COP 9,679,857**
  - Balance sheet liabilities: **COP 226,291 / 226,290.63**
  - Asset groups: cash **3,960,608.79**, investment **5,244,577.81**, crypto **474,670.27**.

---

## Root causes

### 1. Internal-transfer semantics are inconsistent and currently include some own-account transfers in income/expense

The model has the right broad concept of transfer kinds:

- `app/models/transaction.rb:31-37` defines `kind`.
- `app/models/transaction.rb:42` defines:
  - `TRANSFER_KINDS = %w[funds_movement cc_payment loan_payment investment_contribution]`
- But `app/models/transaction.rb:45-47` intentionally excludes only:
  - `BUDGET_EXCLUDED_KINDS = %w[funds_movement one_time cc_payment]`
  - Comment says `loan_payment` and `investment_contribution` are intentionally not excluded.

That means transfers to loans and investments are treated as analytics expenses, despite being movements between user-owned balance-sheet accounts.

Evidence in income statement SQL:

- `app/models/income_statement/totals.rb:64-65`, `92-93` special-case `investment_contribution` as `"expense"` and uses absolute value.
- `app/models/income_statement/totals.rb:77`, `105` only filter `at.kind NOT IN (BUDGET_EXCLUDED_KINDS)`.
- `app/models/income_statement/family_stats.rb:64-65`, `75` do the same for medians/averages.
- `app/models/income_statement/category_stats.rb:66-67`, `78` do the same for category stats.

Transfer creation reinforces this behavior:

- `app/models/transfer/creator.rb:76-84` sets outgoing transfer kind:
  - loan destination => `loan_payment`
  - liability destination => `cc_payment`
  - investment/crypto destination => `investment_contribution`
  - otherwise => `funds_movement`
- `app/models/transfer/creator.rb:33-34` assigns the `Investment Contributions` category when kind is `investment_contribution`.
- `app/models/family/auto_transfer_matchable.rb:76-85`, `app/controllers/transfer_matches_controller.rb:21-30`, and `app/models/rule/action_executor/set_as_transfer_or_payment.rb:24-33` repeat the same destination-account kind logic.

Existing tests confirm this is intentional current behavior, not an accidental query bug:

- `test/models/income_statement_test.rb` includes tests named:
  - `"includes loan payments as expenses in income statement"`
  - `"includes investment_contribution transactions as expenses in income statement"`
  - `"includes provider-imported investment_contribution inflows as expenses"`

**Diagnosis:** under the user’s desired semantics, this is a product/accounting bug. Investment contributions and loan principal payments between owned accounts should not count as income, expense, savings, cashflow, category totals, or standard reports. Interest/fees should be separate real expenses if needed.

---

### 2. Unmatched or misclassified transfers will still inflate both income and expenses

Even if transfer-pair logic exists, income/expense calculations ultimately rely on `transactions.kind`, not only the `transfers` table.

Evidence:

- Income statement filters by `kind` only: `app/models/income_statement/totals.rb:77`, `105`.
- Reports breakdown filters by `kind` only: `app/controllers/reports_controller.rb:353`, `627`, `664`.
- Dashboard category details filter by `kind` only: `app/controllers/pages_controller.rb:438`.

So if an own-account transfer has both sides still `standard`, the positive side is classified as expense and the negative side as income:

- Reports breakdown uses sign directly at `app/controllers/reports_controller.rb:390`:
  - `type = entry.amount > 0 ? "expense" : "income"`

**Diagnosis:** code changes are necessary but may not fix historical data where transfer entries were imported or categorized as ordinary `standard` transactions. Existing data likely also needs cleanup/backfill.

---

### 3. Reports summary and dashboard/budget cashflow are all downstream of `IncomeStatement`

Reports summary:

- `app/controllers/reports_controller.rb:105-109` loads current/previous income and expense totals from `Current.family.income_statement`.
- `app/controllers/reports_controller.rb:269-271` computes:
  - `net_savings = current_income - current_expenses`
- `app/controllers/reports_controller.rb:328-329` uses `IncomeStatement` for monthly trends.

Dashboard cashflow:

- `app/controllers/pages_controller.rb:18-23` uses `IncomeStatement` income/expense/net category totals for sankey/outflows.
- `app/controllers/pages_controller.rb:195-196` uses `net_totals.total_net_income` and `net_totals.total_net_expense`.

Budgets:

- `app/models/budget.rb:219-224` estimated/actual spending uses `income_statement` / `net_totals`.
- `app/models/budget.rb:286-287` actual income uses `family.income_statement.income_totals`.

**Diagnosis:** fixing `IncomeStatement` transfer exclusion will correct reports summary, dashboard cashflow/outflows, and budget actuals in one coherent place.

---

### 4. Reports breakdown/export is separately implemented and can diverge from `IncomeStatement`

Reports breakdown/export does not reuse `IncomeStatement::Totals`; it builds its own queries:

- Breakdown: `app/controllers/reports_controller.rb:345-390`
- Export flat transactions: `app/controllers/reports_controller.rb:619-627`
- Monthly export: `app/controllers/reports_controller.rb:657-664`

It filters with `BUDGET_EXCLUDED_KINDS`, so it inherits the missing `loan_payment`/`investment_contribution` exclusions.

It also processes trades despite `IncomeStatement::Totals` excluding trades:

- `app/controllers/reports_controller.rb:359-365` loads trades.
- `app/models/income_statement/totals.rb:119-124` says trades are completely excluded from income/expense budgets.

**Diagnosis:** reports category breakdown/export need explicit alignment with the final `IncomeStatement` semantics. Otherwise summary cards may be fixed while breakdown/export remain inconsistent.

---

### 5. Period savings should not match net worth

The reported reports values:

- Income **26,403,856.72**
- Expenses **23,912,411.19**
- Net savings **2,491,445.53**

This is correct arithmetic for **period cashflow**: income minus expenses.

Dashboard net worth is a **balance-sheet stock value**, not period savings:

- `app/models/balance_sheet.rb:38-39` defines net worth as `assets.total - liabilities.total`.
- Reports `net_savings` is calculated separately in `app/controllers/reports_controller.rb:269-271`.

These should only match in a very constrained scenario: starting net worth was zero, every asset/liability change in the period came only from correctly classified income/expense, no transfers were double-counted, and no market/FX/valuation/liability balance changes occurred outside income statement.

**Diagnosis:** expecting period savings to equal dashboard net worth is expected-accounting mismatch. What should match after fixes:

- Reports net savings should match true period income minus true period expenses.
- Dashboard net worth should match assets minus liabilities as of the dashboard date/source.
- They should not generally equal each other.

---

### 6. Dashboard “Net Worth” headline and Balance Sheet totals currently come from different data sources

Balance sheet card:

- `app/views/pages/dashboard/_balance_sheet.html.erb:14` displays `classification_group.total_money`.
- `app/models/balance_sheet/classification_group.rb:23-24` sums account rows’ `converted_balance`.
- `app/models/balance_sheet/account_totals.rb:93-97` uses current `account.balance` converted with current rates.

Net worth chart headline:

- `app/views/pages/dashboard/_net_worth_chart.html.erb:4` builds `series = balance_sheet.net_worth_series(period: period)`.
- `app/views/pages/dashboard/_net_worth_chart.html.erb:9` displays `series.trend.current`.
- `app/models/balance_sheet/net_worth_series_builder.rb:8-12` builds via `Balance::ChartSeriesBuilder`.
- `app/models/balance/chart_series_builder.rb:103-104`, `113-114`, `134` aggregate latest historical `balances` rows on/before each date, using `flows_factor`.

So the dashboard headline labeled net worth is not `BalanceSheet#net_worth`; it is the current value of the historical balance series.

**Observed math:**

- Rounded assets minus liabilities: `9,679,857 - 226,290.63 = 9,453,566.37`
- Net worth headline: `9,458,351.68`
- Remaining discrepancy: about **4,785.31**

**Diagnosis:** liability subtraction explains the large difference between assets and net worth: net worth is assets minus liabilities, not assets alone. The remaining ~COP 4.8k mismatch is likely because chart headline uses historical `balances` rows/cache while balance sheet uses current `accounts.balance`. Rounding cannot explain a ~4.8k difference.

Remaining uncertainty: without DB access or git diff, I could not prove whether the discrepancy is stale balance rows, stale chart cache, exchange-rate date differences, or a sync update ordering issue.

---

## Bugs vs expected accounting semantics

### Bugs under the user’s requested semantics

1. `investment_contribution` is counted as expense in `IncomeStatement`.
2. `loan_payment` is counted as expense in `IncomeStatement`.
3. Reports breakdown/export duplicate cashflow logic and can include these transfer kinds.
4. Historical/imported transfers with `kind = standard` will count as income/expense unless data is corrected.
5. Dashboard net worth headline can disagree with displayed assets-liabilities because it uses balance series, not `BalanceSheet#net_worth`.

### Expected semantics

1. Net worth should be less than assets when liabilities exist.
2. Period net savings should not generally match net worth.
3. Transfers between owned accounts should affect balance sheet composition only, not income/expense/cashflow/savings/category reports.
4. Loan principal payment is a transfer from asset to liability reduction; only interest/fees are expenses.
5. Investment contribution is savings/allocation of existing money; it should not be P&L expense. Investment performance/flows can report it separately only if that report is explicitly about flows, not income/expense.

---

## Minimal coherent implementation plan

### Code

1. Define one canonical analytics exclusion predicate.
   - Likely in `app/models/transaction.rb`.
   - Either expand `BUDGET_EXCLUDED_KINDS` to include all `TRANSFER_KINDS` plus existing `one_time`, or introduce a clearer constant such as:
     - `INCOME_EXPENSE_EXCLUDED_KINDS = (TRANSFER_KINDS + %w[one_time]).freeze`

2. Update IncomeStatement SQL:
   - `app/models/income_statement/totals.rb`
   - `app/models/income_statement/family_stats.rb`
   - `app/models/income_statement/category_stats.rb`
   - Remove the special `investment_contribution => expense` classification once that kind is excluded.
   - Keep only sign-based classification for non-excluded transactions.

3. Align reports:
   - `app/controllers/reports_controller.rb`
   - Breakdown/export queries must use the same exclusion predicate.
   - Consider removing trades from breakdown/export or clearly separating investment activity, because `IncomeStatement::Totals` excludes trades.

4. Align dashboard/budget:
   - Dashboard category drilldown already uses `BUDGET_EXCLUDED_KINDS`; it will follow the constant if updated.
   - Budget uses `IncomeStatement`; it should follow automatically.
   - Still add regression tests.

5. Fix dashboard net worth headline consistency:
   - `app/views/pages/dashboard/_net_worth_chart.html.erb`
   - Display `balance_sheet.net_worth_money` / `Money.new(balance_sheet.net_worth, display_currency)` for the headline, while keeping series for chart/trend.
   - Or make both balance sheet and chart use the same as-of-date balance source. The simpler UX fix is to render current `BalanceSheet#net_worth`.

6. Decide investment-flow semantics:
   - `app/models/investment_flow_statement.rb`
   - If “reports” must exclude own-account transfers completely, do not count transfer-linked `investment_contribution` in investment flow reports.
   - If investment flows should remain a separate allocation report, label it separately and keep it out of income/expense.

### Data correction

Required in addition to code.

Recommended data audit targets:

1. Existing transfer pairs whose transaction kinds are wrong:
   - transfer exists but one or both sides are `standard`
   - transfer to investment/loan currently marked `investment_contribution`/`loan_payment`
2. Transactions categorized as `Investment Contributions` but not correctly linked as transfers.
3. Equal/opposite same-family transactions without `transfers` records.
4. Provider-imported investment “Contribution” entries that are actually internal transfers from another owned account.

Important: category assignment alone is not enough; current calculations key off `transactions.kind`.

---

## Likely tests to add/update

### Model tests

- `test/models/income_statement_test.rb`
  - Change current expectations for:
    - loan payments
    - investment contributions
    - provider-imported investment contribution inflows
  - Add tests that every `Transaction::TRANSFER_KINDS` member is excluded from:
    - `totals`
    - `income_totals`
    - `expense_totals`
    - `net_category_totals`
    - `median_income`
    - `median_expense`
    - `CategoryStats`

- `test/models/budget_test.rb` if present, or add coverage:
  - transfer to investment/loan does not increase `actual_spending`, category actuals, or actual income.

- `test/models/balance_sheet_test.rb`
  - assert `net_worth == assets.total - liabilities.total`.

### Controller/view tests

- `test/controllers/reports_controller_test.rb`
  - summary cards exclude transfers.
  - breakdown/export exclude all transfer kinds.
  - income/expense breakdown totals match summary semantics.

- `test/controllers/pages_controller_test.rb`
  - dashboard sankey/outflows exclude transfers.
  - category transaction drilldown excludes transfers.
  - net worth headline matches balance sheet assets minus liabilities.

### Suggested verification commands

Not run by me:

```bash
bin/rails test test/models/income_statement_test.rb
bin/rails test test/controllers/reports_controller_test.rb
bin/rails test test/controllers/pages_controller_test.rb
bin/rails test test/models/balance_sheet_test.rb
bin/rails test
```

Useful read-only data audit via Rails console/SQL before migration/backfill:

```ruby
# Transfer records whose sides have suspicious kinds
Transfer.includes(inflow_transaction: { entry: :account }, outflow_transaction: { entry: :account }).find_each do |t|
  puts [t.id, t.inflow_transaction.kind, t.outflow_transaction.kind, t.to_account&.name, t.from_account&.name].join(" | ")
end

# Transactions currently likely polluting income/expense
Transaction.joins(entry: :account)
  .where(kind: %w[loan_payment investment_contribution standard])
  .where(accounts: { family_id: Current.family.id })
  .where(entries: { date: Date.new(2026,2,1)..Date.new(2026,8,31), excluded: false })
  .pluck("transactions.id", "transactions.kind", "entries.date", "entries.name", "entries.amount", "accounts.name", "transactions.category_id")
```

---

## Review workload estimate

Medium.

Reasoning:

- Core code change is small but touches central financial semantics.
- Regression surface is broad: income statement, reports, dashboard cashflow, budgets, exports, transfer creation, and historical data.
- Existing tests explicitly encode the opposite behavior for loan payments/investment contributions, so reviewers must validate the accounting/product decision, not just code correctness.
- Data correction/backfill increases risk and should be reviewed separately from display/query code if possible.