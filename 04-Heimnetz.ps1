# Schritt 4: Weboberflaeche fuer Geraete im Heimnetz oeffnen.
. (Join-Path $PSScriptRoot 'gemeinsam.ps1')
Titel 'Schritt 4: Fuer das Heimnetz oeffnen'
if (-not (Finde-WebUI)) { throw 'Bitte zuerst Schritt 2 ausfuehren.' }
if (-not (Teste-Url "$WebUrl/health")) { throw 'Open WebUI laeuft nicht. Bitte zuerst Schritt 2 ausfuehren.' }
$angelegt = -not [bool](Invoke-RestMethod "$WebUrl/api/config").PSObject.Properties['onboarding']
if (-not $angelegt) { throw "Bitte zuerst unter http://localhost:$Port das Administrator-Konto anlegen. Sonst koennte es ein anderes Geraet tun." }
if (@(Get-NetConnectionProfile | Where-Object { "$($_.NetworkCategory)" -eq 'Private' }).Count -eq 0) {
    throw 'Das Netzwerk steht auf "Oeffentlich". Bitte auf "Privat" stellen: Einstellungen > Netzwerk und Internet > Eigenschaften.'
}
Write-Host 'Windows fragt gleich nach Administratorrechten.'
Rufe-Firewall 'Lan'
Set-Content -Path $LanDatei -Encoding Ascii -Value 'an'
Stoppe-WebUI
if (-not (Starte-WebUI)) { throw "Open WebUI antwortet nicht. Meldungen stehen in $ProtokollDatei" }
Gut 'Freigegeben'
Write-Host 'Adressen fuer Handy, Tablet und Laptop (bitte nicht in den Chat kopieren):'
Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.PrefixOrigin -in @('Dhcp', 'Manual') -and $_.IPAddress -notlike '127.*' } |
    ForEach-Object { Write-Host "  http://$($_.IPAddress):$Port" }
