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

## Contents

- [Tested baseline](#tested-baseline)
- [Prepare the workshop machine](#prepare-the-workshop-machine)
  - [Git for Windows](#git-for-windows)
  - [Clone the workshop repository](#clone-the-workshop-repository)
  - [Remove the CVS and SVN plug-ins with the setup script](#remove-the-cvs-and-svn-plug-ins-with-the-setup-script)
- [Prerequisites for using the Git plug-in](#prerequisites-for-using-the-git-plug-in)
  - [Remove the CVS and SVN plug-ins manually](#remove-the-cvs-and-svn-plug-ins-manually)
  - [Create a GitHub account and repository](#create-a-github-account-and-repository)
  - [Set master as the default branch](#set-master-as-the-default-branch)
  - [Create Archives.xml](#create-archivesxml)
  - [Create README.md (optional)](#create-readmemd-optional)
  - [Create a personal access token](#create-a-personal-access-token)
  - [Checkpoint](#checkpoint)
  - [Access to the local repository folder](#access-to-the-local-repository-folder)
  - [Configure the Git plug-in in DI Studio](#configure-the-git-plug-in-in-di-studio)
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
  - [Troubleshooting the runner](#troubleshooting-the-runner)
- [Further reading](#further-reading)

---

## Tested baseline

- **Platform:** SAS 9.4M7 or later on Windows.
- **DI Studio:** 4.904 or later. The Git plug-in was introduced with DI Studio 4.904 (SAS 9.4M6).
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
- Use **`master`** as the default branch of the participant repository.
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

Create a **private** repository named `diftgit`. Before you create it, read [Set master as the default branch](#set-master-as-the-default-branch).

![GitHub repository](images/img05.png)

### Set master as the default branch

> **Important: the default branch must be named `master`.**
> In SAS 9.4M7, the DI Studio Git plug-in only works with a branch named `master`. In our tests it renamed the local branch to `master` before each push, and it has no option to choose or create a branch. Changing `git config` (for example `init.defaultBranch`) does not change this behavior.
>
> GitHub names the default branch `main` for new repositories, so you must change it to `master`.

Choose the option that fits your situation:

- **Before you create the repository:** in your GitHub profile, go to **Settings > Repositories > Repository default branch**, enter `master` and select **Update**. Every new repository you create then starts with `master`.
- **Existing repository that uses `main`:** in the repository, go to **Settings > General > Default branch**, select the rename (pencil) icon and rename `main` to `master`. Do this **before** you initialize the repository in DI Studio.

> GitHub's menu labels change from time to time. If you cannot find an option, search for "default branch" in the GitHub documentation.

Check the result in Git Bash:

```bash
git ls-remote --symref https://github.com/<your-user>/diftgit.git HEAD
# expected output starts with:  ref: refs/heads/master  HEAD
```

> **Warning: do not create `main` and `master` independently.**
> We observed that when the repository's default branch was still `main` and DI Studio initialized an empty folder and pushed, a separate `master` branch was created with its own first commit. `main` and `master` then had *entirely different commit histories*. GitHub showed **"There isn't anything to compare"** and no pull request could be created between them.
>
> If you later want a protected `main` branch for pull requests, create it **from** `master` with the branch dropdown on GitHub, after `Archives.xml` has been committed. Both branches then share the same history.

### Create Archives.xml

On the `master` branch, create a file named `Archives.xml` in the root of the repository:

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
- have **`master`** as its default branch, and
- contain `Archives.xml` and, optionally, `README.md`.

### Access to the local repository folder

You need write access to the folder where the plug-in clones your participant repository. This guide uses `C:\temp\diftgit`. The folder must be **empty** before you initialize the repository in DI Studio.

### Configure the Git plug-in in DI Studio

This workshop uses **HTTPS** for the connection between the plug-in and GitHub. (The plug-in also supports SSH, which this workshop does not cover.)

#### Initialize the repository

Open SAS Data Integration Studio and go to **Tools > Options**, **Git Plug-in** tab:

![Git Plug-in options](images/img13.png)

Fill in the parameters:

| Parameter | Value |
|---|---|
| **Git Repository URL** | URL of **your participant repository**, e.g. `https://github.com/<your-user>/diftgit.git` |
| **Location of Git executable** | Path to `git.exe`. Default: `C:\Program Files\Git\bin\git.exe` |
| **Location of Git repository** | An empty folder, e.g. `C:\temp\diftgit` |
| **Connection Type** | `https` |

Copy the repository URL from GitHub (**Code > HTTPS**):

![Copy repository URL](images/img14.png)

Select **Initialize Repository** to pull the remote files from GitHub. The first time, you are prompted for a user ID and password. Enter your GitHub user name, and use the **personal access token** as the password.

![Repository successfully initialized](images/img15.png)

The local repository is initialized with the files from GitHub:

![Local repository folder](images/img16.png)

> **Tip:** the plug-in manages this local folder. Do not switch or create branches in it with Git Bash, because the plug-in works only with `master`. To edit other files (such as workflows), use the GitHub web interface or a separate clone.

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

The job `List_Job` has been pushed to the `master` branch, which acts as the central archive. The job is archived as a package (`.spk`) before being sent to GitHub with the comment you entered.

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

## CI with GitHub Actions and a self-hosted Windows runner

> **Status:** these steps follow the GitHub Actions documentation, but have not yet been validated end-to-end on the workshop image. Dry-run them before a delivery.

### How it fits together

```text
DI Studio Git plug-in --push--> github.com (diftgit, master)
                                      |
                               workflow triggered
                                      |
                                      v
     self-hosted runner on the SAS machine (outbound HTTPS only)
       checkout -> run SAS in batch -> check return code -> upload logs
```

- A **self-hosted runner** is a small agent you install on the Windows machine that runs SAS. It connects **out** to github.com over HTTPS, so no inbound firewall rules are needed. It plays the role of the Jenkins agent in the earlier SAS Communities articles.
- A **workflow** is a YAML file in `.github/workflows/` that tells the runner what to do on each push or pull request.

> **Security:** use self-hosted runners only with **private** repositories. On a public repository, anyone who opens a pull request could run code on your SAS machine.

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

Add the test program on GitHub with **Add file > Create new file**, on the `master` branch. Name it `tests/smoke_test.sas`:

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
  %end;
  %else %do;
    %put NOTE: Smoke test passed. Found &nobs rows.;
  %end;
%mend assert_nobs;
%assert_nobs
```

When the assertion fails, `%put ERROR:` makes SAS end with return code 2, which fails the workflow.

### Step 4: Create the workflow file

Create the file `.github/workflows/ci.yml` on GitHub, on the `master` branch:

```yaml
name: CI

on:
  push:
    branches: [master]
  pull_request:
  workflow_dispatch:

jobs:
  smoke-test:
    runs-on: [self-hosted, windows, sas94]
    env:
      SAS_EXE: 'C:\Program Files\SASHome\SASFoundation\9.4\sas.exe'
    steps:
      - name: Check out repository
        uses: actions/checkout@v4

      - name: Show context
        shell: powershell
        run: |
          Write-Host "Repository: $env:GITHUB_REPOSITORY"
          Write-Host "Branch:     $env:GITHUB_REF_NAME"
          Write-Host "Commit:     $env:GITHUB_SHA"
          Write-Host "Triggered by: $env:GITHUB_ACTOR"

      - name: Run SAS smoke test
        shell: powershell
        run: |
          New-Item -ItemType Directory -Force -Path logs | Out-Null
          $sasArgs = @(
            '-sysin',  'tests\smoke_test.sas',
            '-log',    'logs\smoke_test.log',
            '-print',  'logs\smoke_test.lst',
            '-nosplash', '-nologo', '-icon'
          )
          $p = Start-Process -FilePath $env:SAS_EXE -ArgumentList $sasArgs -Wait -PassThru -NoNewWindow
          Write-Host "SAS return code: $($p.ExitCode)"
          # 0 = OK, 1 = warnings, 2 or higher = errors
          if ($p.ExitCode -ge 2) {
            Select-String -Path logs\smoke_test.log -Pattern '^ERROR' | ForEach-Object { Write-Host $_.Line }
            exit 1
          }

      - name: Upload SAS logs
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: sas-logs
          path: logs/
```

Notes:

- `runs-on` uses the labels `self-hosted`, `windows` and `sas94`, so the job only runs on your SAS runner.
- In PowerShell, GitHub variables are read with `$env:NAME`, for example `$env:GITHUB_REF_NAME`.
- `Start-Process -Wait -PassThru` is used because PowerShell does not reliably wait for `sas.exe` or return its exit code when called directly.
- Check the `SAS_EXE` path against your installation.
- `if: always()` uploads the logs even when the SAS step fails, so you can see why it failed.

> **Keep the plug-in folder in sync.** You created `tests/smoke_test.sas` and `ci.yml` on GitHub, so the plug-in's local folder `C:\temp\diftgit` is now behind `master`. Before the next **Archive as SAS Package**, select **Initialize Repository** again in DI Studio (with an empty folder) so the plug-in starts from the latest `master`. Otherwise the push can be rejected. Best practice: add these files **before** you first initialize the repository in DI Studio.

### Step 5: Run and review the workflow

1. Committing `ci.yml` to `master` triggers the first run. You can also start it manually: **Actions > CI > Run workflow**.
2. Open the run in the **Actions** tab. Each step shows its output, including the SAS return code.
3. At the bottom of the run summary, download the **sas-logs** artifact to read `smoke_test.log` and `smoke_test.lst`.
4. From now on, every **Archive as SAS Package** in DI Studio pushes to `master` and triggers the workflow.

**Next steps for the workshop** (not covered in this setup guide):

- Import the archived `.spk` packages with the `ImportPackage` batch tool.
- Deploy jobs with the `DeployJobs` batch tool and run the deployed code in batch.
- Add regression tests (`PROC COMPARE` against a baseline) and SASUnit unit tests.
- Protect a `main` branch created from `master`, and promote changes with pull requests.

### Troubleshooting the runner

| Symptom | Likely cause and fix |
|---|---|
| Job stays **Queued** | The runner is offline, or `runs-on` labels do not match. Check **Settings > Actions > Runners** and the `actions.runner.*` service. |
| `sas.exe` not found | Correct the `SAS_EXE` path in `ci.yml`. |
| SAS starts but cannot write files | The service account has no write access to the work folder or SAS paths. Use a dedicated account with the right permissions. |
| Return code 2, empty log | SAS could not start under the service account (license or configuration access). Run the same command manually as that account to see the error. |
| Plug-in push rejected after adding files on GitHub | The plug-in folder is behind `master`. Empty the folder and select **Initialize Repository** again. |
| Script execution blocked | PowerShell execution policy. Runner steps with `shell: powershell` run with `-ExecutionPolicy Unrestricted`; check local scripts you call yourself. |

---

## Further reading

The following SAS Communities articles use GitLab and Jenkins. The concepts carry over to GitHub Actions: the self-hosted runner replaces the Jenkins agent, and `ci.yml` replaces the Jenkins pipeline.

- [DevOps Applied to SAS 9: SAS Code, GitLab and Jenkins](https://communities.sas.com/t5/SAS-Communities-Library/DevOps-Applied-to-SAS-9-SAS-Code-GitLab-and-Jenkins/ta-p/676039)
- [DevOps Applied to SAS 9: SAS DI jobs, the Git Plug-in, GitLab and Jenkins](https://communities.sas.com/t5/SAS-Communities-Library/DevOps-Applied-to-SAS-9-SAS-DI-jobs-the-Git-Plug-in-GitLab-and/ta-p/677993)
- [GitHub Docs: About self-hosted runners](https://docs.github.com/en/actions/hosting-your-own-runners/managing-self-hosted-runners/about-self-hosted-runners)
- [GitHub Docs: Workflow syntax for GitHub Actions](https://docs.github.com/en/actions/using-workflows/workflow-syntax-for-github-actions)
