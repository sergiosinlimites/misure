require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  include EntriesTestHelper

  setup do
    sign_in @user = users(:family_admin)
    @intro_user = users(:intro_user)
    @family = @user.family
  end

  test "dashboard" do
    get root_path
    assert_response :ok
  end

  test "intro page requires guest role" do
    get intro_path

    assert_redirected_to root_path
    assert_equal "Intro is only available to guest users.", flash[:alert]
  end

  test "intro page is accessible for guest users" do
    sign_in @intro_user

    get intro_path

    assert_response :ok
  end

  test "dashboard renders sankey chart with subcategories" do
    # Create parent category with subcategory
    parent_category = @family.categories.create!(name: "Shopping", color: "#FF5733")
    subcategory = @family.categories.create!(name: "Groceries", parent: parent_category, color: "#33FF57")

    # Create transactions using helper
    create_transaction(account: @family.accounts.first, name: "General shopping", amount: 100, category: parent_category)
    create_transaction(account: @family.accounts.first, name: "Grocery store", amount: 50, category: subcategory)

    get root_path
    assert_response :ok
    assert_select "[data-controller='sankey-chart']"
  end

  test "dashboard supports last 60 days period option" do
    get root_path, params: { period: "last_60_days" }

    assert_response :ok
    assert_select "select[name='period'] option[value='last_60_days'][selected]", text: "60D"
  end

  test "dashboard supports custom period range" do
    start_date = 45.days.ago.to_date
    end_date = 10.days.ago.to_date

    get root_path, params: { period: "custom", start_date: start_date, end_date: end_date }

    assert_response :ok
    assert_select "select[name='period'] option[value='custom'][selected]"
    assert_select "input[name='start_date'][value='#{start_date}']"
    assert_select "input[name='end_date'][value='#{end_date}']"
  end

  test "dashboard falls back on invalid custom period range" do
    get root_path, params: { period: "custom", start_date: Date.current, end_date: 1.day.ago.to_date }

    assert_response :ok
    assert_select "select[name='period'] option[value='last_30_days'][selected]"
  end

  test "category transactions renders matching expense details" do
    category = @family.categories.create!(name: "Dining", color: "#FF5733", lucide_icon: "utensils")
    matching_entry = create_transaction(
      account: accounts(:depository),
      name: "Dinner",
      amount: 42,
      category: category,
      date: Date.current
    )
    create_transaction(
      account: accounts(:depository),
      name: "Old dinner",
      amount: 99,
      category: category,
      date: 90.days.ago.to_date
    )

    get dashboard_category_transactions_path,
      params: {
        period: "custom",
        start_date: 7.days.ago.to_date,
        end_date: Date.current,
        category_id: category.id,
        classification: "expense",
        display_currency: "USD"
      }

    assert_response :ok
    assert_includes response.body, category.name
    assert_includes response.body, matching_entry.name
    assert_not_includes response.body, "Old dinner"
  end

  test "category transactions exclude transfer kinds" do
    category = @family.categories.create!(name: "Internal Transfers", color: "#444CE7", lucide_icon: "repeat")
    create_transaction(
      account: accounts(:depository),
      name: "Real expense",
      amount: 42,
      category: category,
      date: Date.current
    )
    Transaction::TRANSFER_KINDS.each_with_index do |kind, index|
      create_transaction(
        account: accounts(:depository),
        name: "Transfer #{kind}",
        amount: 500 + index,
        category: category,
        kind: kind,
        date: Date.current
      )
    end

    get dashboard_category_transactions_path,
      params: {
        period: "custom",
        start_date: 7.days.ago.to_date,
        end_date: Date.current,
        category_id: category.id,
        classification: "expense",
        display_currency: "USD"
      }

    assert_response :ok
    assert_includes response.body, "Real expense"
    Transaction::TRANSFER_KINDS.each do |kind|
      assert_not_includes response.body, "Transfer #{kind}"
    end
  end

  test "dashboard net worth headline uses current balance sheet total" do
    @family.accounts.create!(
      owner: @user,
      name: "Current-only cash",
      balance: 12_345,
      currency: @family.currency,
      accountable: Depository.new
    )
    expected_net_worth = @family.balance_sheet(user: @user).net_worth_money.format

    get root_path

    assert_response :ok
    assert_select "#net-worth-chart p.text-3xl", text: expected_net_worth
  end

  test "changelog" do
    VCR.use_cassette("git_repository_provider/fetch_latest_release_notes") do
      get changelog_path
      assert_response :ok
    end
  end

  test "changelog with nil release notes" do
    # Mock the GitHub provider to return nil (simulating API failure or no releases)
    github_provider = mock
    github_provider.expects(:fetch_latest_release_notes).returns(nil)
    Provider::Registry.stubs(:get_provider).with(:github).returns(github_provider)

    get changelog_path
    assert_response :ok
    assert_select "h2", text: "Release notes unavailable"
    assert_select "a[href='https://github.com/we-promise/sure/releases']"
  end

  test "changelog with incomplete release notes" do
    # Mock the GitHub provider to return incomplete data (missing some fields)
    github_provider = mock
    incomplete_data = {
      avatar: nil,
      username: "maybe-finance",
      name: "Test Release",
      published_at: nil,
      body: nil
    }
    github_provider.expects(:fetch_latest_release_notes).returns(incomplete_data)
    Provider::Registry.stubs(:get_provider).with(:github).returns(github_provider)

    get changelog_path
    assert_response :ok
    assert_select "h2", text: "Test Release"
    # Should not crash even with nil values
  end
end
