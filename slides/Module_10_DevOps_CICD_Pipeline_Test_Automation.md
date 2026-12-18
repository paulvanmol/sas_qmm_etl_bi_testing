# Module 10 – DevOps, CI/CD Pipeline & Test Automation
## TMAP Quality for DevOps Teams · SAS 9.4 DevOps Applied Practice

**Duration:** 60 minutes | **Format:** Lecture + Demo
**Delivery slot:** 16:30–17:30 (Advanced Track)

### How to use this deck: choose one CI path per delivery

Section A (TMAP, slides 1–9) and the common SAS 9.4 slides (10–14) are delivered in every session. Then present **one** orchestration path, matching the customer's toolchain. The other paths stay in the deck as backup slides.

| Path | Customer uses | Slides | Demo | Setup guide |
|---|---|---|---|---|
| **J — Jenkins** | Jenkins (with GitLab or GitHub as source) | J1–J3 | [`demos/Demo_10_Git_DI_Studio_Workflow.md`](../demos/Demo_10_Git_DI_Studio_Workflow.md) | Jenkins controller + Windows agent (see setup guide, Appendix B) |
| **G — GitHub Actions** | github.com or GitHub Enterprise Server | G1–G4 | [`demos/Demo_10b_GitHub_Actions_DI_Studio.md`](../demos/Demo_10b_GitHub_Actions_DI_Studio.md) | [`setup_githubrunner.md`](../setup_githubrunner.md) |
| **L — GitLab CI/CD** | gitlab.com or self-managed GitLab | L1–L3 | Demo 10b, GitLab variant (Part 8) | [`setup_githubrunner.md`, Appendix A](../setup_githubrunner.md#appendix-a-gitlab-cicd-with-a-self-hosted-windows-runner) |

**Suggested timing (60 min):** Section A 20 min · common SAS 9.4 slides 12 min · chosen path 8 min · demo 15 min · checkpoint 5 min.

> **Status:** the GitHub Actions and GitLab paths follow the vendor documentation but have not yet been validated end-to-end on the workshop image. Dry-run the chosen path before each delivery.

---

## SLIDE 1 — Title

# DevOps, CI/CD Pipeline & Test Automation
### TMAP Quality for DevOps Teams + SAS 9.4 Applied Practice
**SAS DI Studio 4.9x | Git | Jenkins · GitHub Actions · GitLab CI/CD**

> *"Quality Engineering = Taking Responsibility together to deliver business value at speed."*
> — TMAP DevOps Webinar, Sogeti

**Presenter note:** Content in Section A is based on the TMAP webinar *Quality for DevOps Teams* by Rik Marselis, Wouter Ruigrock, Berend Veenendaal, and Dennis Geurts (Sogeti). Section B applies those principles to SAS 9.4. The Jenkins path follows the SAS Communities blog series on DevOps pipelines for DI Studio; the GitHub Actions and GitLab paths apply the same pattern with a self-hosted runner.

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

# SECTION B — SAS 9.4 Applied Practice (common to all paths)

---

## SLIDE 10 — SAS 9.4 in a DevOps Pipeline — Overview

### Applying DevOps Principles to SAS DI Studio

Three pillars make a DevOps pipeline practical for SAS 9.4. The **orchestrator is exchangeable** (Slide 7): the pillars stay the same.

| Pillar | What It Provides |
|---|---|
| **Source control — DI Studio Git plug-in** | Archives DI jobs as SAS packages (`.spk`) and pushes them to a Git repository (GitHub or GitLab) |
| **CI automation — Jenkins, GitHub Actions or GitLab CI/CD** | An agent or runner on a Windows SAS machine imports and deploys the packages, runs SAS in batch, checks return codes and logs |
| **Automated testing — SAS test programs** | SASUnit or `%assert`-style macros, `PROC COMPARE` regression tests, DQ and reconciliation checks; results written as JUnit XML |

**End-to-end architecture (tool-neutral):**

```text
DI Studio ──► Git repository ──► CI orchestrator ──► Windows agent/runner with SAS 9.4 (TEST)
 (archive .spk)  (GitHub/GitLab)   (Jenkins / Actions / GitLab CI)        │
                                                    ImportPackage ► DeployJobs ► SAS batch run
                                                                          │
                                                    return code + log scan + JUnit XML
                                                                          │
                                                    status check on PR/MR ► review ► merge
```

**Key principle:** every push or pull/merge request triggers the pipeline automatically — no manual test runs — and a failing check blocks the merge.

**Repository:** [https://github.com/paulvanmol/sas_qmm_etl_bi_testing](https://github.com/paulvanmol/sas_qmm_etl_bi_testing)

---

## SLIDE 11 — DI Studio Git Plug-in

### Versioning SAS DI Jobs

**Prerequisites:** DI Studio 4.904 or later (SAS 9.4M6+), Git for Windows on the DI Studio machine, a GitHub or GitLab repository, a personal access token (PAT). CVS and SVN plug-in folders removed from SAS Home (only one version-control plug-in can be active).

**Configuration:** **Tools > Options > Git Plug-in**

| Field | Example |
|---|---|
| Git Repository URL | `https://github.com/<user>/diftgit.git` or `https://gitlab.example.com/<group>/diftgit.git` |
| Location of Git executable | `C:\Program Files\Git\bin\git.exe` |
| Location of Git repository | An empty local folder, e.g. `C:\temp\diftgit` |
| Branch (4.906 / 4.910 only) | `main` or `feature/list-job` — the branch must already exist on the remote |
| Connection type | `https` (user name + PAT) |

Then select **Initialize Repository**. The remote must contain `Archives.xml` with `<?xml version="1.0" encoding="UTF-8"?><ROOT></ROOT>`.

**What the plug-in does:**

- **Archive as SAS Package** (right-click a job in Folders) → exports the job as `.spk`, updates `Archives.xml`, commits and pushes with your comment.
- **Archived SAS Packages** → list versions, **Compare To…** (XML compare against the current job), restore a version, delete permanently.

**What it does not do:** it does not deploy or run the job, it does not create branches or merge, and `.spk` files are binary (no line diff on GitHub/GitLab). Deployment and testing belong to the CI pipeline.

**Presenter note:** Hand-written SAS programs, test programs and pipeline files (`ci.yml`, `.gitlab-ci.yml`, `Jenkinsfile`) are versioned with normal Git, in a **separate clone** — never inside the folder the plug-in manages.

---

## SLIDE 12 — Branching by SAS Version

### Same goal, two starting points

| | **Case A — legacy plug-in (as observed on 9.4M7)** | **Case B — DI Studio 4.906 (9.4M8) / 4.910 (9.4M9)** |
|---|---|---|
| Branch field | None; plug-in works on `master` | **Branch** field in Git Plug-in options |
| Developer pushes to | `master` (shared) | `feature/<topic>` (one per developer/change) |
| Promotion | PR/MR **master → main** | PR/MR **feature/<topic> → main** |
| Protected branch | `main` | `main` |
| Trade-off | Shared `master` mixes changes; coordinate one change at a time | Clean isolation per change — **recommended** |

**Rules that apply to both:**

1. Create `main`/`master`/feature branches **from each other** — never as independent first commits (unrelated histories → "There isn't anything to compare").
2. Prepare `Archives.xml`, tests and pipeline files **before** initializing the plug-in folder.
3. Protect `main`: pull/merge request, ≥1 approval, required passing pipeline check.
4. Merge with a **merge commit** when `master` is long-lived (Case A); do not auto-delete `master`.

**Presenter note:** The `master`-only behaviour is what we observed with the legacy plug-in, not documented SAS behaviour. Verify the branch in the plug-in folder (`git -C C:\temp\diftgit branch --show-current`) and on the remote after the first test archive.

---

## SLIDE 13 — Repository Structure for SAS 9 Projects

### Recommended Layout (any Git host)

```text
diftgit/
  Archives.xml        # maintained by the DI Studio Git plug-in
  *.spk               # archived DI jobs (pushed by the plug-in)
  src/sas/            # hand-written SAS programs and macros
  tests/
    smoke_test.sas    # proves the runner can start SAS
    unit/             # SASUnit / %assert unit tests
    integration/      # multi-job sequence tests
    dq/               # data quality checks
    recon/            # source-to-target reconciliation
  ci/
    run_di_job_tests.ps1   # site adapter: import, deploy, run, test in TEST
  .github/workflows/ci.yml # Path G
  .gitlab-ci.yml           # Path L
  jenkins/Jenkinsfile      # Path J
  test-results/            # runtime JUnit XML + evidence (gitignored)
```

**Branch strategy:**

| Branch | Purpose | Protection |
|---|---|---|
| `main` | Approved, tested code | PR/MR + approvals + required green pipeline |
| `feature/*` (Case B) or `master` (Case A) | Work pushed by the DI Studio plug-in | Pipeline runs on every push |

**Key rule:** nothing reaches `main` without a green pipeline **for the latest commit** and peer approval.

---

## SLIDE 14 — Pipeline Stages for SAS 9.4 (tool-neutral)

### What every orchestrator must do

```text
Checkout ► Smoke test ► Import .spk ► Deploy job ► Run job in TEST ► Unit / DQ / Recon tests ► Publish evidence ► Gate merge
```

| Stage | What Happens | Failure Action |
|---|---|---|
| **1 — Checkout** | Fetch the proposed revision | Abort |
| **2 — Smoke test** | `sas.exe -sysin tests\smoke_test.sas`; proves SAS starts under the agent account | Fail |
| **3 — Import** | `ImportPackage` loads the changed `.spk` into the **TEST** metadata | Fail |
| **4 — Deploy** | `DeployJobs` generates the deployed `.sas` for the batch server | Fail |
| **5 — Run** | Run the deployed job in batch on TEST data | Fail |
| **6 — Tests** | Unit tests, `PROC COMPARE` vs baseline, DQ and reconciliation checks → JUnit XML | Fail |
| **7 — Evidence** | Upload logs, listings, JUnit XML, evidence JSON — **always**, also on failure | Warn |
| **8 — Gate** | Required status check on PR/MR + review before merge to `main` | Block merge |

**How SAS reports failure — check both:**

| Signal | Meaning |
|---|---|
| Return code `0` | Completed without warnings or errors |
| Return code `1` | Completed with warnings |
| Return code `2` or higher | Errors, or `%abort` / `ABORT` with a return code |
| Log scan for `^ERROR` and test `FAIL` lines | Catches errors that a program handled without changing the return code |

**Presenter note:** Make test programs fail loudly: `%abort return 12;` on a failed assertion guarantees a nonzero return code. Then the orchestrator only needs to propagate the exit code and keep the log scan as a safety net. `ImportPackage`/`DeployJobs` options depend on the installation — confirm them with `-?` on the TEST server.

---

## SLIDE 14b — Choosing an Orchestrator

### Capabilities matter, tools are exchangeable

| | **Jenkins** | **GitHub Actions** | **GitLab CI/CD** |
|---|---|---|---|
| Pipeline file | `Jenkinsfile` | `.github/workflows/ci.yml` | `.gitlab-ci.yml` |
| Execution on SAS machine | Jenkins **agent** (inbound/WebSocket or SSH) | **Self-hosted runner** (Windows service) | **GitLab Runner**, shell executor (Windows service) |
| Network | Agent ↔ controller; webhook from Git host to Jenkins | Runner connects **outbound** HTTPS only | Runner connects **outbound** HTTPS only |
| Extra server | Jenkins controller to install and maintain | None (github.com) | None (gitlab.com) or your self-managed GitLab |
| Test results | JUnit plug-in, Blue Ocean | Artifacts; JUnit via marketplace action (optional) | `artifacts:reports:junit` — shown **in the MR** |
| Merge gate | Status reported back to Git host | Branch protection / rulesets: required check | Protected branch + "Pipelines must succeed" |
| Best fit | Existing Jenkins estate | Code already on GitHub | Code on GitLab, on-premises Git hosting |

**Presenter note:** GitHub is also available on-premises as GitHub Enterprise Server; GitLab offers both SaaS and self-managed. Ask the customer which Git host they already run — that usually decides the path.

---

# PATH J — Jenkins

---

## SLIDE J1 — Jenkins Architecture for SAS 9.4

### Controller, agent and webhook

```text
GitLab/GitHub ──webhook──► Jenkins controller ──► Windows agent on SAS machine ──► SAS 9.4 TEST
                                   ▲                         │
                                   └──── status + JUnit ◄────┘
```

- The **controller** schedules builds; the **agent** on the Windows SAS machine runs the stages.
- Agent connection options: **inbound agent** started from the Windows machine (connects to the controller over TCP or WebSocket — easiest on Windows), or **SSH** launched by the controller (requires an SSH server on Windows).
- The Git host calls Jenkins through a **webhook** → Jenkins must be reachable from the Git host.

**Presenter note:** Configuring the agent connection is where most first-time setups stall. If the customer has no Jenkins team, Path G or L avoids running a controller.

---

## SLIDE J2 — Jenkins Pipeline Stages

### Declarative pipeline mapped to Slide 14

| Stage | Jenkinsfile |
|---|---|
| Checkout | `checkout scm` |
| Smoke Test | `powershell` step: `sas.exe` + return code + log scan (use `powershell`, not `bat`, so `exit 1` fails the stage) |
| DI Job Test | Calls `ci\run_di_job_tests.ps1` (import, deploy, run, unit tests in TEST) — same adapter as Path G/L |
| Verify Evidence | Checks `job-evidence.json` against `GIT_COMMIT` and the JUnit counts; fails the build |
| Promote | `when { branch 'main' }` + `input` approval — no implicit production deploy |
| Evidence | `post { always { archiveArtifacts …; junit 'test-results/*.xml' } }` — `junit` alone only marks UNSTABLE |

Full walkthrough: [`demos/Demo_10_Git_DI_Studio_Workflow.md`](../demos/Demo_10_Git_DI_Studio_Workflow.md)

---

## SLIDE J3 — SAS Log Parsing & JUnit XML in Jenkins

### Connecting SAS batch results to the Jenkins UI

```powershell
$p = Start-Process -FilePath $env:SAS_EXE -ArgumentList $sasArgs -Wait -PassThru -NoNewWindow
$errors = Select-String -Path $logFile -Pattern '^ERROR|TEST .* FAIL'
if ($p.ExitCode -ge 2 -or $errors) { $errors | % { $_.Line }; exit 1 }
```

```xml
<testsuite name="SAS Unit Tests" tests="12" failures="1" errors="0">
  <testcase classname="unit.load_customer" name="assert_row_count" time="0.4"/>
  <testcase classname="unit.load_customer" name="assert_no_nulls" time="0.3">
    <failure message="NULL values found in CUSTOMER_ID: 3 rows"/>
  </testcase>
</testsuite>
```

Each `%assert` call → one `<testcase>`; a failed assertion → `<failure>`. The Jenkins **JUnit** step publishes pass/fail counts and trends.

---

# PATH G — GitHub Actions

---

## SLIDE G1 — GitHub Actions Architecture for SAS 9.4

### The self-hosted runner replaces the Jenkins agent

```text
DI Studio ──push .spk──► github.com (feature/* or master)
                              │ PR → main
                              ▼
        GitHub Actions ──job──► self-hosted Windows runner (label sas94) ──► SAS 9.4 TEST
                              ▲                              │
                              └── check status + artifacts ◄─┘
```

- Runner is a Windows **service** on the SAS machine, connecting **outbound** over HTTPS → no inbound firewall rules, no webhook endpoint.
- Workflow, secrets, environments, approvals and run history live next to the code.
- **Security:** private repository, trusted collaborators only, least-privileged runner account with access to **TEST only**. Never run fork PRs on a self-hosted runner.

---

## SLIDE G2 — Setting Up the Runner

### Four steps, about 15 minutes

1. Repository **Settings > Actions > Runners > New self-hosted runner** → Windows x64.
2. On the SAS machine (admin PowerShell): download into `C:\actions-runner` with the commands shown on the page.
3. `.\config.cmd --url https://github.com/<user>/diftgit --token <TOKEN> --labels sas94` → **Run as service: Y** → choose a service account that can run SAS.
4. Check: runner shows **Idle** in GitHub; service `actions.runner.*` runs in `services.msc`.

Full instructions: [`setup_githubrunner.md`](../setup_githubrunner.md#ci-with-github-actions-and-a-self-hosted-windows-runner)

---

## SLIDE G3 — The Workflow File

### `.github/workflows/ci.yml` — two jobs

| Job | Purpose | Passes when |
|---|---|---|
| `smoke-test` | Start SAS in batch with `tests\smoke_test.sas` | SAS return code 0 and a log exists |
| `di-job-test` (needs smoke-test) | Calls `ci\run_di_job_tests.ps1`: import `.spk`, deploy, run in TEST, unit tests | Adapter exit 0 **and** `job-evidence.json` matches this commit **and** JUnit XML has ≥1 test, 0 failures/errors/skips |

```yaml
on:
  push:         { branches: [main, master, 'feature/**'] }
  pull_request: { branches: [main] }
jobs:
  smoke-test:
    runs-on: [self-hosted, windows, sas94]
  di-job-test:
    needs: smoke-test
    runs-on: [self-hosted, windows, sas94]
    environment: sas-test
```

- `Start-Process -Wait -PassThru` makes PowerShell wait for `sas.exe` and read its return code.
- `if: always()` uploads logs and evidence even when a step fails.
- The `di-job-test` job is **fail-closed**: red until the site adapter exists.

---

## SLIDE G4 — The Quality Gate on `main`

### Turning a green check into a merge rule

- **Settings > Branches / Rules:** on `main` require a pull request, ≥1 approval, required status check **`di-job-test`** (and `smoke-test`), branch up to date before merge.
- **Settings > Environments > `sas-test`:** TEST-only secrets; optional required reviewers.
- **Code owners** on `.github/workflows/**`, `ci/**`, `tests/**` → nobody weakens the gate unnoticed.

**Teaching point:** an uploaded artifact is **evidence for the reviewer**, not a gate. The gate is the required check — and the check only goes green when the job itself verified the TEST run.

---

# PATH L — GitLab CI/CD

---

## SLIDE L1 — GitLab Runner Architecture for SAS 9.4

### Same pattern, GitLab vocabulary

| GitHub term | GitLab term |
|---|---|
| Pull request (PR) | Merge request (MR) |
| Self-hosted runner + labels | GitLab Runner (shell executor) + **tags** |
| `.github/workflows/ci.yml` | `.gitlab-ci.yml` (repository root) |
| Required status check | **Pipelines must succeed** merge check |
| Environment `sas-test` | Environment `sas-test` (protected environments/approvals depend on GitLab tier) |

- Runner registered as a **project runner** with tags `sas94, windows`, installed as a Windows service, connects **outbound** to gitlab.com or your self-managed GitLab.
- Shell executor runs PowerShell on the SAS machine — same SAS batch commands as Path G.

---

## SLIDE L2 — `.gitlab-ci.yml` and JUnit in the MR

### Two stages: smoke and DI job test

```yaml
stages: [smoke, di-test]
default:
  tags: [sas94, windows]
di-job-test:
  stage: di-test
  environment: { name: sas-test }
  artifacts:
    when: always
    paths: [test-results/]
    reports:
      junit: test-results/*.xml
```

- `artifacts:reports:junit` shows test results **directly in the merge request** — the closest equivalent of the Jenkins JUnit view.
- `workflow:rules` runs MR pipelines and avoids duplicate branch pipelines.

Full file: [`setup_githubrunner.md`, Appendix A](../setup_githubrunner.md#appendix-a-gitlab-cicd-with-a-self-hosted-windows-runner)

---

## SLIDE L3 — The Quality Gate in GitLab

- **Settings > Repository > Protected branches:** `main` — Allowed to push: *No one*; Allowed to merge: *Maintainers*.
- **Settings > Merge requests > Merge checks:** *Pipelines must succeed*; approvals as your tier allows.
- **CODEOWNERS** on `.gitlab-ci.yml`, `ci/`, `tests/`.

---

# Wrap-up (all paths)

---

## SLIDE 15 — One Pattern, Three Orchestrators

| Concept | Jenkins | GitHub Actions | GitLab CI/CD |
|---|---|---|---|
| Pipeline definition | `Jenkinsfile` | `ci.yml` | `.gitlab-ci.yml` |
| Executes on SAS machine | Agent | Self-hosted runner | GitLab Runner |
| Trigger | Webhook | `push` / `pull_request` | `push` / MR pipeline |
| Test results | `junit` step | Artifacts (+ optional JUnit action) | `reports:junit` in MR |
| Merge gate | Status sent to Git host | Required status check | Pipelines must succeed |

**Key point:** the SAS parts — smoke test, import, deploy, run, assert, evidence — are identical. Only the wrapper changes.

---

## SLIDE 16 — Module 10 Checkpoint

### Discussion Questions

1. Which of the 20 QA & Testing topics is least visible in your current DevOps team? What would it take to introduce it?
2. Your DI jobs have no source control today. What is the first step to introduce the Git plug-in without disrupting live jobs — and which branching case (A or B) applies to your SAS version?
3. A pipeline is green on the smoke test but the DI job test shows three failing `%assert` calls. Walk through the triage using the VOICE indicators.
4. Your organisation already runs GitLab on-premises. Which orchestrator would you choose, and what changes in the pipeline?

**Key takeaways:**

- Quality Engineering is a team sport — there is no QA handoff in DevOps.
- The 20 TMAP topics are the backbone; the CI/CD pipeline is the delivery mechanism.
- SAS 9.4 supports DevOps through the DI Studio Git plug-in, an agent or runner on a Windows SAS machine, batch import/deploy/run, and JUnit-style results — with Jenkins, GitHub Actions or GitLab CI/CD.
- A merge gate is only as strong as the test it requires: fail closed, require the check, keep the evidence.

**Next:** Module 11 — Capstone: End-to-End Test Automation Lab

---

## Resources

- Workshop repository: [https://github.com/paulvanmol/sas_qmm_etl_bi_testing](https://github.com/paulvanmol/sas_qmm_etl_bi_testing)
- Setup guide (GitHub runner, GitLab runner appendix): [`setup_githubrunner.md`](../setup_githubrunner.md)
- Demo 10 (Jenkins): [`demos/Demo_10_Git_DI_Studio_Workflow.md`](../demos/Demo_10_Git_DI_Studio_Workflow.md)
- Demo 10b (GitHub Actions, GitLab variant): [`demos/Demo_10b_GitHub_Actions_DI_Studio.md`](../demos/Demo_10b_GitHub_Actions_DI_Studio.md)
- [SAS DI Developers Unite: The new Git plug-in in Data Integration Studio](https://communities.sas.com/t5/SAS-Communities-Library/SAS-DI-Developers-Unite-The-new-GIT-plug-in-in-Data-Integration/ta-p/549202)
- [DevOps Applied to SAS 9: SAS Code, GitLab and Jenkins](https://communities.sas.com/t5/SAS-Communities-Library/DevOps-Applied-to-SAS-9-SAS-Code-GitLab-and-Jenkins/ta-p/676039)
- [DevOps Applied to SAS 9: SAS DI jobs, the Git Plug-in, GitLab and Jenkins](https://communities.sas.com/t5/SAS-Communities-Library/DevOps-Applied-to-SAS-9-SAS-DI-jobs-the-Git-Plug-in-GitLab-and/ta-p/677993)
- SASUnit: [https://github.com/HMS-Analytical-Software/SASUnit](https://github.com/HMS-Analytical-Software/SASUnit)
- GitHub Docs: [About self-hosted runners](https://docs.github.com/en/actions/hosting-your-own-runners/managing-self-hosted-runners/about-self-hosted-runners)
- GitLab Docs: [Install GitLab Runner on Windows](https://docs.gitlab.com/runner/install/windows/) · [Unit test reports](https://docs.gitlab.com/ee/ci/testing/unit_test_reports.html)
- Jenkins: [https://www.jenkins.io/download/](https://www.jenkins.io/download/)

---
*Module 10 | SAS QMM ETL & BI Testing Workshop*
