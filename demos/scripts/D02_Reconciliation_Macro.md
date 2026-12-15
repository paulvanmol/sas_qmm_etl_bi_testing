# D2 – Reusable Reconciliation Macro

**Module:** 2 — ETL Testing | **Duration:** 10 min | **Prepared assets:** Section 02 of `QMM_VA_demo_programs.sas`, `CTL.RECON_CONTROL`

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Show how `%recon` works as a reusable, parameter-driven quality gate. Demonstrate the difference between running with and without the reject table, and show how PROC COMPARE pinpoints the differing group. Establish `CTL.RECON_CONTROL` as the ongoing test evidence feed.

---

## Steps (say / do)

1. Explain the `%recon` parameters: `src=`, `tgt=`, `rej=`, `key=`, `measure=`, `by=`, `tol=`, `stage=`. Point out that every parameter is documented in the header comment.
2. **Run with `rej=`** (the full call including the reject table as offset):
   - Walk through the output: `ROW_BALANCE PASS`, `MEASURE_BALANCE PASS`.
   - Open `CTL.RECON_CONTROL` — one new record per check per run.
3. **Run without `rej=`** (comment out the parameter):
   - Walk through the output: `ROW_BALANCE FAIL` (difference = −5), `MEASURE_BALANCE FAIL`.
   - Ask participants: *why does removing the reject offset cause failure?*
4. Run **PROC COMPARE** by `ORG_ID` to pinpoint which group differs:
   - Shows `O001` (duplicate) and the missing/unknown organisations as the diverging groups.
5. Return to `CTL.RECON_CONTROL` — show it now has four records (two runs × two checks). Explain: this table is the QMM-TE-001 test execution log for every ETL run, automatically populated.

---

## Expected Finding

Without `rej=`, row balance fails by exactly **5** (the five planted rows). PROC COMPARE identifies `O001` (duplicate) and the rows with missing/unknown organisation as the diverging groups.

---

## Evidence to Capture

- [ ] `CTL.RECON_CONTROL` — records for both runs (with and without rejects)
- [ ] PROC COMPARE listing (by-group differences)
- [ ] Run IDs for both executions

---

## Fallback (environment unavailable)

Show the pre-run output saved as PDF in the deck appendix.

---

## SAS Code

```sas
/* ============================================================
   Section 02 — Reusable Reconciliation Macro
   Run after Section 00 (data generation) has executed.
   ============================================================ */

/* -- RUN 1: with reject table (all checks should PASS) ------- */
%recon(
  src   = SRC.TRANSACTIONS,
  tgt   = MART.FACT_TRX,
  rej   = MART.REJECT_TRX,
  key   = TRX_ID,
  measure = AMOUNT,
  by    = ORG_ID,
  tol   = 0.01,
  stage = SOURCE_TO_MART
);

/* Show the control table */
title "CTL.RECON_CONTROL after Run 1 (with rejects)";
proc print data=CTL.RECON_CONTROL noobs; run;
title;

/* -- RUN 2: without reject table (ROW/MEASURE balance FAIL) -- */
%recon(
  src   = SRC.TRANSACTIONS,
  tgt   = MART.FACT_TRX,
  /* rej= intentionally omitted */
  key   = TRX_ID,
  measure = AMOUNT,
  by    = ORG_ID,
  tol   = 0.01,
  stage = SOURCE_TO_MART_NOREJECTS
);

/* Show the control table — now 4 records */
title "CTL.RECON_CONTROL after Run 2 (without rejects — FAIL expected)";
proc print data=CTL.RECON_CONTROL noobs; run;
title;

/* -- PROC COMPARE by ORG_ID to pinpoint diverging groups ----- */
proc sql;
  create table work.src_by_org as
    select ORG_ID, count(*) as n, sum(AMOUNT) as total
    from SRC.TRANSACTIONS group by ORG_ID order by ORG_ID;
  create table work.tgt_by_org as
    select ORG_ID, count(*) as n, sum(AMOUNT) as total
    from MART.FACT_TRX group by ORG_ID order by ORG_ID;
quit;

ods html;
title "PROC COMPARE by ORG_ID — diverging groups highlighted";
proc compare base=work.src_by_org compare=work.tgt_by_org
             criterion=0.01;
  id ORG_ID;
run;
title;
ods html close;
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D2.1 | `%recon` with `rej=` runs: all 4 checks PASS | ROW_BALANCE diff = 0; MEASURE_BALANCE within 0.01 |
| D2.2 | `%recon` without `rej=`: ROW_BALANCE and MEASURE_BALANCE FAIL | ROW_BALANCE diff = −5 |
| D2.3 | PROC COMPARE by ORG_ID output is readable on screen | Differing groups listed; not too long (use ODS HTML) |
| D2.4 | `CTL.RECON_CONTROL` accumulates one record per check per run | Earlier dry-run records cleaned or explained |

---

[← Back to README](../../README.md)
