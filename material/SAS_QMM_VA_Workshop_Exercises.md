# SAS QMM & VA Testing Workshop: Hands-on Exercises

Environment: SAS 9.4 with DI Studio, SAS BI with Visual Analytics 7.5 (LASR). Replace host, port and library paths with your own. Check the LASR `TAG=` value in your environment (SMC / VA Administrator).

## Setup (run once)

```sas
libname src  "/data/workshop/src";
libname dw   "/data/workshop/dw";
libname dq   "/data/workshop/dq";
libname perf "/data/workshop/perf";

/* Source orders with seeded defects: missing id, negative amount, future date */
data src.orders;
  call streaminit(1);
  length region $5;
  do order_id=1 to 5000;
    region=scan("North South East West",ceil(rand('uniform')*4));
    amount=round(rand('uniform')*1000,.01);
    order_date='01JAN2024'd+floor(rand('uniform')*365);
    if mod(order_id,997)=0 then order_id=.;
    if mod(order_id,501)=0 then amount=-amount;
    if order_id=4321 then order_date=today()+30;
    output;
  end;
  format order_date date9.;
run;

/* Results table used by every test */
data dq.test_results;
  length test $60 status $4 detail $200 ts 8;
  format ts datetime20.;
  stop;
run;
```

---

## Exercise 1: Quality Plan and traceability (Module 1, 20 min)

Based on the SAS QMM Quality Plan and SDM Requirements Matrix.

1. Pick one DI job and one VA report. Score product risk: impact (1-5) x likelihood (1-5).
2. Draft the Quality Plan: which QMM test types apply, who executes, what evidence is produced.

| QMM test type | Applies? | Owner (not the developer) | Evidence |
|---|---|---|---|
| Unit | | | SASUnit report |
| Integration | | | |
| Data load | | | |
| Performance (load) | | | |
| Security | | | |
| System verification (smoke) | | | |
| Peer review / code walk-through | | | |
| UAT (customer-managed) | | | |

3. Add traceability rows so each requirement can be followed forward and backward:

| Req ID | Design item (job / report) | Test case ID | Result |
|---|---|---|---|
| REQ-001 | j_load_orders | TC-001 | |

---

## Exercise 2: Unit test a DI job with PROC COMPARE (Module 2, 25 min)

Goal: run a job on fixed input and compare its output to a frozen baseline.

1. Build a DI job `j_load_orders`: `src.orders` -> Table Loader -> `dw.fact_orders`.
2. Freeze the expected output once: `data dw.fact_orders_baseline; set dw.fact_orders; run;`
3. Add this macro to a **User Written** transform or the job's **Post-process** code:

```sas
%macro ut_compare(base=, comp=, id=, testname=);
  proc compare base=&base compare=&comp
               out=work._diff outnoequal outbase outcomp noprint;
    %if %length(&id) %then %do; id &id; %end;
  run;
  %let rc=&sysinfo;  /* capture immediately; 0 = identical */
  data work._res;
    length test $60 status $4 detail $200;
    test="&testname"; ts=datetime();
    status=ifc(&rc=0,'PASS','FAIL');
    detail="SYSINFO=&rc";
    format ts datetime20.;
  run;
  proc append base=dq.test_results data=work._res force; run;
%mend;

%ut_compare(base=dw.fact_orders_baseline, comp=dw.fact_orders,
            testname=UT j_load_orders);
```

4. Change a transformation rule (for example round amount) and rerun. The test must FAIL. Inspect `work._diff`.

---

## Exercise 3: Data quality rules, rejects and reconciliation (Module 2, 30 min)

Part A: rules with a rejects table (put in a User Written transform):

```sas
data work.valid work.rejects;
  set src.orders;
  length reject_reason $40;
  if missing(order_id)        then reject_reason='ORDER_ID missing';
  else if amount<0            then reject_reason='AMOUNT negative';
  else if order_date>today()  then reject_reason='Future ORDER_DATE';
  if reject_reason ne '' then output work.rejects;
  else output work.valid;
run;
```

Part B: reconciliation as post-process code on the loader, with a threshold:

