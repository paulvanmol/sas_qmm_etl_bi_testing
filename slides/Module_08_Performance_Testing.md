# Module 8 – Performance Testing

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## Large Datasets · Filter Responsiveness · Caching Behaviour

**Duration:** 30 minutes | **Format:** Lecture + Discussion  
**Delivery slot:** 15:30–16:00

---

## SLIDE 1 — Title

# Performance Testing for SAS BI
### Large Datasets (10M+ rows) · Filter Responsiveness · LASR Caching

---

## SLIDE 2 — Performance Testing Scope

### What We Are Testing

```
PERFORMANCE TEST SCOPE
──────────────────────────────────────────────────────────
LAYER               TEST FOCUS
──────────────────────────────────────────────────────────
ETL (DI Studio)     Job completion time under full data volume
                    Sort/join spill to disk
                    Parallel execution efficiency

LASR Load           Time to load 10M+ rows into memory
                    Memory footprint
                    Partitioning effectiveness

VA Report Render    Initial render time (cold start)
                    Filtered render time (warm cache)
                    Concurrent user load

User Interaction    Filter response time
                    Drill-down response time
                    Export generation time
──────────────────────────────────────────────────────────
```

---

## SLIDE 3 — Performance SLAs

### Define Before Testing

**Establish SLAs with the business before performance testing:**

| Action | Target SLA | Maximum Acceptable |
|---|---|---|
| ETL nightly load (10M rows) | < 2 hours | < 4 hours |
| LASR table reload | < 15 minutes | < 30 minutes |
| VA report initial render | < 5 seconds | < 10 seconds |
| Filter apply response | < 2 seconds | < 5 seconds |
| Drill-down response | < 3 seconds | < 7 seconds |
| PDF export (50-page) | < 30 seconds | < 60 seconds |
| Concurrent users (50 users) | No degradation > 20% | < 50% degradation |

**These are examples — your SLAs must be agreed with the business.**

---

## SLIDE 4 — Generating Large Test Datasets

### Creating 10M+ Row Test Data in SAS

```sas
/* Generate 10 million row test dataset */
%let target_rows = 10000000;

data WORK.LARGE_FACT_TEST (drop=i);
  call streaminit(42);  /* Reproducible random seed */
  array regions[5] $10 _temporary_
    ('North' 'South' 'East' 'West' 'Central');
  array products[10] $20 _temporary_
    ('Electronics' 'Clothing' 'Food' 'Furniture'
     'Sports' 'Books' 'Toys' 'Tools' 'Garden' 'Automotive');

  do i = 1 to &target_rows;
    order_id     = i;
    region       = regions[ceil(rand('uniform') * 5)];
    product_cat  = products[ceil(rand('uniform') * 10)];
    order_date   = '01JAN2020'd + floor(rand('uniform') * 2190);
    sales_amount = round(rand('uniform') * 10000, 0.01);
    quantity     = ceil(rand('uniform') * 100);
    customer_id  = ceil(rand('uniform') * 500000);
    output;
  end;
run;

/* Check row count */
proc sql; select count(*) as rows from WORK.LARGE_FACT_TEST; quit;
/* Expected: 10,000,000 rows */
```

---

## SLIDE 5 — ETL Performance Testing

### Benchmarking DI Studio at Volume

**Enable full timing:**
```sas
options fullstimer msglevel=i;
```

**Key metrics from SAS log:**
```
NOTE: The data set WORK.LARGE_FACT_TEST has 10000000 observations.
NOTE: DATA statement used (Total process time):
      real time           4:23.45   ← wall clock
      user cpu time       3:51.12   ← CPU
      system cpu time     0:12.33
      Memory             256.00M    ← peak memory
      OS Memory          512.00M
```

**Performance anti-patterns in DI Studio:**

| Anti-Pattern | Symptom | Fix |
|---|---|---|
| Sort on large unsorted key | Real time > 10x expected | Sort at staging, not transform |
| Cartesian join | Output rows >> input rows | Add join key |
| No WHERE pushdown | Full table scan on RDBMS | Use passthrough SQL |
| Sequential reads on SPD | High I/O wait | Use SPD parallel options |
| Single-threaded sort | CPU < 25% utilisation | Enable SAS/CONNECT parallel sort |

---

## SLIDE 6 — LASR Performance: Loading and Querying

### Optimising LASR for VA

**LASR Load Performance:**
```sas
/* Time the LASR load */
%let t_start = %sysfunc(datetime());

data MYLASRLIB.LARGE_FACT (tag="SALES_PERF");
  set WORK.LARGE_FACT_TEST;
run;

%let t_end = %sysfunc(datetime());
%let elapsed = %sysevalf(&t_end - &t_start);
%put NOTE: LASR load time = &elapsed seconds for 10M rows.;
```

**LASR Query Performance — key factors:**

| Factor | Impact | Recommendation |
|---|---|---|
| **Partitioning** | Partition-key filters are fast | Partition by most-filtered column (e.g. YEAR) |
| **LASR worker threads** | More workers = faster queries | Match to CPU count |
| **Memory** | Insufficient memory = disk spill | Allocate 2x data size |
| **Query complexity** | Complex joins in VA are slow | Pre-aggregate where possible |
| **Column count** | Wide tables slow to load | Load only needed columns |

---

## SLIDE 7 — Filter Responsiveness Testing

