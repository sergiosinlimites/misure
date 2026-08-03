require "test_helper"

class InvestmentStatementTest < ActiveSupport::TestCase
  setup do
    @family = families(:dylan_family)
    @user = users(:family_admin)
  end

  test "portfolio value includes Investment and Crypto account balances" do
    statement = InvestmentStatement.new(@family, user: @user, currency: @family.currency)
    # Fixtures: investment 10000 + crypto 10000 = 20000
    assert_equal Money.new(20000, @family.currency), statement.portfolio_value_money
  end

  test "holdings value only includes current non-zero holdings" do
    statement = InvestmentStatement.new(@family, user: @user, currency: @family.currency)
    # Latest holding for AAPL is 2150 USD (qty 10 * price 215)
    assert_equal Money.new(2150, @family.currency), statement.holdings_value_money
  end

  test "cash balance sums account cash balances" do
    statement = InvestmentStatement.new(@family, user: @user, currency: @family.currency)
    # Investment cash_balance 5000; crypto fixture has no explicit cash_balance (defaults to nil/0)
    assert_equal Money.new(5000, @family.currency), statement.cash_balance_money
  end

  test "reconciliation components sum to portfolio value" do
    statement = InvestmentStatement.new(@family, user: @user, currency: @family.currency)
    components = statement.reconciliation_components
    sum = components[:holdings].amount + components[:cash].amount + components[:unreconciled_delta].amount
    assert_equal statement.portfolio_value_money.amount, sum
  end

  test "investment account with balance but no holdings reconciles via cash" do
    # Crypto fixture has balance 10000 and no holdings -> represented entirely as cash
    statement = InvestmentStatement.new(@family, user: @user, currency: @family.currency)
    components = statement.reconciliation_components
    assert components[:cash].amount > 0
    assert_equal statement.portfolio_value_money.amount,
      components[:holdings].amount + components[:cash].amount + components[:unreconciled_delta].amount
  end
end