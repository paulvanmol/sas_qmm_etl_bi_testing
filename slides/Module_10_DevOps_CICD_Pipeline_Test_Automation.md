# Module 10 – DevOps, CI/CD Pipeline & Test Automation
## TMAP Quality for DevOps Teams · SAS 9.4 DevOps Applied Practice

**Duration:** 60 minutes | **Format:** Lecture + Demo
**Delivery slot:** 16:30–17:30 (Advanced Track)

---

## SLIDE 1 — Title

# DevOps, CI/CD Pipeline & Test Automation
### TMAP Quality for DevOps Teams + SAS 9.4 Applied Practice
**SAS DI Studio 9.4 | Jenkins | GitLab**

> *"Quality Engineering = Taking Responsibility together to deliver business value at speed."*
> — TMAP DevOps Webinar, Sogeti

**Presenter note:** Content in Section A is based on the TMAP webinar *Quality for DevOps Teams* by Rik Marselis, Wouter Ruigrock, Berend Veenendaal, and Dennis Geurts (Sogeti). Section B applies those principles to SAS 9.4 using the SAS Communities blog series on DevOps pipelines for DI Studio.

---

## SLIDE 2 — Quality Engineering in DevOps

### Quality Is Embedded, Not Bolted On

**Quality Engineering** means the whole team takes responsibility for delivering business value at speed — there is no separate testing phase handed off to a QA silo.

**The 6 DevOps Activities (the loop):**

```
Plan  ──►  Code  ──►  Integrate  ──►  Deploy  ──►  Operate  ──►  Monitor
  ▲                                                                   │
  └───────────────────── feedback ────────────────────────────────────┘
```

**The 6 DevOps Principles:**

| # | Principle |
|---|---|
| 1 | Customer Centric action |
| 2 | Create with the end in mind |
| 3 | End-to-End responsibility |
| 4 | Cross-functional autonomous teams |
| 5 | Continuous Improvement |
| 6 | Automate everything you can |

**DevOps definition:** A cross-functional systems engineering culture unifying Dev and Ops, with the team as a whole responsible for quality. Business analysis and quality assurance (including testing) are integrated into the team — not separate functions alongside it.

**Key point:** Testing is not an explicit separate activity in DevOps. It is embedded in every phase.

---

## SLIDE 3 — VOICE Model for Business Value

### Measuring What Actually Matters

**VOICE** provides a structured way to define and experience real business value:

```
Values  ──►  Objectives  ──►  Indicators  ──►  Confidence  ──►  Experience
(Goal       (Detailed         (Measured         (Supports           (Real
 value)      objectives)       evidence)         pursuit of           value
                                                  value)              felt)
```

**Four indicator groups (5–10 indicators is enough per group):**

| Group | Example Indicators |
|---|---|
| **Business Value** | Customer satisfaction score; number of service calls to helpdesk |
| **IT Delivery** | Business features completed per sprint; % availability / up-time |
| **Team** | Availability of necessary skills; satisfaction and happiness of team members |
| **Problem** | Number of anomalies registered vs expected; mean time to fix operational failures |

**Value improvement loop:** Indicators feed back into the loop on a Kanban cadence (daily) or Scrum cadence (1–2 weeks), creating a continuous improvement cycle rather than an end-of-project review.

---

## SLIDE 4 — QA & Testing Topics (20 Topics)

### Two Levels: Organizing and Performing

These 20 topics do not map 1-to-1 to a DevOps phase — they are integrated across all activities.

**Organizing level** — cross-team, management concerns:

| # | Topic |
|---|---|
| 1 | Quality & Test policy |
| 2 | Responsibilities and Roles |
| 3 | Monitoring & Control |
| 4 | Anomaly Management |
| 5 | Reporting and Alerting |
| 6 | Estimating |
| 7 | Planning |
| 8 | Infrastructure |
| 9 | Tooling |
| 10 | Metrics |
| 11 | Continuous Improvement |

**Performing level** — operational test engineering within a team:

| # | Topic |
|---|---|
| 1 | Quality Risk Analysis & Test Strategy |
| 2 | Acceptance Criteria |
| 3 | Quality Measures |
| 4 | Reviewing |
| 5 | Test Design |
| 6 | Test Data Management |
| 7 | Test Automation |
| 8 | Test Execution |
| 9 | Investigate & Assess Outcome |

**Instructor note:** Responsibilities and Roles spans three domains — Development (System Architect, Scrum Master, Product Owner, Developer, Tester), Operations (Operations Manager), and Business (Business Analyst, User). No role has a monopoly on quality.

