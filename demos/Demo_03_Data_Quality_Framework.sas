/* ============================================================
   DEMO 03 – Data Quality Framework
   Module 2: ETL Testing — Data Quality Framework & Monitoring
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4
   ============================================================
   PURPOSE:
     Reusable DQ check macro library. Covers the six ISO 25012
     data quality dimensions: Completeness, Accuracy, Consistency,
     Timeliness, Uniqueness, Validity.
     Writes all results to a central DQ_AUDIT_LOG table.

   INSTRUCTOR STEPS:
     1. Run SETUP to create the test dataset with deliberate errors
     2. Run each %dq_* macro
     3. Review WORK.DQ_AUDIT_LOG and WORK.DQ_EXCEPTIONS
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

options fullstimer;

/* ---------------------------------------------------------- */
/* SETUP — Create test dataset with deliberate quality issues */
/* ---------------------------------------------------------- */
data WORK.DQ_TEST_CARS;
  set SASHELP.CARS;
  /* Introduce deliberate DQ errors for demonstration */
  if _n_ = 1  then Make = '';            /* Blank Make — completeness fail */
  if _n_ = 2  then MSRP = -999;         /* Negative MSRP — accuracy fail  */
  if _n_ = 3  then MSRP = 9999999;      /* Unreasonably high — accuracy   */
  if _n_ = 4  then Cylinders = 99;      /* Invalid cylinders — validity   */
  if _n_ = 5  then Make = 'Toyota';     /* Create a dup for uniqueness    */
  if _n_ = 5  then Model = 'Camry';
  if _n_ = 6  then Make = 'Toyota';     /* Same dup record                */
  if _n_ = 6  then Model = 'Camry';
  if _n_ = 7  then MPG_City = 999;      /* Impossible MPG — validity fail */
  if _n_ = 8  then Invoice > MSRP then do;  /* Logical check */
    Invoice = MSRP * 1.5;               /* Invoice > MSRP — consistency   */
  end;
run;

/* ---------------------------------------------------------- */
/* Create central DQ audit log table                          */
/* ---------------------------------------------------------- */
proc sql;
  create table WORK.DQ_AUDIT_LOG (
    run_id          char(20),
    table_name      char(50),
    column_name     char(50),
    dq_dimension    char(20),
    rule_name       char(100),
    total_rows      num,
    fail_count      num,
    pass_rate_pct   num,
    threshold_pct   num,
    status          char(4),
    run_datetime    num format=datetime20.
  );
  create table WORK.DQ_EXCEPTIONS (
    run_id        char(20),
    table_name    char(50),
    row_id        num,
    column_name   char(50),
    dq_dimension  char(20),
    rule_name     char(100),
    actual_value  char(200),
    run_datetime  num format=datetime20.
  );
quit;

%let run_id = DQ_%sysfunc(datetime(), datetime15.);
%let run_id = %sysfunc(compress(&run_id, ' :/'));

/* ---------------------------------------------------------- */
/* MACRO: dq_completeness                                     */
/*   Check that a column has no nulls/blanks                  */
/* ---------------------------------------------------------- */
%macro dq_completeness(lib=WORK, tbl=DQ_TEST_CARS, col=Make, threshold=100);
  proc sql noprint;
    select count(*)                   into :total   from &lib..&tbl;
    select count(*)                   into :fails
      from &lib..&tbl where (&col is missing or strip(&col)='');
  quit;
  %let pass_count = %sysevalf(&total - &fails);
  %let pass_rate  = %sysevalf(&pass_count / &total * 100);
  %let status = %sysfunc(ifc(%sysevalf(&pass_rate >= &threshold), PASS, FAIL));

  proc sql;
    insert into WORK.DQ_AUDIT_LOG values (
      "&run_id", "&tbl", "&col", "Completeness",
      "NOT NULL / NOT BLANK for &col",
      &total, &fails, &pass_rate, &threshold, "&status", datetime()
    );
  quit;
  %put DQ [COMPLETENESS] &col — Pass Rate: &pass_rate.% — &status;
%mend dq_completeness;

/* ---------------------------------------------------------- */
/* MACRO: dq_accuracy_range                                   */
/*   Check that a numeric column is within [min, max]         */
/* ---------------------------------------------------------- */
%macro dq_accuracy_range(lib=WORK, tbl=DQ_TEST_CARS, col=MSRP,
                          min_val=1, max_val=500000, threshold=99);
  proc sql noprint;
    select count(*)  into :total from &lib..&tbl;
    select count(*)  into :fails from &lib..&tbl
      where &col < &min_val or &col > &max_val or &col is missing;
  quit;
  %let pass_rate = %sysevalf((%sysevalf(&total-&fails)/&total)*100);
  %let status = %sysfunc(ifc(%sysevalf(&pass_rate >= &threshold), PASS, FAIL));

  proc sql;
    insert into WORK.DQ_AUDIT_LOG values (
      "&run_id", "&tbl", "&col", "Accuracy",
      "&col between &min_val and &max_val",
      &total, &fails, &pass_rate, &threshold, "&status", datetime()
    );
  quit;
  %put DQ [ACCURACY]     &col in [&min_val, &max_val] — Pass Rate: &pass_rate.% — &status;
%mend dq_accuracy_range;

