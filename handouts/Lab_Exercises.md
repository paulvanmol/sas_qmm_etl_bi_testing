# SAS QMM Testing Workshop — Lab Exercise Guide
## Hands-on Exercises for All Modules

---

## LAB 1 — Unit Testing a DI Studio Job (Module 2)
**Time:** 15 minutes | **File:** Demo_01_Unit_Test_DI_Studio_Job.sas

### Objective
Run a unit test against a DI Studio join job and interpret results.

### Steps
1. Open SAS Enterprise Guide → New Project
2. Create a new Program node
3. Copy and run `Demo_01_Unit_Test_DI_Studio_Job.sas`
4. In the SAS Log panel, find each `TEST [UT0x]` line
5. Record your results in the table below

### Results Table
| Test ID | Description | Expected | Result (PASS/FAIL) |
|---------|-------------|----------|-------------------|
| UT01 | Row count correct | PASS | |
| UT02 | No blank Make | PASS | |
| UT03 | No blank Origin | PASS | |
| UT04 | No null Cylinders | PASS | |
| UT05 | No null MSRP | PASS | |
| UT06 | No duplicate Make-Model | PASS | |
| UT07 | Unknown class count | Review | |

### Challenge Question
**UT07 shows some rows with Vehicle_Class = 'Unknown'. What would you do?**

_Answer:_ ________________________________________________________

---

## LAB 2 — Reconciliation (Module 2)
**Time:** 10 minutes | **File:** Demo_02_Reconciliation_Framework.sas

### Objective
Run the reconciliation macro and investigate the intentional failure.

### Steps
1. Run `Demo_02_Reconciliation_Framework.sas`
2. Find the PASS and FAIL results in the SAS log
3. Open `WORK.RECON_AUDIT_LOG` in the Results tab
4. Answer the questions below

### Questions
1. Which metric failed? What was the actual % difference?

   _Answer:_ ______________________________________________________

2. The tolerance is set to 0.1%. The actual variance is ~0.5%.
   In what business scenarios would you raise this tolerance?

   _Answer:_ ______________________________________________________

3. What SAS code would you change to make the `sales_amount` check PASS?
   *(Hint: change the `tolerance` parameter.)*

   ```sas
   %recon_check(
     ...
     tolerance = ____;   /* What value would make it pass? */
   );
   ```

---

## LAB 3 — Data Quality Framework (Module 2)
**Time:** 15 minutes | **File:** Demo_03_Data_Quality_Framework.sas

### Objective
Run all DQ checks, interpret failures, and propose fixes.

### Steps
1. Run `Demo_03_Data_Quality_Framework.sas`
2. Review `WORK.DQ_AUDIT_LOG`
3. For each FAIL, identify the root cause and propose a fix

### Results Table
| DQ Dimension | Column | Expected | Actual Status | Root Cause |
|---|---|---|---|---|
| Completeness | Make | PASS | | |
| Accuracy | MSRP | PASS | | |
| Accuracy | MPG_City | PASS | | |
| Validity | Cylinders | PASS | | |
| Validity | Origin | PASS | | |
| Uniqueness | Make+Model | PASS | | |
| Consistency | Invoice<=MSRP | PASS | | |

### Challenge: Add a New DQ Check
Add a completeness check for the `Model` column with threshold = 100%.

```sas
%dq_completeness(col=_______, threshold=_______);
```

---

## LAB 4 — Aggregation Validation (Module 4)
**Time:** 20 minutes | **File:** Demo_05_Aggregation_Validation.sas

### Objective
Run manual aggregation checks and compare to simulated VA values.

### Steps
1. Run `Demo_05_Aggregation_Validation.sas`
2. Note the output from each AGG CHECK
3. Your instructor will show a VA Retail Dashboard
4. Compare your SAS output to the VA displayed values
5. Record any discrepancies

### Aggregation Comparison Table

| Check | Dimension | SAS Result | VA Result | Match? |
|---|---|---|---|---|
| CHECK 1 | Total Sales (all) | | | |
| CHECK 2 | Sales 1993 | | | |
| CHECK 2 | Sales 1994 | | | |
| CHECK 4 | 1993 + North | | | |
| CHECK 5 | Distinct Customers | | | |

### HyperLogLog Discussion
COUNTD in VA LASR uses HyperLogLog approximation. Your exact count from CHECK 5 is:

