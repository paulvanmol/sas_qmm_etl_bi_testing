# SAS QMM ETL & BI Testing Workshop

**SAS 9.4** | **DI Studio 4.x** | **VA 7.5** | **Jenkins** | **SASUnit**

This repository contains all materials for a one-day SAS workshop on Quality Management Methodology (QMM) testing applied to ETL pipelines built in SAS DI Studio 9.4 and reports built in SAS Visual Analytics 7.5. The workshop covers unit testing, reconciliation, data quality checks, row-level security testing, CI/CD pipeline automation with Jenkins, and DevOps practices for SAS 9.4 environments.

---

## Quick Start

```powershell
git clone https://github.com/paulvanmol/sas_qmm_etl_bi_testing.git D:\Workshop\sas_qmm_etl_bi_testing
```

See [SETUP.md](SETUP.md) for full installation instructions (Git, Java, Jenkins, SASUnit, DI Studio Git plug-in).

---

## Workshop Materials — Navigation

### Demos

| # | Demo Guide | Exercise | Demo Program Section | Dry-Run Checks |
|---|---|---|---|---|
| D1 | [D01 – Testable DI Job](demos/scripts/D01_Testable_DI_Job.md) | Ex 2 & 3 | Section 02 | D1.1–D1.10 |
| D2 | [D02 – Reconciliation Macro](demos/scripts/D02_Reconciliation_Macro.md) | Ex 3 | Section 02 | D2.1–D2.4 |
| D3 | [D03 – DQ Monitoring](demos/scripts/D03_DQ_Monitoring.md) | Ex 3 / 3A | Section 03 | D3.1–D3.4 |
| D4 | [D04 – Trace KPI End to End](demos/scripts/D04_Trace_KPI_End_to_End.md) | Ex 4 | Section 04 | D4.1–D4.4 |
| D5 | [D05 – LASR Aggregation Checks](demos/scripts/D05_LASR_Aggregation_Checks.md) | Ex 5 | Section 05 | D5.1–D5.5 |
| D6 | [D06 – Visual & Display Rule QA](demos/scripts/D06_Visual_Display_Rule_QA.md) | Ex 6 | Section 06 | D6.1–D6.4 |
| D7 | [D07 – Interaction Path Test](demos/scripts/D07_Interaction_Path_Test.md) | Ex 7 | Section 07 | D7.1–D7.5 |
| D8 | [D08 – Export Reconciliation](demos/scripts/D08_Export_Reconciliation.md) | Ex 8 | Section 08 | D8.1–D8.5 |
| D9 | [D09 – Performance Baseline](demos/scripts/D09_Performance_Baseline.md) | Ex 9 | Section 09 | D9.1–D9.5 |
| D10 | [D10 – Row-Level Security](demos/scripts/D10_Row_Level_Security.md) | Ex 10 | Section 10 | D10.1–D10.7 |

### Demo Programs

| File | Description |
|---|---|
| [QMM_VA_demo_programs.sas](demos/QMM_VA_demo_programs.sas) | Consolidated SAS program, sections 00–10, one per demo |
| [Demo_01–Demo_09](demos/) | Individual SAS scripts for each workshop topic |
| [Jenkinsfile_SAS9_CI_Pipeline](demos/Jenkinsfile_SAS9_CI_Pipeline) | 8-stage declarative Jenkins CI pipeline |

### Handouts

| File | Description |
|---|---|
| [Lab_Exercises.md](handouts/Lab_Exercises.md) | 10 hands-on exercises + LAB 8 DevOps + assessment |
| [Quick_Reference_Card.md](handouts/Quick_Reference_Card.md) | SAS options, PROC SQL patterns, tolerances, Jenkins/Git commands |
| [Dry_Run_Checklist.md](handouts/Dry_Run_Checklist.md) | Full facilitator dry-run checklist (sections E, A, S, L, D1–D10, R, Z) |
| [Templates.md](handouts/Templates.md) | Test case, defect record, reconciliation spec, VA QA checklist, test charter |

### Slides

