# Gemeinsame Einstellungen und Hilfsfunktionen. Wird von den anderen Skripten geladen,
# nicht selbst starten. Nichts hier sendet Daten oder Protokolle irgendwohin.
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

$OpenWebUIVersion = '0.14.3'
$Port             = 3000
$Ordner           = Join-Path $env:LOCALAPPDATA 'HeimKI'
$DatenOrdner      = Join-Path $Ordner 'data'
$SchluesselDatei  = Join-Path $Ordner 'geheim.txt'
$LanDatei         = Join-Path $Ordner 'lan-an.txt'
$ProtokollDatei   = Join-Path $Ordner 'openwebui.log'
$BackupOrdner     = Join-Path $env:USERPROFILE 'HeimKI-Backup'
$RegelGruppe      = 'HeimKI'
$OllamaUrl        = 'http://127.0.0.1:11434'
$WebUrl           = "http://127.0.0.1:$Port"

function Gut($Text)     { Write-Host "  [OK]      $Text" -ForegroundColor Green }
function Hinweis($Text) { Write-Host "  [HINWEIS] $Text" -ForegroundColor Yellow }
function Fehler($Text)  { Write-Host "  [FEHLER]  $Text" -ForegroundColor Red }
function Titel($Text)   { Write-Host ''; Write-Host $Text -ForegroundColor Cyan }

function Frage-Ja($Text) {
    $a = Read-Host "$Text (j/n)"
    return ($a -match '^[jJyY]')
}

function Pruefe-Ergebnis($Was) {
    if ($LASTEXITCODE -ne 0) { throw "$Was ist fehlgeschlagen (Code $LASTEXITCODE)." }
}

function Finde-Ollama {
    $p = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'
    if (Test-Path $p) { return $p }
    $c = Get-Command ollama.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    return $null
}

function Finde-Uv {
    $c = Get-Command uv.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    foreach ($p in @(
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\uv.exe'),
        (Join-Path $env:USERPROFILE '.local\bin\uv.exe'))) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

# Liefert alle Programmdateien, unter denen Open WebUI laufen kann.
function Finde-WebUI {
    $uv = Finde-Uv
    if (-not $uv) { return $null }
    $tools = (& $uv tool dir | Select-Object -First 1).Trim()
    $venvPython = Join-Path $tools 'open-webui\Scripts\python.exe'
    $start      = Join-Path $tools 'open-webui\Scripts\open-webui.exe'
    if (-not (Test-Path $venvPython) -or -not (Test-Path $start)) { return $null }
    # uv verweist teils ueber eine Verknuepfung auf Python. Deshalb zaehlt auch der echte Pfad.
    $basis = @(& $venvPython -c 'import os,sys; b=sys._base_executable; print(b); print(os.path.realpath(b))' | ForEach-Object { $_.Trim() })
    $alle = @(@($start, $venvPython) + $basis | Sort-Object -Unique)
    return [pscustomobject]@{ Start = $start; Python = $venvPython; Alle = $alle }
}

function Teste-Url($Url) {
    try { $null = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 5; return $true }
    catch { return $false }
}

function Warte-Auf($Url, $Sekunden) {
    for ($i = 0; $i -lt $Sekunden; $i++) {
        if (Teste-Url $Url) { return $true }
        Start-Sleep -Seconds 1
    }
    return $false
}

# Beendet nur den Prozess, der auf unserem Port lauscht UND zu unserem Open WebUI gehoert.
function Stoppe-WebUI {
    $w = Finde-WebUI
    $lauscher = @(Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
    foreach ($nr in @($lauscher | ForEach-Object { $_.OwningProcess } | Sort-Object -Unique)) {
        $p = Get-Process -Id $nr -ErrorAction SilentlyContinue
        if (-not $p) { continue }
        if ($w -and ($w.Alle -contains $p.Path)) {
            Stop-Process -Id $nr -Force
            Start-Sleep -Seconds 2
        } else {
            throw "Port $Port wird von einem anderen Programm benutzt. Es wurde nichts beendet."
        }
    }
}

function Starte-WebUI {
    $skript = Join-Path $Ordner 'start-openwebui.ps1'
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$skript`"")
    return (Warte-Auf "$WebUrl/health" 180)
}

function Ist-Gesperrt {
    $r = @(Get-NetFirewallRule -Group $RegelGruppe -ErrorAction SilentlyContinue |
        Where-Object { "$($_.Direction)" -eq 'Outbound' -and "$($_.Enabled)" -eq 'True' })
    return ($r.Count -gt 0)
}

# Ruft firewall.ps1 mit Administratorrechten auf (Windows fragt nach).
function Rufe-Firewall($Aktion) {
    $programme = @()
    $w = Finde-WebUI
    $ollama = Finde-Ollama
    if ($w)      { $programme += $w.Alle }
    $webui = @($programme)
    if ($ollama) {
        $programme += @(Get-ChildItem (Split-Path $ollama) -Filter *.exe -Recurse |
            Where-Object { $_.Name -notlike 'unins*' } | ForEach-Object { $_.FullName })
    }
    $liste = Join-Path $Ordner 'firewall-liste.json'
    [pscustomobject]@{ Port = $Port; Gruppe = $RegelGruppe; Sperren = @($programme | Sort-Object -Unique); WebUI = @($webui | Sort-Object -Unique) } |
        ConvertTo-Json | Set-Content -Path $liste -Encoding UTF8
    $skript = Join-Path $PSScriptRoot 'firewall.ps1'
    $p = Start-Process powershell.exe -Verb RunAs -Wait -PassThru -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$skript`"",
        '-Aktion', $Aktion, '-Liste', "`"$liste`"")
    if ($p.ExitCode -ne 0) { throw 'Die Firewall-Aenderung ist fehlgeschlagen.' }
}

function Erstelle-HeimModelle($Ollama) {
    $paare = @(@('heim-coding', 'gpt-oss:20b'), @('heim-alltag', 'qwen3.5:9b'))
    foreach ($m in $paare) {
        $datei = Join-Path $Ordner "$($m[0]).Modelfile"
        Set-Content -Path $datei -Encoding Ascii -Value @("FROM $($m[1])", 'PARAMETER num_ctx 32768')
        & $Ollama create $m[0] -f $datei
        Pruefe-Ergebnis "Anlegen von $($m[0])"
    }
}
