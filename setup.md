# SETUP — SAS QMM ETL & BI Testing Workshop

**GitHub repository:** https://github.com/paulvanmol/sas_qmm_etl_bi_testing

This guide walks a new participant through installing and configuring every component needed to run the workshop demos from scratch. Follow the sections in order.

---

## Prerequisites

| Requirement | Detail |
|---|---|
| SAS 9.4 licensed and installed | Installation path: `D:\Program Files\SASHome` |
| Windows OS | Windows Server 2019 or Windows 10/11 64-bit |
| Administrator rights | Required for software installation and environment variable changes |
| Internet access | Required to download Git, Java, Jenkins, and SASUnit |

---

## Section 1 — Clone the Repository

### 1.1 Install Git for Windows

Download the installer from https://git-scm.com/download/win and run it. For a silent install:

```powershell
# Silent install — accept all defaults
.\Git-2.x.x-64-bit.exe /VERYSILENT /NORESTART
```

Verify the installation:

```powershell
git --version
# Expected: git version 2.x.x.windows.x
```

### 1.2 Clone the Workshop Repository

```powershell
git clone https://github.com/paulvanmol/sas_qmm_etl_bi_testing.git D:\Workshop\sas_qmm_etl_bi_testing
```

### 1.3 Expected Folder Structure After Clone

```
D:\Workshop\sas_qmm_etl_bi_testing\
  slides\         # Module slide decks (Markdown)
  demos\          # Demo SAS programs, Jenkinsfile, workflow guides
  handouts\       # Quick reference cards and lab sheets
  docs\           # Supporting documentation and blog posts
  tests\          # SAS unit, integration, DQ, and reconciliation test programs
  deploy\         # Deployment SAS programs
  jenkins\        # Jenkins helper scripts and pipeline configuration notes
```

> **Note:** `D:\Workshop\sas_qmm_etl_bi_testing` is also used as the Jenkins agent workspace root (see Section 3).

---

## Section 2 — Install Java (Jenkins Prerequisite)

Jenkins LTS requires **JDK 21 or JDK 25**. JDK 17 is no longer supported as of Jenkins 2.463+. Use JDK 25 (or JDK 21 LTS) from Eclipse Temurin.

### 2.1 Download and Install

Download Eclipse Temurin 21 or 25 from https://adoptium.net. Choose the **Windows x64 MSI** installer.

For a silent install:

```powershell
# JDK 21 LTS
msiexec /i OpenJDK21U-jdk_x64_windows_hotspot_21.x.x.msi /quiet `
  ADDLOCAL=FeatureMain,FeatureEnvironment,FeatureJarFileRunWith,FeatureJavaHome

# or JDK 25 (if already downloaded)
msiexec /i OpenJDK25U-jdk_x64_windows_hotspot_25.x.x.msi /quiet `
  ADDLOCAL=FeatureMain,FeatureEnvironment,FeatureJarFileRunWith,FeatureJavaHome
```

### 2.2 Set JAVA_HOME

If the installer did not set it automatically:

```powershell
# PowerShell (run as Administrator) — adjust version number to match your install
$javaHome = "C:\Program Files\Eclipse Adoptium\jdk-21.x.x.x-hotspot"
[System.Environment]::SetEnvironmentVariable("JAVA_HOME", $javaHome, "Machine")
$path = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
[System.Environment]::SetEnvironmentVariable("Path", "$path;$javaHome\bin", "Machine")
```

Or manually: **System Properties → Advanced → Environment Variables → System variables**:
- Add `JAVA_HOME` = `C:\Program Files\Eclipse Adoptium\jdk-21.x.x.x-hotspot`
- Append `%JAVA_HOME%\bin` to `Path`

### 2.3 Verify

```powershell
java -version
# Expected: openjdk version "21.x.x" (or "25.x.x")
```

---

## Section 3 — Install Jenkins

> ⚠️ **Windows Defender note:** The Jenkins `.msi` installer is commonly blocked by Windows Defender on managed machines. Use the **CLI/WAR method** in Section 3.2 instead — it requires no installer, no admin elevation beyond Java, and is not blocked by antivirus.

### 3.1 Option A — MSI Installer (if not blocked)

Download the Windows LTS installer from https://www.jenkins.io/download/ (choose the **Windows** package under **LTS**).

Run the installer. Accept the defaults:
- Install as a Windows service
- Default port: **8080**
- Use the Java installation detected automatically (JDK 21 or 25 from Section 2)

