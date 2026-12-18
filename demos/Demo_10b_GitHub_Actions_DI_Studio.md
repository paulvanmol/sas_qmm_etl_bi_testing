# Demo 10b — DI Studio Git Plug-in & GitHub Actions Self-Hosted Runner

📦 **Repository:** [https://github.com/paulvanmol/sas_qmm_etl_bi_testing](https://github.com/paulvanmol/sas_qmm_etl_bi_testing)

**SAS 9.4 | DI Studio 4.9x | GitHub | GitHub Actions self-hosted Windows runner**
**Alternative to:** [Demo 10 — Jenkins](Demo_10_Git_DI_Studio_Workflow.md) · **Slides:** Module 10, Path G (G1–G4) · **GitLab variant:** [Part 8](#part-8--gitlab-variant)

> **Status:** this demo follows the GitHub Actions documentation and the workshop setup guide, but has not yet been validated end-to-end on the workshop image. Run the [dry-run checklist](#part-0--dry-run-checklist-day-before) before each delivery.

**Duration:** 15 minutes live (+ optional 5 minutes for the failing-test scenario)

## Storyline

> "A developer changes a DI job. The change is versioned from DI Studio, tested automatically on a SAS TEST machine, and can only reach `main` when the tests pass and a colleague approves — without a Jenkins server."

| Step | What the audience sees | TMAP link (Module 10 Section A) |
|---|---|---|
| 1 | Runner online on the SAS machine | Infrastructure, Tooling |
| 2 | Archive a DI job from DI Studio to a feature branch | Configuration management |
| 3 | Pull request → pipeline starts automatically | Reviewing (pull request), Test Automation |
| 4 | SAS smoke test + DI job test with logs and evidence | Test Execution, Investigate & Assess Outcome |
| 5 | Failing test blocks the merge | Quality gate, Anomaly Management |
| 6 | Fix, green check, review, merge | Continuous Improvement |

---

## Part 0 — Dry-run checklist (day before)

Complete [`setup_githubrunner.md`](../setup_githubrunner.md) first. Then verify:

| # | Check | How to verify |
|---|---|---|
| 1 | Participant/demo repository `diftgit` is **private**, contains `Archives.xml`, `tests/smoke_test.sas`, `.github/workflows/ci.yml` on `main` (Case B) or `master` (Case A) | GitHub web UI |
| 2 | Runner is **Idle** with labels `self-hosted, windows, sas94` | **Settings > Actions > Runners** |
| 3 | Service `actions.runner.*` running under an account that can start SAS | `services.msc` |
| 4 | SAS starts in batch as that account | Run the smoke test manually: `"C:\Program Files\SASHome\SASFoundation\9.4\sas.exe" -sysin tests\smoke_test.sas -log smoke.log -nosplash` |
| 5 | Branch `feature/list-job` exists on GitHub, created **from** `main` (Case B) | Branch dropdown |
| 6 | DI Studio Git plug-in initialized on the right branch | `git -C C:\temp\diftgit branch --show-current` |
| 7 | `main` is protected: PR required, 1 approval, required checks `smoke-test` (and `di-job-test` if the adapter is installed) | **Settings > Branches / Rules** |
| 8 | A second GitHub account (or co-presenter) can approve the PR | Repository collaborators |
| 9 | Job `List_Job` with a **User Written** node exists in DI Studio | DI Studio Folders |
| 10 | Browser tabs open: repository, **Actions**, **Pull requests**, **Settings > Branches** | — |

**Decide which DI job test mode you show:**

| Mode | When | What the audience sees |
|---|---|---|
| **A — Adapter installed** | `ci/run_di_job_tests.ps1` works against your TEST environment ([Appendix](#appendix--ci-adapter-skeleton)) | `di-job-test` goes green with JUnit XML and evidence |
| **B — Fail-closed** | No TEST adapter yet | `smoke-test` green, `di-job-test` red with *Missing ci/run_di_job_tests.ps1* — use it as a teaching point: **no evidence, no merge** |

For Mode B, make only `smoke-test` a required check, or the demo PR cannot be merged.

---

## Part 1 — Show the runner (1 min)

1. GitHub: **Settings > Actions > Runners** → runner is **Idle**, labels `self-hosted`, `windows`, `sas94`.
2. On the SAS machine: `services.msc` → `actions.runner.<user>-diftgit.<name>` is **Running**.

**Say:** "This is the equivalent of a Jenkins agent, but it connects out to GitHub over HTTPS. No Jenkins controller, no inbound firewall rule, no webhook."

---

## Part 2 — Show the pipeline definition (2 min)

Open `.github/workflows/ci.yml` in GitHub.

**Point out:**

- `on: push` (feature branches, `master`, `main`) and `pull_request` to `main`.
- `runs-on: [self-hosted, windows, sas94]` → only our SAS machine runs these jobs.
- `smoke-test`: `Start-Process -Wait -PassThru` waits for `sas.exe` and reads its return code; non-zero → fail.
- `di-job-test`: `needs: smoke-test`, `environment: sas-test`, calls the TEST adapter, then **verifies** `job-evidence.json` and the JUnit XML.
- `if: always()` on the upload steps → logs are kept even when tests fail.

**Say:** "Same stages as the Jenkinsfile in Demo 10 — the SAS commands do not change, only the wrapper."

---

## Part 3 — Change and archive a DI job (3 min)

**Case B (DI Studio 4.906 / 4.910, recommended):**

1. DI Studio **Tools > Options > Git Plug-in**: show **Branch** = `feature/list-job`.
2. Open `List_Job`, User Written node, **Code** tab — change the comment:

   ```sas
   proc setinit; /*version C - demo 10b*/; quit;
   ```

3. Save the job. In **Folders**, right-click `List_Job` → **Archive as SAS Package**.
4. Name: `List_Job`; comment: `feat: version C for demo 10b` → **OK**.
5. GitHub: switch to branch `feature/list-job` → the new commit and updated `List_Job.spk` / `Archives.xml` are there.

**Case A (legacy plug-in, `master` only):** identical, but the push lands on `master`; the PR in Part 4 is **base `main` ← compare `master`**.

**Say:** "The plug-in versions the job. It does not test or deploy it — that is the pipeline's job."

---

## Part 4 — Open the pull request (2 min)

1. GitHub shows **Compare & pull request** for `feature/list-job` → select it (or **Pull requests > New**: base `main`, compare `feature/list-job`).
2. Title: `List_Job version C`. Description: which job changed and why. Add a reviewer.
3. **Create pull request**.
4. Scroll to the checks: `CI / smoke-test` starts, then `CI / di-job-test`.

**Say:** "The pull request is TMAP's informal review — and the pipeline adds an automated quality gate to it."

> **Note:** a push to `feature/**` also triggers a run. Show the run listed under the PR; that is the check branch protection uses.

---

## Part 5 — Watch the run and inspect the evidence (3 min)

1. Click **Details** on `smoke-test` → step **Run SAS smoke test** → `SAS return code: 0`.
2. Open the run summary → **Artifacts**: `sas-smoke-logs` (`smoke_test.log`, `smoke_test.lst`).
3. **Mode A:** `di-job-test` → *Verified N passing unit tests for TEST revision <sha>*; artifact `di-job-test-evidence` with JUnit XML, job logs and `job-evidence.json`.
   **Mode B:** `di-job-test` fails with *Missing ci/run_di_job_tests.ps1*.
4. Back on the PR: with all required checks green and no approval yet, the merge button is still blocked → **review required**.

**Say (Mode B):** "Red is the correct outcome. Without an adapter that really imports, deploys and runs the job in TEST, there is no proof — so the gate stays closed."

---

## Part 6 — Optional: a failing test blocks the merge (5 min)

1. On branch `feature/list-job`, edit `tests/smoke_test.sas` in GitHub to expect the wrong count:

   ```sas
   %if &nobs ne 11 %then %do;
   ```

2. Commit to `feature/list-job` → a new run starts on the PR.
3. `smoke-test` fails: the log shows an `ERROR: Smoke test failed...` line and `%abort return 12` gives a non-zero return code.
4. The PR shows **Some checks were not successful** and **Merging is blocked**.
5. Download `sas-smoke-logs` → show the `ERROR:` line.
6. Revert the line to `ne 10`, commit → green again.

> Editing the test file on GitHub makes the plug-in's local checkout fall behind `feature/list-job`. Before the next **Archive as SAS Package**, refresh/re-initialize the plug-in on that branch (after safeguarding local work) — or do this scenario on a separate demo branch.

**Say:** "This is anomaly management in the pipeline: the failure, the evidence and the fix are all traceable to one PR."

---

## Part 7 — Review and merge (1 min)

1. Reviewer approves the PR.
2. **Merge pull request** → **Create a merge commit**.
3. Case B: delete `feature/list-job`; next change starts from updated `main`.
   Case A: **do not** delete `master`.
4. Show the `push` run on `main` in **Actions**.

**Close with:** "Same quality gate as Jenkins: versioned job, automated SAS tests, kept evidence, required review — with the runner as the only component on the SAS side."

---

## Part 8 — GitLab variant

Use this when the customer runs GitLab (gitlab.com or self-managed). Setup: [`setup_githubrunner.md`, Appendix A](../setup_githubrunner.md#appendix-a-gitlab-cicd-with-a-self-hosted-windows-runner).

| Demo part | GitHub | GitLab |
|---|---|---|
| 1 | **Settings > Actions > Runners** → Idle | **Settings > CI/CD > Runners** → project runner online (green), tags `sas94, windows` |
| 2 | `.github/workflows/ci.yml` | `.gitlab-ci.yml` |
| 3 | Plug-in URL `https://github.com/...` | Plug-in URL `https://gitlab.com/<group>/diftgit.git` (PAT scopes `read_repository`, `write_repository`) |
| 4 | Pull request base `main` ← `feature/list-job` | **Merge request** source `feature/list-job` → target `main` |
| 5 | Checks + artifacts on the run | MR **Pipeline** widget + **Test summary** (from `artifacts:reports:junit`) + job artifacts |
| 6 | "Merging is blocked" | "Merge blocked: pipeline must succeed" |
| 7 | Merge commit | **Merge** (merge commit method) |

---

## Troubleshooting during the demo

| Symptom | Quick fix |
|---|---|
| Run stays **Queued** | Runner offline or labels don't match → restart service `actions.runner.*`; check `runs-on` |
| Plug-in push rejected (non-fast-forward) | Plug-in checkout behind the remote branch → refresh/re-initialize on the configured branch |
| PR shows "There isn't anything to compare" | Branches have unrelated histories → see setup guide, *Avoid unrelated histories* |
| `sas.exe` not found | Correct `SAS_EXE` in `ci.yml` |
| SAS return code 2, empty log | SAS cannot start under the service account → run the command manually as that account |
| Merge allowed despite red check | Check not marked **required** on `main` |

---

## Appendix — CI adapter skeleton

`ci/run_di_job_tests.ps1` is the site-specific part that imports, deploys, runs and tests the DI job in TEST. The skeleton below shows the **shape** the workflow expects. It is **not tested**: `ImportPackage` and `DeployJobs` options, paths, server names and the deployed job location depend on your installation. Confirm options with `ImportPackage -?` and `DeployJobs -?` on the TEST machine, and keep credentials in GitHub **environment secrets** for `sas-test`, passed as environment variables — never in the repository.

```powershell
param(
  [Parameter(Mandatory)][string]$TestEnvironment,
  [Parameter(Mandatory)][string]$ResultsDir
)
$ErrorActionPreference = 'Stop'
if ($TestEnvironment -ne 'TEST') { throw 'This adapter only runs against TEST.' }

# --- Site configuration: adjust and validate for your TEST environment ---
$SasHome     = 'C:\Program Files\SASHome'
$SasExe      = Join-Path $SasHome 'SASFoundation\9.4\sas.exe'
$ImportTool  = Join-Path $SasHome 'SASPlatformObjectFramework\9.4\ImportPackage.exe'
$DeployTool  = Join-Path $SasHome 'SASDataIntegrationStudioServerJARs\4.8\DeployJobs.exe'  # verify path
$MetaHost    = $env:SAS_TEST_META_HOST     # from environment secrets/variables
$MetaPort    = $env:SAS_TEST_META_PORT
$MetaUser    = $env:SAS_TEST_META_USER
$MetaPwd     = $env:SAS_TEST_META_PASSWORD
$JobName     = 'List_Job'
$Package     = 'List_Job.spk'
$TargetFolder= '/Shared Data/CI_TEST'
$DeployDir   = 'D:\SASConfig\Lev1\SASApp\SASEnvironment\SASCode\Jobs'
$BatchServer = 'SASApp - SAS DATA Step Batch Server'
# -------------------------------------------------------------------------

New-Item -ItemType Directory -Force -Path $ResultsDir | Out-Null
$started = (Get-Date).ToUniversalTime().ToString('o')

function Invoke-Step($Name, $Exe, $ArgList) {
  $p = Start-Process -FilePath $Exe -ArgumentList $ArgList -Wait -PassThru -NoNewWindow
  Write-Host "$Name exit code: $($p.ExitCode)"
  if ($p.ExitCode -ne 0) { throw "$Name failed with exit code $($p.ExitCode)" }
  return $p.ExitCode
}

# 1. Import the archived job into TEST metadata (options to verify with -?)
Invoke-Step 'ImportPackage' $ImportTool @(
  '-host', $MetaHost, '-port', $MetaPort, '-user', $MetaUser, '-password', $MetaPwd,
  '-package', $Package, '-target', $TargetFolder, '-preservePaths',
  '-log', (Join-Path $ResultsDir 'import.log')) | Out-Null

# 2. Deploy the job for the batch server (options to verify with -?)
Invoke-Step 'DeployJobs' $DeployTool @(
  '-host', $MetaHost, '-port', $MetaPort, '-user', $MetaUser, '-password', $MetaPwd,
  '-deploytype', 'DEPLOY', '-objects', "$TargetFolder/$JobName",
  '-sourcedir', $DeployDir, '-deploymentdir', $DeployDir,
  '-batchserver', $BatchServer, '-log', (Join-Path $ResultsDir 'deploy.log')) | Out-Null

# 3. Run the deployed job in batch
$jobLog = Join-Path $ResultsDir "$JobName.log"
$rc = Invoke-Step 'Run job' $SasExe @(
  '-sysin', (Join-Path $DeployDir "$JobName.sas"), '-log', $jobLog, '-nosplash', '-nologo', '-icon')

# 4. Unit tests: SAS program that checks job output and writes JUnit XML to $ResultsDir
#    (SASUnit or %assert macros; must %abort with a non-zero return code on failure)
Invoke-Step 'Unit tests' $SasExe @(
  '-sysin', 'tests\unit\run_all_unit_tests.sas',
  '-set', 'RESULTS_DIR', (Resolve-Path $ResultsDir),
  '-log', (Join-Path $ResultsDir 'unit_tests.log'), '-nosplash', '-nologo', '-icon') | Out-Null

# 5. Write evidence only after every step passed
[ordered]@{
  jobName         = $JobName
  testEnvironment = 'TEST'
  revision        = @($env:GITHUB_SHA, $env:CI_COMMIT_SHA, $env:GIT_COMMIT) | Where-Object { $_ } | Select-Object -First 1   # GitHub / GitLab / Jenkins
  status          = 'passed'
  sasExitCode     = $rc
  archivePath     = $Package
  startedUtc      = $started
  completedUtc    = (Get-Date).ToUniversalTime().ToString('o')
} | ConvertTo-Json | Set-Content (Join-Path $ResultsDir 'job-evidence.json') -Encoding UTF8
```

**Note:** the `-password` argument is visible in the process list on the runner machine. If your security policy does not allow that, use the credential mechanism your SAS administrator prescribes for these batch tools.

---
*SAS QMM ETL & BI Testing Workshop — Demo 10b*
