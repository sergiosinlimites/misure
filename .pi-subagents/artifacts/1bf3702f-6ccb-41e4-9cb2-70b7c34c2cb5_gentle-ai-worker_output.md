status: partial
summary: Implemented the accounting semantics change in code and tests, but Rails validation could not run because the local PostgreSQL test DB is unavailable/misconfigured (`role "sergio" does not exist`). No finance data was mutated and no commit was made.
files_changed:
  - app/models/transaction.rb: `BUDGET_EXCLUDED_KINDS` now includes all transfer kinds plus `one_time`.
  - app/models/income_statement/totals.rb: removed investment-contribution expense special-casing; non-excluded transactions classify by sign only.
  - app/models/income_statement/family_stats.rb: same sign-only classification/stat aggregation.
  - app/models/income_statement/category_stats.rb: same sign-only classification/stat aggregation.
  - app/views/pages/dashboard/_net_worth_chart.html.erb: headline now renders current `BalanceSheet#net_worth`; chart/trend still use series.
  - test/models/income_statement_test.rb: updated loan/investment transfer expectations to exclusion semantics.
  - test/controllers/reports_controller_test.rb: added report/index export exclusion coverage for all transfer kinds.
  - test/controllers/pages_controller_test.rb: added category drilldown transfer exclusion and current net-worth headline coverage.
tdd_evidence:
  - RED: attempted after test changes with `bin/rails test test/models/income_statement_test.rb -n "/excludes loan payments|excludes investment_contribution|provider-imported investment_contribution/"`; blocked before assertions by PostgreSQL `role "sergio" does not exist`.
  - GREEN: attempted required focused suites; all blocked by same PostgreSQL connection error, so no GREEN pass observed.
  - TRIANGULATE/REFACTOR: tests cover `funds_movement`, `cc_payment`, `loan_payment`, and `investment_contribution`; obsolete investment-contribution SQL branches removed; Ruby/ERB syntax checks passed.
validation:
  - `ruby -c app/models/transaction.rb && ruby -c app/models/income_statement/totals.rb && ruby -c app/models/income_statement/family_stats.rb && ruby -c app/models/income_statement/category_stats.rb && ruby -c app/controllers/reports_controller.rb && ruby -c test/models/income_statement_test.rb && ruby -c test/controllers/reports_controller_test.rb && ruby -c test/controllers/pages_controller_test.rb && ruby -rerb -e 'ERB.new(File.read("app/views/pages/dashboard/_net_worth_chart.html.erb")).src; puts "erb ok"'`: passed.
  - `bin/rails test test/models/income_statement_test.rb`: failed before tests; PostgreSQL role `sergio` does not exist.
  - `bin/rails test test/controllers/reports_controller_test.rb`: failed before tests; PostgreSQL role `sergio` does not exist.
  - `bin/rails test test/controllers/pages_controller_test.rb`: failed before tests; PostgreSQL role `sergio` does not exist.
  - `bin/rails test test/models/balance_sheet_test.rb`: failed before tests; PostgreSQL role `sergio` does not exist.
risks:
  - Rails tests were not executable in this environment; needs rerun once test DB/role is fixed.
  - Existing local finance records with `kind = standard` but transfer categories still need separate data cleanup.
  - Many unrelated pre-existing uncommitted files remain in the worktree.
review_focus:
  - app/models/transaction.rb transfer exclusion semantics.
  - app/models/income_statement/*.rb SQL classification and currency preservation.
  - app/views/pages/dashboard/_net_worth_chart.html.erb current headline vs historical trend.
  - New/updated regression tests in income_statement, reports_controller, pages_controller.
skill_resolution: none