Skip to Section 3.3 if the MSI installs successfully.

---

### 3.2 Option B — CLI/WAR Method (recommended — no MSI, no Defender block)

This runs Jenkins directly from its `.war` file as a Windows service using the Jenkins Windows Service Wrapper (`WinSW`). No MSI installer is involved.

#### Step 1 — Download the Jenkins WAR

```powershell
# Create a folder for Jenkins
New-Item -ItemType Directory -Force -Path "C:\Jenkins"

# Download the latest Jenkins LTS WAR directly
$ltsUrl = "https://get.jenkins.io/war-stable/latest/jenkins.war"
Invoke-WebRequest -Uri $ltsUrl -OutFile "C:\Jenkins\jenkins.war"
```

Verify the download:
```powershell
Get-Item "C:\Jenkins\jenkins.war" | Select-Object Name, Length
# Expected: jenkins.war, ~90MB
```

#### Step 2 — Run Jenkins manually first (verify it works)

```powershell
# Open a PowerShell window and run Jenkins interactively
# This creates the Jenkins home folder and shows the initial admin password
$env:JENKINS_HOME = "C:\Jenkins\home"
& "java" -jar "C:\Jenkins\jenkins.war" --httpPort=8080
```

Wait for the line:
```
Jenkins is fully up and running
```

Open `http://localhost:8080` in a browser. The setup wizard will appear. Note the initial admin password printed in the console output (or find it at `C:\Jenkins\home\secrets\initialAdminPassword`).

Press `Ctrl+C` to stop Jenkins once you have confirmed it starts. Proceed to Step 3 to install it as a service.

#### Step 3 — Install Jenkins as a Windows Service (WinSW)

WinSW wraps any executable as a Windows service without an MSI.

```powershell
# Download WinSW (Windows Service Wrapper)
$winswUrl = "https://github.com/winsw/winsw/releases/latest/download/WinSW-x64.exe"
Invoke-WebRequest -Uri $winswUrl -OutFile "C:\Jenkins\jenkins-service.exe"
```

Create the service configuration file `C:\Jenkins\jenkins-service.xml`:

```powershell
@"
<service>
  <id>Jenkins</id>
  <name>Jenkins</name>
  <description>Jenkins Automation Server (SAS QMM Workshop)</description>
  <executable>java</executable>
  <arguments>-Xmx512m -DJENKINS_HOME=C:\Jenkins\home -jar C:\Jenkins\jenkins.war --httpPort=8080</arguments>
  <logmode>rotate</logmode>
  <logpath>C:\Jenkins\logs</logpath>
</service>
"@ | Set-Content "C:\Jenkins\jenkins-service.xml" -Encoding UTF8
```

Install and start the service:

```powershell
# Run as Administrator
cd C:\Jenkins
.\jenkins-service.exe install
.\jenkins-service.exe start

# Verify the service is running
Get-Service -Name Jenkins | Select-Object Name, Status
# Expected: Jenkins  Running
```

#### Step 4 — Verify Jenkins is running

```powershell
# Check the service
Get-Service -Name Jenkins

# Check port 8080 is listening
Test-NetConnection -ComputerName localhost -Port 8080
# Expected: TcpTestSucceeded : True
```

Open `http://localhost:8080` — the Jenkins dashboard should load.

#### Useful service management commands

```powershell
# Stop Jenkins
.\jenkins-service.exe stop

# Restart Jenkins
.\jenkins-service.exe restart

# Uninstall service (keeps files)
.\jenkins-service.exe uninstall

# View Jenkins logs
Get-Content "C:\Jenkins\logs\jenkins.out.log" -Tail 50
```

---

### 3.3 Initial Setup Wizard

1. Open a browser and navigate to `http://localhost:8080`.
2. Enter the initial admin password from `C:\Jenkins\home\secrets\initialAdminPassword`:
   ```powershell
   Get-Content "C:\Jenkins\home\secrets\initialAdminPassword"
   ```
3. Click **Install suggested plugins**.
4. Additionally install these plugins via **Manage Jenkins → Plugin Manager → Available**:
   - **Git plugin** — SCM integration
   - **GitLab plugin** — webhook triggering from GitLab
   - **JUnit plugin** — publishes JUnit XML test results in the build dashboard
   - **Blue Ocean** (recommended) — visual pipeline and test result view
5. Create an admin user when prompted.

### 3.4 Configure the Jenkins Agent on the SAS Windows Machine

The pipeline must run on the Windows machine that has SAS 9.4 installed.

1. Go to **Manage Jenkins → Nodes → New Node**.
2. Enter:
   - **Node name:** `sasbap-sas94`
   - **Type:** Permanent Agent
3. Configure the node:
   - **Remote root directory:** `D:\Workshop\sas_qmm_etl_bi_testing`
   - **Labels:** `sasbap-sas94`
   - **Launch method:** Launch agent via Java Web Start (or SSH if the network allows it)
4. Save and connect the agent. The agent status should show **Connected** under **Manage Jenkins → Nodes**.

### 3.5 Verify Jenkins

Browse to `http://localhost:8080`. The Jenkins dashboard should load with no errors.

---

## Section 4 — Configure the Jenkins Pipeline

### 4.1 Create the Pipeline Job

1. On the Jenkins dashboard, click **New Item**.
2. Enter name: `SAS-QMM-CI-Pipeline`.
3. Select **Pipeline** and click **OK**.

### 4.2 Pipeline Definition

1. Under **Pipeline**, set **Definition** to **Pipeline script from SCM**.
2. Set **SCM** to **Git**.
3. Enter **Repository URL:** `https://github.com/paulvanmol/sas_qmm_etl_bi_testing.git`
4. Set **Script Path:** `demos/Jenkinsfile_SAS9_CI_Pipeline`
5. Save the job.

### 4.3 Configure GitLab Webhook (Optional)

Triggering the Jenkins pipeline automatically on every GitLab push:

1. In GitLab, open your project and go to **Settings → Integrations → Jenkins CI**.
2. Set **Jenkins URL:** `http://<jenkins-host>:8080`
3. Set **Project name:** `SAS-QMM-CI-Pipeline`
4. Add a secret token and copy it.
5. In Jenkins, go to the pipeline job → **Configure → Build Triggers** → tick **Build when a change is pushed to GitLab** and paste the secret token.

### 4.4 Add Credentials for GitLab Access

1. Go to **Manage Jenkins → Credentials → System → Global credentials → Add Credentials**.
2. Choose **Username with password** (or **Secret text** for a personal access token).
3. Enter your GitLab username/password or personal access token.
4. Set an ID (e.g. `gitlab-credentials`) and reference it in the pipeline's SCM configuration.

---

## Section 5 — Install SASUnit

SASUnit is an open-source SAS 9 unit testing framework licensed under the GNU GPL.
GitHub: https://github.com/HMS-Analytical-Software/SASUnit

### 5.1 Download

Go to the SASUnit GitHub releases page and download the latest release ZIP.

### 5.2 Extract

```powershell
Expand-Archive -Path SASUnit-x.x.x.zip -DestinationPath d:\SASUnit
```

After extraction, the expected structure is:

```
d:\SASUnit\
  sas\     # SASUnit macro library (%initSASUnit, %assertColumns, etc.)
  doc\     # SASUnit documentation
```

### 5.3 Add SASUnit to the SAS Autocall Path

Add the following `OPTIONS` statement in your `sasv9.cfg` file or at the start of each test session:

```sas
options sasautos=('d:\SASUnit\sas' sasautos);
```

To add it permanently, open:

```
d:\SAS\Config\Lev1\SASApp\sasv9.cfg
```

Find the `-set SASAUTOS` line and prepend `d:\SASUnit\sas`:

```
-set SASAUTOS ('d:\SASUnit\sas' '!SASROOT\sasautos')
```

### 5.4 Verify SASUnit

Run the example test suite included in the SASUnit distribution:

```sas
%include 'd:\SASUnit\sas\initSASUnit.sas';
%initSASUnit(i_projectFolder=d:\SASUnit\example);
```

If SASUnit is correctly installed the `%initSASUnit` macro resolves without an `ERROR: Apparent invocation of macro INITSASUNIT not resolved` message.

### 5.5 SASUnit vs Custom Harness

| Feature | Custom `%assert` Harness (Demo_09) | SASUnit |
|---|---|---|
| Installation required | No — macros defined inline | Yes — extract to `d:\SASUnit` |
| JUnit XML output | Yes — written by `%assert` | Yes — built-in |
| Supported assertions | Row count, column value, null check | Full library: columns, datasets, log content, etc. |
| Test suite organisation | Single SAS program | Separate test programs per suite |
| Jenkins integration | Direct — XML consumed by JUnit publisher | Direct — same XML format |
| License | Workshop materials (CC BY 4.0) | GNU GPL |
| Recommended for | Quick in-workshop demos | Production test automation |

---

## Section 6 — Configure SAS DI Studio Git Plug-in

> ⚠️ **Windows Only:** The Git plug-in GUI is not available on Linux/UNIX/AWS SAS servers.

**Prerequisite:** DI Studio 4.904 or later; Git for Windows installed on the SAS Application Server.

### 6.1 Enable the Git Plug-in

1. In DI Studio, open **Tools → Options → Source Control → Git**.
2. Set **Local repository path:** `D:\Workshop\sas_qmm_etl_bi_testing\sas-di-jobs`
3. Set **Git user name** and **email** — these must match your GitLab account.
4. Set the **Remote URL** to your GitLab project URL.

### 6.2 Test the Connection

1. Go to **Tools → Source Control → Status**.
2. DI Studio should show the working tree status (modified files, staged files, etc.) without errors.

### 6.3 Full Workflow Reference

See `demos/Demo_10_Git_DI_Studio_Workflow.md` for the complete step-by-step DI Studio Git workflow, including committing DI job XML, creating merge requests, and triggering the Jenkins pipeline.

---

## Section 7 — Verify the Full Setup

Run every check in order. All expected outputs must match before proceeding to workshop exercises.

| # | Check | Command / Action | Expected Output |
|---|---|---|---|
| 1 | Git installed | `git --version` | `git version 2.x.x` |
| 2 | Repo cloned | `dir D:\Workshop\sas_qmm_etl_bi_testing\demos` | Lists Demo_01 through Demo_10 |
| 3 | Java installed | `java -version` | `openjdk version "21..."` (or `"25..."`) |
| 4 | Jenkins running | Browser: `http://localhost:8080` | Jenkins dashboard loads |
| 5 | Jenkins agent connected | Manage Jenkins → Nodes → `sasbap-sas94` | Status: Connected |
| 6 | SAS batch works | Run the command below | Log file created, no ERROR |
| 7 | SASUnit accessible | Run `options sasautos=...` then `%initSASUnit(...)` | No unresolved macro |
| 8 | Demo_09 runs | Submit `demos/Demo_09_SAS_Unit_Test_Harness.sas` in SAS EG | JUnit XML created in `test-results/` |
| 9 | Pipeline runs | Trigger `SAS-QMM-CI-Pipeline` in Jenkins | All stages green |

**Check 6 — SAS batch command:**

```powershell
"D:\Program Files\SASHome\SASFoundation\9.4\sas.exe" `
  -sysin  "D:\Workshop\sas_qmm_etl_bi_testing\demos\Demo_01_Unit_Test_DI_Studio_Job.sas" `
  -log    "D:\Workshop\sas_qmm_etl_bi_testing\logs\verify_check6.log" `
  -config "d:\SAS\Config\Lev1\SASApp\sasv9.cfg" `
  -nosplash `
  -nologo
```

After it completes, check the log:

```powershell
Select-String -Path "D:\Workshop\sas_qmm_etl_bi_testing\logs\verify_check6.log" -Pattern "^ERROR:"
# Expected: no matches returned
```

---

## Section 8 — Directory Structure Reference

```
D:\Workshop\sas_qmm_etl_bi_testing\                          # Git clone root / Jenkins agent workspace
  slides\
    Module_01_*.md                    # Slide decks for each module (Markdown)
    ...
    Module_10_DevOps_CICD_Pipeline_Test_Automation.md
  demos\
    Demo_01_Unit_Test_DI_Studio_Job.sas       # Unit test: single DI Studio job
    Demo_02_Reconciliation_Framework.sas      # Source-to-target reconciliation
    Demo_03_Data_Quality_Framework.sas        # ISO 25012 DQ dimension checks
    Demo_04_LASR_Validation.sas               # DW vs LASR in-memory comparison
    Demo_05_Aggregation_Validation.sas        # VA aggregation vs source sums
    Demo_06_Performance_Test.sas              # Large dataset timing benchmarks
    Demo_07_Security_RLS_Test.sas             # Row-level security verification
    Demo_08_Test_Runner_Master.sas            # Master runner — all suites
    Demo_09_SAS_Unit_Test_Harness.sas         # %assert framework + JUnit XML
    Demo_10_Git_DI_Studio_Workflow.md         # DI Studio Git plug-in walkthrough
    Jenkinsfile_SAS9_CI_Pipeline              # Declarative Jenkins pipeline (8 stages)
  handouts\
    Quick_Reference_Card.md                   # Command and checklist reference
  docs\
    *.mhtml                                   # Supporting blog posts (offline)
  tests\
    unit\
      run_all_unit_tests.sas                  # Jenkins Stage 3 entry point
    integration\
      run_all_integration_tests.sas           # Jenkins Stage 4 entry point
    dq\
      run_dq_checks.sas                       # Jenkins Stage 5 entry point
    recon\
      run_reconciliation.sas                  # Jenkins Stage 6 entry point
  deploy\
    deploy_to_dw.sas                          # Jenkins Stage 7 — main branch only
  jenkins\
    helper scripts and pipeline notes
  test-results\                               # JUnit XML output (not committed)
  logs\                                       # SAS batch logs (not committed)
  SETUP.md                                    # This file
  README.md                                   # GitHub-ready overview
  00_Workshop_Agenda_and_Overview.md          # Full-day schedule and objectives
