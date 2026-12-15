/* ============================================================
   DEMO 06 – Performance Testing with Large Datasets
   Module 8: Performance Testing
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4
   ============================================================
   PURPOSE:
     Generate a 10M-row test dataset and benchmark:
       - ETL sort/join/aggregate performance
       - Filter query response times
       - Partition vs non-partition query comparison
     All timings written to WORK.PERF_LOG.

   INSTRUCTOR NOTE:
     This script may take 3-5 minutes to run with 10M rows.
     For classroom demo reduce to 1M rows (&target_rows=1000000).
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

options fullstimer msglevel=i;

/* ---------------------------------------------------------- */
/* SETUP — Control parameters                                 */
/* ---------------------------------------------------------- */
%let target_rows = 1000000;   /* Set to 10000000 for full test */
%let seed        = 42;

/* ---------------------------------------------------------- */
/* UTILITY MACRO — capture elapsed time from SAS log          */
/* ---------------------------------------------------------- */
%macro timer_start(label=);
  %global _t_start_&label;
  %let _t_start_&label = %sysfunc(datetime());
  %put NOTE: TIMER START [&label] at %sysfunc(datetime(),datetime20.);
%mend timer_start;

%macro timer_stop(label=, desc=);
  %let _t_end = %sysfunc(datetime());
  %let _elapsed = %sysevalf(&_t_end - &&_t_start_&label);
  %put NOTE: TIMER STOP  [&label] elapsed=&_elapsed seconds — &desc;

  proc sql;
    insert into WORK.PERF_LOG values (
      "&label", "&desc", &_elapsed, datetime()
    );
  quit;
%mend timer_stop;

/* Create perf log table */
proc sql;
  create table WORK.PERF_LOG (
    test_id     char(30),
    description char(100),
    elapsed_sec num,
    run_dt      num format=datetime20.
  );
quit;

/* ---------------------------------------------------------- */
/* STEP 1 — Generate large fact table                         */
/* ---------------------------------------------------------- */
%timer_start(label=GENERATE);
data WORK.LARGE_FACT (drop=i);
  call streaminit(&seed);
  length region $10 product_cat $20 channel $10;
  array regions[5]      $10 _temporary_ ('North' 'South' 'East' 'West' 'Central');
  array products[8]     $20 _temporary_ ('Electronics' 'Clothing' 'Food'
                                          'Furniture' 'Sports' 'Books'
                                          'Toys' 'Tools');
  array channels[2]     $10 _temporary_ ('Online' 'InStore');

  do i = 1 to &target_rows;
    order_id     = i;
    region       = regions[ceil(rand('uniform') * 5)];
    product_cat  = products[ceil(rand('uniform') * 8)];
    channel      = channels[ceil(rand('uniform') * 2)];
    order_date   = '01JAN2020'd + floor(rand('uniform') * 2190); /* 6 years */
    year         = year(order_date);
    quarter      = qtr(order_date);
    sales_amount = round(rand('uniform') * 5000 + 50, 0.01);
    quantity     = ceil(rand('uniform') * 50);
    customer_id  = ceil(rand('uniform') * 200000); /* 200K unique customers */
    output;
  end;
run;
%timer_stop(label=GENERATE, desc=Generate &target_rows rows);

proc sql noprint;
  select count(*) into :actual_rows from WORK.LARGE_FACT;
quit;
%put NOTE: Generated &actual_rows rows.;

/* ---------------------------------------------------------- */
/* STEP 2 — Simple aggregation (no filter)                    */
/* ---------------------------------------------------------- */
%timer_start(label=AGG_NOFILT);
proc sql;
  select region, sum(sales_amount) as total_sales,
         count(*) as row_count
  from WORK.LARGE_FACT
  group by region
  order by region;
quit;
%timer_stop(label=AGG_NOFILT, desc=Aggregate by region - no filter);

/* ---------------------------------------------------------- */
/* STEP 3 — Filter on a non-indexed column (simulate slow)    */
/* ---------------------------------------------------------- */
%timer_start(label=FILT_NOPART);
proc sql noprint;
  select count(*), sum(sales_amount) into :cnt, :tot
  from WORK.LARGE_FACT
  where product_cat = 'Electronics';
quit;
%timer_stop(label=FILT_NOPART, desc=Filter product_cat=Electronics (no partition));
%put NOTE: Electronics rows=&cnt  total_sales=&tot;

