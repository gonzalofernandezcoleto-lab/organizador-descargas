<#
.SYNOPSIS
  Ordena una carpeta (por defecto, Descargas) moviendo cada archivo a una subcarpeta según su tipo.

.DESCRIPTION
  - Imágenes, Vídeos, Música, Documentos, Comprimidos, Programas, Código y Otros.
  - Modo -Simular: enseña qué haría sin mover nada.
  - Nunca sobrescribe: si ya existe un archivo con ese nombre, añade (1), (2)...
  - Ignora archivos que se están descargando (.crdownload, .part, .tmp) y los modificados hace menos de -MinutosEspera.
  - Guarda un registro CSV de cada movimiento para poder deshacerlo con -Deshacer.

.EXAMPLE
  .\organizar.ps1 -Simular
  .\organizar.ps1
  .\organizar.ps1 -Carpeta "D:\Fotos sueltas" -PorMes
  .\organizar.ps1 -Deshacer
  .\organizar.ps1 -Programar   # lo ejecuta solo cada día a las 21:00
#>
param(
  [string]$Carpeta = (Join-Path $env:USERPROFILE 'Downloads'),
  [switch]$Simular,
  [switch]$PorMes,
  [int]$MinutosEspera = 10,
  [switch]$Deshacer,
  [switch]$Programar,
  [string]$Hora = '21:00'
)

$ErrorActionPreference = 'Stop'
$registro = Join-Path $Carpeta '.organizador_registro.csv'

$tipos = [ordered]@{
  'Imágenes'    = 'jpg','jpeg','png','gif','webp','bmp','heic','svg','ico','tif','tiff','raw'
  'Vídeos'      = 'mp4','mov','avi','mkv','webm','wmv','flv','m4v'
  'Música'      = 'mp3','wav','flac','aac','ogg','m4a','wma','opus'
  'Documentos'  = 'pdf','doc','docx','xls','xlsx','ppt','pptx','txt','odt','ods','csv','rtf','md','epub'
  'Comprimidos' = 'zip','rar','7z','tar','gz','bz2','xz'
  'Programas'   = 'exe','msi','msix','appx','bat','cmd','apk'
  'Código'      = 'html','css','js','ts','json','py','ps1','java','c','cpp','cs','xml','yml','yaml','sql'
}
$ignorar = 'crdownload','part','tmp','download','partial'

function Get-Categoria([string]$ext) {
  $e = $ext.TrimStart('.').ToLower()
  foreach ($k in $tipos.Keys) { if ($tipos[$k] -contains $e) { return $k } }
  return 'Otros'
}

function Get-NombreLibre([string]$destino) {
  if (-not (Test-Path -LiteralPath $destino)) { return $destino }
  $dir = Split-Path $destino; $base = [IO.Path]::GetFileNameWithoutExtension($destino); $ext = [IO.Path]::GetExtension($destino)
  $n = 1
  do { $c = Join-Path $dir "$base ($n)$ext"; $n++ } while (Test-Path -LiteralPath $c)
  return $c
}

if ($Programar) {
  $script = $MyInvocation.MyCommand.Path
  $accion = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$script`" -Carpeta `"$Carpeta`""
  $disparador = New-ScheduledTaskTrigger -Daily -At $Hora
  Register-ScheduledTask -TaskName 'Organizador de Descargas' -Action $accion -Trigger $disparador -Description 'Ordena la carpeta de descargas cada día' -Force | Out-Null
  Write-Host "Listo: se ordenará '$Carpeta' cada día a las $Hora. Para quitarlo: Unregister-ScheduledTask -TaskName 'Organizador de Descargas'"
  return
}

if ($Deshacer) {
  if (-not (Test-Path -LiteralPath $registro)) { Write-Host 'No hay nada que deshacer.'; return }
  $filas = Import-Csv -LiteralPath $registro
  [array]::Reverse($filas)
  $ok = 0
  foreach ($f in $filas) {
    if (Test-Path -LiteralPath $f.Destino) {
      $vuelta = Get-NombreLibre $f.Origen
      if ($Simular) { Write-Host "[simulación] $($f.Destino) -> $vuelta" } else { Move-Item -LiteralPath $f.Destino -Destination $vuelta; $ok++ }
    }
  }
  if (-not $Simular) {
    Remove-Item -LiteralPath $registro
    foreach ($k in @($tipos.Keys) + 'Otros') {
      $dir = Join-Path $Carpeta $k
      if (Test-Path -LiteralPath $dir) {
        Get-ChildItem -LiteralPath $dir -Directory | Where-Object { -not (Get-ChildItem -LiteralPath $_.FullName -Force) } | Remove-Item
        if (-not (Get-ChildItem -LiteralPath $dir -Force)) { Remove-Item -LiteralPath $dir }
      }
    }
    Write-Host "Deshecho: $ok archivos devueltos a su sitio." }
  return
}

if (-not (Test-Path -LiteralPath $Carpeta)) { throw "No existe la carpeta: $Carpeta" }
$limite = (Get-Date).AddMinutes(-$MinutosEspera)
$archivos = Get-ChildItem -LiteralPath $Carpeta -File | Where-Object {
  $_.Name -notlike '.organizador_*' -and
  ($ignorar -notcontains $_.Extension.TrimStart('.').ToLower()) -and
  $_.LastWriteTime -lt $limite
}

$movidos = @(); $resumen = @{}
foreach ($a in $archivos) {
  $cat = Get-Categoria $a.Extension
  $sub = if ($PorMes) { Join-Path $cat $a.LastWriteTime.ToString('yyyy-MM') } else { $cat }
  $dirDestino = Join-Path $Carpeta $sub
  $destino = Get-NombreLibre (Join-Path $dirDestino $a.Name)
  $resumen[$cat] = 1 + [int]$resumen[$cat]
  if ($Simular) { Write-Host "[simulación] $($a.Name) -> $sub\" ; continue }
  New-Item -ItemType Directory -Force -Path $dirDestino | Out-Null
  Move-Item -LiteralPath $a.FullName -Destination $destino
  $movidos += [pscustomobject]@{ Fecha = (Get-Date).ToString('s'); Origen = $a.FullName; Destino = $destino }
}

if ($movidos.Count) { $movidos | Export-Csv -LiteralPath $registro -NoTypeInformation -Append -Encoding UTF8 }
$titulo = if ($Simular) { 'Se moverían' } else { 'Movidos' }
Write-Host "$titulo $($archivos.Count) archivos:"
$resumen.GetEnumerator() | Sort-Object Name | ForEach-Object { Write-Host ("  {0,-12} {1}" -f $_.Name, $_.Value) }
