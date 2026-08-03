# Plan de corrección: ahorro, navegación mensual e inversiones

Estado: **plan, sin implementar**. No se commitea ni se mutan datos hasta aprobación.

## Resumen ejecutivo

Tres problemas reportados, tres causas distintas, tres changes acotados y testeables:

1. **Ahorro neto COP 6,7 M en lugar de ~9,45 M de patrimonio**: no es un bug de suma. Es que el reporte “Año en curso” arranca el 1 de enero y enero tiene COP −1,26 M de movimientos reales. Además, por contabilidad, **ahorro del período (flujo) no es igual a patrimonio (stock)**: ni siquiera feb–ago (COP 8,03 M) iguala COP 9,45 M, porque el patrimonio incluye saldo inicial más market/FX/valuación/transferencias excluidas.
2. **Desglose mensual sin navegación**: el filtro “Mensual” por defecto abre el mes calendario actual (ago 1–31) el 2 de agosto, por eso no se puede ver julio. No hay controles mes anterior/siguiente.
3. **Inversiones COP 5,7 M vs tabla solo cripto**: el total es correcto (Inversión + Cripto), pero la tabla solo lista `top_holdings`; IBKR y ARQ son 100 % cash sin holdings, por eso “faltan” COP ~5,24 M.

## Decisiones de producto requeridas (bloqueantes)

> Estas decisiones no se pueden inferir del código. Hay que confirmarlas antes de implementar.

| # | Decisión | Opciones |
|---|----------|----------|
| D1 | ¿El reporte por defecto debe arrancar el 1 de enero o “desde el inicio de mis datos / febrero”? | (a) Mantener YTD calendario (= 1 ene). (b) Default a “desde inicio de datos” o a febrero. (c) Dejar YTD pero agregar vista de conciliación. |
| D2 | ¿Los COP −1,26 M de enero son reales y se mantienen, o son datos a excluir/abrir-balance? | La auditoría muestra movimientos reales de Rappi Card en enero (Didi, 4x1000, Pago PSE). Confirmar si deben quedarse o marcarse como saldo de apertura. |
| D3 | Para Mensual, ¿se permite navegar al mes actual parcial o solo meses cerrados? | (a) Default último mes cerrado (jul), Next deshabilitado hacia futuro. (b) Default mes actual, pero con navegación libre hasta el actual. |
| D4 | ¿Refunds y Personal Transfers deben contar como ingreso, o Refunds debe netear contra gastos? | Hoy cualquier `standard` con monto negativo es ingreso. Refunds como ingreso infla ambos lados. |
| D5 | ¿El total de Inversiones debe reconciliarse visualmente con cash + holdings + delta, o solo agregamos una fila de cash? | Ver Change C3. |

## Cambios propuestos (sin implementar)

### Change C1 — Conciliación de ahorro vs patrimonio

**Meta:** que el usuario entienda por qué flujo (ingresos − gastos) ≠ patrimonio, y si decide arrancar desde febrero, que el período por defecto lo refleje.

**Origen (evidencia):**
- `app/controllers/reports_controller.rb:227-235` → YTD = 1 ene.
- `app/controllers/reports_controller.rb:267-271` → `net_savings = income - expenses` (flujo).
- `app/models/balance_sheet.rb:38-39` → `net_worth = assets - liabilities` (stock).
- Auditoría: YTD net 6,773,133.83; Feb-ago net 8,034,929.53; enero net −1,261,795.70; patrimonio actual 9,453,566.24; serie primer valor 3,075,131.99.

**Pasos:**
1. Decidir D1/D2 con el usuario.
2. Si se elige “desde inicio de datos”: cambiar default_start_date de `:ytd` a la fecha del primer entry/aluación de la familia (o 1 de febrero), manteniendo YTD como opción explícita.
3. Agregar panel/modelo de **conciliación** en Reports (no reemplazar el card actual):
   - Patrimonio inicial (al inicio del período).
   - Patrimonio final.
   - Δ patrimonio.
   - Ahorro del período (ingresos − gastos).
   - Residuo = Δ patrimonio − ahorro − transferencias excluidas, explicado como market/FX/valuación/apertura.
