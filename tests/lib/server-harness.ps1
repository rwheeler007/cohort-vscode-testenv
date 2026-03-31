# Server lifecycle helpers for integration tests.
# Source after test-helpers.ps1

function Start-CohortServer {
    param([int]$Port = 15100, [string]$DataDir)
    if (-not $DataDir) {
        $DataDir = New-TempWorkspace
    }
    $agentsDir = Join-Path (Get-CohortVscodeRoot) "agents"
    $env:COHORT_AGENTS_DIR = $agentsDir
    $env:COHORT_AGENTS_API_URL = ""

    $proc = Start-Process -FilePath "python" -ArgumentList @(
        "-m", "cohort", "serve",
        "--host", "127.0.0.1",
        "--port", $Port,
        "--data-dir", $DataDir
    ) -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $DataDir "server-stdout.log") -RedirectStandardError (Join-Path $DataDir "server-stderr.log")

    # Wait for health
    $healthy = $false
    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Milliseconds 500
        try {
            $resp = Invoke-RestMethod -Uri "http://127.0.0.1:$Port/health" -TimeoutSec 2 -ErrorAction SilentlyContinue
            if ($resp) { $healthy = $true; break }
        } catch {}
    }

    return @{
        Process = $proc
        Port    = $Port
        DataDir = $DataDir
        Healthy = $healthy
    }
}

function Stop-CohortServer {
    param($Server)
    if ($Server.Process -and -not $Server.Process.HasExited) {
        try { Stop-Process -Id $Server.Process.Id -Force -ErrorAction SilentlyContinue } catch {}
        Start-Sleep -Seconds 1
    }
    # Cleanup data dir
    Remove-TempWorkspace $Server.DataDir
}

function Invoke-CohortApi {
    param(
        [int]$Port = 15100,
        [string]$Method = "GET",
        [string]$Path,
        $Body = $null
    )
    $url = "http://127.0.0.1:$Port$Path"
    $params = @{
        Uri         = $url
        Method      = $Method
        ContentType = "application/json"
        TimeoutSec  = 10
    }
    if ($Body) {
        $params.Body = ($Body | ConvertTo-Json -Depth 10)
    }
    try {
        return Invoke-RestMethod @params
    } catch {
        return @{ error = $_.Exception.Message }
    }
}
