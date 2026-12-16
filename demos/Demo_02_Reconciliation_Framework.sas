/* ============================================================
   DEMO 02 - Reconciliation Framework
   Module 2: ETL Testing - Data Validation / Reconciliation
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4

   PURPOSE:
   Reusable reconciliation macro that compares source and
   target totals across multiple metrics.

   Writes results to an audit table and prints PASS/FAIL.

   EXPECTED RESULTS:
     sales_amount : FAIL (approximately 0.5% variance)
     units_sold   : PASS (0% variance)

   Repository:
   https://github.com/paulvanmol/sas_qmm_etl_bi_testing
   ============================================================ */


/* ============================================================
   STEP 1 - CREATE SYNTHETIC SOURCE DATA
   ============================================================ */

data WORK.SOURCE_ORDERS;
    set SASHELP.RETAIL;

    order_id = _n_;
    order_date = date;

    sales_amount = sales;

    /* Synthetic units sold */
    units_sold = round(sales / 150, 1);

    /* Synthetic region */
    region = put(mod(_n_, 4), z1.);

    drop date sales;
run;


/* ============================================================
   STEP 2 - CREATE TARGET FACT TABLE
   ============================================================ */

/*
   Introduce a deliberate ETL defect:

   Sales amount is reduced by approximately 0.5%.

   Units sold remains unchanged.
*/

data WORK.TARGET_FACT_SALES;
    set WORK.SOURCE_ORDERS;

    sales_amount = round(sales_amount * 0.9950, 0.01);
run;


/* ============================================================
   STEP 3 - CREATE RECONCILIATION AUDIT TABLE
   ============================================================ */

proc sql;
    create table WORK.RECON_AUDIT_LOG
    (
        source_table char(50),
        target_table char(50),
        metric char(50),

        src_rows num,
        tgt_rows num,
        row_diff num,

        src_nonull num,
        tgt_nonull num,

        src_total num,
        tgt_total num,

        metric_diff num,
        pct_diff num,

        tolerance num,

        status char(4),

        run_datetime num format=datetime20.
    );
quit;


/* ============================================================
   STEP 4 - DEFINE RECONCILIATION MACRO
   ============================================================ */

%macro recon_check(
    lib_src=WORK,
    tbl_src=SOURCE_ORDERS,
    lib_tgt=WORK,
    tbl_tgt=TARGET_FACT_SALES,
    metric=sales_amount,
    tolerance=0.1
);

    /* --------------------------------------------------------
       Declare local macro variables
       -------------------------------------------------------- */

    %local src_rows
           tgt_rows
           src_nonull
           tgt_nonull
           src_total
           tgt_total
           row_diff
           metric_diff
           pct_diff
           status;


    /* --------------------------------------------------------
       Get source and target aggregates
       -------------------------------------------------------- */

    proc sql noprint;

        select count(*),
               count(&metric),
               coalesce(sum(&metric), 0)

        into :src_rows trimmed,
             :src_nonull trimmed,
             :src_total trimmed

        from &lib_src..&tbl_src;


        select count(*),
               count(&metric),
               coalesce(sum(&metric), 0)

        into :tgt_rows trimmed,
             :tgt_nonull trimmed,
             :tgt_total trimmed

        from &lib_tgt..&tbl_tgt;

    quit;


    /* --------------------------------------------------------
       Calculate differences
       -------------------------------------------------------- */

    %let row_diff =
        %sysevalf(&src_rows - &tgt_rows);

    %let metric_diff =
        %sysevalf(&src_total - &tgt_total);


    /* --------------------------------------------------------
       Calculate percentage difference

       Handle zero source totals explicitly.
       -------------------------------------------------------- */

    %if %sysevalf(&src_total = 0) %then %do;

        %if %sysevalf(&tgt_total = 0) %then %do;

            %let pct_diff = 0;

        %end;
        %else %do;

            /*
               Undefined percentage difference:
               source is zero but target is nonzero.

               Store a missing percentage and force FAIL.
            */

            %let pct_diff = .;

        %end;

    %end;
    %else %do;

        %let pct_diff =
            %sysevalf(
                %sysfunc(abs(&metric_diff)) /
                %sysfunc(abs(&src_total)) * 100
            );

    %end;


    /* --------------------------------------------------------
       Determine PASS / FAIL

       Conditions:
       1. Row counts must match.
       2. Nonmissing counts must match.
       3. Percentage variance must be within tolerance.
       4. Undefined percentage variance must FAIL.
       -------------------------------------------------------- */

    %let status = FAIL;

    %if %sysevalf(&src_total = 0) and
        %sysevalf(&tgt_total ne 0) %then %do;

        %let status = FAIL;

    %end;
    %else %do;

        %if %sysevalf(&row_diff = 0) and
            %sysevalf(&src_nonull = &tgt_nonull) and
            %sysevalf(&pct_diff <= &tolerance)
        %then %do;

            %let status = PASS;

        %end;

    %end;


