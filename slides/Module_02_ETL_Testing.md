# Module 2 – ETL Testing

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## SAS DI Studio 9.4 — Design, Build, and Validate ETL Jobs

**Duration:** 45 minutes | **Format:** Lecture + Live Demo  
**Delivery slot:** 09:45–10:30

---

## SLIDE 1 — Title

# ETL Testing with SAS DI Studio 9.4
### Unit · Integration · Reconciliation · Performance · Data Quality

---

## SLIDE 2 — ETL Design Concepts in DI Studio

### Building Blocks You Are Testing

```
DI Studio ETL Architecture
──────────────────────────────────────────────────────────────
SOURCE LAYER        STAGING LAYER         TARGET LAYER
─────────────       ─────────────         ────────────
Oracle DB      →   STG_ORDERS        →   DW_FACT_SALES
Flat Files     →   STG_CUSTOMERS     →   DW_DIM_CUSTOMER
SAS Datasets   →   STG_PRODUCTS      →   DW_DIM_PRODUCT
──────────────────────────────────────────────────────────────
              DI Studio JOBS
              ┌─────────────────────────────────┐
              │ Source Designer                 │
              │ Transformation Designer         │
              │ Table Loader (SCD Type 1/2)     │
              │ Data Validation Transformation  │
              │ Control Flow / Scheduling       │
              └─────────────────────────────────┘
```

**Key DI Studio objects to test:**
- Source/Target definitions
- Transformations (Join, Filter, Aggregate, Sort, Lookup)
- User-Written Code nodes
- Control flows (success/failure paths)
- Deployment packages

---

## SLIDE 3 — ETL Design Principles (Testability)

### Design for Testability from Day 1

| Principle | Implementation in DI Studio |
|---|---|
| **Idempotency** | Jobs must produce the same output on re-run |
| **Atomic steps** | One transformation per job node, not mega-jobs |
| **Error routing** | All control flows have explicit failure branches |
| **Logging** | SAS log captured; row counts written to audit table |
| **Parameterisation** | Date ranges, environment vars as macro variables |
| **Separation of concerns** | Staging jobs separate from target load jobs |

---

## SLIDE 4 — Unit Testing in DI Studio

### Testing a Single Job in Isolation

**Objective:** Verify one DI Studio job produces the correct output for a known input.

**Steps:**
1. Create a small **test dataset** that covers all business rules (≤ 1,000 rows)
2. Point the job's source to the test dataset
3. Run the job in DI Studio (F8 or right-click → Submit)
4. Compare output to an **expected results table**
5. Log pass/fail to an audit table

**What to check in a unit test:**

| Check | Description |
|---|---|
| Row count | Expected N rows produced |
| Column completeness | No unexpected NULLs in mandatory columns |
| Data type | Correct format after transformation |
| Business rule | Filter/aggregate logic produces correct values |
| Derived columns | Calculated fields are arithmetically correct |
| Duplicates | Primary key is unique in the output |
| Rejects | Invalid rows routed to reject table |

---

## SLIDE 5 — DEMO 1: Unit Test in DI Studio

### Live Demo — Testing a Join Transformation

**Scenario:** Job joins `SASHELP.CARS` with a vehicle classification lookup table.

**Demo steps:**
1. Open DI Studio → Create new job "TEST_UNIT_CARS_JOIN"
2. Add source: `SASHELP.CARS` (350 rows)
3. Add lookup: `WORK.CAR_CLASS_LKP` (5 rows)
4. Add Join transformation — LEFT JOIN on `Make`
5. Add Filter — exclude rows where `Cylinders` IS NULL
6. Add Target: `WORK.TEST_UNIT_OUTPUT`
7. **Run job** — inspect SAS log for row counts
8. Run validation query (see Demo Script 01)

```sas
/* Expected: 350 rows, 0 nulls in Make, Origin populated */
proc sql;
  select
    count(*)           as total_rows,
    sum(Make IS NULL)  as null_make,
    sum(Origin = '')   as blank_origin
  from WORK.TEST_UNIT_OUTPUT;
quit;
```

**Pass criteria:** total_rows = 350, null_make = 0, blank_origin = 0.

---

## SLIDE 6 — Integration Testing

### Testing a Job Sequence End-to-End

**Objective:** Verify that a chain of DI Studio jobs produces the correct final output.

**Scope:** Source extract → Staging load → Transformation → Target load

```
JOB SEQUENCE UNDER TEST
────────────────────────────────────────────────────────
[JOB_01_EXTRACT] → [JOB_02_STAGE] → [JOB_03_TRANSFORM] → [JOB_04_LOAD]
      ↓                   ↓                  ↓                   ↓
  Raw CSV/DB          STG_TABLE          INT_TABLE          DW_TABLE
────────────────────────────────────────────────────────
```

**Integration test checks:**

| Layer | Check |
|---|---|
| Extract → Staging | Row count match: source = staging |
| Staging → Transform | Business rules applied correctly |
| Transform → Target | No data loss, SCD logic correct |
| End-to-end | Source total = Target total (reconciliation) |

---

## SLIDE 7 — Data Validation / Reconciliation

### The Reconciliation Triangle

```
SOURCE SYSTEM                    CONTROL TOTAL
   Total = X        ────────→    Expected Total = X
       │                               │
       │ ETL pipeline                  │ must equal
       ▼                               ▼
  TARGET TABLE              ACTUAL TARGET TOTAL = X?
   Total = ?                    ✓ PASS  /  ✗ FAIL
```

**Reconciliation checks in SAS:**

```sas
/* Reconciliation: SUM of Sales_Amount — Source vs Target */
proc sql noprint;
  select sum(sales_amount) into :src_total
  from SOURCLIB.ORDERS;

  select sum(sales_amount) into :tgt_total
  from DWLIB.FACT_SALES;
quit;

%macro recon_check(src=, tgt=, tolerance=0.01);
  %let diff = %sysevalf(&src_total - &tgt_total);
  %let pct  = %sysevalf((&diff / &src_total) * 100);
  %if %sysevalf(&pct > &tolerance) %then %do;
    %put ERROR: RECONCILIATION FAILED. Source=&src_total Target=&tgt_total Diff=&pct.%;
  %end;
  %else %do;
    %put NOTE: RECONCILIATION PASSED. Difference=&pct.% (within tolerance &tolerance.%);
  %end;
%mend recon_check;
%recon_check(src=&src_total, tgt=&tgt_total, tolerance=0.01);
```

---

## SLIDE 8 — Performance Testing for ETL

### Benchmarking DI Studio Jobs

**Goal:** Identify jobs that exceed SLA thresholds before go-live.

**What to measure:**

| Metric | How to Measure | SLA Example |
|---|---|---|
| Job wall-clock time | SAS log timestamp diff | < 30 min for nightly load |
| Row throughput | rows / seconds | > 100K rows/sec |
| CPU utilisation | OS monitor / SAS PROC TIMEPLOT | < 80% sustained |
| I/O wait | SAS FULLSTIMER option | < 20% of elapsed |
| Memory (WORK space) | PROC MEMSIZE, DISK usage | < 80% of allocated |

**Enable performance logging:**
```sas
options fullstimer msglevel=i;
/* Submit the DI Studio job */
/* Read _LAST_ dataset in SAS log for timing details */
```

**Load volume test:** Run job with 100K → 1M → 10M rows.  
Plot elapsed time. If non-linear, investigate sort/join spill to disk.

---

## SLIDE 9 — Data Quality Framework

### Building a Reusable DQ Layer in DI Studio

**Framework components:**