/* ---------------------------------------------------------- */
/* STEP 4 — Sort the dataset (expensive operation at volume)  */
/* ---------------------------------------------------------- */
%timer_start(label=SORT_FULL);
proc sort data=WORK.LARGE_FACT out=WORK.LARGE_FACT_SORTED;
  by year region;
run;
%timer_stop(label=SORT_FULL, desc=Full sort by year region);

/* ---------------------------------------------------------- */
/* STEP 5 — Simulate partition filter (using sorted data)     */
/*           In LASR, partition key queries are ~10x faster   */
/* ---------------------------------------------------------- */
%timer_start(label=FILT_PART);
proc sql noprint;
  select count(*), sum(sales_amount) into :cnt, :tot
  from WORK.LARGE_FACT_SORTED
  where year = 2023;           /* year is the "partition key" */
quit;
%timer_stop(label=FILT_PART, desc=Filter year=2023 (sorted - simulates partition));
%put NOTE: Year=2023 rows=&cnt  total_sales=&tot;

/* ---------------------------------------------------------- */
/* STEP 6 — Complex join (simulates a VA report with dims)    */
/* ---------------------------------------------------------- */
/* Create a small dimension table */
data WORK.DIM_REGION;
  length region $10 region_mgr $30 target_sales num;
  infile datalines dlm=',';
  input region $ region_mgr $ target_sales;
  datalines;
North,Alice Smith,5000000
South,Bob Jones,4500000
East,Carol White,4000000
West,David Brown,4800000
Central,Eve Davis,3500000
;
run;

%timer_start(label=JOIN_DIM);
proc sql;
  create table WORK.ENRICHED_FACT as
  select f.*, d.region_mgr, d.target_sales,
         f.sales_amount / d.target_sales * 100 as pct_of_target
  from WORK.LARGE_FACT f
  join WORK.DIM_REGION d on f.region = d.region;
quit;
%timer_stop(label=JOIN_DIM, desc=Join large fact to region dimension);

/* ---------------------------------------------------------- */
/* STEP 7 — Aggregation with GROUP BY multiple dimensions     */
/* ---------------------------------------------------------- */
%timer_start(label=AGG_MULTI);
proc sql;
  select year, region, product_cat,
         count(*)              as orders,
         sum(sales_amount)     as revenue      format=comma20.2,
         avg(sales_amount)     as avg_order    format=comma10.2,
         count(distinct customer_id) as uniq_custs
  from WORK.LARGE_FACT
  group by year, region, product_cat
  order by year, region, product_cat;
quit;
%timer_stop(label=AGG_MULTI, desc=Multi-dim aggregation year x region x product);

/* ---------------------------------------------------------- */
/* PERFORMANCE REPORT                                         */
/* ---------------------------------------------------------- */
title "Performance Test Results — &target_rows Rows";
proc print data=WORK.PERF_LOG noobs;
  var test_id description elapsed_sec;
  format elapsed_sec 8.2;
run;
title;

/* Performance assessment against SLAs */
proc sql;
  title "Performance Assessment vs SLA";
  select test_id, description,
         elapsed_sec format=8.2,
         case
           when test_id='GENERATE'   and elapsed_sec <= 120 then 'PASS'
           when test_id='AGG_NOFILT' and elapsed_sec <=  10 then 'PASS'
           when test_id='FILT_NOPART'and elapsed_sec <=  15 then 'PASS'
           when test_id='SORT_FULL'  and elapsed_sec <= 300 then 'PASS'
           when test_id='FILT_PART'  and elapsed_sec <=   5 then 'PASS'
           when test_id='JOIN_DIM'   and elapsed_sec <=  30 then 'PASS'
           when test_id='AGG_MULTI'  and elapsed_sec <=  30 then 'PASS'
           else 'REVIEW'
         end as sla_status
  from WORK.PERF_LOG;
  title;
quit;

%put === DEMO 06 COMPLETE ===;
/* ============================================================
   EXPECTED PATTERN (1M rows on modern hardware):
     GENERATE    : ~5-10s
     AGG_NOFILT  : ~2-5s
     FILT_NOPART : ~2-5s (full scan)
     SORT_FULL   : ~15-30s (expensive!)
     FILT_PART   : ~1-3s (uses sort order = faster)
     JOIN_DIM    : ~5-15s
     AGG_MULTI   : ~5-10s

   KEY TEACHING POINT:
     Sort/partition alignment is the biggest performance lever.
     In LASR, partition by the most-filtered column (usually date/year).
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */
