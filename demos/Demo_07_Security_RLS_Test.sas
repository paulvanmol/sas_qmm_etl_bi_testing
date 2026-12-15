/* ============================================================
   DEMO 07 – Security Testing: Row-Level Security (RLS)
   Module 9: Security Testing
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4 / SAS Management Console
   ============================================================
   PURPOSE:
     Demonstrate and verify Row-Level Security (RLS) concepts.
     Uses SAS data step to simulate per-user data visibility,
     and shows how to build an RLS verification test suite.

   INSTRUCTOR NOTE:
     In production, RLS is applied at the LASR server level
     via Permission Conditions in SAS Management Console.
     This script simulates the concept and provides the test
     queries to run as each user.

     For the live demo: run sections in separate EG sessions
     logged in as different test users.
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

/* ---------------------------------------------------------- */
/* SETUP — Create the base data with regional segmentation    */
/* ---------------------------------------------------------- */
data WORK.FACT_SALES_FULL;
  call streaminit(99);
  length region $10 product $20;
  array regions[5] $10 _temporary_ ('North' 'South' 'East' 'West' 'Central');
  array products[5] $20 _temporary_
    ('Electronics' 'Clothing' 'Food' 'Furniture' 'Sports');

  do i = 1 to 500;
    order_id     = i;
    region       = regions[ceil(rand('uniform')*5)];
    product      = products[ceil(rand('uniform')*5)];
    sales_amount = round(rand('uniform') * 10000, 0.01);
    customer_id  = ceil(rand('uniform') * 100);
    output;
  end;
  drop i;
run;

/* ---------------------------------------------------------- */
/* Define user-to-region access matrix                        */
/* In production: stored in LASR Permission Conditions        */
/* ---------------------------------------------------------- */
data WORK.USER_ACCESS_MATRIX;
  length username $20 allowed_region $10 role $20;
  infile datalines dlm='|';
  input username $ allowed_region $ role $;
  datalines;
user_north|North|Regional Manager
user_south|South|Regional Manager
user_east|East|Regional Manager
user_west|West|Regional Manager
user_exec|ALL|Executive
user_readonly|ALL|Read Only
;
run;

/* ---------------------------------------------------------- */
/* SIMULATION MACRO — apply RLS filter as a given user        */
/* In production, LASR does this automatically at server level */
/* ---------------------------------------------------------- */
%macro simulate_user_view(username=user_north);
  /* Lookup allowed region for this user */
  proc sql noprint;
    select allowed_region into :allowed_rgn trimmed
    from WORK.USER_ACCESS_MATRIX
    where username = "&username";
  quit;

  /* Apply the RLS filter */
  %if &allowed_rgn = ALL %then %do;
    /* Executive / Read-only sees all data */
    data WORK.USER_VIEW_&username;
      set WORK.FACT_SALES_FULL;
    run;
  %end;
  %else %do;
    /* Regional user sees only their region */
    data WORK.USER_VIEW_&username;
      set WORK.FACT_SALES_FULL;
      where region = "&allowed_rgn";
    run;
  %end;
%mend simulate_user_view;

/* Generate each user's view */
%simulate_user_view(username=user_north);
%simulate_user_view(username=user_south);
%simulate_user_view(username=user_exec);

/* ---------------------------------------------------------- */
/* RLS VERIFICATION TESTS                                     */
/* ---------------------------------------------------------- */

