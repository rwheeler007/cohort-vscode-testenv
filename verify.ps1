# Quick verification script — run INSIDE the test workspace terminal.
# Checks the same things our portability tests check, but without Node/npm.
#
# Usage: .\verify.ps1

Write-Host "=== Cohort Fresh Install Verification ===" -ForegroundColor Cyan
Write-Host ""

# 1. Python
Write-Host "[1/8] Python..." -NoNewline
try {
    $pyVer = python --version 2>&1
    Write-Host " OK ($pyVer)" -ForegroundColor Green
} catch {
    Write-Host " FAIL (python not found)" -ForegroundColor Red
}

# 2. Cohort package
Write-Host "[2/8] Cohort package..." -NoNewline
try {
    $cohortVer = python -c "import cohort; print(cohort.__version__)" 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host " OK (v$cohortVer)" -ForegroundColor Green
    } else {
        Write-Host " FAIL (not installed)" -ForegroundColor Red
    }
} catch {
    Write-Host " FAIL (import error)" -ForegroundColor Red
}

# 3. Server deps
Write-Host "[3/8] Server deps (fastapi, uvicorn, pyyaml)..." -NoNewline
$serverOk = python -c "import fastapi; import uvicorn; import yaml; print('ok')" 2>&1
if ($serverOk -eq "ok") {
    Write-Host " OK" -ForegroundColor Green
} else {
    Write-Host " FAIL (run: pip install 'cohort[server]')" -ForegroundColor Red
}

# 4. Desktop deps
Write-Host "[4/8] Desktop deps (pyautogui, pillow)..." -NoNewline
$desktopOk = python -c "import pyautogui; from PIL import Image; print('ok')" 2>&1
if ($desktopOk -eq "ok") {
    Write-Host " OK" -ForegroundColor Green
} else {
    Write-Host " FAIL (run: pip install 'cohort[server]')" -ForegroundColor Red
}

# 5. Bun
Write-Host "[5/8] Bun..." -NoNewline
try {
    $bunVer = bun --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host " OK (v$bunVer)" -ForegroundColor Green
    } else {
        Write-Host " FAIL (not installed)" -ForegroundColor Red
    }
} catch {
    Write-Host " FAIL (not found)" -ForegroundColor Red
}

# 6. Claude CLI
Write-Host "[6/8] Claude CLI..." -NoNewline
try {
    $claudeVer = claude --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host " OK ($claudeVer)" -ForegroundColor Green
    } else {
        Write-Host " FAIL (not responding)" -ForegroundColor Red
    }
} catch {
    Write-Host " FAIL (not found)" -ForegroundColor Red
}

# 7. .cohort/ scaffolding
Write-Host "[7/8] .cohort/ directory..." -NoNewline
if (Test-Path ".cohort/config.json") {
    Write-Host " OK" -ForegroundColor Green
} else {
    Write-Host " NOT YET (open Cohort panel to scaffold)" -ForegroundColor Yellow
}

# 8. .mcp.json
Write-Host "[8/8] .mcp.json..." -NoNewline
if (Test-Path ".mcp.json") {
    $mcp = Get-Content ".mcp.json" | ConvertFrom-Json
    $servers = ($mcp.mcpServers | Get-Member -MemberType NoteProperty).Count
    if ($servers -gt 0) {
        $names = ($mcp.mcpServers | Get-Member -MemberType NoteProperty).Name -join ", "
        Write-Host " OK ($servers servers: $names)" -ForegroundColor Green
    } else {
        Write-Host " WARN (empty — no MCP servers)" -ForegroundColor Yellow
    }
} else {
    Write-Host " NOT YET (open Cohort panel to scaffold)" -ForegroundColor Yellow
}

# 9. settings.local.json
Write-Host ""
Write-Host "--- Claude Settings ---" -ForegroundColor Cyan
$settingsLocal = Join-Path $env:USERPROFILE ".claude\settings.local.json"
if (Test-Path $settingsLocal) {
    $sl = Get-Content $settingsLocal | ConvertFrom-Json
    $slServers = ($sl.mcpServers | Get-Member -MemberType NoteProperty -ErrorAction SilentlyContinue)
    if ($slServers) {
        $slNames = $slServers.Name -join ", "
        Write-Host "settings.local.json: $slNames" -ForegroundColor Green
        # Check for stale 'cohort' key
        if ($slServers.Name -contains "cohort") {
            Write-Host "  WARNING: stale 'cohort' key (should be 'cohort-api')" -ForegroundColor Yellow
        }
    } else {
        Write-Host "settings.local.json: no mcpServers" -ForegroundColor Yellow
    }
} else {
    Write-Host "settings.local.json: not found" -ForegroundColor Yellow
}

$settingsJson = Join-Path $env:USERPROFILE ".claude\settings.json"
if (Test-Path $settingsJson) {
    $sj = Get-Content $settingsJson | ConvertFrom-Json
    $channels = if ($sj.channelsEnabled) { "yes" } else { "no" }
    $mcpAll = if ($sj.enableAllProjectMcpServers) { "yes" } else { "no" }
    Write-Host "settings.json: channelsEnabled=$channels, enableAllProjectMcpServers=$mcpAll"
} else {
    Write-Host "settings.json: not found" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== Done ===" -ForegroundColor Cyan
