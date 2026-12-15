# Demo 10 — DI Studio Git Plug-in & Jenkins CI Workflow

> 📦 **Repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing
## Connecting SAS DI Studio 4.x to GitLab and Jenkins

**SAS 9.4 | DI Studio 4.x | GitLab | Jenkins**

---

## Part 1 — Prerequisites & Environment

Before starting, confirm that every item below is in place. The demo will not run if any prerequisite is missing.

| Prerequisite | How to verify |
|---|---|
| SAS 9.4 installed on the SAS server | `sas -version` from a cmd prompt |
| DI Studio 4.x client installed | Open DI Studio; check **Help > About** |
| Git client on the SAS server | `git --version` → must return 2.x or higher |
| GitLab repository created | Browse to `http://gitlab.demo.sas.com/sas-workshop/qmm-testing.git` |
| Jenkins server reachable from the SAS server | `http://<jenkins-server>:8080` loads in a browser |
| Jenkins SAS batch agent configured | Jenkins **Manage Nodes** shows the agent as online |
| PowerShell 5.1+ on the Jenkins agent | `$PSVersionTable.PSVersion` from a PS prompt |
| Windows OS on SAS Server | The DI Studio Git plug-in GUI requires the SAS server to run on Windows. Remote Linux/AWS SAS servers are not supported. Use command-line Git + Jenkins on Linux instead. |

> **Note:** The Git client must be on the `PATH` of the user account that runs DI Studio on the SAS server. Run `git --version` as that user (or in the same session) to confirm it resolves.

---

## Part 2 — Configure the DI Studio Git Plug-in

> ⚠️ **Windows Only:** The DI Studio Git plug-in GUI works only when the SAS Application Server runs on Windows. If your SAS server runs on Linux or AWS, the Git menu will not appear in DI Studio preferences. In that case, use manual XML export combined with command-line Git and a Jenkins webhook instead.

### 2.1 Open the Git Plug-in Settings

1. Launch **DI Studio 4.x** and connect to your SAS Metadata Server.
2. From the menu bar choose **Tools > Options**.
3. In the left tree, expand **SAS DI Studio** and select **Git Plug-in**.

> **Tip:** If the **Git Plug-in** node does not appear, the plug-in has not been deployed to your SAS Application Server. Ask your SAS administrator to run the DI Studio 4.x plug-in installer and restart the metadata server.

### 2.2 Configure Repository Settings

4. Set **Local repository path** to:
   ```
   D:\Workshop\sas_qmm_etl_bi_testing\di_jobs
   ```
   This is the folder where DI Studio exports job XML files before committing. The folder must exist; create it if needed:
   ```bat
   mkdir D:\Workshop\sas_qmm_etl_bi_testing\di_jobs
   ```

5. Set **Remote URL** to:
   ```
   http://gitlab.demo.sas.com/sas-workshop/qmm-testing.git
   ```

6. Set **Username** to your GitLab username (e.g., `sas-etl-dev`).

7. Set **Personal Access Token (PAT)** — obtain a PAT from GitLab:
   - Log in to GitLab → **User menu (top-right) > Preferences > Access Tokens**.
   - Name the token (e.g., `di-studio-plugin`), set an expiry date, and tick the scopes **read_repository** and **write_repository**.
   - Click **Create personal access token** and copy the value immediately (GitLab shows it only once).
   - Paste the token into the DI Studio **Personal Access Token** field.

   > **Note:** DI Studio stores credentials in the SAS metadata server keystore (an encrypted store backed by the SAS proprietary security layer). Never save PATs in plain-text files, scripts, or Notepad documents.

8. Set **Branch** to `develop`. Day-to-day job work goes on `develop`; promote to `main` only via a GitLab merge request (see Part 4, step 9).

9. Click **Test Connection**. A green tick confirms DI Studio can reach the GitLab repository with the supplied credentials. A red cross means one of: wrong URL, PAT scope too narrow, firewall blocking port 80/443, or SSL certificate not trusted — see the troubleshooting table in Part 7.

10. Click **OK** to save.

> **Tip:** If your GitLab server uses HTTPS with a self-signed or internal CA certificate, run the following on the SAS server before testing the connection:
> ```bat
> git config --global http.sslCAInfo "d:\certs\internal-ca.crt"
> ```

---

## Part 3 — Project Repository Structure

### 3.1 Recommended Directory Tree

Maintain this layout inside `D:\Workshop\sas_qmm_etl_bi_testing\di_jobs` (the local Git repository). The same structure is shown in the Module 10 slide deck.

