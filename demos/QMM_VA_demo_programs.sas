/* ============================================================
   QMM_VA_demo_programs.sas
   SAS QMM & VA Testing Workshop — Consolidated Demo Programs
   Sections 00–10, one section per demo (D1–D10)

   Platform : SAS 9.4
   Authors  : Workshop facilitator team
   Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing

   BEFORE RUNNING:
     1. Set &root to your workshop folder (e.g. D:\Workshop\sas_qmm_etl_bi_testing)
     2. Set &lasrhost, &lasrport, &lasrtag to your LASR details
     3. Run Section 00 first (data generation)
     4. Run remaining sections in order, or individually per demo
   ============================================================ */

/* ---- Global macro variables -------------------------------- */
%let root     = D:\Workshop\sas_qmm_etl_bi_testing;          /* adapt to your environment */
%let lasrhost = sasbap.demo.sas.com;     /* your LASR server hostname */
%let lasrport = 10011;                /* your LASR port            */
%let lasrtag  = HPS;             /* your LASR tag             */
%let nrows    = 50000;                /* 50k for demos; 10M for D9 */

/* ---- Library assignments ----------------------------------- */
options dlcreatedir;
libname data "&root\data";
libname SRC  "&root\data\src";
libname MART "&root\data\mart";
libname CTL  "&root\data\ctl";
libname PERF "&root\data\perf";

libname LASRLIB sasiola
  host = "&lasrhost"
  port = &lasrport
  tag  = "&lasrtag";

options fullstimer msglevel=i;


/* ============================================================
   SECTION 00 — Setup and Data Generation
   Creates all source tables with planted defects.
   Run with nrows=50000 for demos; nrows=10000000 for D9.
   ============================================================ */
  /* -- Reference tables --------------------------------------- */
  data MART.ORGANISATIONS;
    length ORG_ID $6 ORG_NAME $40 REGION $10;
    infile cards dlm='|';
    input ORG_ID $ ORG_NAME $ REGION $;
    cards;
  O001|Alpha Corp|North
  O002|Beta Ltd|South
  O003|Gamma Inc|East
  O004|Delta SA|West
  ;
  run;

  data MART.CATEGORIES;
    length CAT_CODE $10 CAT_NAME $40;
    infile cards dlm='|';
    input CAT_CODE $ CAT_NAME $;
    cards;
  CAT_A|Category A
  CAT_B|Category B
  CAT_C|Category C
  CAT_D|Category D
  ;
  run;

  /* ORG_RATES: boundary rows for display-rule testing (D6) */
  data MART.ORG_RATES;
    length ORG_ID $6 ORG_NAME $40;
    infile cards dlm='|';
    input ORG_ID $ ORG_NAME $ COMPLETION_RATE;
    cards;
  O001|Alpha Corp|94.99
  O002|Beta Ltd|95.00
  O003|Gamma Inc|95.01
  O004|Delta SA|.
  ;
  run;
