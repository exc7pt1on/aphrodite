# Schritt 2: Open WebUI installieren. Zunaechst nur auf diesem PC erreichbar.
. (Join-Path $PSScriptRoot 'gemeinsam.ps1')
Titel 'Schritt 2: Open WebUI installieren'
$null = New-Item -ItemType Directory -Force -Path $Ordner, $DatenOrdner

if (-not (Finde-Uv)) {
    & winget.exe install --id astral-sh.uv -e --source winget --accept-package-agreements --accept-source-agreements
    Pruefe-Ergebnis 'Installation von uv'
}
$uv = Finde-Uv
if (-not $uv) { throw 'uv wurde installiert, ist aber noch nicht auffindbar. PowerShell schliessen, neu oeffnen, Skript erneut starten.' }

Write-Host 'Installiere Open WebUI. Das dauert einige Minuten.'
& $uv tool install --python 3.12 --managed-python "open-webui==$OpenWebUIVersion"
Pruefe-Ergebnis 'Installation von Open WebUI'

if (-not (Test-Path $SchluesselDatei)) {
    $b = New-Object byte[] 32
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
    Set-Content -Path $SchluesselDatei -Encoding Ascii -Value (-join ($b | ForEach-Object { $_.ToString('x2') }))
}
Copy-Item (Join-Path $PSScriptRoot 'gemeinsam.ps1'), (Join-Path $PSScriptRoot 'start-openwebui.ps1') -Destination $Ordner -Force

# Verknuepfung im Autostart: startet Open WebUI bei jeder Anmeldung unsichtbar.
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Startup')) 'HeimKI.lnk'))
$lnk.TargetPath = 'powershell.exe'
$lnk.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$(Join-Path $Ordner 'start-openwebui.ps1')`""
$lnk.WindowStyle = 7
$lnk.Save()

Stoppe-WebUI
Write-Host 'Starte Open WebUI (beim ersten Mal bis zu drei Minuten) ...'
if (-not (Starte-WebUI)) { throw "Open WebUI antwortet nicht. Meldungen stehen in $ProtokollDatei" }
Gut 'Open WebUI laeuft, bisher nur auf diesem PC'
Write-Host ''
Write-Host "JETZT: Im Browser das Administrator-Konto anlegen. Die E-Mail darf erfunden sein, z. B. admin@heim.lan."
Start-Process "http://localhost:$Port"
