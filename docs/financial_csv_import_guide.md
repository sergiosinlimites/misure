# Guia para generar CSV financieros mensuales

Esta guia define como convertir extractos y capturas de cuentas personales a un unico CSV mensual importable en Sure.

El objetivo es que el importador reconozca cuentas y categorias sin remapeos manuales innecesarios. Si una categoria no existe en Sure y el movimiento necesita una categoria propia, se debe crear de forma intencional usando un nombre estable.

## Archivo final

Generar un unico archivo por mes con todos los movimientos de todas las cuentas.

Nombre recomendado:

```text
temporal/<mes>/movimientos_<mes>_sure.csv
```

Ejemplo:

```text
temporal/mayo/movimientos_mayo_sure.csv
```

Columnas obligatorias, en este orden exacto:

```csv
date,amount,name,currency,category,tags,account,notes
```

Reglas de formato:

- `date`: usar formato ISO `YYYY-MM-DD`.
- `amount`: ingresos positivos y gastos negativos, con punto decimal y dos decimales.
- `name`: nombre limpio del comercio, persona o concepto.
- `currency`: usar `COP` para Lulo, Nequi y Rappi Card.
- `category`: debe coincidir exactamente con una categoria existente en Sure o con una categoria nueva aprobada en esta guia.
- `tags`: dejar vacio salvo que el usuario pida tags.
- `account`: debe coincidir exactamente con el nombre de cuenta en Sure.
- `notes`: usar para aclarar transferencias entre cuentas, fuente del extracto, nombre enmascarado o contexto ambiguo.

## Cuentas existentes

Usar estos nombres exactos en la columna `account`:

- `Lulo`
- `Nequi`
- `Rappi Card`
- `IBKR`

No usar alias antiguos como `Lulo Bank`, `TC Rappi Davivienda` o `RappiCard`, porque obligan a remapear cuentas durante la importacion.

## Categorias existentes en Sure

Sure tiene categorias base historicas y categorias detalladas nuevas en espanol. Para CSV nuevos, preferir siempre la categoria mas especifica disponible. Las categorias base siguen existiendo para historico, ingresos, impuestos, pagos de deuda y casos ambiguos.

Categorias base que siguen siendo validas:

- `Income`
- `Taxes`
- `Pago de deuda`
- `Transferencia entre cuentas`
- `Cash Withdrawals`
- `Personal Transfers`
- `Refunds`

Categorias detalladas creadas:

- `Comida y bebidas`: `Bar, cafetería`, `Restaurante, comida rápida`, `Comestibles`
- `Compras`: `Droguería, farmacia`, `Tiempo libre`, `Papelería, herramientas`, `Regalos, alegrías`, `Electrónica, accesorios`, `Mascotas, animales`, `Hogar, jardín`, `Niños`, `Salud y belleza`, `Joyería, accesorios`, `Ropa y calzado`
- `Vivienda`: `Seguro de propiedad`, `Mantenimiento, reparaciones`, `Servicios`, `Energía, servicios`, `Hipoteca`, `Alquiler`
- `Transporte`: `Viajes de negocios`, `Larga distancia`, `Taxi`, `Transporte público`
- `Vida y entretenimiento`: `Lotería, juegos de azar`, `Alcohol, tabaco`, `Caridad, regalos`, `Vacaciones, viajes, hoteles`, `TV, Streaming`, `Libros, audio, suscripciones`, `Educación, desarrollo`, `Pasatiempos`, `Eventos importantes`, `Cultura, eventos deportivos`, `Deporte activo, fitness`, `Bienestar, belleza`, `Atención médica, doctor`
- `Comunicación, PC`: `Servicios postales`, `Software, aplicaciones, juegos`, `Internet`, `Telefonía, móvil`
- `Inversiones`: `Colecciones`, `Ahorros`, `Inversiones financieras`, `Vehículos, bienes muebles`, `Bienes raíces`

## Categorias nuevas permitidas