_Exact count:_ ____

If VA shows a slightly different number (within 2%), is that acceptable?

_Business decision:_ ____________________

---

## LAB 5 — Display Rules Boundary Testing (Module 5)
**Time:** 15 minutes | **Manual exercise**

### Objective
Test KPI colour thresholds using boundary value analysis.

### Scenario
A KPI "Sales Achievement %" has these display rules:
- RED: value < 80%
- AMBER: 80% ≤ value < 100%
- GREEN: value ≥ 100%

### Test Cases — Fill in Expected vs Actual

| Test Value | Expected Colour | Actual Colour | Pass/Fail |
|---|---|---|---|
| 0% | RED | | |
| 79.99% | RED | | |
| 80.00% | AMBER | | |
| 80.01% | AMBER | | |
| 99.99% | AMBER | | |
| 100.00% | GREEN | | |
| 100.01% | GREEN | | |
| 999.99% | GREEN | | |
| NULL | (agreed) | | |

### Steps
1. Open the VA Designer for the Sales Dashboard
2. Locate the KPI "Sales Achievement %"
3. Right-click → Edit display rules → note the exact thresholds
4. Use the data filter to set the value to each test case
5. Record the actual colour shown

### Common Defect Pattern
What happens if the rule is configured as `< 80` vs `<= 80`?
Which boundary value would catch this bug?

_Answer:_ ___________________________________________

---

## LAB 6 — Interaction Testing: Filter Combinations (Module 6)
**Time:** 15 minutes | **Manual exercise in VA Viewer**

### Objective
Systematically test filter combinations in the Retail Dashboard.

### Filter Test Matrix — Record actual row count and total sales

| Year Filter | Region Filter | Expected Rows | Actual Rows | Expected Total | Actual Total | Pass/Fail |
|---|---|---|---|---|---|---|
| (none) | (none) | All | | Full total | | |
| 1993 | (none) | | | | | |
| (none) | North | | | | | |
| 1993 | North | | | | | |
| 1990-1995 | North + South | | | | | |

### Verification Steps
1. For each filter combination above:
   - Apply the filter in VA
   - Note the displayed total
   - Run the equivalent PROC SQL to verify

```sas
/* Template verification query */
proc sql;
  select count(*), sum(sales_value) as total
  from WORK.LASR_RETAIL
  where year = ___        /* add your filter here */
    and region in ('___');
quit;
```

### Cascade Filter Test
1. Apply Region = 'North' filter
2. Does the Year filter control update to show only years with North data?
3. Change Region = 'South' — does the Year control refresh?

_Observations:_ ____________________________________________

---

## LAB 7 — Security: RLS Verification (Module 9)
**Time:** 15 minutes | **File:** Demo_07_Security_RLS_Test.sas

### Objective
Run the RLS test suite and verify each user's data visibility.

### Steps
1. Run `Demo_07_Security_RLS_Test.sas`
2. Review `WORK.RLS_TEST_LOG`
3. Answer the questions below

### RLS Test Results Table
| User | Expected Region | Rows Visible | Distinct Regions | Status |
|---|---|---|---|---|
| user_north | North only | | | |
| user_south | South only | | | |
| user_exec | ALL (5) | | | |

### Challenge: Simulate a Security Defect
Modify `Demo_07_Security_RLS_Test.sas` to deliberately break RLS
for `user_north` (comment out the WHERE clause) and re-run.

What does the test report show?

_Answer:_ ___________________________________________

What defect severity would you assign to this finding?
☐ BLOCKER  ☐ CRITICAL  ☐ MAJOR  ☐ MINOR

---

## End-of-Day Assessment Questions

Answer individually — discuss with the group:

1. In your current project, which TMAP test level is most likely to be skipped under time pressure? What is the risk of skipping it?

2. If a VA KPI shows a value 2% higher than the PROC SQL manual calculation, what are three possible root causes?

3. Write the reconciliation check SQL for comparing `SALES_AMOUNT` between `STGLIB.STG_ORDERS` and `DWLIB.FACT_SALES`.

4. A user reports that after logging in, they can see data from a different region in the VA dashboard. What is your immediate investigation plan?

5. Your ETL nightly load is taking 4.5 hours against a 4-hour SLA. Name three places you would investigate first.

---

*SAS QMM ETL & BI Testing Workshop — Lab Exercises*
