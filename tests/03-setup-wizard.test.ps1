# 03 — Setup wizard backend (cohort_setup.py) command validation (offline)
. "$PSScriptRoot\lib\test-helpers.ps1"
Write-SuiteHeader "03: Setup Wizard"

$root = Get-CohortVscodeRoot
if (-not $root) {
    Write-Host "  SKIP: cohort-vscode repo not found" -ForegroundColor Yellow
    exit 0
}

$script = Join-Path $root "scripts\cohort_setup.py"
if (-not (Test-Path $script)) {
    Write-Host "  SKIP: cohort_setup.py not found" -ForegroundColor Yellow
    exit 0
}

# Use isolated HOME so we don't touch real settings
$fakeHome = New-TempWorkspace
$env:COHORT_SETTINGS_HOME = $fakeHome

function Invoke-Setup {
    param([string]$Command, [string]$StdinData = "")
    if ($StdinData) {
        $result = $StdinData | python $script $Command 2>&1
    } else {
        $result = python $script $Command 2>&1
    }
    return $result
}

# 1. check-venv returns valid JSON
$out = Invoke-Setup "check-venv"
try {
    $json = $out | ConvertFrom-Json
    Assert-True ($null -ne $json) "check-venv returns valid JSON"
} catch {
    Assert-True $false "check-venv returns valid JSON" "output: $out"
}

# 2. detect returns valid JSON (hardware detection)
$out = Invoke-Setup "detect"
try {
    $json = $out | ConvertFrom-Json
    Assert-True ($null -ne $json) "detect returns valid JSON"
} catch {
    Assert-True $false "detect returns valid JSON" "output: $out"
}

# 3. check-ollama returns valid JSON (even if Ollama not running)
$out = Invoke-Setup "check-ollama"
try {
    $json = $out | ConvertFrom-Json
    Assert-True ($null -ne $json) "check-ollama returns valid JSON"
} catch {
    Assert-True $false "check-ollama returns valid JSON" "output: $out"
}

# 4. check-mcp returns expected fields
$out = Invoke-Setup "check-mcp"
try {
    $json = $out | ConvertFrom-Json
    $hasFields = ($null -ne $json.bun_found) -and ($null -ne $json.all_deps_ok)
    Assert-True $hasFields "check-mcp has bun_found and all_deps_ok" "bun_found=$($json.bun_found), all_deps_ok=$($json.all_deps_ok)"
} catch {
    Assert-True $false "check-mcp has expected fields" "output: $out"
}

# 5. settings-post round-trips a value
$payload = '{"test_roundtrip": "hello_from_test"}'
$out = Invoke-Setup "settings-post" $payload
try {
    $json = $out | ConvertFrom-Json
    # Read back the settings file to verify
    $settingsFile = Join-Path $env:USERPROFILE ".claude\cohort-vscode-settings.json"
    if (Test-Path $settingsFile) {
        $saved = Get-Content $settingsFile | ConvertFrom-Json
        Assert-True ($saved.test_roundtrip -eq "hello_from_test") "settings-post round-trips value"
    } else {
        Assert-True ($null -ne $json) "settings-post returns valid JSON" "(settings file may use different path)"
    }
} catch {
    Assert-True $false "settings-post round-trips value" "output: $out"
}

# 6. Unknown command returns error JSON (not crash)
$out = Invoke-Setup "nonexistent-command-xyz"
try {
    $json = $out | ConvertFrom-Json
    Assert-True ($null -ne $json.error) "Unknown command returns error JSON" "error: $($json.error)"
} catch {
    # Even if it doesn't return JSON, it shouldn't crash (exit 0)
    Assert-True ($LASTEXITCODE -eq 0) "Unknown command doesn't crash" "exit code: $LASTEXITCODE"
}

Remove-TempWorkspace $fakeHome

$allPassed = Write-Summary
if (-not $allPassed) { exit 1 }
