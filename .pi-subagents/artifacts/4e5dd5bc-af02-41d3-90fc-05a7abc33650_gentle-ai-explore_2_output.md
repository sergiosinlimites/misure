# Investment reconciliation diagnosis

## Verdict

The dashboard `Investments` card total is currently intentional by code: it is **total account balance for all visible `Investment` + `Crypto` accounts**, converted to the display currency. In the screenshot:

- Balance Sheet `Inversión`: **COP 5,244,577.81**
- Balance Sheet `Cripto`: **COP 474,670.27**
- Sum: **COP 5,719,248.08**

That exactly matches the `Inversiones` dashboard card: **COP 5,719,248.08**.

The visible table below it is **not a reconciliation table**. It is only `top_holdings(limit: 5)`, i.e. rows from `holdings`, and it does **not render brokerage cash, crypto cash/account value, investment-account balance without holdings, or account-level reconciliation deltas**.

So the missing COP ~5.245M component is likely an `Investment` account balance/cash/account value that has no current `Holding` row. The BTC row explains only the crypto holding/account portion.

## Source evidence

### Dashboard total includes both Investment and Crypto account balances

`app/models/investment_statement.rb`

- `portfolio_value` sums account balances:

```rb
def portfolio_value
  investment_accounts.sum { |account| convert_money(account.balance_money).amount }
end
```

- `investment_accounts` includes both account types:

```rb
scope = family.accounts.visible.where(accountable_type: %w[Investment Crypto])
```

Observed lines:

- `app/models/investment_statement.rb:41`
- `app/models/investment_statement.rb:174`

### Dashboard table only renders top holdings

`app/views/pages/dashboard/_investment_summary.html.erb`

- The card total renders `investment_statement.portfolio_value_money`:

```erb
<%= format_money(investment_statement.portfolio_value_money) %>
```

- The table uses only holdings:

```erb
<% holdings = investment_statement.top_holdings(limit: 5) %>
```

- Row value comes from `holding.amount_money`, with optional converted equivalent:

```erb
<%= format_money(holding.amount_money) %>
<% converted_amount = holding.amount_money.exchange_to(investment_statement.currency, date: holding.date, fallback_rate: 1) %>
```

Observed lines:

- `app/views/pages/dashboard/_investment_summary.html.erb:12`
- `app/views/pages/dashboard/_investment_summary.html.erb:32`
- `app/views/pages/dashboard/_investment_summary.html.erb:69`
- `app/views/pages/dashboard/_investment_summary.html.erb:71`

There is no cash/account-level row in this partial.

### Holding weight is account-local, not dashboard-total-local

`app/models/holding.rb`

```rb
def weight
  return nil unless amount
  return 0 if amount.zero?

  account.balance.zero? ? 1 : amount / account.balance * 100
end
```

Observed lines:

- `app/models/holding.rb:37`
- `app/models/holding.rb:41`

This explains why BTC can show ~`99.8%`: it is likely ~99.8% of its own crypto account balance, not 99.8% of the COP 5.719M dashboard portfolio total.

### Balance Sheet groups Investment and Crypto separately

`app/models/balance_sheet/classification_group.rb`

- Groups accounts by `accountable_type`:

```rb
accounts.group_by(&:accountable_type)
```

- Sorts according to `Accountable::TYPES`.

Observed lines:

- `app/models/balance_sheet/classification_group.rb:33`
- `app/models/balance_sheet/classification_group.rb:45`
- `app/models/balance_sheet/classification_group.rb:48`

`app/models/balance_sheet/account_group.rb`

```rb
def total
  accounts.sum(&:converted_balance)
end
```

Observed:

- `app/models/balance_sheet/account_group.rb:37`

`app/models/concerns/accountable.rb`

```rb
TYPES = %w[Depository Investment Crypto Property Vehicle OtherAsset CreditCard Loan OtherLiability]
```

So Balance Sheet naturally shows `Investment` and `Crypto` as sibling asset groups, while `InvestmentStatement` collapses both into one dashboard card.

### Cash/account balance exists independently from holdings

