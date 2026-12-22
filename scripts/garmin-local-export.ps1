# Founder-only local personal API export. Save activity summaries to JSON, then import in the website.
# Save as .ps1 and run the file; no credentials or tokens saved. Writes private fitness data locally.
& {
 $ErrorActionPreference = 'Stop'
 $base = 'https://personal.connectapi.garmin.com'
 $key = Read-Host 'Your Garmin Personal API key' -AsSecureString
 $plain = [System.Net.NetworkCredential]::new('', $key).Password
 $from = Read-Host 'Start date (YYYY-MM-DD)'
 $to = Read-Host 'End date (YYYY-MM-DD)'
 $dest = Join-Path ([Environment]::GetFolderPath('MyDocuments')) ('garmin-activities-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
 try {
  $null = [datetime]::ParseExact($from,'yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture)
  $null = [datetime]::ParseExact($to,'yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture)
  if ($from -gt $to) { throw 'Start after end' }
  $reply = Invoke-RestMethod -Method Post -Uri "$base/personalapitoken-service/personal-api/personal-api-key/token" -Headers @{Authorization="ApiKey $plain"} -TimeoutSec 30
  $token = if ($reply -is [string]) { $reply.Trim() } elseif ($reply.access_token) { $reply.access_token } elseif ($reply.accessToken) { $reply.accessToken } else { '' }
  if ($token -notmatch '^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$') { throw 'Unexpected token response' }
  $all = New-Object System.Collections.Generic.List[object]
  $seen = @{}
  $fields = @('activityId','activityName','startTimeLocal','startTimeGMT','activityType','distance','duration','movingDuration','elapsedDuration','averageHR','maxHR','moderateIntensityMinutes','vigorousIntensityMinutes','hrTimeInZone_1','hrTimeInZone_2','hrTimeInZone_3','hrTimeInZone_4','hrTimeInZone_5','fastestSplit_1000','fastestSplit_1609','fastestSplit_5000','aerobicTrainingEffect','anaerobicTrainingEffect','averageSpeed','maxSpeed','elevationGain','avgPower','maxPower','steps','calories','isParent','isManualActivity','isPR','parent','manualActivity','pr')
  for($offset=0;$offset -lt 50000;$offset+=50) {
   $page = @(Invoke-RestMethod -Method Get -Uri "$base/activitylist-service/activities/search/activities?start=$offset&limit=50&startDate=$from&endDate=$to" -Headers @{Authorization="Bearer $token";Accept='application/json'} -TimeoutSec 30 | ForEach-Object { $_ })
   $added=0
   foreach($a in $page) { if ($null -ne $a -and $a.activityId -and -not $seen.ContainsKey([string]$a.activityId)) { $seen[[string]$a.activityId]=$true; $r=$a | Select-Object -Property $fields; $r.activityType=[pscustomobject]@{typeKey=$a.activityType.typeKey}; $all.Add($r); $added++ } }
   Write-Host "Page offset $offset; received $($page.Count); unique total $($all.Count)"
   if ($page.Count -lt 50) { break }
   if ($added -eq 0) { throw 'Pagination repeated; no file written' }
   if ($offset -ge 49950) { throw 'Limit reached; split date range' }
   Start-Sleep -Milliseconds 500
  }
  ConvertTo-Json -InputObject @($all.ToArray()) -Depth 8 | Set-Content -LiteralPath $dest -Encoding UTF8
  Write-Host "Saved $($all.Count) summaries to $dest. This file contains private fitness data. Import directly in VisualizingYourGains, not GitHub."
 } catch {
  $code=if($_.Exception.Response){[int]$_.Exception.Response.StatusCode}else{'local/error'}
  Write-Host "Export failed ($code). No credentials printed. Verify date range and Garmin key."
 } finally { Remove-Variable key,plain,reply,token,page,a,r,all -ErrorAction SilentlyContinue }
}