---

## SLIDE 5 — Quality Measures & Static Testing

### Building Quality In Before Execution

**Quality Measures** (techniques applied during development to prevent defects):

- Root Cause Analysis (RCA)
- Specification and Example (SaE)
- Test-Driven Development (TDD)
- Pair Programming
- Review
- Test design techniques
- Feature Toggles
- Monitoring
- Parallel Testing

**Static Testing categories:**

| Category | Techniques |
|---|---|
| **Informal Reviewing** | Pull requests (reviewer validates developer change before merge into main/production branch); 3-amigos (Business Analyst + Developer + Tester); 4-amigos (adds Operations); Model-based review; Threat modelling |
| **Formal Reviewing** | Walk-through; Technical review; Inspection |
| **Static Analysis (automated)** | Basic checks; Cyclomatic complexity |

**Pull request note:** In Git workflows, a reviewer validates and reviews the change a developer made and merges it with the main or production branch — this is an inline quality gate, not an afterthought.

---

## SLIDE 6 — Continuous Everything Diagram

### Quality Built In at Every Layer

The hierarchy from outermost to innermost shows where quality activities sit:

```
╔══════════════════════════════════════════════════════════════╗
║  Continuous Monitoring (CM)                                  ║
║  ┌────────────────────────────────────────────────────────┐  ║
║  │  Continuous Quality & Testing (CQT)                    │  ║
║  │  ┌──────────────────────────────────────────────────┐  │  ║
║  │  │  Continuous Integration (CI)                     │  │  ║
║  │  │  ┌────────────────────────────────────────────┐  │  │  ║
║  │  │  │  Continuous Deployment (CD)                │  │  │  ║
║  │  │  │  ┌──────────────────────────────────────┐  │  │  │  ║
║  │  │  │  │  Plan > Code > Integrate > Deploy    │  │  │  │  ║
║  │  │  │  │       > Operate > Monitor            │  │  │  │  ║
║  │  │  │  └──────────────────────────────────────┘  │  │  │  ║
║  │  │  └────────────────────────────────────────────┘  │  │  ║
║  │  └──────────────────────────────────────────────────┘  │  ║
║  └────────────────────────────────────────────────────────┘  ║
╚══════════════════════════════════════════════════════════════╝
```

**Key point:** Each outer layer tests the quality delivered by the layer inside it. CQT wraps CI/CD and ensures automated quality checks exist at every transition point, while CM observes the whole system in production.

---

## SLIDE 7 — CI/CD Pipeline Stages & Tools

### Tools Are Exchangeable — Capabilities Are Not

Define the capabilities your organisation needs; tools that fulfil them will change over time.

**Pipeline left to right:**

| Stage | Example Tools |
|---|---|
| **Source** | Git, GitLab, Azure DevOps, Atlassian Bitbucket, GitHub |
| **Build** | Code scans |
| **Team Test** | JUnit, JMockit, MUTF, MochaJS, Jasmine |
| **Deploy for Business Test** | JCL release/deploy, Containers, Kubernetes |
| **Business Test** | UFT, XRAY, Cucumber, Selenium, Robot Framework |
| **Deploy for Production** | XL Deploy, Containers, Kubernetes |
| **Continuous Monitoring** | Dynatrace, Prometheus, ELK/EFK |

**Three test stages explained:**
- **Team Test** — unit and integration testing done by the development team.
- **Business Test** — functional and acceptance testing done by the business team.
- **Production** — deployment with automated approval where possible, plus continuous monitoring.

---

## SLIDE 8 — Capabilities per Pipeline Stage

### What Each Stage Must Be Able to Do

| Stage | Capabilities |
|---|---|
| **Continuous Integration** | Version control and configuration management; Compiler / syntax checker; Validation; Code review; Unit testing; Integration testing; Containerization (packaging) |
| **Continuous Delivery** | Configuration management; User acceptance testing; Ready for deployment of the built application (container or package) |
| **Continuous Deployment** | Automated checks and validation for automated deployment approval |
| **Continuous Monitoring** | Alert management; Analytics / RCA; Team telemetry; Live site telemetry; Cognitive monitoring (ML on logs); Security monitoring; User telemetry |
| **Continuous Quality & Testing** | Automated provisioning of test environments with test data; Automated test execution; Automated anomaly detection; Workflow for anomaly severity/priority; AI/ML to optimise test sets; Continuous visibility on quality status |

**Instructor note:** Every organisation needs all five capability groups. The specific tools in Slide 7 are interchangeable implementations of these capabilities — select based on your existing toolchain and team skills.

