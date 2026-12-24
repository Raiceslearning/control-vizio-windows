# Crea el acceso directo del control en el escritorio. / Creates the desktop shortcut.
# Con -Todos (o -All) crea tambien una carpeta con un acceso directo por accion.
param([Alias('All')][switch]$Todos)

$textos = & (Join-Path $PSScriptRoot 'idioma.ps1')
$escritorio = [Environment]::GetFolderPath('Desktop')
$shell = New-Object -ComObject WScript.Shell

function New-Acceso($Ruta, $Argumentos) {
    $a = $shell.CreateShortcut($Ruta)
    $a.TargetPath       = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $a.Arguments        = $Argumentos
    $a.WorkingDirectory = $PSScriptRoot
    $a.WindowStyle      = 7   # consola minimizada
    $a.Save()
    $textos.mensajes.creado -f $Ruta
}

New-Acceso (Join-Path $escritorio "$($textos.mensajes.acceso).lnk") "-NoProfile -STA -File `"$(Join-Path $PSScriptRoot 'control.ps1')`""

if ($Todos) {
    $carpeta = Join-Path $escritorio $textos.mensajes.carpeta
    if (-not (Test-Path -LiteralPath $carpeta)) { [void](New-Item -ItemType Directory -Path $carpeta) }
    foreach ($accion in 'emparejar', 'encender', 'apagar', 'vol-subir', 'vol-bajar', 'silencio', 'netflix', 'youtube', 'prime', 'disney', 'hulu', 'hdmi1', 'hdmi2', 'hdmi3', 'hdmi4') {
        New-Acceso (Join-Path $carpeta "$($textos.nombres.$accion).lnk") "-NoProfile -File `"$(Join-Path $PSScriptRoot 'tv.ps1')`" $accion"
    }
}
