# Macht die Einrichtung rueckgaengig. Chats, Sicherungen und Ollama samt Grundmodellen bleiben erhalten.
. (Join-Path $PSScriptRoot 'gemeinsam.ps1')
Titel 'Einrichtung rueckgaengig machen'
if (-not (Frage-Ja 'Open WebUI, Autostart und Firewall-Regeln entfernen?')) { exit 1 }
Stoppe-WebUI
Rufe-Firewall 'Entfernen'
$lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'HeimKI.lnk'
if (Test-Path $lnk) { Remove-Item $lnk }
if (Finde-WebUI) { & (Finde-Uv) tool uninstall open-webui }
$ollama = Finde-Ollama
if ($ollama) { foreach ($m in @('heim-coding', 'heim-alltag')) { & $ollama rm $m } }
if (Frage-Ja 'Auch die Cloud-Sperre von Ollama aufheben? (Empfehlung: n)') {
    [Environment]::SetEnvironmentVariable('OLLAMA_NO_CLOUD', $null, 'User')
}
Gut 'Fertig'
Write-Host "Deine Chats liegen weiterhin in $Ordner. Loesche den Ordner selbst, wenn du sie nicht mehr brauchst."