%macro section00(nrows=50000);

  /* -- Source transactions with 5 planted defects ------------ */
  data SRC.TRANSACTIONS;
    call streaminit(42);
    length TRX_ID $20 ORG_ID $6 CATEGORY $10 STATUS $1;
    array orgs[4] $6 _temporary_ ('O001','O002','O003','O004');
    array cat_[4] $10 _temporary_ ('CAT_A','CAT_B','CAT_C','CAT_D');

    do i = 1 to &nrows;
      TRX_ID   = cats('TRX-'||put(i,z7.));
      ORG_ID   = orgs[ceil(rand('uniform')*4)];
      CATEGORY = cat_[ceil(rand('uniform')*4)];
      AMOUNT   = round(rand('uniform')*1000, 0.01);
      TRX_DATE = '01JAN2024'd + floor(rand('uniform')*730);
      STATUS   = ifc(rand('uniform') > 0.05, 'A', 'I');
      COMPLETED= (rand('uniform') > 0.05);
      output;
    end;

    /* ---- Plant 5 defects ----------------------------------- */
    /* 1: Duplicate key */
    TRX_ID='TRX-0000001'; ORG_ID='O001'; CATEGORY='CAT_A';
    AMOUNT=100; TRX_DATE='15MAR2026'd; STATUS='A'; output;

    /* 2: Unknown organisation */
    TRX_ID='TRX-9999901'; ORG_ID='O999'; CATEGORY='CAT_A';
    AMOUNT=200; TRX_DATE='15MAR2026'd; STATUS='A'; output;

    /* 3: Missing ORG_ID */
    TRX_ID='TRX-9999902'; ORG_ID=''; CATEGORY='CAT_B';
    AMOUNT=300; TRX_DATE='15MAR2026'd; STATUS='A'; output;

    /* 4: Invalid category */
    TRX_ID='TRX-9999903'; ORG_ID='O001'; CATEGORY='CAT_Z';
    AMOUNT=400; TRX_DATE='15MAR2026'd; STATUS='A'; output;

    /* 5: Negative amount */
    TRX_ID='TRX-9999904'; ORG_ID='O002'; CATEGORY='CAT_B';
    AMOUNT=-50; TRX_DATE='15MAR2026'd; STATUS='A'; output;

    drop i;
    format TRX_DATE date9.;
  run;

  /* -- Reference ETL (simulate what DI Studio job does) ------- */
  data MART.FACT_TRX MART.REJECT_TRX;
    set SRC.TRANSACTIONS;
    length REJECT_REASON $40 RUN_ID $30 LOAD_DTTM 8;
    RUN_ID   = "RUN-"||put(datetime(),datetime15.);
    LOAD_DTTM= datetime();
    format LOAD_DTTM datetime20.;

    /* Validation rules */
    if missing(TRX_ID)                        then REJECT_REASON='MISSING_TRX_ID';
    else if missing(ORG_ID)                   then REJECT_REASON='MISSING_ORG';
    else if AMOUNT < 0                        then REJECT_REASON='NEGATIVE_AMOUNT';
    else if CATEGORY not in
      ('CAT_A','CAT_B','CAT_C','CAT_D')       then REJECT_REASON='INVALID_CATEGORY';

    /* Duplicate check (simplified — flag second occurrence) */
    /* Full de-dup handled below via PROC SORT + NODUPKEY    */
    if REJECT_REASON ne '' then output MART.REJECT_TRX;
    else output MART.FACT_TRX;
  run;

  /* Remove duplicates from valid set */
  proc sort data=MART.FACT_TRX nodupkey; by TRX_ID; run;

  title "Section 00 complete";
  proc sql;
    select 'SRC.TRANSACTIONS' as tbl, count(*) as rows from SRC.TRANSACTIONS
    union all
    select 'MART.FACT_TRX',           count(*)        from MART.FACT_TRX
    union all
    select 'MART.REJECT_TRX',         count(*)        from MART.REJECT_TRX;
  quit;
  title;
%mend section00;
%section00(nrows=&nrows);


/* ============================================================
   SECTION 01 — Quality Plan: Risk Scoring
   Demo: Module 1 — SAS Testing Methodology
   ============================================================ */
data CTL.QUALITY_RISK_REGISTER;
  length component $60 risk_description $100
         impact likelihood risk_score 8 test_type $30 owner $40;
  impact=5; likelihood=3; risk_score=impact*likelihood;
  component    ="KPI-01 Distinct transactions";
  risk_description="Wrong aggregation type (Sum vs Distinct count)";
  test_type    ="Visual QA + Data validation";
  owner        ="VA developer";
  output;

  impact=4; likelihood=2; risk_score=impact*likelihood;
  component    ="ETL reject handling";
  risk_description="Rejects not accounted for in reconciliation";
  test_type    ="Integration test + Reconciliation";
  owner        ="ETL lead";
  output;

  impact=5; likelihood=4; risk_score=impact*likelihood;
  component    ="Row-level security";
  risk_description="User sees data from other organisations";
  test_type    ="Security test";
  owner        ="Security team";
  output;
