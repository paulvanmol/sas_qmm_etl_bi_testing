# Module 4 – Data Validation for Visual Analytics

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## LASR/CAS vs Source Validation · Aggregation Checks

**Duration:** 45 minutes | **Format:** Lecture + Hands-on Lab  
**Delivery slot:** 11:30–12:15

---

## SLIDE 1 — Title

# Data Validation for SAS Visual Analytics 7.5
### LASR/CAS vs Source · Aggregation Checks · Tolerance Rules

---

## SLIDE 2 — Why VA-Specific Validation?

### The VA Rendering Gap

VA 7.5 does not display raw data — it:
1. Queries LASR using **generated SAS code** (hidden from users)
2. Applies **implicit aggregations** (SUM, COUNT, AVG by default)
3. Applies **display rules** (colour thresholds, conditional formatting)
4. Applies **report-level and object-level filters**

**Testing risk:** A value displayed in a VA chart is the result of all four layers above. Any one of them can produce an incorrect visual output even if the underlying data is correct.

```
RAW DATA (correct) → LASR QUERY (correct) → AGGREGATION (wrong rule)
                                                      ↓
                               DISPLAYED VALUE IS WRONG ← but data is fine!
```

---

## SLIDE 3 — Validation Strategy

### Three-Level Validation Approach

```
LEVEL 1: SOURCE-TO-LASR VALIDATION
  Verify LASR contains exactly the right data from the DW.
  Focus: row counts, key totals, null rates.

LEVEL 2: LASR-TO-AGGREGATION VALIDATION
  Verify that VA's implicit aggregations match manually computed
  aggregations run directly against LASR.
  Focus: SUM, COUNT, AVG, DISTINCT COUNT per dimension.

LEVEL 3: AGGREGATION-TO-DISPLAY VALIDATION
  Verify that displayed chart/KPI values match the expected
  aggregation output.
  Focus: filter combinations, display rule thresholds.
```

---

## SLIDE 4 — Level 1: Source-to-LASR Validation

### Comparing DW to LASR

**Template macro for automated comparison:**

```sas
%macro validate_lasr_vs_dw(
  dw_lib   = DWLIB,
  dw_tbl   = FACT_SALES,
  las_lib  = MYLASRLIB,
  las_tbl  = FACT_SALES,
  key_col  = SALES_AMOUNT,
  tolerance= 0.001
);
  proc sql noprint;
    select count(*)          into :dw_rows  from &dw_lib..&dw_tbl;
    select count(*)          into :las_rows from &las_lib..&las_tbl;
    select sum(&key_col)     into :dw_sum   from &dw_lib..&dw_tbl;
    select sum(&key_col)     into :las_sum  from &las_lib..&las_tbl;
  quit;

  %let row_diff = %sysevalf(&dw_rows - &las_rows);
  %let sum_diff = %sysevalf((&dw_sum - &las_sum) / &dw_sum * 100);

  data WORK.LASR_VALIDATION_LOG;
    table     = "&dw_tbl";
    dw_rows   = &dw_rows;
    las_rows  = &las_rows;
    row_diff  = &row_diff;
    dw_sum    = &dw_sum;
    las_sum   = &las_sum;
    pct_diff  = &sum_diff;
    status    = ifc(abs(&sum_diff) <= &tolerance*100, "PASS", "FAIL");
    output;
  run;

  proc print data=WORK.LASR_VALIDATION_LOG; run;
%mend validate_lasr_vs_dw;

/* Run it */
%validate_lasr_vs_dw(
  dw_lib=DWLIB, dw_tbl=FACT_SALES,
  las_lib=MYLASRLIB, las_tbl=FACT_SALES,
  key_col=SALES_AMOUNT, tolerance=0.001
);
```

---

## SLIDE 5 — Level 2: Aggregation Checks

### Manual vs VA Aggregation Comparison

**Objective:** Verify that the value VA displays matches a manual calculation.

**Step 1: Manual calculation (run in SAS EG):**
```sas
/* Manual: Total Sales by Region, Year 2023 */
proc sql;
  select
    region,
    year(order_date) as yr,
    sum(sales_amount) as total_sales,
    count(*)          as order_count,
    avg(sales_amount) as avg_sale
  from MYLASRLIB.FACT_SALES
  where year(order_date) = 2023
  group by region, calculated yr
  order by region;
quit;
```

**Step 2:** Run the same report in VA with Region and Year=2023 filter.

**Step 3:** Compare VA displayed values to SAS output row by row.

**Pass criteria:** Values match to 2 decimal places.

---

## SLIDE 6 — Common Aggregation Test Cases

### What to Check

| VA Object | Test | Expected Behaviour |
|---|---|---|
| Bar chart (SUM) | Sum of metric = PROC SQL SUM | Exact match |
| KPI tile (COUNT) | Count = PROC SQL COUNT(*) | Exact match |
| Crosstab | Row/column totals = PROC SQL subtotals | Exact match |
| Time series | Point values match daily aggregation | Exact match |
| Geo map | Region totals match filtered aggregation | Exact match |
| Gauge | Threshold % = value / max * 100 | Within 0.1% |
| Calculated item | Custom formula in VA = SAS computation | Match to 4 d.p. |

