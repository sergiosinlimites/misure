# Reports month navigation diagnosis

## Scope/tool notes

- CodeGraph was attempted first but unavailable (`codegraph binary was not found`), so I used read/grep/find fallback only.
- Read-only only: no edits, no mutation commands, no tests run.
- Engram save tools were not available in this subagent toolset, so I could not save discoveries to project `sure`.

## Screenshot observation

`/tmp/pi-clipboard-72d73cf0-ce6a-46f5-9fc1-43c73251c706.png` shows the Spanish Reports UI with custom date inputs visible (`Desde 02/07/2026` to `Hasta 02/08/2026`) and monthly breakdown rows for `Jul 2026` and `Aug 2026 (actual)`. The screenshot itself appears to be a custom/date-range state, not direct proof of the Monthly tab default; the Monthly default behavior is evidenced in code.

## Current UX behavior

- Reports defaults to `period_type: :monthly` when no period type is provided:
  - `app/controllers/reports_controller.rb:93`
  - also export path: `app/controllers/reports_controller.rb:33`
- Monthly default date range is the newly-started/current calendar month:
  - start: `Date.current.beginning_of_month` at `app/controllers/reports_controller.rb:229-230`
  - end: `Date.current.end_of_month` at `app/controllers/reports_controller.rb:246-247`
  - This means on Aug 2, Monthly shows Aug 1–Aug 31, including future days in the display period.
- The Monthly tab always links to `reports_path(period_type: :monthly)` and drops explicit dates:
  - `app/views/reports/index.html.erb:35-37`
- There are no previous/next month controls in the Reports header; period tabs only exist at:
  - `app/views/reports/index.html.erb:31-61`
- Custom range is the only mode with visible date inputs:
  - conditional: `app/views/reports/index.html.erb:67-68`
  - form: `app/views/reports/index.html.erb:69-70`
  - fields: `app/views/reports/index.html.erb:74-83`
  - auto-submit for date fields uses `change`: `app/javascript/controllers/auto_submit_form_controller.js:58-64`
- Explicit `start_date`/`end_date` params are honored for all period types, not just custom:
  - `app/controllers/reports_controller.rb:94-95`
  - parser: `app/controllers/reports_controller.rb:218-224`
- Invalid dates fall back to defaults; reversed dates are swapped:
  - invalid parse -> nil: `app/controllers/reports_controller.rb:218-224`
  - swap + flash: `app/controllers/reports_controller.rb:204-209`

## Data/period relationships

- `ReportsController` includes `Periodable`, but Reports’ own setup overwrites period state:
  - include: `app/controllers/reports_controller.rb:2`
  - `Periodable#set_period` reads `params[:period]` / user default: `app/controllers/concerns/periodable.rb:10-22`
  - Reports then uses `params[:period_type]`, `@start_date`, `@end_date`: `app/controllers/reports_controller.rb:92-102`
- `Period` already has current/last month concepts:
  - current month period ends at `Date.current`, not end-of-month: `app/models/period.rb:31-35`
  - last month period: `app/models/period.rb:37-41`
  - family custom-month-aware helpers: `app/models/period.rb:130-143`
- Family custom month start exists:
  - validation: `app/models/family.rb:50`
  - custom month methods: `app/models/family.rb:68-90`
  - Reports currently ignores this in monthly defaults and monthly breakdown generation.

## Monthly breakdown generation

- Trends/monthly breakdown is generated from `@start_date.beginning_of_month` through `@end_date.end_of_month`:
  - `app/controllers/reports_controller.rb:316-319`
- Each month is queried separately; month end is clipped to `@end_date`:
  - `app/controllers/reports_controller.rb:321-326`
- Current month is labelled by comparing month/year to `Date.current`:
  - `app/controllers/reports_controller.rb:332-333`
  - rendered with `(current)`: `app/views/reports/_trends_insights.html.erb:26-29`
- Export monthly breakdown uses similar month iteration:
  - `app/controllers/reports_controller.rb:648-654`

## Previous-period logic issue

Current previous-period comparison is duration-based, not calendar-month-based:

- `duration = (@end_date - @start_date).to_i`
- `previous_end = @start_date - 1.day`
- `previous_start = previous_end - duration.days`
- Evidence: `app/controllers/reports_controller.rb:259-264`

For monthly navigation, this can compare a selected calendar month to a non-calendar prior range when month lengths differ. Example: Jul 1–Jul 31 compares to May 31–Jun 30, not Jun 1–Jun 30.

## URL/bookmark/export behavior

- Print link preserves selected `period_type`, `start_date`, `end_date`:
  - `app/views/reports/index.html.erb:21`