`app/models/account.rb`

- Accounts have both `balance` and `cash_balance`.
- `Investment` and `Crypto` are `:investment` balance type:

```rb
when "Investment", "Crypto"
  :investment
```

Observed:

- `app/models/account.rb:24`
- `app/models/account.rb:354`

`app/models/investment_statement.rb`

- Cash balance is separately available:

```rb
def cash_balance
  investment_accounts.sum { |account| convert_money(account.cash_balance_money).amount }
end
```

Observed:

- `app/models/investment_statement.rb:50`

But the dashboard partial does not render it.

### Account holdings page already knows how to show cash

`app/views/holdings/index.html.erb`

```erb
<% if @account.cash_balance.to_d > 0 %>
  <%= render "holdings/cash", account: @account %>
<% end %>
```

Observed:

- `app/views/holdings/index.html.erb:27`
- `app/views/holdings/index.html.erb:28`

So cash visibility exists on the account holdings screen, but not in the dashboard investment summary.

### Provider behavior confirms account total can diverge from holdings

Examples:

- Plaid investment cash = total value minus non-cash holdings:
  - `app/models/plaid_account/investments/balance_calculator.rb:51`

- SimpleFIN investment cash = total balance minus non-cash holdings:
  - `app/models/simplefin_account/investments/balance_calculator.rb:16`
  - `app/models/simplefin_account/investments/balance_calculator.rb:17`
  - `app/models/simplefin_account/investments/balance_calculator.rb:19`

- Coinbase crypto sets cash to zero:
  - `app/models/coinbase_account/processor.rb:68`

- CoinStats wallet linking creates Crypto accounts with `cash_balance: current_balance`, apparently without `Holding` rows:
  - `app/models/coinstats_item/wallet_linker.rb:100`
  - `app/models/coinstats_account/processor.rb` updates `cash_balance: balance`

This means the product already has multiple source semantics:
- Some providers have explicit holdings + cash.
- Some crypto sources are represented as account balance/cash without holdings.
- Some accounts can have balance but no current holdings.

## Likely data audit

No DB queries were run. Based on screenshot arithmetic only:

1. `5,244,577.81 + 474,670.27 = 5,719,248.08`
   - Confirms dashboard total is Balance Sheet `Investment + Crypto`.

2. BTC row:
   - Shows `$151.04 ≈ COP 473,532.85`.
   - Balance Sheet Crypto shows COP `474,670.27`.
   - Difference: about COP `1,137.42`.
   - Possible causes:
     - crypto account balance differs slightly from latest holding amount;
     - crypto account has a small cash/reconciliation delta;
     - row conversion uses `holding.date`, while account total conversion uses current-date rate;
     - provider balance and holding snapshots are stale/inconsistent.

3. Big missing component:
   - COP `5,244,577.81` is the Balance Sheet `Investment` group.
   - It is absent from the dashboard table because no current holding row represents it.
   - It is likely one or more Investment accounts with account balance/cash but no holdings, or holdings not imported/materialized.

Recommended read-only console audit:

```rb
currency = "COP"
stmt = Current.family.investment_statement(currency: currency)

stmt.investment_accounts.map do |a|
  holding_sum = a.holdings
    .where.not(qty: 0)
    .where(id: a.holdings.select("DISTINCT ON (security_id, currency) id").order(Arel.sql("security_id, currency, date DESC")))
    .sum(:amount)

  {
    id: a.id,
    name: a.name,
    type: a.accountable_type,
    balance: a.balance,
    cash_balance: a.cash_balance,
    currency: a.currency,
    native_holdings_sum: holding_sum,
    native_delta: a.balance - a.cash_balance - holding_sum
  }
end
```

Also audit exchange rates:

```rb
stmt.current_holdings.map do |h|
  {
    account: h.account.name,
    ticker: h.ticker,
    amount: h.amount,
    currency: h.currency,
    date: h.date,
    converted: h.amount_money.exchange_to(currency, date: h.date, fallback_rate: 1).amount
  }
end
```

And compare with account-level conversion on `Date.current`.

