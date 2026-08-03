Final read-only audit completed.

Command run exactly as authorized:
`bin/rails runner - <<'RUBY' ... RUBY`

Observed results:

- Corrected income: `25591256.72342`
- Corrected expenses: `17556327.19`
- Corrected net savings: `8034929.53342`

Transfer exclusion proof:
- `budget_excluded_kinds`: `funds_movement`, `cc_payment`, `loan_payment`, `investment_contribution`, `one_time`
- Transfer rows found in period by transfer kind:
  - `cc_payment`: `11`
  - `funds_movement`: `40`
  - `investment_contribution`: `2`
- Observed transfer kinds are included in the exclusion set.

Internal-transfer category cleanup proof:
- `standard_transfer_category_rows_remaining`: `0`

Balance-sheet arithmetic:
- Assets: `9679856.871200304`
- Liabilities: `226290.63`
- Reported net worth: `9453566.241200304`
- Arithmetic assets - liabilities: `9453566.241200304`
- Arithmetic matches reported net worth exactly.

Why period net savings does not equal current net worth:
- Period net savings is a flow for `2026-02-01` to `2026-08-31`: `8034929.53342`.
- Current net worth is a stock value: `9453566.241200304`.
- Historical series first value is non-zero: `1565546.7375`, proving the family already had net worth at the start of the series.
- Current minus first historical value is `7888019.503700304`, not equal to period net savings, so current net worth reflects opening net worth plus balance-sheet effects/timing outside simple period income-minus-expense.

Blockers / unverified:
- No blockers observed.
- No other commands were run.