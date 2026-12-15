# Module 9 – Security Testing

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## Row-Level Security · Role-Based Visibility · Sensitive Data Leakage

**Duration:** 30 minutes | **Format:** Lecture + Demo  
**Delivery slot:** 16:00–16:30

---

## SLIDE 1 — Title

# Security Testing for SAS BI
### Row-Level Security · Role-Based Access Control · Sensitive Data Leakage

---

## SLIDE 2 — Security Architecture in SAS 9.4

### The SAS Security Model

```
SAS SECURITY LAYERS
──────────────────────────────────────────────────────────
LAYER 1: AUTHENTICATION
  SAS Metadata Server — validates user identity
  LDAP/Active Directory integration
  Single Sign-On (SSO)

LAYER 2: AUTHORISATION (Object-Level)
  SAS Metadata permissions on:
    Libraries, Tables, Reports, Folders, Stored Processes
  Roles: ReadMetadata, WriteMetadata, Administer

LAYER 3: ROW-LEVEL SECURITY (Data-Level)
  LASR Row-Level Permission Conditions
  SAS Information Map filters
  Stored Process parameter-driven filtering

LAYER 4: COLUMN-LEVEL SECURITY
  SAS Information Map column masking
  Stored Process column exclusion
──────────────────────────────────────────────────────────
TEST ALL FOUR LAYERS
```

---

## SLIDE 3 — Row-Level Security (RLS) in VA 7.5

### How LASR RLS Works

**LASR Row-Level Permission Conditions** restrict which rows a user sees when querying a LASR table.

```
WITHOUT RLS:
  User A (Sales Manager, North) queries FACT_SALES
  → sees ALL 10,000,000 rows from all regions

WITH RLS:
  User A (Sales Manager, North) queries FACT_SALES
  → LASR automatically applies: WHERE region = 'North'
  → sees only 2,000,000 rows (North region)

User A cannot bypass this — the filter is applied at the server.
```

**RLS is configured in:**
- LASR Permissions → Row-level permission conditions
- SAS Management Console → LASR Server Manager

---

## SLIDE 4 — Testing Row-Level Security

### Test Matrix: Users × Data Access

**Step 1: Define the access matrix**

| User | Role | Expected Regions | Forbidden Regions |
|---|---|---|---|
| user_north | Regional Mgr North | North | South, East, West, Central |
| user_south | Regional Mgr South | South | North, East, West, Central |
| user_exec | Executive | ALL | None |
| user_readonly | Read-only | ALL | None (but no export) |
| user_none | No data access | — | ALL (no LASR access) |

**Step 2: Test each user**

```sas
/* Test as user_north — should see only North data */
/* Run from EG session authenticated as user_north */
proc sql;
  select distinct region from MYLASRLIB.FACT_SALES;
quit;
/* Expected output: only 'North' in results */
/* If 'South', 'East' etc appear → RLS FAILURE */

proc sql;
  select count(*) as row_count from MYLASRLIB.FACT_SALES;
quit;
/* Expected: 2,000,000 (North rows only) */
/* If 10,000,000 → RLS FAILURE — full data exposed */
```

---

## SLIDE 5 — DEMO: RLS Verification

### Live Demo — Verifying Row-Level Security

**Demo scenario:** Two test users with different regional access.

**Demo steps:**
1. In SAS Management Console → create test RLS conditions:
   - `user_north`: `region = 'North'`
   - `user_south`: `region = 'South'`

2. Open two SAS EG sessions — one as each user

3. In each session run:
```sas
proc sql;
  select distinct region,
         count(*) as row_count
  from MYLASRLIB.FACT_SALES
  group by region;
quit;
```

4. `user_north` result: only North rows → **PASS**
5. `user_south` result: only South rows → **PASS**
6. If either user sees other regions → **FAIL — raise security defect**

7. Also test in VA Viewer:
   - Log in as each user
   - Open the Sales report
   - Verify KPI total matches only their authorised data

---

## SLIDE 6 — Role-Based Visibility Testing

### Object-Level Permissions in SAS Metadata

**Test matrix for report and object visibility:**

| Object | Role: Analyst | Role: Manager | Role: Executive | Role: No Access |
|---|---|---|---|---|
| /Shared/Sales/Revenue Report | Read | Read | Read | — (not visible) |
| /Shared/HR/Salary Report | — | — | Read | — |
| /Shared/Finance/Cost Report | — | Read | Read | — |
| DI Studio Library | — | — | — | — |
| VA Designer (edit) | — | — | — | — |

**Test procedure:**
1. Log into SAS BI Portal / VA Viewer as each role
2. Navigate to the report folder
3. Verify only authorised reports are visible
4. Attempt to access a forbidden report via direct URL
5. Expected: 403 Forbidden or "You are not authorized" message

---

## SLIDE 7 — Testing Metadata Permissions

### SAS Management Console Permission Checks

