param(
    [string]$Message
)

$ErrorActionPreference = "Stop"

function Fail($Text) {
    throw $Text
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Fail "Git is not installed."
}

$insideRepo = $false
try {
    $insideRepo = (git rev-parse --is-inside-work-tree 2>$null) -eq "true"
} catch {
    $insideRepo = $false
}

if (-not $insideRepo) {
    Fail "This folder is not a Git repository. Run scripts/bootstrap-github-project.ps1 first."
}

$remoteName = ""
try {
    $remoteName = (git remote 2>$null | Select-Object -First 1).Trim()
} catch {
    $remoteName = ""
}

if ([string]::IsNullOrWhiteSpace($remoteName)) {
    Fail "No Git remote is configured yet. Run scripts/bootstrap-github-project.ps1 after installing and authenticating GitHub CLI."
}

if ([string]::IsNullOrWhiteSpace($Message)) {
    $Message = "Sync: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
}

git add -A

$hasChanges = $false
try {
    git diff --cached --quiet
    $hasChanges = $false
} catch {
    $hasChanges = $true
}

if (-not $hasChanges) {
    Write-Host "No changes to commit."
    exit 0
}

git commit -m $Message | Out-Null

$branch = (git symbolic-ref --short HEAD).Trim()
git push origin $branch

Write-Host "Changes committed and pushed to '$remoteName/$branch'."
