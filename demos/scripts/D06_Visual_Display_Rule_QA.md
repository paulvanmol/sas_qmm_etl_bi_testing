# D6 – KPI, Chart, Map and Display-Rule QA

**Module:** 5 — Report QA | **Duration:** 12 min | **Prepared assets:** Visual validation checklist, `ORG_RATES` boundary rows

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## Objective

Apply the VA Report QA checklist to the Transactions Dashboard. Use boundary value analysis to expose the planted display-rule defect: `>` used instead of `≥`.

---

## Steps (say / do)

1. Hand out the printed **visual validation checklist**. Walk through the Overview page together:
   - KPIs: measure, aggregation, filter context, format, period label
   - Charts: type, sorting, Top-N, axis, legend, colours
   - Maps: geographic role, unmatched locations
   - Display rules: colour thresholds
2. Check the **KPI format and period label** against the KPI-01 requirement.
3. Examine the **bar chart**: confirm descending sort, axis starts at zero, Top-N filter label present.
4. Inspect the **geo map**: confirm all four organisation regions render. Note that `O999` is a rejected row upstream, so no unexplained region should appear on the map.
5. Run the **display-rule boundary test**:
   - Load `ORG_RATES` boundary rows: 94.99%, 95.00%, 95.01%, missing
   - In VA, filter to each organisation in turn
   - Record the actual colour shown vs expected

| Org | Rate | Expected | Actual | Pass/Fail |
|---|---|---|---|---|
| O001 | 94.99% | 🔴 Red | | |
| O002 | 95.00% | 🟢 Green | | |
| O003 | 95.01% | 🟢 Green | | |
| O004 | missing | agreed | | |

6. **Reveal**: the rule uses `> 95` (strict greater-than) instead of `≥ 95`. O002 at exactly 95.00% shows red. Raise as a defect.

---

## Expected Finding

Organisation O002 at exactly 95.00% is coloured **red**. The requirement says green (threshold is inclusive). Root cause: display rule operator `>` instead of `≥`.

---

## Evidence to Capture

- [ ] Completed visual validation checklist (one per participant)
- [ ] Annotated screenshots (bar chart sort, geo map, display rule panel)
- [ ] Boundary test results table (all four rows)
- [ ] Defect record: ID, description, boundary value, severity

---

## Fallback (environment unavailable)

Show screenshots of the display-rule definition panel and the coloured result for O002.

---

## SAS Code

```sas
/* ============================================================
   Section 06 — Visual QA Support: boundary rows
   ============================================================ */

/* Boundary rows for display-rule testing */
data MART.ORG_RATES;
  length ORG_ID $6 org_name $30;
  infile datalines dlm='|';
  input ORG_ID $ org_name $ completion_rate;
  datalines;
O001|Alpha Corp|94.99
O002|Beta Ltd|95.00
O003|Gamma Inc|95.01
O004|Delta SA|.
;
run;

/* Load to LASR for VA report */
data LASRLIB.ORG_RATES;
  set MART.ORG_RATES;
run;

/* Visual validation — print boundary rows */
title "Display Rule Boundary Test Data";
proc print data=MART.ORG_RATES noobs; run;
title;

/* Expected display rule: completion_rate >= 95 → GREEN */
/* Planted defect: rule uses >95 (strict), so 95.00 = RED */
data work.boundary_check;
  set MART.ORG_RATES;
  length expected_colour $6 actual_colour $6 pass_fail $4;
  if completion_rate < 95     then expected_colour = 'RED';
  else if completion_rate >= 95 then expected_colour = 'GREEN';
  else                             expected_colour = 'GREY';
  /* Planted: rule uses > not >= */
  if completion_rate <= 95    then actual_colour = 'RED';   /* BUG */
  else if completion_rate > 95  then actual_colour = 'GREEN';
  else                             actual_colour = 'GREY';
  pass_fail = ifc(expected_colour = actual_colour, 'PASS', 'FAIL');
run;

title "Display Rule: Expected vs Actual (planted defect visible)";
proc print data=work.boundary_check noobs; run;
title;
```

---

## Dry-Run Checklist Items

| ID | Check | Pass criterion |
|---|---|---|
| D6.1 | Printed visual validation checklist available | One copy per participant |
| D6.2 | Bar chart sorting, axis and Top-N configured as described | Matches slide |
| D6.3 | Geo map uses geography role that resolves region values | Regions plotted; unmatched-location behaviour known |
| D6.4 | Boundary rows O001–O004 visible in one object | Red/red(defect)/green/neutral visible |

---

[← Back to README](../../README.md)