---

## SLIDE 9 — Testing Pyramid & Testing Quadrants

### Where Automation Effort Should Go

**Testing Pyramid:**

```
        ▲
       /E2E\          ← Few, slow, expensive — high value, test business journeys
      /──────\
     / System \       ← Moderate — validate integration of components
    /────────────\
   / Integration  \   ← More — validate data flows between units
  /────────────────\
 /    Unit Tests    \ ← Many, fast, cheap — validate individual jobs/functions
/────────────────────\
```

**Testing Quadrants (2×2):**

|  | Guiding the Team | Assessing the Product |
|---|---|---|
| **Business** | Acceptance criteria, SaE, 3-amigos | UAT, exploratory testing, usability |
| **Technology** | Unit tests, TDD, integration tests | Performance tests, security scans |

**IT reasons for testing a change:**

| Reason | Purpose |
|---|---|
| **Progression** | A new feature works as specified |
| **Regression** | Existing features still work after the change |
| **Confirmation** | A fixed defect is truly and completely resolved |

---

## SLIDE 10 — SAS 9.4 in a DevOps Pipeline — Overview

### Applying DevOps Principles to SAS DI Studio

Three pillars make a DevOps pipeline practical for SAS 9.4:

| Pillar | What It Provides |
|---|---|
| **Source control — DI Studio Git plug-in** | Exports DI job XML to Git, enabling versioning of DI jobs and triggering CI on push |
| **CI automation — Jenkins** | Pipelines call SAS in batch mode, parse logs for errors, and publish JUnit XML test results to the Jenkins UI |
| **Automated testing — SAS unit test framework** | A custom `%assert` macro framework generates JUnit-compatible XML, consumed natively by Jenkins |

**End-to-end architecture:**

```
DI Studio  ──►  GitLab  ──►  Jenkins  ──►  SAS Batch
                                  │
                          Log parsing (PowerShell)
                                  │
                          JUnit XML generation
                                  │
                    Jenkins Test Report & Dashboard
                                  │
                          Deploy to Data Warehouse
```

**Key principle:** Every push to GitLab triggers the Jenkins pipeline automatically via a webhook — no manual test runs.

**Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

---

## SLIDE 11 — DI Studio Git Plug-in Configuration

### Versioning SAS DI Jobs

**Prerequisites:** DI Studio 4.x, Git client installed on the SAS server, GitLab or GitHub repository.

**Configuration steps:**

1. In DI Studio, open **Tools → Plug-in Manager** and enable the Git plug-in.
2. Set the local Git repository path (e.g. `D:\Workshop\sas_qmm_etl_bi_testing\di_jobs`).
3. Configure the remote URL:
   `http://gitlab.demo.sas.com/sas-workshop/qmm-testing.git`
4. Set credentials (username and personal access token).

**What gets versioned:**

- DI job XML files (`*.xml`)
- Stored process SAS code
- Metadata export packages

**Commit and push workflow:**

```
Developer saves DI job in SAS Management Console
        │
        ▼
Opens Git plug-in in DI Studio
        │
        ▼
Stages changed XML file(s)
        │
        ▼
Writes commit message → pushes to GitLab feature branch
        │
        ▼
Opens merge request → webhook triggers Jenkins pipeline
```

---

## SLIDE 12 — GitLab Repository Structure for SAS 9 Projects

### Recommended Directory Layout

```
qmm-testing/
  src/
    sas/          # Hand-written SAS programs (.sas)
    di_jobs/      # DI Studio exported job XML
  tests/
    unit/         # %assert-based unit test SAS programs
    integration/  # Integration test SAS programs
    dq/           # Data quality check programs
    recon/        # Reconciliation programs
  jenkins/        # Jenkinsfile and helper PowerShell scripts
  deploy/         # Deployment SAS programs
  test-results/   # JUnit XML output (gitignored)
```

**Branch strategy:**

| Branch | Purpose | Protection |
|---|---|---|
| `main` | Production-ready code | Pipeline pass + 2 approvals required |
| `develop` | Integration of completed features | Pipeline pass required |
| `feature/*` | Individual feature development | No restrictions |

**Key rule:** Nothing merges to `main` without a green Jenkins pipeline and two peer approvals. This enforces the CI/CD quality gate at the source control layer.

---

## SLIDE 13 — Jenkins Pipeline for SAS 9.4 — Stage Overview

### 8-Stage Declarative Pipeline

