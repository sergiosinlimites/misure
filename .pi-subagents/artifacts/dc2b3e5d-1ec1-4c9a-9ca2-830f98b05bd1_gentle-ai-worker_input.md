# Task for gentle-ai-worker

Repair only the audited local development finance records that are semantically own-account transfers but still have `kind = standard`. Do not edit repository files. Do not commit.

User explicitly requested this data correction. The prior read-only audit found exactly 9 matching rows in family `d2336d0a-6b15-43c1-8f48-0a427199ab37`, all under category `Transferencia entre cuentas`. Their exact transaction IDs are:
- f98b7728-7ab9-491c-9f16-b569b1831e25
- 49bdbb12-f664-4866-9e38-6a6cc7a72177
- 14745456-ec6a-42f9-8821-9de0f3ef9d77
- 89dc3254-7cd1-4fae-b1d7-dd8406a8f0a3
- 05693894-9012-4ea1-9c5b-e57503643590
- be439d1b-56a5-443d-82af-516c893350857
- 201c32a2-a995-4225-9b8c-9db350857522
- c029557f-4722-4214-9a6e-21557916637b
- b2b27e5a-547b-476e-83f9-aaeb359c3d25

Run exactly this command from repository root:

bin/rails runner - <<'RUBY'
require "json"
family = Family.find("d2336d0a-6b15-43c1-8f48-0a427199ab37")
expected_ids = %w[
  f98b7728-7ab9-491c-9f16-b569b1831e25
  49bdbb12-f664-4866-9e38-6a6cc7a72177
  14745456-ec6a-42f9-8821-9de0f3ef9d77
  89dc3254-7cd1-4fae-b1d7-dd8406a8f0a3
  05693894-9012-4ea1-9c5b-e57503643590
  be439d1b-56a5-443d-82af-516c893350857
  201c32a2-a995-4225-9b8c-9db350857522
  c029557f-4722-4214-9a6e-21557916637b
  b2b27e5a-547b-476e-83f9-aaeb359c3d25
].sort
scope = Transaction.joins(:entry, :category)
  .joins(entry: :account)
  .where(accounts: { family_id: family.id })
  .where(categories: { name: "Transferencia entre cuentas" })
  .where(kind: "standard")
actual_ids = scope.pluck(:id).map(&:to_s).sort
abort "Precondition failed: expected #{expected_ids.inspect}, got #{actual_ids.inspect}" unless actual_ids == expected_ids
before = scope.order("entries.date", "transactions.id").pluck("transactions.id", "entries.date", "entries.name", "entries.amount", "transactions.kind")
Transaction.transaction do
  scope.includes(:entry).find_each do |transaction|
    transaction.update!(kind: "funds_movement")
    transaction.entry.touch
  end
end
after = Transaction.where(id: expected_ids).joins(:entry).order("entries.date", "transactions.id").pluck("transactions.id", "entries.date", "entries.name", "entries.amount", "transactions.kind")
remaining = Transaction.joins(:entry, :category).joins(entry: :account)
  .where(accounts: { family_id: family.id }, categories: { name: "Transferencia entre cuentas" }, kind: "standard").count
abort "Postcondition failed: #{remaining} standard transfer rows remain" unless remaining.zero?
puts JSON.pretty_generate({ updated_count: after.size, before: before, after: after, remaining_standard_transfer_rows: remaining })
RUBY

Safety constraints:
- If any precondition differs, the script aborts before mutation. Do not alter it or improvise.
- Do not create Transfer records or alter amounts/categories/accounts.
- Do not touch `Pago de deuda` or `Inversiones financieras`; the audit already showed those rows have transfer kinds.
- Return exact command outcome and postcondition evidence.

Skill resolution: none. Save the bug-fix fact to Engram with project `sure` if available.

## Acceptance Contract
Acceptance level: checked
Completion is not accepted from prose alone. End with a structured acceptance report.

Criteria:
- criterion-1: Return concrete findings with file paths and severity when applicable

Required evidence: changed-files, tests-added, commands-run, residual-risks, no-staged-files, validation-output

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