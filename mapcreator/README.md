# Editor de mapas — Frog Dungeon Escape

Herramienta visual independiente para diseñar las pantallas (`16×9` tiles de `24×24 px`) con el ratón, sin modificar ningún fichero del proyecto de Godot.

## Cómo abrirlo

Abre directamente [`index.html`](index.html) en tu navegador (doble clic o `xdg-open mapcreator/index.html`). No requiere instalar dependencias ni levantar servidor.

## Qué incluye

- **Gráficos procedurales 1:1**: reproduce el dibujo por código de `tile_art.gd` (incluidos los pinchos pixelados escalonados y las velas `i`), `parallax_backdrop.gd`, `waterfall_layer.gd`, `terrain_foreground.gd`, `firefly.gd`, `lighting_layer.gd`, `glow_halo.gd`, `blackout_style.gd`, `fern.gd`, `rock.gd` (variantes pares/impares), `lock.gd`, `icons.gd`, `bat.gd` (murciélagos morados pares/impares), `wasp.gd` (avispa `V`), `hedgehog.gd` (erizo `*`), `fish.gd` (pez `p`), `moving_platform.gd`, `bubble_tile.gd`, `fire_totem.gd`, `fireball.gd`, `falling_block.gd` y `frog_art.gd`.
- **Nuevos elementos**: cascada `a` (con líneas sincronizadas, salpicaduras, siluetas azul oscuro de entidades/plataformas móviles y muros `#` delante (las plataformas `=` quedan detrás del agua)), vela `i` (luz cálida en 3 zonas de 1,5 tiles) y luciérnaga `l` (luz fría en 3 zonas de 0,5 tile).
- **Salas oscuras y modo `_dark`**:
  - Botón **Sala normal / Sala oscura** que alterna los vacíos entre `.` y `' '` y muestra el velo oscuro (`DARK_OVERLAY_ALPHA = 0.80`) con los recortes de luz de velas, luciérnagas y sapo.
  - Botón **`_dark`** que añade o quita el sufijo `_dark` al nombre de la sala y activa la vista de silueta negra (manteniendo color solo en ojos del sapo, hoja del hacha, llave, cancela, ojos/colmillos de murciélagos y bolas de fuego).
  - Casillas **Luz y fondo** y **Silueta `_dark`** abajo para alternar fácilmente entre la vista real del juego y una vista cómoda para editar.
- **Edición con ratón**: pincel (`P`), borrador (`E`), línea (`L`), rectángulo relleno (`R`), relleno por zonas (`G`) y gotero (`I` o `Alt+clic`). Clic derecho siempre borra. `Shift` con el pincel bloquea líneas rectas.
- **Gestión de salas**: crear, duplicar, renombrar, eliminar y reordenar arrastrando o con las flechas `▲` / `▼`. Cada sala tiene historial independiente de deshacer/rehacer (`Ctrl+Z` / `Ctrl+Y`).
- **Conexiones automáticas**: implementa exactamente `edge_openings`, `match_edge_openings` y `derive_links` de `level.gd`. Muestra franjas con los bordes de la sala anterior y siguiente y avisa si hay salidas desalineadas.
- **Importar y exportar**:
  - Empieza siempre vacío (y no restaura copias antiguas de `localStorage`) para trabajar siempre sobre la versión actual de `maps.txt`.
  - Puedes importar `maps.txt` (formato `[id]` + filas, editable con un bloc de notas) usando **Importar maps.txt**, **Pegar código** o arrastrando el fichero sobre la ventana. También sigue aceptando `scripts/level.gd` y bloques `const MAPS`.
  - Con **Exportar MAPS** (`Ctrl+E`) puedes copiar o descargar: todo el `maps.txt`, solo la sala actual en formato `[id]`, o el `maps.txt` / `level.gd` completo actualizado (si lo importaste antes).

## Ficheros en este directorio

- `index.html`: interfaz del editor.
- `styles.css`: estilos oscuros basados en la paleta del juego.
- `renderer.js`: renderizado procedural 1:1 en Canvas 2D.
- `gd-parser.js`: parser/exportador GDScript y lógica de enlaces entre salas.
- `editor.js`: estado interactivo, herramientas y atajos de teclado/ratón.
