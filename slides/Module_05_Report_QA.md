# Module 5 – Report QA

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## Visual Validation · Charts · KPIs · Maps · Display Rules

**Duration:** 45 minutes | **Format:** Lecture + Demo  
**Delivery slot:** 13:00–13:45

---

## SLIDE 1 — Title

# Report QA for SAS Visual Analytics 7.5
### Visual Validation · Charts · KPIs · Maps · Display Rules Testing

---

## SLIDE 2 — The Report QA Mindset

### Beyond Data Correctness

Report QA covers **two equally important dimensions:**

```
DIMENSION 1: DATA CORRECTNESS         DIMENSION 2: VISUAL CORRECTNESS
─────────────────────────────         ──────────────────────────────────
Are the numbers right?                Does the report communicate clearly?
Do aggregations match?                Are the right chart types used?
Are filters working?                  Are labels, colours, fonts correct?
                                      Are display rules triggering properly?
                                      Is the layout responsive?
                                      Are accessibility requirements met?
```

**Both dimensions must pass before sign-off.**

---

## SLIDE 3 — VA 7.5 Report Object Inventory

### What Can Exist on a VA Report

| Category | Object Types |
|---|---|
| **Charts** | Bar, Line, Pie, Scatter, Bubble, Waterfall, Box plot, Heat map |
| **KPIs** | KPI object, Gauge, Dial, Target value indicator |
| **Tables** | List table, Crosstab, Frequency table |
| **Maps** | Geo map (bubble, region, point), Choropleth |
| **Text/Media** | Text object, Image, Web content |
| **Controls** | Drop-down list, Slider, Button bar, Check box |
| **Containers** | Tab, Accordion, Scrolling container |

**Each object type has specific validation rules.**

---

## SLIDE 4 — Chart Validation

### Testing Charts in VA 7.5

**For every chart, verify:**

| Check | Pass Criteria |
|---|---|
| Chart type selection | Correct chart type for data (bar for category, line for trend) |
| Axis labels | X and Y axes labelled with business-friendly names |
| Axis scales | Y axis starts at 0 for bar charts (unless explicitly justified) |
| Data labels | Shown where required; formatted correctly (2 d.p., £ symbol) |
| Legend | Present and accurate when multiple series shown |
| Colour scheme | Corporate palette applied; colourblind-safe |
| Sorting | Correct sort order (descending for rankings) |
| Reference lines | Correct value and label (e.g. target line at $500K) |
| Tooltip content | Shows correct fields and formatting |
| Aggregation type | SUM/AVG/COUNT is correct for the metric |
| Data values | Match PROC SQL aggregation (from Module 4 validation) |

---

## SLIDE 5 — KPI Object Validation

### Testing KPI Tiles and Gauges

**KPI-specific checks:**

| Check | How to Verify |
|---|---|
| KPI value | Matches PROC SQL calculation on LASR |
| Comparison period | Prior period calculation is correct (e.g. YoY%) |
| Trend indicator | Arrow direction matches actual trend |
| Colour state | Green/Amber/Red triggers at correct thresholds |
| Target value | Correct target loaded from target table |
| Format mask | Currency symbol, thousands separator, decimal places |
| Label | Business name, not technical column name |
| Null handling | Shows "N/A" or 0 when no data (not blank) |

**Test with boundary data:**
- KPI = exactly at threshold (e.g. exactly 100% of target) → correct colour?
- KPI = NULL → correct display?
- KPI = 0 → does 0/prior create divide-by-zero error?

---

## SLIDE 6 — Map Validation

### Testing Geo Maps in VA 7.5

```
MAP VALIDATION CHECKLIST
─────────────────────────────────────────────────────────────
□ Correct geography layer loaded (Country, Region, Postcode)
□ All expected geography values render on map (no missing regions)
□ Bubble sizes proportional to values
□ Region fill colours match the data range scale
□ Tooltip shows correct values per region
□ Zoom / pan functional
□ Map projection correct for the business region
□ Outlier regions (very small values) still visible
□ Unmatched geography values logged (e.g. "Unknown Region")
□ Colour scale legend present and accurate
─────────────────────────────────────────────────────────────
```

**Common map defect:** Geography column in LASR contains "United Kingdom"
but map layer expects "UK" → region renders blank. Fix in ETL or VA mapping.

**Test:** Check `unmatched_geos` in VA designer data source panel.

---

## SLIDE 7 — Display Rules Testing

### Conditional Formatting — The Most Common Source of Defects

**Display rules** in VA 7.5 change visual properties based on data values:
- Cell background colour in a table
- KPI colour (green/amber/red)
- Data label visibility
- Indicator icons (up/down/flat arrow)

**How to test display rules systematically:**