## Product semantics recommendation

Use one explicit invariant:

> Dashboard Investments total = total value of all visible Investment + Crypto accounts, from account balances, converted to display currency.

Then make the card visibly reconcile:

```text
Total portfolio value
= holdings value
+ brokerage / wallet cash
+ reconciliation delta
```

Where:

- `holdings value` = latest non-zero holding snapshots, converted to display currency.
- `cash` = `account.cash_balance`, converted to display currency.
- `reconciliation delta` = `account.balance - account.cash_balance - holdings_sum`, converted per account.
  - Show only when materially non-zero.
  - Label as `Unreconciled account value`, `Missing holdings / price-rate difference`, or similar.
  - Do not silently add it into holdings.

For the table:

- If it remains under the total card, row weights must use the dashboard total denominator, not `Holding#weight`.
- Do not reuse `Holding#weight` there; it is account-local and correct for account holdings pages.
- Add rows/sections for:
  - investment account cash,
  - crypto/wallet cash or account value without holdings,
  - holdings,
  - reconciliation delta if present.

Alternative minimal UX:

- Keep the current holdings table but label it `Top holdings`.
- Add a small breakdown above it:

```text
Investment accounts: COP 5,244,577.81
Crypto accounts:     COP   474,670.27
Holdings shown:      COP   473,532.85
Cash / unlisted:     COP 5,245,715.23
```

That would explain the mismatch without changing Balance Sheet grouping.

## Minimal implementation plan

1. Add an InvestmentStatement-level reconciliation presenter:
   - likely in `app/models/investment_statement.rb`;
   - compute per account:
     - converted account balance,
     - converted cash balance,
     - converted latest holding sum,
     - converted delta;
   - expose totals and rows.

2. Update dashboard partial:
   - `app/views/pages/dashboard/_investment_summary.html.erb`;
   - keep total as `portfolio_value_money`;
   - add breakdown rows for account groups/cash/holdings/delta;
   - use portfolio-level weights for dashboard rows.

3. Preserve account-local `Holding#weight`.
   - Do not change it unless account holdings page behavior is also redesigned.

4. Clarify labels/locales:
   - `config/locales/views/pages/en.yml`
   - `config/locales/views/pages/es.yml`
   - likely other locale files with `investment_summary`.

5. Decide Balance Sheet semantics:
   - Minimal: keep Balance Sheet `Investment` and `Crypto` separate; dashboard title/subtitle should say it includes both.
   - Bigger product change: merge Crypto under Investment/Portfolio in Balance Sheet too, but that is broader and risks user expectations.

## Tests to add/update

Observed gap: no `InvestmentStatement` test was found.

Add:

1. `test/models/investment_statement_test.rb`
   - portfolio value includes `Investment + Crypto`;
   - holdings value only includes current holdings;
   - cash balance includes `account.cash_balance`;
   - reconciliation components sum to portfolio value;
   - multi-currency conversion is applied;
   - latest holding per account/security/currency is selected.

2. Dashboard rendering test/system test
   - setup:
     - Investment account with COP balance/cash and no holdings;
     - Crypto account with USD BTC holding;
   - assert:
     - total shows combined COP value;
     - BTC row shows converted value;
     - cash/unlisted/account component is visible;
     - row weights use total portfolio denominator.

3. `test/models/balance_sheet_test.rb`
   - existing tests cover Investment grouping.
   - Add Crypto grouping explicitly to document that Balance Sheet remains split unless product decides otherwise.

4. Provider-specific tests only if semantics change:
   - Coinbase cash stays zero if all value is holdings.
   - CoinStats either stays account-value/cash-only or gets real holding rows, but should be intentional and tested.

## Remaining uncertainty

- I did not inspect live DB records because this run was read-only and command execution was unavailable.
- The exact COP `1,137.42` crypto gap could be cash, stale provider balance, stale holding, rounding, or date-specific FX difference.
- The COP `5,244,577.81` Investment component is confirmed by screenshot arithmetic, but its underlying account/provider/holding cause needs the proposed data audit.