Crear una categoria nueva solo si ninguna categoria existente describe bien el movimiento. Estas categorias nuevas quedan aprobadas para futuros CSV:

- `Cash Withdrawals`: retiros en cajero o retiros sin tarjeta cuando no exista una cuenta de efectivo para modelarlos como transferencia.
- `Personal Transfers`: transferencias a personas cuando no se conoce el uso real del dinero.
- `Refunds`: devoluciones, ajustes, cashback y reembolsos genericos cuando no se puedan asociar a la categoria original del gasto.

Si aparece un tipo de gasto nuevo y recurrente, agregarlo a esta seccion antes de usarlo en el CSV y crear la categoria en Sure.

## Mapeo de categorias antiguas a Sure

No volver a usar categorias antiguas o demasiado genericas si existe una categoria detallada. Usar este mapeo:

| Categoria antigua en CSV | Categoria correcta en Sure |
| --- | --- |
| `Cafeteria` | `Bar, cafetería` |
| `Compras` | `Compras`, salvo que haya un comercio mas especifico |
| `Compras online` | `Compras`, salvo ropa/software/electronica identificable |
| `Domicilios` | `Restaurante, comida rápida` |
| `Educacion` | `Educación, desarrollo` |
| `Entretenimiento` | `Vida y entretenimiento` o una subcategoria especifica |
| `Hogar` | `Hogar, jardín` |
| `Impuestos` | `Taxes` |
| `Intereses` | `Income` |
| `Pago de deuda` | `Pago de deuda` |
| `Reembolso` | `Refunds` |
| `Restaurantes` | `Restaurante, comida rápida` |
| `Retiro de efectivo` | `Cash Withdrawals` |
| `Ropa` | `Ropa y calzado` |
| `Salario` | `Income` |
| `Salud` | `Atención médica, doctor` |
| `Supermercado` | `Comestibles` |
| `Suscripciones` | `Software, aplicaciones, juegos`, `TV, Streaming` o `Libros, audio, suscripciones` segun el servicio |
| `Telecomunicaciones` | `Telefonía, móvil` |
| `Tienda` | `Comestibles` si es tienda de barrio/mercado; si no, `Compras` |
| `Transferencia` | `Personal Transfers` |
| `Transferencia entre cuentas` | `Transferencia entre cuentas` |
| `Transferencia recibida` | `Income`, salvo que sea devolucion o transferencia entre cuentas |
| `Transporte` | `Taxi`, `Transporte público`, `Larga distancia` o `Transporte` segun el caso |

## Reglas por cuenta

### Lulo

- `Abono intereses mes anterior`: `Income`.
- `Abono cashback t. debito mes anterior`: `Refunds`.
- `Deposito ACH - Salario`: `Income`.
- `Pago PSE Banco Davivienda`: `Pago de deuda` cuando coincide con pago de Rappi Card.
- `Pago PSE Bancolombia` hacia Nequi: `Transferencia entre cuentas` y nota `Recarga Nequi PSE`.
- `Pago PSE Dolarapp`, `Pago PSE DollarApp`, `Dollar App`: `Inversiones financieras` si se esta enviando dinero a USD para despues fondear IBKR; si es solo movimiento entre cuentas propias sin destino de inversion, usar `Transferencia entre cuentas`.
- `Pago PSE Movistar` o `Movistar`: `Telefonía, móvil`.
- `Claro Colombia`: `Telefonía, móvil`.
- `Compra presencial nacional`: clasificar segun contexto si se conoce. Si el extracto no da comercio y no hay otra fuente, usar `Compras`.
- `Transferencia Bre-B`: usar `Transferencia entre cuentas` solo si existe el movimiento espejo en otra cuenta propia. Si no, usar `Personal Transfers`.

### Nequi