%macro rls_test(username=, expected_region=, expect_all=N);
  /* Get what this user sees */
  proc sql noprint;
    select count(distinct region) into :distinct_regions
    from WORK.USER_VIEW_&username;
    select count(*)               into :row_count
    from WORK.USER_VIEW_&username;
  quit;

  /* Count rows with forbidden regions */
  %if &expect_all = N %then %do;
    proc sql noprint;
      select count(*) into :forbidden_rows
      from WORK.USER_VIEW_&username
      where region ne "&expected_region";
    quit;
    %let status = %sysfunc(ifc(%sysevalf(&forbidden_rows = 0), PASS, FAIL));
  %end;
  %else %do;
    /* Executive sees all 5 regions */
    %let forbidden_rows = 0;
    %let status = %sysfunc(ifc(%sysevalf(&distinct_regions = 5), PASS, FAIL));
  %end;

  %put NOTE: ================================================;
  %put NOTE: RLS TEST: &username;
  %put NOTE:   Expected region : &expected_region;
  %put NOTE:   Rows visible    : &row_count;
  %put NOTE:   Distinct regions: &distinct_regions;
  %put NOTE:   Forbidden rows  : &forbidden_rows;
  %put NOTE:   STATUS          : &status;
  %put NOTE: ================================================;

  /* Log result */
  proc sql;
    insert into WORK.RLS_TEST_LOG values (
      "&username", "&expected_region", &row_count,
      &distinct_regions, &forbidden_rows, "&status", datetime()
    );
  quit;
%mend rls_test;

/* Create test log */
proc sql;
  create table WORK.RLS_TEST_LOG (
    username         char(20),
    expected_region  char(10),
    row_count        num,
    distinct_regions num,
    forbidden_rows   num,
    status           char(4),
    run_dt           num format=datetime20.
  );
quit;

/* Run RLS tests */
%rls_test(username=user_north, expected_region=North, expect_all=N);
%rls_test(username=user_south, expected_region=South, expect_all=N);
%rls_test(username=user_exec,  expected_region=ALL,   expect_all=Y);

/* ---------------------------------------------------------- */
/* DATA LEAKAGE — Export test                                 */
/* Verify that export of user_north view contains only North  */
/* ---------------------------------------------------------- */
title "Data Leakage Check: user_north export preview";
proc sql;
  select distinct region, count(*) as rows
  from WORK.USER_VIEW_user_north
  group by region;
quit;
title;
/* Expected: only 'North' row. Any other region = LEAKAGE DEFECT */

/* ---------------------------------------------------------- */
/* METADATA PERMISSIONS AUDIT PATTERN                         */
/* Document expected vs actual library permissions            */
/* ---------------------------------------------------------- */
data WORK.PERMISSION_AUDIT;
  length object_name $50 object_type $20 user_group $30
         expected_perm $20 actual_perm $20 status $4;
  infile datalines dlm='|';
  input object_name $ object_type $ user_group $
        expected_perm $ actual_perm $ status $;
  datalines;
SALES_LASR_LIB|Library|All Users|ReadMetadata|ReadMetadata|PASS
SALES_LASR_LIB|Library|DI_SVC_ACCT|WriteMetadata|WriteMetadata|PASS
HR_LASR_LIB|Library|Sales Users|No Access|ReadMetadata|FAIL
Revenue Dashboard|Report|Finance Group|ReadMetadata|ReadMetadata|PASS
Salary Report|Report|Sales Analysts|No Access|No Access|PASS
;
run;

title "Metadata Permission Audit";
proc print data=WORK.PERMISSION_AUDIT noobs; run;
title;

proc sql;
  title "Permission Audit — Failures Only";
  select * from WORK.PERMISSION_AUDIT where status = 'FAIL';
  title;
quit;

/* ---------------------------------------------------------- */
/* FINAL RLS TEST SUMMARY                                     */
/* ---------------------------------------------------------- */
title "RLS Test Results Summary";
proc print data=WORK.RLS_TEST_LOG noobs;
  var username expected_region row_count distinct_regions
      forbidden_rows status;
run;
title;

%put === DEMO 07 COMPLETE ===;
/* ============================================================
   PRODUCTION CHECKLIST (run manually in each user session):

   1. Log into SAS EG as user_north
      proc sql; select distinct region from MYLASRLIB.FACT_SALES; quit;
      → Expected: only 'North'

   2. Log into VA Viewer as user_north
      → Open Sales Dashboard
      → KPI Total should show only North regional total
      → Export to Excel → verify only North rows in file

   3. Log into SAS EG as user_north
      → Attempt direct LASR query for all regions
      → Expected: LASR RLS filters to North automatically

   4. Log into SAS EG as user_exec
      → All 5 regions visible
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */
