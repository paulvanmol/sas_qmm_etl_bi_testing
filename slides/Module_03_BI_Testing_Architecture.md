# Module 3 – BI Testing Architecture

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## Data Pipeline → LASR/CAS → Visual Analytics Reports

**Duration:** 45 minutes | **Format:** Lecture + Demo  
**Delivery slot:** 10:45–11:30

---

## SLIDE 1 — Title

# BI Testing Architecture
### From Source Data to Visual Analytics Dashboard
**Testing Every Layer of the SAS BI Stack**

---

## SLIDE 2 — The Full BI Stack

### What We Are Testing

```
┌─────────────────────────────────────────────────────────────────┐
│  LAYER 5: PRESENTATION                                          │
│  SAS Visual Analytics 7.5 — Reports, Dashboards, Mobile        │
├─────────────────────────────────────────────────────────────────┤
│  LAYER 4: ANALYTICS / IN-MEMORY                                 │
│  SAS LASR Analytic Server (9.4) / CAS (future)                  │
│  In-memory tables, LASR libraries, partitioning                 │
├─────────────────────────────────────────────────────────────────┤
│  LAYER 3: DATA WAREHOUSE / DATA MART                            │
│  SAS SPD Server, SAS datasets, RDBMS (Oracle, Teradata)         │
│  Star schema: Facts + Dimensions                                │
├─────────────────────────────────────────────────────────────────┤
│  LAYER 2: ETL / INTEGRATION                                     │
│  SAS DI Studio 9.4 — Jobs, Transformations, Control Flows       │
├─────────────────────────────────────────────────────────────────┤
│  LAYER 1: SOURCE SYSTEMS                                        │
│  ERP, CRM, Flat Files, APIs, Databases                          │
└─────────────────────────────────────────────────────────────────┘

TEST COVERAGE REQUIRED AT EVERY LAYER
```

---

## SLIDE 3 — Testing the Data Pipeline

### Layer-by-Layer Test Responsibilities

| Layer | Test Type | Key Question |
|---|---|---|
| Source → ETL | Data extraction test | Was all source data extracted completely? |
| ETL → DW | Transformation test | Were all business rules applied correctly? |
| DW → LASR | Load verification | Does LASR row count match DW? |
| LASR → VA | Report data test | Do report values match LASR aggregations? |
| VA → User | Visual QA | Does the report look and behave as designed? |

**The golden rule:** A VA report fails even if the pipeline is correct — and a pipeline is correct even if the VA report looks wrong. Test each layer independently.

---

## SLIDE 4 — SAS LASR Architecture (9.4)

### Understanding LASR for Testing

```
SAS LASR Analytic Server
────────────────────────────────────────────────────────
LASR Server Process (lasr_server)
  │
  ├── IN-MEMORY TABLES (loaded from DW or HDFS)
  │     table: LASR.FACT_SALES (partitioned by YEAR)
  │     table: LASR.DIM_CUSTOMER
  │     table: LASR.DIM_PRODUCT
  │
  ├── LASR LIBRARY (defined in Metadata Server)
  │     libname LASR SASIOLA host="lasrhost" port=10010
  │               tag="SALES_LASR";
  │
  └── SIGNED-ON USERS (VA connects here)
        Visual Analytics Designer
        Visual Analytics Viewer
────────────────────────────────────────────────────────
```

**Testing implications:**
- LASR tables are volatile — verify they are loaded before testing
- LASR partitioning affects filter performance — test with partition keys
- LASR table schema must match VA report column mappings

---

## SLIDE 5 — LASR Load Verification

### Confirming the LASR Table is Correct

```sas
/* Step 1: Assign the LASR library */
libname MYLASRLIB sasiola
  host   = "lasr-server.company.com"
  port   = 10010
  tag    = "SALES_MART";

/* Step 2: Compare LASR table vs DW source */
proc sql;
  /* LASR row count */
  select count(*) as lasr_rows
  from MYLASRLIB.FACT_SALES;

  /* DW row count */
  select count(*) as dw_rows
  from DWLIB.FACT_SALES;

  /* Key aggregation match */
  select 'LASR'  as source, sum(SALES_AMOUNT) as total_sales
  from MYLASRLIB.FACT_SALES
  union all
  select 'DW'    as source, sum(SALES_AMOUNT) as total_sales
  from DWLIB.FACT_SALES;
quit;
```

**Pass criteria:** Row counts match. Total sales difference < 0.01%.

---

## SLIDE 6 — DEMO: Verifying the LASR-to-VA Data Chain

### Tracing a KPI from Source to Screen

