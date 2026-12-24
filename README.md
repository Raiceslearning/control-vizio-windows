# Control Vizio para Windows

[English below](#english)

<img src="docs/control.png" alt="Ventana del control remoto con botones de encendido, flechas, volumen, apps y HDMI" width="300">

Un control remoto para televisores **Vizio SmartCast** que se abre en tu PC con Windows. Son unos pocos scripts de PowerShell: no instala programas, no pide cuentas y no usa la nube. Todo ocurre dentro de tu red local.

- Encender, apagar, volumen y silencio
- Flechas, OK, volver, inicio, reproducir y pausa
- Netflix, YouTube, Prime Video, Disney+ y Hulu
- HDMI 1 a 4
- Atajos de teclado

## Requisitos

- Windows 10 u 11 (usa el PowerShell y el `curl` que ya vienen incluidos)
- Un televisor Vizio con SmartCast en la misma red que la PC

## Instalación

1. En GitHub, pulsa **Code → Download ZIP** y descomprímelo en una carpeta que no vayas a mover.
2. Abre **PowerShell** en esa carpeta y ejecuta:

   ```powershell
   Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
   Get-ChildItem *.ps1 | Unblock-File
   .\crear-accesos.ps1
   ```

   La primera línea permite ejecutar scripts locales con tu usuario. La segunda quita el bloqueo de Windows a los archivos descargados. Lee los scripts antes si quieres; son cortos.

3. Enciende el televisor, abre **Control TV** en el escritorio y pulsa **Emparejar TV**.
4. Escribe el PIN que aparece en la pantalla del televisor. Solo se hace una vez.

Si también quieres un acceso directo por función, usa `.\crear-accesos.ps1 -Todos`.

## Teclado

| Tecla | Acción |
|---|---|
| Flechas | Moverse |
| Enter | OK |
| Retroceso | Volver |
| + y − | Volumen |
| M | Silencio |

## Línea de comandos

```powershell
.\tv.ps1 buscar      # muestra los Vizio de tu red
.\tv.ps1 vol-subir
.\tv.ps1 netflix
```

## Privacidad

- Los datos de tu televisor se guardan en `%LOCALAPPDATA%\ControlVizioWindows`, fuera de la carpeta del código. El permiso del televisor se cifra con tu cuenta de Windows.
- Al emparejar, el script prueba el puerto 7345 en las direcciones de tu red local para encontrar el televisor. No se conecta a internet.
- El televisor usa un certificado autofirmado, así que la conexión va cifrada pero no se verifica su identidad. Úsalo solo en una red de confianza.

## Problemas comunes

- **No encuentra el televisor:** comprueba que esté encendido y en la misma red. Si no aparece, el programa te pide su IP. Solo busca en redes de tipo `/24`, las habituales en casa, y en el puerto 7345; los modelos con firmware antiguo pueden usar otro.
- **No enciende el televisor:** activa el inicio rápido (*Quick Start*) en sus ajustes de energía.
- **Una app no abre:** los códigos pueden cambiar según el modelo. Están al principio de `tv.ps1`.

Para desinstalarlo, borra la carpeta, los accesos directos y `%LOCALAPPDATA%\ControlVizioWindows`.

## Créditos y alternativas

Los códigos de teclas y apps vienen de [pyvizio](https://github.com/raman325/pyvizio) (MIT). Si buscas algo más completo, con ejecutable y varios televisores, mira [VizioControl](https://github.com/the-decrypter/VizioControl).

Proyecto no oficial, sin relación con VIZIO. Licencia [MIT](LICENSE). Hecho con ayuda de Claude Code.

---

## English

A remote control for **Vizio SmartCast** TVs that runs on your Windows PC. It is a handful of short PowerShell scripts: nothing to install, no accounts, no cloud. The interface is in Spanish.

**Requirements:** Windows 10 or 11, and a SmartCast TV on the same network.

1. Choose **Code → Download ZIP** and extract it to a folder you won't move.
2. Open **PowerShell** in that folder and run:

   ```powershell
   Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
   Get-ChildItem *.ps1 | Unblock-File
   .\crear-accesos.ps1
   ```

3. Turn on the TV, open **Control TV** on your desktop and select **Emparejar TV** (pair).
4. Enter the PIN shown on the TV. You only do this once.

**Privacy:** your TV's address and its encrypted access token stay in `%LOCALAPPDATA%\ControlVizioWindows`. Pairing checks port 7345 across your local `/24` network to find the TV. Nothing is sent to the internet. The TV uses a self-signed certificate that is not verified, so use this only on a network you trust.

Key and app codes come from [pyvizio](https://github.com/raman325/pyvizio) (MIT). Unofficial project, not affiliated with VIZIO. [MIT](LICENSE) license.
