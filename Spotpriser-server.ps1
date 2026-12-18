<#
  Spotpriser-server.ps1
  Liten lokal webbserver som visar spotpriser för SE1-SE4 från Nord Pool.
  Den hämtar data från Nord Pools öppna dataportal-API och skickar vidare
  till webbsidan (index.html). Nord Pools API tillåter inte anrop direkt
  från en webbläsare (CORS), därför behövs den här mellanservern.

  Start:     .\Spotpriser-server.ps1               (endast denna dator, http://localhost:8080)
             .\Spotpriser-server.ps1 -Lan          (även telefoner i samma nätverk, se LAS-MIG.md)
             .\Spotpriser-server.ps1 -Port 8090
  Stoppa:    Ctrl+C
#>
param(
    [int]$Port = 8080,
    [switch]$Lan,
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$root     = $PSScriptRoot
$cacheDir = Join-Path $root 'cache'
New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null

$allowedCurrencies = @('SEK', 'EUR', 'NOK', 'DKK')
$apiBase  = 'https://dataportal-api.nordpoolgroup.com/api/DayAheadPrices'
$memCache = @{}   # nyckel -> @{ Body; Time }  (för idag/imorgon, som kan publiceras/korrigeras)

function Get-StockholmToday {
    $tz = [TimeZoneInfo]::FindSystemTimeZoneById('W. Europe Standard Time')
    return [TimeZoneInfo]::ConvertTimeFromUtc([DateTime]::UtcNow, $tz).ToString('yyyy-MM-dd')
}

function ConvertTo-JsonString([string]$s) {
    return ($s | ConvertTo-Json -Compress)
}

function Get-DayPrices([string]$date, [string]$currency) {
    $file = Join-Path $cacheDir "$date-$currency.json"
    if (Test-Path $file) {
        return '{"status":"ok","data":' + [IO.File]::ReadAllText($file) + '}'
    }
    $key = "$date|$currency"
    $hit = $memCache[$key]
    if ($hit -and ((Get-Date) - $hit.Time).TotalMinutes -lt 10) { return $hit.Body }

    $url = "$apiBase`?date=$date&market=DayAhead&deliveryArea=SE1,SE2,SE3,SE4&currency=$currency"
    try {
        $r = Invoke-WebRequest -UseBasicParsing -Uri $url -TimeoutSec 25 -UserAgent 'Spotpriser-app/1.0'
        if ($r.StatusCode -eq 204 -or [string]::IsNullOrWhiteSpace($r.Content)) {
            $body = '{"status":"nodata"}'
        } else {
            $content = [string]$r.Content
            # Avslutade dagar ändras inte - spara dem på disk.
            if ($date -lt (Get-StockholmToday)) {
                [IO.File]::WriteAllText($file, $content, (New-Object Text.UTF8Encoding $false))
            }
            $body = '{"status":"ok","data":' + $content + '}'
        }
    } catch {
        $code = $null
        if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
        if ($code -eq 401 -or $code -eq 403) {
            $body = '{"status":"unauthorized"}'
        } else {
            $body = '{"status":"error","message":' + (ConvertTo-JsonString $_.Exception.Message) + '}'
            return $body   # cacha inte fel
        }
    }
    $memCache[$key] = @{ Body = $body; Time = Get-Date }
    return $body
}

function Send-Response($ctx, [int]$status, [string]$type, [string]$body) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($body)
    $res = $ctx.Response
    $res.StatusCode = $status
    $res.ContentType = $type
    $res.Headers['Cache-Control'] = 'no-store'
    $res.ContentLength64 = $bytes.Length
    $res.OutputStream.Write($bytes, 0, $bytes.Length)
    $res.Close()
}

$listener = New-Object System.Net.HttpListener
$prefix = if ($Lan) { "http://+:$Port/" } else { "http://localhost:$Port/" }
$listener.Prefixes.Add($prefix)
try {
    $listener.Start()
} catch {
    Write-Host ''
    Write-Host "Kunde inte starta servern på $prefix" -ForegroundColor Red
    Write-Host $_.Exception.Message
    if ($Lan) {
        Write-Host ''
        Write-Host 'LAN-läget kräver en engångsinställning som administratör (se LAS-MIG.md):'
        Write-Host "  netsh http add urlacl url=http://+:$Port/ user=$env:USERDOMAIN\$env:USERNAME"
        Write-Host "  New-NetFirewallRule -DisplayName 'Spotpriser $Port' -Direction Inbound -Protocol TCP -LocalPort $Port -Action Allow -Profile Private"
    } else {
        Write-Host "Porten $Port kan vara upptagen. Prova: .\Spotpriser-server.ps1 -Port 8090"
    }
    exit 1
}

$localUrl = "http://localhost:$Port/"
Write-Host ''
Write-Host 'Spotpriser-servern är igång.' -ForegroundColor Green
Write-Host "  På den här datorn: $localUrl"
if ($Lan) {
    $ips = [Net.Dns]::GetHostAddresses([Net.Dns]::GetHostName()) |
        Where-Object { $_.AddressFamily -eq 'InterNetwork' -and -not $_.ToString().StartsWith('169.254') }
    foreach ($ip in $ips) { Write-Host "  På telefonen (samma nätverk): http://$($ip):$Port/" }
}
Write-Host '  Stoppa med Ctrl+C.'
Write-Host ''

if (-not $NoBrowser) { Start-Process $localUrl }

$indexPath = Join-Path $root 'index.html'
try {
    while ($listener.IsListening) {
        $task = $listener.GetContextAsync()
        while (-not $task.AsyncWaitHandle.WaitOne(500)) { }
        $ctx = $task.GetAwaiter().GetResult()
        try {
            $path = $ctx.Request.Url.AbsolutePath
            if ($path -eq '/' -or $path -eq '/index.html') {
                Send-Response $ctx 200 'text/html; charset=utf-8' ([IO.File]::ReadAllText($indexPath, [Text.Encoding]::UTF8))
            } elseif ($path -match '^/data/(\d{4}-\d{2}-\d{2}-(SEK|EUR|NOK|DKK))\.json$') {
                # Prisfiler som sparats av Hamta-Priser.ps1 (samma som på GitHub Pages).
                $dataFile = Join-Path (Join-Path $root 'data') ($Matches[1] + '.json')
                if (Test-Path $dataFile) {
                    Send-Response $ctx 200 'application/json; charset=utf-8' ([IO.File]::ReadAllText($dataFile, [Text.Encoding]::UTF8))
                } else {
                    Send-Response $ctx 404 'text/plain; charset=utf-8' 'Hittades inte'
                }
            } elseif ($path -eq '/api/day') {
                $date = [string]$ctx.Request.QueryString['date']
                $cur  = ([string]$ctx.Request.QueryString['currency']).ToUpperInvariant()
                if ($date -notmatch '^\d{4}-\d{2}-\d{2}$' -or $allowedCurrencies -notcontains $cur) {
                    Send-Response $ctx 400 'application/json; charset=utf-8' '{"status":"error","message":"Ogiltigt datum eller valuta"}'
                } else {
                    Send-Response $ctx 200 'application/json; charset=utf-8' (Get-DayPrices $date $cur)
                }
            } else {
                Send-Response $ctx 404 'text/plain; charset=utf-8' 'Hittades inte'
            }
        } catch {
            try { Send-Response $ctx 500 'text/plain; charset=utf-8' 'Serverfel' } catch { }
            Write-Host "Fel: $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
} finally {
    $listener.Stop()
    $listener.Close()
    Write-Host 'Servern är stoppad.'
}
