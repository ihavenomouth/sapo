# Editor de mapas — Frog Dungeon Escape

Herramienta visual independiente para diseñar las pantallas (`16×9` tiles de `24×24 px`) con el ratón, sin modificar ningún fichero del proyecto de Godot.

## Cómo abrirlo

Abre directamente [`index.html`](index.html) en tu navegador (doble clic o `xdg-open mapcreator/index.html`). No requiere instalar dependencias ni levantar servidor.

## Qué incluye

- **Gráficos procedurales 1:1**: reproduce el dibujo por código de `level.gd`, `fern.gd`, `rock.gd`, `lock.gd`, `icons.gd`, `bat.gd` (incluyendo la variante distinta de murciélagos morados pares), `moving_platform.gd`, `bubble_tile.gd`, `fire_totem.gd`, `fireball.gd`, `falling_block.gd` y `frog_art.gd`. También muestra una vista previa para el tile planificado `a` (cascada, Lote 8).
- **Edición con ratón**: pincel (`P`), borrador (`E`), línea (`L`), rectángulo relleno (`R`), relleno por zonas (`G`) y gotero (`I` o `Alt+clic`). Clic derecho siempre borra. `Shift` con el pincel bloquea líneas rectas.
- **Gestión de salas**: crear, duplicar, renombrar, eliminar y reordenar arrastrando o con las flechas `▲` / `▼`. Cada sala tiene historial independiente de deshacer/rehacer (`Ctrl+Z` / `Ctrl+Y`).
- **Conexiones automáticas**: implementa exactamente `edge_openings`, `match_edge_openings` y `derive_links` de `level.gd`. Muestra franjas con los bordes de la sala anterior y siguiente y avisa si hay salidas desalineadas.
- **Salas oscuras**: botón **Sala normal / Sala oscura** que convierte todos los vacíos entre `.` y `' '` y previsualiza el velo oscuro (`DARK_OVERLAY_ALPHA = 0.80`).
- **Importar y exportar**:
  - Empieza siempre vacío (y no restaura copias antiguas de `localStorage`) para trabajar siempre sobre la versión actual de `scripts/level.gd`.
  - Puedes importar `scripts/level.gd` usando **Importar level.gd**, **Pegar código** o arrastrando el fichero sobre la ventana.
  - Con **Exportar MAPS** (`Ctrl+E`) puedes copiar o descargar: todo el bloque `const MAPS := { ... }`, solo la sala actual, o el `level.gd` completo actualizado (si lo importaste antes).

## Ficheros en este directorio

- `index.html`: interfaz del editor.
- `styles.css`: estilos oscuros basados en la paleta del juego.
- `renderer.js`: renderizado procedural 1:1 en Canvas 2D.
- `gd-parser.js`: parser/exportador GDScript y lógica de enlaces entre salas.
- `editor.js`: estado interactivo, herramientas y atajos de teclado/ratón.
