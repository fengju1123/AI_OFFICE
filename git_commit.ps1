# ============================================================
# Git 安全提交脚本 (个人开发者版)
# 功能：问答式交互提交代码到 GitHub
# 使用：在项目目录下运行 .\git_commit.ps1
# ============================================================

$ErrorActionPreference = "Stop"

# ============================================================
# 第一步：检查是否在 Git 仓库中
# ============================================================
Write-Host ""
Write-Host "========== Git 安全提交助手 ==========" -ForegroundColor Cyan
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
# 第二步：检查敏感文件（安全防护）
# ============================================================
Write-Host ""
Write-Host "正在检查敏感文件..." -ForegroundColor Yellow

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
# 第三步：显示当前状态
# ============================================================
Write-Host ""
Write-Host "========== 当前仓库状态 ==========" -ForegroundColor Cyan
git status --short

$hasRemote = git remote | Select-String "origin"

if ($allFiles.Count -eq 0) {
    Write-Host ""
    Write-Host "[提示] 工作区干净，没有待提交的修改" -ForegroundColor Yellow
    
    # 检查是否有未推送的 commit
    if ($hasRemote) {
        Write-Host "正在检查是否有未推送的提交..." -ForegroundColor Yellow
        $branch = git branch --show-current
        try {
            $unpushedCount = [int](git rev-list "@{u}..HEAD" --count 2>$null)
        } catch {
            $unpushedCount = 0
        }
        
        if ($unpushedCount -gt 0) {
            Write-Host "[发现] 有 $unpushedCount 个提交未推送到远程" -ForegroundColor Yellow
            Write-Host ""
            Write-Host "未推送的提交：" -ForegroundColor Cyan
            git log "@{u}..HEAD" --oneline
            
            $pushNow = Read-Host "是否立即推送到 GitHub？(y/n)"
            if ($pushNow -eq "y") {
                Write-Host ""
                Write-Host "正在推送到 origin/$branch ..." -ForegroundColor Yellow
                git push origin $branch
                if ($LASTEXITCODE -ne 0) {
                    Write-Host "[警告] 推送失败，请检查网络连接" -ForegroundColor Red
                    Write-Host "可稍后手动执行: git push origin $branch" -ForegroundColor Yellow
                    exit 1
                }
                Write-Host "[OK] 推送成功！" -ForegroundColor Green
            } else {
                Write-Host "[提示] 稍后可手动推送: git push origin $branch" -ForegroundColor Yellow
            }
        } else {
            Write-Host "[OK] 所有提交已同步到远程仓库" -ForegroundColor Green
        }
    } else {
        Write-Host "[提示] 未配置远程仓库" -ForegroundColor Yellow
        Write-Host "添加远程仓库: git remote add origin <仓库地址>" -ForegroundColor Yellow
    }
    
    Write-Host ""
    Write-Host "========== 完成 ==========" -ForegroundColor Cyan
    exit 0
}

# 有修改需要处理
Write-Host ""
Write-Host "待处理文件列表：" -ForegroundColor Yellow
Write-Host "  修改的文件: $($modifiedFiles.Count)" -ForegroundColor White
Write-Host "  已暂存文件: $($stagedFiles.Count)" -ForegroundColor White
Write-Host "  新文件:     $($untrackedFiles.Count)" -ForegroundColor White

# ============================================================
# 第四步：询问是否拉取远程更新
# ============================================================
Write-Host ""
Write-Host "========== 远程同步 ==========" -ForegroundColor Cyan

if ($hasRemote) {
    Write-Host "远程仓库: $(git remote get-url origin)" -ForegroundColor Yellow
    $pullFirst = Read-Host "是否先拉取远程更新？（推荐）(y/n)"
    
    if ($pullFirst -eq "y") {
        Write-Host ""
        Write-Host "正在拉取远程更新..." -ForegroundColor Yellow
        $branch = git branch --show-current
        git pull origin $branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[警告] 拉取失败或存在冲突，请手动解决后再提交" -ForegroundColor Red
            exit 1
        }
        Write-Host "[OK] 远程更新已同步" -ForegroundColor Green
    }
} else {
    Write-Host "[提示] 未配置远程仓库，跳过同步" -ForegroundColor Yellow
}

