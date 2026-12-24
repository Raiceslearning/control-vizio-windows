# Crea "Control TV" en el escritorio.
# Con -Todos crea tambien la carpeta "TV Vizio" con un acceso directo por accion.
param([switch]$Todos)

$escritorio = [Environment]::GetFolderPath('Desktop')
$shell = New-Object -ComObject WScript.Shell

function New-Acceso($Ruta, $Argumentos) {
    $a = $shell.CreateShortcut($Ruta)
    $a.TargetPath       = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $a.Arguments        = $Argumentos
    $a.WorkingDirectory = $PSScriptRoot
    $a.WindowStyle      = 7   # consola minimizada
    $a.Save()
    "Creado: $Ruta"
}

New-Acceso (Join-Path $escritorio 'Control TV.lnk') "-NoProfile -STA -File `"$(Join-Path $PSScriptRoot 'control.ps1')`""

if ($Todos) {
    $accesos = [ordered]@{
        '0 Emparejar TV' = 'emparejar'
        'Encender'       = 'encender'
        'Apagar'         = 'apagar'
        'Subir volumen'  = 'vol-subir'
        'Bajar volumen'  = 'vol-bajar'
        'Silencio'       = 'silencio'
        'Netflix'        = 'netflix'
        'YouTube'        = 'youtube'
        'Prime Video'    = 'prime'
        'Disney Plus'    = 'disney'
        'Hulu'           = 'hulu'
        'HDMI 1'         = 'hdmi1'
        'HDMI 2'         = 'hdmi2'
        'HDMI 3'         = 'hdmi3'
        'HDMI 4'         = 'hdmi4'
    }
    $carpeta = Join-Path $escritorio 'TV Vizio'
    if (-not (Test-Path -LiteralPath $carpeta)) { [void](New-Item -ItemType Directory -Path $carpeta) }
    foreach ($nombre in $accesos.Keys) {
        New-Acceso (Join-Path $carpeta "$nombre.lnk") "-NoProfile -File `"$(Join-Path $PSScriptRoot 'tv.ps1')`" $($accesos[$nombre])"
    }
}
