# 05 — Channel session config and launch preparation (mostly offline)
. "$PSScriptRoot\lib\test-helpers.ps1"
Write-SuiteHeader "05: Channel Session"

$root = Get-CohortVscodeRoot
if (-not $root) {
    Write-Host "  SKIP: cohort-vscode repo not found" -ForegroundColor Yellow
    exit 0
}

$mcpConfig = Join-Path $root "src\mcpConfig.ts"
$channelLauncher = Join-Path $root "src\channelSessionLauncher.ts"
$mcpContent = Get-Content $mcpConfig -Raw
$launcherContent = Get-Content $channelLauncher -Raw

# 1. MCP config server key format
Assert-True ($mcpContent -match "SERVER_KEY_PREFIX.*=.*'cohort-ch-'") "Server key prefix is cohort-ch-"

# 2. Launch script contains required Claude CLI flags
Assert-FileContains $mcpConfig "--dangerously-load-development-channels" "Launch has --dangerously-load-development-channels"
Assert-FileContains $mcpConfig "--dangerously-skip-permissions" "Launch has --dangerously-skip-permissions"
Assert-FileContains $mcpConfig "--allowedTools" "Launch has --allowedTools"
Assert-FileContains $mcpConfig "--model sonnet" "Launch has --model sonnet"

# 3. Launch uses ExecutionPolicy Bypass
Assert-FileContains $mcpConfig "ExecutionPolicy Bypass" "Launch uses ExecutionPolicy Bypass"

# 4. Duplicate launch prevention exists
Assert-True ($launcherContent -match "launchedChannels\.has\(") "ChannelSessionLauncher has dedup guard"
Assert-True ($launcherContent -match "launchedChannels\.add\(") "ChannelSessionLauncher marks channel as launched"

# 5. Stale entry pruning exists
Assert-True ($mcpContent -match "pruneStaleChannelMcpEntries|cohort-ch-.*delete") "Stale MCP entry pruning exists"

# 6. Permission profile fail-closed
Assert-True ($mcpContent -match "profile.*=.*'minimal'") "Fail-closed defaults to minimal profile"

# Run the existing Jest channel session tests
$jestOutput = & cmd /c "cd /d $root && npx jest --testPathPatterns channelSession --forceExit 2>&1"
$jestExitCode = $LASTEXITCODE
Assert-True ($jestExitCode -eq 0) "Jest channelSession tests pass" "exit code: $jestExitCode"

$allPassed = Write-Summary
if (-not $allPassed) { exit 1 }
