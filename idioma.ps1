# Devuelve los textos de textos.json en el idioma elegido, o en el de Windows.
# Returns the texts in the chosen language, or in the Windows one.
# -Guardar es|en recuerda la eleccion.
param([string]$Guardar)

$datos   = Join-Path $env:LOCALAPPDATA 'ControlVizioWindows'
$archivo = Join-Path $datos 'idioma.txt'
if ($Guardar) {
    if (-not (Test-Path -LiteralPath $datos)) { [void](New-Item -ItemType Directory -Path $datos) }
    Set-Content -LiteralPath $archivo -Value $Guardar -Encoding ascii
}
$todos  = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'textos.json')) | ConvertFrom-Json
$codigo = if (Test-Path -LiteralPath $archivo) { "$(Get-Content -LiteralPath $archivo -TotalCount 1)".Trim() } else { (Get-UICulture).TwoLetterISOLanguageName }
if ($codigo -notin $todos.PSObject.Properties.Name) { $codigo = 'en' }
$todos.$codigo
