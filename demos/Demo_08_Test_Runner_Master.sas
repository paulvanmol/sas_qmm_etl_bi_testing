/* ============================================================
   DEMO 08 – Master Test Runner
   All Modules: Automated Test Execution Framework
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4
   Workshop GitHub repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing
   ============================================================
   PURPOSE:
     Master test runner that orchestrates all workshop demo
     scripts, aggregates pass/fail results, and produces a
     final test summary report aligned to QMM artefact TE-001.

   USAGE:
     Schedule this file in SAS Job Scheduler to run nightly
     after ETL completion.
     Review WORK.MASTER_TEST_RESULTS for overall status.
   ============================================================ */

options fullstimer msglevel=i nodate nonumber;

/* ---------------------------------------------------------- */
/* SETUP — Define paths and run parameters                    */
/* ---------------------------------------------------------- */
%let DEMO_PATH    = c:\workshop\kiroproject\QMM ETL BI Testing workshop\demos;
%let RUN_DT       = %sysfunc(today(), date9.);
%let RUN_DTM      = %sysfunc(datetime(), datetime20.);
%let TESTER       = Workshop Participant;
%let ENV          = DEV;

%put NOTE: ============================================;
%put NOTE: MASTER TEST RUNNER;
%put NOTE: Run date  : &RUN_DT;
%put NOTE: Environment: &ENV;
%put NOTE: ============================================;

/* ---------------------------------------------------------- */
/* MASTER RESULTS TABLE                                       */
/* ---------------------------------------------------------- */
proc sql;
  create table WORK.MASTER_TEST_RESULTS (
    suite_id       char(10),
    suite_name     char(60),
    test_count     num,
    pass_count     num,
    fail_count     num,
    pass_rate_pct  num,
    overall_status char(4),
    elapsed_sec    num,
    run_dt         num format=datetime20.
  );
quit;

/* ---------------------------------------------------------- */
/* WRAPPER MACRO — run a test script and capture status       */
/* ---------------------------------------------------------- */
%macro run_suite(suite_id=, suite_name=, script=);
  %let _t_start = %sysfunc(datetime());
  %put NOTE: ---------------------------------------------;
  %put NOTE: RUNNING SUITE [&suite_id]: &suite_name;
  %put NOTE: ---------------------------------------------;

  /* Run the script */
  %include "&DEMO_PATH\&script";

  %let _t_end   = %sysfunc(datetime());
  %let _elapsed = %sysevalf(&_t_end - &_t_start);

  /* Tally pass/fail from each demo's audit log (if available) */
  /* Check DQ_AUDIT_LOG, RECON_AUDIT_LOG, RLS_TEST_LOG         */
  %let pass_c = 0;
  %let fail_c = 0;

  %if %sysfunc(exist(WORK.DQ_AUDIT_LOG)) %then %do;
    proc sql noprint;
      select count(*) into :pass_c from WORK.DQ_AUDIT_LOG where status='PASS';
      select count(*) into :fail_c from WORK.DQ_AUDIT_LOG where status='FAIL';
    quit;
  %end;
  %if %sysfunc(exist(WORK.RECON_AUDIT_LOG)) %then %do;
    proc sql noprint;
      select count(*) into :rp from WORK.RECON_AUDIT_LOG where status='PASS';
      select count(*) into :rf from WORK.RECON_AUDIT_LOG where status='FAIL';
    quit;
    %let pass_c = %sysevalf(&pass_c + &rp);
    %let fail_c = %sysevalf(&fail_c + &rf);
  %end;
  %if %sysfunc(exist(WORK.RLS_TEST_LOG)) %then %do;
    proc sql noprint;
      select count(*) into :sp from WORK.RLS_TEST_LOG where status='PASS';
      select count(*) into :sf from WORK.RLS_TEST_LOG where status='FAIL';
    quit;
    %let pass_c = %sysevalf(&pass_c + &sp);
    %let fail_c = %sysevalf(&fail_c + &sf);
  %end;

  %let total_c = %sysevalf(&pass_c + &fail_c);
  %if &total_c > 0 %then
    %let rate = %sysevalf(&pass_c / &total_c * 100);
  %else %let rate = 100;

  %let o_status = %sysfunc(ifc(%sysevalf(&fail_c=0), PASS, FAIL));

  proc sql;
    insert into WORK.MASTER_TEST_RESULTS values (
      "&suite_id", "&suite_name",
      &total_c, &pass_c, &fail_c, &rate,
      "&o_status", &_elapsed, datetime()
    );
  quit;

  %put NOTE: Suite &suite_id done. Pass=&pass_c  Fail=&fail_c  Status=&o_status;
