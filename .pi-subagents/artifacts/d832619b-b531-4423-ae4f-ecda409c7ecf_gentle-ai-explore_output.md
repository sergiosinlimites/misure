# Extraction check — temporal/julio

Evidence read: `docs/financial_csv_import_guide.md`, listed extracted text files, and listed screenshots. Currency assumed `COP`.

## Cross-account matches detected

| Date | Pair | Treatment |
|---|---|---|
| 2026-07-01 | Lulo `-755064.64` ↔ Rappi Card `+755064.64` | `Pago de deuda` |
| 2026-07-13 | Lulo `-504815.68` ↔ Rappi Card `+504815.68` | `Pago de deuda` |
| 2026-07-31 | Lulo `-300000.00` Pago PSE Bancolombia ↔ Nequi `+300000.00` Recarga Nequi PSE | `Transferencia entre cuentas` |
| 2026-08-01 | Lulo `-2147214.58` ↔ Rappi Card `+2147214.58` | `Pago de deuda` |

Rappi statement rows before `2026-07-01` were excluded. Rappi app screenshot rows after statement cutoff through `2026-08-02` were included.

## Ledger extraction table

| date | signed amount | normalized name | account | category suggestion | notes | source |
|---|---:|---|---|---|---|---|
| 2026-07-01 | 84.31 | Abono intereses mes anterior | Lulo | Income |  | `extracted/lulo-julio.txt` |
| 2026-07-01 | -51000.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-01 | -755064.64 | Pago PSE Banco Davivienda | Lulo | Pago de deuda | Pago Rappi Card | `extracted/lulo-julio.txt` |
| 2026-07-01 | -81000.00 | ChatGPT Plus | Rappi Card | Software, aplicaciones, juegos | Statement: `DLO*GOOGLE CHATGPT` | `extracted/rappi-junio-julio.txt` |
| 2026-07-01 | 755064.64 | Pago PSE | Rappi Card | Pago de deuda | Pago desde Lulo | `extracted/rappi-junio-julio.txt` |
| 2026-07-01 | -65500.00 | Multiplex Villacentro | Rappi Card | Cultura, eventos deportivos |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-02 | -324.00 | 4 X 1000 Saldo Favor | Rappi Card | Taxes |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-02 | -262.00 | 4 X 1000 Saldo Favor | Rappi Card | Taxes |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-04 | -19800.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-04 | 1.80 | Intereses | Nequi | Income | Screenshot says “Pago de” | `nequi-1.jpeg` |
| 2026-07-05 | -77000.00 | Justo Colombia | Lulo | Comestibles | `Pago PSE Justo Colombia Customer` | `extracted/lulo-julio.txt` |
| 2026-07-06 | -8000.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-06 | -23000.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-08 | -8930.00 | Didi | Rappi Card | Taxi |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-08 | -8700.00 | Luis Felipe Lopez | Nequi | Personal Transfers |  | `nequi-1.jpeg` |
| 2026-07-09 | -456549.68 | CROUSGCHMDENET 2741776 | Rappi Card | Compras | Unclear merchant | `extracted/rappi-junio-julio.txt` |
| 2026-07-09 | 3600.00 | Yesly Fernanda Martinez Lopez | Nequi | Refunds | Incoming person transfer; purpose unclear | `nequi-1.jpeg` |
| 2026-07-09 | -8300.00 | Jose Gilberto Pastrana Morales | Nequi | Personal Transfers |  | `nequi-1.jpeg` |
| 2026-07-09 | -1000.00 | mal** mar** dia* ari** | Nequi | Personal Transfers | Masked `ENVIO BRE-B` | `nequi-1.jpeg` |
| 2026-07-10 | 6880.70 | Abono cashback t. débito mes anterior | Lulo | Refunds |  | `extracted/lulo-julio.txt` |
| 2026-07-10 | -56400.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-10 | 990.00 | Abono cashback t. débito mes anterior | Lulo | Refunds |  | `extracted/lulo-julio.txt` |
| 2026-07-10 | -11200.00 | SUP******** GUE***** | Nequi | Compras | Pago QR Bre-B; masked name | `nequi-1.jpeg`, `nequi-2.jpeg` |
| 2026-07-11 | -116800.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-11 | -12100.00 | Didi | Rappi Card | Taxi |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-11 | -7250.00 | Didi | Rappi Card | Taxi |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-11 | -12900.00 | Didi | Rappi Card | Taxi |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-11 | -6500.00 | Didi | Rappi Card | Taxi |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-12 | -29.00 | 4 X 1000 Saldo Favor | Rappi Card | Taxes |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-12 | -26.00 | 4 X 1000 Saldo Favor | Rappi Card | Taxes |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-12 | -48.40 | 4 X 1000 Saldo Favor | Rappi Card | Taxes |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-13 | -504815.68 | Pago PSE Banco Davivienda | Lulo | Pago de deuda | Pago Rappi Card | `extracted/lulo-julio.txt` |
| 2026-07-13 | -173000.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-13 | -110000.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-13 | -19800.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-13 | -9800.00 | Didi | Rappi Card | Taxi |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-13 | -12600.00 | Didi | Rappi Card | Taxi |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-13 | -51.19 | 4 X 1000 Saldo Favor | Rappi Card | Taxes |  | `extracted/rappi-junio-julio.txt` |
| 2026-07-13 | 504815.68 | Pago PSE | Rappi Card | Pago de deuda | Pago desde Lulo | `extracted/rappi-junio-julio.txt` |
| 2026-07-13 | -1768566.52 | AliExpress | Rappi Card | Compras | 1 of 48 installments shown | `extracted/rappi-junio-julio.txt` |
| 2026-07-15 | -6500.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-16 | -14080.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-16 | -45000.00 | Cinecity | Lulo | Cultura, eventos deportivos |  | `extracted/lulo-julio.txt` |
| 2026-07-16 | -162693.70 | Studyassur | Rappi Card | Educación, desarrollo | Statement date; app screenshot shows 15 Jul 22:22; 36 installments | `extracted/rappi-junio-julio.txt`, `rappi-julio-2.jpeg` |
| 2026-07-17 | -41600.00 | Cinecity | Lulo | Cultura, eventos deportivos |  | `extracted/lulo-julio.txt` |
| 2026-07-17 | -11900.00 | Didi | Rappi Card | Taxi |  | `extracted/rappi-junio-julio.txt`, `rappi-julio-2.jpeg` |
| 2026-07-18 | -41600.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-19 | -18000.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-20 | -17300.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-20 | -97000.00 | Rappi - El Carnal - CC Eden | Rappi Card | Restaurante, comida rápida | Statement says `RAPPI`; app gives merchant detail | `extracted/rappi-junio-julio.txt`, `rappi-julio-2.jpeg` |
| 2026-07-21 | -20000.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-21 | 20000.00 | Nikole Daniela Quiroz Raigoso | Nequi | Refunds | Incoming person transfer; purpose unclear | `nequi-2.jpeg` |
| 2026-07-21 | 35000.00 | Nikole Daniela Quiroz Raigoso | Nequi | Refunds | Same-day opposite transfer exists | `nequi-2.jpeg` |
| 2026-07-21 | -35000.00 | Nikole Daniela Quiroz Raigoso | Nequi | Personal Transfers | Same-day opposite transfer exists | `nequi-2.jpeg` |
| 2026-07-22 | -8300.00 | Didier Uriel Sanchez | Nequi | Personal Transfers |  | `nequi-2.jpeg`, `nequi-3.jpeg` |
| 2026-07-23 | -97080.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-23 | -28000.00 | Jose Penagos Paez | Nequi | Personal Transfers |  | `nequi-2.jpeg`, `nequi-3.jpeg` |
| 2026-07-25 | -10000.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-25 | -56898.00 | Movistar | Lulo | Telefonía, móvil | `Pago PSE Movistar Breb` | `extracted/lulo-julio.txt` |
| 2026-07-25 | -11000.00 | Didi | Rappi Card | Taxi | Post-cutoff app row | `rappi-julio-2.jpeg` |
| 2026-07-26 | -109670.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-28 | -112500.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-29 | -8400.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-29 | -69000.00 | Compra presencial nacional | Lulo | Compras | Merchant not visible | `extracted/lulo-julio.txt` |
| 2026-07-29 | -18126.00 | Didi | Rappi Card | Taxi | Post-cutoff app row | `rappi-julio-2.jpeg` |
| 2026-07-30 | 3680000.00 | Depósito ACH | Lulo | Income | Likely salary, but description lacks “Salario” | `extracted/lulo-julio.txt` |
| 2026-07-30 | -25700.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-30 | -20000.00 | mal** mar** dia* ari** | Nequi | Personal Transfers | Date inferred from “Jueves” before Fri 31 Jul | `nequi-3.jpeg` |
| 2026-07-31 | -20000.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-31 | -50000.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-31 | -75000.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `extracted/lulo-julio.txt` |
| 2026-07-31 | -300000.00 | Transferencia Bre-B | Lulo | Personal Transfers | Same-day returned Bre-B | `extracted/lulo-julio.txt` |
| 2026-07-31 | 300000.00 | Devolución Bre-B | Lulo | Refunds | Return of same-day Bre-B | `extracted/lulo-julio.txt` |
| 2026-07-31 | -300000.00 | Transferencia Bre-B | Lulo | Personal Transfers | Same-day returned Bre-B | `extracted/lulo-julio.txt` |
| 2026-07-31 | 300000.00 | Devolución Bre-B | Lulo | Refunds | Return of same-day Bre-B | `extracted/lulo-julio.txt` |
| 2026-07-31 | -300000.00 | Pago PSE Bancolombia | Lulo | Transferencia entre cuentas | Hacia Nequi | `extracted/lulo-julio.txt`, `lulo-julio-2.jpeg` |
| 2026-07-31 | -300000.00 | Cajero | Nequi | Cash Withdrawals | Date inferred from “Viernes” = 31 Jul | `nequi-3.jpeg` |
| 2026-07-31 | 300000.00 | Recarga Nequi PSE | Nequi | Transferencia entre cuentas | Desde Lulo | `nequi-3.jpeg` |
| 2026-07-31 | -8730.00 | Didi | Rappi Card | Taxi | Post-cutoff app row | `rappi-julio-2.jpeg`, `rappi-julio-3.jpeg` |
| 2026-07-31 | -15000.00 | Didi | Rappi Card | Taxi | Post-cutoff app row | `rappi-julio-2.jpeg`, `rappi-julio-3.jpeg` |
| 2026-07-31 | -19400.00 | Didi | Rappi Card | Taxi | Pending in app | `rappi-julio-2.jpeg`, `rappi-julio-3.jpeg` |
| 2026-08-01 | -67600.00 | Transferencia Bre-B | Lulo | Personal Transfers | No own-account mirror found | `lulo-julio-2.jpeg` |
| 2026-08-01 | -2147214.58 | Pago PSE Banco Davivienda | Lulo | Pago de deuda | Pago Rappi Card | `lulo-julio-2.jpeg` |
| 2026-08-01 | 344.95 | Abono intereses mes anterior | Lulo | Income |  | `lulo-julio-2.jpeg` |
| 2026-08-01 | -21500.00 | Didi | Rappi Card | Taxi | Pending in app | `rappi-julio-3.jpeg` |
| 2026-08-01 | -13800.00 | Didi | Rappi Card | Taxi | Pending in app | `rappi-julio-3.jpeg` |
| 2026-08-01 | 2147214.58 | Pago Con PSE | Rappi Card | Pago de deuda | App displays negative; import as positive per guide | `rappi-julio-2.jpeg`, `rappi-julio-3.jpeg` |
| 2026-08-02 | -59900.00 | Rappi - KFC Alitas Plaza De Las Américas 2 | Rappi Card | Restaurante, comida rápida | Pending in app | `rappi-julio-3.jpeg` |
| 2026-08-02 | -81000.00 | ChatGPT Plus | Rappi Card | Software, aplicaciones, juegos | Pending in app | `rappi-julio-3.jpeg` |

## Uncertainties

- Lulo `Compra presencial nacional` rows do not expose merchant names; `Compras` is only a fallback.
- Nequi “Viernes”/“Jueves” dates are inferred as `2026-07-31`/`2026-07-30` from surrounding dated rows and calendar order.
- Nequi incoming person transfers are suggested as `Refunds` rather than `Income`; actual purpose is not visible.
- Rappi Card pending app rows may later settle with different posting dates, but they are visible through Aug 2 and included as requested.
- `CROUSGCHMDENET 2741776` merchant/category is unclear.
- Rappi installment purchases (`AliExpress`, `Studyassur`) are listed at full transaction amount; statement also shows monthly capital portions.
- No Engram memory tool was exposed in this read-only toolset, so no memory save was performed.