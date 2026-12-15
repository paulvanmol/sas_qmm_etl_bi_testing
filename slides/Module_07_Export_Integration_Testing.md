# Module 7 – Export & Integration Testing

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## PDF · Excel Output · Embedded Reports · APIs

**Duration:** 45 minutes | **Format:** Lecture + Demo  
**Delivery slot:** 14:45–15:30

---

## SLIDE 1 — Title

# Export & Integration Testing
### PDF · Excel · Embedded Reports · SAS Stored Processes · APIs

---

## SLIDE 2 — Why Export Testing is Non-Trivial

### The Export Gap

VA reports look correct on screen, but exports introduce new failure modes:

```
ON-SCREEN REPORT               EXPORTED PDF/EXCEL
────────────────               ──────────────────────────────────
Dynamic, interactive    →      Static snapshot
Rendered by browser     →      Rendered by SAS PDF engine
Responsive layout       →      Fixed page layout (A4/Letter)
Filtered by user        →      Filtered at time of export
Colour-coded KPIs       →      Colour may not print correctly
Interactive charts      →      Static image in PDF
Calculated items        →      Values must match screen
────────────────────────────────────────────────────────────────
If any of these transitions produce wrong output → DEFECT
```

---

## SLIDE 3 — PDF Export Testing

### VA 7.5 PDF Export Checks

**Test procedure:**
1. Apply specific filter state (e.g. Region=North, Year=2023)
2. Export to PDF via File → Export → PDF
3. Open PDF and verify systematically

**PDF checklist:**

| Check | Expected | Pass/Fail |
|---|---|---|
| All pages rendered | No blank pages | |
| Page breaks correct | Objects not cut mid-display | |
| All KPI values present | Matches screen values | |
| Charts rendered as images | Charts visible, not blank | |
| Table rows complete | No truncated rows | |
| Maps rendered | Map image present | |
| Fonts correct | Corporate font, readable | |
| Colours present | Colour coding preserved | |
| Header/footer | Report title, date, page numbers | |
| Filter state visible | Current filter shown in PDF | |
| File size reasonable | < 10MB for standard report | |

---

## SLIDE 4 — Excel Export Testing

### VA 7.5 Excel/CSV Export Checks

**VA 7.5 exports data, not the chart image, to Excel/CSV.**

**Excel checklist:**

| Check | Expected | Pass/Fail |
|---|---|---|
| Column names correct | Business names, not technical names | |
| Row count matches screen | Same filter state applied | |
| Data types preserved | Numbers as numbers, dates as dates | |
| Decimal places correct | Same as report format | |
| Currency symbol absent | Remove £/$ from cells (for calculation) | |
| NULL values correct | Empty cell, not "." or "(Missing)" text | |
| Encoding correct | Unicode/UTF-8 for special characters | |
| No extra header rows | Clean data from row 1 | |
| No merged cells | Clean table for downstream processing | |
| File opens without errors | No "file format" warnings | |

**Post-export SAS validation:**
```sas
/* Import exported CSV and verify totals match LASR */
proc import datafile="C:\exports\sales_report_north_2023.csv"
  out=WORK.EXPORTED_DATA dbms=csv replace;
  getnames=yes;
run;

proc sql;
  select sum(sales_amount) as export_total from WORK.EXPORTED_DATA;
quit;
/* Compare to LASR total with same filter */
```

---

## SLIDE 5 — Scheduled Burst Export Testing

### Testing Automated Report Distribution

**SAS BI pattern:** VA reports auto-exported and emailed on schedule.

**Test cases for burst distribution:**

| Scenario | Check |
|---|---|
| Scheduled job runs | SAS Job Scheduler logs show success |
| Email received | All recipients receive email |
| Attachment present | PDF/Excel attached, not blank |
| Filter per recipient | Each person gets their correct slice of data |
| Correct date context | Report uses correct reporting period |
| File naming | `SalesReport_North_2023-10-01.pdf` (not generic) |
| Error handling | Failed export triggers alert to admin |

**Validate the schedule:**
```
SAS Management Console → Schedule Manager
  → Verify job: "Monthly_Sales_Report_Distribution"
  → Last run: SUCCESS
  → Next run: 2026-11-01 06:00
  → Recipients: [list]
```

---

## SLIDE 6 — Embedded Reports Testing

### VA Reports Embedded in Portals / SharePoint / Web Apps

**Embedding mechanisms in SAS 9.4 / VA 7.5:**
- SAS BI Portal portlets
- iFrame embedding via VA Viewer URL
- SAS Stored Process output in web apps
- SAS Web Report Studio integration

