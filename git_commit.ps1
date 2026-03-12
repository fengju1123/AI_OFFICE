# ============================================================
# Git Safe Commit Script (Personal Developer Version)
# Function: Interactive commit to GitHub
# Usage: Run .\git_commit.ps1 in project directory
# ============================================================

$ErrorActionPreference = "Stop"

# ============================================================
# Step 1: Check if in Git repository
# ============================================================
Write-Host "`n========== Git Safe Commit Assistant ==========" -ForegroundColor Cyan
Write-Host "Checking Git repository status..." -ForegroundColor Yellow

try {
    $isGitRepo = git rev-parse --is-inside-work-tree 2>$null
    if ($isGitRepo -ne "true") {
        Write-Host "[ERROR] Not a Git repository!" -ForegroundColor Red
        Write-Host "Please run: git init" -ForegroundColor Yellow
        exit 1
    }
    Write-Host "[OK] Git repository detected" -ForegroundColor Green
} catch {
    Write-Host "[ERROR] Git not installed or configured" -ForegroundColor Red
    exit 1
}

# ============================================================
# Step 2: Check for sensitive files (Security)
# ============================================================
Write-Host "`nChecking for sensitive files..." -ForegroundColor Yellow

$sensitivePatterns = @(
    ".env", "token", "password", "secret", "key", 
    "credential", "apikey", "api_key", "private"
)

$modifiedFiles = git diff --name-only
$stagedFiles = git diff --cached --name-only
$untrackedFiles = git ls-files --others --exclude-standard
$allFiles = $modifiedFiles + $stagedFiles + $untrackedFiles | Where-Object { $_ -ne "" } | Select-Object -Unique

$warningFiles = @()
foreach ($file in $allFiles) {
    foreach ($pattern in $sensitivePatterns) {
        if ($file.ToLower().Contains($pattern.ToLower())) {
            $warningFiles += $file
            break
        }
    }
}

if ($warningFiles.Count -gt 0) {
    Write-Host "[WARNING] Possible sensitive files detected:" -ForegroundColor Red
    foreach ($f in $warningFiles) {
        Write-Host "  - $f" -ForegroundColor Red
    }
    $continueAnyway = Read-Host "Continue anyway? (y/n)"
    if ($continueAnyway -ne "y") {
        Write-Host "Cancelled." -ForegroundColor Yellow
        exit 0
    }
} else {
    Write-Host "[OK] No sensitive files detected" -ForegroundColor Green
}

# ============================================================
# Step 3: Show current status
# ============================================================
Write-Host "`n========== Current Status ==========" -ForegroundColor Cyan
git status --short

if ($allFiles.Count -eq 0) {
    Write-Host "`n[INFO] No changes to commit" -ForegroundColor Yellow
    exit 0
}

Write-Host "`nFiles to process:" -ForegroundColor Yellow
Write-Host "  Modified: $($modifiedFiles.Count)" -ForegroundColor White
Write-Host "  Staged:   $($stagedFiles.Count)" -ForegroundColor White
Write-Host "  New:      $($untrackedFiles.Count)" -ForegroundColor White

# ============================================================
# Step 4: Ask to pull remote updates
# ============================================================
Write-Host "`n========== Remote Sync ==========" -ForegroundColor Cyan

$hasRemote = git remote | Select-String "origin"
if ($hasRemote) {
    Write-Host "Remote: $(git remote get-url origin)" -ForegroundColor Yellow
    $pullFirst = Read-Host "Pull remote updates first? (Recommended) (y/n)"
    
    if ($pullFirst -eq "y") {
        Write-Host "`nPulling remote updates..." -ForegroundColor Yellow
        $branch = git branch --show-current
        git pull origin $branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[WARNING] Pull failed or conflicts exist, please resolve manually" -ForegroundColor Red
            exit 1
        }
        Write-Host "[OK] Remote updates synced" -ForegroundColor Green
    }
} else {
    Write-Host "[INFO] No remote configured, skipping sync" -ForegroundColor Yellow
}

# ============================================================
# Step 5: Select files to commit
# ============================================================
Write-Host "`n========== Select Files ==========" -ForegroundColor Cyan

$addMode = Read-Host @"
Select add mode:
  1. Add all files (Quick mode)
  2. Confirm each file (Safe mode)
  3. Enter filenames manually
Please select (1/2/3)
"@

$filesToAdd = @()

