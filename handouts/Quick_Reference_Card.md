# SAS QMM Testing Workshop — Quick Reference Card
## Keep this handy during labs and demos

---

## Key SAS Options for Testing

```sas
options fullstimer;          /* Detailed timing in log */
options msglevel=i;          /* INFO messages in log   */
options mprint mlogic;       /* Macro debugging        */
options nosyntaxcheck;       /* Continue after errors  */
```

---

## Essential PROC SQL Patterns

```sas
/* Row count */
proc sql; select count(*) from lib.table; quit;

/* Null check */
proc sql; select count(*) from lib.table where col is missing; quit;

/* Distinct count */
proc sql; select count(distinct col) from lib.table; quit;

/* Sum with filter */
proc sql; select sum(col) from lib.table where year = 2023; quit;

/* Group aggregation */
proc sql;
  select dim, sum(metric), count(*) as n
  from lib.table group by dim order by dim; quit;

/* Find duplicates */
proc sql;
  select key_col, count(*) as cnt
  from lib.table group by key_col having cnt > 1; quit;

/* Source vs Target compare */
proc sql;
  select 'Source' as src, sum(sales) as total from lib.source
  union all
  select 'Target' as src, sum(sales) as total from lib.target; quit;
```

---

## LASR Library Assignment (SAS 9.4)

```sas
libname MYLASRLIB sasiola
  host = "lasr-server.company.com"
  port = 10010
  tag  = "MY_LASR_TAG";
```

---

## Test Tolerance Guidelines

| Metric Type        | Tolerance  |
|--------------------|------------|
| Financial / Revenue | 0.00% (exact) |
| Headcount           | ±0.1%      |
| Distinct Count (COUNTD) | ±2%  |
| Percentage KPIs     | ±0.01%     |
| Trend / Forecast    | ±2%        |

---

## TMAP Test Levels → SAS Artefacts

| Level      | SAS Object         | Who    |
|------------|--------------------|--------|
| Unit       | Single DI job      | Dev    |
| Integration| Job sequence       | Dev+QA |
| System     | Full pipeline      | QA     |
| Acceptance | Dashboard + KPIs   | BA+QA  |
| Regression | Full pipeline re-run | QA Auto |

---

## SAS Log Error Indicators

```
ERROR:   → Execution stopped or data incorrect
WARNING: → Potential issue, may or may not be a defect
NOTE:    → Informational (row counts, timing)

Key NOTEs to check:
  NOTE: The data set X has N observations.
  NOTE: real time = X seconds
  NOTE: There were N observations read.
  NOTE: N rows were deleted.   ← unexpected? investigate!
```

---

## DQ Dimensions (ISO 25012)

| Dimension    | Test                          |
|--------------|-------------------------------|
| Completeness | % non-null mandatory columns  |
| Accuracy     | Values in valid range         |
| Consistency  | No cross-column contradictions|
| Timeliness   | Data loaded within SLA        |
| Uniqueness   | No duplicates on business key |
| Validity     | Format / domain / regex       |

---

## VA 7.5 Report Object Checklist

| Object   | Check                              |
|----------|------------------------------------|
| KPI Tile | Value, trend arrow, colour, null   |
| Bar Chart| Type, sort, axis, labels, tooltip  |
| Map      | Geography, colour scale, tooltip   |
| Crosstab | Row/col totals, null display       |
| Filter   | Single, multi, ALL, deselect, null |
| Drill    | Context passed, back button works  |
| Export   | PDF values match screen; Excel types |

---

## QMM Artefact Reference

| Code       | Artefact                |
|------------|-------------------------|
| QMM-TS-001 | Test Strategy           |
| QMM-TP-001 | Test Plan               |
| QMM-TC-001 | Test Case Specification |
| QMM-TD-001 | Test Data Specification |
| QMM-TE-001 | Test Execution Log      |
| QMM-DR-001 | Defect Report           |
| QMM-TSR-001| Test Summary Report     |
| QMM-SO-001 | Sign-off Certificate    |