4. Desacoplar visualmente: el card “Ahorro neto” dice flujo; el card “Patrimonio” dice stock. Etiquetas claras.

**Bug secundario a corregir en el mismo change:** el desglose de actividad (`build_transactions_breakdown`) y el summary (`IncomeStatement`) usan dos cálculos distintos (el desglose incluye trades, el summary no). Por eso en el screenshot income summary 28,382,636.09 ≠ income breakdown 28,372,240.90 (delta 10,395.19). Unificar la fuente o los filtros/classification de trades.

**Tests:**
- `test/controllers/reports_controller_test.rb`: YTD arranca en la fecha esperada; summary totals == breakdown totals para el mismo scope; panel de conciliación renderiza los 5 componentes.
- `test/models/income_statement_test.rb` (ya pasó): transferencias excluidas.

**Riesgo:** medio. Toca semántica central y puede cambiar números que el usuario ya conoce. Requiere decisión de D1/D2.

### Change C2 — Navegación mensual en Reports

**Meta:** poder mover mes a mes y ver el mes recién terminado.

**Origen (evidencia):**
- `app/controllers/reports_controller.rb:229-230, 246-247` → Mensual default = mes calendario actual.
- `app/views/reports/index.html.erb:31-61` → solo tabs de período, sin anterior/siguiente.
- `app/controllers/reports_controller.rb:259-264` → previous-period usa duración, no mes calendario (jul vs 31 may–30 jun en vez de 1–30 jun).
- `app/models/period.rb:31-41` ya tiene `current_month`/`last_month`.

**Pasos:**
1. Decidir D3 (mes actual parcial vs solo cerrados).
2. En `ReportsController`: para `period_type=monthly` sin fechas explícitas, default al último mes cerrado (o mes actual según D3). Honorar `start_date`/`end_date` si vienen en params.
3. Agregar controles anterior/siguiente en `app/views/reports/index.html.erb` solo para Monthly, con URLs bookmarkable (`?period_type=monthly&start_date=...&end_date=...`).
4. Deshabilitar Next cuando se llegue al mes actual/cerrado máximo; clampar del lado servidor URLs futuras manipuladas.
5. Corregir `build_previous_period` para Monthly: usar mes calendario anterior (1 al último día), no duración equivalente.
6. Localizaciones nuevas en `config/locales/views/reports/*.yml` (previous_month, next_month, current_month, aria).

**Tests (`test/controllers/reports_controller_test.rb`):**
- Congelar fecha a 2 ago 2026: `GET /reports?period_type=monthly` renderiza jul 1–31 (si D3=cerrados) o ago con navegación habilitada (si D3=parcial).
- Bookmark de junio explícito renderiza junio.
- Next deshabilitado/ausente hacia septiembre.
- Previous-period de julio compara contra 1–30 jun, no 31 may–30 jun.
- Custom sigue mostrando date inputs y sin controles mensuales.
- Print/export conservan el mes seleccionado.

**Riesgo:** bajo-medio. UX visible; no toca finanzas centrales.

### Change C3 — Reconciliación de inversiones en dashboard

**Meta:** que el total de Inversiones se explique: holdings + cash + delta.

**Origen (evidencia):**
- `app/models/investment_statement.rb:41-45` → `portfolio_value` = suma de `account.balance` de Investment+Cripto (= 5,719,248.08). **Correcto.**
- `app/views/pages/dashboard/_investment_summary.html.erb:32, 69` → tabla solo `top_holdings(limit: 5)` = solo BTC (473,532.85).
- Auditoría: IBKR 653 USD cash 0 holdings; ARQ 1019.85 USD cash 0 holdings; Binance 151.40 USD con holding BTC 151.04 + cash 0.36. → Cash total 5,245,715.23; holdings 473,532.85; faltan ~5,245,715 en la tabla.
- `app/models/holding.rb:37-41` → `weight` es local a la cuenta, no al portfolio. Por eso BTC muestra ~99,8 %.

