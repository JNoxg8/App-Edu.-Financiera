# Compila la app y la deja lista para publicar con el backend.
#
#   .\publicar.ps1                 -> version web + APK
#   .\publicar.ps1 -SoloWeb        -> solo la version web
#
# La version web se copia al backend (src/main/resources/META-INF/resources),
# que la sirve en https://zenfiapp.onrender.com/zenfi/ . Despues hay
# que hacer commit y push del backend a develop para que Render la despliegue.
#
# No se copia la carpeta canvaskit (37 MB): la app la descarga del CDN de Google.

param(
    # El frontend vive en la carpeta frontend/ del repositorio del backend
    [string]$Backend = "$PSScriptRoot\..",
    [switch]$SoloWeb
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$destino = Join-Path $Backend "src\main\resources\META-INF\resources"
if (-not (Test-Path (Join-Path $Backend "pom.xml"))) {
    throw "No se encontro el backend en $Backend (usa -Backend <ruta>)"
}

Write-Host "Compilando la version web..."
flutter build web --release --base-href /zenfi/
if ($LASTEXITCODE -ne 0) { throw "Fallo la compilacion web" }

# Se borra la version anterior para que no queden archivos viejos. Con
# -SoloWeb el APK no se recompila, asi que se conserva el ya publicado.
New-Item -ItemType Directory -Force $destino | Out-Null
Get-ChildItem $destino |
    Where-Object { -not ($SoloWeb -and $_.Name -eq "zenfi.apk") } |
    Remove-Item -Recurse -Force
if ($SoloWeb -and -not (Test-Path (Join-Path $destino "zenfi.apk"))) {
    Write-Warning "No hay zenfi.apk publicado: ejecuta .\publicar.ps1 sin -SoloWeb para generarlo"
}
Get-ChildItem build\web | Where-Object { $_.Name -ne "canvaskit" } |
    Copy-Item -Destination $destino -Recurse
Write-Host "Version web copiada a $destino"

if (-not $SoloWeb) {
    Write-Host "Compilando el APK..."
    flutter build apk --release --split-per-abi
    if ($LASTEXITCODE -ne 0) { throw "Fallo la compilacion del APK" }
    # El de arm64 sirve para casi todos los celulares actuales y pesa ~19 MB
    Copy-Item build\app\outputs\flutter-apk\app-arm64-v8a-release.apk (Join-Path $destino "zenfi.apk")
    Write-Host "APK copiado: se descarga en https://zenfiapp.onrender.com/zenfi/zenfi.apk"
}
