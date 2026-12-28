# Prueft den Zustand. Die Ausgabe enthaelt keine persoenlichen Daten.
. (Join-Path $PSScriptRoot 'gemeinsam.ps1')
Titel 'Test: Funktion'
$ollama = Finde-Ollama
$w = Finde-WebUI
if (Teste-Url "$OllamaUrl/api/version") { Gut 'Ollama laeuft' } else { Fehler 'Ollama antwortet nicht' }
if (Teste-Url "$WebUrl/health") { Gut 'Open WebUI laeuft' } else { Fehler 'Open WebUI antwortet nicht' }

try {
    $frage = @{ model = 'heim-coding'; prompt = 'Antworte nur mit OK.'; stream = $false } | ConvertTo-Json
    $null = Invoke-RestMethod "$OllamaUrl/api/generate" -Method Post -Body $frage -ContentType 'application/json' -TimeoutSec 180
    $m = @((Invoke-RestMethod "$OllamaUrl/api/ps").models | Where-Object { $_.name -like 'heim-coding*' })[0]
    $anteil = [math]::Round(100 * $m.size_vram / $m.size)
    if ($anteil -ge 100) { Gut 'heim-coding laeuft zu 100 % auf der Grafikkarte' }
    else { Hinweis "heim-coding laeuft nur zu $anteil % auf der Grafikkarte und ist dadurch langsamer" }
} catch { Fehler "heim-coding antwortet nicht: $($_.Exception.Message)" }

Titel 'Test: Datenschutz'
if ([Environment]::GetEnvironmentVariable('OLLAMA_NO_CLOUD', 'User') -eq '1') { Gut 'Ollama-Cloud ist abgeschaltet' } else { Fehler 'OLLAMA_NO_CLOUD fehlt, Schritt 1 wiederholen' }

if ($w) {
    $code = "import socket,sys`ntry:`n  socket.create_connection(('127.0.0.1',11434),5)`nexcept OSError: sys.exit(7)"
    & $w.Python -c $code
    if ($LASTEXITCODE -eq 0) { Gut 'Open WebUI erreicht Ollama auf diesem PC' } else { Fehler 'Open WebUI erreicht Ollama nicht' }
    $code = "import socket,sys`nfor z in ('1.1.1.1','8.8.8.8'):`n  try:`n    socket.create_connection((z,443),5); sys.exit(7)`n  except OSError: pass"
    & $w.Python -c $code
    if ($LASTEXITCODE -eq 0) { Gut 'Open WebUI kommt nicht ins Internet' }
    elseif ($LASTEXITCODE -eq 7) { Fehler 'Open WebUI kommt noch ins Internet, Schritt 3 ausfuehren' }
    else { Hinweis 'Internet-Test fuer Open WebUI nicht eindeutig' }
}
# Fragt nach einem Modell, das es nicht gibt. Dadurch wird nichts heruntergeladen.
$aus = Join-Path $Ordner 'test-aus.txt'
$err = Join-Path $Ordner 'test-err.txt'
$null = Start-Process -FilePath $ollama -ArgumentList 'pull', 'heimki-gibt-es-nicht' -NoNewWindow -Wait -PassThru -RedirectStandardOutput $aus -RedirectStandardError $err
$antwort = (@(Get-Content $aus) + @(Get-Content $err)) -join ' '
Remove-Item $aus, $err
if ($antwort -match 'file does not exist') { Fehler 'Ollama kommt noch ins Internet, Schritt 3 ausfuehren' }
elseif ($antwort -match 'dial tcp|forbidden|no such host|timeout') { Gut 'Ollama kommt nicht ins Internet' }
else { Hinweis 'Internet-Test fuer Ollama nicht eindeutig' }

$offen = @(Get-NetTCPConnection -LocalPort 11434 -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalAddress -notin @('127.0.0.1', '::1') })
if ($offen.Count -eq 0) { Gut 'Ollama ist nur auf diesem PC erreichbar' } else { Hinweis 'Ollama ist direkt aus dem Heimnetz erreichbar und hat keine Anmeldung' }