**Scenario:** Revenue KPI on VA dashboard shows $4.2M. Verify it is correct.

**Demo trace:**
```
VA Report KPI: "Total Revenue = $4,200,000"
        ↓ Check LASR
MYLASRLIB.FACT_SALES SUM(REVENUE) = 4,200,000  ✓
        ↓ Check DW
DWLIB.FACT_SALES SUM(REVENUE) = 4,200,000  ✓
        ↓ Check Staging
STGLIB.STG_ORDERS SUM(ORDER_VALUE) = 4,200,000  ✓ (after filters)
        ↓ Check Source
SRCLIB.ORDERS SUM(ORDER_VALUE) = 4,215,000  ← includes returns!
```

**Finding:** ETL correctly excludes returns. VA KPI is valid.  
**Document:** in test evidence log QMM-TE-001.

---

## SLIDE 7 — Test Environment Architecture

### Matching TOGAF Technology Architecture

```
ENVIRONMENTS (TOGAF Phase D)
──────────────────────────────────────────────────────────
DEV             QUALITY/TEST        UAT             PROD
────            ────────────        ───             ────
DI Studio       DI Studio           VA 7.5          VA 7.5
LASR (small)    LASR (full schema)  LASR (copy)     LASR (live)
VA 7.5 dev      VA 7.5 test         VA 7.5 uat      PROD data

Metadata        Metadata            Metadata        Metadata
Server dev      Server test         Server uat      Server prod
──────────────────────────────────────────────────────────
Data:           Data:               Data:           Data:
Synthetic /     Full volume         Anonymised      Live
small sample    test data           prod copy
──────────────────────────────────────────────────────────
```

**Rule:** Never test in production. UAT uses anonymised production copy.

---

## SLIDE 8 — Metadata Consistency Testing

### SAS Metadata Server is the Source of Truth

The SAS Metadata Server holds:
- Library definitions (pointing to physical data)
- Report objects and their column bindings
- User/group permissions
- Schedule definitions

**Metadata tests to perform:**

| Check | Tool | Expected |
|---|---|---|
| Library connection live | SAS EG → Explore libraries | Status: Connected |
| LASR library in metadata | SMC → Data Library Manager | Library visible |
| Report column bindings | VA Designer → Columns panel | All columns resolved |
| Orphaned reports | SAS Content Manager | Zero orphaned items |
| Schedule active | SAS Job Scheduler | Next run scheduled |

---

## SLIDE 9 — CI/CD Considerations for SAS BI

### Towards Automated Pipeline Testing

**SAS 9.4 automation options:**

| Tool | Purpose |
|---|---|
| SAS Batch Scheduler | Schedule DI Studio jobs |
| SAS EG Project Automation | Run EG projects via script |
| SAS PROC PRINTTO + log parsing | Capture and parse test logs |
| Shell scripts + sas.exe | Trigger SAS programs from CI |
| Python + SASPy (future path) | API-based test automation |

**Simple automated test runner pattern:**
```sas
/* test_runner.sas — called from scheduler */
%include "tests/unit/test_cars_join.sas";
%include "tests/unit/test_customer_scd.sas";
%include "tests/integration/test_sales_pipeline.sas";
%include "tests/recon/test_revenue_reconciliation.sas";

/* Summarise results */
proc print data=WORK.TEST_RESULTS; run;
```

---

## SLIDE 10 — BI Testing Architecture Checklist

### Quality Gates for the Full Stack

**Layer 1–2 (Source → ETL):**
- [ ] All source connections tested and documented
- [ ] DI Studio jobs unit tested
- [ ] Integration tests passed for full job sequences

**Layer 3 (DW):**
- [ ] DW row counts match source after ETL
- [ ] Star schema referential integrity verified
- [ ] Historical loads verified (SCD Type 2 history correct)

**Layer 4 (LASR):**
- [ ] LASR tables loaded and row counts match DW
- [ ] LASR library registered in SAS Metadata
- [ ] Aggregations spot-checked against DW

**Layer 5 (VA Reports):**
- [ ] All report objects resolve without errors
- [ ] KPI values traced to LASR source
- [ ] Visual QA passed (Module 5)

---

## SLIDE 11 — Module 3 Checkpoint

### Discussion Questions

1. Do you have a documented test environment topology that matches TOGAF Phase D?
2. How do you currently verify that a LASR reload completed successfully?
3. What is your biggest BI testing blind spot — which layer gets skipped?

**Next:** Module 4 — Data Validation for VA (LASR/CAS vs Source)

---

*Module 3 | SAS QMM ETL & BI Testing Workshop*
