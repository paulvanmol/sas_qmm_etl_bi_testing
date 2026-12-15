/* ============================================================
   DEMO 05 – Aggregation Validation for VA Reports
   Module 4: Data Validation for VA
   Workshop: SAS QMM ETL & BI Testing Workshop
   Platform: SAS 9.4
   ============================================================
   PURPOSE:
     Validate that VA report aggregations match manual SAS
     computations. Tests SUM, COUNT, AVG, DISTINCT COUNT,
     and calculated items across filter combinations.

   INSTRUCTOR STEPS:
     1. Run SETUP to create the LASR proxy table
     2. Run each aggregation check
     3. Compare output values to what VA displays
     4. Note the HyperLogLog COUNTD approximation demo
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */

/* ---------------------------------------------------------- */
/* SETUP — Load SASHELP.RETAIL as the LASR proxy              */
/* ---------------------------------------------------------- */
data WORK.LASR_RETAIL;
  set SASHELP.RETAIL;
  /* Add synthetic dimensions for richer testing */
  length region $10 channel $15;
  if mod(_n_, 3) = 0 then region  = 'North';
  else if mod(_n_, 3) = 1 then region = 'South';
  else region  = 'East';

  if mod(_n_, 2) = 0 then channel = 'Online';
  else channel = 'In-Store';

  customer_id = ceil(ranuni(42) * 100); /* 100 unique customers */
  sales_value = sales;
  drop sales;
run;

/* ---------------------------------------------------------- */
/* AGGREGATION CHECK 1 — Total Sales (no filter)              */
/* This value should match the VA KPI "Total Sales"           */
/* ---------------------------------------------------------- */
title "AGG CHECK 1: Total Sales — No Filter";
proc sql;
  select
    count(*)              as total_rows    label='Row Count',
    sum(sales_value)      as total_sales   label='Total Sales'
                          format=comma20.2,
    avg(sales_value)      as avg_sale      label='Avg Sale'
                          format=comma10.2,
    min(sales_value)      as min_sale      label='Min Sale'
                          format=comma10.2,
    max(sales_value)      as max_sale      label='Max Sale'
                          format=comma10.2
  from WORK.LASR_RETAIL;
quit;
title;
/* Compare these values to the VA report KPI tiles */

/* ---------------------------------------------------------- */
/* AGGREGATION CHECK 2 — Sales by Year                        */
/* VA Bar Chart: x=Year, y=SUM(sales_value)                   */
/* ---------------------------------------------------------- */
title "AGG CHECK 2: Total Sales by Year";
proc sql;
  select
    year              as report_year,
    count(*)          as row_count,
    sum(sales_value)  as total_sales format=comma20.2
  from WORK.LASR_RETAIL
  group by calculated report_year
  order by calculated report_year;
quit;
title;

/* ---------------------------------------------------------- */
/* AGGREGATION CHECK 3 — Sales by Year AND Region             */
/* VA Crosstab: rows=Year, cols=Region                        */
/* ---------------------------------------------------------- */
title "AGG CHECK 3: Sales by Year and Region";
proc tabulate data=WORK.LASR_RETAIL format=comma15.2;
  class year region;
  var sales_value;
  table year, region * sales_value * sum;
run;
title;

/* ---------------------------------------------------------- */
/* AGGREGATION CHECK 4 — Filtered: Year = 1993, Region=North  */
/* Match a specific VA filter combination                     */
/* ---------------------------------------------------------- */
title "AGG CHECK 4: Year=1993, Region=North";
proc sql;
  select
    year, region,
    count(*)          as row_count,
    sum(sales_value)  as total_sales format=comma15.2,
    avg(sales_value)  as avg_sales   format=comma10.2
  from WORK.LASR_RETAIL
  where year = 1993 and region = 'North'
  group by year, region;
quit;
title;

