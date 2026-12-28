# Startet Open WebUI. Wird nach %LOCALAPPDATA%\HeimKI kopiert und bei der Anmeldung ausgefuehrt.
. (Join-Path $PSScriptRoot 'gemeinsam.ps1')
$w = Finde-WebUI
if (-not $w) { throw 'Open WebUI ist nicht installiert.' }

# Erlaubte Adressen im Browser: dieser PC selbst, bei LAN-Freigabe auch Name und IPs im Heimnetz.
$herkunft = @("http://localhost:$Port", "http://127.0.0.1:$Port")
$adresse = '127.0.0.1'
if (Test-Path $LanDatei) {
    $adresse = '0.0.0.0'
    $name = "$env:COMPUTERNAME".ToLower()
    $herkunft += @("http://${name}:$Port", "http://${name}.fritz.box:$Port", "http://${name}.local:$Port")
    # Nach der Anmeldung kann das Netzwerk noch fehlen: bis zu 60 Sekunden warten.
    for ($i = 0; $i -lt 30; $i++) {
        $ips = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
            Where-Object { $_.PrefixOrigin -in @('Dhcp', 'Manual') -and $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' })
        if ($ips.Count -gt 0) { break }
        Start-Sleep -Seconds 2
    }
    foreach ($ip in $ips) { $herkunft += "http://$($ip.IPAddress):$Port" }
}

$env:DATA_DIR          = $DatenOrdner
$env:WEBUI_SECRET_KEY  = (Get-Content -Path $SchluesselDatei -Raw).Trim()
$env:OLLAMA_BASE_URL   = $OllamaUrl
$env:CORS_ALLOW_ORIGIN = $herkunft -join ';'
$env:PYTHONUTF8        = '1'

# Datenschutz: keine fremden KI-Dienste, kein Teilen, keine Nachladungen, keine Websuche.
$env:ENABLE_OPENAI_API            = 'false'
$env:ENABLE_COMMUNITY_SHARING     = 'false'
$env:OFFLINE_MODE                 = 'true'
$env:ENABLE_VERSION_UPDATE_CHECK  = 'false'
$env:ENABLE_WEB_SEARCH            = 'false'
$env:ENABLE_PIP_INSTALL_FRONTMATTER_REQUIREMENTS = 'false'
$env:SCARF_NO_ANALYTICS           = 'true'
$env:DO_NOT_TRACK                 = 'true'
$env:ANONYMIZED_TELEMETRY         = 'false'

# Dokumente werden lokal ueber Ollama durchsuchbar gemacht.
$env:RAG_EMBEDDING_ENGINE = 'ollama'
$env:RAG_EMBEDDING_MODEL  = 'nomic-embed-text'

# Protokolle bleiben im Ordner HeimKI auf diesem PC.
Start-Process -FilePath $w.Start -ArgumentList @('serve', '--host', $adresse, '--port', "$Port") `
    -WorkingDirectory $Ordner -NoNewWindow -Wait `
    -RedirectStandardOutput $ProtokollDatei -RedirectStandardError (Join-Path $Ordner 'openwebui-meldungen.log')
