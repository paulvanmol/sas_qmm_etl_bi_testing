/* ============================================================
   DEMO 04 – LASR / CAS Validation vs DW Source
   Module 3 & 4: BI Testing Architecture + Data Validation
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4 / LASR Analytic Server
   ============================================================
   PURPOSE:
     Validate that a LASR in-memory table contains exactly the
     correct data compared to the DW source table.
     Covers: row counts, key metric totals, dimension values,
     null rates, and aggregation spot-checks.

   INSTRUCTOR NOTE:
     Replace MYLASRLIB with your actual LASR library name.
     The demo uses WORK as a proxy for LASR when LASR is
     not available in the classroom environment.
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

/* ---------------------------------------------------------- */
/* SETUP — Simulate DW table and LASR table                   */
/*         In production: DW = DWLIB.FACT_SALES               */
/*                        LASR = MYLASRLIB.FACT_SALES          */
/* ---------------------------------------------------------- */

/* Simulate DW fact table from SASHELP.RETAIL */
data WORK.DW_FACT_RETAIL;
  set SASHELP.RETAIL;
  order_id     = _n_;
  sales_amount = sales;
  load_date    = today();
  region       = ifc(mod(_n_,2)=0, 'North', 'South');
  drop sales;
run;

/* Simulate LASR table — loaded from DW (introduce one small diff) */
data WORK.LASR_FACT_RETAIL;
  set WORK.DW_FACT_RETAIL;
  /* Simulate 2 rows failing to load (truncated load) */
  if _n_ > (nobs - 2) then delete;
run;
/* Note: nobs trick won't work in DATA step directly — fix: */
proc sql noprint;
  select count(*) - 2 into :lasr_max from WORK.DW_FACT_RETAIL;
quit;
data WORK.LASR_FACT_RETAIL;
  set WORK.DW_FACT_RETAIL;
  if _n_ <= &lasr_max;
run;

/* ---------------------------------------------------------- */
/* VALIDATION MACRO — LASR vs DW                              */
/* ---------------------------------------------------------- */
%macro validate_lasr(
  dw_lib    = WORK,
  dw_tbl    = DW_FACT_RETAIL,
  las_lib   = WORK,
  las_tbl   = LASR_FACT_RETAIL,
  metric    = sales_amount,
  tolerance = 0.01   /* 0.01% tolerance */
);
  /* Row counts */
  proc sql noprint;
    select count(*)       into :dw_rows   from &dw_lib..&dw_tbl;
    select count(*)       into :las_rows  from &las_lib..&las_tbl;
    select sum(&metric)   into :dw_sum    from &dw_lib..&dw_tbl;
    select sum(&metric)   into :las_sum   from &las_lib..&las_tbl;
    select count(*) where &metric is missing into :dw_nulls
      from &dw_lib..&dw_tbl;
    select count(*) where &metric is missing into :las_nulls
      from &las_lib..&las_tbl;
  quit;

  %let row_diff     = %sysevalf(&dw_rows  - &las_rows);
  %let sum_diff     = %sysevalf(&dw_sum   - &las_sum);
  %let pct_diff     = %sysevalf(%sysfunc(abs(&sum_diff)) /
                                %sysfunc(abs(&dw_sum)) * 100);
  %let row_status   = %sysfunc(ifc(%sysevalf(&row_diff=0), PASS, FAIL));
  %let sum_status   = %sysfunc(ifc(%sysevalf(&pct_diff<=&tolerance), PASS, FAIL));

  %put NOTE: ================================================;
  %put NOTE: LASR VALIDATION RESULTS;
  %put NOTE:   DW  table : &dw_lib..&dw_tbl;
  %put NOTE:   LASR table: &las_lib..&las_tbl;
  %put NOTE:   Metric    : &metric;
  %put NOTE: ------------------------------------------------;
  %put NOTE:   DW  rows  : &dw_rows;
  %put NOTE:   LASR rows : &las_rows;
  %put NOTE:   Row diff  : &row_diff   [&row_status];
  %put NOTE:   DW  total : &dw_sum;
  %put NOTE:   LASR total: &las_sum;
  %put NOTE:   Diff %    : &pct_diff % [&sum_status];
  %put NOTE:   Tolerance : &tolerance %;
  %put NOTE: ================================================;

  /* Write to validation log */
  data WORK.LASR_VALIDATION_RESULTS;
    length dw_table lasr_table metric $50 row_status sum_status $4;
    dw_table    = "&dw_lib..&dw_tbl";
    lasr_table  = "&las_lib..&las_tbl";
    metric      = "&metric";
    dw_rows     = &dw_rows;
    las_rows    = &las_rows;
    row_diff    = &row_diff;
    dw_sum      = &dw_sum;
    las_sum     = &las_sum;
    sum_diff    = &sum_diff;
    pct_diff    = &pct_diff;
    tolerance   = &tolerance;
    row_status  = "&row_status";
    sum_status  = "&sum_status";
    run_dt      = datetime();
    format dw_sum las_sum sum_diff comma20.2
           pct_diff 8.4
           run_dt datetime20.;
    output;
  run;
