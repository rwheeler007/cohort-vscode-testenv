# 04 -- Server lifecycle and MCP tool smoke tests (requires Python + cohort)
. "$PSScriptRoot\lib\test-helpers.ps1"
. "$PSScriptRoot\lib\server-harness.ps1"
Write-SuiteHeader "04: Server Lifecycle"

$port = 15100
$server = $null

try {
    # 1. Server starts
    $server = Start-CohortServer -Port $port
    Assert-True $server.Healthy "Server starts and responds to /health"

    if (-not $server.Healthy) {
        Write-Host "  Server failed to start -- skipping remaining tests" -ForegroundColor Yellow
        $logFile = Join-Path $server.DataDir "server-stderr.log"
        if (Test-Path $logFile) {
            Write-Host "  Server stderr:" -ForegroundColor DarkGray
            Get-Content $logFile | Select-Object -Last 10 | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
        }
        Write-Summary
        exit 1
    }

    # 2. List channels
    $channels = Invoke-CohortApi -Port $port -Path "/api/channels"
    Assert-True ($null -ne $channels -and -not $channels.error) "List channels returns data"

    # 3. List agents
    $agents = Invoke-CohortApi -Port $port -Path "/api/agents"
    Assert-True ($null -ne $agents -and -not $agents.error) "List agents returns data"

    # 4. Create channel
    $chName = "test-smoke-$(Get-Random)"
    $createResult = Invoke-CohortApi -Port $port -Method "POST" -Path "/api/channels" -Body @{
        name = $chName
        description = "Smoke test channel"
    }
    Assert-True ($null -ne $createResult -and -not $createResult.error) "Create channel succeeds"

    # 5. Post + read message
    $testChannel = "general"
    $testMsg = "smoke-test-$(Get-Random)"
    $postResult = Invoke-CohortApi -Port $port -Method "POST" -Path "/api/send" -Body @{
        channel = $testChannel
        sender  = "test-harness"
        message = $testMsg
    }
    Assert-True ($postResult.success -or $postResult.message_id) "Post message succeeds"

    $messagesResp = Invoke-CohortApi -Port $port -Path "/api/messages?channel=$testChannel&limit=50"
    $found = $false
    if ($messagesResp.messages -is [array]) {
        foreach ($m in $messagesResp.messages) {
            if ($m.content -eq $testMsg) { $found = $true; break }
        }
    }
    Assert-True $found "Read back posted message"

    # 6. Settings GET returns valid data
    $settingsBack = Invoke-CohortApi -Port $port -Path "/api/settings"
    Assert-True ($null -ne $settingsBack -and -not $settingsBack.error) "Settings GET returns data"

    # 8. Server stops cleanly
    Stop-CohortServer $server
    Start-Sleep -Seconds 2
    $stillUp = $false
    try {
        $null = Invoke-RestMethod -Uri "http://127.0.0.1:$port/health" -TimeoutSec 2 -ErrorAction Stop
        $stillUp = $true
    } catch {}
    Assert-True (-not $stillUp) "Server stops cleanly (port freed)"
    $server = $null

} catch {
    Write-Host "  ERROR: $($_.Exception.Message)" -ForegroundColor Red
} finally {
    if ($server) { Stop-CohortServer $server }
}

$allPassed = Write-Summary
if (-not $allPassed) { exit 1 }
