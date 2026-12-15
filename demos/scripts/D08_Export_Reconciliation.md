# D8 – Export Reconciliation

**Module:** 7 — Export & Integration Testing | **Duration:** 8 min | **Prepared assets:** Section 08 of `QMM_VA_demo_programs.sas`, exports folder

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Validate that an Excel export matches the on-screen values, detect a restricted column in the export, and show how User B's export reveals a row-level security leak (linking forward to D10).

---

## Steps (say / do)

1. As the **facilitator account**: apply the South filter, export the crosstab table to Excel. Save as `TC042_userB.xlsx` in the exports folder.
2. Export the full page to **PDF**. Check: title present, filters visible in subtitle, totals legible.
3. Run **section 08** of the demo program:
   - `PROC IMPORT` reads `TC042_userB.xlsx`
   - `PROC CONTENTS` shows column list — point out the restricted column (internal identifier) appearing in the export
   - `PROC COMPARE` compares export totals to the expected South totals computed from LASR
4. **Repeat the export as User B** (private browser window). Compare the row count with User A's export:
   - User B sees South + East (planted group defect) — the Excel file contains more rows than South only
   - This is a data leakage finding. Record it and note it will be fully explained in D10.

---

## Expected Finding

The detail table export contains a **restricted column** (internal identifier). For User B, the totals include a second organisation (East), confirming the row-level security leak visible in the export.

---

## Evidence to Capture

- [ ] Export files named by test case: `TC042_userB.xlsx`, `TC042_facilitator.pdf`
- [ ] PROC COMPARE output (facilitator export vs expected South totals)
- [ ] PROC CONTENTS output (restricted column visible)
- [ ] Row count comparison: facilitator vs User B exports

---

## Fallback (environment unavailable)

Use prepared export files from the dry run.

---

## SAS Code

```sas
/* ============================================================
   Section 08 — Export Reconciliation
   Adapt &root to your environment path.
   ============================================================ */
%let root = D:\Workshop\sas_qmm_etl_bi_testing;
%let export_file = &root\exports\TC042_userB.xlsx;

/* -- Import the Excel export --------------------------------- */
proc import datafile="&export_file"
  out=work.va_export
  dbms=xlsx replace;
  getnames=yes;
run;

/* -- PROC CONTENTS: check for restricted column -------------- */
title "Export column list — check for restricted columns";
proc contents data=work.va_export varnum; run;
title;

/* -- Expected South totals from LASR ------------------------- */
proc sql;
  create table work.expected_south as
    select f.CATEGORY,
           sum(f.AMOUNT) as total_amount,
           count(*)      as row_count
    from LASRLIB.FACT_TRX f
    join MART.ORGANISATIONS o on f.ORG_ID = o.ORG_ID
    where o.REGION = 'South'
    group by f.CATEGORY
    order by f.CATEGORY;
quit;

/* -- PROC COMPARE: export vs expected ------------------------ */
/* Note: VA exports column labels, not names — adapt as needed  */
title "Export vs Expected South totals";
proc compare base=work.expected_south
             compare=work.va_export
             criterion=0.01 noprint;
  id CATEGORY;
run;
%put NOTE: SYSINFO=&sysinfo (0=identical, >0=differences);
title;

/* -- Row count comparison ------------------------------------ */
proc sql noprint;
  select count(*) into :export_n from work.va_export;
  select count(*) into :expected_n from work.expected_south;
quit;
%put NOTE: Export rows = &export_n  Expected (South only) = &expected_n;
%if &export_n > &expected_n %then
  %put WARN: Export contains more rows than South only — possible RLS leak.;

/* Python equivalent (for reference — run outside SAS)
import pandas as pd, numpy as np

export   = pd.read_excel(r"&export_file", sheet_name=0)
export.columns = [c.strip().lower() for c in export.columns]
by_cat = export.groupby("category", as_index=False)["amount"].sum()

expected = sas.sd2df("work.expected_south")[["category","total_amount"]]
chk = by_cat.merge(expected, on="category")
chk["ok"] = np.isclose(chk.amount, chk.total_amount, atol=0.01)
print(chk)
assert chk.ok.all(), "Export totals do not match LASR South totals"
*/
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D8.1 | Export data to Excel and PDF available for facilitator account | Options visible in VA |
| D8.2 | Export saved as `&root/exports/TC042_userB.xlsx` reachable from SAS server | Path accessible |
| D8.3 | PROC IMPORT reads the file; PROC COMPARE runs with ID matching | Column names adapted for VA labels |
| D8.4 | Restricted column appears in the export (planted) | Visible in PROC CONTENTS |
| D8.5 | PDF export shows title, filters and totals legibly | PASS |

---

[← Back to README](../../README.md)