---

## Defect Severity Scale

| Severity  | Definition                          | Go-live? |
|-----------|-------------------------------------|----------|
| BLOCKER   | Wrong data, security failure, crash | No       |
| CRITICAL  | Key feature broken, wrong KPI       | No       |
| MAJOR     | Non-key feature wrong               | Risk decision |
| MINOR     | Cosmetic, labelling, minor layout   | Yes (fix in next sprint) |

---

## DevOps & CI/CD Quick Reference

### SAS Batch Execution (Windows / PowerShell)

```powershell
# Run a SAS program from the command line
"D:\Program Files\SASHome\SASFoundation\9.4\sas.exe" `
  -sysin  "D:\Workshop\sas_qmm_etl_bi_testing\demos\my_program.sas" `
  -log    "D:\Workshop\sas_qmm_etl_bi_testing\logs\my_program.log"  `
  -config "d:\SAS\Config\Lev1\SASApp\sasv9.cfg" `
  -nosplash `
  -nologo
```

| Flag | Purpose |
|---|---|
| `-sysin` | Path to the SAS program to execute |
| `-log` | Path where the SAS log file is written |
| `-config` | SAS configuration file (sets librefs, autoexec, etc.) |
| `-nosplash` | Suppress the splash screen on startup |
| `-nologo` | Suppress the logo banner in the log |

---

### PowerShell Log Parser

Scan a SAS log for `ERROR:` and `WARNING:` lines and count each:

```powershell
$log = "D:\Workshop\sas_qmm_etl_bi_testing\logs\my_program.log"
$errors   = Select-String -Path $log -Pattern "^ERROR:"   | Measure-Object | Select-Object -ExpandProperty Count
$warnings = Select-String -Path $log -Pattern "^WARNING:" | Measure-Object | Select-Object -ExpandProperty Count
Write-Host "ERRORs: $errors   WARNINGs: $warnings"
if ($errors -gt 0) { exit 1 }
```

---

### Git Commands — DI Studio Workflow

Workshop repository root: `D:\Workshop\sas_qmm_etl_bi_testing\sas-di-jobs`

```bash
# Clone the repository to the workshop path
git clone http://gitlab.demo.sas.com/sas-di-jobs.git D:\Workshop\sas_qmm_etl_bi_testing\sas-di-jobs

# Check which files have changed
git status

# Stage a modified DI job artefact
git add D:\Workshop\sas_qmm_etl_bi_testing\sas-di-jobs\jobs\MY_ETL_JOB.xml

# Commit staged changes with a message
git commit -m "feat: add reconciliation step to MY_ETL_JOB"

# Push commits to the remote (triggers Jenkins pipeline)
git push origin main
```

---

### Jenkins Pipeline Stage Reference

| Stage | Trigger condition | On failure action |
|---|---|---|
| SAS Syntax Check | Every push to any branch | Abort pipeline, notify dev |
| Unit Tests | Every push to any branch | Abort pipeline, publish JUnit report |
| Integration Tests | Every push to any branch | Abort pipeline, archive log |
| DQ Checks | Every push to any branch | Abort pipeline, archive DQ audit log |
| Deploy to DW | Push to `main` branch only | Abort deploy, preserve previous release |

---

### TMAP Testing Pyramid → SAS Mapping

| Pyramid Level | TMAP Name | SAS Test Artefact |
|---|---|---|
| Bottom | Unit / Component | `%assert` macro · single DI job unit test |
| Middle | Integration / Module | DI Studio job sequence · reconciliation check |
| Top | Business Process / Acceptance | VA dashboard UAT · end-user sign-off |

---

> 📦 **GitHub:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing — clone to `D:\Workshop\sas_qmm_etl_bi_testing`

*SAS QMM ETL & BI Testing Workshop — Quick Reference*