```
DQ FRAMEWORK
──────────────────────────────────────────────────────
RULE ENGINE          AUDIT TABLE           ALERT LAYER
────────────         ──────────────        ───────────
%dq_check macro  →  DQ_AUDIT_LOG      →   Email/SAS EG
DI Studio DV     →  DQ_EXCEPTION_LOG  →   Dashboard widget
transformation        DQ_SUMMARY           (VA monitor)
──────────────────────────────────────────────────────
```

**Standard DQ dimensions (ISO 25012):**

| Dimension | Test |
|---|---|
| **Completeness** | % non-null in mandatory columns |
| **Accuracy** | Values within valid reference domain |
| **Consistency** | No contradictions across tables |
| **Timeliness** | Data loaded within SLA window |
| **Uniqueness** | No duplicates on business key |
| **Validity** | Format, range, regex checks |

---

## SLIDE 10 — DEMO 2: DQ Transformation in DI Studio

### Using the Data Validation Transformation

**Demo steps:**
1. Open existing ETL job → Add **Data Validation** transformation
2. Configure rules:
   - Column `MSRP`: NOT NULL, > 0, < 500000
   - Column `Make`: NOT NULL, length > 0
   - Column `Cylinders`: IN (4, 6, 8, 10, 12)
3. Route **rejects** to `WORK.DQ_REJECTS` table
4. Route **valid rows** to continue to target
5. After run: inspect `WORK.DQ_REJECTS` for failed rows
6. Write results to `WORK.DQ_AUDIT_LOG`

```sas
/* Post-validation audit summary */
proc freq data=WORK.DQ_REJECTS;
  tables _REJECT_REASON_ / missing;
run;
```

---

## SLIDE 11 — Data Quality Monitoring

### Continuous DQ in Production

**Pattern:** Schedule a lightweight DQ job nightly after the main ETL load.

```
NIGHTLY SCHEDULE
────────────────────────────────────────────────
22:00  Main ETL load completes
22:30  DQ_MONITOR job runs:
         • Row count vs yesterday (threshold ±5%)
         • Null rate check per column
         • Referential integrity spot-check
         • Key metric reconciliation
23:00  DQ summary pushed to DQ_DASHBOARD (VA)
07:00  Business team reviews DQ dashboard
────────────────────────────────────────────────
```

**SAS macro for daily row-count trending:**
```sas
%macro dq_rowcount_trend(lib=, tbl=, threshold_pct=5);
  proc sql noprint;
    select count(*) into :today_count from &lib..&tbl;
    select prev_count into :yesterday_count
    from DQ_HISTORY where table_name="&tbl" and
         load_date = today() - 1;
  quit;
  %let pct_chg = %sysevalf(((&today_count - &yesterday_count)
                            / &yesterday_count) * 100);
  %if %sysevalf(%sysfunc(abs(&pct_chg)) > &threshold_pct) %then
    %put WARN: &tbl row count changed &pct_chg.% vs yesterday.;
%mend dq_rowcount_trend;
```

---

## SLIDE 12 — ETL Testing Checklist

### Before Signing Off an ETL Job

- [ ] Unit test executed with test dataset (all business rules)
- [ ] Integration test passed (full job sequence)
- [ ] Reconciliation passed (source total = target total)
- [ ] Row count delta within tolerance
- [ ] No unexpected NULLs in mandatory columns
- [ ] No duplicates on primary/business key
- [ ] Reject table inspected and documented
- [ ] Performance SLA met (job runs within window)
- [ ] DQ rules validated in Data Validation transformation
- [ ] SAS log reviewed — no ERRORs or unexpected WARNINGs
- [ ] Test evidence recorded in QMM-TE-001 log
- [ ] Defects raised and resolved

---

## SLIDE 13 — Module 2 Checkpoint

### Discussion Questions

1. What is the most common integration test failure you see in DI Studio projects?
2. How do you currently handle ETL reconciliation — manual or automated?
3. What DQ dimensions are most critical for your business?

**Next:** Module 3 — BI Testing Architecture

---

*Module 2 | SAS QMM ETL & BI Testing Workshop*
