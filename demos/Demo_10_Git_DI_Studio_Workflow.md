# Demo 10 — DI Studio Git Plug-in & Jenkins CI Pipeline

📦 **Repository:** [https://github.com/paulvanmol/sas_qmm_etl_bi_testing](https://github.com/paulvanmol/sas_qmm_etl_bi_testing)

**SAS 9.4 | DI Studio 4.9x | GitLab or GitHub | Jenkins with a Windows agent**
**Slides:** Module 10, common slides 10–14b + Path J (J1–J3) · **Alternative:** [Demo 10b — GitHub Actions / GitLab runner](Demo_10b_GitHub_Actions_DI_Studio.md) · **Setup:** [`setup_githubrunner.md`](../setup_githubrunner.md) (DI Studio and Git parts; [Appendix B](../setup_githubrunner.md#appendix-b-jenkins-agent-existing-path-j) for Jenkins)

> **Status:** the Jenkins steps follow the Jenkins documentation and the SAS Communities articles listed under [Resources](#resources), but this version has not yet been validated end-to-end on the workshop image. Run the [dry-run checklist](#part-0--dry-run-checklist-day-before) before each delivery.

**Duration:** 15 minutes live (+ optional 5 minutes for the failing-test scenario)

## Storyline

> "A developer changes a DI job. The change is versioned from DI Studio, tested automatically by Jenkins on a SAS TEST machine, and can only reach `main` when the pipeline is green and a colleague approves."

| Step | What the audience sees | TMAP link (Module 10 Section A) |
|---|---|---|
| 1 | Jenkins controller and the Windows agent on the SAS machine | Infrastructure, Tooling |
| 2 | Archive a DI job from DI Studio to a branch | Configuration management |
| 3 | Merge/pull request → webhook → Jenkins build starts | Reviewing, Test Automation |
| 4 | Smoke test, DI job test, JUnit results, archived evidence | Test Execution, Investigate & Assess Outcome |
| 5 | Failing test blocks the merge | Quality gate, Anomaly Management |
| 6 | Fix, green build, review, merge | Continuous Improvement |

The SAS parts — smoke test, import, deploy, run, assert, evidence — are **identical** to Demo 10b. Only the orchestrator differs: a Jenkins controller and agent instead of a self-hosted runner.

---

## Part 0 — Dry-run checklist (day before)

| # | Check | How to verify |
|---|---|---|
| 1 | Repository `diftgit` (GitLab or GitHub, **private**) contains `Archives.xml`, `tests/smoke_test.sas` and `jenkins/Jenkinsfile` on `main` (Case B) or `master` (Case A) | Git host web UI |
| 2 | Branch `feature/list-job` exists, created **from** `main` (Case B) | Branch list |
| 3 | DI Studio Git plug-in initialized on the right branch | `git -C C:\temp\diftgit branch --show-current` |
| 4 | Jenkins controller reachable from the Git host (webhook) | Git host webhook test delivery → HTTP 200 |
| 5 | Windows agent `sas94-win` **online** with label `sas94` | **Manage Jenkins > Nodes** |
| 6 | SAS starts in batch under the agent's account | On the agent machine, as that account: `"C:\Program Files\SASHome\SASFoundation\9.4\sas.exe" -sysin tests\smoke_test.sas -log smoke.log -nosplash` → return code 0 |
| 7 | Multibranch Pipeline `diftgit` discovers `main` and the feature branch / MRs / PRs | Jenkins job page |
| 8 | `main` protected; merge requires a successful pipeline and an approval | Part 6 |
| 9 | Job `List_Job` with a **User Written** node exists in DI Studio | DI Studio Folders |
| 10 | A second account (or co-presenter) can approve | Project members |

**Decide which DI job test mode you show** (same as Demo 10b):

| Mode | When | What the audience sees |
|---|---|---|
| **A — Adapter installed** | `ci/run_di_job_tests.ps1` works against your TEST environment ([Demo 10b Appendix](Demo_10b_GitHub_Actions_DI_Studio.md#appendix--ci-adapter-skeleton)) | Stage **DI Job Test** green, JUnit results in Jenkins, evidence archived |
| **B — Fail-closed** | No TEST adapter yet | **Smoke Test** green, **DI Job Test** red with *Missing ci/run_di_job_tests.ps1* — teaching point: **no evidence, no merge** |

For Mode B, the merge gate also blocks your demo merge. Either show the blocked state as the end point, or temporarily remove the DI Job Test stage on a demo branch — and say so.

---

## Part 1 — Prerequisites & Environment

| Prerequisite | How to verify |
|---|---|
| SAS 9.4M7 or later, DI Studio **4.904 or later** (4.906 / 4.910 for the Branch field) | DI Studio **Help > About** |
| CVS and SVN plug-ins removed from SAS Home | Only `sas.dbuilder.versioncontrol.git…` folders remain — see setup guide |
| Git for Windows on the **DI Studio machine** | `git --version` |
| Repository `diftgit` on GitLab or GitHub, with a personal access token | GitLab scopes `read_repository`, `write_repository`; GitHub fine-grained **Contents: Read and write** |
| Jenkins controller with the **Pipeline**, **Git**, **JUnit** plug-ins, plus **GitLab Branch Source** *or* **GitHub Branch Source** | **Manage Jenkins > Plugins > Installed** |
| Windows **agent** on the SAS TEST machine, with Java supported by your Jenkins version and Git for Windows | **Manage Jenkins > Nodes** shows it online |
| Windows PowerShell 5.1+ on the agent | `$PSVersionTable.PSVersion` |

**Where things run:**

- The **DI Studio Git plug-in** runs in the DI Studio client on Windows and calls `git.exe` on that machine.
- The **Jenkins agent** runs on the Windows machine that has SAS 9.4 and the batch tools (`sas.exe`, `ImportPackage`, `DeployJobs`) and can reach the **TEST** metadata server.
- A Linux SAS server can host a Linux agent with the equivalent shell commands; that variant is not covered here.

---

## Part 2 — DI Studio Git Plug-in

Follow the setup guide sections [Configure the Git plug-in in DI Studio](../setup_githubrunner.md#configure-the-git-plug-in-in-di-studio) and [Branching strategies](../setup_githubrunner.md#branching-strategies). In short:

1. **Tools > Options > Git Plug-in**:

   | Field | Value |
   |---|---|
   | Git Repository URL | `https://gitlab.example.com/<group>/diftgit.git` or `https://github.com/<user>/diftgit.git` |
   | Location of Git executable | `C:\Program Files\Git\bin\git.exe` |
   | Location of Git repository | An **empty** folder, e.g. `C:\temp\diftgit` |
   | Branch (4.906 / 4.910 only) | `feature/list-job` (Case B) — must already exist on the remote |
   | Connection type | `https` |

2. Select **Initialize Repository**; sign in with your user name and the personal access token.
3. Check the branch: `git -C C:\temp\diftgit branch --show-current`.

| | Case A — legacy plug-in (as observed on 9.4M7) | Case B — 4.906 (9.4M8) / 4.910 (9.4M9) |
|---|---|---|
| Plug-in pushes to | `master` | `feature/<topic>` |
| Merge/pull request | `master` → `main` | `feature/<topic>` → `main` |

**What the plug-in does:** **Archive as SAS Package** exports the job as `.spk`, updates `Archives.xml`, commits and pushes with your comment. **Archived SAS Packages** lists versions, compares (**Compare To…**), restores and deletes.

**What it does not do:** deploy or run jobs, create branches or merge. `Jenkinsfile`, tests and scripts are maintained in a **separate clone** or in the Git host's web UI — never inside the plug-in folder.

> If the **Git Plug-in** tab is missing, check the DI Studio version and that the CVS/SVN plug-in folders were moved out of SAS Home (only one version-control plug-in can be active).

---

## Part 3 — Repository Structure

Same layout as Module 10, Slide 13:

```text
diftgit/
  Archives.xml             # maintained by the DI Studio Git plug-in
  List_Job.spk             # archived DI jobs (pushed by the plug-in)
  src/sas/                 # hand-written SAS programs and macros
  tests/
    smoke_test.sas         # proves the agent can start SAS
    unit/                  # SASUnit / %assert unit tests
    integration/  dq/  recon/
  ci/
    run_di_job_tests.ps1   # site adapter: import, deploy, run, test in TEST (shared with Demo 10b)
  jenkins/
    Jenkinsfile            # this demo
  test-results/            # runtime JUnit XML + evidence (not committed)
  .gitignore
```

`.gitignore`:

```gitignore
# SAS logs, listings and data written during runs
*.log
*.lst
*.sas7bdat
*.sas7bndx
*.sas7butl
*.sas7bcat
*.sas7bitm
logs/
test-results/

# Windows and editors
Thumbs.db
desktop.ini
.vscode/
*.bak
*.tmp
```

> Do **not** ignore `*.spk` or `Archives.xml` — they are what the plug-in versions.

`tests/smoke_test.sas` is the same program as in the setup guide ([Step 3](../setup_githubrunner.md#step-3-add-a-smoke-test-sas-program)); a failed assertion runs `%abort return 12;`.

---

## Part 4 — Jenkins Setup

### 4.1 Windows agent (inbound)

This is the step where first-time setups usually stall. The inbound option avoids installing an SSH server on Windows.

1. **Manage Jenkins > Nodes > New Node** → name `sas94-win`, **Permanent Agent**.
2. Settings:

   | Field | Value |
   |---|---|
   | Number of executors | `1` (one SAS test run at a time) |
   | Remote root directory | `D:\jenkins-agent` |
   | Labels | `sas94 windows` |
   | Usage | *Only build jobs with label expressions matching this node* |
   | Launch method | *Launch agent by connecting it to the controller* (inbound); tick **Use WebSocket** if only the HTTP(S) port is open |

3. Save. The node page shows a `java -jar agent.jar …` command with a secret. On the SAS machine, as the account that will run SAS:

   ```powershell
   mkdir D:\jenkins-agent; cd D:\jenkins-agent
   Invoke-WebRequest http://<jenkins-server>:8080/jnlpJars/agent.jar -OutFile agent.jar
   # Paste the command shown on the node page, for example:
   java -jar agent.jar -url http://<jenkins-server>:8080/ -secret <secret> -name sas94-win -webSocket -workDir D:\jenkins-agent
   ```

4. Confirm the node shows **online**. For a permanent setup, run the agent as a **Windows service** (see the Jenkins documentation for running Windows agents as a service) under a dedicated account that can start SAS and has access to **TEST only**. Store the secret in a file, not in scripts in the repository.

> **SSH alternative:** the controller can launch the agent over SSH, but that requires OpenSSH Server on Windows, SSH credentials in Jenkins and a Java path on the agent. Use it only when your Jenkins team already standardizes on SSH agents.

### 4.2 Multibranch Pipeline and webhook

A **Multibranch Pipeline** builds every branch and every merge/pull request that contains `jenkins/Jenkinsfile`, and reports the result back to the Git host — that status is what the merge gate uses.

1. **New Item** → `diftgit` → **Multibranch Pipeline**.
2. **Branch Sources** → *GitLab Project* (GitLab Branch Source plug-in) or *GitHub* (GitHub Branch Source plug-in); credentials: an access token for the repository.
3. **Behaviours:** discover branches, and discover merge requests (GitLab) / pull requests (GitHub) from origin. Do **not** build merge/pull requests from forks on this agent.
4. **Build Configuration** → *by Jenkinsfile*, Script Path `jenkins/Jenkinsfile`.
5. Webhook so builds start immediately:
   - **GitLab:** configure the GitLab server under **Manage Jenkins > System** with *Manage Web Hooks* enabled, or add a project webhook as described in the GitLab Branch Source plug-in documentation (push and merge request events).
   - **GitHub:** repository **Settings > Webhooks** → Payload URL `http://<jenkins-server>:8080/github-webhook/`, content type `application/json`, events *Pushes* and *Pull requests*.
6. Test the delivery from the Git host → HTTP 200; Jenkins starts a scan.

> The Git host must reach Jenkins over the network. If it can't (Jenkins inside the corporate network, repository on gitlab.com or github.com), use periodic scanning as a fallback — or consider Demo 10b, where the runner only needs outbound HTTPS.

### 4.3 The Jenkinsfile

`jenkins/Jenkinsfile`:

```groovy
pipeline {
  agent { label 'sas94' }

  options {
    disableConcurrentBuilds()
    timeout(time: 60, unit: 'MINUTES')
    buildDiscarder(logRotator(numToKeepStr: '20'))
  }

  environment {
    SAS_EXE = 'C:\\Program Files\\SASHome\\SASFoundation\\9.4\\sas.exe'
  }

  stages {
    stage('Checkout') {
      steps { checkout scm }
    }

    stage('Smoke Test') {
      steps {
        powershell '''
          $ErrorActionPreference = 'Stop'
          New-Item -ItemType Directory -Force -Path logs | Out-Null
          $sasArgs = @('-sysin','tests\\smoke_test.sas','-log','logs\\smoke_test.log',
                       '-print','logs\\smoke_test.lst','-nosplash','-nologo','-icon')
          $p = Start-Process -FilePath $env:SAS_EXE -ArgumentList $sasArgs -Wait -PassThru -NoNewWindow
          Write-Host "SAS return code: $($p.ExitCode)"
          $errors = Select-String -Path logs\\smoke_test.log -Pattern '^ERROR' -ErrorAction SilentlyContinue
          if ($p.ExitCode -ne 0 -or $errors) {
            $errors | ForEach-Object { Write-Host $_.Line }
            exit 1
          }
        '''
      }
    }

    stage('DI Job Test') {
      steps {
        powershell '''
          $ErrorActionPreference = 'Stop'
          Remove-Item test-results -Recurse -Force -ErrorAction SilentlyContinue
          New-Item -ItemType Directory -Force -Path test-results | Out-Null
          if (-not (Test-Path ci\\run_di_job_tests.ps1)) {
            throw 'Missing ci/run_di_job_tests.ps1: configure the TEST adapter before merging.'
          }
          & .\\ci\\run_di_job_tests.ps1 -TestEnvironment TEST -ResultsDir test-results
          if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) { throw "Adapter exit code: $LASTEXITCODE" }
        '''
      }
    }

    stage('Verify Evidence') {
      steps {
        powershell '''
          $ErrorActionPreference = 'Stop'
          $e = Get-Content test-results\\job-evidence.json -Raw | ConvertFrom-Json
          if ($e.testEnvironment -ne 'TEST' -or $e.revision -ne $env:GIT_COMMIT -or
              $e.status -ne 'passed' -or [int]$e.sasExitCode -ne 0 -or
              [string]::IsNullOrWhiteSpace($e.jobName)) {
            throw 'Execution evidence does not match the tested commit / TEST run'
          }
          $tests = 0
          $reports = @(Get-ChildItem test-results -Filter '*.xml' -File)
          if ($reports.Count -eq 0) { throw 'Missing JUnit XML results' }
          foreach ($r in $reports) {
            [xml]$doc = Get-Content $r.FullName -Raw
            foreach ($s in $doc.SelectNodes('//testsuite')) {
              $tests += [int]$s.GetAttribute('tests')
              if ([int]$s.GetAttribute('failures') -gt 0 -or [int]$s.GetAttribute('errors') -gt 0 -or
                  [int]$s.GetAttribute('skipped') -gt 0) { throw "Tests failed/errored/skipped: $($r.Name)" }
            }
          }
          if ($tests -lt 1) { throw 'No unit tests were executed' }
          Write-Host "Verified $tests passing unit tests for TEST revision $env:GIT_COMMIT"
        '''
      }
    }

    stage('Promote') {
      when { branch 'main' }
      steps {
        input message: 'Promote the tested revision to the next environment?', ok: 'Promote'
        echo 'Call the site promotion process here (separate credentials, separate approval). Not part of this demo.'
      }
    }
  }

  post {
    always {
      archiveArtifacts artifacts: 'logs/**, test-results/**', allowEmptyArchive: true
      junit testResults: 'test-results/*.xml', allowEmptyResults: true
    }
  }
}
```

Notes:

- `agent { label 'sas94' }` runs everything on the SAS TEST machine.
- **`powershell`, not `bat`:** `exit 1` or `throw` fails the stage reliably. `Start-Process -Wait -PassThru` waits for `sas.exe` and returns its exit code.
- **Return code and log scan:** SAS in batch normally ends with return code `0` (OK), `1` (warnings) or `2` and higher (errors or `%abort` with a code). The log scan for `^ERROR` is a safety net for errors that a program handled without changing the return code.
- **Fail closed:** the DI Job Test stage fails when the adapter is missing; Verify Evidence fails unless the evidence matches **this** commit (`GIT_COMMIT`) and at least one test passed.
- **`junit` alone is not a gate:** failing tests make the `junit` step mark the build **UNSTABLE**, not FAILED. The Verify Evidence stage makes the build fail, so the merge stays blocked.
- **Promote:** runs only on `main`, waits for a manual approval and does **not** deploy to production by itself. The merge to `main` must not implicitly deploy.
- The adapter writes `GIT_COMMIT` into `job-evidence.json`; see the [Demo 10b adapter skeleton](Demo_10b_GitHub_Actions_DI_Studio.md#appendix--ci-adapter-skeleton). Metadata credentials come from Jenkins **Credentials** (for example `withCredentials`), never from the repository.

---

## Part 5 — Live demo (15 min)

### 5.1 Show the setup (2 min)

1. **Manage Jenkins > Nodes** → `sas94-win` online, label `sas94`.
2. Multibranch job `diftgit` → branches and merge/pull requests discovered.
3. Open `jenkins/Jenkinsfile` in the Git host: stages Checkout → Smoke Test → DI Job Test → Verify Evidence → Promote (main only); `post { always { … } }`.

**Say:** "The agent on the SAS machine does the work; the controller orchestrates. The SAS commands are the same ones we would run by hand."

### 5.2 Change and archive a DI job (3 min)

1. DI Studio: show **Tools > Options > Git Plug-in** → Branch `feature/list-job` (Case B).
2. Open `List_Job`, User Written node, **Code** tab:

   ```sas
   proc setinit; /*version C - demo 10*/; quit;
   ```

3. Save. In **Folders**, right-click `List_Job` → **Archive as SAS Package** → name `List_Job`, comment `feat: version C for demo 10` → **OK**.
4. Git host: branch `feature/list-job` shows the new commit with `List_Job.spk` and `Archives.xml`.

**Case A:** identical, but the push lands on `master`.

### 5.3 Open the merge/pull request (2 min)

1. **GitLab:** merge request, source `feature/list-job` (Case A: `master`) → target `main`.
   **GitHub:** pull request, base `main` ← compare `feature/list-job` (Case A: `master`).
2. Add a description and a reviewer.
3. Jenkins starts a build for the MR/PR (webhook); the MR/PR shows the pipeline status as **running**.

### 5.4 Watch the build and inspect the evidence (4 min)

1. Open the build (classic UI **Stage View**, or Blue Ocean if installed).
2. **Smoke Test** → console shows `SAS return code: 0`.
3. **Mode A:** **DI Job Test** and **Verify Evidence** green → *Verified N passing unit tests for TEST revision <sha>*; the build page shows **Test Result** with the JUnit counts; **Build Artifacts** contain logs, JUnit XML and `job-evidence.json`.
   **Mode B:** **DI Job Test** red with *Missing ci/run_di_job_tests.ps1*.
4. Back in the MR/PR: the status from Jenkins is shown; with a red status, the merge is blocked.

**Say (Mode B):** "Red is correct. Without an adapter that really imports, deploys and runs the job in TEST, there is no proof — so the gate stays closed."

### 5.5 Optional: a failing test blocks the merge (5 min)

1. On `feature/list-job`, edit `tests/smoke_test.sas` in the Git host web UI: `%if &nobs ne 11 %then %do;` → commit.
2. Jenkins builds the new commit; **Smoke Test** fails with an `ERROR: Smoke test failed…` line and a non-zero return code (`%abort return 12`).
3. The MR/PR shows the failed pipeline; merge blocked.
4. Revert to `ne 10` → green again.

> Editing on the Git host makes the plug-in checkout fall behind `feature/list-job`. Refresh/re-initialize the plug-in on that branch (after safeguarding local work) before the next archive — or use a separate demo branch.

### 5.6 Review and merge (1 min)

1. Reviewer approves; merge with a **merge commit**.
2. Jenkins builds `main`; the **Promote** stage waits for input — show it, then **Abort** for the demo.
3. Case B: delete `feature/list-job`. Case A: **keep** `master`.

**Close with:** "Versioned job, automated SAS tests in TEST, kept evidence, required review. Demo 10b does the same with a runner instead of a Jenkins server."

---

## Part 6 — Merge gate on the Git host

Jenkins reports the build status; the **Git host** enforces it.

| | GitLab | GitHub |
|---|---|---|
| Protect `main` | **Settings > Repository > Protected branches**: push *No one*, merge *Maintainers* | **Settings > Branches / Rules**: require a pull request |
| Require the pipeline | **Settings > Merge requests**: *Pipelines must succeed* | Required status check from Jenkins (name as reported by the Branch Source plug-in, e.g. `continuous-integration/jenkins/pr-merge`) |
| Approvals | Approval rules (tier-dependent) | ≥1 required approval |
| Protect pipeline files | `CODEOWNERS` on `jenkins/`, `ci/`, `tests/` | `CODEOWNERS` on `jenkins/`, `ci/`, `tests/` |

> A required status only appears in GitHub's list after Jenkins has reported it once. Run one build first, then select it.

---

## Part 7 — Troubleshooting

| Problem | Likely cause | Fix |
|---|---|---|
| DI Studio push fails with authentication error | Wrong token or scope | GitLab: `read_repository` + `write_repository`; GitHub: Contents read/write. Test with `git ls-remote <url>` on the DI Studio machine |
| SSL error to self-managed GitLab | Internal CA not trusted by Git | `git config --global http.sslCAInfo "C:\certs\internal-ca.crt"` |
| Plug-in push rejected (non-fast-forward) | Plug-in checkout behind the remote branch | Refresh/re-initialize on the configured branch; reconcile in a separate clone |
| MR/PR: "There isn't anything to compare" | Branches with unrelated histories | Setup guide, *Avoid unrelated histories* |
| Agent offline / cannot connect | Firewall, wrong URL or secret | Use **WebSocket** over the HTTP(S) port; check the `-url` and secret on the node page |
| Build waits for `sas94` | Node label differs or agent offline | Check node labels and status |
| `sas.exe` not found | Path differs | Correct `SAS_EXE` in the Jenkinsfile; run the command manually on the agent |
| SAS return code 2, empty or missing log | SAS cannot start under the agent account | Run the same command as that account; check license and config access |
| Tests fail but build is yellow, not red | `junit` marks UNSTABLE only | Keep the **Verify Evidence** stage; it fails the build |
| Webhook not triggering | Git host cannot reach Jenkins, or wrong URL/secret | Check the webhook delivery log: timeout → network; 403/404 → URL or token; fallback: periodic scan |
| Status not shown in MR/PR | Plain Pipeline job instead of Multibranch, or missing Branch Source plug-in | Use a Multibranch Pipeline with GitLab/GitHub Branch Source |

---

## Mapping to Demo 10b

| Concept | Demo 10 (Jenkins) | Demo 10b (GitHub Actions) | GitLab variant |
|---|---|---|---|
| Pipeline file | `jenkins/Jenkinsfile` | `.github/workflows/ci.yml` | `.gitlab-ci.yml` |
| Runs on SAS machine | Agent `sas94-win` (inbound) | Self-hosted runner, label `sas94` | GitLab Runner, tag `sas94` |
| Trigger | Webhook → Multibranch scan | `push` / `pull_request` | Branch / MR pipeline |
| Commit in evidence | `GIT_COMMIT` | `GITHUB_SHA` | `CI_COMMIT_SHA` |
| Test results | `junit` step + archived artifacts | Artifacts | `artifacts:reports:junit` in MR |
| Gate | Status reported to Git host | Required status check | Pipelines must succeed |

---

## Resources

- [DevOps Applied to SAS 9: SAS Code, GitLab and Jenkins](https://communities.sas.com/t5/SAS-Communities-Library/DevOps-Applied-to-SAS-9-SAS-Code-GitLab-and-Jenkins/ta-p/676039)
- [DevOps Applied to SAS 9: SAS DI jobs, the Git Plug-in, GitLab and Jenkins](https://communities.sas.com/t5/SAS-Communities-Library/DevOps-Applied-to-SAS-9-SAS-DI-jobs-the-Git-Plug-in-GitLab-and/ta-p/677993)
- [SAS DI Developers Unite: The new Git plug-in in Data Integration Studio](https://communities.sas.com/t5/SAS-Communities-Library/SAS-DI-Developers-Unite-The-new-GIT-plug-in-in-Data-Integration/ta-p/549202)
- Jenkins: [Pipeline syntax](https://www.jenkins.io/doc/book/pipeline/syntax/) · [Managing nodes](https://www.jenkins.io/doc/book/managing/nodes/) · [JUnit plug-in](https://plugins.jenkins.io/junit/)
- [GitLab Branch Source plug-in](https://plugins.jenkins.io/gitlab-branch-source/) · [GitHub Branch Source plug-in](https://plugins.jenkins.io/github-branch-source/)
- SASUnit: [https://github.com/HMS-Analytical-Software/SASUnit](https://github.com/HMS-Analytical-Software/SASUnit)

---
*SAS QMM ETL & BI Testing Workshop — Demo 10*
