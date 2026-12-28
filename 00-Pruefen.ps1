# Schritt 0: prueft nur, aendert nichts.
. (Join-Path $PSScriptRoot 'gemeinsam.ps1')
Titel 'Schritt 0: Voraussetzungen pruefen (es wird nichts geaendert)'

$frei = [math]::Floor((Get-PSDrive -Name ($env:LOCALAPPDATA.Substring(0, 1))).Free / 1GB)
if ($frei -ge 50) { Gut "$frei GB frei" } else { Fehler "Nur $frei GB frei, noetig sind etwa 50 GB" }

if (Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue) {
    $mb = [int](& nvidia-smi.exe --query-gpu=memory.total --format=csv,noheader,nounits | Select-Object -First 1)
    if ($mb -gt 15000) { Gut "Grafikspeicher: $([math]::Round($mb / 1024)) GB" } else { Hinweis "Nur $mb MB Grafikspeicher erkannt" }
} else { Fehler 'nvidia-smi nicht gefunden, NVIDIA-Treiber pruefen' }

if (Finde-Ollama) { Gut 'Ollama ist installiert' } else { Fehler 'Ollama nicht gefunden' }
if (Teste-Url "$OllamaUrl/api/version") {
    Gut "Ollama laeuft, Version $((Invoke-RestMethod "$OllamaUrl/api/version").version)"
} else { Fehler 'Ollama antwortet nicht. Bitte ueber das Startmenue starten' }

$offen = @(Get-NetTCPConnection -LocalPort 11434 -State Listen -ErrorAction SilentlyContinue |
    Where-Object { $_.LocalAddress -notin @('127.0.0.1', '::1') })
if ($offen.Count -gt 0) {
    Hinweis 'Ollama ist fuer andere Geraete geoeffnet (OLLAMA_HOST). Fuer dieses Projekt ist das nicht noetig.'
} else { Gut 'Ollama ist nur auf diesem PC erreichbar' }

if (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue) {
    Hinweis "Port $Port ist schon belegt (in Ordnung, falls Open WebUI bereits laeuft)"
} else { Gut "Port $Port ist frei" }

if (Get-Command winget.exe -ErrorAction SilentlyContinue) { Gut 'winget ist vorhanden' } else { Fehler 'winget fehlt: im Microsoft Store "App-Installer" aktualisieren' }

if (@(Get-NetConnectionProfile | Where-Object { "$($_.NetworkCategory)" -eq 'Private' }).Count -gt 0) {
    Gut 'Das Netzwerk steht auf "Privat"'
} else { Hinweis 'Das Netzwerk steht auf "Oeffentlich". Vor Schritt 3 umstellen: Einstellungen > Netzwerk und Internet > Eigenschaften' }
