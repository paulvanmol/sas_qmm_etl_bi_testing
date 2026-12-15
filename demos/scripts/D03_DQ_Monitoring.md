# D3 – Data Quality Monitoring

**Module:** 2 — ETL Testing | **Duration:** 8 min | **Prepared assets:** Section 03 of `QMM_VA_demo_programs.sas`, `CTL.DQ_HISTORY` loaded to LASR, 'Data Quality' VA report

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Show how DQ rules are catalogued, how daily pass-rates are tracked in `CTL.DQ_HISTORY`, and how the Data Quality VA report makes breaches visible with display rules — closing the loop from ETL to operations monitoring.

---

## Steps (say / do)

1. Show the **rule catalogue** (slide or printed): rule ID, dimension (completeness / uniqueness / validity / accuracy / consistency / timeliness), threshold (%), owner.
2. Run **section 03** of `QMM_VA_demo_programs.sas`. Print the breach rows — `DQ03` (uniqueness) drops to 98.1% on a day 6 days ago.
3. Open the **Data Quality VA report**:
   - Trend line per rule (30-day window)
   - Rule table with display rule: green ≥ threshold, amber within 2%, red below
   - Find `DQ03` — it shows amber/red on the breach day
4. Click on the breach day. Identify: rule ID, dimension, pass rate, threshold, owner.
5. Discuss the alert mechanism: DI Studio job Status Handling can send an email on the night the breach occurs — the owner receives the DQ report as an attachment without having to open VA.

---

## Expected Finding

`DQ03` drops to **98.1%** on one day and shows amber/red. All other rules stay green across the 30-day window.

---

## Evidence to Capture

- [ ] DQ trend screenshot (30-day view, DQ03 breach visible)
- [ ] Breach record: rule ID, dimension, pass rate, owner, action taken

---

## Fallback (environment unavailable)

Show the PROC PRINT output from section 03 and a screenshot of the Data Quality report from the dry run.

---

## SAS Code

```sas
/* ============================================================
   Section 03 — DQ History and Monitoring
   Run after Section 00. Requires CTL library assigned.
   ============================================================ */

/* -- Rule catalogue ------------------------------------------ */
data CTL.DQ_RULES;
  length rule_id $6 dimension $15 description $60 threshold 8
         owner $40;
  infile datalines dlm='|';
  input rule_id $ dimension $ description $ threshold owner $;
  datalines;
DQ01|Completeness|TRX_ID not null|100|ETL Lead
DQ02|Validity|AMOUNT > 0|99|ETL Lead
DQ03|Uniqueness|TRX_ID unique per load|99.5|Data Steward
DQ04|Validity|CATEGORY in reference list|100|Data Steward
DQ05|Timeliness|Load within 06:00 SLA|100|Operations
;
run;

/* -- Generate 120 days of DQ history with one planted breach -- */
data CTL.DQ_HISTORY;
  call streaminit(42);
  set CTL.DQ_RULES;
  do day = -119 to 0;
    check_date = today() + day;
    /* DQ03 breaches 6 days ago */
    if rule_id = 'DQ03' and day = -6
      then pass_rate = 98.1;
    else pass_rate = threshold - rand('uniform') * 0.3;
    pass_rate = min(100, max(pass_rate, threshold - 3));
    output;
  end;
  format check_date date9.;
  drop day;
run;

/* -- Print breaches ------------------------------------------ */
title "DQ Breaches — pass_rate below threshold";
proc sql;
  select h.rule_id, h.dimension, h.check_date,
         h.pass_rate format=8.2,
         r.threshold format=8.2,
         r.owner
  from CTL.DQ_HISTORY h
  join CTL.DQ_RULES   r on h.rule_id = r.rule_id
  where h.pass_rate < r.threshold
  order by h.check_date desc;
quit;
title;

/* -- Load DQ_HISTORY to LASR for the VA report --------------- */
/* Replace &lasrhost, &lasrport, &lasrtag with your values      */
libname LASRLIB sasiola
  host = "&lasrhost"
  port = &lasrport
  tag  = "&lasrtag";

data LASRLIB.DQ_HISTORY;
  set CTL.DQ_HISTORY;
run;
data LASRLIB.DQ_RULES;
  set CTL.DQ_RULES;
run;
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D3.1 | 'Data Quality' VA report opens on `DQ_HISTORY` | Trend per rule and rule table render |
| D3.2 | Display rule green/amber/red on PASS_RATE works | DQ03 breach day shows amber/red |
| D3.3 | Owner and threshold columns visible in rule table | Matches rule catalogue on slide |
| D3.4 | Alert mechanism confirmed or presented as concept | Email from job status handling or scheduled check |

---

[← Back to README](../../README.md)
