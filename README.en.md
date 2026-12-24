# Vizio Remote for Windows

[Español](README.md) · **English**

<img src="docs/control.png" alt="Remote control window, shown in Spanish, with power, arrow, volume, app and HDMI buttons" width="300">

A remote control for **Vizio SmartCast** TVs that opens on your Windows PC. It is a handful of short PowerShell scripts: no programs to install, no accounts and no cloud. Everything stays on your local network.

- Power, volume and mute
- Arrows, OK, back, home, play and pause
- Netflix, YouTube, Prime Video, Disney+ and Hulu
- HDMI 1 to 4
- Keyboard shortcuts
- English and Spanish: it follows your Windows language, and the bottom-right button switches it

## Requirements

- Windows 10 or 11 (uses the PowerShell and `curl` that come with it)
- A Vizio SmartCast TV on the same network as the PC

## Setup

1. On GitHub, choose **Code → Download ZIP** and extract it to a folder you won't move.
2. Open **PowerShell** in that folder and run:

   ```powershell
   Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
   Get-ChildItem *.ps1 | Unblock-File
   .\crear-accesos.ps1
   ```

   The first line lets your user run local scripts. The second removes the Windows block on downloaded files. Read the scripts first if you like; they are short.

3. Turn on the TV, open **TV Remote** on your desktop and select **Pair TV**.
4. Enter the PIN shown on the TV. You only do this once.

For one shortcut per function as well, use `.\crear-accesos.ps1 -All`.

## Keyboard

| Key | Action |
|---|---|
| Arrows | Move |
| Enter | OK |
| Backspace | Back |
| + and − | Volume |
| M | Mute |

## Command line

Action names are in Spanish:

```powershell
.\tv.ps1 buscar      # list the Vizio TVs on your network
.\tv.ps1 vol-subir   # volume up
.\tv.ps1 netflix
```

## Privacy

- Your TV's details are kept in `%LOCALAPPDATA%\ControlVizioWindows`, outside the code folder. The TV's access token is encrypted with your Windows account.
- When pairing, the script checks port 7345 on your local network addresses to find the TV. It does not connect to the internet.
- The TV uses a self-signed certificate, so the connection is encrypted but the TV's identity is not verified. Use this only on a network you trust.

## Troubleshooting

- **It can't find the TV:** check that the TV is on and on the same network. If it still isn't found, you are asked for its IP address. The search covers only `/24` networks, the usual kind at home, and port 7345; older firmware may use another port.
- **It won't turn the TV on:** enable *Quick Start* in the TV's power settings.
- **An app doesn't open:** codes can vary by model. They are at the top of `tv.ps1`.

To uninstall, delete the folder, the shortcuts and `%LOCALAPPDATA%\ControlVizioWindows`.

## Other languages

All texts are in `textos.json`. To add a language, copy the `en` block, change its code and translate it.

## Credits and alternatives

Key and app codes come from [pyvizio](https://github.com/raman325/pyvizio) (MIT). For something more complete, with an executable and support for several TVs, see [VizioControl](https://github.com/the-decrypter/VizioControl).

Unofficial project, not affiliated with VIZIO. [MIT](LICENSE) license. Made with help from Claude Code.
