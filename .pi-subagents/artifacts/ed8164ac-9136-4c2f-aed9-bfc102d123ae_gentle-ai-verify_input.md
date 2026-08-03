# Task for gentle-ai-verify

Run a final read-only audit of the corrected local development finance state. Do not edit files or mutate any records.

You are authorized to run exactly this command:

bin/rails runner - <<'RUBY'
require "json"
user = User.order(:id).first
family = Family.find("d2336d0a-6b15-43c1-8f48-0a427199ab37")
Current.session = user.sessions.first
period = Period.custom(start_date: Date.new(2026, 2, 1), end_date: Date.new(2026, 8, 31))
income_statement = family.income_statement(user: user)
income = income_statement.income_totals(period: period).total
expenses = income_statement.expense_totals(period: period).total
balance_sheet = family.balance_sheet(user: user)
series = balance_sheet.net_worth_series(period: period)
standard_transfer_rows = Transaction.joins(:entry, :category).joins(entry: :account)
  .where(accounts: { family_id: family.id }, categories: { name: "Transferencia entre cuentas" }, kind: "standard").count
transfer_kind_rows = Transaction.joins(:entry, entry: :account)
  .where(accounts: { family_id: family.id }, entries: { date: period.date_range, excluded: false }, kind: Transaction::TRANSFER_KINDS)
transfer_by_kind = transfer_kind_rows.group(:kind).count
puts JSON.pretty_generate({
  budget_excluded_kinds: Transaction::BUDGET_EXCLUDED_KINDS,
  reports_period: { start: period.start_date, end: period.end_date, income: income.to_s("F"), expenses: expenses.to_s("F"), net_savings: (income - expenses).to_s("F") },
  standard_transfer_category_rows_remaining: standard_transfer_rows,
  transfer_rows_in_period_by_kind: transfer_by_kind,
  balance_sheet: { assets: balance_sheet.assets.total.to_s("F"), liabilities: balance_sheet.liabilities.total.to_s("F"), net_worth: balance_sheet.net_worth.to_s("F"), arithmetic_net_worth: (balance_sheet.assets.total - balance_sheet.liabilities.total).to_s("F") },
  historical_series: { first: series.first&.value&.amount&.to_s("F"), current: series.trend&.current&.amount&.to_s("F") }
})
RUBY

Then report:
- corrected income, expenses, net savings;
- proof all transfer kinds are in the exclusion set;
- proof no standard rows remain in the internal-transfer category;
- exact assets-liabilities-net-worth arithmetic;
- why period net savings still does not equal current net worth, using the historical-series first value if available.

No other command is authorized. Skill resolution: none.