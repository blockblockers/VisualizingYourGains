# Local founder-only read test. Never commits or stores keys, tokens or fitness data.
$ErrorActionPreference = 'Stop'
$base = 'https://personal.connectapi.garmin.com'
$key = Read-Host 'Enter your own Garmin Personal API key' -AsSecureString
$plain = [System.Net.NetworkCredential]::new('', $key).Password
try {
  $reply = Invoke-RestMethod -Method Post -Uri "$base/personalapitoken-service/personal-api/personal-api-key/token" -Headers @{Authorization="ApiKey $plain"} -TimeoutSec 30
  $token = if ($reply -is [string]) { $reply.Trim() } elseif ($reply.access_token) { $reply.access_token } elseif ($reply.accessToken) { $reply.accessToken } else { '' }
  if ($token -notmatch '^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$') { throw 'Unexpected token response format' }
  Write-Host 'Authentication: OK'
  $end = (Get-Date).ToString('yyyy-MM-dd')
  $start = (Get-Date).AddDays(-6).ToString('yyyy-MM-dd')
  $paths = [ordered]@{
    Activities = '/activitylist-service/activities/search/activities?start=0&limit=5'
    DailySummaries = "/usersummary-service/v2/dailysummaries?startDate=$start&endDate=$end"
    Weight = "/weight-service/weight/range/$start/${end}?includeAll=true"
    Sleep = "/sleep-service/sleep/dailySleepSummariesByDate?startDate=$start&endDate=$end"
    HeartRate = "/wellness-service/wellness/dailyHeartRate?date=$end"
  }
  foreach ($item in $paths.GetEnumerator()) {
    try {
      $data = Invoke-RestMethod -Method Get -Uri ($base+$item.Value) -Headers @{Authorization="Bearer $token";Accept='application/json'} -TimeoutSec 30
      $items = @($data | Where-Object { $null -ne $_ })
      $fields = if ($items.Count -gt 0) { ($items[0].PSObject.Properties.Name -join ', ') } else { '(none)' }
      Write-Host "$($item.Key): OK; top-level item count $($items.Count); fields: $fields"
    } catch {
      $code = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 'network/error' }
      Write-Host "$($item.Key): FAILED ($code)"
    }
  }
} catch { Write-Host 'Authentication or token parsing failed. No secret values printed.' }
finally { Remove-Variable key,plain,reply,token,data,items -ErrorAction SilentlyContinue }
