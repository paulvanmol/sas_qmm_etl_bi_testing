# Module 1 – SAS Testing Methodology

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## SAS QMM · TOGAF · TMAP Applied to Dashboard Development

**Duration:** 45 minutes | **Format:** Lecture + Discussion  
**Delivery slot:** 09:00–09:45

---

## SLIDE 1 — Title

# SAS Quality Management Methodology
### Testing Framework for ETL & BI Dashboards
**SAS DI Studio 9.4 | SAS Visual Analytics 7.5**

> *"Quality is never an accident; it is always the result of intelligent effort."*
> — John Ruskin

---

## SLIDE 2 — Why a Testing Methodology?

### The Cost of Skipping Structured Testing

| Without QMM | With QMM |
|---|---|
| Ad-hoc, undocumented tests | Structured, repeatable test plans |
| Defects found in production | Defects caught in DEV/UAT |
| No traceability to requirements | Full traceability matrix |
| Dashboard trust issues with business | Signed-off, certified dashboards |
| Rework costs spiral | Predictable delivery |

**Key insight:** A BI dashboard is only as trustworthy as the data beneath it.  
Testing must cover the full chain: **Source → ETL → LASR/CAS → Report.**

---

## SLIDE 3 — The Three Frameworks

### How QMM, TOGAF, and TMAP Fit Together

```
┌─────────────────────────────────────────────────────┐
│  TOGAF ADM — Architecture Governance                │
│  Phase C: Information Systems Architecture          │
│  Phase D: Technology Architecture                   │
│  Phase F: Migration Planning (Test Environments)   │
└─────────────────┬───────────────────────────────────┘
                  │ governs
┌─────────────────▼───────────────────────────────────┐
│  SAS QMM — Project Delivery Methodology             │
│  Quality gates at each delivery phase               │
│  Artefact checklists, sign-off templates            │
└─────────────────┬───────────────────────────────────┘
                  │ executes testing via
┌─────────────────▼───────────────────────────────────┐
│  TMAP Next — Test Management Approach               │
│  Unit → Integration → System → Acceptance           │
│  Risk-based test design, coverage metrics           │
└─────────────────────────────────────────────────────┘
```

---

## SLIDE 4 — SAS QMM Overview

### SAS Professional Services Delivery Quality Gates

**SAS QMM** defines quality checkpoints across the project lifecycle:

| QMM Phase | Activities | Test Relevance |
|---|---|---|
| **Initiate** | Scope, risks, architecture | Define test strategy |
| **Design** | Data models, job design | Design test cases |
| **Build** | DI Studio jobs, VA reports | Unit & integration tests |
| **Validate** | UAT, data reconciliation | System & acceptance tests |
| **Deploy** | Migration, handover | Regression & smoke tests |
| **Sustain** | Monitoring, SLAs | Data quality monitoring |

**Instructor note:** Emphasise that QMM is not a testing methodology by itself — it is the *delivery framework* inside which TMAP is applied.

---

## SLIDE 5 — TMAP Next in SAS Context

### Test Levels Mapped to SAS Artefacts

```
TMAP Level          SAS Artefact                  Who Tests
─────────────────────────────────────────────────────────────
Unit Test           Single DI Studio job          ETL Developer
                    Single VA report object

Integration Test    Job sequence / control flow   ETL Developer + QA
                    Source → Staging → Target

System Test         End-to-end pipeline           QA Engineer
                    Source → LASR → VA Report

Acceptance Test     Business scenarios            Business Analyst + QA
                    KPI values, dashboard layout

Regression Test     Full pipeline re-run          QA Automation
                    After any change
```

---

## SLIDE 6 — Testing Types

### Full Testing Type Inventory

| # | Test Type | Purpose | Phase |
|---|---|---|---|
| 1 | **Unit Test** | Single job / transformation correctness | Build |
| 2 | **Integration Test** | Data flow across job sequences | Build |
| 3 | **Data Validation** | Row counts, nulls, referential integrity | Build/Validate |
| 4 | **Reconciliation** | Source ↔ Target totals match | Validate |
| 5 | **Performance Test** | Query speed, load times, caching | Validate |
| 6 | **Visual QA** | Chart types, labels, colours, KPIs | Validate |
| 7 | **Interaction Test** | Filters, prompts, drills | Validate |
| 8 | **Export Test** | PDF/Excel output correctness | Validate |
| 9 | **Security Test** | RLS, RBAC, data leakage | Validate |
| 10 | **Regression Test** | Re-validation after change | Deploy/Sustain |
| 11 | **Data Quality Monitor** | Ongoing production checks | Sustain |

