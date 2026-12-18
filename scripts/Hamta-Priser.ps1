<#
  Hamta-Priser.ps1
  Hämtar day-ahead-priser för SE1-SE4 från Nord Pool och sparar dem som filer i mappen data/,
  en fil per dag och valuta: data/2026-12-18-SEK.json (samma format som Nord Pools API).

  Körs av GitHub Action (.github/workflows/spotpriser.yml) men går också att köra på datorn:
      .\scripts\Hamta-Priser.ps1              (hämtar det som saknas, upp till 62 dagar bakåt)
      .\scripts\Hamta-Priser.ps1 -DaysBack 7

  Fungerar i Windows PowerShell 5.1 och PowerShell 7 (Linux/macOS/Windows).
#>
param(
    [int]$DaysBack = 62
)

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

$currencies = @('SEK')   # Appen visar bara svenska kronor.
$apiBase    = 'https://dataportal-api.nordpoolgroup.com/api/DayAheadPrices'
$dataDir    = Join-Path (Split-Path $PSScriptRoot -Parent) 'data'
New-Item -ItemType Directory -Force -Path $dataDir | Out-Null
$utf8 = New-Object Text.UTF8Encoding $false

# Dagens datum i svensk tid (fungerar både med Windows- och IANA-namn på tidszonen).
$tz = $null
foreach ($id in 'Europe/Stockholm', 'W. Europe Standard Time') {
    try { $tz = [TimeZoneInfo]::FindSystemTimeZoneById($id); break } catch { }
}
$today = [TimeZoneInfo]::ConvertTimeFromUtc([DateTime]::UtcNow, $tz).Date

$saved = 0; $skipped = 0; $missing = 0; $failed = 0
for ($i = -$DaysBack; $i -le 1; $i++) {
    $date = $today.AddDays($i).ToString('yyyy-MM-dd')
    foreach ($cur in $currencies) {
        $file = Join-Path $dataDir "$date-$cur.json"
        # Avslutade dagar ändras inte. Idag och imorgon hämtas om, ifall de publicerats eller rättats.
        if ((Test-Path $file) -and $i -lt 0) { $skipped++; continue }
        $url = "$apiBase`?date=$date&market=DayAhead&deliveryArea=SE1,SE2,SE3,SE4&currency=$cur"
        try {
            $r = Invoke-WebRequest -UseBasicParsing -Uri $url -TimeoutSec 30 -UserAgent 'Spotpriser-app/1.0'
            $content = [string]$r.Content
            if ([int]$r.StatusCode -eq 204 -or [string]::IsNullOrWhiteSpace($content)) { $missing++; continue }
            if ((Test-Path $file) -and ([IO.File]::ReadAllText($file, $utf8) -eq $content)) { $skipped++; continue }
            [IO.File]::WriteAllText($file, $content, $utf8)
            $saved++
            Write-Host "Sparade $date $cur"
        } catch {
            $code = $null
            if ($_.Exception.Response) { try { $code = [int]$_.Exception.Response.StatusCode } catch { } }
            if ($code -eq 401 -or $code -eq 403) { $missing++ }   # äldre än Nord Pool lämnar ut utan inloggning
            else { $failed++; Write-Warning "Kunde inte hämta $date $cur : $($_.Exception.Message)" }
        }
        Start-Sleep -Milliseconds 250   # var snäll mot Nord Pools API
    }
}
Write-Host "Klart. Nya/ändrade: $saved, redan sparade: $skipped, finns inte: $missing, fel: $failed"
