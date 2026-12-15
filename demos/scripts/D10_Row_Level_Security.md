# D10 – Two-User Row-Level Security Test

**Module:** 9 — Security Testing | **Duration:** 12 min | **Prepared assets:** Test users A, B, C; conditional grant; security test matrix

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Execute a structured two-user RLS test. Expose the planted group-membership defect (User B in both South and East), verify the leak across all channels (screen, drill, tooltips, prompt list, export), fix it live, and retest.

---

## Steps (say / do)

1. Show the **conditional grant** on the LASR table in SAS Management Console (use a screenshot if SMC is slow to open). Explain how `ORG_ID` is filtered by group membership.
2. **Log in as User A** (private/incognito browser window):
   - Open the Transactions Dashboard
   - Record: KPI total, regions visible in the prompt list, number of rows
   - Run the SAS verification query for North
3. **Log in as User B** (second private window):
   - Same steps — record KPI total, regions visible
   - Observe: total is higher than South only → East data visible (planted defect)
4. User B: **drill to detail** → tooltips → **export to Excel**. All channels show South + East data.
5. **Reveal**: User B is a member of both `VA_ORG_SOUTH` and `VA_ORG_EAST`. This was deliberately planted.
6. **Live fix**: in SAS Management Console → User Manager → remove B from `VA_ORG_EAST`. Note the time for the change to take effect (requires re-login; cache may need clearing).
7. User B logs out and back in. **Retest SEC-01 to SEC-04** — all pass.

---

## Security Test Matrix (pre-fill expected values from dry run)

| Test ID | User | Channel | Expected | Actual | Pass/Fail |
|---|---|---|---|---|---|
| SEC-01 | User A | Dashboard KPI | North total only | | |
| SEC-02 | User B | Dashboard KPI | South total only | | |
| SEC-03 | User B | Excel export | South rows only | | |
| SEC-04 | User C | Dashboard | No data / access denied | | |
| SEC-05 | User B (after fix) | Dashboard KPI | South total only | | |

---

## Expected Finding

Before fix: User B's totals equal South + East. After removing B from `VA_ORG_EAST` and re-logging in, all five security tests pass.

---

## Evidence to Capture

- [ ] Per-user KPI totals vs expected (pre- and post-fix)
- [ ] Export files per user (User A: `SEC_userA.xlsx`, User B: `SEC_userB_before.xlsx`, `SEC_userB_after.xlsx`)
- [ ] Defect record: User B group membership error
- [ ] Retest record: SEC-01 to SEC-05 all PASS after fix

---

## Fallback (environment unavailable)

Use screenshots per user and the export files from D8.

---

## SAS Code

```sas
/* ============================================================
   Section 10 — Security Test: per-user query pattern
   Run each block in a separate SAS session authenticated
   as the respective test user.
   ============================================================ */

/* -- Block A: run as User A (expect North only) -------------- */
title "Security check: User A — expected regions: North only";
proc sql;
  select region, count(*) as n, sum(amount) as total
         format=comma15.2
  from LASRLIB.FACT_TRX_10M
  group by region
  order by region;
quit; title;
/* Expected: one row, region=North */

/* -- Block B: run as User B (planted: South + East) ---------- */
title "Security check: User B — expected South only (planted: South+East)";
proc sql;
  select region, count(*) as n, sum(amount) as total
         format=comma15.2
  from LASRLIB.FACT_TRX_10M
  group by region
  order by region;
quit; title;
/* Before fix: two rows (South, East). After fix: one row (South). */

/* -- Export leakage check (Python, run after export) ---------
import pandas as pd, re

export = pd.read_excel(r"D:\Workshop\sas_qmm_etl_bi_testing\exports\SEC_userB_before.xlsx")
# Check 1: only expected regions present
regions_in_export = export["region"].unique()
print("Regions in User B export:", regions_in_export)
assert set(regions_in_export) == {"South"}, \
    f"LEAK: unexpected regions {regions_in_export}"

# Check 2: no sensitive pattern (email, ID number) in any cell
pattern = re.compile(r"[\w.]+@[\w.]+|\b\d{9}\b")
hits = export.astype(str).apply(
    lambda col: col.str.contains(pattern)).any()
sensitive_cols = list(hits[hits].index)
if sensitive_cols:
    print("WARNING: sensitive data pattern in columns:", sensitive_cols)
else:
    print("No sensitive patterns detected.")
*/

/* -- Post-fix retest: all regions for User B should be South - */
title "Security retest: User B after group fix — South only";
proc sql;
  select region, count(*) as n
  from LASRLIB.FACT_TRX_10M
  group by region;
quit; title;
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D10.1 | Screenshot of conditional grant ready | Avoid browsing SMC live if slow |
| D10.2 | User A (private window) sees only North; totals = SAS North check | PASS |
| D10.3 | User B sees South AND East (planted defect) | Totals = South + East |
| D10.4 | User B: drill, tooltips, prompt list, export all show South + East | Leak visible in every channel |
| D10.5 | User C cannot see data; error message contains no data values | PASS |
| D10.6 | Live fix: remove B from VA_ORG_EAST; cache effect time known | Effective after: ________ |
| D10.7 | Retest SEC-01..04 after fix | All PASS |

---

[← Back to README](../../README.md)