run;

title "Quality Risk Register — sorted by risk score";
proc sort data=CTL.QUALITY_RISK_REGISTER out=work.risks;
  by descending risk_score;
run;
proc print data=work.risks noobs; run;
title;


/* ============================================================
   SECTION 02 — Reusable Reconciliation Macro
   Demo: D2 — Reconciliation macro
   ============================================================ */
%let run_id = %sysfunc(compress(%sysfunc(datetime(),datetime15.)));

/* Create control table if not exists */
proc sql;
  create table CTL.RECON_CONTROL (
    run_id    char(30),
    stage     char(40),
    check     char(20),
    status    char(4),
    detail    char(200),
    run_dttm  num format=datetime20.
  );
quit;

%macro recon(src=, tgt=, rej=, key=, measure=, by=, tol=0.01, stage=);
  proc sql noprint;
    select count(*), sum(&measure)
      into :s_n trimmed, :s_sum trimmed from &src;
    select count(*), sum(&measure)
      into :t_n trimmed, :t_sum trimmed from &tgt;
    %if %length(&rej) %then %do;
      select count(*), sum(&measure)
        into :r_n trimmed, :r_sum trimmed from &rej;
    %end;
    %else %do; %let r_n=0; %let r_sum=0; %end;
  quit;

  %let row_ok = %sysevalf(&s_n = %sysevalf(&t_n + &r_n));
  %let sum_ok = %sysevalf(%sysfunc(abs(
    %sysevalf(&s_sum - %sysevalf(&t_sum + &r_sum)))) <= &tol);

  data work._recon;
    length run_id $30 stage $40 check $20 status $4 detail $200;
    run_id="&run_id"; run_dttm=datetime(); format run_dttm datetime20.;
    stage="&stage";
    check="ROW_BALANCE";
    status=ifc(&row_ok,"PASS","FAIL");
    detail=cats("src=",&s_n," tgt=",&t_n," rej=",&r_n);
    output;
    check="MEASURE_BALANCE";
    status=ifc(&sum_ok,"PASS","FAIL");
    detail=cats("src=",&s_sum," tgt=",&t_sum," rej=",&r_sum);
    output;
  run;
  proc append base=CTL.RECON_CONTROL data=work._recon force; run;

  %let fail_n=0;
  proc sql noprint;
    select count(*) into :fail_n from work._recon where status="FAIL";
  quit;
  %if &fail_n > 0 %then %do;
    %put ERROR: Reconciliation FAILED at stage &stage — aborting.;
    %abort cancel;
  %end;
  %else %put NOTE: Reconciliation PASSED at stage &stage;
%mend recon;

/* Run with reject table — all PASS */
%recon(src=SRC.TRANSACTIONS, tgt=MART.FACT_TRX, rej=MART.REJECT_TRX,
       key=TRX_ID, measure=AMOUNT, by=ORG_ID, tol=0.01,
       stage=SOURCE_TO_MART);

title "RECON_CONTROL after Run 1 (with rejects — all PASS)";
proc print data=CTL.RECON_CONTROL noobs; run; title;


/* ============================================================
   SECTION 03 — DQ History and Monitoring
   Demo: D3 — Data quality monitoring
   ============================================================ */
data CTL.DQ_RULES;
  length RULE_ID $6 DIMENSION $15 DESCRIPTION $60
         THRESHOLD 8 OWNER $40;
  infile datalines dlm='|';
  input RULE_ID $ DIMENSION $ DESCRIPTION $ THRESHOLD OWNER $;
  datalines;
DQ01|Completeness|TRX_ID not null|100|ETL Lead
DQ02|Validity|AMOUNT > 0|99|ETL Lead
DQ03|Uniqueness|TRX_ID unique per load|99.5|Data Steward
DQ04|Validity|CATEGORY in reference list|100|Data Steward
DQ05|Timeliness|Load within 06:00 SLA|100|Operations
;
run;