| File | Topic |
|---|---|
| [Module_01](slides/Module_01_SAS_Testing_Methodology.md) | SAS QMM · TOGAF · TMAP |
| [Module_02](slides/Module_02_ETL_Testing.md) | ETL Testing in DI Studio |
| [Module_03](slides/Module_03_BI_Testing_Architecture.md) | BI Testing Architecture |
| [Module_04](slides/Module_04_Data_Validation_for_VA.md) | Data Validation for VA |
| [Module_05](slides/Module_05_Report_QA.md) | Report QA |
| [Module_06](slides/Module_06_Interaction_Testing.md) | Interaction Testing |
| [Module_07](slides/Module_07_Export_Integration_Testing.md) | Export & Integration Testing |
| [Module_08](slides/Module_08_Performance_Testing.md) | Performance Testing |
| [Module_09](slides/Module_09_Security_Testing.md) | Security Testing |
| [Module_10](slides/Module_10_DevOps_CICD_Pipeline_Test_Automation.md) | DevOps, CI/CD & Test Automation |

---

## Contents

| Module | Topic |
|---|---|
| **Module 1** | SAS Testing Methodology — QMM, TOGAF, TMAP |
| **Module 2** | ETL Testing — DI Studio job design and validation |
| **Module 3** | BI Testing Architecture — pipeline through to VA |
| **Module 4** | Data Validation for VA — LASR/CAS vs source comparison |
| **Module 5** | Report QA — charts, KPIs, maps, and display rules |
| **Module 6** | Interaction Testing — prompts, drills, and parameters |
| **Module 7** | Export and Integration Testing |
| **Module 8** | Performance Testing — large datasets and caching |
| **Module 9** | Security Testing — RLS, RBAC, and data leakage |
| **Module 10** | DevOps, CI/CD Pipeline & Test Automation *(advanced track)* |

---

## Requirements

| Component | Version | Notes |
|---|---|---|
| SAS 9.4 | 9.4 Mx | Licensed installation at `D:\Program Files\SASHome` |
| SAS DI Studio | 4.x | 4.904 or later for Git plug-in support |
| SAS Visual Analytics | 7.5 | With LASR server |
| Windows OS | Server 2019 or Windows 10/11 64-bit | Required for DI Studio Git plug-in |
| Git for Windows | 2.x | https://git-scm.com/download/win |
| Java JDK | 17 LTS | Eclipse Temurin — https://adoptium.net |
| Jenkins | LTS | https://www.jenkins.io/download/ |
| SASUnit | Latest | https://github.com/HMS-Analytical-Software/SASUnit |

---

## Repository Structure

```
D:\Workshop\sas_qmm_etl_bi_testing\                          # Git clone root
  slides\                             # Module slide decks (Markdown)
  demos\                              # SAS demo programs, Jenkinsfile, workflow guides
    Demo_01_Unit_Test_DI_Studio_Job.sas
    Demo_02_Reconciliation_Framework.sas
    Demo_03_Data_Quality_Framework.sas
    Demo_04_LASR_Validation.sas
    Demo_05_Aggregation_Validation.sas
    Demo_06_Performance_Test.sas
    Demo_07_Security_RLS_Test.sas
    Demo_08_Test_Runner_Master.sas
    Demo_09_SAS_Unit_Test_Harness.sas
    Demo_10_Git_DI_Studio_Workflow.md
    Jenkinsfile_SAS9_CI_Pipeline
  handouts\                           # Quick reference cards and lab sheets
  docs\                               # Supporting documentation and blog posts
  tests\                              # SAS test entry points for Jenkins stages
    unit\
    integration\
    dq\
    recon\
  deploy\                             # Deployment SAS programs
  jenkins\                            # Pipeline helper scripts
  SETUP.md                            # Installation and configuration guide
  README.md                           # This file
  00_Workshop_Agenda_and_Overview.md  # Full-day schedule and learning objectives
```

---

## Contributing

GitHub Issues and Pull Requests are welcome.

- **Bug reports and suggestions:** open an [Issue](https://github.com/paulvanmol/sas_qmm_etl_bi_testing/issues)
- **Corrections or additions:** fork the repository, make your change on a feature branch, and open a Pull Request

---

## License

Workshop slides, handouts, demos, and documentation are licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/).

SASUnit is a separate open-source project licensed under the [GNU General Public License (GPL)](https://github.com/HMS-Analytical-Software/SASUnit/blob/master/LICENSE). It is not included in this repository — see [SETUP.md](SETUP.md) for installation instructions.

---

*Full setup instructions: [SETUP.md](SETUP.md)*
