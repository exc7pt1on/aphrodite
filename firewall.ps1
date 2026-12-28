# Wird von den anderen Skripten mit Administratorrechten aufgerufen, nicht selbst starten.
# Alle Regeln gehoeren zur Gruppe "HeimKI" und lassen sich mit 99-Rueckgaengig.ps1 entfernen.
param(
    [Parameter(Mandatory = $true)][ValidateSet('Lan', 'Sperren', 'Entsperren', 'Entfernen')][string]$Aktion,
    [Parameter(Mandatory = $true)][string]$Liste
)
$ErrorActionPreference = 'Stop'
try {
    $c = Get-Content -Path $Liste -Raw -Encoding UTF8 | ConvertFrom-Json
    $alle = @(Get-NetFirewallRule -Group $c.Gruppe -ErrorAction SilentlyContinue)
    $eingehend = @($alle | Where-Object { "$($_.Direction)" -eq 'Inbound' })
    $ausgehend = @($alle | Where-Object { "$($_.Direction)" -eq 'Outbound' })

    if ($Aktion -eq 'Lan') {
        # Nur Port der Weboberflaeche, nur privates Netz, nur das eigene Subnetz.
        $eingehend | Remove-NetFirewallRule
        foreach ($p in $c.WebUI) {
            $null = New-NetFirewallRule -DisplayName 'HeimKI Weboberflaeche' -Group $c.Gruppe `
                -Direction Inbound -Action Allow -Protocol TCP -LocalPort $c.Port `
                -Program $p -Profile Private -RemoteAddress LocalSubnet
        }
    }
    if ($Aktion -eq 'Sperren') {
        # Ollama und Open WebUI duerfen von sich aus keine Verbindung nach draussen aufbauen.
        $ausgehend | Remove-NetFirewallRule
        foreach ($p in $c.Sperren) {
            $null = New-NetFirewallRule -DisplayName "HeimKI Sperre $(Split-Path $p -Leaf)" -Group $c.Gruppe `
                -Direction Outbound -Action Block -Program $p -Profile Any
        }
    }
    if ($Aktion -eq 'Entsperren') { $ausgehend | Remove-NetFirewallRule }
    if ($Aktion -eq 'Entfernen')  { $alle | Remove-NetFirewallRule }
    exit 0
} catch {
    Write-Host $_ -ForegroundColor Red
    Read-Host 'Enter zum Schliessen'
    exit 1
}
