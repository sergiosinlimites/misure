require "digest/md5"

class InvestmentStatement
  include Monetizable

  monetize :total_contributions, :total_dividends, :total_interest, :unrealized_gains

  attr_reader :family, :user, :currency

  def initialize(family, user: nil, currency: nil)
    @family = family
    @user = user || Current.user
    @currency = currency.presence || family.currency
  end

  # Get totals for a specific period
  def totals(period: Period.current_month)
    trades_in_period = family.trades
      .joins(:entry)
      .where(entries: { date: period.date_range, account_id: investment_account_ids })

    result = totals_query(trades_scope: trades_in_period)

    PeriodTotals.new(
      contributions: Money.new(result[:contributions], currency),
      withdrawals: Money.new(result[:withdrawals], currency),
      dividends: Money.new(result[:dividends], currency),
      interest: Money.new(result[:interest], currency),
      trades_count: result[:trades_count],
      currency: currency
    )
  end

  # Net contributions (contributions - withdrawals)
  def net_contributions(period: Period.current_month)
    t = totals(period: period)
    t.contributions - t.withdrawals
  end

  # Total portfolio value across all investment accounts
  def portfolio_value
    investment_accounts.sum { |account| convert_money(account.balance_money).amount }
  end

  def portfolio_value_money
    Money.new(portfolio_value, currency)
  end

  # Total cash in investment accounts
  def cash_balance
    investment_accounts.sum { |account| convert_money(account.cash_balance_money).amount }
  end

  def cash_balance_money
    Money.new(cash_balance, currency)
  end

  # Total holdings value
  def holdings_value
    current_holdings.to_a.sum { |holding| convert_money(holding.amount_money, date: holding.date).amount }
  end

  def holdings_value_money
    Money.new(holdings_value, currency)
  end

  # Reconciliation breakdown so the dashboard can show *why* the portfolio total
  # equals holdings + cash + a residual (e.g. stale holdings, FX date differences).
  # Invariant: holdings_value + cash_balance + unreconciled_delta == portfolio_value.
  def reconciliation_components
    holdings = holdings_value_money
    cash = cash_balance_money
    delta = Money.new(portfolio_value - holdings.amount - cash.amount, currency)
    {
      portfolio: portfolio_value_money,
      holdings: holdings,
      cash: cash,
      unreconciled_delta: delta
    }
  end

  # All current holdings across investment accounts
  def current_holdings
    return Holding.none unless investment_accounts.any?

    account_ids = investment_accounts.pluck(:id)

    # Get the latest holding for each security/currency per account.
    # Keeping native holding currencies prevents USD/EUR/COP portfolios from
    # disappearing when the family display currency is different.
    Holding
      .where(account_id: account_ids)
      .where.not(qty: 0)
      .where(
        id: Holding
          .where(account_id: account_ids)
          .select("DISTINCT ON (holdings.account_id, holdings.security_id, holdings.currency) holdings.id")
          .order(Arel.sql("holdings.account_id, holdings.security_id, holdings.currency, holdings.date DESC"))
      )
      .includes(:security, :account)
      .order(amount: :desc)
  end

  # Top holdings by value
  def top_holdings(limit: 5)
    current_holdings
      .to_a
      .sort_by { |holding| -convert_money(holding.amount_money, date: holding.date).amount }
      .first(limit)
  end

  # Portfolio allocation by security type/sector (simplified for now)
  def allocation
    holdings = current_holdings.to_a
    total = holdings.sum { |holding| convert_money(holding.amount_money, date: holding.date).amount }

    return [] if total.zero?

    holdings.map do |holding|
      converted_amount = convert_money(holding.amount_money, date: holding.date)

      HoldingAllocation.new(
        security: holding.security,
        amount: converted_amount,
        weight: (converted_amount.amount / total * 100).round(2),
        trend: holding.trend
      )
    end
  end

  # Unrealized gains across all holdings
  def unrealized_gains
    current_holdings.sum do |holding|
      trend = holding.trend
      trend ? convert_money(trend.value, date: holding.date).amount : 0
    end
  end

  # Total contributions (all time) - returns numeric for monetize
  def total_contributions
    all_time_totals.contributions&.amount || 0
  end

  # Total dividends (all time) - returns numeric for monetize
  def total_dividends
    all_time_totals.dividends&.amount || 0
  end

  # Total interest (all time) - returns numeric for monetize
  def total_interest
    all_time_totals.interest&.amount || 0
  end

  def unrealized_gains_trend
    holdings = current_holdings.to_a
    return nil if holdings.empty?

    # Only include holdings with known cost basis in the calculation
    holdings_with_cost_basis = holdings.select(&:avg_cost)
    return nil if holdings_with_cost_basis.empty?

    current = holdings_with_cost_basis.sum { |h| convert_money(h.amount_money, date: h.date).amount }
    previous = holdings_with_cost_basis.sum do |h|
      convert_money(Money.new(h.qty * h.avg_cost.amount, h.currency), date: h.date).amount
    end

    Trend.new(current: current, previous: previous)
  end

  # Day change across portfolio
  def day_change
    holdings = current_holdings.to_a
    changes = holdings.map(&:day_change).compact

    return nil if changes.empty?

    current = changes.sum { |t| convert_money(t.current).amount }
    previous = changes.sum { |t| convert_money(t.previous).amount }

    Trend.new(
      current: Money.new(current, currency),
      previous: Money.new(previous, currency)
    )
  end

  # Investment accounts
  def investment_accounts
    @investment_accounts ||= begin
      scope = family.accounts.visible.where(accountable_type: %w[Investment Crypto])
      scope = scope.included_in_finances_for(user) if user
      scope
    end
  end

  private
    def all_time_totals
      @all_time_totals ||= totals(period: Period.all_time)
    end

    PeriodTotals = Data.define(:contributions, :withdrawals, :dividends, :interest, :trades_count, :currency) do
      def net_flow
        contributions - withdrawals
      end

      def total_income
        dividends + interest
      end
    end

    HoldingAllocation = Data.define(:security, :amount, :weight, :trend)

    def investment_account_ids
      @investment_account_ids ||= investment_accounts.pluck(:id)
    end

    def totals_query(trades_scope:)
      sql_hash = Digest::MD5.hexdigest(trades_scope.to_sql)

      Rails.cache.fetch([
        "investment_statement", "totals_query", family.id, user&.id, currency, sql_hash, family.entries_cache_version
      ]) { Totals.new(family, trades_scope: trades_scope, currency: currency).call }
    end

    def monetizable_currency
      currency
    end

    def convert_money(money, date: Date.current)
      return Money.new(0, currency) if money.nil?
      return Money.new(money, currency) unless money.is_a?(Money)

      money.exchange_to(currency, date: date, fallback_rate: 1)
    end
end