/* ---------------------------------------------------------- */
/* AGGREGATION CHECK 5 — DISTINCT COUNT (HyperLogLog note)    */
/* VA uses COUNTD which is approximate in LASR (HyperLogLog)  */
/* ---------------------------------------------------------- */
title "AGG CHECK 5: Distinct Customer Count (Exact vs Approximate)";
proc sql;
  /* Exact count — this is what PROC SQL gives */
  select count(distinct customer_id) as exact_distinct_customers
  from WORK.LASR_RETAIL;
quit;
title;

%put NOTE: ======================================================;
%put NOTE: DISTINCT COUNT GUIDANCE:;
%put NOTE:   PROC SQL gives EXACT distinct count;
%put NOTE:   VA LASR COUNTD uses HyperLogLog approximation;
%put NOTE:   Expected variance: up to 2%% of true value;
%put NOTE:   Document this in Test Strategy (QMM-TS-001);
%put NOTE:   Accept if within tolerance agreed with business;
%put NOTE: ======================================================;

/* ---------------------------------------------------------- */
/* AGGREGATION CHECK 6 — Calculated Item validation           */
/* VA Calculated Item: "Sales per Customer"                    */
/*   = SUM(sales_value) / COUNT(DISTINCT customer_id)         */
/* ---------------------------------------------------------- */
title "AGG CHECK 6: Calculated Item — Sales per Customer by Year";
proc sql;
  select
    year,
    sum(sales_value)               as total_sales   format=comma15.2,
    count(distinct customer_id)    as unique_custs,
    sum(sales_value) /
      count(distinct customer_id)  as sales_per_cust format=comma10.2
  from WORK.LASR_RETAIL
  group by year
  order by year;
quit;
title;
/* Compare "sales_per_cust" to the VA calculated item value */

/* ---------------------------------------------------------- */
/* AGGREGATION CHECK 7 — NULL handling                        */
/* Insert some NULLs and verify VA handles them               */
/* ---------------------------------------------------------- */
data WORK.LASR_WITH_NULLS;
  set WORK.LASR_RETAIL;
  if _n_ <= 10 then sales_value = .;  /* 10 null sales */
  if _n_ <= 5  then region = '';      /* 5 null regions */
run;

title "AGG CHECK 7a: SUM with NULLs (NULLs excluded from sum)";
proc sql;
  select
    count(*)              as total_rows,
    count(sales_value)    as non_null_rows,
    sum(sales_value)      as total_sales format=comma15.2
  from WORK.LASR_WITH_NULLS;
quit;
title;

title "AGG CHECK 7b: NULL Region — Shows as (Missing) in VA";
proc freq data=WORK.LASR_WITH_NULLS; tables region / missing; run;
title;

/* ---------------------------------------------------------- */
/* TOLERANCE VALIDATION SUMMARY                               */
/* ---------------------------------------------------------- */
data WORK.AGGREGATION_VALIDATION;
  length check_name $50 manual_value va_value status $4 note $100;
  /* Populate this manually after comparing to VA report */
  /* Example — instructor fills in VA values during demo  */
  check_name   = "Total Sales (no filter)";
  manual_value = .;   /* populated from Check 1 output */
  va_value     = .;   /* read from VA KPI tile */
  status       = "TBD";
  note         = "Instructor enters VA value during demo";
  output;

  check_name   = "Total Sales Year=1993 Region=North";
  manual_value = .;
  va_value     = .;
  status       = "TBD";
  note         = "From Check 4";
  output;
run;

title "Aggregation Validation Tracking Table";
proc print data=WORK.AGGREGATION_VALIDATION noobs; run;
title;

%put === DEMO 05 COMPLETE ===;
/* ============================================================
   INSTRUCTOR NOTES:
   1. Run each check, note the values
   2. Open the VA Retail Dashboard (loaded from LASR_RETAIL)
   3. Compare each VA value to the PROC SQL output
   4. Enter actual VA values in AGGREGATION_VALIDATION table
   5. Any discrepancy triggers a defect investigation
   ============================================================ */
/* Repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing */
