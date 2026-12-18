# Workshop: Applying DevOps with SAS Data Integration Studio

> Setup and prerequisites guide for the workshop.
> Screenshots are stored in [`images/`](images/) next to this file.

## Two repositories

This workshop uses **two different repositories**. Keep them apart:

| Repository | Purpose | Example URL | Local folder |
|---|---|---|---|
| **Workshop repository** | Course materials and setup scripts (read-only for participants) | `https://github.com/paulvanmol/diftcicd.git` | `D:\workshop\diftcicd` |
| **Your participant repository** | Your own repository, used by the DI Studio Git plug-in and GitHub Actions | `https://github.com/<your-user>/diftgit.git` | `C:\temp\diftgit` |

Replace `<your-user>` with your GitHub user name everywhere in this guide.

> **Module 10 context:** this guide supports Module 10 of the [SAS QMM ETL & BI Testing workshop](https://github.com/paulvanmol/sas_qmm_etl_bi_testing) — slides in [`slides/`](slides/), demos in [`demos/`](demos/). It covers the **GitHub Actions** path; [Appendix A](#appendix-a-gitlab-cicd-with-a-self-hosted-windows-runner) covers **GitLab CI/CD** and [Appendix B](#appendix-b-jenkins-agent-existing-path-j) the **Jenkins** path.

## Contents

- [Tested baseline](#tested-baseline)
- [Prepare the workshop machine](#prepare-the-workshop-machine)
  - [Git for Windows](#git-for-windows)
  - [Clone the workshop repository](#clone-the-workshop-repository)
  - [Remove the CVS and SVN plug-ins with the setup script](#remove-the-cvs-and-svn-plug-ins-with-the-setup-script)
- [Prerequisites for using the Git plug-in](#prerequisites-for-using-the-git-plug-in)
  - [Remove the CVS and SVN plug-ins manually](#remove-the-cvs-and-svn-plug-ins-manually)
  - [Create a GitHub account and repository](#create-a-github-account-and-repository)
  - [Choose the repository branch and workflow](#choose-the-repository-branch-and-workflow)
  - [Create Archives.xml](#create-archivesxml)
  - [Create README.md (optional)](#create-readmemd-optional)
  - [Create a personal access token](#create-a-personal-access-token)
  - [Checkpoint](#checkpoint)
  - [Access to the local repository folder](#access-to-the-local-repository-folder)
  - [Configure the Git plug-in in DI Studio](#configure-the-git-plug-in-in-di-studio)
- [Branching strategies](#branching-strategies)
  - [Case A: master is required by a legacy client](#case-a-master-is-required-by-a-legacy-client)
  - [Case B: M8/M9 feature branches and pull requests](#case-b-m8m9-feature-branches-and-pull-requests)
- [Using Git in SAS DI Studio](#using-git-in-sas-di-studio)
  - [Create a new DI job](#create-a-new-di-job)
  - [Modify a DI job](#modify-a-di-job)
  - [Compare versions](#compare-versions)
  - [Restore a DI job](#restore-a-di-job)
  - [Delete permanently](#delete-permanently)
- [CI with GitHub Actions and a self-hosted Windows runner](#ci-with-github-actions-and-a-self-hosted-windows-runner)
  - [How it fits together](#how-it-fits-together)
  - [Step 1: Register a self-hosted runner](#step-1-register-a-self-hosted-runner)
  - [Step 2: Install the runner as a Windows service](#step-2-install-the-runner-as-a-windows-service)
  - [Step 3: Add a smoke-test SAS program](#step-3-add-a-smoke-test-sas-program)
  - [Step 4: Create the workflow file](#step-4-create-the-workflow-file)
  - [Step 5: Run and review the workflow](#step-5-run-and-review-the-workflow)
  - [Step 6: Gate merging on DI job tests in the test environment](#step-6-gate-merging-on-di-job-tests-in-the-test-environment)
  - [Troubleshooting the runner](#troubleshooting-the-runner)
- [Appendix A: GitLab CI/CD with a self-hosted Windows runner](#appendix-a-gitlab-cicd-with-a-self-hosted-windows-runner)
- [Appendix B: Jenkins agent (existing Path J)](#appendix-b-jenkins-agent-existing-path-j)
- [Further reading](#further-reading)

---

## Tested baseline

- **Platform:** SAS 9.4M7 or later on Windows.
- **DI Studio:** Git plug-in introduced in 4.904. This guide has two paths: legacy installations where the plug-in is limited to `master`, and **DI Studio 4.906 (SAS 9.4M8) / 4.910 (SAS 9.4M9)**, whose Git plug-in configuration includes a **Branch** field. The branching path below assumes this field is present; verify the selected branch after initialization and a test push.
- **Runner/test environment:** the Windows runner must have SAS 9.4 and access to an isolated **TEST** environment; running SAS on a developer machine does not by itself prove a DI job was imported, executed and tested in TEST.
- **Git:** Git for Windows, installed on the same machine as DI Studio.
- **Hosting:** a repository on github.com, accessed over **HTTPS**.

---

## Prepare the workshop machine

### Git for Windows

By default, Git is installed on Linux and macOS as a command-line tool, but Microsoft Windows does not include a Git command. Download the official build from <https://git-scm.com/download/win> and install it with the default options.

> Note: this is the *Git for Windows* project, which is separate from Git itself. For more information, see <https://gitforwindows.org>.

![Git for Windows](images/img12.png)

DI Studio needs `git.exe` for the Git plug-in. The default location is `C:\Program Files\Git\bin\git.exe`.

### Clone the workshop repository

Clone the **workshop repository** into `D:\workshop`:

```bat
cd /d D:\workshop
git clone https://github.com/paulvanmol/diftcicd.git
```

This repository holds the course materials and setup scripts. You do **not** push to it, and the DI Studio Git plug-in does not use it.

### Remove the CVS and SVN plug-ins with the setup script

The setup script moves the CVS and SVN versioning plug-ins out of the SAS Home folders. Because it writes below `C:\Program Files\SASHome`, open the command prompt with **Run as administrator**:

```bat
cd /d D:\workshop\diftcicd\setup
execute_remove_cvssvnplugins.bat
```

or run the PowerShell script directly from an elevated PowerShell prompt:

```powershell
powershell -ExecutionPolicy Bypass -File remove_cvssvnplugins.ps1
```

If you prefer to do this by hand, follow [Remove the CVS and SVN plug-ins manually](#remove-the-cvs-and-svn-plug-ins-manually).

---

## Prerequisites for using the Git plug-in

Complete the following steps before trying the use cases in this workshop:

- Meet the [tested baseline](#tested-baseline).
- Remove the CVS and SVN plug-ins from the SAS Home folders.
- Have a GitHub account and create your **participant repository** (`diftgit`).
- Choose **`main`** for DI Studio 4.906/4.910 with the Branch field; use **`master`** only for a demonstrated legacy limitation or a deliberate compatibility exercise.
- Prepare the selected branch and `Archives.xml` before DI Studio initialization.
- Have write access to the local folder where the plug-in clones the repository.
- Configure the Git plug-in in DI Studio.

### Remove the CVS and SVN plug-ins manually

This is a one-off configuration item. When you open DI Studio, there are three version control options: CVS, SVN and the Git plug-in. Only one version control system can be enabled at a time. To enable the Git plug-in, you must remove the plug-in folders for CVS and SVN.

Go to the DI Studio install location in the SAS Home folder:

```text
...\SASHome\SASDataIntegrationStudio\4.7\plugins
```

> The version folder (`4.7` here) can differ in your installation. Use the folder that exists below `SASDataIntegrationStudio`.

![DI Studio plugins folder](images/img01.png)

Find the two folders below. Move them to another folder rather than deleting them, in case you want to re-enable CVS or SVN later:

```text
sas.dbuilder.versioncontrol.cvsplugin
sas.dbuilder.versioncontrol.svnplugin
```

![Plug-ins moved to a separate folder](images/img02.png)

You must also go to:

```text
...\SASHome\SASVersionedJarRepository\eclipse\plugins\
```

and move the folders prefixed by:

```text
sas.dbuilder.versioncontrol.cvsplugin
sas.dbuilder.versioncontrol.svnplugin
```

Move them to a folder named `__old__` or similar:

![CVS and SVN plug-ins moved to __old__](images/img03.png)

As a result, only the folders prefixed `sas.dbuilder.versioncontrol.git…` should remain in the folder:

![Only Git plug-in folders remain](images/img04.png)

> **Tip:** if Windows does not allow you to move the folders, stop the SAS services first (in the right order), for example with `stopAllServices.bat`, and restart them afterwards in the opposite order, for example with `startAllServices.bat`. Moving the folders also requires administrator rights.

### Create a GitHub account and repository

Go to [GitHub](https://github.com/) and create an account, or sign in to your existing one.

Create a **private** repository named `diftgit`. Before creating or initializing it, choose your workflow in [Choose the repository branch and workflow](#choose-the-repository-branch-and-workflow).

![GitHub repository](images/img05.png)

### Choose the repository branch and workflow

**`master` is not universally required.** In **DI Studio 4.906 (SAS 9.4M8)** and **4.910 (SAS 9.4M9)** the Git plug-in has a **Branch** field. Set it to the branch you want the plug-in to use (for example, `main` or `feature/list-job`). The earlier observation that the plug-in always pushes to `master` applies to the **legacy configuration tested in the original workshop**, not to these M8/M9 configurations.

| Situation | GitHub default branch | Branch configured in DI Studio | How changes reach `main` |
|---|---|---|---|
| **M8/M9, straightforward workshop** | `main` | `main` | Direct archive/push to `main` (illustrates Git, **not** a protected pull-request flow). |
| **Case A: legacy plug-in needs `master`** | `master` (legacy-friendly) | Implicit/required `master` | Push to `master`, then open a **pull request with base `main` and compare `master`**. |
| **Case B: M8/M9 team development (recommended)** | `main` | A pre-existing `feature/<topic>` branch for each developer | Push to the feature branch, then open a **pull request with base `main` and compare `feature/<topic>`**. |

In GitHub, **pull request (PR)** is the term; in GitLab the corresponding operation is a **merge request (MR)**. This guide's CI example uses GitHub Actions and GitHub PRs.

1. Create the private repository on GitHub. For M8/M9 keep the normal `main` default. For Case A, use the GitHub repository settings to create/rename the initial default branch to `master` **before** the legacy plug-in initializes it. Do not rename `main` merely because an older version of these instructions said to.
2. Place `Archives.xml` (below) on the branch the plug-in will use. For a feature branch, initialize `main` with this file first, then create the feature branch **from `main`** on GitHub or in a separate Git clone, and select that branch in DI Studio.
3. Verify the remote's default branch, if useful:

   ```bash
   git ls-remote --symref https://github.com/<your-user>/diftgit.git HEAD
   # refs/heads/main in the normal M8/M9 case; refs/heads/master in Case A
   ```

**Avoid unrelated histories.** Do not independently initialize `main` and `master` with different first commits. If a legacy client requires `master` and you want a protected `main`, create `main` **from the existing `master` commit** (after `Archives.xml` is present). Otherwise GitHub might report **“There isn't anything to compare”**. See [Branching strategies](#branching-strategies) for the complete flow.

**Branch field versus branch creation:** the existence of a Branch field does not establish that the plug-in can create remote branches or reconcile divergent histories. Prepare the remote branch first, set the exact name in the plug-in, initialize its local checkout, and verify its destination with a harmless test archive. Use the GitHub UI or a **separate clone** to create branches or resolve merges; do not modify the plug-in-managed folder behind DI Studio's back.

### Create Archives.xml

On the **initial integration branch** (`main` for M8/M9, or `master` for Case A), create a file named `Archives.xml` in the root of the repository. Create each developer feature branch **from** that initialized branch so it inherits the file:

![Create new file in GitHub](images/img06.png)

Add the following line to the file. This is **essential** for the plug-in to work correctly:

```xml
<?xml version="1.0" encoding="UTF-8"?><ROOT></ROOT>
```

![Archives.xml content](images/img07.png)

Commit the file with the comment `prerequisites`.

### Create README.md (optional)

Add a short `README.md` that describes the purpose of the repository, for example "DI Studio jobs archived with the Git plug-in during the DevOps workshop".

![Create README.md](images/img08.png)

### Create a personal access token

DI Studio uses a personal access token (PAT) instead of your GitHub password.

Go to **GitHub > your profile > Settings > Developer settings**:

![Developer settings](images/img09.png)

Select **Personal access tokens** and generate a new token. Use one of these options:

| Token type | Settings |
|---|---|
| **Fine-grained** (recommended) | Repository access: **Only select repositories** > `diftgit`. Permissions: **Contents: Read and write** |
| **Classic** | Scope: `repo` |

Set an **expiration date** that covers the duration of the course.

![New personal access token](images/img10.png)

Copy the generated token and keep it in a safe place, such as a password manager. GitHub shows the token only once.

![Copy the token](images/img11.png)

> Never commit the token to a repository or paste it into a document you share.

### Checkpoint

Your participant repository `diftgit` should now:

- be **private**,
- have an initialized branch (`main` by default for M8/M9, or `master` in Case A), and
- contain `Archives.xml` and, optionally, `README.md`.

### Access to the local repository folder

You need write access to the folder where the plug-in clones your participant repository. This guide uses `C:\temp\diftgit`. The folder must be **empty** before you initialize the repository in DI Studio.

### Configure the Git plug-in in DI Studio

This workshop uses **HTTPS** for the connection between the plug-in and GitHub. (The plug-in also supports SSH, which this workshop does not cover.)

#### Initialize the repository

Open SAS Data Integration Studio and go to **Tools > Options**, **Git Plug-in** tab:

![Git Plug-in options](images/img13.png)

> **Version note:** the screenshot might depict an older plug-in layout. In 4.906/4.910, also complete the **Branch** field; do not infer that only `master` is supported because an older screenshot omits it.

Fill in the parameters:

| Parameter | Value |
|---|---|
| **Git Repository URL** | URL of **your participant repository**, e.g. `https://github.com/<your-user>/diftgit.git` |
| **Location of Git executable** | Path to `git.exe`. Default: `C:\Program Files\Git\bin\git.exe` |
| **Location of Git repository** | An empty folder, e.g. `C:\temp\diftgit` |
| **Branch** (DI Studio 4.906/4.910) | Exact pre-existing remote branch, e.g. `main` or `feature/list-job`; in legacy versions use the branch supported by that plug-in |
| **Connection Type** | `https` |

Copy the repository URL from GitHub (**Code > HTTPS**):

![Copy repository URL](images/img14.png)

Select **Initialize Repository** to pull the remote files from GitHub. The first time, you are prompted for a user ID and password. Enter your GitHub user name, and use the **personal access token** as the password.

![Repository successfully initialized](images/img15.png)

The local repository is initialized with the files from GitHub:

![Local repository folder](images/img16.png)

> **Tip:** the plug-in manages this local folder. For 4.906/4.910, change branches using the **Branch** setting and reinitialize/refresh as needed; do not use Git Bash to switch a branch inside the plug-in-owned checkout. For creating branches, resolving conflicts or editing CI workflow files, use GitHub or a separate clone. Check `git -C C:\temp\diftgit branch --show-current` before the first archive/push, and verify the new commit on GitHub. A newly selected branch must already exist remotely.

---

## Using Git in SAS DI Studio

Reference: [SAS DI Developers Unite: The new Git plug-in in Data Integration Studio](https://communities.sas.com/t5/SAS-Communities-Library/SAS-DI-Developers-Unite-The-new-GIT-plug-in-in-Data-Integration/ta-p/549202)

Complete the [prerequisites](#prerequisites-for-using-the-git-plug-in) before working with GitHub and the Git plug-in.

Advantages of the Git plug-in:

- Work collaboratively
- Version your SAS DI jobs
- Share versions with other developers
- Restore previous versions and jobs deleted by mistake

### Create a new DI job

**Scenario:** start a new DI job, then make it available to other developers.

Open DI Studio, create a new job and drop a **User Written** node on the canvas. Go to the **Code** tab and write:

```sas
proc setinit; /*version A*/; quit;
```

The code is less important than the plug-in functionality.

![User-written code, version A](images/img17.png)

Select **OK** and save the job.

In **Folders**, right-click the job and select **Archive as SAS Package**:

![Archive as SAS Package menu](images/img18.png)

Enter the name of the archive and a description (comment):

![Archive as SAS Package dialog](images/img19.png)

When you select **OK** the first time you use the plug-in, you are asked for your GitHub credentials (user name and personal access token):

![GitHub login](images/img20.png)

When the operation completes successfully, go to your participant repository on GitHub:

![Job pushed to GitHub, version A](images/img21.png)

The job `List_Job` has been pushed to the **branch configured in the plug-in** (`main`, `master` or `feature/list-job` in the examples). The job is archived as a package (`.spk`) before it is sent to GitHub with the comment you entered. On a feature branch, the package will not reach `main` until the pull request is merged.

### Modify a DI job

**Scenario 1:** you need to modify a job that you have already published to GitHub.

In DI Studio, open the job and change its code:

![Modified code, version B](images/img22.png)

Save the job. In **Folders**, right-click the job and select **Archive as SAS Package**:

![Archive as SAS Package menu](images/img23.png)

Give the archive the same name, `List_Job`, and enter `version B` as the comment:

![Archive dialog, version B](images/img24.png)

Check GitHub: the job's description is updated to `version B`, the archive contains the new code, and `Archives.xml` traces the changes.

![GitHub, version B](images/img25.png)

**Scenario 2:** you need to modify a job that another developer has published to GitHub. You need to:

1. Delete the job from the SAS folders.
2. Initialize the repository.
3. Restore the latest version of the job.

### Compare versions

**Scenario:** you need to compare the changes between two versions of the same DI job, e.g. version A and version B.

In **Folders**, right-click the job and select **Archived SAS Packages**:

![Archived SAS Packages menu](images/img26.png)

![Archived SAS Packages dialog](images/img27.png)

Select **Compare To…** and scroll to examine the changes:

![Compare versions](images/img28.png)

The DI job is stored as an XML file. The compare checks the XML of the selected version (A in this example) against the XML of the current job in your SAS folders.

### Restore a DI job

**Scenario:** you need to decommission a job and its archived versions, or refresh jobs from the GitHub repository.

Deleting the job from the folders is **not** automatically reflected in the GitHub repository:

![Job deleted from folders](images/img29.png)

You can restore the deleted job from **Archived SAS Packages**, choosing a version if there are several:

![Restore from Archived SAS Packages](images/img30.png)

The job is restored in its original folder:

![Job restored](images/img31.png)

### Delete permanently

If you delete the archived packages one by one:

![Delete archived packages](images/img32.png)

![Confirm deletion](images/img33.png)

the job is also removed from the GitHub repository:

![Job removed from GitHub](images/img34.png)

---

## Branching strategies

### Case A: master is required by a legacy client

Use this only when your installed plug-in actually forces `master` (for example, the behavior observed in the earlier workshop setup). This is **not** an M8/M9 requirement.

1. Create `diftgit` with default branch `master`, commit `Archives.xml`, and configure the legacy plug-in to archive there. Commit and push from DI Studio to `master`.
2. Create a `main` branch **from `master`**, not as a separate GitHub initial commit. Retain `master` as the working/compatibility branch; protect `main` against direct pushes.
3. A push to `master` triggers CI on the test runner. Once the relevant tests pass, open a GitHub PR **base: `main` ← compare: `master`**. Explicitly choose `main` as the base because the GitHub default is still `master`.
4. Require a successful PR check that exercises the **DI job in TEST**, its unit-test evidence, and review before merging to `main`. If `main` advances independently, merge/reconcile it into `master` **using a separate clone**, resolve conflicts, then retest before the PR can be merged.

```text
legacy DI Studio -> master -> push/CI -> PR(master -> main) -> review + TEST gate -> main
```

**Trade-off:** a shared `master` branch mixes developers' changes and a PR from `master` may include unrelated work. For multiple developers, coordinate one change at a time or use separate staging repositories. Prefer Case B where possible.

### Case B: M8/M9 feature branches and pull requests

Use this for **DI Studio 4.906 (M8)** or **4.910 (M9)** with the Branch field. Keep `main` as the default and protect it.

1. Initialize `main` with `Archives.xml`, the test programs, and `.github/workflows/ci.yml`. Create a new branch **from current `main`** (GitHub branch dropdown or a separate Git clone), for example `feature/list-job`. For each developer/feature, use a different branch and local plug-in folder.
2. In **Tools > Options > Git Plug-in**, set **Branch** to `feature/list-job`, then initialize/refresh its checkout. Confirm the selected branch locally and on GitHub. Do not archive directly onto protected `main`.
3. In DI Studio, archive the DI job as `.spk`, commit/push via the plug-in to **remote `feature/list-job`**, and check the pushed commit on GitHub.
4. Open a PR **base: `main` ← compare: `feature/list-job`** (a GitLab setup would use an MR). CI runs for that PR against the proposed changes. If validation fails, fix the DI job, re-archive on the **same feature branch**, push again and wait for a fresh successful run.
5. Merge only when the *latest PR commit* has the required **DI job test** status check passing on the Windows TEST runner, test logs and machine-readable unit-test results are attached as artifacts, and reviews have passed. Delete the feature branch when the merge is complete; start the next feature from updated `main`.

```text
main -> feature/list-job -> DI Studio archive/push -> PR(feature -> main)
                                             -> TEST import/deploy/run + unit tests
                                             -> evidence artifacts + required green check
                                             -> review -> merge to main
```

**Do not rely on an uploaded `.log`/`.spk` alone to approve the PR.** An artifact shows what a workflow uploaded; it is not proof that a DI job was executed or passed tests. The workflow must actually perform the import/deploy/run in an isolated TEST SAS 9.4 environment, evaluate assertions, and **fail the job** if execution or tests fail. Branch protection then enforces the resulting status check. See [Step 6](#step-6-gate-merging-on-di-job-tests-in-the-test-environment).

---

## CI with GitHub Actions and a self-hosted Windows runner

> **Status:** these steps follow the GitHub Actions documentation, but have not yet been validated end-to-end on the workshop image. Dry-run them before a delivery.

### How it fits together

```text
DI Studio plug-in -> push to master (legacy) OR feature/* (M8/M9)
                -> GitHub PR: base main <- compare source branch
                -> GitHub Actions on self-hosted Windows SAS TEST runner
                -> SAS smoke test + import/deploy/run DI job in TEST
                -> validate unit tests + archive logs/results/evidence
                -> required passing PR check + review -> merge to main
```

- A **self-hosted runner** is a small agent you install on the Windows machine that runs SAS. It connects **out** to github.com over HTTPS, so no inbound firewall rules are needed. It plays the role of the Jenkins agent in the earlier SAS Communities articles.
- A **workflow** is a YAML file in `.github/workflows/` that tells the runner what to do on each push or pull request.

> **Security:** Keep this workshop repository private, restrict who can push branches and open runnable PRs, and use a dedicated least-privileged runner identity with access only to TEST—not production. A private repository alone does **not** make PR code trusted: PRs and modified workflows can execute commands on your self-hosted SAS machine. Do not run untrusted forks or use `pull_request_target` to execute PR code. Require review of changes to `.github/workflows/`, `ci/` and test definitions; consider a runner reserved for trusted internal collaborators.

### Step 1: Register a self-hosted runner

You need admin rights on the participant repository.

1. On GitHub, open `diftgit` and go to **Settings > Actions > Runners**.
2. Select **New self-hosted runner**.
3. Choose **Windows** and architecture **x64**.
4. Keep this page open. It shows the download commands and a **registration token** that is valid for about one hour.

### Step 2: Install the runner as a Windows service

On the SAS machine, open **PowerShell as administrator**.

1. Create the runner folder. A folder at the root of the drive avoids permission problems with the service account:

   ```powershell
   mkdir C:\actions-runner
   cd C:\actions-runner
   ```

2. Copy and run the **Download** commands shown on the GitHub page. They download the runner ZIP file, check its hash and extract it with `Expand-Archive`. Use the exact commands from the page, because the runner version changes.

3. Configure the runner with the URL and token from the GitHub page, and add the label `sas94` so workflows can target this machine:

   ```powershell
   .\config.cmd --url https://github.com/<your-user>/diftgit --token <REGISTRATION-TOKEN> --labels sas94
   ```

4. Answer the prompts:
   - **Runner group:** press Enter for the default.
   - **Runner name:** press Enter for the machine name, or type a name.
   - **Additional labels:** press Enter (`sas94` is already set).
   - **Work folder:** press Enter for `_work`.
   - **Run as service?** Enter `Y`.
   - **Service account:** press Enter for the default (`NT AUTHORITY\NETWORK SERVICE`), or enter a dedicated Windows account.

   > The service account must be able to run SAS and write to the work folder. If SAS fails to start under the default account, reconfigure the runner with a dedicated local or domain account that has access to SAS. Do not write that account's password in this repository.

5. Check the runner on GitHub: **Settings > Actions > Runners** should show it as **Idle**. In Windows, the service is listed in `services.msc` with a name starting with `actions.runner.`.

### Step 3: Add a smoke-test SAS program

Add the test program on GitHub with **Add file > Create new file**, on the **initial integration branch** (`main` for M8/M9, `master` for Case A), *before* creating feature branches. Name it `tests/smoke_test.sas`:

```sas
/* Smoke test: proves that the runner can start SAS and that SAS works. */
proc setinit; run;

data work.check;
  do i = 1 to 10;
    output;
  end;
run;

proc sql noprint;
  select count(*) into :nobs trimmed from work.check;
quit;

%macro assert_nobs;
  %if &nobs ne 10 %then %do;
    %put ERROR: Smoke test failed. Expected 10 rows, found &nobs..;
    %abort return 12;
  %end;
  %else %do;
    %put NOTE: Smoke test passed. Found &nobs rows.;
  %end;
%mend assert_nobs;
%assert_nobs
```

When the assertion fails, `%abort return 12` forces a nonzero SAS return code. The workflow must treat nonzero exit codes as failures. This proves only the basic SAS runner works, **not** that a DI job passed a test in TEST.

### Step 4: Create the workflow file

Create the file `.github/workflows/ci.yml` on GitHub on the **initial integration branch** (`main` for M8/M9, `master` for Case A), before creating feature branches. This example runs smoke tests and a **fail-closed DI job test gate**. The latter needs a site-specific adapter as described in Step 6; until that adapter is installed, PRs will **not** be green.

```yaml
name: CI

on:
  push:
    branches: [main, master, 'feature/**']
  pull_request:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: read

jobs:
  smoke-test:
    runs-on: [self-hosted, windows, sas94]
    env:
      SAS_EXE: 'C:\Program Files\SASHome\SASFoundation\9.4\sas.exe'
    steps:
      - name: Check out repository
        uses: actions/checkout@v4

      - name: Run SAS smoke test
        shell: powershell
        run: |
          New-Item -ItemType Directory -Force -Path logs | Out-Null
          $sasArgs = @(
            '-sysin', 'tests\smoke_test.sas',
            '-log', 'logs\smoke_test.log',
            '-print', 'logs\smoke_test.lst',
            '-nosplash', '-nologo', '-icon'
          )
          $p = Start-Process -FilePath $env:SAS_EXE -ArgumentList $sasArgs -Wait -PassThru -NoNewWindow
          Write-Host "SAS return code: $($p.ExitCode)"
          if ($p.ExitCode -ne 0) { throw "SAS smoke test failed: $($p.ExitCode)" }
          if (-not (Test-Path logs\smoke_test.log)) { throw 'Missing SAS log' }

      - name: Upload smoke test logs
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: sas-smoke-logs
          path: logs/
          if-no-files-found: warn

  di-job-test:
    needs: smoke-test
    runs-on: [self-hosted, windows, sas94]
    environment: sas-test
    steps:
      - name: Check out proposed changes
        uses: actions/checkout@v4

      - name: Import, deploy, execute and unit-test DI job in TEST
        shell: powershell
        run: |
          Remove-Item -Path test-results -Recurse -Force -ErrorAction SilentlyContinue
          New-Item -ItemType Directory -Force -Path test-results | Out-Null
          if (-not (Test-Path ci\run_di_job_tests.ps1)) {
            throw 'Missing ci/run_di_job_tests.ps1: configure the TEST adapter before merging.'
          }
          & .\ci\run_di_job_tests.ps1 -TestEnvironment TEST -ResultsDir test-results
          if (-not $?) { throw 'DI job TEST adapter failed' }
          if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) {
            throw "DI job TEST adapter exit code: $LASTEXITCODE"
          }

      - name: Verify machine-readable TEST evidence
        shell: powershell
        run: |
          $file = 'test-results\job-evidence.json'
          if (-not (Test-Path $file)) { throw 'Missing job-evidence.json' }
          $e = Get-Content $file -Raw | ConvertFrom-Json
          if ($e.testEnvironment -ne 'TEST' -or $e.revision -ne $env:GITHUB_SHA -or
              $e.status -ne 'passed' -or [int]$e.sasExitCode -ne 0 -or
              [string]::IsNullOrWhiteSpace($e.jobName)) {
            throw 'Execution evidence does not match the tested commit / TEST run'
          }
          $reports = @(Get-ChildItem test-results -Filter '*.xml' -File)
          if ($reports.Count -eq 0) { throw 'Missing JUnit XML results' }
          $tests = 0
          foreach ($report in $reports) {
            [xml]$doc = Get-Content $report.FullName -Raw
            $suites = $doc.SelectNodes('//testsuite')
            if ($suites.Count -eq 0) { throw "Invalid JUnit suite: $($report.Name)" }
            foreach ($suite in $suites) {
              $tests += [int]$suite.GetAttribute('tests')
              if ([int]$suite.GetAttribute('failures') -gt 0 -or
                  [int]$suite.GetAttribute('errors') -gt 0 -or
                  [int]$suite.GetAttribute('skipped') -gt 0) {
                throw "Unit tests failed, errored or were skipped: $($report.Name)"
              }
            }
          }
          if ($tests -lt 1) { throw 'No unit tests were executed' }
          Write-Host "Verified $tests passing unit tests for TEST revision $env:GITHUB_SHA"

      - name: Upload DI job TEST evidence
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: di-job-test-evidence
          path: test-results/
          if-no-files-found: warn
```

Notes:

- `runs-on` targets a runner labeled `sas94`; the `sas-test` GitHub environment is an approval/variable boundary, **not** proof of which SAS host the process connects to. The adapter must actually select the isolated TEST metadata server and runtime, and fail if it cannot.
- Adjust `SAS_EXE` to your Windows installation. The SAS smoke program and DI job execution must propagate failures as nonzero exit codes.
- Run the workflow on feature pushes and on **PRs targeting `main`**. A PR run checks the proposed content (often as a synthetic merge commit); its check must be required for the *latest* PR revision.
- `if: always()` preserves diagnostic logs even when a test fails. **Uploaded artifacts alone do not pass a workflow.**
- If tests or workflow files are created directly on GitHub after DI Studio initialized its local checkout, the plug-in checkout can fall behind. Prepare these files before initialization. Otherwise synchronize/reinitialize the selected branch through the plug-in after safeguarding local changes; do not blindly empty a folder with uncommitted work.

### Step 5: Run and review the workflow

1. Commit the workflow and test files to the selected initial branch. In GitHub, open **Actions > CI**, or use **Run workflow** if enabled.
2. The `smoke-test` job should run SAS and attach `sas-smoke-logs` with `smoke_test.log` and `smoke_test.lst`. A green smoke check alone proves only the runner/SAS invocation works.
3. The `di-job-test` job is intentionally **red until** Step 6's TEST adapter is connected. Once configured, it must run the archived job in TEST and attach `di-job-test-evidence`.
4. For Case A, push to `master` and open PR `master` → `main`; for Case B, archive/push to `feature/<topic>` and open PR `feature/<topic>` → `main`. Check the PR's latest required status and artifacts, not just the push run.

### Step 6: Gate merging on DI job tests in the test environment

**The smoke-test job is not a DI-job unit test.** To prove the DI job ran successfully, add a *real* `ci/run_di_job_tests.ps1` adapter for your SAS 9.4 TEST environment. That script is deliberately **not invented** here: the precise batch arguments, metadata credentials, imported objects, deployment target and executable job name depend on your installed SAS 9.4 configuration. The workflow fails rather than manufacturing a success when the adapter or evidence is absent.

The adapter must:

1. Identify the `.spk` archive(s) changed by the proposed PR, and use only the approved test inputs from the checked-out revision. For the workshop's single-job example, explicitly target `List_Job.spk` (adjust if the plug-in names archives differently). Do **not** silently validate an old job already present in TEST.
2. Import the `.spk` into an isolated TEST metadata repository using the site's configured SAS `ImportPackage` batch command, then deploy the imported job using the site's `DeployJobs` batch process or another explicitly documented deployment route. Verify both steps completed successfully; no production credentials or locations should be available to the runner.
3. Execute the **deployed DI job** in the TEST runtime, not just `tests/smoke_test.sas`. Capture the launched job's name, SAS log/listing, exit code and start/finish time; fail on nonzero status or SAS errors. For deterministic unit tests, initialize test input data and compare actual results with expected values (for example, `PROC COMPARE` or SASUnit assertions).
4. Write **JUnit XML** results to `test-results/` containing at least one real executed test, with test/failure/error/skip counts; mark the adapter failed on any assertion failure, missing output or unexpected skip. Store the job execution logs there too.
5. Only **after** the import, deployment, execution and assertions pass, write `test-results/job-evidence.json` as the last step. Required schema example (the values below are *illustrative*, not test results):

   ```json
   {
     "jobName": "List_Job",
     "testEnvironment": "TEST",
     "revision": "<GITHUB_SHA from this workflow run>",
     "status": "passed",
     "sasExitCode": 0,
     "archivePath": "List_Job.spk",
     "startedUtc": "<actual UTC timestamp>",
     "completedUtc": "<actual UTC timestamp>"
   }
   ```

   The workflow validates TEST, revision, job name, zero exit code, passing status and JUnit counts. Keep archive checksum, environment identity, deployment/import logs and timestamped execution logs in `test-results/` as additional audit evidence. Do not treat an arbitrary JSON file alone as proof; its contents must be generated **by the real TEST execution adapter** on the trusted runner.

6. Configure **GitHub Settings > Environments > sas-test** with TEST-only access and, where appropriate, required reviewer approvals. Configure **Settings > Branches** (or repository rulesets) for `main`: require pull requests, reviewer approval, and the required GitHub Actions check **`di-job-test`** (and optionally `smoke-test`) before merging. Disable bypasses where policy permits; require up-to-date checks after changes to the PR, and protect `.github/workflows/**` and `ci/**` with code-owner review. Branch rules enforce **check success**, not artifact inspection by themselves; the validated report/evidence is enforced *inside* the job and available for audit.

**Acceptance rule:** only merge when the latest PR's `di-job-test` check is green and `di-job-test-evidence` contains the expected TEST job run logs and passing JUnit report for that revision. A missing file, failed test, skipped test, incorrect environment or runner error must block the merge. The merge to `main` can then trigger separate promotion processes, but must not implicitly deploy to production.

> **Workshop scope:** The included YAML implements a working SAS smoke-test pattern plus a **fail-closed interface** for the TEST adapter. It is not a complete DI job import/deploy/test implementation until your environment-specific adapter is provided and validated end-to-end.

### Troubleshooting the runner

| Symptom | Likely cause and fix |
|---|---|
| Job stays **Queued** | The runner is offline, or `runs-on` labels do not match. Check **Settings > Actions > Runners** and the `actions.runner.*` service. |
| `sas.exe` not found | Correct the `SAS_EXE` path in `ci.yml`. |
| SAS starts but cannot write files | The service account has no write access to the work folder or SAS paths. Use a dedicated account with the right permissions. |
| Return code 2, empty log | SAS could not start under the service account (license or configuration access). Run the same command manually as that account to see the error. |
| Plug-in push rejected after adding files on GitHub | The selected local branch is behind the remote branch. Safeguard local changes and refresh/reinitialize the checkout on the **configured** branch, or reconcile in a separate clone; never delete unsaved work. |
| DI job check fails: missing adapter or evidence | Configure `ci/run_di_job_tests.ps1` to run the imported/deployed job in TEST, generate JUnit XML and `job-evidence.json`, and propagate failures. The gate is intentionally fail-closed until then. |
| PR has artifacts but merge is allowed despite failed tests | Protect `main` with required `di-job-test` status, enforce latest-commit checks and disable bypasses. Artifact upload alone is not a status gate. |
| Script execution blocked | PowerShell execution policy. Runner steps with `shell: powershell` run with `-ExecutionPolicy Unrestricted`; check local scripts you call yourself. |

---

## Appendix A: GitLab CI/CD with a self-hosted Windows runner

Use this appendix when the customer hosts Git on **GitLab** (gitlab.com or a self-managed GitLab server) instead of GitHub. The DI Studio steps, branching cases, smoke test and TEST adapter are the same; only the hosting, runner and pipeline file change.

> **Status:** these steps follow the GitLab Runner documentation but have not been validated end-to-end on the workshop image. Dry-run before a delivery. GitLab menu labels and some features (for example protected environments and approval rules) differ between GitLab versions and tiers.

### Terminology

| GitHub | GitLab |
|---|---|
| Pull request (PR) | Merge request (MR) |
| Self-hosted runner, **labels** | GitLab Runner, **tags** |
| `.github/workflows/ci.yml` | `.gitlab-ci.yml` in the repository root |
| Required status check | Merge check **Pipelines must succeed** |
| `$env:GITHUB_SHA` | `$env:CI_COMMIT_SHA` |

### A.1 Create the project and prepare the branch

1. Create a **private** project `diftgit` in your GitLab group (default branch `main`; for Case A use `master` — see [Choose the repository branch and workflow](#choose-the-repository-branch-and-workflow)).
2. Add `Archives.xml`, `tests/smoke_test.sas` and `.gitlab-ci.yml` (A.5) to the initial branch **before** initializing DI Studio.
3. For Case B, create `feature/list-job` **from** `main` (**Code > Branches > New branch**).

### A.2 Create a personal access token for DI Studio

**User avatar > Edit profile > Access tokens > Add new token**:

- Scopes: `read_repository` and `write_repository`.
- Expiration date covering the course.

In DI Studio use the GitLab HTTPS URL, e.g. `https://gitlab.com/<group>/diftgit.git`, your GitLab user name, and the token as password. For a self-managed GitLab with an internal certificate authority, configure Git to trust it on the DI Studio machine:

```bat
git config --global http.sslCAInfo "C:\certs\internal-ca.crt"
```

### A.3 Create a project runner

1. In the project: **Settings > CI/CD > Runners > New project runner**.
2. Platform **Windows**; tags `sas94, windows`; leave *Run untagged jobs* **off**.
3. **Create runner**. GitLab shows a `register` command with an authentication token starting with `glrt-`. Keep the page open.

> Older instructions use `--registration-token`. That registration method is deprecated in current GitLab versions; use the runner authentication token (`--token glrt-...`) shown when you create the runner in the UI.

### A.4 Install and register GitLab Runner as a Windows service

On the SAS machine, open **PowerShell as administrator**:

```powershell
mkdir C:\GitLab-Runner
cd C:\GitLab-Runner
Invoke-WebRequest -Uri https://gitlab-runner-downloads.s3.amazonaws.com/latest/binaries/gitlab-runner-windows-amd64.exe -OutFile gitlab-runner.exe

# Register with the URL and token from step A.3
.\gitlab-runner.exe register --url https://gitlab.com --token <glrt-TOKEN>
#   executor: shell
#   (self-managed GitLab: use your server URL, add --tls-ca-file C:\certs\internal-ca.crt if needed)

.\gitlab-runner.exe install
.\gitlab-runner.exe start
```

Then:

1. Open `C:\GitLab-Runner\config.toml` and check the shell. New Windows registrations default to `pwsh` (PowerShell 7). If PowerShell 7 is not installed, set:

   ```toml
   [[runners]]
     executor = "shell"
     shell = "powershell"
   ```

   and restart: `.\gitlab-runner.exe restart`.
2. In `services.msc`, open **gitlab-runner** > **Log On** and set a dedicated account that can start SAS and write to `C:\GitLab-Runner`. Windows grants the *Log on as a service* right when you confirm. Do not store this password in the repository.
3. In GitLab, **Settings > CI/CD > Runners** shows the runner as online (green).

### A.5 Create `.gitlab-ci.yml`

Create `.gitlab-ci.yml` in the repository root of the initial branch. It mirrors the GitHub workflow: a SAS smoke test, then a fail-closed DI job test using the same `ci/run_di_job_tests.ps1` adapter (see [Step 6](#step-6-gate-merging-on-di-job-tests-in-the-test-environment)).

```yaml
stages: [smoke, di-test]

workflow:
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_COMMIT_BRANCH && $CI_OPEN_MERGE_REQUESTS
      when: never
    - if: $CI_COMMIT_BRANCH

default:
  tags: [sas94, windows]

variables:
  SAS_EXE: 'C:\Program Files\SASHome\SASFoundation\9.4\sas.exe'
  GIT_DEPTH: "0"

smoke-test:
  stage: smoke
  script:
    - |
      New-Item -ItemType Directory -Force -Path logs | Out-Null
      $sasArgs = @('-sysin','tests\smoke_test.sas','-log','logs\smoke_test.log',
                   '-print','logs\smoke_test.lst','-nosplash','-nologo','-icon')
      $p = Start-Process -FilePath $env:SAS_EXE -ArgumentList $sasArgs -Wait -PassThru -NoNewWindow
      Write-Host "SAS return code: $($p.ExitCode)"
      if ($p.ExitCode -ne 0) { throw "SAS smoke test failed: $($p.ExitCode)" }
      if (-not (Test-Path logs\smoke_test.log)) { throw 'Missing SAS log' }
  artifacts:
    when: always
    paths: [logs/]
    expire_in: 30 days

di-job-test:
  stage: di-test
  environment:
    name: sas-test
  script:
    - |
      Remove-Item -Path test-results -Recurse -Force -ErrorAction SilentlyContinue
      New-Item -ItemType Directory -Force -Path test-results | Out-Null
      if (-not (Test-Path ci\run_di_job_tests.ps1)) {
        throw 'Missing ci/run_di_job_tests.ps1: configure the TEST adapter before merging.'
      }
      & .\ci\run_di_job_tests.ps1 -TestEnvironment TEST -ResultsDir test-results
      if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) { throw "Adapter exit code: $LASTEXITCODE" }
    - |
      $file = 'test-results\job-evidence.json'
      if (-not (Test-Path $file)) { throw 'Missing job-evidence.json' }
      $e = Get-Content $file -Raw | ConvertFrom-Json
      if ($e.testEnvironment -ne 'TEST' -or $e.revision -ne $env:CI_COMMIT_SHA -or
          $e.status -ne 'passed' -or [int]$e.sasExitCode -ne 0 -or
          [string]::IsNullOrWhiteSpace($e.jobName)) {
        throw 'Execution evidence does not match the tested commit / TEST run'
      }
      $reports = @(Get-ChildItem test-results -Filter '*.xml' -File)
      if ($reports.Count -eq 0) { throw 'Missing JUnit XML results' }
      $tests = 0
      foreach ($report in $reports) {
        [xml]$doc = Get-Content $report.FullName -Raw
        foreach ($suite in $doc.SelectNodes('//testsuite')) {
          $tests += [int]$suite.GetAttribute('tests')
          if ([int]$suite.GetAttribute('failures') -gt 0 -or [int]$suite.GetAttribute('errors') -gt 0 -or
              [int]$suite.GetAttribute('skipped') -gt 0) { throw "Tests failed/errored/skipped: $($report.Name)" }
        }
      }
      if ($tests -lt 1) { throw 'No unit tests were executed' }
      Write-Host "Verified $tests passing unit tests for TEST revision $env:CI_COMMIT_SHA"
  artifacts:
    when: always
    paths: [test-results/]
    reports:
      junit: test-results/*.xml
    expire_in: 30 days
```

Notes:

- `workflow:rules` runs a pipeline for merge requests and for branch pushes without an open MR, avoiding duplicate pipelines.
- `GIT_DEPTH: "0"` fetches full history (the original workshop found shallow clones problematic).
- `artifacts:reports:junit` shows the unit-test results in the merge request's **Test summary**.
- In an MR pipeline, `CI_COMMIT_SHA` is the commit being tested; the adapter must write that value into `job-evidence.json` (the demo adapter skeleton does this).
- If the runner uses `pwsh`, the same script runs; `Start-Process -Wait -PassThru` keeps the SAS return code reliable in both shells.

### A.6 Protect `main` and require the pipeline

1. **Settings > Repository > Protected branches**: `main` — *Allowed to merge*: Maintainers; *Allowed to push and merge*: No one.
2. **Settings > Merge requests**: merge method **Merge commit**; under merge checks enable **Pipelines must succeed** (and *All threads must be resolved* if desired).
3. Approval rules and protected environments with approvals depend on your GitLab tier. Where available, require ≥1 approval and protect the `sas-test` environment.
4. Add a `CODEOWNERS` file covering `.gitlab-ci.yml`, `ci/` and `tests/`.
5. In Case A, do **not** enable *Delete source branch* for MRs from `master`.

### A.7 Run and review

1. Archive a job from DI Studio to `feature/list-job` (Case B) or `master` (Case A).
2. Create an MR: source `feature/list-job` (or `master`) → target `main`.
3. The MR shows the pipeline; open `smoke-test` and `di-job-test` jobs for logs, **Browse** the artifacts, and check **Test summary**.
4. Merge only when the pipeline for the latest commit is green and the review is done.

### A.8 Troubleshooting

| Symptom | Likely cause and fix |
|---|---|
| Job **pending**: no runner with matching tags | Runner offline or tags differ → check `tags` in `.gitlab-ci.yml` and the runner's tags; `.\gitlab-runner.exe status` |
| `pwsh` not found | Set `shell = "powershell"` in `config.toml` and restart the runner |
| SAS cannot start or write files | Service **Log On** account lacks SAS or folder access → use a dedicated account with the right permissions |
| Certificate errors to self-managed GitLab | Add `--tls-ca-file` at registration, and `http.sslCAInfo` for Git |
| Two pipelines per push | Missing `workflow:rules` |
| MR can be merged with a red pipeline | **Pipelines must succeed** not enabled |

---

## Appendix B: Jenkins agent (existing Path J)

The Jenkins path is documented in [`demos/Demo_10_Git_DI_Studio_Workflow.md`](demos/Demo_10_Git_DI_Studio_Workflow.md) and the SAS Communities articles under [Further reading](#further-reading). Points to settle before using it:

- A **Jenkins controller** must be installed and reachable by the Git host's webhook.
- The Windows SAS machine runs a **Jenkins agent**. The simplest option on Windows is an **inbound agent** started on the SAS machine (connecting to the controller over TCP or WebSocket) and installed as a service. **SSH** launching requires an SSH server on Windows.
- Use `powershell` steps, check the SAS return code **and** scan the log, and publish JUnit XML with the `junit` step.
- The same `ci/run_di_job_tests.ps1` adapter can be called from a Jenkins stage, so one adapter serves all three paths. Its evidence file expects a commit SHA in `GITHUB_SHA` or `CI_COMMIT_SHA`; in Jenkins, pass `GIT_COMMIT` instead.

---

## Further reading

The following SAS Communities articles use GitLab and Jenkins. The concepts carry over to GitHub Actions: the self-hosted runner replaces the Jenkins agent, and `ci.yml` replaces the Jenkins pipeline.

- [DevOps Applied to SAS 9: SAS Code, GitLab and Jenkins](https://communities.sas.com/t5/SAS-Communities-Library/DevOps-Applied-to-SAS-9-SAS-Code-GitLab-and-Jenkins/ta-p/676039)
- [DevOps Applied to SAS 9: SAS DI jobs, the Git Plug-in, GitLab and Jenkins](https://communities.sas.com/t5/SAS-Communities-Library/DevOps-Applied-to-SAS-9-SAS-DI-jobs-the-Git-Plug-in-GitLab-and/ta-p/677993)
- [GitHub Docs: About self-hosted runners](https://docs.github.com/en/actions/hosting-your-own-runners/managing-self-hosted-runners/about-self-hosted-runners)
- [GitHub Docs: Workflow syntax for GitHub Actions](https://docs.github.com/en/actions/using-workflows/workflow-syntax-for-github-actions)
- [GitHub Docs: Managing branch protection rules](https://docs.github.com/articles/enabling-required-status-checks)
- [GitHub Docs: Store and share workflow artifacts](https://docs.github.com/actions/using-workflows/storing-workflow-data-as-artifacts)
- [GitHub Docs: Secure use of GitHub Actions](https://docs.github.com/actions/learn-github-actions/security-hardening-for-github-actions)
- [GitLab Docs: Install GitLab Runner on Windows](https://docs.gitlab.com/runner/install/windows/)
- [GitLab Docs: Registering runners](https://docs.gitlab.com/runner/register/)
- [GitLab Docs: Unit test reports](https://docs.gitlab.com/ee/ci/testing/unit_test_reports.html)
