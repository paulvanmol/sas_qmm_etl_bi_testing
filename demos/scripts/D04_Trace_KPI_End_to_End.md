# D4 – Trace One KPI End to End

**Module:** 3 — BI Testing Architecture | **Duration:** 12 min | **Prepared assets:** Requirements matrix (KPI-01), DI Studio lineage, section 04 of `QMM_VA_demo_programs.sas`, VA Transactions Dashboard

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Show the full traceability chain for one KPI: requirement → source column → DI lineage → MART table → LASR table → VA report object. Locate a defect at the VA layer, not the ETL layer.

---

## Steps (say / do)

1. Read the **KPI-01 definition** aloud from the requirements matrix: *"Number of distinct active transactions in the selected month."*
   - Key words: **distinct**, **active** (STATUS='A'), **selected month** (prompt-driven filter).
2. In DI Studio, open the job and use **Impact Analysis** on `TRX_ID` to trace it from source to mart. Show participants the lineage path.
3. In SAS EG / Studio, run the **MART query** (section 04): `COUNT(DISTINCT TRX_ID) WHERE STATUS='A' AND month = March 2026`.
4. Run the same query against **LASR** via the SASIOLA libname. Values should match the mart.
5. Open the **Transactions Dashboard** in VA, select March 2026, read the KPI tile value.
6. Fill in the **four-value comparison table** on the flipchart/slide:

| Layer | Value | Match? |
|---|---|---|
| Requirement definition | Distinct active TRX | — |
| MART (PROC SQL) | ________ | — |
| LASR (SASIOLA) | ________ | = MART ✓ |
| VA KPI tile | ________ | > MART ✗ |

7. Ask: *at which layer does the value diverge?*
8. Open VA Designer → KPI tile properties. Reveal the planted defect: **Sum of a count column** is used instead of **Distinct count of TRX_ID**.

---

## Expected Finding

MART and LASR agree. The VA KPI shows a **higher** value because the data item uses `Sum` of a pre-aggregated count column instead of `Distinct count` of `TRX_ID`. This is a **VA data-item defect**, not an ETL defect.

---

## Evidence to Capture

- [ ] Four-value comparison table (completed with actual values)
- [ ] VA screenshot with March 2026 filter visible
- [ ] Defect record: ID, description, severity, owner

---

## Fallback (environment unavailable)

Use pre-captured screenshots of the VA KPI with filter visible and the data-item properties panel.

---

## SAS Code

```sas
/* ============================================================
   Section 04 — KPI Trace: MART vs LASR vs VA
   Replace macro vars with your environment values.
   ============================================================ */
%let lasrhost = lasr.example.com;
%let lasrport = 10010;
%let lasrtag  = WORKSHOP;

/* -- Step 1: KPI query on MART ------------------------------- */
title "KPI-01 on MART — distinct active transactions, March 2026";
proc sql;
  select count(distinct TRX_ID) as kpi_mart label="Distinct TRX (mart)"
  from MART.FACT_TRX
  where STATUS = 'A'
    and year(TRX_DATE)  = 2026
    and month(TRX_DATE) = 3;
quit;
title;

/* -- Step 2: same query on LASR ------------------------------ */
libname LASRLIB sasiola
  host = "&lasrhost"
  port = &lasrport
  tag  = "&lasrtag";

title "KPI-01 on LASR — should equal MART";
proc sql;
  select count(distinct TRX_ID) as kpi_lasr label="Distinct TRX (LASR)"
  from LASRLIB.FACT_TRX
  where STATUS = 'A'
    and year(TRX_DATE)  = 2026
    and month(TRX_DATE) = 3;
quit;
title;

/* -- Step 3: four-value comparison table (manual entry) ------ */
data work.kpi_trace;
  length layer $20 value 8 note $60;
  layer="MART";       value=.;  note="From PROC SQL above";   output;
  layer="LASR";       value=.;  note="Should = MART";         output;
  layer="VA KPI tile";value=.;  note="Read from dashboard";   output;
run;

title "KPI Trace — fill in values from each layer";
proc print data=work.kpi_trace noobs; run;
title;
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D4.1 | KPI-01 query on MART (March 2026, STATUS='A') returns a value | Value recorded: ________ |
| D4.2 | Same query on LASRLIB returns the same value | Value = MART value |
| D4.3 | VA tile with March 2026 selected shows higher value | Planted defect confirmed |
| D4.4 | Four-value comparison table prepared on slide/flipchart | Ready to fill in live |

---

[← Back to README](../../README.md)
