# Task for gentle-ai-worker

You are a delegated subagent running from a fork of the parent session. Treat the inherited conversation as reference-only context, not a live thread to continue. Do not continue or answer prior messages as if they are waiting for a reply. Your sole job is to execute the task below and return a focused result for that task using your tools.

Task:
Implement Change C2: monthly report navigation in the active worktree. You are the sole writer. Do not commit. Preserve all pre-existing uncommitted user changes; inspect `git diff` scope before editing and do not revert unrelated dashboard/multi-currency/transfer work.

User decision: Monthly Reports should default to the CURRENT PARTIAL month (keep existing default behavior), but add previous/next month navigation controls so the user can move month by month. Allow viewing the current partial month. Disable/clamp any navigation into the FUTURE beyond the current calendar month.

Current behavior (already in repo, dirty worktree):
- `app/controllers/reports_controller.rb:92-102` reads `period_type` and explicit `start_date`/`end_date` params.
- `default_start_date` (`:227-235`) and `default_end_date` (`:247-253`) set Monthly to `Date.current.beginning_of_month`..`Date.current.end_of_month`.
- `build_previous_period` (`:259-264`) computes previous period by duration, NOT by calendar month. For Monthly it must compare against the previous calendar month (1..last day), not same-duration range.
- `app/views/reports/index.html.erb:31-61` renders period tabs only, no prev/next controls. Custom date inputs only show when `@period_type == :custom` (`:67-83`).
- Period display at `:86-90`.
- `app/models/period.rb:31-41` already has `current_month`/`last_month` concepts (current month ends at Date.current).

Required implementation:
1. In `ReportsController`:
   - Keep Monthly default = current partial month (beginning_of_month..Date.current).
   - Honor explicit `start_date`/`end_date` for monthly (already done).
   - Add a server-side clamp: if monthly params produce an end_date after Date.current.end_of_month, normalize to current month. Do not allow future months.
   - Fix `build_previous_period` so that WHEN `@period_type == :monthly`, the previous period is the previous calendar month (first day to last day of that month), regardless of current month being partial. Keep existing duration-based logic for other period types.
2. In `app/views/reports/index.html.erb`:
   - For Monthly only, render previous/next month navigation controls near the period display.
   - Use bookmarkable query params: `?period_type=monthly&start_date=YYYY-MM-DD&end_date=YYYY-MM-DD` computed from the selected month.
   - Previous = selected month - 1 calendar month (full month start..end).
   - Next = selected month + 1 calendar month (full month start..end), but DISABLE the Next control when the next month starts after the current calendar month (i.e., cannot go beyond current month). Use a disabled link/button, not just missing.
   - Do NOT show these controls for Custom or other period types.
3. Add a small helper method (in `app/helpers/reports_helper.rb` or the controller) to compute prev/next month date pairs and a "next disabled" flag, to keep the view clean.
4. Add localizations in `config/locales/views/reports/en.yml` and `es.yml`:
   - `previous_month`, `next_month`, `current_month` (label/aria), e.g. "Previous month" / "Mes anterior", "Next month" / "Mes siguiente".
5. Tests in `test/controllers/reports_controller_test.rb`:
   - Freeze date to Aug 2, 2026 (use `travel_to`): `GET /reports?period_type=monthly` renders Aug 1..Aug 2 current partial month (existing default still works).
   - Selected June via explicit params (`start_date=2026-06-01&end_date=2026-06-30`): renders June; Previous link points to May; Next link points to July and is enabled.
   - Selected August (current partial): Previous link points to July; Next link is DISABLED (cannot go to September).
   - Crafted future URL (`start_date=2026-09-01&end_date=2026-09-30` on Aug 2): server clamps to current month (Aug) rather than showing September.
   - Previous-period for selected July 2026 compares against Jun 1..Jun 30 (assert `@previous_period` start/end or a summary value consistent with June, not May 31..Jun 30).
   - Custom period still renders date inputs and NO monthly prev/next controls.

Strict TDD:
- RED: add the tests first, run `DB_HOST=127.0.0.1 DB_PORT=5433 POSTGRES_USER=sure_user POSTGRES_PASSWORD=sure_password POSTGRES_DB=sure_test bin/rails test test/controllers/reports_controller_test.rb` and show failures.
- GREEN: implement minimal code, rerun, show pass.
- REFACTOR: extract helper, rerun.

Do not touch investment code, balance sheet, or income statement semantics. Do not change CSV generation. Do not commit. Return changed files, RED/GREEN command outcomes, residual risks, and confirm no commit.

Skill resolution: none. Save significant discoveries to Engram project `sure` if available.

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