**Pasos:**
1. Agregar presenter de reconciliación en `InvestmentStatement`:
   - `holdings_value` (ya existe: 473,532.85).
   - `cash_balance` (ya existe: 5,245,715.23).
   - `unreconciled_delta` = portfolio_value − holdings_value − cash_balance (debería ser ~0; si no, visible).
   - Por cuenta: balance convertido, cash convertido, holdings sum convertidos, delta.
2. En `_investment_summary.html.erb`:
   - Mantener el total como `portfolio_value_money`.
   - Agregar un mini-desglose: `Inversión (cuentas)`, `Cripto (cuentas)`, `Holdings mostrados`, `Cash / sin listing`, `Delta sin reconciliar`.
   - O bien agregar filas de cash por cuenta en la tabla, con peso calculado contra el total del portfolio (no `Holding#weight`).
3. No cambiar `Holding#weight` (correcto para la vista de cuenta). Solo no reusarlo en el dashboard.
4. Localizaciones en `config/locales/views/pages/*.yml`.

**Tests nuevos (`test/models/investment_statement_test.rb` — no existe):**
- `portfolio_value` == suma de balances Investment+Cripto convertidos.
- `holdings_value` == solo holdings actuales.
- `cash_balance` == suma de `account.cash_balance`.
- `holdings_value + cash_balance + delta == portfolio_value`.
- Conversión multi-moneda aplicada.
- Solo el holding más reciente por security/currency/divisa.

**Tests de vista:** dashboard con cuenta Investment cash-only y cuenta Cripto con holding → total combinado, fila BTC con valor convertido, fila cash visible, pesos contra el total.

**Riesgo:** bajo. Solo presentación; no cambia saldos ni agrupaciones del balance sheet.

## Limpieza de datos posible (post-decisión, por separado)

Solo si D2 confirma que enero es espurio:
- Auditar los ~N entries de enero por cuenta (la auditoría ya listó los de Rappi Card).
- Decidir: excluir (`entries.excluded = true`) o marcar como saldo de apertura con `OpeningBalanceManager`.
- Para losrows de “Transferencia entre cuentas” que todavía sean `standard` después de imports futuros: el fix de código ya los excluye por `kind`, pero CSV imports no asignan `kind`; considerar agregar post-import transfer matching o un campo de import para `kind`. **Esto es un change futuro separado, no parte de C1–C3.**

## Orden sugerido

1. Confirmar D1–D5.
2. C2 (navegación mensual) — más aislado, menos riesgo.
3. C3 (inversiones) — presentación pura.
4. C1 (conciliación + unificación summary/breakdown + decisión de período default) — el más sensible.

Cada change: RED → GREEN → REFACTOR con tests enfocados, luego `bin/rails test` completo (suite ya verde: 2,755 runs, 11,796 assertions).

## Carga de revisión

Media. C1 toca semántica financiera central; C2 y C3 son UI/navegación. Ninguno debería generar >400 líneas si se mantienen acotados.

## Archivos previstos

- `app/controllers/reports_controller.rb` (C1, C2)
- `app/views/reports/index.html.erb` (C2)
- `app/views/reports/_summary_dashboard.html.erb` (C1)
- `app/views/reports/_trends_insights.html.erb` (C2, opcional)
- `app/helpers/reports_helper.rb` (C2, opcional)
- `app/models/investment_statement.rb` (C3)
- `app/views/pages/dashboard/_investment_summary.html.erb` (C3)
- `config/locales/views/reports/*.yml`, `config/locales/views/pages/*.yml`
- `test/controllers/reports_controller_test.rb`, `test/models/investment_statement_test.rb`

## No incluye este plan

- Commit ni push.
- Mutar datos de enero sin decisión D2.
- Cambiar agrupaciones del balance sheet (Inversión/Cripto separados sigue igual).
- Reabrir la línea de review cerrada del change anterior.