```sas
proc sql noprint;
  select count(*), sum(amount) into :s_n trimmed, :s_sum trimmed from work.valid;
  select count(*), sum(amount) into :t_n trimmed, :t_sum trimmed from dw.fact_orders;
quit;

data _null_;
  ok = (&s_n = &t_n) and (abs(&s_sum - &t_sum) < 0.01);
  call symputx('ok', ok);
run;

data work._res;
  length test $60 status $4 detail $200;
  test="Recon valid->fact_orders"; ts=datetime(); format ts datetime20.;
  status=ifc(&ok=1,'PASS','FAIL');
  detail=catx(' ','src',&s_n,&s_sum,'tgt',&t_n,&t_sum);
run;
proc append base=dq.test_results data=work._res force; run;
```

Part C (monitoring): schedule the job and chart `dq.test_results` by day and status. Rejects over 1% of input should raise an alert.

---

## Exercise 3A: Automated unit test with SASUnit (Module 2b, 25 min)

Goal: replace the hand-made `%ut_compare` with a SASUnit scenario. Macro and parameter names follow SASUnit 1.x; check them against your installed version and its documentation.

Folder layout in Git:

```
project/
  src/            deployed DI job code (j_load_orders.sas) and macros
  tests/
    scenarios/    test_j_load_orders.sas
    data/in/      fixed input tables
    data/ref/     expected output tables
  ci/             run_sasunit.sas, run_integration.sas
  Jenkinsfile
```

Scenario `tests/scenarios/test_j_load_orders.sas`:

```sas
%initScenario(i_desc=Unit test of deployed DI job j_load_orders);

libname src  "/project/tests/data/in";    /* job reads src.orders: point it at test input */
libname dw   "/project/tests/work/dw";    /* throwaway target */
libname tref "/project/tests/data/ref";

%initTestcase(i_object=j_load_orders.sas, i_desc=Valid rows loaded, rejects separated);
  %include "/project/src/j_load_orders.sas";
%endTestcall();

%assertColumns(i_expected=tref.fact_orders, i_actual=dw.fact_orders,
               i_desc=Target equals reference, i_fuzz=0.001);
%assertColumns(i_expected=tref.rejects, i_actual=dw.rejects,
               i_desc=Rejects equal reference);
%assertLog(i_errors=0, i_warnings=0, i_desc=No errors or warnings in the job log);
%endTestcase();

%endScenario();
```

Runner `ci/run_sasunit.sas`:

```sas
%let ws=%sysget(SYSPARM);   /* workspace path passed by Jenkins */

%runSASUnit(
  i_source       = &ws/src,
  i_sasunitroot  = /opt/sasunit,
  i_target_dir   = &ws/target,
  i_overwrite    = 1,
  i_junit        = 1          /* JUnit XML for Jenkins */
);
```

Tasks:
1. Create the input and reference tables from the Exercise 3 data (valid rows only in the reference).
2. Run the runner locally and open the HTML report.
3. Break the job (change a rejection rule). The test must fail. Fix it again.
4. Add a boundary test case: amount = 0 and amount = -0.01 (QMM closed box boundaries).

---

## Exercise 3B: Integration tests and Jenkins pipeline (Module 2b, 30 min)

Integration test: deployed jobs run in dependency order, then assertions on the final tables. `ci/run_integration.sas`:

```sas
%let ws=%sysget(SYSPARM);
%include "&ws/src/j_extract_orders.sas";
%include "&ws/src/j_load_orders.sas";
%include "&ws/src/j_build_marts.sas";
/* then run SASUnit scenarios in tests/scenarios_int that assert on mart tables */
```

`Jenkinsfile` (Windows agent with SAS 9.4; use `sh` and `sas` on Linux):

