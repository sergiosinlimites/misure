# Plan: Dashboard, inversiones y multi-moneda

Fecha: 2026-06-19

## Contexto

Se quieren hacer cuatro mejoras principales en la app:

1. Agregar en el dashboard el periodo `60D` y un rango personalizado.
2. En pantalla completa, permitir hacer click en categorías de ingresos o egresos para ver el detalle de transacciones en un panel lateral, sin tener que entrar a Informes.
3. Entender y mejorar cómo se comportan las cuentas de inversión cuando se compran acciones a una fecha y precio determinados.
4. Permitir visualizar, registrar y valorar datos en distintas monedas — COP, USD, EUR, etc. — usando TRM/tasas cuando corresponda y tasas manuales cuando la operación real lo requiera.

---

## 1. Periodos `60D` y rango personalizado en dashboard

### Estado actual

- Los periodos están centralizados en `app/models/period.rb`.
- El dashboard usa `Periodable`, que hoy resuelve principalmente periodos por key.
- Los selectores del dashboard usan `Period.as_options`.
- Ya existe `Period.custom(start_date:, end_date:)`, pero no está expuesto de forma completa en el dashboard.

### Plan

1. Agregar `last_60_days` a `Period::PERIODS`:
   - `label_short: "60D"`
   - `label: "Last 60 Days"`
   - `comparison_label: "vs. last 60 days"`
2. Extender `Periodable#set_period` para soportar:
   - `period=last_60_days`
   - `period=custom&start_date=YYYY-MM-DD&end_date=YYYY-MM-DD`
3. Crear o reutilizar un partial de selector de periodo para no duplicar lógica entre:
   - Flujo de caja
   - Salidas
   - Patrimonio neto
   - Resumen/actividad de inversiones
4. Para `Custom`, mostrar campos `Desde` y `Hasta` y recargar el dashboard con esos parámetros.
5. Agregar tests en `test/models/period_test.rb` y/o tests de controller para validar el parseo del rango custom.

### Criterios de aceptación

- El selector muestra `60D`.
- Al seleccionar `60D`, todos los widgets del dashboard usan el mismo rango.
- Al seleccionar rango personalizado, el dashboard respeta `start_date` y `end_date`.
- Si las fechas son inválidas, el dashboard cae a un periodo seguro, por ejemplo `30D`.

---

## 2. Panel lateral de detalle al hacer click en categoría en fullscreen

### Estado actual

- El Sankey del dashboard se renderiza con `app/javascript/controllers/sankey_chart_controller.js`.
- La data del Sankey se arma en `PagesController#build_cashflow_sankey_data`.
- Los nodos del Sankey tienen nombre, valor, porcentaje y color, pero no suficiente metadata para consultar transacciones.
- El listado de “Salidas” sí permite ir a Transacciones filtradas, pero redirige fuera del dashboard.

### Plan

1. Enriquecer los nodos del Sankey con metadata:
   - `category_id`
   - `category_name`
   - `classification`: `income` o `expense`
   - `clickable`
2. Modificar `sankey_chart_controller.js` para detectar clicks en nodos clickeables.
3. En el modal fullscreen, cambiar el layout a dos columnas:
   - izquierda: Sankey grande
   - derecha: panel lateral de detalle
4. Crear endpoint interno, por ejemplo:
   - `GET /dashboard/category_transactions`
5. El endpoint debe recibir:
   - `category_id`
   - `classification`
   - `start_date`
   - `end_date`
6. El endpoint devuelve un partial con:
   - nombre de la categoría
   - total
   - cantidad de transacciones
   - lista de registros específicos
   - fecha
   - cuenta
   - comercio/merchant si existe
   - monto
   - link para abrir el drawer de la transacción
7. Si se hace click en una categoría padre, incluir sus subcategorías.
8. Soportar tanto ingresos como egresos.

### Criterios de aceptación

- En fullscreen, hacer click en una categoría muestra el detalle al costado.
- No se navega fuera del dashboard.
- El detalle respeta periodo y tipo: ingreso/egreso.
- El usuario solo ve transacciones de cuentas accesibles.
- Las transacciones siguen pudiendo abrirse en drawer.

