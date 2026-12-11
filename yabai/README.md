# yabai en macOS 27 — notas de instalación

Estado del stack de ventanas desde el 2026-10-21 (macOS 27.0.1 "Golden Gate", Apple Silicon):

| Herramienta | Versión | Origen |
|---|---|---|
| yabai | v7.1.28-macos27.5 (fork macOS 27) | tap `aryanmendpara/yabai` |
| borders (JankyBorders) | v1.9.0 | tap `felixkratz/formulae` |
| skhd | v0.3.9 | sin cambios, sigue el de siempre |

## Por qué un fork

El yabai oficial (`asmvik/formulae`, antes koekeishiya) **no soporta macOS 27**:
cambiaron los offsets del Dock que usa el scripting addition, el chequeo de versión
rechaza major 27, y el Dock ya no auto-carga el scripting addition. El fork
"Golden Gate" ([aryanmendpara/homebrew-yabai](https://github.com/aryanmendpara/homebrew-yabai),
repo [VenusCrazy/yabai](https://github.com/VenusCrazy/yabai)) parchea las tres cosas.

```sh
brew install aryanmendpara/yabai/yabai
```

Ojo: el tap original `venuscrazy/yabai` murió; el fork sigue en `aryanmendpara/yabai`.
Homebrew ahora exige confiar el tap (`brew trust aryanmendpara/yabai`) — mientras un tap
está sin confiar, **`brew outdated` lo ignora en silencio**, así que las actualizaciones
del fork no aparecen solas: revisar el tap a mano de vez en cuando.

Cuando el upstream soporte macOS 27: desinstalar, untap, e instalar
`asmvik/formulae/yabai` (habrá que re-otorgar Accesibilidad y regenerar el sudoers).

## Prerrequisitos que ya están puestos (no tocar)

- SIP parcial: Filesystem Protections y Debugging Restrictions deshabilitados
  (`csrutil status` dice "Custom Configuration").
- `nvram boot-args=-arm64e_preview_abi`.

## Scripting addition en macOS 27

Como el Dock ya no lo auto-carga, hay dos piezas:

1. **Regla sudoers** en `/private/etc/sudoers.d/yabai`, con el binario anclado
   por hash SHA-256 para que `sudo yabai --load-sa` no pida contraseña:

   ```
   emilio ALL=(root) NOPASSWD: sha256:<hash> /opt/homebrew/bin/yabai --load-sa
   ```

2. **Dos líneas al inicio de `yabairc`** (ya están): la señal `dock_did_restart`
   que re-inyecta cuando el Dock se reinicia, y un `--load-sa` inicial.

## ⚠️ Después de cada `brew upgrade yabai`

1. El hash del binario cambia → **regenerar la regla sudoers**:
   ```sh
   set BIN (command -v yabai)
   echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 $BIN | cut -d ' ' -f 1) $BIN --load-sa" \
     | sudo tee /private/etc/sudoers.d/yabai
   sudo visudo -c -f /private/etc/sudoers.d/yabai
   ```
2. La firma (ad-hoc) cambia → **re-otorgar Accesibilidad** en
   Ajustes del Sistema → Privacidad y seguridad → Accesibilidad. Ojo: macOS deja
   la entrada vieja y agrega la nueva *apagada*; hay que prender la nueva.
   Esto aplica igual a borders.

## Troubleshooting

- **yabai no corre y el log dice `could not access accessibility features`**:
  falta el permiso de Accesibilidad del binario nuevo (ver arriba). launchd deja
  de reintentar; después de otorgarlo:
  `launchctl kickstart -k gui/501/com.asmvik.yabai`
- **`failed to inject payload into Dock.app`**: versión de yabai vieja para el
  macOS actual. Cada release de macOS mueve los offsets del Dock.
- **Espacios no cambian pero las ventanas sí se acomodan**: el scripting addition
  no está cargado; correr `sudo yabai --load-sa`.
- Logs del servicio: `/tmp/yabai_emilio.err.log` y `.out.log`.
- **Borde fantasma de borders sobre espacio vacío**: es una app oculta con ⌘H
  (pasó con Mail). Des-ocultar la app lo "atrapa"; cerrarla o des-ocultarla lo quita.
- **Hueco fantasma en el mosaico tras "cerrar" una app** (pasó con Spotify, 2026-12-10):
  cerrar la ventana no cierra la app, y yabai nunca recibe el evento de destrucción —
  la ventana sigue tiled con `is-visible: false`. Remedio: salir de la app de verdad
  (⌘Q / `osascript -e 'quit app "X"'`), o reiniciar yabai con
  `launchctl kickstart -k gui/501/com.asmvik.yabai`. Apps Electron/Chromium son las típicas.
- Launch agent viejo `~/Library/LaunchAgents/com.koekeishiya.yabai.plist`
  (dic 2024): borrar si sigue ahí — compite con `com.asmvik.yabai.plist` al login.

## Historial

- **2026-12-10**: yabai 7.1.27 → 7.1.28-macos27.5 ("allow space commands during
  mission control" — arregla hotkeys fallando alrededor de cambios de espacio).
  El tap `venuscrazy/yabai` desapareció; desinstalar + `brew trust aryanmendpara/yabai`
  + instalar desde ahí. Sudoers regenerado, Accesibilidad re-otorgada, borrado el
  launch agent viejo `com.koekeishiya.yabai.plist`.
- **2026-10-21**: migración a macOS 27. yabai 7.1.5 → fork 7.1.27 (requirió
  actualizar Command Line Tools a Xcode 27.0); borders 1.6.0 → 1.9.0
  (`brew trust --formula felixkratz/formulae/borders` porque el tap estaba sin
  confiar); regla sudoers nueva con hash; dos líneas de carga del SA en yabairc;
  typo corregido en yabairc (`yabai -m mouse_drop_action` → `yabai -m config
  mouse_drop_action`). skhd no necesitó cambios.