---

## SLIDE 7 — Delivery Phases & Quality Gates

### When Testing Happens

```
PROJECT TIMELINE
─────────────────────────────────────────────────────────────────────
INITIATE    DESIGN      BUILD           VALIDATE        DEPLOY
   │           │           │               │               │
   ▼           ▼           ▼               ▼               ▼
[Test      [Test Case  [Unit Tests]   [System Tests]  [Smoke Test]
Strategy]  Design]     [Integration]  [UAT]           [Regression]
                       [Data Valid.]  [Perf Tests]    [Sign-off]
                                      [Security]
─────────────────────────────────────────────────────────────────────
  QG1         QG2         QG3             QG4             QG5
 (Scope      (Design    (Build          (Quality        (Go-live
 approved)   reviewed)  complete)       certified)      approved)
```

**Quality Gates (QG):** Each gate requires passing test evidence before proceeding.

---

## SLIDE 8 — Test Artefacts

### What You Must Produce

| Artefact | Template | Owner |
|---|---|---|
| Test Strategy | QMM-TS-001 | QA Lead |
| Test Plan | QMM-TP-001 | QA Lead |
| Test Case Specification | QMM-TC-001 | QA Engineer |
| Test Data Specification | QMM-TD-001 | ETL Developer |
| Test Execution Log | QMM-TE-001 | QA Engineer |
| Defect Report | QMM-DR-001 | QA Engineer |
| Test Summary Report | QMM-TSR-001 | QA Lead |
| Sign-off Certificate | QMM-SO-001 | Business Owner |

**Instructor note:** Provide the QMM template library. These are living documents — update on every sprint/phase.

---

## SLIDE 9 — Risk-Based Test Design (TMAP)

### Prioritise What Matters Most

TMAP uses a **risk matrix** to allocate test effort:

| Risk Dimension | Examples in SAS BI |
|---|---|
| **Business criticality** | Revenue KPIs, regulatory reports |
| **Data complexity** | Multi-source joins, slowly changing dims |
| **Change frequency** | Weekly loaded tables vs static lookups |
| **Historical defect rate** | Known fragile transformations |

**Formula:**
```
Test Priority = Business Impact × Probability of Defect
High (H) = Must test every cycle
Medium (M) = Test at key milestones
Low (L) = Sample test or automate
```

---

## SLIDE 10 — TOGAF Alignment

### Architecture Governance for BI Quality

| TOGAF ADM Phase | Testing Relevance |
|---|---|
| **Phase A** — Architecture Vision | Define testability requirements |
| **Phase C** — Info Systems Architecture | Data quality rules, SLA definitions |
| **Phase D** — Technology Architecture | Test environment topology |
| **Phase E** — Opportunities & Solutions | Test toolchain selection |
| **Phase F** — Migration Planning | Cutover test plan, rollback procedures |
| **Phase G** — Implementation Governance | QG sign-offs, architecture compliance tests |
| **Phase H** — Architecture Change Management | Regression test triggers |

---

## SLIDE 11 — Key Principles Summary

### The 5 QMM Testing Principles for SAS BI

1. **Test early, test continuously** — unit tests in every sprint, not just at the end.
2. **Trace everything** — every test case links to a requirement or architecture decision.
3. **Data is the product** — validate data at every layer, not just the report surface.
4. **Automate the repeatable** — reconciliation, row counts, and regression via SAS code.
5. **Evidence-based sign-off** — no dashboard goes live without documented test evidence.

---

## SLIDE 12 — Module 1 Checkpoint

### Discussion Questions

1. Which TMAP test level does your team currently skip most often? Why?
2. How are quality gates enforced in your current SAS delivery projects?
3. Where in the TOGAF ADM would you insert a *data quality risk assessment*?

**Next:** Module 2 — ETL Testing with SAS DI Studio

---

*Module 1 | SAS QMM ETL & BI Testing Workshop*
