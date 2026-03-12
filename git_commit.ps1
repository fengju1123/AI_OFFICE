# ============================================================
# Git Safe Commit Script (Personal Developer Version)
# Function: Interactive commit to GitHub
# Usage: Run .\git_commit.ps1 in project directory
# ============================================================

$ErrorActionPreference = "Stop"

# ============================================================
# Step 1: Check if in Git repository
# ============================================================
Write-Host "`n========== Git 安全提交助手 ==========" -ForegroundColor Cyan
Write-Host "正在检查 Git 仓库状态..." -ForegroundColor Yellow

try {
    $isGitRepo = git rev-parse --is-inside-work-tree 2>$null
    if ($isGitRepo -ne "true") {
        Write-Host "[错误] 当前目录不是 Git 仓库！" -ForegroundColor Red
        Write-Host "请先运行: git init" -ForegroundColor Yellow
        exit 1
    }
    Write-Host "[OK] 已检测到 Git 仓库" -ForegroundColor Green
} catch {
    Write-Host "[错误] Git 未安装或未配置" -ForegroundColor Red
    exit 1
}

# ============================================================
# Step 2: Check for sensitive files (Security)
# ============================================================
Write-Host "`n正在检查敏感文件..." -ForegroundColor Yellow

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
    Write-Host "[警告] 检测到可能的敏感文件：" -ForegroundColor Red
    foreach ($f in $warningFiles) {
        Write-Host "  - $f" -ForegroundColor Red
    }
    $continueAnyway = Read-Host "是否继续？(y/n)"
    if ($continueAnyway -ne "y") {
        Write-Host "已取消。" -ForegroundColor Yellow
        exit 0
    }
} else {
    Write-Host "[OK] 未检测到敏感文件" -ForegroundColor Green
}

# ============================================================
# Step 3: Show current status
# ============================================================
Write-Host "`n========== 当前仓库状态 ==========" -ForegroundColor Cyan
git status --short

if ($allFiles.Count -eq 0) {
    Write-Host "`n[提示] 工作区干净，没有待提交的修改" -ForegroundColor Yellow
    
    # Check for unpushed commits
    if ($hasRemote) {
        Write-Host "Checking for unpushed commits..." -ForegroundColor Yellow
        $branch = git branch --show-current
        try {
            $unpushedCount = [int](git rev-list "@{u}..HEAD" --count 2>$null)
        } catch {
            $unpushedCount = 0
        }
        
        if ($unpushedCount -gt 0) {
            Write-Host "[INFO] Found $unpushedCount unpushed commit(s)" -ForegroundColor Yellow
            Write-Host "`nUnpushed commits:" -ForegroundColor Cyan
            git log "@{u}..HEAD" --oneline
            
            $pushNow = Read-Host "`nPush to GitHub now? (y/n)"
            if ($pushNow -eq "y") {
                Write-Host "`nPushing to origin/$branch ..." -ForegroundColor Yellow
                git push origin $branch
                if ($LASTEXITCODE -ne 0) {
                    Write-Host "[WARNING] Push failed, check network connection" -ForegroundColor Red
                    Write-Host "Try later: git push origin $branch" -ForegroundColor Yellow
                    exit 1
                }
                Write-Host "[OK] Push successful!" -ForegroundColor Green
            } else {
                Write-Host "[INFO] Push later: git push origin $branch" -ForegroundColor Yellow
            }
        } else {
            Write-Host "[OK] All commits are synced with remote" -ForegroundColor Green
        }
    } else {
        Write-Host "[INFO] No remote configured" -ForegroundColor Yellow
        Write-Host "Add remote: git remote add origin <url>" -ForegroundColor Yellow
    }
    
    Write-Host "`n========== Done ==========" -ForegroundColor Cyan
    exit 0
}

Write-Host "`n待处理文件列表：" -ForegroundColor Yellow
Write-Host "  修改的文件: $($modifiedFiles.Count)" -ForegroundColor White
Write-Host "  已暂存文件: $($stagedFiles.Count)" -ForegroundColor White
Write-Host "  新文件:     $($untrackedFiles.Count)" -ForegroundColor White