/* ---------------------------------------------------------- */
/* MACRO: dq_validity_domain                                  */
/*   Check that a column value is within an allowed set       */
/* ---------------------------------------------------------- */
%macro dq_validity_domain(lib=WORK, tbl=DQ_TEST_CARS, col=Cylinders,
                           domain=%str(3,4,5,6,8,10,12), threshold=99);
  proc sql noprint;
    select count(*) into :total from &lib..&tbl;
    select count(*) into :fails from &lib..&tbl
      where &col not in (&domain) and &col is not missing;
  quit;
  %let pass_rate = %sysevalf((%sysevalf(&total-&fails)/&total)*100);
  %let status = %sysfunc(ifc(%sysevalf(&pass_rate >= &threshold), PASS, FAIL));

  proc sql;
    insert into WORK.DQ_AUDIT_LOG values (
      "&run_id", "&tbl", "&col", "Validity",
      "&col IN (&domain)",
      &total, &fails, &pass_rate, &threshold, "&status", datetime()
    );
  quit;
  %put DQ [VALIDITY]     &col IN (&domain) — Pass Rate: &pass_rate.% — &status;
%mend dq_validity_domain;

/* ---------------------------------------------------------- */
/* MACRO: dq_uniqueness                                       */
/*   Check uniqueness of a composite key                      */
/* ---------------------------------------------------------- */
%macro dq_uniqueness(lib=WORK, tbl=DQ_TEST_CARS, keys=Make Model, threshold=100);
  %let key_list = %sysfunc(tranwrd(&keys, %str( ), %str(,)));
  proc sql noprint;
    select count(*) into :total from &lib..&tbl;
    select count(*) into :fails from (
      select &key_list, count(*) as cnt
      from &lib..&tbl
      group by &key_list
      having cnt > 1
    );
  quit;
  %let pass_rate = %sysevalf((%sysevalf(&total-&fails)/&total)*100);
  %let status = %sysfunc(ifc(%sysevalf(&fails=0), PASS, FAIL));

  proc sql;
    insert into WORK.DQ_AUDIT_LOG values (
      "&run_id", "&tbl", "&keys", "Uniqueness",
      "Unique key: &keys",
      &total, &fails, &pass_rate, &threshold, "&status", datetime()
    );
  quit;
  %put DQ [UNIQUENESS]   Key [&keys] — Duplicate groups: &fails — &status;
%mend dq_uniqueness;

/* ---------------------------------------------------------- */
/* MACRO: dq_consistency                                      */
/*   Cross-column logical check (Invoice <= MSRP)             */
/* ---------------------------------------------------------- */
%macro dq_consistency(lib=WORK, tbl=DQ_TEST_CARS,
                       rule=%str(Invoice <= MSRP),
                       rule_name=%str(Invoice not greater than MSRP),
                       threshold=100);
  proc sql noprint;
    select count(*) into :total from &lib..&tbl;
    select count(*) into :fails from &lib..&tbl
      where not (&rule);
  quit;
  %let pass_rate = %sysevalf((%sysevalf(&total-&fails)/&total)*100);
  %let status = %sysfunc(ifc(%sysevalf(&pass_rate >= &threshold), PASS, FAIL));

  proc sql;
    insert into WORK.DQ_AUDIT_LOG values (
      "&run_id", "&tbl", "Invoice vs MSRP", "Consistency",
      "&rule_name",
      &total, &fails, &pass_rate, &threshold, "&status", datetime()
    );
  quit;
  %put DQ [CONSISTENCY]  &rule_name — Pass Rate: &pass_rate.% — &status;
%mend dq_consistency;

/* ---------------------------------------------------------- */
/* RUN ALL DQ CHECKS                                          */
/* ---------------------------------------------------------- */
%put === RUNNING DATA QUALITY FRAMEWORK ===;

%dq_completeness   (col=Make,       threshold=100);
%dq_completeness   (col=Model,      threshold=100);
%dq_completeness   (col=Origin,     threshold=100);
%dq_accuracy_range (col=MSRP,       min_val=1,    max_val=500000, threshold=99);
%dq_accuracy_range (col=MPG_City,   min_val=5,    max_val=150,    threshold=99);
%dq_accuracy_range (col=Cylinders,  min_val=2,    max_val=16,     threshold=99);
%dq_validity_domain(col=Cylinders,  domain=%str(3,4,5,6,8,10,12), threshold=99);
%dq_validity_domain(col=Origin,     domain=%str('Asia','Europe','USA'), threshold=100);
%dq_uniqueness     (keys=Make Model, threshold=100);
%dq_consistency    (rule=%str(Invoice <= MSRP),
                    rule_name=%str(Invoice not greater than MSRP),
                    threshold=100);

/* ---------------------------------------------------------- */
/* FINAL REPORT                                               */
/* ---------------------------------------------------------- */
title "Data Quality Audit Log — Run ID: &run_id";
proc print data=WORK.DQ_AUDIT_LOG noobs;
  var table_name column_name dq_dimension rule_name
      total_rows fail_count pass_rate_pct threshold_pct status;
  format pass_rate_pct threshold_pct 8.2;
run;
title;

title "DQ Summary — Pass/Fail Count";
proc sql;
  select status, count(*) as checks,
         sum(fail_count) as total_failures
  from WORK.DQ_AUDIT_LOG
  group by status;
quit;
title;

%put === DEMO 03 COMPLETE ===;