```
D:\Workshop\sas_qmm_etl_bi_testing\di_jobs\
├── src\
│   ├── sas\                   # Hand-written SAS programs
│   │   ├── macros\
│   │   └── utilities\
│   └── di_jobs\               # DI Studio-exported XML job definitions
│       ├── ETL_Load_Sales_Facts.xml
│       └── ETL_Load_Customer_Dim.xml
├── tests\
│   ├── unit\                  # Unit test SAS programs (one per DI job)
│   │   └── run_all_unit_tests.sas
│   ├── integration\           # Multi-job sequence tests
│   │   └── run_all_integration_tests.sas
│   ├── dq\                    # Data quality check programs
│   │   └── run_dq_checks.sas
│   └── recon\                 # Source-to-target reconciliation programs
│       └── run_reconciliation.sas
├── jenkins\
│   └── Jenkinsfile            # Declarative pipeline definition
├── deploy\
│   └── deploy_to_dw.sas       # Production deployment script (main branch only)
├── test-results\
│   ├── unit\                  # JUnit XML output written by %assert_finish
│   ├── integration\
│   ├── dq\
│   └── recon\
└── .gitignore
```

> **Note:** The `test-results\` folder is committed to the repository so Jenkins can always find a path to publish, but the XML files inside it are written at runtime and should be listed in `.gitignore` as transient artefacts. The folder itself is kept by adding a `.gitkeep` file in each subdirectory.

### 3.2 `.gitignore` Content

Create `D:\Workshop\sas_qmm_etl_bi_testing\di_jobs\.gitignore` with the following content to exclude SAS work files, logs, and other transient output:

```gitignore
# SAS log and list files
*.log
*.lst

# SAS work library spill files
*.sas7bdat
*.sas7bndx
*.sas7butl
*.sas7bcat

# SAS work and utility directories
WORK/
SASUSER/

# SAS format catalogues written locally
*.sas7bcat

# Compiled SAS macros
*.sas7bmac

# Windows thumbnail cache
Thumbs.db
desktop.ini

# Runtime test-result XML (kept as .gitkeep placeholders only)
test-results/**/*.xml
!test-results/**/.gitkeep

# Editor and IDE metadata
.vscode/
*.bak
*.tmp
```

---

## Part 4 — Exporting and Committing a DI Job

The following steps commit the DI job `ETL_Load_Sales_Facts` from DI Studio to GitLab.

1. In DI Studio, open the **Navigator** pane (**View > Navigator**) and locate the job `ETL_Load_Sales_Facts` under its metadata folder.

2. Right-click `ETL_Load_Sales_Facts` → **Git > Export to Local Repository**. DI Studio serialises the full job definition to:
   ```
   D:\Workshop\sas_qmm_etl_bi_testing\di_jobs\src\di_jobs\ETL_Load_Sales_Facts.xml
   ```
   The XML contains all mappings, transformations, loop settings, and metadata references for the job.

   > **Note:** If the **Git** submenu is missing from the right-click context menu, the Git plug-in is not activated for the current session. Re-open DI Studio after completing Part 2.

3. Open the Git status panel: **View > Git Status** (or the **Git** tab in the DI Studio toolbar, depending on your plug-in version).

4. Review the diff for `ETL_Load_Sales_Facts.xml`. Confirm that only the expected transformations have changed. Large, unexpected diffs (e.g., every job definition changing) usually indicate a metadata server timestamp issue, not real code changes.

5. Stage the file by ticking the checkbox next to `src/di_jobs/ETL_Load_Sales_Facts.xml` in the Git Status panel.

6. In the **Commit message** field, write a descriptive message following the conventional-commits format:
   ```
   feat: add null-check on CUSTOMER_ID in ETL_Load_Sales_Facts
   ```

7. Click **Commit**. This records the change in the local Git repository at `D:\Workshop\sas_qmm_etl_bi_testing\di_jobs`.

8. Click **Push**. DI Studio pushes the commit to `origin/develop` on GitLab.

   > **Tip:** If the push is rejected with "non-fast-forward", someone else pushed to `develop` since your last pull. Click **Pull** (or run `git pull --rebase` in a command prompt inside `D:\Workshop\sas_qmm_etl_bi_testing\di_jobs`), resolve any conflicts, then push again.

9. In GitLab, navigate to the repository and open a **Merge Request** from `develop` into `main`. Completing the merge request triggers the Jenkins CI pipeline via webhook (configured in Part 6). It also gives a peer reviewer the chance to inspect the XML diff before the change reaches `main`.

---

## Part 5 — SAS Batch Execution Pattern

### 5.1 Windows Batch Command

Jenkins invokes SAS in batch mode using the following command. Run it manually first to confirm it works before wiring it into the pipeline.

```bat
"D:\Program Files\SASHome\SASFoundation\9.4\sas.exe" ^
  -sysin D:\Workshop\sas_qmm_etl_bi_testing\tests\unit\run_all_unit_tests.sas ^
  -log   D:\Workshop\sas_qmm_etl_bi_testing\logs\unit_tests.log ^
  -config d:\SAS\Config\Lev1\SASApp\sasv9.cfg ^
  -metaserver sasbap.demo.sas.com ^
  -metaport 8561 ^
  -metaprotocol bridge ^
  -noovp -nosplash
