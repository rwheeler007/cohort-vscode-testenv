# Launch VS Code with a completely clean environment.
# Simulates a fresh user install — no extensions, no settings, no cached state.
#
# Usage: .\launch-clean.ps1
#        .\launch-clean.ps1 -Reset   # wipe and start fresh

param([switch]$Reset)

$testEnv = Split-Path -Parent $MyInvocation.MyCommand.Path
$userData = Join-Path $testEnv "user-data"
$extDir   = Join-Path $testEnv "extensions"
$workspace = Join-Path $testEnv "workspace"

if ($Reset) {
    Write-Host "[testenv] Wiping user-data and extensions..."
    Remove-Item -Recurse -Force $userData -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $extDir -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force (Join-Path $workspace ".cohort") -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force (Join-Path $workspace ".mcp.json") -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force (Join-Path $workspace ".claude") -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force (Join-Path $workspace "CLAUDE.md") -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Path $userData -Force | Out-Null
    New-Item -ItemType Directory -Path $extDir -Force | Out-Null
    Write-Host "[testenv] Clean slate ready."
}

# Find the real VS Code CLI (the .cmd wrapper, not the node shim)
$codeBin = Get-Command code.cmd -ErrorAction SilentlyContinue
if (-not $codeBin) {
    $codeBin = Get-Command code -ErrorAction SilentlyContinue
}
$codeCmd = $codeBin.Source

# Install the Cohort extension from marketplace into the isolated env
$cohortExt = Get-ChildItem $extDir -Directory -Filter "cohort-ai.cohort-vscode-*" -ErrorAction SilentlyContinue
if (-not $cohortExt) {
    Write-Host "[testenv] Installing Cohort extension..."
    & $codeCmd --extensions-dir $extDir --install-extension cohort-ai.cohort-vscode
}

Write-Host "[testenv] Launching isolated VS Code..."
Write-Host "  user-data: $userData"
Write-Host "  extensions: $extDir"
Write-Host "  workspace: $workspace"
Write-Host ""
Write-Host "This instance has NO access to your normal VS Code settings,"
Write-Host "extensions, or cached state. It simulates a fresh install."

& $codeCmd --user-data-dir $userData --extensions-dir $extDir $workspace
