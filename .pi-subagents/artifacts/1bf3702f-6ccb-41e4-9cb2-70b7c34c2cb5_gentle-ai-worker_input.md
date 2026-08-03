# Task for gentle-ai-worker

You are a delegated subagent running from a fork of the parent session. Treat the inherited conversation as reference-only context, not a live thread to continue. Do not continue or answer prior messages as if they are waiting for a reply. Your sole job is to execute the task below and return a focused result for that task using your tools.

Task:
Implement a bounded accounting correctness fix in the active worktree. You are the sole writer. Preserve all pre-existing uncommitted user changes; inspect `git diff` before editing and do not revert or overwrite unrelated dashboard/multi-currency work. Do not commit.

User-approved semantics:
- Every movement between accounts owned by the user must be excluded from standard income, expenses, savings, cashflow, category totals, budgets, and reports.
- This includes `funds_movement`, `cc_payment`, `loan_payment`, and `investment_contribution` transaction kinds.
- Loan interest/fees remain true expenses only when represented separately as ordinary transactions.
- Investment contributions may remain visible in dedicated investment-flow reporting, but never in income/expense/savings.
- Period net savings remains income minus expenses and must not be forced to equal net worth.
- Dashboard current net-worth headline must use the same current BalanceSheet total as the Assets/Liabilities card, while the chart/trend may continue using the historical series.

Known evidence:
- `Transaction::TRANSFER_KINDS = %w[funds_movement cc_payment loan_payment investment_contribution]`.
- `Transaction::BUDGET_EXCLUDED_KINDS` currently excludes only funds_movement, one_time, cc_payment.
- IncomeStatement::Totals/FamilyStats/CategoryStats special-case investment_contribution as expense.
- ReportsController and dashboard drilldown use BUDGET_EXCLUDED_KINDS, so a canonical constant change should propagate, but verify behavior.
- The local DB audit found current assets 9,679,856.8712; liabilities 226,290.63; net worth 9,453,566.2412; historical series current currently matches. Earlier screenshot drift can recur because `_net_worth_chart.html.erb` renders `series.trend.current` instead of `balance_sheet.net_worth`.
- Existing tests explicitly encode the opposite semantics for loan payments and investment contributions; update them intentionally.

Required implementation:
1. Define one canonical analytics exclusion set in `app/models/transaction.rb` that includes every `TRANSFER_KINDS` member plus `one_time`. Prefer keeping `BUDGET_EXCLUDED_KINDS` as the shared public constant to minimize duplicated query changes.
2. Simplify `app/models/income_statement/totals.rb`, `family_stats.rb`, and `category_stats.rb` so excluded investment contributions are not specially classified or absolutized as expenses. Non-excluded transactions classify solely by sign. Preserve current multi-currency changes.
3. Ensure ReportsController summary, trends, breakdown, flat export, and monthly export exclude all transfer kinds consistently. Avoid unrelated trade/report refactors unless a failing regression test proves necessary.
4. Ensure dashboard cashflow/outflows/category drilldown and budgets inherit the same semantics.
5. Change the current dashboard net-worth headline in `app/views/pages/dashboard/_net_worth_chart.html.erb` to render the current `BalanceSheet#net_worth` in the selected display currency, but retain historical series/trend for chart/change display. Preserve period selector and display-currency changes.
6. Add/update focused regression tests in existing test files. Prove all transfer kinds are excluded from income/expense totals and reports; prove net-worth headline equals current assets minus liabilities rather than a divergent series value. Keep tests focused.

Strict TDD evidence required:
- RED: first add/update focused tests and run them to show failure under current code.
- GREEN: implement minimal code and rerun focused tests.
- REFACTOR: remove obsolete investment-contribution branches and rerun.
- TRIANGULATE: cover at least ordinary funds movement, cc payment, loan payment, and investment contribution.

Validation commands to run:
- `bin/rails test test/models/income_statement_test.rb`
- `bin/rails test test/controllers/reports_controller_test.rb`
- `bin/rails test test/controllers/pages_controller_test.rb`
- `bin/rails test test/models/balance_sheet_test.rb`
Run a narrower test selection first for RED if useful, then all four focused files at GREEN.

Do not mutate local finance data; that is a separate parent-owned step after code is proven. Do not change generated CSVs.

Return a handoff with changed files, exact RED/GREEN commands and outcomes, implementation summary, any test failures, residual risks, and confirmation that no commit was made.

Skill resolution: none from `.atl/skill-registry.md` for this accounting domain. If important discoveries/decisions/bug fixes are made, save them to Engram with project `sure` before returning.

## Acceptance Contract
Acceptance level: checked
Completion is not accepted from prose alone. End with a structured acceptance report.

Criteria:
- criterion-1: Implement the requested change without widening scope
- criterion-2: Return evidence sufficient for an independent acceptance review

Required evidence: changed-files, tests-added, commands-run, residual-risks, no-staged-files, validation-output

Review gate: required by reviewer.

Finish with a fenced JSON block tagged `acceptance-report` in this shape:
Use empty arrays when no items apply; array fields contain strings unless object entries are shown.
`criteriaSatisfied[].status` must be exactly one of: satisfied, not-satisfied, not-applicable.
`commandsRun[].result` must be exactly one of: passed, failed, not-run.
`manualNotes` and `notes` are optional strings; an empty string means no note and does not satisfy `manual-notes` evidence.
```acceptance-report
{
  "criteriaSatisfied": [
    {
      "id": "criterion-1",
      "status": "satisfied",
      "evidence": "specific proof"
    },
    {
      "id": "criterion-2",
      "status": "satisfied",
      "evidence": "specific proof"
    }
  ],
  "changedFiles": [
    "src/file.ts"
  ],
  "testsAddedOrUpdated": [
    "test/file.test.ts"
  ],
  "commandsRun": [
    {
      "command": "command",
      "result": "passed",
      "summary": "short result"
    }
  ],
  "validationOutput": [
    "validation output or concise summary"
  ],
  "residualRisks": [
    "none"
  ],
  "noStagedFiles": true,
  "diffSummary": "short description of the diff",
  "reviewFindings": [
    "blocker: file.ts:12 - issue found, or no blockers"
  ],
  "manualNotes": "anything else the parent should know"
}
```