```

**Flag reference:**

| Flag | Purpose |
|---|---|
| `-sysin` | Path to the SAS program to execute |
| `-log` | Path where SAS writes the execution log |
| `-config` | Path to the `sasv9.cfg` configuration file for this SAS environment |
| `-metaserver` | Hostname of the SAS Metadata Server (required for DI jobs that read metadata) |
| `-metaport` | Metadata Server port (default 8561) |
| `-metaprotocol bridge` | Connection protocol; use `bridge` for SAS 9.4 |
| `-noovp` | Suppresses overprint characters in the log (makes log parsing cleaner) |
| `-nosplash` | Suppresses the SAS startup splash window |

> **Note:** SAS batch exits with code 0 even when the program contains `ERROR:` lines. Exit code 0 means only that SAS started and finished; it does not mean the program succeeded. Always parse the log file for `ERROR:` and `TEST .* FAIL` patterns.

### 5.2 PowerShell Log-Parsing Command

After every SAS batch invocation, run the following PowerShell snippet to detect failures. This snippet is used verbatim inside the Jenkinsfile.

```powershell
$logFile = 'D:\Workshop\sas_qmm_etl_bi_testing\logs\unit_tests.log'
$errors  = Select-String -Path $logFile -Pattern 'ERROR:|TEST .* FAIL'
if ($errors.Count -gt 0) {
    Write-Host "SAS test failures detected:"
    $errors | ForEach-Object { Write-Host $_.Line }
    exit 1
}
Write-Host "All SAS tests passed."
```

The `-Pattern` argument is a regex that catches both runtime SAS errors (`ERROR:`) and test-harness failure lines (`TEST IT01 FAIL`, etc.). The `exit 1` causes the Jenkins step to fail, which stops the pipeline and marks the build red.

> **Tip:** Redirect the PowerShell exit code back to Jenkins by ensuring the pipeline stage uses a `powershell` step (not `bat`). A `powershell` step propagates `exit 1` as a non-zero exit code that Jenkins recognises as a failure.

---

## Part 6 — Jenkins Webhook Configuration

### 6.1 Configure the Webhook in GitLab

1. In GitLab, go to your repository (`sas-workshop/qmm-testing`) → **Settings > Webhooks**.

2. Set **URL** to:
   ```
   http://<jenkins-server>:8080/project/sas-qmm-cicd
   ```
   Replace `<jenkins-server>` with the hostname or IP of your Jenkins server and `sas-qmm-cicd` with the exact name of the Jenkins pipeline job.

3. Tick the following trigger events:
   - **Push events** — fires when a branch is pushed (covers direct commits to `develop`).
   - **Merge request events** — fires when a merge request is opened, updated, or merged (covers the `develop → main` merge).

4. In the **Secret token** field, paste the secret token that is configured in the Jenkins GitLab Plugin (see step 6 below).

5. Click **Add webhook**, then click **Test > Push events**. GitLab sends a test payload to Jenkins. A `200 OK` response in the GitLab webhook log means Jenkins received and accepted the trigger.

   > **Note:** If GitLab returns a timeout or connection error, the Jenkins server is not reachable from the GitLab server. Check the firewall rules between your GitLab host and Jenkins host on port 8080 (or whichever port Jenkins is configured on).

### 6.2 Configure the GitLab Plugin in Jenkins

6. In Jenkins, navigate to the `sas-qmm-cicd` pipeline job → **Configure**.

7. Under **Build Triggers**, tick **Build when a change is pushed to GitLab**. This option is provided by the [GitLab Plugin](https://plugins.jenkins.io/gitlab-plugin/).

8. Click **Advanced** next to that trigger to reveal the **Secret token** field. Click **Generate** and copy the value. Paste this token into the GitLab webhook **Secret token** field (Part 6.1, step 4).

9. Click **Save**.

   > **Note:** The GitLab Plugin must already be installed in Jenkins (**Manage Jenkins > Plugin Manager > Installed**). If the trigger option does not appear, install the plugin and restart Jenkins.

---

## Part 7 — End-to-End Walkthrough

### 7.1 Full Flow Narrative

The sequence below describes one complete development cycle from code change to deployed result.

1. **Developer saves a DI job.** The developer modifies the `ETL_Load_Sales_Facts` job in DI Studio (adds a null-check transformation on `CUSTOMER_ID`).

2. **Export XML.** The developer right-clicks the job → **Git > Export to Local Repository**. DI Studio writes the updated `ETL_Load_Sales_Facts.xml` to `D:\Workshop\sas_qmm_etl_bi_testing\di_jobs\src\di_jobs\`.

3. **Commit.** The developer stages the file, writes the commit message (`feat: add null-check on CUSTOMER_ID`), and clicks **Commit**.

4. **Push.** The developer clicks **Push**. The commit lands on `origin/develop` in GitLab. The push event fires the GitLab webhook.

5. **Webhook fires.** GitLab sends a POST to `http://<jenkins-server>:8080/project/sas-qmm-cicd`. Jenkins receives the payload and queues a new build of `sas-qmm-cicd`.

