# Module 6 – Interaction Testing

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## Prompts · Filters · Drill-Down · Navigation · Parameter-Driven Reports

**Duration:** 45 minutes | **Format:** Lecture + Hands-on Lab  
**Delivery slot:** 13:45–14:30

---

## SLIDE 1 — Title

# Interaction Testing in SAS Visual Analytics 7.5
### Prompts · Filters · Drill-Down · Navigation · Parameters

---

## SLIDE 2 — Why Interaction Testing Matters

### The Dynamic Dashboard Problem

A VA report looks correct in its default state, but:
- Filters applied in the wrong order produce incorrect results
- A drill-down path passes the wrong context to the target report
- A slider prompt selects values outside the expected data range
- A linked report uses a different time period than the parent
- A parameter-driven report ignores the user's selection

**These defects are invisible until the report is used interactively.**

```
DEFAULT RENDER (looks fine)
        │ user applies filter
        ▼
FILTERED RENDER ← defect surfaces here
        │ user drills down
        ▼
DRILL TARGET ← defect propagates here
```

---

## SLIDE 3 — VA 7.5 Interaction Types

### What We Are Testing

| Interaction Type | VA Mechanism | Test Risk |
|---|---|---|
| **Prompts / Filters** | Filter bar, Drop-down, Button bar | Wrong values filtered |
| **Linked selections** | Brush/highlight on chart | Wrong cross-filter |
| **Drill-down** | Hierarchy drill, linked report | Wrong context passed |
| **Page navigation** | Tab, button navigation | Wrong page opened |
| **Parameter passing** | URL parameters, stored process params | Wrong value forwarded |
| **Report links** | Hyperlinks in tables/charts | Broken links |
| **Cascading filters** | Filter depends on another filter | Wrong cascade logic |
| **Date/time controls** | Slider, date picker | Boundary date issues |

---

## SLIDE 4 — Prompt and Filter Testing

### Testing Filter Controls

**Test cases for every filter control:**

| Scenario | Expected Behaviour | Pass/Fail |
|---|---|---|
| Select single value | Report shows only selected value | |
| Select multiple values | Report shows union of selected values | |
| Select ALL | Report shows all data (no filter) | |
| Deselect ALL | Report shows no data (or "No data") | |
| Select value with no data | Report shows "No data to display" | |
| Apply two filters simultaneously | Report shows intersection correctly | |
| Clear one filter | Report refreshes to one-filter state | |
| Clear all filters | Report returns to default (no filter) | |
| Filter with NULL values | NULL rows included/excluded per design | |
| Filter on calculated item | Calculated item filters correctly | |

---

## SLIDE 5 — Cascading Filter Testing

### Dependencies Between Filter Controls

**Pattern:** Region → State/Province → City (cascades)

```
Test cases for cascading filters:
─────────────────────────────────────────────────────
1. Select Region = "North"
   → State list updates to show only Northern states ✓/✗

2. Select State = "Yorkshire"
   → City list updates to show only Yorkshire cities ✓/✗

3. Change Region = "South"
   → State AND City lists reset/update correctly ✓/✗

4. Clear Region selection
   → State and City lists show ALL values ✓/✗

5. Select Region with no states
   → State list shows "No values" (not blank control) ✓/✗
─────────────────────────────────────────────────────
```

**SAS mechanism:** VA cascading filters use filter expressions on data items. Verify the parent-child filter relationship in the VA Designer data filters panel.

---

## SLIDE 6 — Drill-Down Testing

### Testing Hierarchy Navigation

**VA 7.5 drill-down types:**
1. **Hierarchy drill** — Year → Quarter → Month → Day
2. **Custom drill** — Category → Sub-Category → Product
3. **Linked report drill** — click data point → open detail report

**Hierarchy drill test cases:**

| Level | Click Target | Expected Drill Result |
|---|---|---|
| Year | 2023 bar | Drills to Quarters of 2023 |
| Quarter | Q2 2023 | Drills to Months of Q2 2023 |
| Month | April 2023 | Drills to Days of April 2023 |
| Day | (lowest) | No further drill (disabled or shows detail) |
| Up-drill | "Back" button | Returns to previous level |
| Breadcrumb | "2023 > Q2" | Correct breadcrumb shown |

**Key data check:** Total at Year level = Sum of all Quarters. Sum of Quarters = Sum of all Months.

---

## SLIDE 7 — DEMO: Drill-Down Context Verification

### Verifying the Drill Context is Passed Correctly

**Demo scenario:** VA Sales report — drill from Region to Store

**Demo steps:**
1. Open VA Sales report in Viewer
2. Click on "North" region bar → observe drill to store list
3. Note all stores shown are in "North" region
4. Open SAS EG → run verification:

```sas
/* Verify all stores in drill result are in North region */
proc sql;
  select store_name, region, sum(sales) as total_sales
  from MYLASRLIB.FACT_SALES
  where region = 'North'
  group by store_name, region
  order by total_sales desc;
quit;
/* Compare row count and totals to VA drill result */
```