**Special attention — Distinct Count:**
```sas
/* COUNTD in VA uses HyperLogLog approximation in LASR */
/* Manual exact count may differ by ~2% — document and accept */
select count(distinct customer_id) as exact_count
from MYLASRLIB.FACT_SALES;
/* Compare to VA COUNTD — acceptable variance ±2% */
```

---

## SLIDE 7 — Filter and Dimension Combination Tests

### Systematic Coverage

**Test matrix approach — use combinatorial coverage:**

| Region | Year | Product | Expected Rows | Expected Revenue |
|---|---|---|---|---|
| North | 2022 | All | 12,450 | $1,234,567 |
| North | 2023 | Electronics | 3,200 | $456,789 |
| South | ALL | ALL | 45,000 | $4,200,000 |
| ALL | 2021 | Clothing | 8,900 | $234,000 |
| (no filter) | (no filter) | (no filter) | 120,000 | $11,500,000 |

**Rule:** At minimum test the "no filter" base case plus all boundary combinations.

---

## SLIDE 8 — DEMO: Aggregation Validation Lab

### LAB EXERCISE (15 minutes)

**Setup:** Load `SASHELP.RETAIL` into LASR as `LASR.RETAIL_TEST`.

```sas
/* Load SASHELP.RETAIL to LASR */
data MYLASRLIB.RETAIL_TEST;
  set SASHELP.RETAIL;
run;
```

**Task 1:** Compute total `SALES` by `YEAR` manually.
```sas
proc sql;
  select year, sum(sales) as total_sales
  from MYLASRLIB.RETAIL_TEST
  group by year;
quit;
```

**Task 2:** Build a VA bar chart of SALES by YEAR.

**Task 3:** Compare values — do they match?

**Task 4:** Add a filter (YEAR >= 1990). Re-verify.

**Expected outcome:** All values match. Document any rounding differences.

---

## SLIDE 9 — Tolerance Rules and Acceptance Criteria

### Defining "Close Enough"

| Scenario | Acceptable Tolerance | Rationale |
|---|---|---|
| Financial KPIs (revenue, cost) | 0.00% (exact) | Regulatory, audit |
| Headcount / distinct counts | ±0.1% | HyperLogLog approximation |
| Trending/forecasting | ±2% | Statistical model inherent variance |
| Geospatial aggregations | ±1% | Coordinate rounding |
| Percentage calculations | ±0.01% | Floating point rounding |

**Document tolerance decisions in the Test Strategy (QMM-TS-001).**

---

## SLIDE 10 — Null and Missing Value Handling

### VA Treats Nulls Differently from SAS

| Scenario | SAS Behaviour | VA Behaviour |
|---|---|---|
| SUM with NULL | Ignores NULL | Ignores NULL (same) |
| COUNT(*) with NULL | Counts row | Counts row (same) |
| COUNT(column) with NULL | Excludes NULL | Excludes NULL (same) |
| Dimension with NULL | Shows in output | Shows as "(Missing)" |
| Filter = NULL | Requires IS NULL | Requires special config |

**Test:** Create a dataset with deliberate NULL values. Verify VA handles them as expected and "(Missing)" label is acceptable to business users.

```sas
/* Insert test nulls */
data MYLASRLIB.FACT_SALES_TEST;
  set MYLASRLIB.FACT_SALES;
  if _n_ <= 100 then region = .;  /* 100 rows with null region */
run;
/* Verify VA groups them as "(Missing)" */
```

---

## SLIDE 11 — SCD Type 2 Impact on VA Reporting

### Current-Record Filtering

When DW uses SCD Type 2 (history rows), VA reports must filter to current records only:

```sas
/* Without filter — shows historical + current (double counting!) */
select sum(sales) from MYLASRLIB.FACT_SALES;  /* WRONG for current report */

/* Correct: filter to current dimension records */
proc sql;
  select f.sales_amount, d.customer_name
  from MYLASRLIB.FACT_SALES f
  join MYLASRLIB.DIM_CUSTOMER d
    on f.customer_key = d.customer_key
   and d.current_flag = 'Y';   /* SCD Type 2 current record filter */
quit;
```

**VA test:** Confirm report uses a data item filter or pre-filtered LASR view that excludes historical dimension rows.

---

## SLIDE 12 — Module 4 Checklist

### Data Validation Sign-off Criteria

- [ ] LASR row count = DW row count (exact)
- [ ] LASR key metric totals = DW totals (within tolerance)
- [ ] All dimension values present in LASR
- [ ] NULL handling documented and accepted by business
- [ ] Aggregation checks passed for all VA report objects
- [ ] Filter combinations tested (min 5 combinations per report)
- [ ] DISTINCT COUNT variance documented (HyperLogLog)
- [ ] SCD Type 2 current-record filter verified
- [ ] Tolerance thresholds approved in Test Strategy

---

## SLIDE 13 — Module 4 Checkpoint

### Discussion Questions

1. How do you handle the HyperLogLog approximation for DISTINCT COUNT in your reports?
2. Do your VA reports apply SCD Type 2 filters at the report level or the LASR view level?
3. What is your current process for verifying a KPI after a LASR reload?

**Next (after lunch):** Module 5 — Report QA

---

*Module 4 | SAS QMM ETL & BI Testing Workshop*
