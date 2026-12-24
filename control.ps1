# Ventana con forma de control remoto. Cada boton ejecuta una accion de tv.ps1.
# -Captura <archivo.png> solo guarda una imagen de la ventana, sin tocar el TV.
param([string]$Captura)

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$ventana = [Windows.Markup.XamlReader]::Parse([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'control.xaml')))
$estado  = $ventana.FindName('Estado')

# Pone los textos del idioma actual en cada boton, segun su Tag.
function Set-Textos($Nodo) {
    if ($Nodo -is [Windows.Controls.Primitives.ButtonBase]) {
        $texto = $script:textos.botones.($Nodo.Tag)
        if ($texto) { $Nodo.Content = $texto }
        $Nodo.ToolTip = $script:textos.nombres.($Nodo.Tag)
        return
    }
    foreach ($hijo in [Windows.LogicalTreeHelper]::GetChildren($Nodo)) {
        if ($hijo -is [Windows.DependencyObject]) { Set-Textos $hijo }
    }
}
function Update-Idioma([string]$Guardar) {
    $script:textos = & (Join-Path $PSScriptRoot 'idioma.ps1') -Guardar $Guardar
    $ventana.Title = $script:textos.mensajes.titulo
    $estado.Text = $script:textos.mensajes.conectando
    Set-Textos $ventana
}
Update-Idioma

if ($Captura) {
    $c = $ventana.Content
    $c.Measure((New-Object Windows.Size 2000, 2000))
    $c.Arrange((New-Object Windows.Rect $c.DesiredSize))
    $c.UpdateLayout()
    $img = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$c.DesiredSize.Width), ([int]$c.DesiredSize.Height), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $img.Render($c)
    $png = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($img))
    $f = [IO.File]::Create($Captura)
    $png.Save($f)
    $f.Close()
    return
}

# Las acciones van en segundo plano, de una en una, para que la ventana no se congele.
$tv = Join-Path $PSScriptRoot 'tv.ps1'
$fondo = [RunspaceFactory]::CreateRunspace()
$fondo.ApartmentState = 'STA'
$fondo.ThreadOptions = 'ReuseThread'
$fondo.Open()
$cola = New-Object 'System.Collections.Generic.Queue[string]'
$script:tarea = $null

function Add-Accion([string]$Nombre) { if ($cola.Count -lt 3) { $cola.Enqueue($Nombre) } }

function Update-Cola {
    if ($script:tarea) {
        if (-not $script:tarea.Espera.IsCompleted) { return }
        $t = $script:tarea
        $script:tarea = $null
        try {
            $salida = $t.PS.EndInvoke($t.Espera) -join ' '
            if ($t.Nombre -eq 'estado') {
                $estado.Text = if ($salida -match 'encendido: True') { $script:textos.mensajes.tvEncendido } else { $script:textos.mensajes.tvApagado }
            }
            else { $estado.Text = $script:textos.mensajes.hecho -f $script:textos.nombres.($t.Nombre) }
        }
        catch { $estado.Text = $_.Exception.GetBaseException().Message }
        $t.PS.Dispose()
    }
    if ($cola.Count -gt 0) {
        $nombre = $cola.Dequeue()
        $ps = [PowerShell]::Create()
        $ps.Runspace = $fondo
        [void]$ps.AddCommand($tv).AddParameter('Accion', $nombre).AddParameter('SinAvisos')
        if ($nombre -eq 'emparejar') { $estado.Text = $script:textos.mensajes.buscando }
        elseif ($nombre -ne 'estado') { $estado.Text = $script:textos.mensajes.enviando -f $script:textos.nombres.$nombre }
        $script:tarea = @{ PS = $ps; Nombre = $nombre; Espera = $ps.BeginInvoke() }
    }
}

$ventana.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent,
    [Windows.RoutedEventHandler] { param($s, $e)
        $accion = $e.OriginalSource.Tag
        if ($accion -eq 'idioma') { Update-Idioma $script:textos.otro; Add-Accion 'estado' }
        elseif ($accion) { Add-Accion $accion }
    })

$atajos = @{
    Up = 'arriba'; Down = 'abajo'; Left = 'izquierda'; Right = 'derecha'; Return = 'ok'; Back = 'volver'
    Add = 'vol-subir'; OemPlus = 'vol-subir'; Subtract = 'vol-bajar'; OemMinus = 'vol-bajar'; M = 'silencio'
}
$ventana.Add_PreviewKeyDown({ param($s, $e)
    $a = $atajos["$($e.Key)"]
    if ($a) { Add-Accion $a; $e.Handled = $true }
})

$reloj = New-Object Windows.Threading.DispatcherTimer
$reloj.Interval = [TimeSpan]::FromMilliseconds(50)
$reloj.Add_Tick({ Update-Cola })

# El acceso directo abre la consola minimizada; esto evita que la ventana herede ese estado.
$ventana.Add_ContentRendered({ $ventana.WindowState = 'Normal'; [void]$ventana.Activate() })
$ventana.Add_Loaded({ $ventana.WindowState = 'Normal'; Add-Accion 'estado'; $reloj.Start() })
$ventana.Add_Closed({ $reloj.Stop(); $fondo.CloseAsync() })
[void]$ventana.ShowDialog()