# ============================================================
# 第五步：选择要提交的文件
# ============================================================
Write-Host ""
Write-Host "========== 选择提交文件 ==========" -ForegroundColor Cyan

Write-Host "请选择添加方式："
Write-Host "  1. 添加所有文件（快速模式）"
Write-Host "  2. 逐个确认文件（安全模式）"
Write-Host "  3. 手动输入文件名"
$addMode = Read-Host "请选择 (1/2/3)"

$filesToAdd = @()

switch ($addMode) {
    "1" {
        Write-Host ""
        Write-Host "[快速模式] 将添加所有修改的文件" -ForegroundColor Yellow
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
        Write-Host ""
        Write-Host "[安全模式] 逐个确认文件" -ForegroundColor Yellow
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
        $safeStagedCount = (git diff --cached --name-only 2>$null | Measure-Object).Count
        if ($safeStagedCount -eq 0) {
            Write-Host "[警告] 没有文件被暂存" -ForegroundColor Yellow
            $retryAdd = Read-Host "重新选择文件？(y/n)"
            if ($retryAdd -eq "y") {
                & $PSCommandPath
                exit 0
            } else {
                Write-Host "已取消" -ForegroundColor Yellow
                exit 0
            }
        }
    }
    "3" {
        Write-Host ""
        Write-Host "[手动模式] 请输入文件名（多个文件用空格分隔）" -ForegroundColor Yellow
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
# 验证暂存区
# ============================================================
Write-Host ""
Write-Host "正在验证暂存区..." -ForegroundColor Yellow
$stagedCount = (git diff --cached --name-only 2>$null | Measure-Object).Count

if ($stagedCount -eq 0) {
    Write-Host "[错误] 暂存区为空，没有文件可提交！" -ForegroundColor Red
    Write-Host "可能原因：" -ForegroundColor Yellow
    Write-Host "  - 文件选择被取消" -ForegroundColor White
    Write-Host "  - 文件已提交" -ForegroundColor White
    Write-Host "  - git add 命令失败" -ForegroundColor White
    Write-Host ""
    Write-Host "请检查: git status" -ForegroundColor Yellow
    exit 1
}

Write-Host "[OK] $stagedCount 个文件已暂存，准备提交" -ForegroundColor Green

# ============================================================
# 第六步：输入提交信息
# ============================================================
Write-Host ""
Write-Host "========== 提交信息 ==========" -ForegroundColor Cyan

Write-Host "快捷提交类型："
Write-Host "  1. feat     - 新增功能"
Write-Host "  2. fix      - 修复问题"
Write-Host "  3. docs     - 文档更新"
Write-Host "  4. refactor - 代码重构"
Write-Host "  5. 自定义提交信息"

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
# 第七步：最终确认
# ============================================================
Write-Host ""
Write-Host "========== 最终确认 ==========" -ForegroundColor Cyan

$stagedCountNow = (git diff --cached --name-only 2>$null | Measure-Object).Count
if ($stagedCountNow -eq 0) {
    Write-Host "[错误] 暂存区为空！没有内容可提交。" -ForegroundColor Red
    Write-Host "请重新运行脚本并选择要添加的文件。" -ForegroundColor Yellow
    exit 1
}

Write-Host "即将执行以下操作：" -ForegroundColor Yellow
Write-Host "  git commit -m `"$commitMsg`"" -ForegroundColor White

Write-Host ""
Write-Host "暂存区文件：" -ForegroundColor Yellow
git diff --cached --stat

$finalConfirm = Read-Host "确认提交？(y/n)"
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
# 第八步：推送到 GitHub
# ============================================================
Write-Host ""
Write-Host "========== 推送到 GitHub ==========" -ForegroundColor Cyan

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
        $currentBranch = git branch --show-current
        Write-Host "[提示] 已跳过推送，稍后可执行: git push origin $currentBranch" -ForegroundColor Yellow
    }
} else {
    Write-Host "[提示] 未配置远程仓库，跳过推送" -ForegroundColor Yellow
    Write-Host "添加远程仓库: git remote add origin <仓库地址>" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "========== 完成 ==========" -ForegroundColor Cyan
Write-Host "所有操作已完成！" -ForegroundColor Green