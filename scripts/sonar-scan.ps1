# ---------------------------------------------------------------
#  Q8 - Run a SonarQube analysis of the Q4 web application (Windows).
#
#  Usage:  .\scripts\sonar-scan.ps1
# ---------------------------------------------------------------

$ErrorActionPreference = "Stop"

$root     = Split-Path -Parent $PSScriptRoot
$user     = "admin"
$password = "2402540@SIT.singaporetech.edu.sg"
$host9000 = "https://127.0.0.1:9000"

Set-Location $root

Write-Host "[*] waiting for SonarQube (first start takes a few minutes)..."
for ($i = 0; $i -lt 120; $i++) {
    $status = (curl.exe -sk "$host9000/api/system/status")
    if ($status -match '"status":"UP"') { break }
    Start-Sleep -Seconds 5
}
if ($status -notmatch '"status":"UP"') {
    throw "SonarQube did not report UP. Check: docker logs sit_sonarqube"
}
Write-Host "[+] SonarQube is UP."

Write-Host "[*] generating an analysis token..."
$name = "scan-" + [int][double]::Parse((Get-Date -UFormat %s))
$json = curl.exe -sk -u "${user}:${password}" -X POST `
        "$host9000/api/user_tokens/generate" --data-urlencode "name=$name"
$token = ($json | ConvertFrom-Json).token

if (-not $token) { throw "Could not generate an analysis token. Response: $json" }

Write-Host "[*] running the scanner..."
docker run --rm --network sit_network `
    -v "${root}:/usr/src" `
    -e SONAR_HOST_URL="http://sonarqube:9000" `
    -e SONAR_TOKEN="$token" `
    sonarsource/sonar-scanner-cli

if ($LASTEXITCODE -ne 0) {
    throw "The scanner failed with exit code $LASTEXITCODE - see the output above."
}

Write-Host ""
Write-Host "[+] Analysis submitted - open $host9000/dashboard?id=2402540-webapp"