- `Recarga Nequi PSE` o `Recarga desde Bancolombia`: `Transferencia entre cuentas` si viene desde Lulo, Bancolombia propia u otra cuenta propia.
- `Pago de intereses`: `Income`.
- `Retiro cajero`: `Cash Withdrawals`.
- `Pago QR Bre-B`: clasificar segun comercio/persona si se conoce; si no se conoce, usar `Compras`.
- `ENVIO BRE-B` a nombre enmascarado: `Personal Transfers` salvo que haya evidencia de que es compra recurrente o tienda.
- Transferencias recibidas de personas: usar `Income` solo si realmente es ingreso. Si parece devolucion de dinero, usar `Refunds`. Si es movimiento entre cuentas propias, usar `Transferencia entre cuentas`.

### Rappi Card

- Los consumos de tarjeta deben ir negativos.
- Los pagos de tarjeta deben ir positivos y con categoria `Pago de deuda`.
- `DLO*DIDI`, `DLO Didi`, `Didi`: `Taxi`.
- `RAPPI` cuando es domicilio/comida: `Restaurante, comida rápida`.
- `DiDi CO Food`: `Restaurante, comida rápida`.
- `DLO*GOOGLE CHATGPT`, `ChatGPT`, `ChatGPT Plus`: `Software, aplicaciones, juegos`.
- `4 X 1000 SALDO FAVOR`, `4x1000 GMF`: `Taxes`.
- `TIENDA D1`, `D1`, `Tiendas Ara`: `Comestibles`.
- `OXXO Americas`: `Comestibles`.
- `YouTube Premium`: `TV, Streaming`.
- `Busuu`: `Educación, desarrollo`.

### IBKR

- Cuenta tipo brokerage en USD.
- Mientras no existan inversiones compradas, el dinero debe vivir como efectivo disponible (`cash_balance`) y no como holding.
- El saldo inicial es `650 USD`, asociado a la transferencia de `2,350,000 COP` hecha desde Lulo en abril de 2026.
- Nuevos envios hacia DollarApp/Dolarapp para luego fondear IBKR deben categorizarse como `Inversiones financieras`.
- Si aparece un extracto o captura de DollarApp, puede tratarse como cuenta puente en USD hacia IBKR. No duplicar el dinero si ya se registro como saldo inicial o cash en IBKR.
- Si el extracto de IBKR muestra una entrada de cash en USD, registrarla en `IBKR` como ingreso positivo solo cuando sea un movimiento nuevo no representado por balance inicial o transferencia previa.

## Base de conocimiento de personas y comercios

Usar estos nombres normalizados y categorias cuando aparezcan de nuevo.

| Patron o nombre en extracto | Nombre normalizado | Categoria |
| --- | --- | --- |
| `Jose Omar Guerrero`, `Jose Omar Guerrero Rivera` | `Jose Omar Guerrero Rivera` | `Comestibles` |
| `Miguel Angel Guzman`, `Miguel Angel Guzman Parra` | `Miguel Angel Guzman Parra` | `Comestibles` |
| `Pedro Ivan Ballen` | `Pedro Ivan Ballen` | `Comestibles` |
| `Yenny Jhoana`, `Yenny Jhoana Acosta` | `Yenny Jhoana Acosta` | `Comestibles` |
| `Didi`, `DLO*DIDI`, `DLO Didi` | `Didi` | `Taxi` |
| `Rappi` | `Rappi` | `Restaurante, comida rápida` |
| `DiDi Food`, `DiDi CO Food` | `DiDi Food` | `Restaurante, comida rápida` |
| `D1`, `TIENDA D1 CENTRAL AMER` | `D1` | `Comestibles` |
| `Tiendas Ara` | `Tiendas Ara` | `Comestibles` |
| `OXXO Americas` | `OXXO Americas` | `Comestibles` |
| `ChatGPT`, `ChatGPT Plus`, `DLO*GOOGLE CHATGPT` | `ChatGPT Plus` | `Software, aplicaciones, juegos` |
| `YouTube Premium` | `YouTube Premium` | `TV, Streaming` |
| `Busuu` | `Busuu` | `Educación, desarrollo` |
| `Claro Colombia` | `Claro Colombia` | `Telefonía, móvil` |
| `Movistar`, `Pago PSE Movistar Breb` | `Movistar` | `Telefonía, móvil` |
| `Compensar EPS` | `Compensar EPS` | `Atención médica, doctor` |
| `Universidad Nacional de Colombia`, `Pago QR Universidad` | `Universidad Nacional de Colombia` | `Educación, desarrollo` |
| `Amazon` | `Amazon` | `Compras` |
| `Shein Colombia` | `Shein Colombia` | `Ropa y calzado` |
| `Tommy Hilfiger Outlet` | `Tommy Hilfiger Outlet` | `Ropa y calzado` |
| `Dollar City` | `Dollar City` | `Hogar, jardín` |
| `Tebex.org` | `Tebex.org` | `Software, aplicaciones, juegos` |
| `Cine Colombia` | `Cine Colombia` | `Cultura, eventos deportivos` |
| `Sandwich Qbano` | `Sandwich Qbano` | `Restaurante, comida rápida` |
| `Candies and Cookies` | `Candies and Cookies` | `Restaurante, comida rápida` |
| `Justo Colombia`, `Justo Colombia S.A.S.` | `Justo Colombia` | `Comestibles` |
| `Mercado Pago` | `Mercado Pago` | `Compras` |
| `Novaventa` | `Novaventa` | `Compras` |
| `Amorir` | `Amorir` | `Compras` |