data CTL.DQ_HISTORY;
  call streaminit(42);
  set CTL.DQ_RULES;
  do day = -119 to 0;
    CHECK_DATE = today() + day;
    if RULE_ID='DQ03' and day=-6
      then PASS_RATE = 98.1;        /* planted breach */
    else PASS_RATE = min(100,
      THRESHOLD - rand('uniform')*0.3);
    output;
  end;
  format CHECK_DATE date9.;
  drop day;
run;

title "DQ Breaches";
proc sql;
  select h.RULE_ID, h.DIMENSION, h.CHECK_DATE,
         h.PASS_RATE format=8.2,
         r.THRESHOLD format=8.2, r.OWNER
  from CTL.DQ_HISTORY h join CTL.DQ_RULES r
    on h.RULE_ID=r.RULE_ID
  where h.PASS_RATE < r.THRESHOLD
  order by h.CHECK_DATE desc;
quit; title;

/* Load to LASR */
data LASRLIB.DQ_HISTORY; set CTL.DQ_HISTORY; run;
data LASRLIB.DQ_RULES;   set CTL.DQ_RULES;   run;


/* ============================================================
   SECTION 04 — KPI Trace: MART vs LASR vs VA
   Demo: D4 — Trace one KPI end to end
   ============================================================ */
title "KPI-01 on MART — distinct active transactions, March 2026";
proc sql;
  select count(distinct TRX_ID) as kpi_mart label="Distinct TRX (MART)"
  from MART.FACT_TRX
  where STATUS='A'
    and year(TRX_DATE)=2026 and month(TRX_DATE)=3;
quit; title;

title "KPI-01 on LASR — should equal MART";
proc sql;
  select count(distinct TRX_ID) as kpi_lasr label="Distinct TRX (LASR)"
  from LASRLIB.FACT_TRX
  where STATUS='A'
    and year(TRX_DATE)=2026 and month(TRX_DATE)=3;
quit; title;


/* ============================================================
   SECTION 05 — LASR vs Source Aggregation Checks
   Demo: D5 — Source vs LASR and aggregation checks
   ============================================================ */
proc imstat data=LASRLIB.FACT_TRX; tableinfo; columninfo; run;

%recon(src=MART.FACT_TRX, tgt=LASRLIB.FACT_TRX,
       key=TRX_ID, measure=AMOUNT, by=ORG_ID, tol=0.01,
       stage=MART_TO_LASR);

/* Reproduce bar chart: sum amount by category */
title "Bar chart: Sum of Amount by Category";
proc sql;
  select CATEGORY, sum(AMOUNT) as total format=comma15.2
  from LASRLIB.FACT_TRX group by CATEGORY order by total desc;
quit; title;

/* Weighted avg vs avg-of-averages */
proc sql;
  title "Weighted completion rate (correct business definition)";
  select sum(COMPLETED)/count(*)*100 as weighted_pct format=8.2
  from LASRLIB.FACT_TRX;

  title "Avg-of-averages (VA calculated item — may differ)";
  select mean(org_avg) as avg_of_avgs format=8.2
  from (select ORG_ID, mean(COMPLETED)*100 as org_avg
        from LASRLIB.FACT_TRX group by ORG_ID);
  title;
quit;


/* ============================================================
   SECTION 06 — Visual QA Support
   Demo: D6 — Display rule boundary test
   ============================================================ */
/* Boundary rows already in MART.ORG_RATES from Section 00 */
data LASRLIB.ORG_RATES; set MART.ORG_RATES; run;

title "Display rule boundary test data";
proc print data=MART.ORG_RATES noobs; run; title;


/* ============================================================
   SECTION 07 — Interaction Test Support
   Demo: D7 — Interaction path test
   ============================================================ */
