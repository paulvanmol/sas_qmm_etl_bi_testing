# Workshop Templates
## SAS QMM & VA Testing Workshop

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

Five reusable templates for QMM-compliant test delivery. Copy and adapt for each project.

---

## Template 1 — Test Case

| Field | Content |
|---|---|
| **Test ID / title** | TC-014 KPI-01 distinct transactions, March 2026 |
| **Requirement / risk** | KPI-01 · risk score 6 (impact 3 × likelihood 2) |
| **Preconditions** | Run ID loaded to LASR; logged in as User A; report version 1.3 |
| **Test data** | `FACT_TRX` run `20260315T020000`; boundary org `O002` at 95.00% |
| **Steps** | 1. Open Transactions Dashboard 2. Select March 2026 filter 3. Read KPI tile value |
| **Expected result** | Value equals SAS check (section 04 KPI query) |
| **Actual result / status** | ________ / Pass · Fail · Blocked |
| **Evidence** | Screenshot of KPI tile with filter + SAS PROC SQL output |
| **Defect / tester / date** | ________ / ________ / ________ |

**Blank template:**

| Field | Content |
|---|---|
| **Test ID / title** | |
| **Requirement / risk** | |
| **Preconditions** | |
| **Test data** | |
| **Steps** | 1. 2. 3. |
| **Expected result** | |
| **Actual result / status** | / Pass · Fail · Blocked |
| **Evidence** | |
| **Defect / tester / date** | |

---

## Template 2 — Defect Record

| Field | Content |
|---|---|
| **ID / summary** | DEF-007 KPI-01 overstated: Sum used instead of Distinct count |
| **Environment / version** | TEST · report 1.3 · LASR run `20260315T020000` |
| **Steps to reproduce** | 1. Open Transactions Dashboard 2. Select March 2026 3. Read KPI tile 4. Compare to `COUNT(DISTINCT TRX_ID)` from PROC SQL |
| **Expected / actual** | 12 345 / 12 980 |
| **Severity / priority** | Critical / P1 |
| **Owner / status** | VA developer / Open |
| **Resolution / retest** | Change data item from Sum(COUNT_COL) to CountDistinct(TRX_ID) · Retest TC-014 |

**Blank template:**

| Field | Content |
|---|---|
| **ID / summary** | |
| **Environment / version** | |
| **Steps to reproduce** | 1. 2. 3. |
| **Expected / actual** | / |
| **Severity / priority** | Blocker · Critical · Major · Minor / P1 · P2 · P3 |
| **Owner / status** | / Open · In Progress · Resolved · Closed |
| **Resolution / retest** | |

**Severity definitions:**

| Severity | Definition | Go-live? |
|---|---|---|
| Blocker | Wrong data, security failure, system crash | No |
| Critical | Key feature broken, wrong KPI value | No |
| Major | Non-key feature incorrect | Risk decision |
| Minor | Cosmetic, labelling, minor layout | Yes (fix next sprint) |

---

## Template 3 — Reconciliation Specification

| Check | Level | Rule | Tolerance | Action on fail |
|---|---|---|---|---|
| **Row balance** | Table | `source rows = target rows + rejected rows` | 0 | Stop publish |
| **Unique key** | Table | `distinct keys = total rows` | 0 | Stop publish |
| **Measure balance** | Table / group | `sum(source) = sum(target) + sum(rejected)` | 0.01 | Stop publish |
| **Mandatory** | Column | `nmiss = 0` for mandatory columns | 0 | Reject rows |
| **Freshness** | Table | `max(load_dttm)` within SLA window | SLA | Alert Operations |

**How to extend:** add rows for each additional business-critical measure or dimension. Agree tolerance values with the business owner before testing begins. Document in QMM-TS-001 Test Strategy.

---

## Template 4 — VA Report QA Checklist

For each report, complete before sign-off. One checklist per report version.

**Report:** __________________ **Version:** _____ **Tester:** __________________ **Date:** __________

| # | Category | Check | Pass / Fail / N/A | Notes |
|---|---|---|---|---|
| 1 | KPI | Measure and aggregation type correct (e.g. Distinct count, not Sum) | | |
| 2 | KPI | Filter context matches requirement (period, status, scope) | | |
| 3 | KPI | Format correct (currency symbol, decimal places, thousands separator) | | |
| 4 | KPI | Period label present and accurate | | |
| 5 | Charts | Chart type appropriate for the data (bar for category, line for trend) | | |
| 6 | Charts | Sorted correctly (descending for rankings, chronological for time) | | |
| 7 | Charts | Top-N filter applied where required; label present | | |
| 8 | Charts | Y-axis starts at zero (bar charts); scale consistent across panels | | |
| 9 | Charts | Legend present and accurate for multi-series charts | | |
| 10 | Charts | Colour scheme consistent with corporate palette | | |
| 11 | Maps | Geographic role resolves all region values | | |
| 12 | Maps | No unexplained unmatched locations | | |
| 13 | Maps | Missing vs zero handled and labelled correctly | | |
| 14 | Display rules | Boundary values tested: below, on, and above each threshold | | |
| 15 | Display rules | Missing value behaviour defined and tested | | |
| 16 | Display rules | Rule precedence correct when multiple rules apply | | |
| 17 | Prompts & filters | Default values correct | | |
| 18 | Prompts & filters | Multi-select, clear, and no-data message work correctly | | |
| 19 | Drill & navigation | Filter retained correctly when drilling | | |
| 20 | Drill & navigation | Links pass correct values to target report | | |
| 21 | Drill & navigation | Reset/back navigation returns to correct state | | |
| 22 | Parameters | Default, range, and boundary values tested | | |
| 23 | Parameters | Effect on calculations and display rules verified | | |
| 24 | Export | Excel: same filters and totals as screen; no restricted columns | | |
| 25 | Export | PDF: title, filter context, and totals legible | | |
| 26 | Performance | Cold and warm render times recorded per scenario | | |
| 27 | Security | Per test identity: screen, drill, prompt list, tooltip, export | | |

**Result:** ☐ Pass (all items Pass or N/A) ☐ Fail — defects: ___________________

---

## Template 5 — Dashboard Test Charter (Exercise)

Complete this before testing begins. It is the QMM Test Strategy (QMM-TS-001) for one dashboard.

| Section | Your answer |
|---|---|
| **Scope: dashboard, users, critical KPIs** | Dashboard: ________ Users: ________ KPIs in scope: ________ |
| **Top 5 quality risks (score = impact × likelihood)** | 1. ________ (score: __) 2. ________ (score: __) 3. ________ (score: __) 4. ________ (score: __) 5. ________ (score: __) |
| **QMM test types and depth per component** | Unit: ________ Integration: ________ Visual QA: ________ Interaction: ________ Security: ________ Performance: ________ |
| **Test data and test identities** | Data: ________ Identities: ________ |
| **Evidence: what, where, retention** | What: ________ Where: ________ Retention: ________ |
| **Entry criteria** | ________ |
| **Exit criteria** | ________ |
| **Sign-off owners** | Business: ________ Technical: ________ Security: ________ |

---

[← Back to README](../README.md)