%mend run_suite;

/* ---------------------------------------------------------- */
/* RUN ALL TEST SUITES                                        */
/* ---------------------------------------------------------- */

%run_suite(
  suite_id   = TS01,
  suite_name = Unit Test - DI Studio Join Transformation,
  script     = Demo_01_Unit_Test_DI_Studio_Job.sas
);

%run_suite(
  suite_id   = TS02,
  suite_name = Reconciliation Framework - Source vs Target,
  script     = Demo_02_Reconciliation_Framework.sas
);

%run_suite(
  suite_id   = TS03,
  suite_name = Data Quality Framework - ISO 25012 Checks,
  script     = Demo_03_Data_Quality_Framework.sas
);

%run_suite(
  suite_id   = TS04,
  suite_name = LASR Validation - DW vs In-Memory Table,
  script     = Demo_04_LASR_Validation.sas
);

%run_suite(
  suite_id   = TS05,
  suite_name = Aggregation Validation for VA Reports,
  script     = Demo_05_Aggregation_Validation.sas
);

%run_suite(
  suite_id   = TS07,
  suite_name = Security - Row-Level Security Verification,
  script     = Demo_07_Security_RLS_Test.sas
);

/* Note: Demo_06 (Performance) is excluded from automated runner
         as it takes several minutes — run manually before go-live */

/* ---------------------------------------------------------- */
/* MASTER TEST RESULTS REPORT — QMM TE-001 FORMAT             */
/* ---------------------------------------------------------- */
title1 "QMM Test Execution Report (TE-001)";
title2 "Environment: &ENV  |  Run Date: &RUN_DT  |  Tester: &TESTER";

proc print data=WORK.MASTER_TEST_RESULTS noobs;
  var suite_id suite_name test_count pass_count fail_count
      pass_rate_pct overall_status elapsed_sec;
  format pass_rate_pct 8.1
         elapsed_sec   8.2;
run;
title;

/* ---------------------------------------------------------- */
/* OVERALL SUMMARY                                            */
/* ---------------------------------------------------------- */
proc sql;
  title "OVERALL TEST SUMMARY";
  select
    sum(test_count)    as total_checks    label='Total Checks',
    sum(pass_count)    as total_pass      label='Passed',
    sum(fail_count)    as total_fail      label='Failed',
    sum(pass_count) / sum(test_count) * 100
                       as overall_pct     label='Pass Rate %'
                       format=8.1,
    case when sum(fail_count) = 0 then '*** PASS ***'
         else '*** FAIL *** - Review failures before go-live'
    end                as verdict         label='Overall Verdict'
  from WORK.MASTER_TEST_RESULTS;
  title;
quit;

/* ---------------------------------------------------------- */
/* FAILED SUITES                                              */
/* ---------------------------------------------------------- */
proc sql;
  title "Failed Test Suites — Action Required";
  select suite_id, suite_name, fail_count
  from WORK.MASTER_TEST_RESULTS
  where overall_status = 'FAIL'
  order by suite_id;
  title;
quit;

%put NOTE: ============================================;
%put NOTE: MASTER TEST RUNNER COMPLETE;
%put NOTE: Review WORK.MASTER_TEST_RESULTS for details;
%put NOTE: ============================================;