# ============================================================
# Step 4: Ask to pull remote updates
# ============================================================
Write-Host "`n========== 远程同步 ==========" -ForegroundColor Cyan

$hasRemote = git remote | Select-String "origin"
if ($hasRemote) {
    Write-Host "远程仓库: $(git remote get-url origin)" -ForegroundColor Yellow
    $pullFirst = Read-Host "是否先拉取远程更新？（推荐）(y/n)"
    
    if ($pullFirst -eq "y") {
        Write-Host "`n正在拉取远程更新..." -ForegroundColor Yellow
        $branch = git branch --show-current
        git pull origin $branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[警告] 拉取失败或存在冲突，请手动解决" -ForegroundColor Red
            exit 1
        }
        Write-Host "[OK] 远程更新已同步" -ForegroundColor Green
    }
} else {
    Write-Host "[提示] 未配置远程仓库，跳过同步" -ForegroundColor Yellow
}

# ============================================================
# Step 5: Select files to commit
# ============================================================
Write-Host "`n========== 选择提交文件 ==========" -ForegroundColor Cyan

$addMode = Read-Host @"
请选择添加方式：
  1. 添加所有文件（快速模式）
  2. 逐个确认文件（安全模式）
  3. 手动输入文件名
请选择 (1/2/3)
"@

$filesToAdd = @()

switch ($addMode) {
    "1" {
        Write-Host "`n[快速模式] 将添加所有修改的文件" -ForegroundColor Yellow
        $confirm = Read-Host "确认添加所有文件？(y/n)"
        if ($confirm -eq "y") {
            git add .
            Write-Host "[OK] 已添加所有文件" -ForegroundColor Green
        } else {
            Write-Host "已取消" -ForegroundColor Yellow
            exit 0
        }
    }
    "2" {
        Write-Host "`n[安全模式] 逐个确认文件" -ForegroundColor Yellow
        foreach ($file in $allFiles) {
            $add = Read-Host "添加 '$file'？(y/n/a=全部添加/q=退出)"
            if ($add -eq "y") {
                git add $file
                if ($LASTEXITCODE -eq 0) {
                    $filesToAdd += $file
                    Write-Host "  已添加: $file" -ForegroundColor Green
                } else {
                    Write-Host "  添加失败: $file" -ForegroundColor Red
                }
            } elseif ($add -eq "a") {
                git add .
                Write-Host "[OK] 已添加所有剩余文件" -ForegroundColor Green
                break
            } elseif ($add -eq "q") {
                Write-Host "已取消" -ForegroundColor Yellow
                exit 0
            }
        }
        # Check if any files were actually staged
        $safeStagedCount = (git diff --cached --name-only 2>$null | Measure-Object).Count
        if ($safeStagedCount -eq 0) {
            Write-Host "[警告] 没有文件被暂存" -ForegroundColor Yellow
            $retryAdd = Read-Host "重新选择文件？(y/n)"
            if ($retryAdd -eq "y") {
                # Recursively call the script again
                & $PSCommandPath
                exit 0
            } else {
                Write-Host "已取消" -ForegroundColor Yellow
                exit 0
            }
        }
    }
    "3" {
        Write-Host "`n[手动模式] 请输入文件名（多个文件用空格分隔）" -ForegroundColor Yellow
        $inputFiles = Read-Host "文件名"
        git add $inputFiles.Split(" ")
        Write-Host "[OK] 已添加指定文件" -ForegroundColor Green
    }
    default {
        Write-Host "[错误] 无效选择" -ForegroundColor Red
        exit 1
    }
}

# ============================================================
# Step 5.5: Verify staging area (CRITICAL FIX)
# ============================================================
Write-Host "`n正在验证暂存区..." -ForegroundColor Yellow
$stagedCount = (git diff --cached --name-only 2>$null | Measure-Object).Count

