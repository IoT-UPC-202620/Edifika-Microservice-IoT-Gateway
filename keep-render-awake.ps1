# Mantiene despiertos los servicios de Edifika en Render (plan free) durante una demo.
# Render duerme cada servicio tras 15 min sin trafico HTTP y tarda 1-2 min en despertar.
# Uso: .\keep-render-awake.ps1            (3 horas)
#      .\keep-render-awake.ps1 -Hours 1.5
# Termina solo: el plan free tiene 750 horas al mes para todo el workspace, no lo dejes 24/7.
param([double]$Hours = 3, [int]$EveryMinutes = 10)

$urls = @(
    'https://edifika-web.onrender.com',
    'https://edifika-api-gateway.onrender.com',
    'https://edifika-iam-zx6f.onrender.com',
    'https://edifika-residential-894y.onrender.com',
    'https://edifika-reservation-8nug.onrender.com',
    'https://edifika-payment-1mze.onrender.com',
    'https://edifika-communications.onrender.com',
    'https://edifika-forum-7fy6.onrender.com',
    'https://edifika-iot-access.onrender.com',
    'https://edifika-iot-telemetry.onrender.com'
)

$until = (Get-Date).AddHours($Hours)
Write-Host "Manteniendo $($urls.Count) servicios despiertos hasta $($until.ToString('HH:mm')) (cada $EveryMinutes min)."
while ((Get-Date) -lt $until) {
    $jobs = $urls | ForEach-Object {
        Start-Job -ArgumentList $_ -ScriptBlock {
            param($u)
            try { $code = (Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 180).StatusCode }
            catch { $code = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 'sin respuesta' } }
            "{0,-48} {1}" -f $u, $code
        }
    }
    Write-Host "--- $(Get-Date -Format 'HH:mm:ss')"
    $jobs | Wait-Job | Receive-Job | ForEach-Object { Write-Host $_ }
    $jobs | Remove-Job
    Start-Sleep -Seconds ($EveryMinutes * 60)
}
Write-Host 'Listo: los servicios volveran a dormir tras 15 min sin uso.'