**Verify permissions are correctly set:**
```
SAS Management Console
  → Library: SALES_LASR_LIB
      ReadMetadata:  [All users] ← correct
      WriteMetadata: [DI Studio service account] only ← correct
      Administer:    [SAS Admin group] only ← correct

  → Report: /Shared/Sales/Revenue Dashboard
      ReadMetadata:  [Sales Users group] ← correct
      ReadMetadata:  [Finance group] ← check if intentional
      WriteMetadata: [Report Authors group] ← correct
```

**Automated permission audit:**
```sas
/* List all permissions on a library using SAS Metadata API */
proc metadata
  in ="<GetMetadataObjects><Reposid>A5BDWKGN.A000001</Reposid>
       <Type>Directory</Type><Objects/><NS>SAS</NS>
       <Flags>0</Flags><Options/></GetMetadataObjects>"
  out=WORK.META_PERMISSIONS;
run;
proc print data=WORK.META_PERMISSIONS; run;
```

---

## SLIDE 8 — Sensitive Data Leakage Testing

### Can Sensitive Data Escape Its Boundaries?

**Data leakage test scenarios:**

| Scenario | Test | Expected | Pass/Fail |
|---|---|---|---|
| RLS user exports data | user_north exports to Excel | Only North rows in file | |
| RLS user views PDF | user_north exports to PDF | Only North data in PDF | |
| URL manipulation | Change report URL filter param | RLS still enforced | |
| Direct LASR query | user_north queries LASR via EG | Only North rows | |
| Stored Process call | user_north calls SP | Only North data returned | |
| VA linked report drill | Drill to detail report | RLS applied in detail | |
| Cached report served | user_south opens report cached for user_north | user_south sees own data | |

**Most critical:** Verify that RLS cannot be bypassed by:
- Direct URL parameter manipulation
- Calling LASR via SAS EG/PROC SQL with same credentials
- Accessing cached results meant for another user

---

## SLIDE 9 — Column-Level Security Testing

### Hiding Sensitive Columns

**Scenario:** Salary table — analysts see department/headcount, not salary values.

```
FULL TABLE (DBA view):
  EMP_ID | NAME | DEPARTMENT | SALARY | BONUS
  001    | Smith| Finance    | 85,000 | 8,500

ANALYST VIEW (column security applied):
  EMP_ID | NAME | DEPARTMENT
  001    | Smith| Finance
  (SALARY and BONUS columns not visible)
```

**Test:**
```sas
/* As restricted user — SALARY column should not be accessible */
proc sql;
  select * from MYLASRLIB.DIM_EMPLOYEE;
quit;
/* Expected: SALARY and BONUS columns absent from output */
/* If SALARY column appears → column security FAILURE */
```

---

## SLIDE 10 — Security Test Evidence Requirements

### What QMM Requires for Security Sign-off

**Under TOGAF Phase G (Implementation Governance), security testing evidence must include:**

| Evidence Item | Description |
|---|---|
| Access matrix | Documented User × Data × Object matrix |
| RLS test log | Screenshot/log of each user's query result |
| Permission audit | SMC permission export for all test objects |
| Leakage test log | Evidence each leakage scenario was tested |
| Negative tests | Evidence forbidden users were denied access |
| Defect log | All security defects raised and resolved |
| Sign-off | Security owner sign-off on access matrix |

**Security defects are BLOCKER severity — no production deployment until resolved.**

---

## SLIDE 11 — Common Security Defects in SAS BI

### What to Look Out For

| Defect | Risk | Root Cause |
|---|---|---|
| RLS not applied to new table | All users see all data | Forgot to set RLS on new LASR table |
| RLS bypassed via EG | Direct query exposes all data | RLS set on VA path only, not library |
| Cached report cross-contamination | User sees another's data | VA cache not user-partitioned |
| Export ignores RLS | Excel export shows all rows | Export service account bypasses RLS |
| URL parameter override | Filter bypasses RLS | Row-level enforced, not URL-level |
| Dev data in production | Synthetic test data mixed with live | Environment promotion controls missing |
| Admin credentials in scheduled jobs | Credentials exposed | Use service account, not admin account |

---

## SLIDE 12 — Module 9 Checklist

### Security Testing Sign-off Criteria

- [ ] Access matrix defined and approved by security owner
- [ ] RLS tested for all roles (positive + negative tests)
- [ ] Object-level permissions tested (reports, libraries, folders)
- [ ] Sensitive columns verified inaccessible to unauthorised roles
- [ ] Data leakage via export tested (PDF, Excel, CSV)
- [ ] URL parameter manipulation tested (RLS not bypassable)
- [ ] Cached results verified as user-specific
- [ ] All security defects at BLOCKER severity resolved
- [ ] Security sign-off document completed (QMM-SO-001)

---

## SLIDE 13 — Module 9 Checkpoint

### Discussion Questions

1. Is RLS applied at the LASR level, the VA report level, or both in your environment?
2. Have you tested whether a LASR query via SAS EG respects the same RLS as VA?
3. What is your process when a security defect is found one week before go-live?

**Next:** Workshop Wrap-Up & Q&A

---

*Module 9 | SAS QMM ETL & BI Testing Workshop*