if ($stagedCount -eq 0) {
    Write-Host "[错误] 暂存区为空，没有文件可提交！" -ForegroundColor Red
    Write-Host "可能原因：" -ForegroundColor Yellow
    Write-Host "  - 文件选择被取消" -ForegroundColor White
    Write-Host "  - 文件已提交" -ForegroundColor White
    Write-Host "  - git add 命令失败" -ForegroundColor White
    Write-Host "`n请检查: git status" -ForegroundColor Yellow
    exit 1
}

Write-Host "[OK] $stagedCount 个文件已暂存，准备提交" -ForegroundColor Green

# ============================================================
# Step 6: Enter commit message
# ============================================================
Write-Host "`n========== 提交信息 ==========" -ForegroundColor Cyan

Write-Host @"
快捷提交类型：
  1. feat     - 新增功能
  2. fix      - 修复问题
  3. docs     - 文档更新
  4. refactor - 代码重构
  5. 自定义提交信息
"@

$commitChoice = Read-Host "请选择类型 (1-5)"

switch ($commitChoice) {
    "1" {
        $desc = Read-Host "请输入功能描述"
        $commitMsg = "feat: $desc"
    }
    "2" {
        $desc = Read-Host "请输入修复描述"
        $commitMsg = "fix: $desc"
    }
    "3" {
        $desc = Read-Host "请输入文档描述"
        $commitMsg = "docs: $desc"
    }
    "4" {
        $desc = Read-Host "请输入重构描述"
        $commitMsg = "refactor: $desc"
    }
    default {
        $commitMsg = Read-Host "请输入完整提交信息"
    }
}

if ([string]::IsNullOrWhiteSpace($commitMsg)) {
    Write-Host "[错误] 提交信息不能为空" -ForegroundColor Red
    exit 1
}

# ============================================================
# Step 7: Final confirmation
# ============================================================
Write-Host "`n========== 最终确认 ==========" -ForegroundColor Cyan

# Double-check staging area before commit
$stagedCountNow = (git diff --cached --name-only 2>$null | Measure-Object).Count
if ($stagedCountNow -eq 0) {
    Write-Host "[错误] 暂存区为空！没有内容可提交。" -ForegroundColor Red
    Write-Host "请重新运行脚本并选择要添加的文件。" -ForegroundColor Yellow
    exit 1
}

Write-Host "即将执行以下操作：" -ForegroundColor Yellow
Write-Host "  git commit -m `"$commitMsg`"" -ForegroundColor White

Write-Host "`n暂存区文件：" -ForegroundColor Yellow
git diff --cached --stat

$finalConfirm = Read-Host "`n确认提交？(y/n)"
if ($finalConfirm -ne "y") {
    Write-Host "已取消" -ForegroundColor Yellow
    git reset HEAD
    exit 0
}

git commit -m "$commitMsg"
if ($LASTEXITCODE -ne 0) {
    Write-Host "[错误] 提交失败" -ForegroundColor Red
    exit 1
}
Write-Host "[OK] 提交成功！" -ForegroundColor Green

# ============================================================
# Step 8: Ask to push
# ============================================================
Write-Host "`n========== 推送到 GitHub ==========" -ForegroundColor Cyan

if ($hasRemote) {
    $push = Read-Host "是否推送到 GitHub？(y/n)"
    if ($push -eq "y") {
        $branch = git branch --show-current
        Write-Host "正在推送到 origin/$branch ..." -ForegroundColor Yellow
        git push origin $branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[警告] 推送失败，可能需要先拉取远程更新" -ForegroundColor Red
            Write-Host "请尝试: git pull origin $branch" -ForegroundColor Yellow
            exit 1
        }
        Write-Host "[OK] 推送成功！" -ForegroundColor Green
    } else {
        Write-Host "[提示] 已跳过推送，稍后可执行: git push origin $(git branch --show-current)" -ForegroundColor Yellow
    }
} else {
    Write-Host "[提示] 未配置远程仓库，跳过推送" -ForegroundColor Yellow
    Write-Host "添加远程仓库: git remote add origin <仓库地址>" -ForegroundColor Yellow
}

Write-Host "`n========== 完成 ==========" -ForegroundColor Cyan
Write-Host "所有操作已完成！" -ForegroundColor Green