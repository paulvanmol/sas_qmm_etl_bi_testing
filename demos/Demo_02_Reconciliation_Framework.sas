/* ============================================================
   DEMO 02 – Reconciliation Framework
   Module 2: ETL Testing — Data Validation / Reconciliation
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4
   ============================================================
   PURPOSE:
     Reusable reconciliation macro that compares source and
     target totals across multiple metrics. Writes results to
     an audit table and prints a pass/fail summary.

   INSTRUCTOR STEPS:
     1. Run SETUP section to create simulated source/target
     2. Run the %recon_check macro definition
     3. Call the macro for each metric to validate
     4. Review WORK.RECON_AUDIT_LOG
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

/* ---------------------------------------------------------- */
/* SETUP — Simulate source and target tables                  */
/*         In production, replace with real library refs      */
/* ---------------------------------------------------------- */

/* Source: raw orders from SASHELP.RETAIL (simulate SRCLIB) */
data WORK.SOURCE_ORDERS;
  set SASHELP.RETAIL;
  /* Add a surrogate key and some derived fields */
  order_id     = _n_;
  order_date   = date;
  sales_amount = sales;
  units_sold   = round(sales / 150, 1);  /* synthetic units */
  region       = put(mod(_n_, 4), z1.) ; /* synthetic region 0-3 */
  drop date sales;
run;

/* Target: simulated DW fact table after ETL */
/* Introduce a deliberate 0.5% variance in one metric to demo FAIL */
data WORK.TARGET_FACT_SALES;
  set WORK.SOURCE_ORDERS;
  /* Simulate small rounding in ETL for sales_amount */
  sales_amount = round(sales_amount * 0.9950, 0.01); /* 0.5% under */
  /* units_sold passes cleanly */
run;

/* ---------------------------------------------------------- */
/* MACRO: recon_check                                         */
/*   lib_src  = source library                               */
/*   tbl_src  = source table name                            */
/*   lib_tgt  = target library                               */
/*   tbl_tgt  = target table name                            */
/*   metric   = column to sum/compare                        */
/*   tolerance= acceptable % difference (e.g. 0.1 = 0.1%)  */
/* ---------------------------------------------------------- */
%macro recon_check(
  lib_src   = WORK,
  tbl_src   = SOURCE_ORDERS,
  lib_tgt   = WORK,
  tbl_tgt   = TARGET_FACT_SALES,
  metric    = sales_amount,
  tolerance = 0.1
);
  /* Get source aggregates */
  proc sql noprint;
    select count(*)        into :src_rows   from &lib_src..&tbl_src;
    select sum(&metric)    into :src_total  from &lib_src..&tbl_src;
    select count(&metric)  into :src_nonull from &lib_src..&tbl_src
      where &metric is not missing;

    select count(*)        into :tgt_rows   from &lib_tgt..&tbl_tgt;
    select sum(&metric)    into :tgt_total  from &lib_tgt..&tbl_tgt;
    select count(&metric)  into :tgt_nonull from &lib_tgt..&tbl_tgt
      where &metric is not missing;
  quit;

  /* Compute difference */
  %let row_diff     = %sysevalf(&src_rows  - &tgt_rows);
  %let metric_diff  = %sysevalf(&src_total - &tgt_total);
  %let pct_diff     = %sysevalf(
    %sysfunc(abs(&metric_diff)) / %sysfunc(abs(&src_total)) * 100
  );

  /* Determine pass/fail */
  %if %sysevalf(&pct_diff <= &tolerance) and
      %sysevalf(&row_diff  = 0) %then %let status = PASS;
  %else                               %let status = FAIL;

  /* Write to audit log */
  proc sql;
    insert into WORK.RECON_AUDIT_LOG values (
      "&tbl_src",
      "&tbl_tgt",
      "&metric",
      &src_rows,
      &tgt_rows,
      &row_diff,
      &src_total,
      &tgt_total,
      &metric_diff,
      &pct_diff,
      &tolerance,
      "&status",
      datetime()
    );
  quit;

  /* Print result */
  %put NOTE: ----------------------------------------------------;
  %put NOTE: RECONCILIATION: &metric;
  %put NOTE:   Source  (&tbl_src) : rows=&src_rows  total=&src_total;
  %put NOTE:   Target  (&tbl_tgt) : rows=&tgt_rows  total=&tgt_total;
  %put NOTE:   Row diff           : &row_diff;
  %put NOTE:   Metric diff        : &metric_diff (&pct_diff %);
  %put NOTE:   Tolerance          : &tolerance %;
  %put NOTE:   STATUS             : >>> &status <<<;
  %put NOTE: ----------------------------------------------------;
%mend recon_check;

/* ---------------------------------------------------------- */
/* Create the audit log table (run once per session)          */
/* ---------------------------------------------------------- */
proc sql;
  create table WORK.RECON_AUDIT_LOG (
    source_table  char(50),
    target_table  char(50),
    metric        char(50),
    src_rows      num,
    tgt_rows      num,
    row_diff      num,
    src_total     num,
    tgt_total     num,
    metric_diff   num,
    pct_diff      num,
    tolerance     num,
    status        char(4),
    run_datetime  num format=datetime20.
  );
quit;

/* ---------------------------------------------------------- */
/* RUN RECONCILIATION CHECKS                                  */
/* ---------------------------------------------------------- */

/* Check 1: Sales amount — will FAIL due to 0.5% variance */
%recon_check(
  lib_src=WORK, tbl_src=SOURCE_ORDERS,
  lib_tgt=WORK, tbl_tgt=TARGET_FACT_SALES,
  metric=sales_amount,
  tolerance=0.1   /* 0.1% tolerance — 0.5% variance will fail */
);

/* Check 2: Units sold — will PASS */
%recon_check(
  lib_src=WORK, tbl_src=SOURCE_ORDERS,
  lib_tgt=WORK, tbl_tgt=TARGET_FACT_SALES,
  metric=units_sold,
  tolerance=0.1
);

/* Check 3: Row count reconciliation (metric=1 means count only) */
/* We use a proxy — validate via row_diff in any metric check  */

/* ---------------------------------------------------------- */
/* STEP 4 — Print audit log                                   */
/* ---------------------------------------------------------- */
title "Reconciliation Audit Log";
proc print data=WORK.RECON_AUDIT_LOG noobs;
  var source_table target_table metric src_rows tgt_rows
      src_total tgt_total pct_diff tolerance status;
  format src_total tgt_total comma20.2
         pct_diff  8.4
         run_datetime datetime20.;
run;
title;

/* ---------------------------------------------------------- */
/* STEP 5 — Summary: count pass/fail                          */
/* ---------------------------------------------------------- */
proc sql;
  select status, count(*) as check_count
  from WORK.RECON_AUDIT_LOG
  group by status;
quit;

%put === DEMO 02 COMPLETE ===;
/* ============================================================
   EXPECTED RESULTS:
     sales_amount : FAIL  (0.5% variance exceeds 0.1% tolerance)
     units_sold   : PASS  (no variance introduced)

   ACTION: Investigate ETL rounding logic for sales_amount.
   If 0.5% is acceptable, increase tolerance and document
   the decision in QMM-TS-001 Test Strategy.
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */
