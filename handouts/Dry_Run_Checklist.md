# Dry-Run Checklist — DI Studio & Visual Analytics 7.5 Demonstrations
## SAS QMM & VA Testing Workshop

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

| Field | Value |
|---|---|
| Dry-run date | |
| Facilitator | |
| Delivery date | |
| Environment / URL | |
| SAS 9.4 / DI Studio / VA versions | 9.4M_ · 4.9_ · 7.5 |
| LASR host · port · tag | _____ · _____ · _____ |

---

## How to Use

- Run the full dry run **at least two working days before delivery (T-2)**, in the same image and with the same user IDs you will use on the day.
- **Orange/bold rows** are known risk points where the demo pack depends on something built manually or where the dry run usually exposes a problem.
- Tick each check, record actual timings, and log every problem in Section 7. Do not fix silently — note what was changed so the reset procedure stays complete.
- The demos depend on **planted defects**. Several demos "fix" a defect live (D10 especially). Section 5 resets everything before real delivery.

---

## Schedule

| When | Activity | Output |
|---|---|---|
| T-5 days | Environment, accounts, libraries, data generation (Sections 1–2) | Environment ready; data loaded |
| T-2 days | Full timed run of D1–D10 (Sections 3–4) | Timings, issue log, fallback screenshots |
| T-1 day | Fix issues, re-plant defects, reset (Section 5), backup assets | Clean delivery state |
| Day 0, before start | 15-minute smoke test (Section 6) | Go / switch-to-fallback decision |

---

## Section 1 — Environment and Access

### 1.1 Platform and Clients

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | E.1 | SAS Metadata, Workspace, Stored Process and Object Spawner servers running | SMC Server Manager: all validate |
| - [ ] | E.2 | LASR Analytic Server started | Server shows running in VA Administrator; note host, port, tag |
| - [ ] | E.3 | VA web applications reachable: Hub, Designer, Explorer, Administrator | All open without certificate warnings |
| - [ ] | E.4 | DI Studio opens and connects with facilitator profile | Folders and `J_LOAD_TRANSACTIONS` visible |
| - [ ] | E.5 | SAS Studio or Enterprise Guide available for demo programs | Can submit code to workspace server |
| - [ ] | E.6 | Screen resolution and zoom tested on projector/Teams share | VA Designer and DI Studio flow readable at the back of the room |
| - [ ] | E.7 | Excel available on demo machine to open exports | Exported `.xlsx` opens |
| - [ ] | E.8 | Network: VPN/remote desktop stable; session timeout long enough | No timeout during a 15-minute idle period |

### 1.2 Users, Groups and Security

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | A.1 | Facilitator account has DI Studio, VA Designer and administrator capabilities | Can load tables and edit reports |
| - [ ] | A.2 | Groups `VA_ORG_NORTH`, `VA_ORG_SOUTH`, `VA_ORG_EAST`, `VA_ORG_WEST` exist in metadata | Visible in User Manager |
| - [ ] | A.3 | Test user A is member of `VA_ORG_NORTH` only | Membership confirmed |
| - [ ] | A.4 | Test user B is member of `VA_ORG_SOUTH` AND `VA_ORG_EAST` **(planted defect)** | Membership confirmed — intentional for D10 |
| - [ ] | A.5 | Test user C has VA access but no organisation group | Can log on; no organisation group |
| - [ ] | A.6 | Viewer-role user exists without export / designer capabilities | Export and edit options not offered |
| - [ ] | A.7 | Passwords for A, B, C and viewer known, not expired, not locked | Each logs on in a private browser window |
| - [ ] | A.8 | Row-level permission (conditional grant) on LASR table `FACT_TRX` filters `ORG_ID` by user group | Defined in VA Administrator / SMC; documented in screenshot |

---

## Section 2 — Data and ETL Baseline

