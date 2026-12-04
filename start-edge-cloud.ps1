# Levanta el Edge Gateway apuntando a la nube con las variables de .env.cloud.
# Uso:  .\start-edge-cloud.ps1            (desde la carpeta del repo)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$envFile = Join-Path $PSScriptRoot '.env.cloud'
if (-not (Test-Path $envFile)) { throw "Falta .env.cloud: copia .env.cloud.example y llena los valores." }

Get-Content $envFile | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith('#') -and $line.Contains('=')) {
        $name, $value = $line.Split('=', 2)
        [Environment]::SetEnvironmentVariable($name.Trim(), $value.Trim(), 'Process')
    }
}
foreach ($required in 'EDGE_SYNC_API_KEY', 'EDGE_AMQP_URL', 'EDGE_SERVICE_TOKEN') {
    if (-not [Environment]::GetEnvironmentVariable($required)) { throw "Falta $required en .env.cloud" }
}
New-Item -ItemType Directory -Force (Split-Path $env:EDGE_DATABASE_PATH) | Out-Null

# Los avisos de pip/python en stderr no son errores: se revisa el codigo de salida.
$ErrorActionPreference = 'Continue'
if (-not (Test-Path '.venv\installed.txt')) {
    if (-not (Test-Path '.venv\Scripts\python.exe')) { python -m venv .venv }
    .\.venv\Scripts\python -m pip install -q --disable-pip-version-check -r requirements.txt
    if ($LASTEXITCODE -ne 0) { throw "No se pudieron instalar las dependencias" }
    Set-Content '.venv\installed.txt' (Get-Date)
}
Write-Host "Edge $env:EDGE_GATEWAY_ID -> $env:EDGE_SYNC_BASE_URL | MQTT $env:EDGE_MQTT_HOST ($env:EDGE_MQTT_TOPIC_PREFIX)"
.\.venv\Scripts\python main.py
