# 06 — Regression guards for Natalie deployment bugs (offline, source scanning)
. "$PSScriptRoot\lib\test-helpers.ps1"
Write-SuiteHeader "06: Regression Guards"

$root = Get-CohortVscodeRoot
if (-not $root) {
    Write-Host "  SKIP: cohort-vscode repo not found" -ForegroundColor Yellow
    exit 0
}

$mcpConfig     = Join-Path $root "src\mcpConfig.ts"
$cohortPanel   = Join-Path $root "src\panels\cohortPanel.ts"
$serverManager = Join-Path $root "src\serverManager.ts"
$mcpClient     = Join-Path $root "src\mcpClient.ts"
$extensionTs   = Join-Path $root "src\extension.ts"
$cohortJs      = Join-Path $root "webview\cohort.js"

# REG-001: strictEnv passthrough includes USERPROFILE
Assert-FileContains $mcpConfig "'USERPROFILE'" "REG-001: strictEnv passes USERPROFILE"

# REG-002: ExecutionPolicy Bypass on launch
Assert-FileContains $mcpConfig "ExecutionPolicy Bypass" "REG-002: ExecutionPolicy Bypass"

# REG-003: MCP key is cohort-api (not bare cohort)
Assert-FileContains $mcpConfig "'cohort-api'" "REG-003: MCP key is cohort-api"

# REG-004: Panel poller removed (no _pollLaunchQueue)
Assert-FileNotContains $cohortPanel "_pollLaunchQueue" "REG-004: No panel launch poller"

# REG-005: windowsHide on Python spawns
Assert-FileContains $serverManager "windowsHide:\s*true" "REG-005a: windowsHide on serverManager"
Assert-FileContains $mcpClient "windowsHide:\s*true" "REG-005b: windowsHide on mcpClient"

# REG-006: execution_backend forced to channel
Assert-FileContains $extensionTs "execution_backend.*=.*'channel'" "REG-006: execution_backend forced to channel"

# REG-007: Mention regex supports hyphens
Assert-FileContains $cohortJs '\[\\w-\]' "REG-007: Mention regex supports hyphens (cohort.js)"

# REG-008: channelsEnabled written to Claude settings
Assert-FileContains $mcpConfig "channelsEnabled" "REG-008: channelsEnabled in Claude settings"

# REG-009: Channel sessions don't resume (fresh start)
Assert-FileContains $mcpConfig "resumeArg = ''" "REG-009: No resume arg (fresh sessions)"

# REG-010: Confirm is single Enter (no "1" keystroke)
Assert-FileNotContains $mcpConfig "sendText\('1'" "REG-010: No explicit '1' keystroke in confirm"

$allPassed = Write-Summary
if (-not $allPassed) { exit 1 }