%let test_region = North;
%let test_year   = 2026;
%let test_month  = 3;

title "Path 1 check: &test_region, &test_year-&test_month KPI";
proc sql;
  select count(distinct f.TRX_ID) as kpi_check
  from LASRLIB.FACT_TRX f
  join MART.ORGANISATIONS o on f.ORG_ID=o.ORG_ID
  where o.REGION="&test_region" and f.STATUS='A'
    and year(f.TRX_DATE)=&test_year
    and month(f.TRX_DATE)=&test_month;
quit; title;


/* ============================================================
   SECTION 08 — Export Reconciliation
   Demo: D8 — Export reconciliation
   ============================================================ */
%let export_file = &root\exports\TC042_userB.xlsx;

/* Import the VA Excel export */
proc import datafile="&export_file"
  out=work.va_export dbms=xlsx replace;
  getnames=yes;
run;

title "Export columns — check for restricted column";
proc contents data=work.va_export varnum; run; title;

/* Expected South totals */
proc sql;
  create table work.expected_south as
    select f.CATEGORY,
           sum(f.AMOUNT) as total_amount,
           count(*)      as row_count
    from LASRLIB.FACT_TRX f
    join MART.ORGANISATIONS o on f.ORG_ID=o.ORG_ID
    where o.REGION='South'
    group by f.CATEGORY order by f.CATEGORY;
quit;

title "PROC COMPARE: export vs expected South totals";
proc compare base=work.expected_south
             compare=work.va_export
             criterion=0.01; id CATEGORY; run;
title;


/* ============================================================
   SECTION 09 — Performance: 10M Row Generation and Timing
   Demo: D9 — 10M-row performance baseline
   Set nrows=10000000 for the full performance demo.
   ============================================================ */
%let nrows_perf = 1000000; /* Change to 10000000 for full test */

data perf.big_orders;
  call streaminit(42);
  length region $5;
  do id=1 to &nrows_perf;
    region      = scan("North South East West", ceil(rand('uniform')*4));
    customer_id = ceil(rand('uniform')*500000);
    category    = scan("CAT_A CAT_B CAT_C CAT_D", ceil(rand('uniform')*4));
    amount      = round(rand('uniform')*1000, .01);
    order_date  = '01JAN2023'd + floor(rand('uniform')*730);
    completed   = (rand('uniform') > 0.05);
    output;
  end;
  format order_date date9.;
run;

%let t0 = %sysfunc(datetime());
data LASRLIB.FACT_TRX_10M;
  set perf.big_orders
    (keep=region customer_id category amount order_date completed);
run;
%put NOTE: LASR load = %sysevalf(%sysfunc(datetime())-&t0) seconds;

proc imstat data=LASRLIB.FACT_TRX_10M; tableinfo; run;

/* Timed filter query */
%let t1 = %sysfunc(datetime());
proc sql noprint;
  select count(*), sum(amount) into :n, :tot
  from LASRLIB.FACT_TRX_10M where region='North';
quit;
%put NOTE: Region filter = %sysevalf(%sysfunc(datetime())-&t1) s  n=&n;


/* ============================================================
   SECTION 10 — Security Test: Per-User Query Pattern
   Demo: D10 — Two-user row-level security test
   Run each block in a SAS session authenticated as that user.
   ============================================================ */

/* -- User A: expect North only ------------------------------ */
title "Security check: User A (expect North only)";
proc sql;
  select region, count(*) as n, sum(amount) as total format=comma15.2
  from LASRLIB.FACT_TRX_10M group by region order by region;
quit; title;

/* -- User B (before fix): expect South + East -------------- */
title "Security check: User B before fix (expect South+East planted)";
proc sql;
  select region, count(*) as n, sum(amount) as total format=comma15.2
  from LASRLIB.FACT_TRX_10M group by region order by region;
quit; title;

/* ============================================================
   END OF QMM_VA_demo_programs.sas
   Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing
   ============================================================ */
