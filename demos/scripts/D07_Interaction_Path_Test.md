# D7 – Interaction Path Test

**Module:** 6 — Interaction Testing | **Duration:** 10 min | **Prepared assets:** Interaction test script with three paths

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Execute three structured interaction paths through the dashboard. Expose the planted drill-filter defect: changing the region prompt after a drill does not reset the drill's filter context.

---

## Steps (say / do)

1. **Path 1 — Normal path** (region → month → KPI):
   - Set region = North
   - Select month = March 2026
   - Read the KPI tile value
   - Run the SAS verification query (section 07) — values must match
2. **Path 2 — Error-prone drill path** (the planted defect):
   - From the Organisation page, drill from Region into Category
   - Note the Category breakdown for North
   - **Change the region prompt** to South
   - Observe: the drilled object still shows North data (planted defect — old filter retained)
   - Ask participants: *is this correct?*
3. **Path 3 — Parameter path**:
   - Change the `Target %` parameter from 95 to 90
   - Confirm the display rule updates (more organisations turn green)
   - Confirm the gap calculation (Actual − Target) updates accordingly
4. **No-data combination**: select a region/month/product combination known to have no data. Confirm the report shows a friendly "No data to display" message, not a blank or an error.
5. For each path, record **expected vs actual** in the interaction test script.

---

## Expected Finding

After drilling from Region → Category (North), changing the region prompt to South leaves the drilled object showing North data. This is the planted drill-filter defect.

---

## Evidence to Capture

- [ ] Interaction test script with expected/actual filled in for all steps
- [ ] Screenshots per checkpoint (region filter + drill state)
- [ ] Defect record: drill-filter not reset on prompt change

---

## Fallback (environment unavailable)

Use a pre-recorded short video or screenshots demonstrating Path 2 step by step.

---

## SAS Code

```sas
/* ============================================================
   Section 07 — Interaction Test Support Queries
   ============================================================ */

/* Path 1 verification: Region=North, Month=March 2026 */
title "Path 1 check: North, March 2026 KPI";
proc sql;
  select count(distinct TRX_ID) as kpi_check
  from LASRLIB.FACT_TRX
  where ORG_ID in (
    select ORG_ID from MART.ORGANISATIONS where REGION='North'
  )
  and STATUS = 'A'
  and year(TRX_DATE)=2026 and month(TRX_DATE)=3;
quit; title;

/* Path 1 bar chart: amount by category for North, March 2026 */
title "Path 1 check: Amount by Category — North, March 2026";
proc sql;
  select f.CATEGORY,
         sum(f.AMOUNT) as total_amount format=comma15.2
  from LASRLIB.FACT_TRX f
  join MART.ORGANISATIONS o on f.ORG_ID = o.ORG_ID
  where o.REGION = 'North'
    and year(f.TRX_DATE)=2026 and month(f.TRX_DATE)=3
  group by f.CATEGORY
  order by total_amount desc;
quit; title;

/* Path 3: gap calculation check at Target%=90 */
%let target_pct = 90;
title "Path 3 check: Completion gap at Target=&target_pct.%";
proc sql;
  select ORG_ID,
         mean(COMPLETED)*100         as actual_pct  format=8.2,
         &target_pct                 as target_pct  format=8.2,
         mean(COMPLETED)*100 - &target_pct as gap   format=8.2
  from LASRLIB.FACT_TRX
  group by ORG_ID
  order by gap;
quit; title;

/* Filter decision table — 6 test cases (Exercise 7) */
/* Case 1: no filter — baseline total */
proc sql noprint;
  select count(*), sum(AMOUNT) into :base_n, :base_sum
  from LASRLIB.FACT_TRX;
quit;
%put Case 1 (no filter): n=&base_n  sum=&base_sum;

/* Case 2: single region, single year */
proc sql noprint;
  select count(*), sum(AMOUNT) into :c2_n, :c2_sum
  from LASRLIB.FACT_TRX f
  join MART.ORGANISATIONS o on f.ORG_ID=o.ORG_ID
  where o.REGION='North' and year(f.TRX_DATE)=2026;
quit;
%put Case 2 (North, 2026): n=&c2_n  sum=&c2_sum;
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D7.1 | Path 1: region → month → KPI equals SAS check | PASS |
| D7.2 | Path 2: drill then change region prompt reproduces filter defect | Defect visible |
| D7.3 | Path 3: changing Target % parameter updates display rule and gap | PASS |
| D7.4 | No-data prompt combination shows a message, not an error | PASS |
| D7.5 | Interaction test script printed with expected values from dry run | Ready |

---

[← Back to README](../../README.md)
