# SAS QMM ETL & BI Testing Workshop

**SAS 9.4** | **DI Studio 4.x** | **VA 7.5** | **Jenkins** | **SASUnit**

This repository contains all materials for a one-day SAS workshop on Quality Management Methodology (QMM) testing applied to ETL pipelines built in SAS DI Studio 9.4 and reports built in SAS Visual Analytics 7.5. The workshop covers unit testing, reconciliation, data quality checks, row-level security testing, CI/CD pipeline automation with Jenkins, and DevOps practices for SAS 9.4 environments.

---

## Quick Start

```powershell
git clone https://github.com/paulvanmol/sas_qmm_etl_bi_testing.git d:\workshop
```

See [SETUP.md](SETUP.md) for full installation instructions (Git, Java, Jenkins, SASUnit, DI Studio Git plug-in).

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
d:\workshop\                          # Git clone root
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
