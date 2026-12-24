# Control de televisores Vizio SmartCast por la red local.
# Uso: tv.ps1 <accion>   (buscar, emparejar, estado, encender, apagar, netflix, hdmi1, ...)
# Con -SinAvisos los errores se devuelven a quien llama (lo usa control.ps1).
param([Parameter(Mandatory = $true)][string]$Accion, [switch]$SinAvisos)

$DeviceId   = 'control-vizio-windows'
$DeviceName = 'Windows PC'
# Los datos de tu TV se guardan en tu perfil de Windows, nunca junto al codigo.
$Datos      = Join-Path $env:LOCALAPPDATA 'ControlVizioWindows'
$ConfigFile = Join-Path $Datos 'config.json'
$TokenFile  = Join-Path $Datos 'token.dat'

$Teclas = @{
    apagar = @(11, 0); encender = @(11, 1)
    'vol-bajar' = @(5, 0); 'vol-subir' = @(5, 1); silencio = @(5, 4)
    arriba = @(3, 8); abajo = @(3, 0); izquierda = @(3, 1); derecha = @(3, 7); ok = @(3, 2)
    volver = @(4, 0); inicio = @(4, 15); play = @(2, 3); pausa = @(2, 2)
}
# Nombre = NAME_SPACE, APP_ID
$Apps = @{
    netflix = @(3, '1'); youtube = @(5, '1'); prime = @(2, '4')
    disney = @(2, '75'); hulu = @(2, '3')
}

Add-Type -AssemblyName System.Windows.Forms, Microsoft.VisualBasic
function Show-Aviso($Texto) { [void][System.Windows.Forms.MessageBox]::Show($Texto, 'TV Vizio') }
function Read-Texto($Pregunta) { [Microsoft.VisualBasic.Interaction]::InputBox($Pregunta, 'TV Vizio').Trim() }

function Invoke-Tv($Metodo, $Ruta, $Cuerpo, $Token) {
    # El certificado del TV es autofirmado, por eso "insecure" (solo red local).
    # La configuracion va por stdin para no exponer el token en la linea de comandos.
    $cfg = @("url = `"https://${script:TvIp}:7345$Ruta`"", "request = $Metodo", 'insecure', 'silent', 'max-time = 8',
        'header = "Content-Type: application/json"')
    if ($Token) { $cfg += "header = `"AUTH: $Token`"" }
    if ($Cuerpo) {
        $json = ($Cuerpo | ConvertTo-Json -Depth 6 -Compress).Replace('\', '\\').Replace('"', '\"')
        $cfg += "data = `"$json`""
    }
    $texto = ($cfg -join "`n") | & curl.exe -K -
    if (-not $texto) { throw 'El televisor no responde. Revisa que este enchufado y conectado a la red.' }
    $r = ($texto -join '') | ConvertFrom-Json
    if ($r.STATUS.RESULT -ne 'SUCCESS') { throw "El televisor respondio: $($r.STATUS.RESULT) - $($r.STATUS.DETAIL)" }
    $r
}

function Find-Tv {
    # Prueba el puerto 7345 en la red local (/24) y confirma que lo que responde es un Vizio.
    $locales = Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway } | ForEach-Object { $_.IPv4Address.IPAddress }
    $pruebas = foreach ($local in $locales) {
        $red = $local.Substring(0, $local.LastIndexOf('.'))
        foreach ($n in 1..254) {
            $c = New-Object System.Net.Sockets.TcpClient
            [pscustomobject]@{ Ip = "$red.$n"; Cliente = $c; Tarea = $c.ConnectAsync("$red.$n", 7345) }
        }
    }
    Start-Sleep -Seconds 4
    $abiertos = $pruebas | Where-Object { $_.Tarea.Status -eq 'RanToCompletion' } | ForEach-Object { $_.Ip }
    $pruebas | ForEach-Object { $_.Cliente.Close() }
    foreach ($ip in ($abiertos | Select-Object -Unique)) {
        $script:TvIp = $ip
        try {
            $v = (Invoke-Tv GET '/state/device/deviceinfo').ITEMS[0].VALUE
            [pscustomobject]@{ Ip = $ip; Nombre = $v.CAST_NAME; Modelo = $v.MODEL_NAME }
        } catch {}
    }
}