**Embedded report test cases:**

| Test | Expected Behaviour |
|---|---|
| Report loads in portal | No blank iframe, no timeout |
| Authentication SSO | User not prompted for re-login |
| Report reflects user context | Row-level security applied in portal |
| Filter state preserved | Filters set in portal persist in VA |
| Link-back to VA Viewer | "Open in VA" link works |
| Mobile responsive | Renders in mobile browser |
| Timeout behaviour | Graceful session timeout message |
| Cross-domain issues | No CORS errors in browser console |

---

## SLIDE 7 — DEMO: Verifying PDF Export vs Screen Values

### Live Demo — PDF Export Verification

**Scenario:** Finance team receives a monthly PDF. Values must exactly match the live report.

**Demo steps:**
1. Open VA Sales report → apply filter: Year=2023, Region=All
2. Note key values: Total Revenue, Top Product, Chart bars
3. Export → PDF
4. Open PDF → verify Revenue matches
5. Open SAS EG → run:

```sas
/* Verify the PDF value matches LASR */
proc sql;
  select sum(sales_amount) as total_revenue
        format=dollar15.2
  from MYLASRLIB.FACT_SALES
  where year(order_date) = 2023;
quit;
/* Expected: matches the PDF total */
```

6. Check page layout: no truncated objects, header/footer present
7. Check chart: bars visible, labels readable

---

## SLIDE 8 — SAS Stored Process Integration Testing

### When VA Calls a Stored Process

**SAS Stored Processes** act as a middleware between VA and custom SAS code.

**Integration test cases:**

| Scenario | Test |
|---|---|
| Stored Process executes | SAS log shows no errors |
| Parameters passed correctly | Output filtered as expected |
| Output dataset matches | Row count and values match expected |
| Error handling | Invalid parameter returns graceful message |
| Performance | Stored Process completes within SLA |
| Security | User can only access authorised data |

**Stored Process execution log check:**
```
SAS Management Console → Stored Process Manager
  → Stored Process: "SP_SALES_DETAIL_REPORT"
  → Execution log: [check for ERROR messages]
  → Output: WORK.SP_OUTPUT dataset
```

---

## SLIDE 9 — API / Web Services Integration Testing

### SAS BI APIs in SAS 9.4

**Available API surface in SAS 9.4:**
- SAS Web Services (SOAP)
- SAS Stored Process Web Service
- SAS BI Web Services
- VA Report Services (REST, available from VA 7.4+)

**API test checklist:**

| Test | Method |
|---|---|
| Endpoint available | HTTP GET returns 200 |
| Authentication | Token/credentials accepted |
| Parameter validation | Invalid params return 4xx error |
| Response structure | JSON/XML matches expected schema |
| Data values correct | API response matches direct LASR query |
| Performance | Response within SLA (e.g. < 2 seconds) |
| Error messages | Informative, not exposing internals |
| SSL/TLS | HTTPS enforced, no downgrade |

**Simple API test with SAS:**
```sas
/* Call VA REST API to get report metadata */
filename resp temp;
proc http
  url    = "https://va-server:8085/SASVisualAnalytics/rest/reports"
  method = "GET"
  out    = resp
  ct     = "application/json";
  headers
    "Authorization" = "Bearer &access_token";
run;
libname jresp json fileref=resp;
proc print data=jresp.root; run;
```

---

## SLIDE 10 — Module 7 Checklist

### Export & Integration Sign-off Criteria

**PDF Export:**
- [ ] All pages render correctly
- [ ] Values match screen values
- [ ] Layout clean (no truncation, page breaks correct)
- [ ] Header/footer present

**Excel/CSV Export:**
- [ ] Data types correct
- [ ] Row counts match screen
- [ ] Encoding correct

**Scheduled Distribution:**
- [ ] Schedule tested and confirmed running
- [ ] All recipients verified

**Embedded Reports:**
- [ ] iFrame/portlet renders correctly
- [ ] SSO authentication works
- [ ] RLS applied in embedded context

**APIs:**
- [ ] All endpoints tested
- [ ] Response values validated against LASR

---

## SLIDE 11 — Module 7 Checkpoint

### Discussion Questions

1. Have you encountered PDF export defects where charts rendered as blank images?
2. How do you validate that burst distribution sends the correct slice to each recipient?
3. Do you include API testing in your VA report test plan?

**Next:** Module 8 — Performance Testing

---

*Module 7 | SAS QMM ETL & BI Testing Workshop*
