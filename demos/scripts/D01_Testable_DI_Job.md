# D1 – A Testable DI Studio Job

**Module:** 2 — ETL Testing | **Duration:** 12 min | **Prepared assets:** DI Studio job `J_LOAD_TRANSACTIONS`, defect dataset, `CTL.RECON_CONTROL`

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Show participants what a testable DI Studio job looks like: layered flow, Data Validation transformation, Table Loader with audit columns, Status Handling writing evidence to a control table, and a reconciliation node that gates the LASR publish.

---

## Steps (say / do)

1. Open `J_LOAD_TRANSACTIONS` in DI Studio and show the layered flow on screen:
   `Extract → Data Validation → Table Loader → User Written Code (%recon) → LASR Loader`
2. Open the **Data Validation** transformation. Walk through the three rule types configured:
   - Missing-value check on `TRX_ID` and `ORG_ID`
   - Invalid-value check (lookup against `CATEGORIES` and `ORGANISATIONS`)
   - Duplicate check on `TRX_ID`
   - Point out the **Error table** and **Exception table** settings — rejects land here, not silently dropped.
3. Open the **Table Loader** mapping tab. Show `RUN_ID` and `LOAD_DTTM` as system-derived columns — every row is traceable to a run.
4. Open the **Return Code Check / Status Handling** tab. Explain the three capabilities:
   - **Job status to SAS dataset** (`CTL.JOB_STATUS_LOG`): run ID, job name, start/end time, status, row counts — this IS the QMM-TE-001 test execution log entry for the run.
   - **Email alert to Operations**: on failure or warning, an email fires with job name, run ID and error message — integrates with incident management.
   - **Reconciliation report attachment**: the `CTL.RECON_CONTROL` record or a rendered HTML log can be attached to the alert email, delivering test evidence automatically to sign-off owners.
5. Open the **User Written Code** node. Show the `%recon` call: it runs before the LASR loader and the LASR load only proceeds if all balance checks pass.
6. **Run the job** on the defect dataset (50 000 rows with 5 planted errors). Open the SAS log and walk through the return codes.
7. Open `MART.REJECT_TRX` — show the 5 rows with reason codes.
8. Open `CTL.RECON_CONTROL` — show the new run record: row balance PASS, measure balance PASS (rejects are accounted for in the balance formula).
9. Use **Impact Analysis / Reverse Impact Analysis** on the `AMOUNT` column to show lineage from source to LASR.

---

## Expected Finding

Five rows end up in the exception/reject table with reason codes:
`DUPLICATE_KEY`, `UNKNOWN_ORG`, `MISSING_ORG`, `INVALID_CATEGORY`, `NEGATIVE_AMOUNT`.

Row and measure balance still **PASS** because the reconciliation formula is:
`source rows = target rows + rejected rows`

---

## Evidence to Capture

- [ ] Job log with return codes
- [ ] `MART.REJECT_TRX` — 5 rows with reason codes
- [ ] `CTL.RECON_CONTROL` — control record for the run (run ID, all checks PASS)
- [ ] Lineage screenshot (Impact Analysis on AMOUNT)

---

## Fallback (environment unavailable)

Run section 02 of `QMM_VA_demo_programs.sas` and show the reject table and reconciliation output from the log. Use pre-captured lineage screenshots stored in the deck appendix.

---

## SAS Code

```sas
/* Status Handling — write job run record to control dataset */
/* Place in User Written Code node or Post-process code      */
data work._job_status;
  length job_name $60 status $10 detail $200;
  job_name   = "J_LOAD_TRANSACTIONS";
  run_id     = "&run_id";       /* macro var set earlier in job */
  start_dttm = input("&start_dttm", datetime20.);
  end_dttm   = datetime();
  src_rows   = &src_n;
  tgt_rows   = &tgt_n;
  rej_rows   = &rej_n;
  status     = ifc(&ok, "PASS", "FAIL");
  detail     = "src=&src_n tgt=&tgt_n rej=&rej_n";
  format start_dttm end_dttm datetime20.;
run;
proc append base=CTL.JOB_STATUS_LOG data=work._job_status force; run;

/* Reconciliation — called from User Written Code node        */
%macro recon(src=, tgt=, rej=, key=, measure=, by=, tol=0.01, stage=);
  proc sql noprint;
    select count(*), sum(&measure)
      into :s_n trimmed, :s_sum trimmed from &src;
    select count(*), sum(&measure)
      into :t_n trimmed, :t_sum trimmed from &tgt;
    %if %length(&rej) %then %do;
      select count(*), sum(&measure)
        into :r_n trimmed, :r_sum trimmed from &rej;
    %end;
    %else %do; %let r_n=0; %let r_sum=0; %end;
  quit;

  %let row_ok = %sysevalf(&s_n = %sysevalf(&t_n + &r_n));
  %let sum_ok = %sysevalf(%sysfunc(abs(%sysevalf(&s_sum
                - %sysevalf(&t_sum + &r_sum)))) <= &tol);

  data work._recon_rec;
    length stage $40 check $20 status $4 detail $200;
    stage   = "&stage";
    run_id  = "&run_id";
    run_dttm= datetime(); format run_dttm datetime20.;

    check="ROW_BALANCE";
    status=ifc(&row_ok,"PASS","FAIL");
    detail=catx(" ","src",&s_n,"tgt",&t_n,"rej",&r_n);
    output;

    check="MEASURE_BALANCE";
    status=ifc(&sum_ok,"PASS","FAIL");
    detail=catx(" ","src",&s_sum,"tgt",&t_sum,"rej",&r_sum);
    output;
  run;
  proc append base=CTL.RECON_CONTROL data=work._recon_rec force; run;

  /* Gate: abort if any check failed */
  proc sql noprint;
    select count(*) into :fail_n from work._recon_rec where status="FAIL";
  quit;
  %if &fail_n > 0 %then %do;
    %put ERROR: Reconciliation FAILED at stage &stage — aborting publish.;
    %abort cancel;
  %end;
%mend recon;
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D1.1 | `J_LOAD_TRANSACTIONS` opens; layered flow fits screen | Extract → DV → Loader → UWC → LASR visible |
| D1.2 | Data Validation: missing, invalid (lookup), duplicate on TRX_ID | Error and exception tables defined |
| D1.3 | Table Loader maps RUN_ID and LOAD_DTTM | Visible in Mappings tab |
| D1.4 | Return Code Check writes to control table and aborts on error | Action defined and tested |
| D1.5 | User Written Code includes %recon (via autocall or %include) | Macro resolves in job session |
| D1.6 | Job runs end-to-end on 50k defect data | Completes without ERROR; runtime recorded |
| D1.7 | Exception table contains 5 planted rows with reason codes | Matches MART.REJECT_TRX |
| D1.8 | Control table shows PASS for all checks | New run ID present |
| D1.9 | Impact/reverse impact analysis on AMOUNT returns in < 30 s | Lineage displayed |
| D1.10 | Fallback screenshots captured: flow, validation, log, exception, lineage | Stored in deck appendix |

---

[← Back to README](../../README.md)