function Select-Tv {
    $lista = @(Find-Tv)
    if ($lista.Count -eq 1) { return $lista[0].Ip }
    if ($lista.Count -gt 1) {
        $menu = for ($n = 0; $n -lt $lista.Count; $n++) { "$($n + 1). $($lista[$n].Nombre) $($lista[$n].Modelo) ($($lista[$n].Ip))" }
        $num = 0
        $texto = Read-Texto "Encontre varios televisores. Escribe el numero:`n`n$($menu -join "`n")"
        if (-not [int]::TryParse($texto, [ref]$num) -or $num -lt 1 -or $num -gt $lista.Count) { throw 'Emparejamiento cancelado.' }
        return $lista[$num - 1].Ip
    }
    $ip = Read-Texto 'No encontre el televisor. Escribe su direccion IP (esta en sus ajustes de red):'
    if ($ip -notmatch '^\d{1,3}(\.\d{1,3}){3}$') { throw 'Emparejamiento cancelado: la direccion IP no es valida.' }
    $ip
}

function Test-Encendido { (Invoke-Tv GET '/state/device/power_mode').ITEMS[0].VALUE -eq 1 }

function Send-Tecla($Codigo, $Token) {
    [void](Invoke-Tv PUT '/key_command/' @{ KEYLIST = @(@{ CODESET = $Codigo[0]; CODE = $Codigo[1]; ACTION = 'KEYPRESS' }) } $Token)
}

function Start-Emparejar {
    $script:TvIp = Select-Tv
    if (-not (Test-Encendido)) { throw 'Enciende el televisor con el control remoto y vuelve a intentarlo.' }
    $i = (Invoke-Tv PUT '/pairing/start' @{ DEVICE_ID = $DeviceId; DEVICE_NAME = $DeviceName }).ITEM
    $bien = $false
    try {
        $pin = Read-Texto 'Escribe el PIN que aparece en el televisor:'
        if (-not $pin) { throw 'Emparejamiento cancelado.' }
        $r = Invoke-Tv PUT '/pairing/pair' @{
            DEVICE_ID = $DeviceId; CHALLENGE_TYPE = [int]$i.CHALLENGE_TYPE
            RESPONSE_VALUE = $pin; PAIRING_REQ_TOKEN = [int]$i.PAIRING_REQ_TOKEN
        }
        if (-not (Test-Path -LiteralPath $Datos)) { [void](New-Item -ItemType Directory -Path $Datos) }
        # Cifrado con la cuenta de Windows: solo este usuario en esta PC puede leerlo.
        ConvertTo-SecureString $r.ITEM.AUTH_TOKEN -AsPlainText -Force | ConvertFrom-SecureString | Set-Content -LiteralPath $TokenFile -Encoding ascii
        $mac = Get-NetNeighbor -AddressFamily IPv4 | Where-Object { $_.IPAddress -eq $script:TvIp } | Select-Object -First 1 -ExpandProperty LinkLayerAddress
        @{ Ip = $script:TvIp; Mac = $mac } | ConvertTo-Json | Set-Content -LiteralPath $ConfigFile -Encoding ascii
        $bien = $true
    } finally {
        if (-not $bien) {
            try { [void](Invoke-Tv PUT '/pairing/cancel' @{ DEVICE_ID = $DeviceId; DEVICE_NAME = $DeviceName }) } catch {}
        }
    }
    Show-Aviso 'Listo. Ya puedes usar el control.'
}

function Get-Token {
    $s = Get-Content -LiteralPath $TokenFile | ConvertTo-SecureString
    (New-Object System.Net.NetworkCredential('', $s)).Password
}

function Start-SiApagado($Token) {
    if (Test-Encendido) { return }
    Send-Tecla $Teclas.encender $Token
    for ($n = 0; $n -lt 20; $n++) {
        Start-Sleep -Seconds 1
        if (Test-Encendido) { Start-Sleep -Seconds 4; return }
    }
    throw 'El televisor no encendio a tiempo.'
}

function Set-Entrada($Nombre, $Token) {
    $base = '/menu_native/dynamic/tv_settings/devices'
    $lista = (Invoke-Tv GET "$base/name_input" $null $Token).ITEMS
    $destino = $lista | Where-Object { ($_.CNAME -replace '\W') -eq $Nombre } | Select-Object -First 1
    if (-not $destino) { throw "No encontre la entrada $Nombre." }
    $actual = (Invoke-Tv GET "$base/current_input" $null $Token).ITEMS[0]
    if ($actual.VALUE -in $destino.NAME, $destino.CNAME) { return }
    [void](Invoke-Tv PUT "$base/current_input" @{ REQUEST = 'MODIFY'; VALUE = $destino.NAME; HASHVAL = $actual.HASHVAL } $Token)
}

try {
    if ($Accion -eq 'buscar') { Find-Tv; return }
    if ($Accion -eq 'emparejar') { Start-Emparejar; return }

    if (-not (Test-Path -LiteralPath $ConfigFile) -or -not (Test-Path -LiteralPath $TokenFile)) {
        throw 'Falta emparejar el televisor. Enciendelo y usa "Emparejar TV".'
    }
    $config = Get-Content -LiteralPath $ConfigFile -Raw | ConvertFrom-Json
    $script:TvIp = $config.Ip
    # Si el router le cambio la IP al TV, se busca por su MAC.
    if ($config.Mac) {
        $vecino = Get-NetNeighbor -AddressFamily IPv4 -ErrorAction SilentlyContinue |
            Where-Object { $_.LinkLayerAddress -eq $config.Mac -and $_.State -notin 'Unreachable', 'Incomplete' } | Select-Object -First 1
        if ($vecino) { $script:TvIp = $vecino.IPAddress }
    }

    if ($Accion -eq 'estado') { "encendido: $(Test-Encendido), emparejado: True"; return }
    $token = Get-Token
    if ($Teclas.ContainsKey($Accion)) { Send-Tecla $Teclas[$Accion] $token }
    elseif ($Apps.ContainsKey($Accion)) {
        Start-SiApagado $token
        $a = $Apps[$Accion]
        [void](Invoke-Tv PUT '/app/launch' @{ VALUE = @{ NAME_SPACE = $a[0]; APP_ID = $a[1]; MESSAGE = $null } } $token)
    }
    elseif ($Accion -match '^hdmi[1-4]$') { Start-SiApagado $token; Set-Entrada $Accion $token }
    else { throw "Accion desconocida: $Accion" }
} catch {
    if ($SinAvisos) { throw }
    Show-Aviso $_.Exception.Message
    exit 1
}
