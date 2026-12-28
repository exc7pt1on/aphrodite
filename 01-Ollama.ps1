# Schritt 1: Ollama auf "nur lokal" stellen und Modelle laden (rund 21 GB Download).
. (Join-Path $PSScriptRoot 'gemeinsam.ps1')
Titel 'Schritt 1: Ollama vorbereiten'
$ollama = Finde-Ollama
if (-not $ollama) { throw 'Ollama nicht gefunden.' }
$null = New-Item -ItemType Directory -Force -Path $Ordner

if ([Environment]::GetEnvironmentVariable('OLLAMA_NO_CLOUD', 'User') -ne '1') {
    Write-Host 'Ollama wird auf "nur lokal" gestellt und dafuer kurz neu gestartet.'
    Write-Host 'Dein Personal Assistant ist waehrenddessen einige Sekunden ohne KI.'
    if (-not (Frage-Ja 'Fortfahren?')) { exit 1 }
    [Environment]::SetEnvironmentVariable('OLLAMA_NO_CLOUD', '1', 'User')
    $env:OLLAMA_NO_CLOUD = '1'
    $app = Join-Path (Split-Path $ollama) 'ollama app.exe'
    if (Test-Path $app) {
        Get-Process -Name 'ollama app', 'ollama' -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep -Seconds 3
        Start-Process -FilePath $app
    } else {
        Hinweis 'Bitte Ollama jetzt selbst beenden und neu starten.'
        $null = Read-Host 'Danach Enter druecken'
    }
}
if (-not (Warte-Auf "$OllamaUrl/api/version" 60)) { throw 'Ollama antwortet nicht.' }
Gut 'Cloud-Funktionen von Ollama sind abgeschaltet'

foreach ($m in @('nomic-embed-text', 'qwen3.5:9b', 'gpt-oss:20b')) {
    Write-Host "Lade $m ..."
    & $ollama pull $m
    Pruefe-Ergebnis "Laden von $m"
}
# Eigene Namen mit 32K Kontext. So bleiben die Einstellungen deines Personal Assistant unveraendert.
Erstelle-HeimModelle $ollama
Gut 'Modelle heim-coding und heim-alltag sind bereit'
