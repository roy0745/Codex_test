param(
    [string]$RepoName,
    [string]$DefaultBranch = "main",
    [string]$GitUserName,
    [string]$GitUserEmail,
    [switch]$Private
)

$ErrorActionPreference = "Stop"

function Require-Command {
    param([string]$Name)

    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "Required command '$Name' is not available."
    }
}

function Resolve-GitHubCli {
    if (Get-Command gh -ErrorAction SilentlyContinue) {
        return "gh"
    }

    $fallbackPath = "C:\Program Files\GitHub CLI\gh.exe"
    if (Test-Path -LiteralPath $fallbackPath) {
        return $fallbackPath
    }

    throw "GitHub CLI is not available. Install it first."
}

Require-Command -Name "git"

$projectRoot = (Get-Location).Path

if ([string]::IsNullOrWhiteSpace($RepoName)) {
    $RepoName = Split-Path -Leaf $projectRoot
}

$gitUserName = $GitUserName
$gitUserEmail = $GitUserEmail

$insideRepo = $false
try {
    $insideRepo = (git rev-parse --is-inside-work-tree 2>$null) -eq "true"
} catch {
    $insideRepo = $false
}

if (-not $insideRepo) {
    git init | Out-Null
}

if (-not [string]::IsNullOrWhiteSpace($GitUserName)) {
    git config user.name $GitUserName
}

if (-not [string]::IsNullOrWhiteSpace($GitUserEmail)) {
    git config user.email $GitUserEmail
}

if ([string]::IsNullOrWhiteSpace($gitUserName)) {
    $gitUserName = git config user.name
}

if ([string]::IsNullOrWhiteSpace($gitUserEmail)) {
    $gitUserEmail = git config user.email
}

if ([string]::IsNullOrWhiteSpace($gitUserName)) {
    $gitUserName = git config --global user.name
}

if ([string]::IsNullOrWhiteSpace($gitUserEmail)) {
    $gitUserEmail = git config --global user.email
}

if ([string]::IsNullOrWhiteSpace($gitUserName) -or [string]::IsNullOrWhiteSpace($gitUserEmail)) {
    throw "Git identity is not configured. Pass -GitUserName and -GitUserEmail, or set them globally with 'git config --global user.name ""Your Name""' and 'git config --global user.email ""you@example.com""'."
}

$currentBranch = ""
try {
    $currentBranch = (git symbolic-ref --short HEAD 2>$null).Trim()
} catch {
    $currentBranch = ""
}

if ([string]::IsNullOrWhiteSpace($currentBranch)) {
    git checkout -b $DefaultBranch | Out-Null
} elseif ($currentBranch -ne $DefaultBranch) {
    git branch -M $DefaultBranch | Out-Null
}

if (-not (Test-Path -LiteralPath ".gitignore")) {
    @"
# Python
__pycache__/
*.py[cod]
.venv/
venv/

# Node
node_modules/

# OS/editor
.DS_Store
Thumbs.db
.vscode/
"@ | Set-Content -LiteralPath ".gitignore"
}

if (-not (Test-Path -LiteralPath "README.md")) {
    @"
# $RepoName

Project initialized for Git and GitHub sync.
"@ | Set-Content -LiteralPath "README.md"
}

git add -A
$hasStagedChanges = $false
try {
    git diff --cached --quiet
    $hasStagedChanges = $false
} catch {
    $hasStagedChanges = $true
}

if ($hasStagedChanges) {
    git commit -m "Initial project setup" | Out-Null
}

$gh = Resolve-GitHubCli

& $gh auth status | Out-Null

$hasOrigin = $false
try {
    $originUrl = (git remote get-url origin 2>$null).Trim()
    $hasOrigin = -not [string]::IsNullOrWhiteSpace($originUrl)
} catch {
    $hasOrigin = $false
}

if (-not $hasOrigin) {
    $visibilityFlag = if ($Private) { "--private" } else { "--public" }
    & $gh repo create $RepoName $visibilityFlag --source . --remote origin --push
} else {
    git push -u origin $DefaultBranch
}

Write-Host "Repository bootstrap complete for '$RepoName'."
