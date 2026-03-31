# Cohort Test Environment — Master Orchestrator
#
# Usage:
#   .\run-all.ps1                # run all suites
#   .\run-all.ps1 -Offline       # skip server-dependent tests (04)
#   .\run-all.ps1 -Suite 06      # run single suite
#   .\run-all.ps1 -CI            # JSON output for GitHub Actions

param(
    [switch]$Offline,
    [string]$Suite = "",
    [switch]$CI
)

$ErrorActionPreference = "Continue"
$testDir = $PSScriptRoot

# Ensure we're in the right directory for npm commands
$vscodeRoot = $null
$candidates = @("g:\cohort-vscode", (Join-Path (Join-Path $testDir "..") "cohort-vscode"))
foreach ($c in $candidates) {
    $resolved = Resolve-Path $c -ErrorAction SilentlyContinue
    if ($resolved -and (Test-Path (Join-Path $resolved "package.json"))) {
        $vscodeRoot = $resolved.Path
        break
    }
}
if ($vscodeRoot) {
    Push-Location $vscodeRoot
}

Write-Host ""
Write-Host "================================================" -ForegroundColor Cyan
Write-Host "  Cohort Test Environment" -ForegroundColor Cyan
Write-Host "  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor DarkGray
Write-Host "================================================" -ForegroundColor Cyan

$suites = @(
    @{ id = "01"; name = "Dependencies";    file = "01-deps.test.ps1";         offline = $true  }
    @{ id = "02"; name = "Scaffolding";     file = "02-scaffolding.test.ps1";  offline = $true  }
    @{ id = "03"; name = "Setup Wizard";    file = "03-setup-wizard.test.ps1"; offline = $true  }
    @{ id = "04"; name = "Server Lifecycle"; file = "04-server.test.ps1";      offline = $false }
    @{ id = "05"; name = "Channel Session"; file = "05-channel.test.ps1";      offline = $true  }
    @{ id = "06"; name = "Regression";      file = "06-regression.test.ps1";   offline = $true  }
)

$suiteResults = @()

foreach ($s in $suites) {
    # Filter by suite ID if specified
    if ($Suite -and $s.id -ne $Suite) { continue }

    # Skip server-dependent suites in offline mode
    if ($Offline -and -not $s.offline) {
        Write-Host ""
        Write-Host "=== $($s.id): $($s.name) ===" -ForegroundColor Cyan
        Write-Host "  SKIP (offline mode)" -ForegroundColor Yellow
        $suiteResults += @{ id = $s.id; name = $s.name; status = "SKIP" }
        continue
    }

    $scriptPath = Join-Path $testDir $s.file
    if (-not (Test-Path $scriptPath)) {
        Write-Host ""
        Write-Host "=== $($s.id): $($s.name) ===" -ForegroundColor Cyan
        Write-Host "  SKIP (file not found)" -ForegroundColor Yellow
        $suiteResults += @{ id = $s.id; name = $s.name; status = "SKIP" }
        continue
    }

    & powershell -ExecutionPolicy Bypass -File $scriptPath
    $exitCode = $LASTEXITCODE

    if ($exitCode -eq 0) {
        $suiteResults += @{ id = $s.id; name = $s.name; status = "PASS" }
    } else {
        $suiteResults += @{ id = $s.id; name = $s.name; status = "FAIL" }
    }
}

if ($vscodeRoot) { Pop-Location }

# Summary
Write-Host ""
Write-Host "================================================" -ForegroundColor Cyan
Write-Host "  Summary" -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""

foreach ($r in $suiteResults) {
    $color = switch ($r.status) {
        "PASS" { "Green" }
        "FAIL" { "Red" }
        "SKIP" { "Yellow" }
    }
    $icon = switch ($r.status) {
        "PASS" { "OK" }
        "FAIL" { "XX" }
        "SKIP" { "--" }
    }
    Write-Host "  [$icon] $($r.id): $($r.name)" -ForegroundColor $color
}

$failCount = ($suiteResults | Where-Object { $_.status -eq "FAIL" }).Count
Write-Host ""
if ($failCount -eq 0) {
    Write-Host "  All suites passed!" -ForegroundColor Green
} else {
    Write-Host "  $failCount suite(s) FAILED" -ForegroundColor Red
}

if ($CI) {
    $jsonOut = $suiteResults | ConvertTo-Json -Depth 5
    $resultsDir = Join-Path $testDir "results"
    New-Item -ItemType Directory -Path $resultsDir -Force | Out-Null
    Set-Content -Path (Join-Path $resultsDir "summary.json") -Value $jsonOut
    Write-Host "  JSON results written to tests/results/summary.json"
}

Write-Host ""
exit $(if ($failCount -eq 0) { 0 } else { 1 })