6. **Stage 1 — Checkout.** Jenkins pulls the latest `develop` branch into the Jenkins agent workspace at `D:\Workshop\sas_qmm_etl_bi_testing`.

7. **Stage 2 — SAS Syntax Check.** Jenkins discovers all `.sas` files under `D:\Workshop\sas_qmm_etl_bi_testing\src`, runs each through `sas.exe -syntaxcheck`, and parses the resulting logs for `ERROR:`. Any syntax error fails the build here, before any test runs.

8. **Stage 3 — Unit Tests.** Jenkins runs `run_all_unit_tests.sas` in SAS batch mode. The `%assert_finish` macro writes JUnit XML to `D:\Workshop\sas_qmm_etl_bi_testing\test-results\unit\`. Jenkins parses the SAS log and publishes the JUnit XML. Test results appear in the Jenkins build page.

9. **Stage 4 — Integration Tests.** The same pattern runs `run_all_integration_tests.sas`, covering multi-job sequences and cross-system data flows.

10. **Stage 5 — DQ Checks.** `run_dq_checks.sas` runs all data-quality assertions (completeness, accuracy, uniqueness). The DQ audit CSV is parsed for `FAIL` rows.

11. **Stage 6 — Reconciliation.** `run_reconciliation.sas` compares source and target row counts and financial totals. The reconciliation audit CSV is parsed for `FAIL` rows.

12. **If all stages pass:** The developer opens a **Merge Request** in GitLab from `develop` to `main`. After peer review and approval, the merge completes.

13. **Stage 7 — Deploy to DW (main branch only).** The merge to `main` fires another webhook trigger. Jenkins detects `branch == main`, runs `deploy_to_dw.sas`, and parses its log. A clean log means the new DI job logic is deployed to the data warehouse.

14. **Stage 8 — Archive & Report.** All logs are archived to Jenkins. JUnit XML is re-published for a consolidated test-results view. An email is sent to the committer and any culprit addresses. Results are visible in **Jenkins Blue Ocean** (graphical pipeline view) or the classic UI build page.

### 7.2 Troubleshooting

| Problem | Likely Cause | Fix |
|---|---|---|
| DI Studio Git plug-in cannot connect to GitLab | PAT scope too narrow, firewall blocking port 80/443, or GitLab SSL certificate not trusted by the SAS server JVM | Verify PAT has `read_repository` and `write_repository` scope. Test with `git ls-remote <url>` from a cmd prompt on the SAS server. If SSL fails, add the CA cert with `git config --global http.sslCAInfo`. |
| SAS batch exits with code 0 but Jenkins marks the build green despite `ERROR:` in the log | SAS exit code is unreliable for detecting program errors; it only reflects whether SAS itself started and finished | Always use the PowerShell log-parsing step (Part 5.2) after every `bat` SAS invocation. Never rely on exit code alone. |
| Jenkins cannot find `sas.exe` | The PATH on the Jenkins agent does not include the SAS installation directory | Use the full absolute path `D:\Program Files\SASHome\SASFoundation\9.4\sas.exe` in the Jenkinsfile `environment` block. Verify by running the command manually on the Jenkins agent node. |
| JUnit XML not published in Jenkins (test results panel shows "No results") | The `test-results/**/*.xml` glob does not match the actual output path, or `%assert_finish` never ran | Confirm that `%assert_finish` is called at the end of your SAS test program. Run the test SAS file manually and verify the XML file exists at the expected path before the Jenkins publish step fires. |
| Webhook not triggering Jenkins after a push to GitLab | GitLab cannot reach the Jenkins server over the network, or the secret token does not match | In GitLab, open **Settings > Webhooks**, find your webhook, and click **Edit** to view the recent delivery log. A `Connection refused` or timeout error means a network or firewall issue. A `403` means the secret token in GitLab and Jenkins do not match — regenerate and re-paste. |
| Git plug-in not available on Linux/AWS | Git menu missing in DI Studio preferences — plug-in only supported on Windows SAS Application Server | Use manual XML export + command-line Git. Trigger Jenkins via GitLab webhook. |

---

*SAS QMM ETL & BI Testing Workshop — Demo 10*
