# Task for gentle-ai-verify

Perform a read-only audit of the local development database for the reported finance totals. Do not edit files or mutate records.

You are explicitly authorized to run this exact command from repository root:

bin/rails runner <<'RUBY'
require "json"
user = User.order(:id).first
family = user&.family || Family.order(:id).first
abort "No user/family" unless user && family
Current.session = user.sessions.first
period = Date.new(2026, 2, 1)..Date.new(2026, 8, 31)
finance_ids = user.finance_accounts.pluck(:id)
rows = Transaction.joins(entry: :account).left_joins(:category)
  .where(accounts: { family_id: family.id })
  .where(entries: { date: period, excluded: false })
  .pluck("transactions.id", "transactions.kind", "entries.date", "entries.name", "entries.amount", "entries.currency", "accounts.id", "accounts.name", "categories.name")
summary = rows.group_by { |r| r[1] }.transform_values do |rs|
  { count: rs.size, signed_total: rs.sum { |r| r[4].to_d }.to_s("F"), abs_total: rs.sum { |r| r[4].to_d.abs }.to_s("F") }
end
category_summary = rows.group_by { |r| r[8] || "Uncategorized" }.transform_values do |rs|
  { count: rs.size, signed_total: rs.sum { |r| r[4].to_d }.to_s("F"), kinds: rs.map { |r| r[1] }.uniq }
end
suspicious = rows.select { |r| ["Transferencia entre cuentas", "Pago de deuda", "Inversiones financieras", "Ahorros"].include?(r[8]) || r[1] != "standard" }
accounts = family.accounts.visible.order(:id).map do |a|
  { id: a.id, name: a.name, classification: a.classification, balance: a.balance.to_s("F"), currency: a.currency, in_finances: finance_ids.include?(a.id) }
end
bs = family.balance_sheet(user: user)
series = bs.net_worth_series(period: Period.last_30_days)
puts JSON.pretty_generate({
  user_id: user.id,
  family_id: family.id,
  finance_account_ids: finance_ids,
  transaction_kind_summary: summary,
  selected_category_summary: category_summary.slice("Transferencia entre cuentas", "Pago de deuda", "Inversiones financieras", "Ahorros"),
  suspicious_rows: suspicious,
  transfer_count: family.transfers.count,
  accounts: accounts,
  balance_sheet: { assets: bs.assets.total.to_s("F"), liabilities: bs.liabilities.total.to_s("F"), net_worth: bs.net_worth.to_s("F"), series_current: series.trend&.current&.amount&.to_s("F") },
  income_statement: { income: family.income_statement(user: user).income_totals(period: Period.custom(start_date: period.begin, end_date: period.end)).total.to_s("F"), expenses: family.income_statement(user: user).expense_totals(period: Period.custom(start_date: period.begin, end_date: period.end)).total.to_s("F") }
})
RUBY

Return the full aggregate findings, identify exact standard-kind own-account transfer rows, and explain the assets/net-worth mismatch from actual data. Do not write files. Skill resolution: none. If Engram is available, save significant discoveries with project 'sure'.