# Medir Market desde PowerShell: no requiere instalar módulos.
param(
    [string]$BaseUrl = "https://market-main-99lt.onrender.com",
    [int]$Repeticiones = 5
)
$base = $BaseUrl.TrimEnd('/')
$repeticionesValidas = [Math]::Min(15, [Math]::Max(2, $Repeticiones))
Write-Host "Comparación de tiempos HTTP: primera vs solicitudes siguientes"
$endpoints = @("/", "/assets/app.js", "/jsp-Interfaz/interfaz.jsp?tienda=market")
foreach ($ruta in $endpoints) {
  Write-Host "`nRuta: $ruta"
  for ($i=1; $i -le $repeticionesValidas; $i++) {
    $medicion = curl.exe -L -s -o NUL -w "codigo=%{http_code} ttfb=%{time_starttransfer}s total=%{time_total}s" --max-time 45 "$base$ruta"
    Write-Host "Intento $i : $medicion"
    if ($i -lt $repeticionesValidas) { Start-Sleep -Seconds 2 }
  }
}
Write-Host "`nConsejo: compara el primer intento tras 15 min sin uso con los siguientes (servicio activo)."
