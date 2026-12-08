# Aroma Invoices Report

A GnuCOBOL batch program that loads fixed-width customer and invoice records into indexed files, matches invoices to customers by ID, and reports outstanding balances. It sorts by customer name, customer ID, and invoice ID. COBOL Report Writer prints the invoice lines, each customer's subtotal, and the grand total.

## Build and run

Use GnuCOBOL with indexed-file support and run the commands from the extracted project directory. The output file is `aroma-report.txt`.

### Windows PowerShell

```powershell
cobc -x -free -Wall -o aroma-invoices.exe src/aroma-invoices.cob
.\aroma-invoices.exe
Get-Content aroma-report.txt
```

### Linux or WSL

```sh
cobc -x -free -Wall -o aroma-invoices src/aroma-invoices.cob
./aroma-invoices
cat aroma-report.txt
```

The sample has three unpaid invoices across two customers and one paid invoice. Basil Spa has $325.50 outstanding and Cedar Wellness has $50.00 outstanding. The grand total is **$375.50**. Compare the report with `expected/aroma-report.txt`.

## Input layouts

Both inputs use plain ASCII with one record per line. Preserve the spaces at the ends of customer records.

| File | Columns | Field |
|---|---|---|
| `sample/customers.txt` | 1–6 | Customer ID |
| `sample/customers.txt` | 7–36 | Customer name, padded on the right |
| `sample/invoices.txt` | 1–8 | Invoice ID |
| `sample/invoices.txt` | 9–14 | Customer ID |
| `sample/invoices.txt` | 15–25 | Amount in cents, padded with leading zeros |
| `sample/invoices.txt` | 26 | `Y` for paid or `N` for unpaid |

For example, `00000012550` represents $125.50. Duplicate IDs, invalid records, and invoices referring to unknown customers stop the batch and return a nonzero exit code. Each run rebuilds `customers.idx` and `invoices.idx` from the input files. A successful run also replaces `aroma-report.txt`. If a run fails, use its exit code and error message to diagnose it, since the directory may still hold an earlier or partial report.

## Reference

Inspired by the Aroma Invoices Report exercise in the Limerick COBOL course. This project uses an independent implementation and fictional sample records.