### 2.1 Libraries and Demo Program

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | S.1 | `&root` in `QMM_VA_demo_programs.sas` adapted; SRC, MART, CTL folders exist and writable | LIBNAME statements return no errors |
| - [ ] | S.2 | SRC, MART, CTL registered in metadata so DI Studio and VA see the same tables | Libraries visible in DI Studio and VA data selection |
| - [ ] | S.3 | Section 00 run with `nrows=50000` | `SRC.TRANSACTIONS` = 50 005 rows; ORGANISATIONS 4; CATEGORIES 4; ORG_RATES 4 |
| - [ ] | S.4 | Reference ETL creates `MART.FACT_TRX` and `MART.REJECT_TRX` | `REJECT_TRX` = 5 rows: `DUPLICATE_KEY`, `UNKNOWN_ORG`, `INVALID_CATEGORY`, `NEGATIVE_AMOUNT`, `MISSING_ORG` |
| - [ ] | S.5 | Section 02 `%recon SOURCE_TO_MART` runs | 4 checks PASS; record appended to `CTL.RECON_CONTROL` |
| - [ ] | S.6 | Section 03 DQ history created | 120 rows; DQ03 breach 6 days before run date |
| - [ ] | S.7 | DQ history regenerated on T-1 or Day 0 | Breach still visible within 30-day window |
| - [ ] | S.8 | **⚠️** Section 00 does not create a 'late-arriving record' — either add one or remove it from the slide | Slide and data agree |
| - [ ] | S.9 | 10M-row copy generated in separate library for D9 (`nrows=10000000`) | Generation time recorded; disk space sufficient |

### 2.2 LASR Loads

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | L.1 | `FACT_TRX` (50k), ORGANISATIONS, ORG_RATES and DQ_HISTORY loaded to LASR | Visible in VA Administrator with correct row counts |
| - [ ] | L.2 | `FACT_TRX_10M` loaded to LASR | Load time and size recorded (PROC IMSTAT TABLEINFO) |
| - [ ] | L.3 | LASR memory sufficient for both tables simultaneously | No out-of-memory messages |
| - [ ] | L.4 | Section 04 SASIOLA LIBNAME connects | LIBNAME assigned without errors |
| - [ ] | L.5 | Autoload or scheduled reload does **not** overwrite planted tables during the day | Autoload disabled or pointing to workshop versions |

---

## Section 3 — DI Studio Demonstrations (D1–D3)

### D1 – A Testable DI Studio Job (target 12 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D1.1 | `J_LOAD_TRANSACTIONS` opens; layered flow fits screen | Extract → DV → Loader → UWC → LASR visible |
| - [ ] | D1.2 | Data Validation: missing, invalid (lookup), duplicate on TRX_ID | Error and exception tables defined |
| - [ ] | D1.3 | Table Loader maps RUN_ID and LOAD_DTTM | Visible in Mappings tab |
| - [ ] | D1.4 | Return Code Check writes to control table and aborts on error | Action defined and tested |
| - [ ] | D1.5 | User Written Code includes `%recon` (autocall or `%include`) | Macro resolves in job session |
| - [ ] | D1.6 | Job runs end-to-end on 50k defect data | Completes without ERROR; runtime: ____ s |
| - [ ] | D1.7 | Exception table contains 5 planted rows with reason codes | Matches `MART.REJECT_TRX` |
| - [ ] | D1.8 | Control table shows PASS for all checks of this run | New run ID present |
| - [ ] | D1.9 | Impact/reverse impact analysis on AMOUNT returns in < 30 s | Lineage displayed |
| - [ ] | D1.10 | Fallback screenshots captured: flow, validation, log, exception, lineage | Stored in deck appendix |

### D2 – Reusable Reconciliation Macro (target 10 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D2.1 | `%recon` with `rej=`: all 4 checks PASS | ROW_BALANCE diff = 0; MEASURE_BALANCE within 0.01 |
| - [ ] | D2.2 | `%recon` without `rej=`: ROW_BALANCE and MEASURE_BALANCE FAIL | ROW_BALANCE diff = −5 |
| - [ ] | D2.3 | PROC COMPARE by ORG_ID output readable on screen | Differing groups listed; not too long (ODS HTML) |
| - [ ] | D2.4 | `CTL.RECON_CONTROL` accumulates one record per check per run | Earlier dry-run records cleaned or explained |

### D3 – Data Quality Monitoring (target 8 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D3.1 | 'Data Quality' VA report opens on `DQ_HISTORY` | Trend per rule and rule table render |
| - [ ] | D3.2 | Display rule green/amber/red on PASS_RATE works | DQ03 breach day shows amber/red |
| - [ ] | D3.3 | Owner and threshold columns visible in rule table | Matches rule catalogue on slide |
| - [ ] | D3.4 | Alert mechanism confirmed or presented as concept | Email from job status handling or scheduled check |

---

## Section 4 — VA 7.5 Demonstrations (D4–D10)

### 4.0 Reports and Planted Report Defects

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | V.1 | 'Transactions Dashboard' has 4 sections: Overview, Trend, Organisation, Detail | All open without errors |
| - [ ] | V.2 | **Planted:** KPI tile 'Transactions' uses Sum of count column instead of Distinct count of TRX_ID | Tile shows higher value than SAS check |
| - [ ] | V.3 | **Planted:** display rule on completion rate uses `>` 95% instead of `≥` | O002 (95.00%) shows red |
| - [ ] | V.4 | **Planted:** drill on Organisation section keeps old region filter after prompt change | Reproducible on two consecutive tries |
| - [ ] | V.5 | **Planted:** Detail table includes restricted column (internal identifier) | Column visible on screen and in export |
| - [ ] | V.6 | Calculated item 'average of organisation averages' present for D5 | Value differs from weighted average |
| - [ ] | V.7 | Parameter 'Target %' (default 95) drives display rule / gap calculation | Changing parameter updates objects |
| - [ ] | V.8 | Report saved in workshop folder; backup copy exported (`.spk`) for fast restore | Backup stored |

### D4 – Trace One KPI End-to-End (target 12 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D4.1 | KPI-01 query on MART (March 2026, STATUS='A') returns a value | Value: ________ |
| - [ ] | D4.2 | Same query on LASRLIB returns same value | Value: ________ (= mart) |
| - [ ] | D4.3 | VA tile with March 2026 selected shows higher value | Value: ________ (planted defect) |
| - [ ] | D4.4 | Four-value comparison table prepared on slide/flipchart | Ready to fill in live |

### D5 – Source vs LASR and Aggregation Checks (target 12 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D5.1 | PROC IMSTAT TABLEINFO/COLUMNINFO runs on `LASRLIB.FACT_TRX` | Row count and load time shown |
| - [ ] | D5.2 | `%recon MART_TO_LASR` runs with acceptable runtime | All PASS; runtime: ____ s |
| - [ ] | D5.3 | Expected crosstab subtotals (PROC MEANS) match VA crosstab | Values identical |
| - [ ] | D5.4 | Export object data from VA works; PROC COMPARE vs SAS result | No differences except planted average |
| - [ ] | D5.5 | Weighted average vs average of averages differ visibly | Difference noticeable on screen |

### D6 – KPI, Chart, Map and Display-Rule QA (target 12 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D6.1 | Printed visual validation checklist available | One copy per participant |
| - [ ] | D6.2 | Bar chart sorting, axis and Top-N configured as described | Matches slide |
| - [ ] | D6.3 | Geo map uses geography role that resolves region values | Regions plotted; unmatched-location behaviour known |
| - [ ] | D6.4 | Boundary rows O001–O004 visible in one object | Red/red(defect)/green/neutral visible |

### D7 – Interaction Path Test (target 10 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D7.1 | Path 1: region → month → KPI equals SAS check | PASS |
| - [ ] | D7.2 | Path 2: drill then change region reproduces filter defect | Defect visible |
| - [ ] | D7.3 | Path 3: changing Target % updates display rule and gap | PASS |
| - [ ] | D7.4 | No-data combination shows message, not error | PASS |
| - [ ] | D7.5 | Interaction test script printed with expected values from dry run | Ready |

### D8 – Export Reconciliation (target 8 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D8.1 | Export to Excel and PDF available for facilitator account | Options visible |
| - [ ] | D8.2 | Export saved as `TC042_userB.xlsx` reachable from SAS server | Path accessible |
| - [ ] | D8.3 | PROC IMPORT reads file; PROC COMPARE runs with ID matching | Column names adapted for VA labels |
| - [ ] | D8.4 | Restricted column appears in export (planted) | Visible in PROC CONTENTS |
| - [ ] | D8.5 | PDF shows title, filters and totals legibly | PASS |

### D9 – 10M-Row Performance Baseline (target 12 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D9.1 | Dashboard copy pointing to `FACT_TRX_10M` | Opens without errors |
| - [ ] | D9.2 | Pre-aggregated table for overview page available in LASR | Loaded and confirmed |
| - [ ] | D9.3 | Timing sheet pre-filled with dry-run results (cold & warm, 3 reps) | Open: __/__s · Filter: __/__s · Drill: __/__s · Export: __/__s |
| - [ ] | D9.4 | 'Cold' run procedure known and timed | Fits within demo slot |
| - [ ] | D9.5 | 10M table unloaded after D9 if memory tight | Decision recorded |

### D10 – Two-User Row-Level Security Test (target 12 min)

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | D10.1 | Screenshot of conditional grant ready | Avoid browsing SMC live if slow |
| - [ ] | D10.2 | User A (private window) sees North only; totals = SAS North check | PASS |
| - [ ] | D10.3 | User B sees South AND East (planted group defect) | Totals = South + East |
| - [ ] | D10.4 | User B: drill, tooltips, prompt list, export all show South + East | Leak visible in every channel |
| - [ ] | D10.5 | User C cannot see data; error message contains no data values | PASS |
| - [ ] | D10.6 | Live fix: remove B from `VA_ORG_EAST`; cache effect time known | Effective after: ________ |
| - [ ] | D10.7 | Retest SEC-01..04 after fix | All PASS |

---

## Section 5 — Reset Procedure After the Dry Run

Restore the delivery state (T-1):

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | R.1 | Re-add user B to `VA_ORG_EAST` | Planted security defect restored |
| - [ ] | R.2 | Restore report defects (KPI aggregation, display-rule `>`, drill filter, restricted column) or import backup `.spk` | All 4 report defects reproduce |
| - [ ] | R.3 | Truncate or archive `CTL.RECON_CONTROL` dry-run records | Only baseline records remain |
| - [ ] | R.4 | Regenerate DQ_HISTORY and reload to LASR | Breach within last 30 days |
| - [ ] | R.5 | Delete dry-run export files from `&root/exports` | Folder empty |
| - [ ] | R.6 | Reload LASR tables from MART; confirm autoload is off | Row counts correct |
| - [ ] | R.7 | Clear browser cache / saved logins for test users | Each logs on fresh |
| - [ ] | R.8 | Fallback screenshots and timing sheet copied into deck appendix and onto USB/OneDrive | Accessible offline |

---

## Section 6 — Day-of Smoke Test (15 minutes)

Before participants arrive:

| ✓ | ID | Check | Pass criterion |
|---|---|---|---|
| - [ ] | Z.1 | Log on to DI Studio; open `J_LOAD_TRANSACTIONS` | Opens |
| - [ ] | Z.2 | Submit LIBNAME statements and SASIOLA LIBNAME | No errors |
| - [ ] | Z.3 | Open Transactions Dashboard as facilitator; KPI tile renders | Value = dry-run value |
| - [ ] | Z.4 | Log on as user B in private window | South + East visible |
| - [ ] | Z.5 | Open Data Quality report | Breach visible |
| - [ ] | Z.6 | LASR server memory usage acceptable | No warnings |
| - [ ] | Z.7 | Decision: live demos or fallback for each demo | Recorded |

---

## Section 7 — Issue Log and Timing Summary

### Issue Log

| # | Demo | Issue found | Fix / workaround | Owner | Resolved |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |
| 4 | | | | | |
| 5 | | | | | |
| 6 | | | | | |
| 7 | | | | | |
| 8 | | | | | |

### Timing Summary

| Demo | Title | Target | Actual | Adjustment |
|---|---|---|---|---|
| D1 | Testable DI Studio job | 12 min | | |
| D2 | Reconciliation macro | 10 min | | |
| D3 | DQ monitoring | 8 min | | |
| D4 | Trace one KPI | 12 min | | |
| D5 | LASR vs source & aggregation | 12 min | | |
| D6 | Visual & display-rule QA | 12 min | | |
| D7 | Interaction paths | 10 min | | |
| D8 | Export reconciliation | 8 min | | |
| D9 | 10M-row performance | 12 min | | |
| D10 | Row-level security | 12 min | | |
| | **Total** | **108 min** | | |

---

**Dry-run sign-off:**
Facilitator: ____________________ Date: ________ Ready for delivery: ☐ Yes ☐ Yes, with fallbacks for: __________

---

[← Back to README](../README.md)