```
Checkout  ►  Syntax Check  ►  Unit Tests  ►  Integration Tests
                                                    │
         Archive & Report  ◄  Deploy to DW  ◄  DQ Checks  ►  Reconciliation
```

| Stage | What Happens | Failure Action |
|---|---|---|
| **1 — Checkout** | `git clone`/pull to `D:\Workshop\sas_qmm_etl_bi_testing` | Abort pipeline |
| **2 — SAS Syntax Check** | Run each `.sas` with `-syntaxcheck`; scan log for ERROR | Fail build |
| **3 — Unit Tests** | Run `tests\unit\run_all_unit_tests.sas`; parse log; generate JUnit XML | Fail build |
| **4 — Integration Tests** | Run `tests\integration\run_all_integration_tests.sas`; same log parsing | Fail build |
| **5 — DQ Checks** | Run DQ SAS program; check CSV audit log for FAIL rows | Fail build |
| **6 — Reconciliation** | Run recon SAS program; check `RECON_AUDIT_LOG` for FAIL rows | Fail build |
| **7 — Deploy to DW** | `main` branch only — run `deploy\deploy_to_dw.sas` | Fail build |
| **8 — Archive & Report** | Archive logs, publish JUnit results, send email notification | Warning only |

**Instructor note:** Stages 2–6 run on every branch. Stage 7 is gated to `main` only via a `when { branch 'main' }` condition in the Jenkinsfile.

---

## SLIDE 14 — SAS Log Parsing & JUnit XML Pattern

### Connecting SAS Batch Results to Jenkins

**SAS batch execution command:**

```bat
"D:\Program Files\SASHome\SASFoundation\9.4\sas.exe" ^
  -sysin D:\Workshop\sas_qmm_etl_bi_testing\tests\unit\run_all_unit_tests.sas ^
  -log  D:\Workshop\sas_qmm_etl_bi_testing\logs\unit_tests.log ^
  -config d:\SAS\Config\Lev1\SASApp\sasv9.cfg
```

**PowerShell log parsing (Jenkins post-step):**

```powershell
$logFile = "D:\Workshop\sas_qmm_etl_bi_testing\logs\unit_tests.log"
$errors = Select-String -Path $logFile -Pattern 'ERROR:|TEST .* FAIL'
if ($errors.Count -gt 0) { exit 1 }
```

**JUnit XML structure for SAS test results:**

```xml
<testsuite name="SAS Unit Tests" tests="12" failures="1" errors="0">
  <testcase classname="unit.load_customer" name="assert_row_count" time="0.4"/>
  <testcase classname="unit.load_customer" name="assert_no_nulls" time="0.3">
    <failure message="NULL values found in CUSTOMER_ID: 3 rows">
      Expected: 0 null rows  Actual: 3 null rows
    </failure>
  </testcase>
  <testcase classname="unit.load_product" name="assert_row_count" time="0.5"/>
</testsuite>
```

**How it ties together:**
- Each `%assert` macro call in SAS maps to one `<testcase>` element.
- A failing assertion writes a `<failure>` child element with the reason.
- The `%assert` macro writes this XML directly to `test-results/unit_tests.xml`.
- Jenkins reads `test-results/**/*.xml` and displays pass/fail counts natively in the build dashboard — no plugin configuration needed beyond the standard JUnit publisher.

---

## SLIDE 15 — Module 10 Checkpoint

### Discussion Questions

1. Which of the 20 QA & Testing topics is least visible in your current DevOps team? What would it take to introduce it?
2. Your SAS DI Studio pipeline has no source control today. What is the first step you would take to introduce the Git plug-in without disrupting live jobs?
3. A Jenkins build passes syntax check but the JUnit XML shows three failing `%assert` calls. Walk through the triage steps using the VOICE model indicators.

**Key takeaways:**
- Quality Engineering is a team sport — there is no QA handoff in DevOps.
- The 20 TMAP topics are the backbone; the CI/CD pipeline is the delivery mechanism.
- SAS 9.4 supports full DevOps integration via the DI Studio Git plug-in, Jenkins batch execution, and JUnit XML test reporting.

**Next:** Module 11 — Capstone: End-to-End Test Automation Lab

---

## Resources
- Workshop repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing
- SASUnit: https://github.com/HMS-Analytical-Software/SASUnit
- Git for Windows: https://git-scm.com/download/win
- Jenkins: https://www.jenkins.io/download/
- Blue Ocean Jenkins plugin: https://plugins.jenkins.io/blueocean/

---

*Module 10 | SAS QMM ETL & BI Testing Workshop*