---

## 3. Estado actual de inversiones y portafolio

### Cómo funciona hoy

La app ya tiene una base de portafolio:

- Las compras/ventas se registran como `Trade`.
- Cada trade guarda:
  - cantidad (`qty`)
  - precio (`price`)
  - moneda (`currency`)
  - security/ticker
  - fecha vía `Entry#date`
- Los holdings se materializan diariamente desde trades y precios.
- El costo promedio se calcula con compras históricas.
- `Holding#trend` compara:
  - valor actual del holding
  - contra `qty * avg_cost`
- La vista de holdings ya muestra:
  - activo/ticker
  - peso
  - costo promedio
  - valor actual
  - retorno en dinero y porcentaje
- El dashboard muestra un resumen de inversiones con top holdings.

### Respuesta funcional

Si se compra una acción en una fecha determinada a un precio determinado, la app puede mostrar cuánto ha subido o bajado si existen:

1. Trade de compra con cantidad y precio.
2. Security/ticker resoluble.
3. Precio actual o histórico disponible.
4. Costo base calculado o definido manualmente.

### Limitaciones detectadas

1. Si el ticker es manual/offline o no hay proveedor de precios, el retorno puede no aparecer.
2. Hay conversiones que usan `fallback_rate: 1`, lo que puede ocultar tasas faltantes.
3. `InvestmentStatement#current_holdings` filtra por `family.currency`, lo que puede esconder holdings cuando hay inversiones en USD/EUR y la familia está en COP.
4. El dashboard muestra solo un resumen/top holdings, no una vista completa tipo portafolio consolidado.

### Plan de mejora

1. Revisar `InvestmentStatement#current_holdings` para no depender rígidamente de `family.currency`.
2. Mostrar holdings en moneda nativa y equivalente en moneda de visualización.
3. Agregar una vista de portafolio más completa en dashboard o sección de inversiones:
   - ticker
   - cantidad
   - precio promedio
   - precio actual
   - valor actual
   - ganancia/pérdida no realizada
   - % de retorno
   - moneda nativa
   - equivalente en moneda seleccionada
4. Agregar avisos cuando falte precio o tasa de cambio.

---

## 4. Multi-moneda, TRM y tasas manuales

### Estado actual

- `Family#currency` funciona como moneda base familiar.
- `Account#currency` existe para moneda nativa de la cuenta.
- `Entry#currency`, `Trade#currency` y `Holding#currency` también existen.
- `Money#exchange_to` usa `ExchangeRate.find_or_fetch_rate`.
- `ExchangeRate` tiene soporte para proveedor externo y cache.
- Varios cálculos convierten todo hacia `family.currency`.
- Algunas conversiones usan `fallback_rate: 1`, lo cual no es seguro para multi-moneda real.

### Principios de diseño

Separar claramente:

1. **Moneda base familiar**: por defecto COP hoy, posible EUR en el futuro.
2. **Moneda nativa de cuenta**: COP, USD, EUR, etc.
3. **Moneda del registro**: cada gasto, ingreso, trade o transferencia puede tener su propia moneda.
4. **Moneda de visualización**: la moneda en la que se quiere ver dashboard/reportes/portafolio.
5. **Tasa real de operación**: tasa efectiva usada al comprar/vender divisas o mover dinero entre monedas.
6. **Tasa de valoración**: TRM/proveedor usada para reportar equivalencias cuando no hay una tasa real de operación.

### Plan técnico

1. Agregar selector de moneda de visualización:
   - COP
   - USD
   - EUR
   - otras monedas soportadas
2. Persistir preferencia por usuario o sesión.
3. Refactorizar cálculos para aceptar `target_currency`, no solo `family.currency`:
   - `IncomeStatement`
   - `BalanceSheet`
   - `InvestmentStatement`
   - series de patrimonio
   - widgets del dashboard
4. Mantener valores nativos visibles cuando sea importante:
   - ejemplo: `1.000 USD · equivalente 4.100.000 COP`
