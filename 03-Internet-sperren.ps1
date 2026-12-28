# Schritt 3: Ollama und Open WebUI vom Internet trennen.
. (Join-Path $PSScriptRoot 'gemeinsam.ps1')
Titel 'Schritt 3: Internet sperren'
if (-not (Finde-WebUI)) { throw 'Bitte zuerst Schritt 2 ausfuehren.' }
Write-Host 'Windows fragt gleich nach Administratorrechten.'
Rufe-Firewall 'Sperren'
Gut 'Sperre ist eingerichtet'
if (-not (Teste-Url "$WebUrl/health")) { $null = Starte-WebUI }
& (Join-Path $PSScriptRoot '05-Testen.ps1')
