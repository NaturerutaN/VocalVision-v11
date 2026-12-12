[CmdletBinding()]
param(
    [string]$RepoName = "VocalVision-v11"
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

$ghCommand = Get-Command gh -ErrorAction SilentlyContinue
if ($ghCommand) {
    $gh = $ghCommand.Source
}
else {
    $gh = Join-Path $env:LOCALAPPDATA "Programs\GitHub CLI\bin\gh.exe"
}

if (-not (Test-Path -LiteralPath $gh)) {
    throw "GitHub CLI is not installed."
}

& $gh auth status *> $null
if ($LASTEXITCODE -ne 0) {
    throw "GitHub CLI is not signed in."
}

$login = (& $gh api user --jq .login).Trim()
$userId = (& $gh api user --jq .id).Trim()

if (-not (Test-Path -LiteralPath ".git")) {
    git init -b main
}

git config user.name $login
git config user.email "$userId+$login@users.noreply.github.com"
git add .

if (git status --porcelain) {
    git commit -m "Add VocalVision v11 free iOS build pipeline"
}

if ((git remote) -notcontains "origin") {
    & $gh repo create $RepoName --public --source . --remote origin --push
}
else {
    git push -u origin main
}

if ($LASTEXITCODE -ne 0) {
    throw "Publishing failed."
}

Write-Host "https://github.com/$login/$RepoName/actions"
