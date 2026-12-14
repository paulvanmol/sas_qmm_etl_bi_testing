# SAS Quality Management Methodology & Visual Analytics Testing Workshop
## 1-Day Delivery Guide — SAS DI Studio 9.4 | SAS BI / VA 7.5

---

### Workshop Identity

| Field | Detail |
|---|---|
| **Methodology** | SAS QMM · TOGAF · TMAP |
| **Platform** | SAS 9.4, DI Studio 4.x, Visual Analytics 7.5 |
| **Audience** | ETL Developers, BI Testers, QA Engineers, Data Architects |
| **Duration** | 1 day (7 hours instruction + 1 hour labs) |
| **Format** | Lecture → Demo → Hands-on Lab each module |

---

## Full-Day Schedule

| Time | Module | Topic | Format |
|---|---|---|---|
| 08:30–09:00 | Welcome | Introductions, objectives, environment check | Discussion |
| 09:00–09:45 | **Module 1** | SAS Testing Methodology (QMM, TOGAF, TMAP) | Lecture |
| 09:45–10:30 | **Module 2** | ETL Testing — DI Studio design & validation | Lecture + Demo |
| 10:30–10:45 | ☕ Break | | |
| 10:45–11:30 | **Module 3** | BI Testing Architecture — Pipeline to VA | Lecture + Demo |
| 11:30–12:15 | **Module 4** | Data Validation for VA — LASR/CAS vs Source | Lecture + Lab |
| 12:15–13:00 | 🍽 Lunch | | |
| 13:00–13:45 | **Module 5** | Report QA — Charts, KPIs, Maps, Display Rules | Lecture + Demo |
| 13:45–14:30 | **Module 6** | Interaction Testing — Prompts, Drills, Params | Lecture + Lab |
| 14:30–14:45 | ☕ Break | | |
| 14:45–15:30 | **Module 7** | Export & Integration Testing | Lecture + Demo |
| 15:30–16:00 | **Module 8** | Performance Testing — Large Datasets & Caching | Lecture |
| 16:00–16:30 | **Module 9** | Security Testing — RLS, RBAC, Data Leakage | Lecture + Demo |
| 16:30–17:00 | Wrap-Up | Q&A, assessment, next steps | Discussion |

---

## Learning Objectives

By the end of this workshop, participants will be able to:

1. Apply the SAS QMM testing methodology to DI Studio ETL pipelines and VA dashboards.
2. Design and execute unit, integration, and reconciliation tests for SAS DI Studio jobs.
3. Validate data integrity across source → DI → LASR/CAS → VA layers.
4. Build a data quality framework and monitoring pattern in SAS 9.4.
5. Perform visual, interaction, and export QA on VA 7.5 reports.
6. Test row-level security and role-based visibility in SAS platform.
7. Evaluate performance under load for large datasets (10M+ rows).

---

## Prerequisites

- SAS 9.4 environment with DI Studio and VA 7.5 accessible
- SAS Management Console access (admin or test role)
- Familiarity with SAS Base programming (PROC SQL, DATA step)
- Basic understanding of ETL concepts
- TOGAF/TMAP awareness (helpful, not required)

---

## Delivery Notes for Instructor

- **Demo environment**: Use a dedicated SAS 9.4 DEV server. Avoid production.
- **Sample data**: The `SASHELP.CARS`, `SASHELP.RETAIL`, and a synthetic 10M-row dataset are used across demos.
- **Each module** follows the pattern: Concept → SAS QMM mapping → Demo → Lab exercise → Checkpoint.
- **TMAP phases** referenced: Unit → Integration → System → Acceptance.
- **TOGAF ADM phases** referenced: Phase C (Information Systems) and Phase D (Technology).

---

## Reference Materials

| Item | Description |
|---|---|
| SAS QMM Guide | SAS Professional Services Delivery methodology |
| TMAP Next | Test Management Approach (Sogeti) |
| TOGAF 9.2 | The Open Group Architecture Framework |
| SAS DI Studio 4.x User Guide | jobs, transformations, control flows |
| SAS VA 7.5 Administration Guide | LASR/CAS, report objects, security |

---

*Workshop materials prepared for SAS PSD coaching delivery. All code samples use SAS 9.4 syntax.*
