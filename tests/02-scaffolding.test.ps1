# 02 — .cohort/ scaffolding and .mcp.json generation (offline)
. "$PSScriptRoot\lib\test-helpers.ps1"
Write-SuiteHeader "02: Scaffolding"

$root = Get-CohortVscodeRoot
if (-not $root) {
    Write-Host "  SKIP: cohort-vscode repo not found" -ForegroundColor Yellow
    exit 0
}

# Run the existing Jest scaffolding tests (they use temp dirs)
$jestOutput = & cmd /c "cd /d $root && npx jest --testPathPatterns mcpConfig --forceExit 2>&1"
$jestExitCode = $LASTEXITCODE
Assert-True ($jestExitCode -eq 0) "Jest mcpConfig tests pass" "exit code: $jestExitCode"

# Verify source code patterns for scaffolding correctness

$mcpConfig = Join-Path $root "src\mcpConfig.ts"
$mcpContent = Get-Content $mcpConfig -Raw

# .mcp.json key is cohort-api
Assert-True ($mcpContent -match "'cohort-api'") ".mcp.json uses cohort-api key"

# .mcp.json has env block with COHORT_SERVER_URL
Assert-True ($mcpContent -match "COHORT_SERVER_URL") ".mcp.json entry has COHORT_SERVER_URL env"

# settings.local.json migration (stale cohort → cohort-api)
Assert-True ($mcpContent -match "delete.*'cohort'") "settings.local.json migrates stale cohort key"

# Python paths resolved to absolute (not bare 'python')
Assert-True ($mcpContent -match "where.*python|which.*python") "Python resolved via where/which"

# Bun paths resolved to absolute
Assert-True ($mcpContent -match "where bun|which bun") "Bun resolved via where/which"

$allPassed = Write-Summary
if (-not $allPassed) { exit 1 }