5. VA drill result should match SAS output exactly
6. Document in QMM-TE-001

---

## SLIDE 8 — Linked Report Testing

### Testing Cross-Report Navigation

**Linked reports** in VA 7.5 open a second report pre-filtered by the selected data point.

**Test matrix:**

| Source Report | Click Target | Target Report | Expected Filter | Pass/Fail |
|---|---|---|---|---|
| Sales Summary | Region bar "North" | Store Detail | Region = North | |
| Product Overview | "Electronics" segment | Product Detail | Category = Electronics | |
| Customer KPI | Customer group | Customer Profile | Group = selected | |
| Time series | Month point | Transaction List | Month = selected | |

**URL parameter check:**
```
Expected URL pattern:
/SASVisualAnalytics/?reportPath=/Shared/...
&reportViewType=report
&linkedFilter=region%3DNorth

Test: Copy the URL after clicking. Decode the parameters.
Verify the filter value is correct.
```

---

## SLIDE 9 — Parameter-Driven Reports

### Testing Stored Process and URL Parameters

**Parameter sources in SAS BI:**
1. VA report URL parameters
2. SAS Stored Process parameters
3. Prompt Framework (SAS EG/BIP)

**Parameter test cases:**

```sas
/* Stored process with parameters — test all combinations */
/* Parameter: START_DATE, END_DATE, REGION */

Test Case 1: Valid parameters
  START_DATE = '01JAN2023'd
  END_DATE   = '31DEC2023'd
  REGION     = 'North'
  Expected:  2023 North data

Test Case 2: Same start/end date
  START_DATE = END_DATE = '15JUN2023'd
  Expected:  Single day data

Test Case 3: Invalid range (start > end)
  START_DATE = '31DEC2023'd
  END_DATE   = '01JAN2023'd
  Expected:  Error message or zero rows (not a crash)

Test Case 4: NULL/missing parameter
  REGION = (empty)
  Expected:  All regions shown OR error message

Test Case 5: Special characters in parameter
  REGION = "North's Region"
  Expected:  Handled safely (no SQL injection, no crash)
```

---

## SLIDE 10 — LAB EXERCISE: Interaction Testing

### 20-Minute Lab

**Setup:** Open the sample VA report "RETAIL Sales Dashboard" loaded from `SASHELP.RETAIL`.

**Lab Tasks:**

**Task 1: Filter Test (5 min)**
- Apply filter: YEAR = 1993
- Verify report shows only 1993 data
- Run `proc sql; select sum(sales) from LASR.RETAIL_TEST where year=1993; quit;`
- Compare values

**Task 2: Drill-Down Test (5 min)**
- If the report has Year → Quarter hierarchy:
  - Click 1993 → verify quarters appear
  - Verify Q1+Q2+Q3+Q4 totals = Year total

**Task 3: Filter Combination (5 min)**
- Apply YEAR = 1993 AND MONTH IN (1,2,3) (Q1)
- Verify values match PROC SQL with both filters

**Task 4: Clear Filter (5 min)**
- Clear all filters
- Verify report returns to full dataset total

---

## SLIDE 11 — Interaction Testing Defect Patterns

### Most Common Interaction Defects

| Defect | Cause | Fix |
|---|---|---|
| Wrong values after filter | Filter applied at wrong aggregation level | Fix filter scope in VA Designer |
| Drill shows all data | Drill context not passed to target | Check linked report filter mapping |
| Cascade filter blank | Parent-child data item mismatch | Rebuild cascade in Designer |
| Parameter ignored | Stored process param not mapped | Re-map in Stored Process Manager |
| URL param breaks report | Special char not URL-encoded | Encode params in source link |
| "No data" after valid filter | NULL vs empty string mismatch | Normalise blanks in ETL |
| Slow filter response | No partition key used as filter | Align filter to LASR partition key |

---

## SLIDE 12 — Module 6 Checklist

### Interaction Testing Sign-off Criteria

- [ ] All filter controls tested: single, multi, ALL, deselect
- [ ] Cascading filters tested: parent change resets children
- [ ] All drill-down paths tested and values verified
- [ ] Linked reports: correct filter context passed
- [ ] URL parameters: valid and invalid values tested
- [ ] Stored process parameters: all combinations documented
- [ ] Special character and boundary inputs tested
- [ ] "No data" states display correctly
- [ ] Filter clear/reset returns to correct default state
- [ ] All defects raised and resolved

---

## SLIDE 13 — Module 6 Checkpoint

### Discussion Questions

1. Have you ever found a linked report drill that passed wrong context? How was it caught?
2. How do you test parameter-driven reports systematically — manual or automated?
3. What is your team's approach to testing cascading filter dependencies?

**Next (after break):** Module 7 — Export & Integration Testing

---

*Module 6 | SAS QMM ETL & BI Testing Workshop*