```groovy
def sasRun = { String prog ->
  def rc = bat(returnStatus: true, script:
    "\"C:\\Program Files\\SASHome\\SASFoundation\\9.4\\sas.exe\" " +
    "-sysin \"%WORKSPACE%\\ci\\${prog}\" -sysparm \"%WORKSPACE%\" " +
    "-log \"%WORKSPACE%\\target\\${prog}.log\" -nosplash -noterminal")
  if (rc > 1) { error("SAS ended with return code ${rc} in ${prog}") }  // 1 = warnings only
}

pipeline {
  agent { label 'sas94' }
  options { timestamps() }
  stages {
    stage('Checkout')    { steps { checkout scm } }
    stage('Unit')        { steps { script { sasRun('run_sasunit.sas') } } }
    stage('Integration') { steps { script { sasRun('run_integration.sas') } } }
    stage('Promote') {
      when { branch 'main' }
      steps { echo 'Quality gate passed: promote deployed jobs to TEST' }
    }
  }
  post {
    always {
      junit allowEmptyResults: true, testResults: 'target/**/*.xml'
      archiveArtifacts artifacts: 'target/**/*.html, target/**/*.log', allowEmptyArchive: true
    }
    failure { echo 'Quality gate failed: do not promote' }
  }
}
```

Tasks:
1. Create a Jenkins pipeline job from the repository (multibranch) and run it green.
2. Break a rule on a branch, push, and watch the Unit stage fail. Open the JUnit trend.
3. Archive the HTML report and attach it to the QMM test results summary (run number, executed / passed / failed).
4. Discuss: which defects does the pipeline catch, and which still need a human (peer review, UAT)?

---

## Exercise 4: Trace a KPI end to end (Module 3, 15 min)

1. Choose one VA KPI. Write its definition (source column, filter, aggregation).
2. Find the DI job loading it, the SAS table, the LASR table (SAS Management Console / VA Administrator) and the report object.
3. At each hop record one test point and how you would verify it. Share a diagram per group.

---

## Exercise 5: LASR vs source validation (Module 4, 30 min)

Load to LASR, then reconcile aggregates:

```sas
libname valasr sasiola host="lasr.example.com" port=10010 tag=HPS;

data valasr.orders;
  set dw.fact_orders;
run;

%macro va_recon(lasrlib=, lasrtbl=, srclib=, srctbl=, measure=, groupby=, tol=0.0001);
  proc sql;
    create table work.src_agg as
      select &groupby, count(*) as n, sum(&measure) as total
      from &srclib..&srctbl group by &groupby order by &groupby;
    create table work.lasr_agg as
      select &groupby, count(*) as n, sum(&measure) as total
      from &lasrlib..&lasrtbl group by &groupby order by &groupby;
  quit;

  proc compare base=work.src_agg compare=work.lasr_agg criterion=&tol noprint; run;
  %let rc=&sysinfo;

  data work._res;
    length test $60 status $4 detail $200;
    test="VA recon &lasrtbl by &groupby"; ts=datetime(); format ts datetime20.;
    status=ifc(&rc=0,'PASS','FAIL'); detail="SYSINFO=&rc";
  run;
  proc append base=dq.test_results data=work._res force; run;
%mend;

%va_recon(lasrlib=valasr, lasrtbl=orders, srclib=dw, srctbl=fact_orders,
          measure=amount, groupby=region);
```

Then compare the same totals with the numbers shown in the VA report (default aggregation: Sum vs Average). Python variant with saspy:

```python
import saspy, pandas as pd

sas = saspy.SASsession(cfgname="default")   # your saspy config name
src   = sas.sd2df("work.src_agg")
lasr  = sas.sd2df("work.lasr_agg")

merged = src.merge(lasr, on="region", suffixes=("_src", "_lasr"))
merged["ok"] = (merged.n_src == merged.n_lasr) & \
               ((merged.total_src - merged.total_lasr).abs() < 0.01)
print(merged)
assert merged.ok.all(), "LASR does not match source"
```

---

## Exercise 6: Defect hunt (Module 5, 20 min)

Build or receive a report with these seeded defects. Pairs have 10 minutes to find them, then compare.

