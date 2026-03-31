# Shared test utilities for Cohort integration tests.
# Source this at the top of every test script: . "$PSScriptRoot\lib\test-helpers.ps1"

$script:passed = 0
$script:failed = 0
$script:total  = 0
$script:results = @()

function Assert-True {
    param([bool]$Condition, [string]$Name, [string]$Detail = "")
    $script:total++
    if ($Condition) {
        $script:passed++
        $script:results += @{ name = $Name; status = "PASS"; detail = $Detail }
        Write-Host "  PASS  " -ForegroundColor Green -NoNewline
        if ($Detail) { Write-Host "$Name - $Detail" } else { Write-Host $Name }
    } else {
        $script:failed++
        $script:results += @{ name = $Name; status = "FAIL"; detail = $Detail }
        Write-Host "  FAIL  " -ForegroundColor Red -NoNewline
        if ($Detail) { Write-Host "$Name - $Detail" } else { Write-Host $Name }
    }
}

function Assert-Equal {
    param($Actual, $Expected, [string]$Name)
    Assert-True ($Actual -eq $Expected) $Name "expected '$Expected', got '$Actual'"
}

function Assert-FileExists {
    param([string]$Path, [string]$Name)
    Assert-True (Test-Path $Path) $Name "path: $Path"
}

function Assert-FileContains {
    param([string]$Path, [string]$Pattern, [string]$Name)
    if (-not (Test-Path $Path)) {
        Assert-True $false $Name "file not found: $Path"
        return
    }
    $content = Get-Content $Path -Raw
    Assert-True ($content -match $Pattern) $Name "pattern: $Pattern"
}

function Assert-FileNotContains {
    param([string]$Path, [string]$Pattern, [string]$Name)
    if (-not (Test-Path $Path)) {
        Assert-True $true $Name "file not found (OK for negative check)"
        return
    }
    $content = Get-Content $Path -Raw
    Assert-True ($content -notmatch $Pattern) $Name "should NOT match: $Pattern"
}

function Assert-JsonValid {
    param([string]$JsonString, [string]$Name)
    try {
        $null = $JsonString | ConvertFrom-Json
        Assert-True $true $Name
    } catch {
        Assert-True $false $Name "invalid JSON: $($_.Exception.Message)"
    }
}

function Assert-CommandExists {
    param([string]$Command, [string]$Name)
    $found = $null
    try { $found = Get-Command $Command -ErrorAction SilentlyContinue } catch {}
    Assert-True ($null -ne $found) $Name
}

function New-TempWorkspace {
    $dir = Join-Path $env:TEMP "cohort-test-$(Get-Random)"
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    return $dir
}

function Remove-TempWorkspace {
    param([string]$Path)
    if ($Path -and (Test-Path $Path)) {
        Remove-Item -Recurse -Force $Path -ErrorAction SilentlyContinue
    }
}

function Write-SuiteHeader {
    param([string]$Name)
    Write-Host ""
    Write-Host "=== $Name ===" -ForegroundColor Cyan
}

function Write-Summary {
    Write-Host ""
    Write-Host "---" -ForegroundColor DarkGray
    $color = if ($script:failed -eq 0) { "Green" } else { "Red" }
    Write-Host "  $($script:passed)/$($script:total) passed" -ForegroundColor $color
    if ($script:failed -gt 0) {
        Write-Host "  $($script:failed) FAILED:" -ForegroundColor Red
        foreach ($r in $script:results) {
            if ($r.status -eq "FAIL") {
                Write-Host "    - $($r.name)" -ForegroundColor Red
            }
        }
    }
    Write-Host ""
    return $script:failed -eq 0
}

function Get-CohortVscodeRoot {
    $candidates = @(
        "g:\cohort-vscode"
        (Join-Path $env:USERPROFILE "cohort-vscode")
    )
    # Also try relative to testenv
    $relative = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
    $relCandidate = Join-Path $relative "cohort-vscode"
    if ($relCandidate -notin $candidates) { $candidates += $relCandidate }

    foreach ($c in $candidates) {
        if (Test-Path $c) {
            $pkg = Join-Path $c "package.json"
            if (Test-Path $pkg) { return $c }
        }
    }
    return $null
}