### Measuring VA Filter Response Time

**Manual stopwatch test:**
1. Open VA report with 10M-row LASR table
2. Apply filter: Region = 'North' (20% of data)
3. Measure time from click to render complete
4. Record: ___ seconds

**Automated timing approach:**
```sas
/* Direct LASR query timing as proxy for VA filter speed */
options fullstimer;
proc sql;
  select region, sum(sales_amount) as total
  from MYLASRLIB.LARGE_FACT
  where region = 'North'        /* Simulate VA filter */
  group by region;
quit;
/* Check log for real time — this is the query portion of VA render */
```

**Partition alignment test:**
```sas
/* Test 1: Filter on partition key (should be fast) */
proc sql; select count(*) from MYLASRLIB.LARGE_FACT
  where order_date between '01JAN2023'd and '31DEC2023'd; quit;

/* Test 2: Filter on non-partition column (may be slower) */
proc sql; select count(*) from MYLASRLIB.LARGE_FACT
  where product_cat = 'Electronics'; quit;

/* Compare real times — partition key should be 5-10x faster */
```

---

## SLIDE 8 — Caching Behaviour

### Understanding VA 7.5 Query Cache

**VA 7.5 uses a query result cache** to avoid re-running identical LASR queries.

**Cache behaviour:**
```
First request (cold):
  User opens report → VA generates LASR query → executes → renders
  Time: 8 seconds

Same report, same filters (warm cache):
  User opens report → VA serves cached result → renders
  Time: 0.5 seconds

Cache invalidated when:
  → LASR table reloaded
  → VA server restarted
  → Cache TTL expires (configurable)
  → Report modified in Designer
```

**Cache testing scenarios:**

| Scenario | Test | Expected |
|---|---|---|
| Cold start | First load after LASR reload | Meets cold SLA |
| Warm cache | Second load within cache window | Meets warm SLA |
| Cache invalidation | Load after LASR table reload | Cache clears, cold time |
| Different users, same report | Concurrent load | Cache shared across users |
| Filtered vs unfiltered | Same report, different filter | Different cache entries |

---

## SLIDE 9 — Concurrent User Load Testing

### Simulating Multiple Simultaneous Users

**Approach with SAS batch:**
```sas
/* Simulate concurrent LASR queries (run as separate batch jobs) */
/* Submit all 5 jobs simultaneously from scheduler */

/* Job 1: User 1 query */
proc sql; select region, sum(sales_amount)
  from MYLASRLIB.LARGE_FACT group by region; quit;

/* Job 2: User 2 query (different filter) */
proc sql; select product_cat, sum(sales_amount)
  from MYLASRLIB.LARGE_FACT
  where year(order_date)=2023 group by product_cat; quit;

/* Job 3-5: Similar concurrent queries */
/* Monitor: LASR server CPU/memory via OS tools */
/* Check: All queries complete within SLA */
```

**Monitoring during load test:**
- LASR server CPU utilisation (target < 80%)
- LASR server memory usage (target < 85% of allocated)
- VA Middle Tier response times (VA logs)
- No OOM (Out of Memory) errors in LASR log

---

## SLIDE 10 — Performance Test Report

### Documenting Results

```
PERFORMANCE TEST REPORT
───────────────────────────────────────────────────────────────
Test Date:       2026-10-01
Environment:     QA Server (8 CPU, 64GB RAM, LASR 32GB allocated)
Dataset:         LARGE_FACT_TEST (10,000,000 rows)

METRIC                    SLA TARGET    ACTUAL    STATUS
───────────────────────────────────────────────────────────────
ETL Load (10M rows)       < 2 hours     1h 42m    PASS
LASR Reload (10M rows)    < 15 min      12m 30s   PASS
VA Report Cold Render      < 5 seconds   7.2s      FAIL  ← action
VA Report Warm (cached)    < 2 seconds   0.8s      PASS
Filter Apply (Region)      < 2 seconds   1.4s      PASS
Filter Apply (full-text)   < 2 seconds   8.1s      FAIL  ← action
PDF Export (50 pages)      < 30 seconds  25s       PASS
Concurrent (10 users)      < 10s render  9.5s      PASS
───────────────────────────────────────────────────────────────
Actions Required:
  PERF-001: Cold render 7.2s — investigate query plan, add partitioning
  PERF-002: Full-text filter 8.1s — consider pre-filtered LASR view
```

---

## SLIDE 11 — Module 8 Checklist

### Performance Testing Sign-off Criteria

- [ ] SLAs defined and approved by business
- [ ] Test data volume matches production scale (10M+ rows)
- [ ] ETL job performance benchmarked at full volume
- [ ] LASR load time benchmarked
- [ ] Cold render time measured and meets SLA
- [ ] Warm (cached) render time measured
- [ ] Filter response time measured for all filter types
- [ ] Concurrent user load tested (target: production peak users)
- [ ] Performance defects raised with root cause identified
- [ ] Performance test report produced and reviewed

---

## SLIDE 12 — Module 8 Checkpoint

### Discussion Questions

1. What is your current VA report cold-render SLA? Is it formally agreed?
2. Have you ever experienced LASR memory exhaustion in production? What happened?
3. Is your LASR table partitioned, and does it align with the most common filter column?

**Next:** Module 9 — Security Testing

---

*Module 8 | SAS QMM ETL & BI Testing Workshop*