```

---

## Section 9 — Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Jenkins can't connect to SAS agent | Agent service not running or firewall blocking the JNLP port (50000) | Start the Jenkins agent service on the SAS machine; open port 50000 in Windows Firewall |
| Jenkins initial admin password not found | WAR install uses a different home path than MSI | Password is at `C:\Jenkins\home\secrets\initialAdminPassword` — run `Get-Content "C:\Jenkins\home\secrets\initialAdminPassword"` |
| SAS batch exits with error but no `ERROR:` in log | SAS wrote to a different log path, or the log was truncated | Check that the `-log` path is writable; run with `-fullstimer` and inspect the last lines of the log |
| SASUnit macros not found (`%initSASUnit` unresolved) | `d:\SASUnit\sas` not on the autocall path | Add `options sasautos=('d:\SASUnit\sas' sasautos);` before calling SASUnit macros |
| DI Studio Git menu missing (Linux/AWS) | Git plug-in GUI is Windows-only | Use the command-line Git workflow on the SAS server instead; the plug-in is not available on Linux or AWS SAS environments |
| Jenkins pipeline can't find `sas.exe` | `SAS_EXE` environment variable path is wrong or SAS is installed in a different location | Verify `D:\Program Files\SASHome\SASFoundation\9.4\sas.exe` exists; update the `SAS_EXE` value in the Jenkinsfile `environment` block |
| JUnit XML not generated | Demo_09 `%assert` macro did not run, or the `test-results\` directory does not exist | Create `D:\Workshop\sas_qmm_etl_bi_testing\test-results\` before running; confirm Demo_09 completed without `ERROR:` lines |
| GitLab webhook not triggering Jenkins | Secret token mismatch, Jenkins URL unreachable from GitLab, or webhook not saved | Re-enter the secret token in both GitLab and Jenkins; test the webhook from GitLab Settings → Integrations → Test |
| SAS metadata connection refused (port 8561) | Metadata server not running or firewall blocking port 8561 | Start the SAS Metadata Server service on `sasbap.demo.sas.com`; confirm port 8561 is open: `Test-NetConnection sasbap.demo.sas.com -Port 8561` |

---

## Environment Quick Reference

| Setting | Value |
|---|---|
| SAS executable | `D:\Program Files\SASHome\SASFoundation\9.4\sas.exe` |
| SAS config file | `d:\SAS\Config\Lev1\SASApp\sasv9.cfg` |
| SAS Application Server | `SASApp` |
| Metadata server | `sasbap.demo.sas.com:8561` |
| Workshop clone path | `D:\Workshop\sas_qmm_etl_bi_testing` |
| SASUnit install path | `d:\SASUnit` |
| Jenkins URL | `http://localhost:8080` |
| Jenkins home | `C:\Jenkins\home` |
| Jenkins WAR | `C:\Jenkins\jenkins.war` |
| Jenkins service wrapper | `C:\Jenkins\jenkins-service.exe` |
| Jenkins agent name | `sasbap-sas94` |

---

## Contributing and Support

If you find a bug in the workshop materials or want to suggest an improvement:

1. Open a **GitHub Issue** at https://github.com/paulvanmol/sas_qmm_etl_bi_testing/issues
2. Or submit a **Pull Request** with your proposed change.

---

*Back to repository: https://github.com/paulvanmol/sas_qmm_etl_bi_testing*