- Transaction export/GSheets preserve date and sort params:
  - base params: `app/views/reports/_transactions_breakdown.html.erb:6-12`
  - CSV: `app/views/reports/_transactions_breakdown.html.erb:17`
  - Google Sheets: `app/views/reports/_transactions_breakdown.html.erb:22`
- Sort links preserve period/date params via `amount_sort_params`:
  - `app/views/reports/_transactions_breakdown.html.erb:43-50`
  - `app/views/reports/_breakdown_table.html.erb:24`

## Localization

Likely needs new report index keys in all files under:

- `config/locales/views/reports/*.yml`

Current useful existing keys:

- period labels: `config/locales/views/reports/en.yml:11-16`, `es.yml:11-16`
- showing period: `en.yml:20`, `es.yml:20`
- current label: `en.yml:52`, `es.yml:52`
- previous/next currently only exist under transaction pagination, not month navigation:
  - `en.yml:115-116`
  - `es.yml:115-116`

Do not reuse transaction pagination labels for month navigation unless acceptable; better add explicit `previous_month`, `next_month`, `current_month`, disabled aria labels.

## Recommended UX design

Minimal, bookmarkable design:

1. For `period_type=monthly` with no explicit dates, default to the most recently completed calendar month.
   - On Aug 2, default should be Jul 1–Jul 31.
2. Add previous/next month controls in the Reports page header near the period display, only for Monthly.
   - Previous: selected month - 1 month.
   - Next: selected month + 1 month.
3. Use explicit query params in controls:
   - `/reports?period_type=monthly&start_date=2026-07-01&end_date=2026-07-31`
   - This makes selected months bookmarkable/shareable.
4. Disable future navigation.
   - Recommended max: current calendar month if partial-current inspection is still desired.
   - If product wants completed months only, max should be last completed month. This is the main unresolved product choice.
5. If current partial month is reachable, label it clearly as current/partial.
6. Keep Custom Range behavior unchanged.
   - Custom keeps date inputs and auto-submit.
   - Monthly month navigation should not show custom date inputs.
7. Fix monthly previous-period comparison to use previous calendar month/custom fiscal month, not same-duration range.
8. Preserve explicit monthly URL dates over defaults.
9. Clamp or normalize crafted future monthly URLs server-side, not only via disabled UI.

## Likely files

- `app/controllers/reports_controller.rb`
  - monthly default range
  - monthly navigation period params
  - previous-period logic
  - optional future clamp
- `app/views/reports/index.html.erb`
  - render month controls
  - monthly tab default link
  - period display
- `app/helpers/reports_helper.rb`
  - possible helper home for month-nav labels/params/classes
- `config/locales/views/reports/*.yml`
  - navigation labels and aria text
- `test/controllers/reports_controller_test.rb`
  - focused regression/acceptance coverage
- Possibly `app/models/period.rb` / `Periodable`
  - only if choosing to reuse existing `Period.last_month_for/current_month_for` and respect custom month starts.

## Focused acceptance tests

Add to `test/controllers/reports_controller_test.rb`:

1. Freeze date to Aug 2, 2026.
   - `GET /reports?period_type=monthly`
   - assert period display shows Jul 1, 2026 to Jul 31, 2026.
   - assert it does not default to Aug 1–Aug 31.
2. Explicit monthly bookmark:
   - `GET /reports?period_type=monthly&start_date=2026-06-01&end_date=2026-06-30`
   - assert June period display and Monthly tab selected.
3. Month controls:
   - selected July 2026 shows Previous link to June 2026 and Next link to August 2026, if current partial is allowed.
   - selected current August 2026 disables/removes Next-to-September.
4. Crafted future URL:
   - on Aug 2, request September monthly.
   - assert normalized/clamped behavior and no September report display.
5. Previous-period comparison:
   - selected July 2026 should compare against Jun 1–Jun 30, not May 31–Jun 30.
6. Custom unaffected:
   - `period_type=custom` still renders date fields and no monthly previous/next controls.
7. Export/print preserve selected month:
   - selected July monthly print/export links include `start_date=2026-07-01&end_date=2026-07-31`.
8. Edge dates:
   - January default should select previous December.
   - March after February should handle 28/29-day months correctly.
   - Optional: custom `family.month_start_day` if Reports should respect fiscal months.

## Remaining uncertainty

- Product choice: should users be able to navigate to the current partial month, or should Monthly Reports be completed-months only?
- Existing `Periodable`/`Period.last_month_for` supports family custom month starts, but Reports currently bypasses it. Need decide whether Reports Monthly should respect `family.month_start_day`.
- Screenshot state appears custom-range, not Monthly tab state; code confirms the reported Monthly default behavior.