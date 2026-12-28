# Sichert alle Daten. Mit -Version 0.x.y wird danach Open WebUI aktualisiert,
# mit -Modelle werden die Modelle aktualisiert. Die Internetsperre kommt am Ende immer zurueck.
param([string]$Version = '', [switch]$Modelle)
. (Join-Path $PSScriptRoot 'gemeinsam.ps1')
if ($Version -and $Version -notmatch '^\d+\.\d+\.\d+$') { throw 'Version bitte in der Form 0.14.3 angeben.' }
Titel 'Sicherung'
$null = New-Item -ItemType Directory -Force -Path $BackupOrdner
$ziel = Join-Path $BackupOrdner "HeimKI-$(Get-Date -Format 'yyyy-MM-dd-HHmm').tgz"
$warGesperrt = Ist-Gesperrt
Stoppe-WebUI
try {
    & (Join-Path $env:SystemRoot 'System32\tar.exe') -czf $ziel -C $Ordner data geheim.txt
    Pruefe-Ergebnis 'Sicherung'
    Gut 'Sicherung liegt im Ordner HeimKI-Backup in deinem Benutzerordner. Sie enthaelt alle Chats, also gut aufbewahren.'
    if ($Version) {
        Titel "Open WebUI auf $Version aktualisieren"
        & (Finde-Uv) tool install --force --python 3.12 --managed-python "open-webui==$Version"
        Pruefe-Ergebnis 'Aktualisierung'
        Rufe-Firewall 'Sperren'
        if (Test-Path $LanDatei) { Rufe-Firewall 'Lan' }
    }
    if ($Modelle) {
        Titel 'Modelle aktualisieren'
        $ollama = Finde-Ollama
        Rufe-Firewall 'Entsperren'
        try {
            foreach ($m in @('nomic-embed-text', 'qwen3.5:9b', 'gpt-oss:20b')) {
                & $ollama pull $m
                Pruefe-Ergebnis "Laden von $m"
            }
            Erstelle-HeimModelle $ollama
        } finally { Rufe-Firewall 'Sperren' }
    }
} finally {
    if ($warGesperrt -and -not (Ist-Gesperrt)) {
        Fehler 'Die Internetsperre fehlt. Open WebUI bleibt aus. Bitte 03-Internet-sperren.ps1 ausfuehren.'
    } elseif (Starte-WebUI) { Gut 'Open WebUI laeuft wieder' } else { Fehler "Open WebUI startet nicht, siehe $ProtokollDatei" }
}