5. Mejorar transferencias entre monedas:
   - monto origen
   - moneda origen
   - monto destino
   - moneda destino
   - tasa implícita/manual
6. Guardar la tasa real usada para transferencias FX o compra/venta de divisas.
7. Usar TRM/proveedor solo para valoración/reporting cuando no exista una tasa real de operación.
8. Eliminar o reducir `fallback_rate: 1` en cálculos financieros donde pueda generar números falsos.
9. Mostrar advertencias cuando falte una tasa:
   - ejemplo: `Falta tasa USD → COP para 2026-05-10`.
10. Revisar el flujo de trades para permitir registrar precio/fee/amount en la moneda correcta sin forzar todo a la moneda de la cuenta o familia.

### Criterios de aceptación

- Se pueden crear cuentas COP, USD y EUR.
- Se pueden registrar transacciones e inversiones en distintas monedas.
- El dashboard puede verse en COP, USD o EUR.
- Las conversiones usan tasas históricas por fecha cuando corresponda.
- La compra/venta de divisas permite tasa manual real.
- El portafolio muestra moneda nativa y equivalente cuando aplica.
- La app no usa silenciosamente tasa `1` para conversiones entre monedas distintas sin advertirlo.

---

## Orden recomendado de implementación

### Fase 1: Dashboard periodos

- Agregar `60D`.
- Agregar rango personalizado.
- Tests de `Period` y `Periodable`.

### Fase 2: Detalle en fullscreen

- Metadata en nodos Sankey.
- Click en categoría.
- Endpoint de detalle.
- Panel lateral con transacciones.
- Tests de permisos/filtros.

### Fase 3: Portafolio de inversiones

- Corregir comportamiento multi-moneda de holdings.
- Mejorar dashboard de inversiones.
- Mostrar faltantes de precio/costo/tasa.

### Fase 4: Moneda de visualización

- Selector de moneda.
- `target_currency` en consultas y modelos de resumen.
- Dashboard/reportes convertibles.

### Fase 5: Compra/venta de divisas y tasas manuales

- Mejorar transferencias entre monedas.
- Guardar tasa real usada.
- Distinguir tasa de operación vs tasa de valoración.

### Fase 6: Limpieza de conversiones inseguras

- Auditar `fallback_rate: 1`.
- Reemplazar con errores controlados, warnings o tasas explícitas.
- Tests de conversión y casos sin tasa.

---

## Archivos relevantes iniciales

- `app/models/period.rb`
- `app/controllers/concerns/periodable.rb`
- `app/controllers/pages_controller.rb`
- `app/views/pages/dashboard/_cashflow_sankey.html.erb`
- `app/views/pages/dashboard/_outflows_donut.html.erb`
- `app/views/pages/dashboard/_investment_summary.html.erb`
- `app/javascript/controllers/sankey_chart_controller.js`
- `app/javascript/controllers/donut_chart_controller.js`
- `app/models/investment_statement.rb`
- `app/models/holding.rb`
- `app/models/holding/forward_calculator.rb`
- `app/models/holding/reverse_calculator.rb`
- `app/models/holding/portfolio_cache.rb`
- `app/models/trade.rb`
- `app/models/trade/create_form.rb`
- `app/models/exchange_rate.rb`
- `app/models/exchange_rate/provided.rb`
- `lib/money.rb`
- `app/models/balance_sheet/account_totals.rb`
- `app/models/transfer/creator.rb`

---

## Riesgos / puntos a cuidar

1. Multi-moneda puede afectar patrimonio, informes, presupuestos, transferencias e inversiones al mismo tiempo.
2. Cambiar `family.currency` como moneda base puede invalidar supuestos existentes.
3. Las tasas históricas deben respetar la fecha de cada registro.
4. En inversiones, el costo base debe distinguir precio en moneda nativa vs precio convertido.
5. Las conversiones con `fallback_rate: 1` pueden producir reportes incorrectos si no se reemplazan cuidadosamente.
6. Los endpoints del detalle de dashboard deben respetar permisos de cuentas compartidas.