```
BOUNDARY VALUE ANALYSIS FOR DISPLAY RULES

Example rule: "Colour RED if Sales < 100,000"
                "Colour AMBER if 100,000 ≤ Sales < 200,000"
                "Colour GREEN if Sales ≥ 200,000"

Test cases:
  Value = 99,999     → Should be RED     ✓/✗
  Value = 100,000    → Should be AMBER   ✓/✗ (boundary!)
  Value = 100,001    → Should be AMBER   ✓/✗
  Value = 199,999    → Should be AMBER   ✓/✗
  Value = 200,000    → Should be GREEN   ✓/✗ (boundary!)
  Value = 200,001    → Should be GREEN   ✓/✗
  Value = 0          → Should be RED     ✓/✗
  Value = NULL       → Should be GREY    ✓/✗ (document expected)
```

---

## SLIDE 8 — DEMO: Display Rules Test in VA 7.5

### Live Demo — KPI Colour Threshold Testing

**Scenario:** Sales Achievement KPI — target $200,000/month

**Demo steps:**
1. Open VA Designer → report with KPI tile "Monthly Sales Achievement"
2. Right-click KPI → Edit display rules → Note thresholds
3. In SAS EG, create 5 test records at boundary values:
```sas
data WORK.KPI_BOUNDARY_TEST;
  infile datalines;
  input region $ sales_amount;
  datalines;
NORTH     99999
SOUTH    100000
EAST     100001
WEST     199999
CENTRE   200000
;
run;
/* Load to LASR */
data MYLASRLIB.KPI_BOUNDARY_TEST;
  set WORK.KPI_BOUNDARY_TEST;
run;
```
4. Create a filter in VA to show one region at a time
5. Verify each KPI colour matches the expected rule
6. Document results in test log

---

## SLIDE 9 — Accessibility in VA Reports

### WCAG 2.1 Considerations for Dashboards

| Requirement | VA 7.5 Check |
|---|---|
| Colour contrast | Text/background ratio ≥ 4.5:1 |
| Not colour-only | Don't rely solely on colour (add icons/labels) |
| Text sizing | Minimum 12pt for body text, 16pt for KPIs |
| Alt text | Image objects have alt text descriptions |
| Tab order | Logical keyboard navigation order |
| Screen reader | Key data available in table as well as chart |
| Focus indicator | Visible focus state on interactive elements |

**Practical tip:** Always include a data table alongside charts for accessibility — users with screen readers can navigate the table.

**Note:** Full WCAG validation requires manual testing with assistive technologies (e.g. NVDA, JAWS). VA 7.5 has partial accessibility support — document known gaps.

---

## SLIDE 10 — Report Layout and UX Validation

### The Business User Perspective

**Layout checks:**

| Check | Standard |
|---|---|
| Report title | Present, correct, includes date context |
| Subtitle/description | Explains scope and time period |
| Last refresh date | Visible on every report page |
| Data source label | Identifies the data source |
| Page navigation | Multiple pages are labelled clearly |
| Object spacing | No overlapping objects |
| Responsive behaviour | Report usable on laptop and tablet |
| Logo / branding | Corporate template applied |
| Print layout | Print/PDF preview clean (Module 7) |

---

## SLIDE 11 — Report QA Test Log Template

### Recording Report QA Evidence

```
REPORT QA TEST LOG (QMM-TE-001)
──────────────────────────────────────────────────────────────────
Report Name: Sales Performance Dashboard
Report Path: /Shared Data/Finance/Sales Performance Dashboard
Test Date:   2026-10-01
Tester:      [Name]
VA Version:  7.5
──────────────────────────────────────────────────────────────────
Object ID | Object Type | Test Case          | Expected | Actual | Pass/Fail
──────────────────────────────────────────────────────────────────
OBJ_001   | KPI Tile    | Revenue = $4.2M    | $4.2M    | $4.2M  | PASS
OBJ_002   | Bar Chart   | Bars sorted desc.  | Desc.    | Asc.   | FAIL
OBJ_003   | Map         | All regions render | 12 reg.  | 11 reg.| FAIL
OBJ_004   | Display Rule| RED < $100K        | RED      | RED    | PASS
OBJ_005   | KPI Tile    | NULL shows N/A     | N/A      | Blank  | FAIL
──────────────────────────────────────────────────────────────────
Defects raised: DR-2026-042, DR-2026-043, DR-2026-044
```

---

## SLIDE 12 — Module 5 Checklist

### Report QA Sign-off Criteria

- [ ] All charts: type, axes, labels, sorting, colours verified
- [ ] All KPIs: values, trend, colour thresholds, null handling verified
- [ ] All maps: geography loading, region matching, colour scale verified
- [ ] All display rules: boundary value tests passed
- [ ] Accessibility: contrast, non-colour indicators, data table present
- [ ] Layout: title, subtitle, refresh date, branding correct
- [ ] All defects raised, tracked, and resolved or accepted
- [ ] Test evidence recorded in QMM-TE-001

---

## SLIDE 13 — Module 5 Checkpoint

### Discussion Questions

1. What is the most common display rule defect you encounter in VA reports?
2. How do you handle boundary value testing for colour thresholds?
3. Is accessibility currently part of your report sign-off criteria?

**Next:** Module 6 — Interaction Testing

---

*Module 5 | SAS QMM ETL & BI Testing Workshop*