data _recon_result;

    length source_table target_table metric $50
           status $4;

    format run_datetime datetime20.;

    source_table = "&lib_src..&tbl_src";
    target_table = "&lib_tgt..&tbl_tgt";
    metric = "&metric";

    src_rows = &src_rows;
    tgt_rows = &tgt_rows;
    row_diff = &row_diff;

    src_nonull = &src_nonull;
    tgt_nonull = &tgt_nonull;

    src_total = &src_total;
    tgt_total = &tgt_total;

    metric_diff = &metric_diff;
    pct_diff = &pct_diff;

    tolerance = &tolerance;
    status = "&status";

    run_datetime = datetime();

    output;

run;


/* Append reconciliation result to audit log */

proc append
    base=WORK.RECON_AUDIT_LOG
    data=_recon_result
    force;
run;



    /* --------------------------------------------------------
       Print reconciliation result to SAS log
       -------------------------------------------------------- */

    %put NOTE: ================================================;
    %put NOTE: RECONCILIATION CHECK: &metric;
    %put NOTE: ================================================;

    %put NOTE: Source table = &lib_src..&tbl_src;
    %put NOTE: Target table = &lib_tgt..&tbl_tgt;

    %put NOTE: Source rows = &src_rows;
    %put NOTE: Target rows = &tgt_rows;

    %put NOTE: Row difference = &row_diff;

    %put NOTE: Source nonmissing = &src_nonull;
    %put NOTE: Target nonmissing = &tgt_nonull;

    %put NOTE: Source total = &src_total;
    %put NOTE: Target total = &tgt_total;

    %put NOTE: Metric difference = &metric_diff;
    %put NOTE: Percentage difference = &pct_diff;

    %put NOTE: Tolerance = &tolerance percent;

    %put NOTE: ================================================;
    %put NOTE: STATUS = &status;
    %put NOTE: ================================================;

%mend recon_check;


/* ============================================================
   STEP 5 - RUN RECONCILIATION CHECKS
   ============================================================ */


/* ------------------------------------------------------------
   CHECK 1 - SALES AMOUNT

   Expected: FAIL

   The target sales amount is approximately 0.5% lower.
   Allowed tolerance is 0.1%.
   ------------------------------------------------------------ */

%recon_check(
    lib_src=WORK,
    tbl_src=SOURCE_ORDERS,
    lib_tgt=WORK,
    tbl_tgt=TARGET_FACT_SALES,
    metric=sales_amount,
    tolerance=0.1
);


/* ------------------------------------------------------------
   CHECK 2 - UNITS SOLD

   Expected: PASS

   Units sold is unchanged during the ETL transformation.
   ------------------------------------------------------------ */

%recon_check(
    lib_src=WORK,
    tbl_src=SOURCE_ORDERS,
    lib_tgt=WORK,
    tbl_tgt=TARGET_FACT_SALES,
    metric=units_sold,
    tolerance=0.1
);


/* ============================================================
   STEP 6 - DISPLAY RECONCILIATION AUDIT LOG
   ============================================================ */

title "QMM - ETL Reconciliation Audit Log";

proc print data=WORK.RECON_AUDIT_LOG noobs;

    var source_table
        target_table
        metric

        src_rows
        tgt_rows
        row_diff

        src_nonull
        tgt_nonull

        src_total
        tgt_total

        metric_diff
        pct_diff

        tolerance
        status;

    format src_total
           tgt_total
           metric_diff comma20.2

           pct_diff 8.4;

run;

title;


/* ============================================================
   STEP 7 - SUMMARY OF PASS / FAIL RESULTS
   ============================================================ */

title "QMM - Reconciliation Test Summary";

proc sql;

    select status,
           count(*) as check_count

    from WORK.RECON_AUDIT_LOG

    group by status;

quit;

title;


/* ============================================================
   STEP 8 - DISPLAY FAILED CHECKS
   ============================================================ */

title "QMM - Failed Reconciliation Checks";

proc print data=WORK.RECON_AUDIT_LOG noobs;

    where status = "FAIL";

    var metric
        src_total
        tgt_total
        metric_diff
        pct_diff
        tolerance
        status;

    format src_total
           tgt_total
           metric_diff comma20.2

           pct_diff 8.4;

run;

title;


/* ============================================================
   DEMO COMPLETE
   ============================================================ */

%put NOTE: ================================================;
%put NOTE: DEMO 02 - RECONCILIATION COMPLETE;
%put NOTE: ================================================;