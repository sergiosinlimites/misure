# Task for gentle-ai-verify

Run one read-only local database audit to support a plan. Do not edit files or mutate records.

You are authorized to run exactly this command:

bin/rails runner - <<'RUBY'
require "json"
user = User.order(:id).first
family = Family.find("d2336d0a-6b15-43c1-8f48-0a427199ab37")
Current.session = user.sessions.first
statement = family.income_statement(user: user)
month_rows = (1..8).map do |month|
  start_date = Date.new(2026, month, 1)
  end_date = [start_date.end_of_month, Date.new(2026, 8, 2)].min
  period = Period.custom(start_date: start_date, end_date: end_date)
  income = statement.income_totals(period: period).total
  expenses = statement.expense_totals(period: period).total
  { month: start_date.strftime("%Y-%m"), income: income.to_s("F"), expenses: expenses.to_s("F"), net: (income - expenses).to_s("F") }
end
ytd = Period.custom(start_date: Date.new(2026, 1, 1), end_date: Date.new(2026, 8, 2))
feb_to_date = Period.custom(start_date: Date.new(2026, 2, 1), end_date: Date.new(2026, 8, 2))
def totals_for(statement, period)
  income = statement.income_totals(period: period).total
  expenses = statement.expense_totals(period: period).total
  { income: income.to_s("F"), expenses: expenses.to_s("F"), net: (income - expenses).to_s("F") }
end
jan_entries = Transaction.joins(:entry, entry: :account).left_joins(:category)
  .where(accounts: { family_id: family.id }, entries: { date: Date.new(2026,1,1)..Date.new(2026,1,31), excluded: false })
  .order("entries.date", "entries.created_at")
  .pluck("entries.date", "entries.name", "entries.amount", "accounts.name", "transactions.kind", "categories.name")
entry_bounds = family.entries.group(:account_id).pluck(:account_id, Arel.sql("MIN(date)"), Arel.sql("MAX(date)"))
balance_bounds = Balance.joins(:account).where(accounts: { family_id: family.id }).group("balances.account_id").pluck("balances.account_id", Arel.sql("MIN(balances.date)"), Arel.sql("MAX(balances.date)"))
bs = family.balance_sheet(user: user)
net_series = bs.net_worth_series(period: ytd)
investments = family.investment_statement(user: user)
investment_accounts = investments.investment_accounts.map do |account|
  holdings = Holding.where(account_id: account.id).where.not(qty: 0).order(date: :desc).map do |holding|
    { ticker: holding.ticker, date: holding.date, qty: holding.qty.to_s("F"), amount: holding.amount_money.amount.to_s("F"), currency: holding.currency }
  end
  { id: account.id, name: account.name, type: account.accountable_type, balance: account.balance.to_s("F"), currency: account.currency, cash_balance: account.cash_balance_money.amount.to_s("F"), holdings: holdings }
end
asset_groups = bs.assets.account_groups.map { |group| { name: group.name, total: group.total.to_s("F"), accounts: group.accounts.map { |a| [a.name, a.converted_balance.to_s("F")] } } }
puts JSON.pretty_generate({
  ytd: totals_for(statement, ytd),
  feb_to_date: totals_for(statement, feb_to_date),
  months: month_rows,
  january_entries: jan_entries,
  entry_bounds: entry_bounds,
  balance_bounds: balance_bounds,
  net_worth: { assets: bs.assets.total.to_s("F"), liabilities: bs.liabilities.total.to_s("F"), current: bs.net_worth.to_s("F"), series_first: net_series.first&.value&.amount&.to_s("F"), series_current: net_series.trend&.current&.amount&.to_s("F") },
  investment_statement: { portfolio_value: investments.portfolio_value_money.amount.to_s("F"), cash_balance: investments.cash_balance_money.amount.to_s("F"), holdings_value: investments.holdings_value_money.amount.to_s("F"), accounts: investment_accounts },
  asset_groups: asset_groups
})
RUBY

Return the exact aggregate findings and flag any command failure. Do not run any other command. Skill resolution: none.