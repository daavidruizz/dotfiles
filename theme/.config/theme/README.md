# theme — sistema de colores

Una paleta por tema → cada app lee **su** fichero de colores, generado a partir de esa paleta.

```
themes/<tema>.conf        paleta (única fuente de verdad, formato bash KEY=value)
        │
        │   + templates/*      plantillas con huecos {{KEY}}
        ▼
current/                  ficheros generados del tema activo (los que leen las apps)
```

## Estructura

| Ruta | Qué es |
|---|---|
| `themes/<tema>.conf` | Paleta de un tema. Se puede hacer `source`. |
| `templates/` | Una plantilla por formato. `{{KEY}}` se sustituye por el valor de la paleta. |
| `current/` | Salida generada del tema activo. **No editar a mano.** |
| `current/THEME` | Nombre del tema activo (`monokai-soda`). |

`current/` **no está en git**: cada máquina tiene su tema. `install.sh` lo genera (`set_theme.sh --init`)
con el tema que ya tuviera la máquina, o `catppuccin-mocha` en una instalación nueva. Tras un `git pull`
que cambie plantillas o paletas: `bash install.sh --stow-only` o `set_theme.sh --init`.

## Quién lee qué

| App | Lee | Cómo | Recargar en caliente |
|---|---|---|---|
| GTK3 / GTK4 / Eclipse (Thunar, Espressif, CCS…) | `current/colors.css` | `gtk-3.0/colors.css` lo importa y mapea `t_*` → colores de adw-gtk3/libadwaita | reiniciar la app |
| Waybar | `current/colors.css` | `@import` en `waybar/style.css` (`@t_glass_bg`, `@t_success`…) | `pkill -SIGUSR2 waybar` |
| swaync | `current/colors.css` | `@import` en `swaync/style.css` | `swaync-client -rs` |
| SwayOSD, nwg-dock | `current/colors.css` | `@import` en su `style.css` (`@t_glass_bg`, `@t_glass_fg`) | `set_theme.sh` los reinicia con los mismos argumentos |
| wlogout | `current/colors.css` | `wlogout/colors.css` lo importa y mapea sus nombres antiguos (`primary`, `background`…) | nada, lo lee al abrir |
| Scripts (privacy dots de Waybar) | `current/colors.sh` | `source` del fichero (`$T_GREEN`, `$T_ACCENT`…); para colores en marcado Pango o notificaciones | nada, lo leen cada vez |
| Rofi | `current/rofi.rasi` | `@import` en `rofi/template/glass.rasi` (`@t-accent`…) | nada, lo lee al abrir |
| Kitty | `current/kitty.conf` | `include` en `kitty/kitty.conf` | `pkill -SIGUSR1 kitty` |
| Qt (Kvantum) | `current/kvantum/` | `~/.config/Kvantum/KvTheme` → enlace a `current/kvantum` | reiniciar la app |
| btop | `btop/themes/current.theme` | `btop.conf` siempre dice `color_theme = "current"`; `set_theme.sh` enlaza `current.theme` (local, fuera de git) al tema `BTOP_THEME`. `Default` no tiene fichero y va por nombre | btop lo relee al abrir |
| gsettings | — | `THEME_VARIANT` (`dark`/`light`) → `color-scheme`, `gtk-theme` y `settings.ini` (lo aplica `set_theme.sh`) | inmediato |

Ojo con las rutas: los imports CSS de GTK pueden ser relativos (`../theme/current/…`, GTK normaliza la
ruta). Kitty y Rofi necesitan ruta desde `~`, porque el `..` se resuelve después de seguir el enlace
de stow y acabaría dentro de `dotfiles/<módulo>/`.

## Cambiar de tema

`SUPER + SHIFT + T` abre el selector (rofi, con un icono de colores por tema). También:

```bash
~/.config/hypr/scripts/set_theme.sh                    # menú rofi
~/.config/hypr/scripts/set_theme.sh catppuccin-mocha   # directo
~/.config/hypr/scripts/set_theme.sh --list | --current
```

El script (`hypr/.config/hypr/scripts/set_theme.sh`):

1. Carga la paleta (`source themes/<tema>.conf`).
2. Rellena cada plantilla de `templates/` (`{{KEY}}` → valor) en una carpeta temporal y, si todo va
   bien, la cambia por `current/`. Si a la paleta le falta una clave, se para sin tocar nada.
3. Enlaza el tema de btop (`themes/current.theme`) y aplica `THEME_VARIANT` a gsettings y `settings.ini`.
4. Recarga Kitty, Waybar y swaync, y reinicia SwayOSD y el dock. Las apps GTK/Qt abiertas lo cogen al reiniciarlas.

Los iconos del selector se dibujan desde cada paleta (fondo + acento, rojo, verde, amarillo, cian y
texto) en `~/.cache/theme-previews/`, cada vez que se abre el menú.

Al iniciar sesión, `autostart.lua` llama a `set_theme.sh --session` para reaplicar el modo oscuro/claro
del tema activo.

## Añadir un tema

1. Copiar un tema de `themes/` a `themes/<nuevo>.conf` y cambiar los valores. El script avisa si falta
   alguna clave. Los 16 colores ANSI se pueden sacar de `kitty/.config/kitty/themes/` (170 temas).
2. `BTOP_THEME` tiene que ser un tema de btop (`/usr/share/btop/themes` o `btop/.config/btop/themes`).
3. Si una plantilla necesita una clave nueva, hay que añadirla a **todos** los temas.

## Temas

| Tema | Notas |
|---|---|
| `monokai-soda` | El de Kitty de siempre. btop en `Default`. |
| `vesper` | Colores oficiales del tema de VS Code (raunofreiberg/vesper): negro, melocotón y menta. ANSI construidos con esos colores (Vesper no tiene más). btop en `greyscale`. |
| `oxocarbon` | oxocarbon.nvim (base16). Amarillo y naranja de IBM Carbon, porque Oxocarbon no tiene. ANSI asignados por significado. |
| `kanagawa-dragon` | kanagawa.nvim (paleta `dragon*`) y su tema de Kitty oficial. btop `kanagawa-dragon` de serie. |
| `catppuccin-mocha` | Oficial tal cual (catppuccin/palette v1.8, ANSI de catppuccin/kitty). btop con el tema oficial. |

## Cristal del shell

Waybar, Rofi, swaync, SwayOSD, wlogout y el dock usan `GLASS_BG` (tinte) y `GLASS_FG` (texto).
La opacidad la pone cada app (`alpha(@t_glass_bg, 0.6)` en CSS, sufijo `99` en Rofi), así que cambiar
de tema solo cambia el tono, no lo transparente que es cada cosa. Los realces (hover, seleccionado,
bordes) son blanco translúcido en todas, y sirven con cualquier tema oscuro.

Para volver al cristal neutro en un tema: `GLASS_BG="#000000"` y `GLASS_FG="#ffffff"`.

## Pendiente (no bloqueante)

- **Neovim** no está conectado a los temas: siempre `catppuccin-mocha` (`nvim/lua/plugins/colorscheme.lua`).

- **Hyprlock** y los bordes de Hyprland (hoy `border_size = 0`) no usan el tema.