Personas que actualmente no tienen proposito claro y deben ir a `Personal Transfers` salvo nueva evidencia:

- `Angel Yesid Vasquez`
- `Cristian Hernan Florez Rojas`
- `Giorgi Pachano`
- `Guillermo Gallego`, salvo cuando el movimiento diga claramente `Pago QR Bre-B`; en ese caso puede ser `Compras`
- `Gustavo Garcia`
- `Harold Mauricio`
- `Ingrid Marcela Ochoa`
- `Jhokayra Teresa`
- `Jhonatan Alexander`
- `Juan Esteban Hernandez Alvarez`
- `Juan Manuel Beltran`
- `Juan Sebastian Corredor`
- `Julian Camilo Herrera`
- `Kevin Chester Rodriguez Castano`
- `Laura Yineth Cruz Arias`
- `Lina Yurany Ardila Riveros`
- `Lucy Yenireth Gutierrez Rozo`
- `Luis Antonio Falcon`
- `Luz Alais Ortegon`
- `Marco Antonio Velasco`
- `Maritza Gutierrez`
- `Mercy Johana Sandoval Gomez`
- `Miguel Angel Ortiz Mejia`
- `Nicolas Plata Molano`
- `Nikole Daniela Quiroz`, `Nikole Daniela Quiroz Raigoso`
- `Oscar Damian Roa`
- `Oscar Jhondairo Siabato`
- `Sebastian Felipe`
- `Selena Luna Lopez`
- `Trifon Edison Navarro`
- `William Alfonso Avilan`
- `Yesid Olaya`
- `Yury Marcela Luengas`

## Transferencias entre cuentas propias

Una transferencia entre cuentas propias debe registrarse con categoria `Transferencia entre cuentas` en ambos lados cuando ambos movimientos aparecen en extractos del mes.

Reglas:

- Mantener los dos movimientos: salida negativa en la cuenta origen y entrada positiva en la cuenta destino.
- Usar el mismo monto absoluto y fechas cercanas.
- En `notes`, indicar la contraparte: `Hacia Nequi`, `Desde Lulo`, `Pago desde Lulo`, etc.
- No usar `Income` para recargas propias; una recarga propia no es ingreso real.
- No usar `Personal Transfers` si se puede identificar el movimiento espejo en otra cuenta propia.

Ejemplos:

```csv
2026-04-22,-100000.00,Pago PSE Bancolombia,COP,Transferencia entre cuentas,,Lulo,Hacia Nequi
2026-04-22,100000.00,Recarga Nequi PSE,COP,Transferencia entre cuentas,,Nequi,Desde Lulo
```

Pago de tarjeta de credito:

```csv
2026-04-01,-382292.39,Pago PSE Banco Davivienda,COP,Pago de deuda,,Lulo,Pago Rappi Card
2026-04-01,382292.39,Pago PSE,COP,Pago de deuda,,Rappi Card,Pago desde Lulo
```

## Reglas automaticas en Sure

Se crearon reglas activas con prefijo `CSV auto:` para asignar categorias por nombre de transaccion cuando el patron ya es claro. Las reglas usan `transaction_name contains` salvo casos exactos como `Didi` y `Rappi`, para evitar que `DiDi Food` se clasifique como taxi.

Patrones cubiertos:

- Comestibles: `Jose Omar Guerrero`, `Pedro Ivan Ballen`, `Yenny Jhoana`, `Miguel Angel Guzman`, `D1`, `Tiendas Ara`, `OXXO Americas`, `Justo Colombia`
- Taxi: `Didi`, `DLO*DIDI`, `DLO Didi`
- Restaurante, comida rápida: `DiDi Food`, `DiDi CO Food`, `Rappi`, `Sandwich Qbano`, `Candies and Cookies`
- Software, aplicaciones, juegos: `ChatGPT`, `Tebex`
- TV, Streaming: `YouTube Premium`
- Educación, desarrollo: `Busuu`, `Universidad`
- Telefonía, móvil: `Claro Colombia`, `Movistar`
- Atención médica, doctor: `Compensar EPS`
- Cultura, eventos deportivos: `Cine Colombia`
- Ropa y calzado: `Shein`, `Tommy Hilfiger`
- Compras: `Amazon`, `Mercado Pago`, `Novaventa`, `Amorir`
- Hogar, jardín: `Dollar City`
- Inversiones financieras: `Dolarapp`, `DollarApp`, `Dollar App`, `DOLLARAPP`
- Taxes: `4x1000`, `4 X 1000`
- Income: `intereses`, `Salario`
- Cash Withdrawals: `Retiro cajero`, `Retiro sin tarjeta`
- Transferencia entre cuentas: `Recarga Nequi PSE`

## Flujo recomendado

1. Desbloquear PDFs con la contrasena provista y guardar copia sin contrasena en la carpeta del mes.
2. Extraer todos los movimientos y excluir fechas que ya fueron importadas en meses anteriores.
3. Normalizar nombres de cuentas a `Lulo`, `Nequi` y `Rappi Card`.
4. Buscar cada `name` en la base de conocimiento de esta guia.
5. Si el nombre no esta en la base, asignar una categoria existente en Sure segun significado real.
6. Si ninguna categoria existente cubre el caso, agregar una categoria nueva aprobada en la seccion "Categorias nuevas permitidas".
7. Detectar pares de transferencias entre cuentas propias antes de finalizar categorias.
8. Exportar un unico CSV mensual.
9. Validar que el CSV sea parseable y que los totales por cuenta cuadren contra los extractos.

Comando de validacion recomendado:

```bash
ruby -rcsv -rbigdecimal -e 'rows=CSV.read(ARGV[0], headers: true); puts "rows=#{rows.size}"; rows.group_by { |r| r["account"] }.each { |account, rs| sum=rs.sum { |r| BigDecimal(r["amount"]) }; puts "#{account}: #{sum.to_s("F")}" }' temporal/<mes>/movimientos_<mes>_sure.csv
```

## Regla de mantenimiento

Cada vez que se procese un mes nuevo:

- Agregar personas o comercios recurrentes a la base de conocimiento.
- Agregar categorias nuevas solo cuando sean necesarias y estables.
- No cambiar nombres historicos de categorias sin revisar como aparecen en Sure.
- Si la plataforma ya tiene una categoria adecuada, usarla exactamente como aparece en Sure.
