# 01 — Runtime dependency validation (offline)
. "$PSScriptRoot\lib\test-helpers.ps1"
Write-SuiteHeader "01: Runtime Dependencies"

# 1. Python reachable
try {
    $pyOut = python --version 2>&1
    Assert-True ($LASTEXITCODE -eq 0) "Python reachable" "$pyOut"
} catch {
    Assert-True $false "Python reachable" "python not on PATH"
}

# 2. Python >= 3.11
try {
    $ver = python -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>&1
    $parts = $ver.Trim().Split(".")
    $ok = ([int]$parts[0] -ge 3) -and ([int]$parts[1] -ge 11)
    Assert-True $ok "Python >= 3.11" "got $ver"
} catch {
    Assert-True $false "Python >= 3.11" "could not check"
}

# 3. cohort package importable
$cohortVer = python -c "import cohort; print(cohort.__version__)" 2>&1
Assert-True ($LASTEXITCODE -eq 0) "cohort package importable" "v$cohortVer"

# 4. cohort version >= 0.4.21
try {
    $ok = python -c "import cohort; v=list(map(int,cohort.__version__.split('.')[:3])); assert v>=[0,4,21]; print('ok')" 2>&1
    Assert-True ($ok.Trim() -eq "ok") "cohort >= 0.4.21" "v$cohortVer"
} catch {
    Assert-True $false "cohort >= 0.4.21" "version too old"
}

# 5. Server deps
$serverOk = python -c "import fastapi; import uvicorn; import yaml; print('ok')" 2>&1
Assert-True ($serverOk.Trim() -eq "ok") "Server deps (fastapi, uvicorn, pyyaml)"

# 6. Desktop deps
$desktopOk = python -c "import pyautogui; from PIL import Image; print('ok')" 2>&1
Assert-True ($desktopOk.Trim() -eq "ok") "Desktop deps (pyautogui, pillow)"

# 7. Bun reachable
try {
    $bunVer = bun --version 2>&1
    Assert-True ($LASTEXITCODE -eq 0) "Bun reachable" "v$bunVer"
} catch {
    Assert-True $false "Bun reachable" "bun not on PATH"
}

# 8. Claude CLI reachable
try {
    $claudeVer = claude --version 2>&1
    Assert-True ($LASTEXITCODE -eq 0) "Claude CLI reachable" "$claudeVer"
} catch {
    Assert-True $false "Claude CLI reachable" "claude not on PATH"
}

# 9. Node.js reachable
try {
    $nodeVer = node --version 2>&1
    Assert-True ($LASTEXITCODE -eq 0) "Node.js reachable" "$nodeVer"
} catch {
    Assert-True $false "Node.js reachable" "node not on PATH"
}

# 10. PowerShell ExecutionPolicy
$policy = Get-ExecutionPolicy
Assert-True ($policy -ne "Restricted") "ExecutionPolicy != Restricted" "current: $policy"

# 11. USERPROFILE env var
Assert-True ($null -ne $env:USERPROFILE -and $env:USERPROFILE -ne "") "USERPROFILE env var set" "$env:USERPROFILE"

# 12. APPDATA env var
Assert-True ($null -ne $env:APPDATA -and $env:APPDATA -ne "") "APPDATA env var set" "$env:APPDATA"

$allPassed = Write-Summary
if (-not $allPassed) { exit 1 }