| # | Seeded defect | Where to look |
|---|---|---|
| 1 | Sum used instead of Average | KPI / bar chart |
| 2 | Categories sorted alphabetically instead of by value | Bar chart |
| 3 | Truncated axis label | Chart |
| 4 | Display rule threshold off by one (at vs above) | KPI colour |
| 5 | Missing values shown as 0 | Table / chart |
| 6 | Unmatched geography on map | Geo map |
| 7 | Different Y axis scale across panels | Chart panels |
| 8 | Wrong default filter value | Prompt |

Record evidence: report, object, expected, actual, screenshot.

---

## Exercise 7: Filter decision table (Module 6, 20 min)

Report with filters Region, Year, Product. Fill in expected results and execute.

| Case | Region | Year | Product | Expected |
|---|---|---|---|---|
| 1 | default | default | default | Equals unfiltered totals |
| 2 | one | one | one | Single-cell match to source |
| 3 | multiple | one | all | Sum of per-region values |
| 4 | none selected | one | one | Defined behaviour (all or empty) |
| 5 | cascade: change Region | Year list refreshes | | Only valid years offered |
| 6 | drill-down | Year -> Quarter -> Month | | Month sum equals Year total |

---

## Exercise 8: Excel export reconciliation (Module 7, 20 min)

Export the report table to Excel, then:

```python
import pandas as pd, numpy as np

export = pd.read_excel("va_export.xlsx", sheet_name=0)
export.columns = [c.strip().lower() for c in export.columns]

by_region = export.groupby("region", as_index=False)["amount"].sum()
expected  = sas.sd2df("work.src_agg")[["region","total"]]

chk = by_region.merge(expected, on="region")
chk["ok"] = np.isclose(chk.amount, chk.total, atol=0.01)
print(chk)
assert chk.ok.all()
```

Also check: row count equals the report, numeric cells are numbers (not text), rounding matches the report.

---

## Exercise 9: Performance on 10M rows (Module 8, 35 min)

```sas
data perf.big_orders;
  call streaminit(42);
  length region $5;
  do id=1 to 1e7;
    region=scan("North South East West",ceil(rand('uniform')*4));
    customer_id=ceil(rand('uniform')*500000);
    amount=round(rand('uniform')*1000,.01);
    order_date='01JAN2023'd+floor(rand('uniform')*730);
    output;
  end;
  format order_date date9.;
run;

options fullstimer;
%let t0=%sysfunc(datetime());
data valasr.big_orders;
  set perf.big_orders(keep=region customer_id amount order_date);
run;
%put NOTE: LASR load seconds = %sysevalf(%sysfunc(datetime())-&t0);
```

Measure with a stopwatch and record (3 runs each, cold and warm):

| Scenario | Run 1 | Run 2 | Run 3 | Threshold | Result |
|---|---|---|---|---|---|
| Open report (cold) | | | | < 5 s | |
| Open report (cached) | | | | < 3 s | |
| Filter: Region (4 values) | | | | < 2 s | |
| Filter: Customer (500k values) | | | | < 3 s | |

Then tune (drop unused columns, pre-aggregate, sort source) and repeat. Log the outcome in `dq.test_results`.

---

## Exercise 10: Security personas (Module 9, 35 min)

Set up: row-level permission condition on `big_orders` (for example, `region` by user group), plus a folder ACL and capability restriction per role.

| Persona | Expected rows | Visible report folders | Export allowed |
|---|---|---|---|
| North analyst | Region = North only | Sales | Yes |
| Manager | All regions | Sales, Management | Yes |
| Viewer | Region = West only | Sales | No |

Run as each persona:

```sas
proc sql;
  select region, count(*) as n, sum(amount) as total
  from valasr.big_orders group by region;
quit;
```

Leakage check on an exported file:

```python
import pandas as pd, re
sheets = pd.read_excel("va_export.xlsx", sheet_name=None)
pattern = re.compile(r"[\w.]+@[\w.]+|\b\d{2}\.\d{2}\.\d{2}-\d{3}\.\d{2}\b")
for name, df in sheets.items():
    hits = df.astype(str).apply(lambda col: col.str.contains(pattern)).any()
    print(name, "sensitive pattern in:", list(hits[hits].index))
```

Also test: hidden columns in tooltips and details data, and values in the SAS log or exported file names.
