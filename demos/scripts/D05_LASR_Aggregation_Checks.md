# D5 – Source vs LASR and Aggregation Checks

**Module:** 4 — Data Validation for VA | **Duration:** 12 min | **Prepared assets:** Section 05 of `QMM_VA_demo_programs.sas`, LASR table loaded

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Validate that the LASR table is a faithful copy of the mart, then reproduce three VA report objects manually and compare. Expose the weighted-average vs average-of-averages defect in a calculated item.

---

## Steps (say / do)

1. Run **PROC IMSTAT TABLEINFO / COLUMNINFO** on `LASRLIB.FACT_TRX`:
   - Confirm: row count matches mart, load timestamp is recent, all expected columns present.
2. Run **`%recon` stage `MART_TO_LASR`**: all checks PASS. Point out this is the same macro from D2 — reused, not rewritten.
3. Reproduce **three VA objects manually** in SAS:
   - **KPI tile** (`COUNT DISTINCT TRX_ID`): run PROC SQL, note value.
   - **Bar chart by CATEGORY** (`SUM AMOUNT`): run PROC SQL GROUP BY CATEGORY.
   - **Crosstab with subtotals** (`SUM AMOUNT by ORG_ID × CATEGORY`): run PROC MEANS with TYPES / CLASSDATA.
4. Export object data from the VA report (right-click → Export data). Import into SAS.
5. Run **PROC COMPARE** between the VA export and the SAS-computed output.
6. Focus on the **calculated item** 'Average completion rate':
   - VA uses average-of-organisation-averages.
   - Correct business definition: weighted average (sum of completions / sum of transactions).
   - Show the numerical difference. Raise as a defect.

---

## Expected Finding

LASR table reconciles cleanly to the mart. The KPI, bar chart, and crosstab match the SAS-computed values. The average-of-averages calculated item **differs** from the weighted business definition — this is the planted defect.

---

## Evidence to Capture

- [ ] PROC IMSTAT output (row count, load time)
- [ ] `%recon MART_TO_LASR` — all PASS
- [ ] Expected vs actual for each of the 3 objects
- [ ] Defect record for the average-of-averages issue

---

## Fallback (environment unavailable)

Show saved SAS output and VA screenshots from the dry run.

---

## SAS Code

```sas
/* ============================================================
   Section 05 — LASR vs Source Aggregation Checks
   ============================================================ */

/* -- Step 1: PROC IMSTAT table info -------------------------- */
proc imstat data=LASRLIB.FACT_TRX;
  tableinfo;
  columninfo;
run;

/* -- Step 2: Reconcile MART to LASR -------------------------- */
%recon(
  src     = MART.FACT_TRX,
  tgt     = LASRLIB.FACT_TRX,
  key     = TRX_ID,
  measure = AMOUNT,
  by      = ORG_ID,
  tol     = 0.01,
  stage   = MART_TO_LASR
);

/* -- Step 3a: KPI tile — distinct TRX count ------------------ */
title "KPI: Distinct active transactions";
proc sql;
  select count(distinct TRX_ID) as kpi_value
  from LASRLIB.FACT_TRX where STATUS='A';
quit; title;

/* -- Step 3b: Bar chart — sum amount by category ------------- */
title "Bar chart: Sum of Amount by Category";
proc sql;
  select CATEGORY, sum(AMOUNT) as total_amount format=comma20.2
  from LASRLIB.FACT_TRX
  group by CATEGORY order by total_amount desc;
quit; title;

/* -- Step 3c: Crosstab with subtotals — ORG × CATEGORY ------- */
title "Crosstab: Sum of Amount by Org and Category";
proc means data=LASRLIB.FACT_TRX sum nway noprint;
  class ORG_ID CATEGORY;
  var AMOUNT;
  types ORG_ID ORG_ID*CATEGORY;
  output out=work.crosstab sum=AMOUNT;
run;
proc print data=work.crosstab noobs; run; title;

/* -- Step 4: Weighted avg vs average of averages ------------- */
/* Correct (weighted): total completions / total transactions   */
proc sql;
  select sum(COMPLETED) / count(*) * 100
         as weighted_avg_pct format=8.2
         label="Weighted Completion Rate %"
  from LASRLIB.FACT_TRX;

  /* VA calculated item: average of per-org averages (incorrect) */
  select mean(org_avg) as avg_of_avgs format=8.2
         label="Avg-of-Avgs (VA calculated item)"
  from (
    select ORG_ID, mean(COMPLETED) * 100 as org_avg
    from LASRLIB.FACT_TRX group by ORG_ID
  );
quit;

/* %va_recon macro — reusable LASR vs source validation */
%macro va_recon(lasrlib=, lasrtbl=, srclib=, srctbl=,
                measure=, groupby=, tol=0.0001);
  proc sql;
    create table work.src_agg as
      select &groupby, count(*) as n, sum(&measure) as total
      from &srclib..&srctbl group by &groupby order by &groupby;
    create table work.lasr_agg as
      select &groupby, count(*) as n, sum(&measure) as total
      from &lasrlib..&lasrtbl group by &groupby order by &groupby;
  quit;
  proc compare base=work.src_agg compare=work.lasr_agg
               criterion=&tol noprint; run;
  %let rc = &sysinfo;
  data work._va_recon_res;
    length test $60 status $4 detail $200;
    test   = "VA recon &lasrtbl by &groupby";
    ts     = datetime(); format ts datetime20.;
    status = ifc(&rc=0,'PASS','FAIL');
    detail = "SYSINFO=&rc";
  run;
  proc append base=CTL.DQ_TEST_RESULTS data=work._va_recon_res force; run;
%mend va_recon;

%va_recon(lasrlib=LASRLIB, lasrtbl=FACT_TRX,
          srclib=MART,     srctbl=FACT_TRX,
          measure=AMOUNT,  groupby=ORG_ID);
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D5.1 | PROC IMSTAT TABLEINFO/COLUMNINFO runs on LASRLIB.FACT_TRX | Row count and load time shown |
| D5.2 | `%recon MART_TO_LASR` runs with acceptable runtime | All PASS; runtime recorded (pre-run if > 60 s) |
| D5.3 | Expected crosstab subtotals (PROC MEANS) match VA crosstab | Values identical |
| D5.4 | Export object data from VA works; PROC COMPARE vs SAS result | No differences except planted average |
| D5.5 | Weighted average vs average of averages differ visibly | Difference large enough to notice on screen |

---

[← Back to README](../../README.md)