switch ($addMode) {
    "1" {
        Write-Host "`n[Quick Mode] Will add all modified files" -ForegroundColor Yellow
        $confirm = Read-Host "Confirm add all files? (y/n)"
        if ($confirm -eq "y") {
            git add .
            Write-Host "[OK] All files added" -ForegroundColor Green
        } else {
            Write-Host "Cancelled" -ForegroundColor Yellow
            exit 0
        }
    }
    "2" {
        Write-Host "`n[Safe Mode] Confirm each file" -ForegroundColor Yellow
        foreach ($file in $allFiles) {
            $add = Read-Host "Add '$file'? (y/n/a=all/q=quit)"
            if ($add -eq "y") {
                git add $file
                if ($LASTEXITCODE -eq 0) {
                    $filesToAdd += $file
                    Write-Host "  Added: $file" -ForegroundColor Green
                } else {
                    Write-Host "  Failed to add: $file" -ForegroundColor Red
                }
            } elseif ($add -eq "a") {
                git add .
                Write-Host "[OK] All remaining files added" -ForegroundColor Green
                break
            } elseif ($add -eq "q") {
                Write-Host "Cancelled" -ForegroundColor Yellow
                exit 0
            }
        }
        # Check if any files were actually staged
        $safeStagedCount = (git diff --cached --name-only 2>$null | Measure-Object).Count
        if ($safeStagedCount -eq 0) {
            Write-Host "[WARNING] No files were staged" -ForegroundColor Yellow
            $retryAdd = Read-Host "Retry file selection? (y/n)"
            if ($retryAdd -eq "y") {
                # Recursively call the script again
                & $PSCommandPath
                exit 0
            } else {
                Write-Host "Cancelled" -ForegroundColor Yellow
                exit 0
            }
        }
    }
    "3" {
        Write-Host "`n[Manual Mode] Enter filenames (space separated)" -ForegroundColor Yellow
        $inputFiles = Read-Host "Filenames"
        git add $inputFiles.Split(" ")
        Write-Host "[OK] Specified files added" -ForegroundColor Green
    }
    default {
        Write-Host "[ERROR] Invalid selection" -ForegroundColor Red
        exit 1
    }
}

# ============================================================
# Step 5.5: Verify staging area (CRITICAL FIX)
# ============================================================
Write-Host "`nVerifying staging area..." -ForegroundColor Yellow
$stagedCount = (git diff --cached --name-only 2>$null | Measure-Object).Count

if ($stagedCount -eq 0) {
    Write-Host "[ERROR] No files staged for commit!" -ForegroundColor Red
    Write-Host "Possible reasons:" -ForegroundColor Yellow
    Write-Host "  - File selection was cancelled" -ForegroundColor White
    Write-Host "  - Files already committed" -ForegroundColor White
    Write-Host "  - git add command failed" -ForegroundColor White
    Write-Host "`nPlease check with: git status" -ForegroundColor Yellow
    exit 1
}

Write-Host "[OK] $stagedCount file(s) staged for commit" -ForegroundColor Green

# ============================================================
# Step 6: Enter commit message
# ============================================================
Write-Host "`n========== Commit Message ==========" -ForegroundColor Cyan

Write-Host @"
Quick commit types:
  1. feat  - New feature
  2. fix   - Bug fix
  3. docs  - Documentation
  4. refactor - Code refactor
  5. Custom message
"@

$commitChoice = Read-Host "Select type (1-5)"

switch ($commitChoice) {
    "1" {
        $desc = Read-Host "Feature description"
        $commitMsg = "feat: $desc"
    }
    "2" {
        $desc = Read-Host "Fix description"
        $commitMsg = "fix: $desc"
    }
    "3" {
        $desc = Read-Host "Documentation description"
        $commitMsg = "docs: $desc"
    }
    "4" {
        $desc = Read-Host "Refactor description"
        $commitMsg = "refactor: $desc"
    }
    default {
        $commitMsg = Read-Host "Full commit message"
    }
}

if ([string]::IsNullOrWhiteSpace($commitMsg)) {
    Write-Host "[ERROR] Commit message cannot be empty" -ForegroundColor Red
    exit 1
}

# ============================================================
# Step 7: Final confirmation
# ============================================================
Write-Host "`n========== Final Confirmation ==========" -ForegroundColor Cyan

# Double-check staging area before commit
$stagedCountNow = (git diff --cached --name-only 2>$null | Measure-Object).Count
if ($stagedCountNow -eq 0) {
    Write-Host "[ERROR] Staging area is empty! Nothing to commit." -ForegroundColor Red
    Write-Host "Please run the script again and select files to add." -ForegroundColor Yellow
    exit 1
}

Write-Host "Will execute:" -ForegroundColor Yellow
Write-Host "  git commit -m `"$commitMsg`"" -ForegroundColor White

Write-Host "`nStaged files:" -ForegroundColor Yellow
git diff --cached --stat

$finalConfirm = Read-Host "`nConfirm commit? (y/n)"
if ($finalConfirm -ne "y") {
    Write-Host "Cancelled" -ForegroundColor Yellow
    git reset HEAD
    exit 0
}

git commit -m "$commitMsg"
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Commit failed" -ForegroundColor Red
    exit 1
}
Write-Host "[OK] Commit successful!" -ForegroundColor Green

# ============================================================
# Step 8: Ask to push
# ============================================================
Write-Host "`n========== Push to Remote ==========" -ForegroundColor Cyan

if ($hasRemote) {
    $push = Read-Host "Push to remote? (y/n)"
    if ($push -eq "y") {
        $branch = git branch --show-current
        Write-Host "Pushing to origin/$branch ..." -ForegroundColor Yellow
        git push origin $branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[WARNING] Push failed, may need to pull first" -ForegroundColor Red
            Write-Host "Try: git pull origin $branch" -ForegroundColor Yellow
            exit 1
        }
        Write-Host "[OK] Push successful!" -ForegroundColor Green
    } else {
        Write-Host "[INFO] Skipped push, run later: git push origin $(git branch --show-current)" -ForegroundColor Yellow
    }
} else {
    Write-Host "[INFO] No remote configured, skipping push" -ForegroundColor Yellow
    Write-Host "Add remote: git remote add origin <url>" -ForegroundColor Yellow
}

Write-Host "`n========== Done ==========" -ForegroundColor Cyan
Write-Host "All operations completed!" -ForegroundColor Green