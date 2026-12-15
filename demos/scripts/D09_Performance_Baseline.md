# D9 – 10M-Row Performance Baseline

**Module:** 8 — Performance Testing | **Duration:** 12 min | **Prepared assets:** 10M-row table in LASR, timing sheet

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Establish performance baselines for the full report stack at 10M-row volume. Compare cold vs warm render times. Show the value of pre-aggregation.

---

## Steps (say / do)

1. Run **PROC IMSTAT TABLEINFO** on `LASRLIB.FACT_TRX_10M`. Show table size and LASR load time recorded in the dry run.
2. For each scenario below, perform **three runs** (use a stopwatch):
   - First run after LASR reload = **cold**
   - Two subsequent runs = **warm** (cached)

| Scenario | Run 1 | Run 2 | Run 3 | Threshold | Result |
|---|---|---|---|---|---|
| Open report (cold) | | | | < 5 s | |
| Open report (cached) | | | | < 3 s | |
| Filter: Region (4 values) | | | | < 2 s | |
| Filter: Customer (500k values) | | | | < 3 s | |
| Drill (Region → Category) | | | | < 3 s | |
| Export 1000 rows to Excel | | | | < 10 s | |

3. Compare **overview page on detail table** vs **overview page on pre-aggregated table** (`LASRLIB.FACT_TRX_AGG`). The pre-aggregated version should be markedly faster for the KPI tiles.
4. Discuss: when does it make sense to pre-aggregate? (High cardinality, stable groupings, non-interactive exploration.)
5. Discuss concurrency testing: who owns it, what tools (load generators, concurrent SAS sessions), what threshold (SLA for 50 simultaneous users).

---

## Expected Finding

Warm runs are consistently faster than cold runs. The overview page on the pre-aggregated table is **markedly faster** than on the 10M detail rows. Actual numbers depend on the environment — record, do not predict.

---

## Evidence to Capture

- [ ] Completed timing sheet (all scenarios, 3 runs each, cold and warm)
- [ ] LASR table size (PROC IMSTAT TABLEINFO)
- [ ] One recommendation per slow scenario (e.g. "pre-aggregate top-line KPIs")

---

## Fallback (environment unavailable)

Show the pre-filled timing sheet from the dry run.

---

## SAS Code

```sas
/* ============================================================
   Section 09 — Performance: 10M Row Generation and Timing
   ============================================================ */

/* -- Generate 10M row test dataset --------------------------- */
%let nrows_perf = 10000000;

data perf.big_orders;
  call streaminit(42);
  length region $5;
  do id = 1 to &nrows_perf;
    region      = scan("North South East West",
                       ceil(rand('uniform')*4));
    customer_id = ceil(rand('uniform')*500000);
    category    = scan("Electronics Clothing Food Furniture",
                       ceil(rand('uniform')*4));
    amount      = round(rand('uniform')*1000, .01);
    order_date  = '01JAN2023'd + floor(rand('uniform')*730);
    completed   = (rand('uniform') > 0.05);  /* 95% complete */
    output;
  end;
  format order_date date9.;
run;

/* -- Load to LASR and time it -------------------------------- */
options fullstimer;
%let t0 = %sysfunc(datetime());

data LASRLIB.FACT_TRX_10M;
  set perf.big_orders
    (keep=region customer_id category amount order_date completed);
run;

%let lasr_load_sec = %sysevalf(%sysfunc(datetime()) - &t0);
%put NOTE: LASR load seconds = &lasr_load_sec for &nrows_perf rows.;

/* -- PROC IMSTAT table size ---------------------------------- */
proc imstat data=LASRLIB.FACT_TRX_10M;
  tableinfo;
run;

/* -- Pre-aggregated summary table for KPI comparison --------- */
proc sql;
  create table work.agg_summary as
    select region, category,
           count(*)      as n,
           sum(amount)   as total_amount,
           mean(completed)*100 as completion_pct
    from perf.big_orders
    group by region, category;
quit;

data LASRLIB.FACT_TRX_AGG;
  set work.agg_summary;
run;

/* -- Timed query: region filter (simulates VA filter apply) -- */
%let t1 = %sysfunc(datetime());
proc sql noprint;
  select count(*), sum(amount) into :n, :tot
  from LASRLIB.FACT_TRX_10M where region = 'North';
quit;
%put NOTE: Region filter query: %sysevalf(%sysfunc(datetime())-&t1) s;

/* -- Timed query: high-cardinality filter (customer) --------- */
%let t2 = %sysfunc(datetime());
proc sql noprint;
  select count(*), sum(amount) into :n2, :tot2
  from LASRLIB.FACT_TRX_10M where customer_id = 12345;
quit;
%put NOTE: Customer filter query: %sysevalf(%sysfunc(datetime())-&t2) s;
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D9.1 | Copy of dashboard pointing to `FACT_TRX_10M` | Opens without errors |
| D9.2 | Pre-aggregated table for overview page available in LASR | Loaded and confirmed |
| D9.3 | Timing sheet pre-filled with dry-run results (cold & warm, 3 reps) | All 6 scenarios recorded |
| D9.4 | Procedure for a 'cold' run on the day known and timed | Fits within demo slot |
| D9.5 | 10M table unloaded after D9 if memory is tight | Decision recorded |

---

[← Back to README](../../README.md)