%mend validate_lasr;

/* ---------------------------------------------------------- */
/* RUN VALIDATION                                             */
/* ---------------------------------------------------------- */
%validate_lasr(
  dw_lib=WORK,  dw_tbl=DW_FACT_RETAIL,
  las_lib=WORK, las_tbl=LASR_FACT_RETAIL,
  metric=sales_amount,
  tolerance=0.01
);

/* ---------------------------------------------------------- */
/* AGGREGATION SPOT-CHECK                                     */
/* Compare DW vs LASR aggregation at dimension level          */
/* ---------------------------------------------------------- */
title "DW Aggregation by Year";
proc sql;
  select year    as yr,
         count(*) as row_count,
         sum(sales_amount) as total_sales format=comma20.2
  from WORK.DW_FACT_RETAIL
  group by calculated yr
  order by calculated yr;
quit;
title;

title "LASR Aggregation by Year (should match DW except last year may differ)";
proc sql;
  select year    as yr,
         count(*) as row_count,
         sum(sales_amount) as total_sales format=comma20.2
  from WORK.LASR_FACT_RETAIL
  group by calculated yr
  order by calculated yr;
quit;
title;

/* ---------------------------------------------------------- */
/* DIMENSION COMPLETENESS CHECK                               */
/* All DW dimension values must exist in LASR                 */
/* ---------------------------------------------------------- */
title "Region Values in DW";
proc freq data=WORK.DW_FACT_RETAIL; tables region / missing; run;
title;

title "Region Values in LASR (should match DW exactly)";
proc freq data=WORK.LASR_FACT_RETAIL; tables region / missing; run;
title;

/* Check for regions in DW that are missing from LASR */
proc sql;
  title "Regions in DW not in LASR (should be empty)";
  select distinct d.region as missing_from_lasr
  from WORK.DW_FACT_RETAIL d
  where d.region not in (select distinct region from WORK.LASR_FACT_RETAIL);
  title;
quit;

/* ---------------------------------------------------------- */
/* NULL RATE COMPARISON                                        */
/* ---------------------------------------------------------- */
%macro null_rate_compare(lib1=WORK, tbl1=DW_FACT_RETAIL,
                          lib2=WORK, tbl2=LASR_FACT_RETAIL, col=sales_amount);
  proc sql noprint;
    select count(*) into :tot1 from &lib1..&tbl1;
    select count(*) into :tot2 from &lib2..&tbl2;
    select count(*) into :nul1 from &lib1..&tbl1 where &col is missing;
    select count(*) into :nul2 from &lib2..&tbl2 where &col is missing;
  quit;
  %let rate1 = %sysevalf(&nul1 / &tot1 * 100);
  %let rate2 = %sysevalf(&nul2 / &tot2 * 100);
  %put NOTE: NULL RATE for &col — DW: &rate1.%  LASR: &rate2.%;
%mend null_rate_compare;

%null_rate_compare(col=sales_amount);
%null_rate_compare(col=region);

/* ---------------------------------------------------------- */
/* FINAL SUMMARY                                              */
/* ---------------------------------------------------------- */
title "LASR Validation Summary";
proc print data=WORK.LASR_VALIDATION_RESULTS noobs; run;
title;

%put === DEMO 04 COMPLETE ===;
/* ============================================================
   EXPECTED RESULTS:
     Row diff: 2 (FAIL — 2 rows missing from LASR)
     Pct diff: small (< 0.01% depending on which rows dropped)
   ACTION: Investigate LASR load job. Re-run the LASR load.
           Verify LASR row count = DW row count before VA goes live.
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */
