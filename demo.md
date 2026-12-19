# Demo: la mazmorra del sapo

Documento de diseño de la demo. Deriva de `idea_general.txt` (sección 3) y lo sustituye como referencia detallada.

Convención: `[SUPUESTO]` = decisión tomada para poder avanzar, pendiente de confirmar.

## 1. Objetivo y alcance

- Una mazmorra, cinco pantallas fijas (P1–P5), sin scroll.
- Objetivo: escapar. La salida está al final de P5.
- Pantalla de título y pantalla de fin.
- La pantalla inicial se define con `START_LEVEL` en `scripts/game.gd` (actualmente `p0`); desde el final se vuelve a empezar por ella.
- Duración objetivo: no prioritaria; se ajustará al pulir la dificultad.

## 2. Reglas globales

### 2.1 Espacio y pantallas

- Resolución 384×216, rejilla de **16×9 tiles de 24×24 px**.
- **Un carácter ASCII = un tile de 24×24.** No se diseña por debajo de esa unidad.
- Todas las pantallas están en una misma línea horizontal.
- Solo se entra y se sale por los bordes izquierdo o derecho, por huecos de 2 tiles de alto.
- Cada pantalla es una escena independiente; no hay scroll.

### 2.2 Movimiento y física

- El sapo ocupa **24×24 px (1 tile)** de tamaño visual. Su **caja de colisión es de 16×18 px**, alineada con los pies y centrada en el cuerpo (4 px de margen a cada lado y 6 px arriba): así cabe por huecos y pasillos de 1 tile de ancho o alto.
- Al mirar o avanzar hacia un lado, los ojos y la barriga verde claro se desplazan 1 px hacia esa dirección (pupilas incluidas), dando una sensación de giro leve de la cara; la cara de sorpresa de la muerte queda centrada.
- Salto: **60 px de alto (2,5 tiles)** y **96 px de largo (4 tiles)**, de pies a pies.
- Carrera: 160 px/s. Impulso de salto: 400 px/s. Gravedad: 1333 px/s² (0,6 s en el aire).
- Altura de salto fija, sin salto variable, para que los puzles sean predecibles.
- Control en el aire: se puede mantener o cambiar la dirección horizontal durante el salto [SUPUESTO: S13].
- Colisiones en coordenadas enteras. La cámara puede usar desplazamientos fraccionarios para la sacudida de pantalla.
- **Atajos de depuración:** `T` pasa a la siguiente pantalla en el orden de `MAPS` (cicla tras la última) y coloca al sapo, con esa salida desarmada para no rebotar, en la puerta `H` más arriba de la primera columna; si no hay ninguna, en la puerta `H` más arriba de la última columna; y si ambas están ocultas (sin `H`), en la primera casilla libre a ras de suelo. `Y` obtiene al instante el hacha y la llave. `Q` termina la demo y muestra la pantalla de FIN. No se usan en la partida normal.

Alcance útil según lo que sube el salto (pies al mismo nivel de salida):

| Sube | Alcance horizontal | En tiles |
|---|---|---|
| 0 tiles (0 px) | 96 px | 4,00 |
| 1 tile (24 px) | 85 px | 3,55 |
| 2 tiles (48 px) | 69 px | 2,90 |
| 3 tiles (72 px) | imposible (máximo 60 px = 2,5 tiles) | — |

Reglas de diseño que salen de ahí:

- Escalón sólido: **1 tile cómodo, 2 tiles máximo**; 3 tiles imposible.
- Hueco en llano: **2 tiles fácil, 3 justo (4,00 exacto), 4 imposible**.
- Subiendo 2 tiles solo se cruza un hueco de 1 tile; subiendo 1 tile, uno de 2.
- Se exige que el sapo quede **entero** sobre la plataforma destino (avance = hueco + 1 tile). Todos los saltos obligatorios del mapa dejan al menos 0,90 tiles de margen; ver 3.3.

### 2.3 Plataformas

- `=` son plataformas **atravesables desde abajo**: se pasa y se aterriza encima al caer.
- Abajo + salto para dejarse caer a través de una `=`.
- Los `#` (muros, suelos, techos, escalones y la plataforma de la cerradura) son sólidos.
- Los murciélagos ignoran las plataformas; las rocas se apoyan en ellas desde arriba.
- Techo sólido: el salto se corta al golpearlo.

### 2.4 Daño y muerte

- Un toque = muerte. No hay corazones ni vidas.
- Animación de muerte estilo *Super Mario Bros. 2*: el sapo pone cara de sorpresa (ojos muy abiertos, boca en «O» y brazos en alto), sale despedido hacia arriba, cae atravesando la pantalla y, al salir por abajo, se funde a negro y se resetea la pantalla.
- Durante la animación de muerte el sapo no acepta controles, sale del grupo `player` y pierde la colisión: ya no activa salidas, pinchos ni murciélagos.
- Al reaparecer tras morir se hace en el **dintel** del borde por el que se entró en la sala.
- Caer a un hueco mortal (`^`) es muerte y reset. P2, P4 y P5 usan esto como reset de la sala.

### 2.5 Hacha

- Es arma y herramienta.
- Cada tile `~` es un helecho independiente con **2 puntos de vida**: el primer hachazo lo debilita (aspecto más estrecho, menos frondas, rama rota) y el segundo lo elimina. Un hachazo nunca corta helechos de tiles vecinos ni de tiles de arriba/abajo.
- Mata murciélagos de un golpe [SUPUESTO].
- Alcance: el tile de delante del sapo a la altura de su cuerpo (1×1 tile, caja de impacto de 20×18 px con margen), sin invadir la columna vecina. Se puede usar en el aire [SUPUESTO].
- Contra **enemigos** el barrido es algo más generoso (28×20 px frente a 20×18) para facilitar acertar a los murciélagos en vuelo; no afecta al corte de helechos.
- Inventario permanente. Sprite de 16×16 (objeto pequeño dentro del tile). El icono del hachazo es el mismo que el del mapa/inventario, girado 45° y volteado horizontalmente para que el filo mire al enemigo.

### 2.6 Empuje de rocas

- Roca de 1 tile (24×24): el dibujo llena todo el tile con esquinas redondeadas en chaflán de 3 px y tres tonos, de modo que al apoyarse en el suelo o apilarse no queda hueco negro entre rocas.
- Empuje en pasos de 6 px, en ambos sentidos.
- **Rocas apiladas:** al empujar cualquier roca, se reúne toda la pila conectada (rocas en contacto vertical por encima o por debajo, aunque estén algo desplazadas en horizontal), se comprueba que todas puedan moverse y se desplaza el conjunto a la vez. Si una está bloqueada, no se mueve ninguna; así la pila nunca se descoloca ni la roca de arriba cae sobre el sapo, se empuje la de arriba o la de abajo.
- La roca cae por bordes y huecos cuando pierde todo el apoyo. En pasos de 6 px desde una columna entera, cae alineada en la columna siguiente [SUPUESTO]. Tras un empuje en horizontal, cada roca de la pila comprueba su apoyo por separado y las que queden al aire caen.
- Las rocas tratan las plataformas `=` como sólidas al desplazarse: se apoyan encima y no atraviesan su lateral ni se quedan pegadas bajo ellas; si una roca de la pila choca con una plataforma, la pila entera se detiene.
- Durante el deslizamiento las rocas y la llave se congelan sin tocar sus capas de colisión. Al reactivar la pantalla se espera un frame de física antes de devolverles el movimiento, para que el servidor registre sus cuerpos y su sonda de apoyo vea a las demás rocas; así no dan un paso de caída de más ni se incrustan entre sí al volver a entrar.
- Si se empuja contra un helecho sin cortar, se queda pegada (solo P5).
- Si cae a un hueco mortal, se pierde hasta el reset [SUPUESTO].
- La llave `K` también cae por gravedad en pasos de 6 px, como las rocas, hasta apoyarse en un sólido o una plataforma `=`; se recoge al tocarla.

### 2.7 Helechos

- Cada tile `~` es un helecho sólido de 24×24 px, con colisión propia y 2 hachazos para desaparecer. Se debilita visiblemente con el primer golpe.
- Bloques de varios tiles `~` se comportan como una columna de helechos independientes: hay que ir cortando tile a tile.
- El sapo no puede saltar una columna completa de 3–4 tiles (máximo 60 px); en P5, con 4 tiles, tampoco desde lo alto de la roca.
- Se colocan en chokepoints, no en mitad de una plataforma abierta.

### 2.8 Persistencia y reset

- Persisten entre pantallas: hacha, llave y cancelas abiertas. La llave se **gasta al abrir un cancelín**: desaparece del inventario y del HUD.
- Al entrar en una pantalla se guarda una fotografía del inventario y de las cancelas abiertas. Al morir o resetear la sala (`R`) se restaura esa fotografía: si entraste con llave la conservas, si la gastaste dentro la llave vuelve y la cancela se cierra. Las cancelas abiertas en pantallas anteriores siguen abiertas.
- Se resetea al entrar y al salir: rocas, helechos, murciélagos y triggers.
- Los objetos recogidos no reaparecen.

### 2.9 Transiciones

- Deslizamiento horizontal entre pantallas.
- **Aparición en el dintel:** al cambiar de pantalla el sapo aparece en la columna de la puerta (`0` si se entra por la izquierda, `15` si se entra por la derecha), en la fila baja del hueco `H`, pisando el umbral. La salida de ese mismo lado queda desarmada hasta que el sapo se adentra en la pantalla, para no rebotar.
- **Retroceder en el dintel:** si el sapo se echa atrás nada más entrar (camina hacia fuera antes de adentrarse), se dispara la transición de vuelta a la pantalla anterior y aparece en su dintel; nunca atraviesa el borde y cae al vacío.
- **Aislamiento durante el deslizamiento:** las dos pantallas implicadas se congelan (procesamiento desactivado) y se desactivan sus colisiones hasta que termina la transición. Los murciélagos, pinchos y salidas de la pantalla vecina no pueden actuar antes de tiempo; al llegar, la pantalla nueva arranca limpia (murciélagos, rocas, helechos y triggers en su estado inicial). Las señales de salida de una pantalla ya abandonada se ignoran.
- Título → P1: fundido a negro y fundido de entrada.
- P5 → fin: fundido a negro y fundido de entrada.

### 2.10 HUD

- Arriba: dos marcos amarillos, hacha y llave.
- Los marcos se ven siempre; el icono aparece al obtener el objeto [SUPUESTO].
- Sin HUD en título y fin.

### 2.11 Murciélagos

- `B` = murciélago rojo: persigue lentamente la x del sapo mientras desciende y aletea oscilando sobre una altura de vuelo.
- `b` = murciélago morado: baja y se balancea horizontalmente alrededor de su columna.
- Ambos mueven las alas continuamente (aleteo en bloques de píxel entero, incluso antes de activarse) y tienen orejas, ojos amarillos y colmillos.
- Ambos matan al tocarlos y mueren de un hachazo.

### 2.12 Sacudida de pantalla

- Sacudida sutil mediante ruido `FastNoiseLite` aplicado al `offset` de una `Camera2D` centrada en pantalla; el HUD, el título y el fundido no se mueven.
- Se dispara al **golpear un helecho con el hacha**, al **matar un murciélago** y al **morir el sapo**.
- Se apaga sola en unas décimas y tiene un tope de acumulación para que varios golpes seguidos no la disparen.
- Constantes ajustables en `scripts/screen_shake.gd`: `MASTER_STRENGTH` (multiplicador global; 0 la desactiva), `MAX_OFFSET` (desplazamiento máximo en px con fuerza 1), `SHAKE_DECAY` (velocidad de apagado), `MAX_STRENGTH` (tope de fuerza acumulada), `NOISE_FREQUENCY`, `NOISE_SPEED` y las fuerzas por evento `FERN_HIT_STRENGTH`, `ENEMY_DEATH_STRENGTH` y `PLAYER_DEATH_STRENGTH`.

### 2.13 Título y final

- Título con el texto «SAPO» en fuente pixelada propia, controles «X, Z, cursores y S» (S activa o silencia el sonido) y un sapo que da saltitos cada 5 s y se va corriendo por la izquierda tras 25 s de inactividad.
- El HUD se oculta en título y final; el final muestra «FIN» y se reinicia la demo con salto, ataque o reset.

### 2.14 Cancelín

- La cerradura `L` se dibuja como un cancelín andaluz muy simple, a bloques gordos de 4 px (sin curvas ni detalles finos): dos postes laterales, dos barrotes verticales, un único travesaño claro, una banda dorada arriba y un escudo dorado con ojo de cerradura abajo.
- Varios `L` apilados se dibujan como una reja continua (la banda dorada solo en el tile de arriba y el escudo/zócalo solo en el de abajo).
- Al abrir con la llave cualquier tile de la reja apilada se abre el cancelín entero.

### 2.15 Llave

- Icono de 16×16 a bloques gruesos, a juego con el cancelín: anilla octogonal de 8×8 con hueco de 4×4, asta de 4 px y dos dientes de 2 px, con tres tonos dorados en bandas de 2 px (sin detalles de 1 px). Sin hombro, dejando 3 px de asta limpia entre la anilla y el primer diente.

### 2.16 Sonido y animación de reposo

- Sonido desactivado por defecto; la tecla `S` alterna entre activado y silenciado en cualquier momento (también en el título).
- Efectos: `jump.ogg` al saltar, `death.wav` al morir el sapo, `collect.mp3` al recoger hacha o llave y al abrir un cancelín, `hit.mp3` al golpear un helecho o un murciélago con el hacha.
- En reposo el sapo baja la cabeza 1 px y vuelve a subir cada 4 s, y cada 10 s cierra los ojos brevemente (0,18 s). Son sólo animación visual: no cambian la caja de colisión 16×18.

## 3. Mapa de la mazmorra

### 3.1 Conexiones

Las conexiones se declaran una sola vez en `LINKS` (`scripts/game.gd`), como enlaces **bidireccionales**:

```gdscript
["p5", "right", "p6", "left", Vector2i(1, 2)]  # pantalla A, borde A, pantalla B, borde B, filas de la puerta
```

Cada enlace genera por sí solo la zona de salida en ambos bordes y la entrada en el borde contrario; ya no hay que repetir la ida y la vuelta ni depende de que exista una `H` visible en el mapa. La fila de la puerta es la misma en los dos lados y siempre abarca 2 tiles.

```
P0 ⇄ P1 ⇄ P2 ⇄ P3 ⇄ P4 ⇄ P5 ⇄ P6 ⇄ P7 ──▶ FIN
            │       │       ▲      │
            └───────┘       └──────┘
   P3 izquierda (filas 6–7) ⇄ hueco de la llave en P2 derecha (filas 6–7)
   P5 derecha (filas 6–7)   ⇄ P6 izquierda (filas 6–7), salida oculta de P6 entre helechos
```

| Pantallas | Borde A | Borde B | Filas | Notas |
|---|---|---|---|---|
| P0 ↔ P1 | derecha | izquierda | 6–7 | — |
| P1 ↔ P2 | derecha | izquierda | 6–7 | helecho de P1 cortado |
| P2 ↔ P3 | derecha | izquierda | 2–3 | plataforma superior |
| P2 ↔ P3 | derecha | izquierda | 6–7 | hueco de la llave en P2 |
| P3 ↔ P4 | derecha | izquierda | 6–7 | — |
| P4 ↔ P5 | derecha | izquierda | 0–1 | cerradura de P4 abierta con llave |
| P5 ↔ P6 | derecha | izquierda | 1–2 | paso normal |
| P5 ↔ P6 | derecha | izquierda | 6–7 | paso inferior; en P6 la columna 0 está tapada con `~`, no con `H` |
| P6 ↔ P7 | derecha | izquierda | 6–7 | — |
| P7 → FIN | derecha | — | 6–7 | solo ida (pantalla `""`) |

Notas:

- **Salida oculta de P6 (abajo a la izquierda):** no hay `H` en la columna 0, filas 6–7, sino helechos `~`. La zona de salida existe igualmente porque la declara el enlace de `LINKS`, y el sapo que llega desde P5 aparece una casilla hacia dentro (columna 1, fila 7), junto al helecho, con la salida izquierda desarmada. Para volver a P5 hay que cortar los helechos de la columna 0 y cruzar el borde; retroceder antes de cortarlos no es posible porque los helechos son sólidos.
- Si el dintel de entrada está tapado, `_entry_position()` busca la primera casilla libre con suelo hacia dentro en esas mismas filas.
- P2 y P3 comparten dos huecos en su frontera: el superior (salida normal) y el inferior (hueco de la llave), ambos de doble sentido.
- El código de conexiones está en `LINKS` y `_find_link()` / `_exit_zones_for()` en `scripts/game.gd`; las zonas de salida se crean en `_spawn_exits()` de `scripts/level.gd`.

### 3.2 Convención ASCII

Cada pantalla se dibuja en **16 columnas × 9 filas**. Cada carácter es un tile de 24×24 px.

```
#  muro / suelo / techo     =  plataforma atravesable
.  aire                     ^  hueco mortal
~  helecho (sólido; 1 tile, 2 hachazos)    o  roca (1 tile)
A  hacha (16×16)            K  llave (16×16)
L  cerradura                S  inicio del sapo
B  aparición de murciélago
H  borde de transición
```

- Los mapas vigentes de la demo jugable están en `scripts/level.gd`; las fichas de las secciones 3 y 4 son el diseño original de referencia y pueden estar desactualizadas respecto a los ajustes hechos en el juego.
- Filas de 0 (arriba) a 8 (suelo). Columnas de 0 a 15.
- Columnas 0 y 15: muro `#` en todo su alto, salvo las **bandas H**, que son siempre 2 filas consecutivas y coinciden en fila con la pantalla vecina.
- Fila 0: borde superior de la pantalla (aire; solo contiene `B`). Fila 8: suelo (con `^` en los huecos).
- El borde de pantalla hace de muro y techo: el sapo no puede salir por arriba ni por los lados sin H, y el salto se corta al tocar la fila 0.

### 3.3 Comprobación de saltos

"Avance" = hueco + 1 tile (el sapo debe quedar entero sobre el destino). "Alcance" = tabla de 2.2. Todo en tiles.

| Pantalla | Salto | Sube | Hueco | Avance | Alcance | Margen |
|---|---|---|---|---|---|---|
| P1 | suelo c4 → plataforma f6 c5 | 2 | 0 | 1 | 2,90 | +1,90 |
| P1 | plataforma f6 c5 → repisa f4 c3 | 2 | 1 | 2 | 2,90 | +0,90 |
| P2 | suelo c3 → suelo c6 (hueco c4–5) | 0 | 2 | 3 | 4,00 | +1,00 |
| P2 | suelo c9 → suelo c11 (roca c10) | 0 | 1 | 2 | 4,00 | +2,00 |
| P2 | roca c8 → plataforma izq. f5 c6 | 2 | 1 | 2 | 2,90 | +0,90 |
| P2 | roca c7 → plataforma izq. f5 c6 | 2 | 0 | 1 | 2,90 | +1,90 |
| P2 | plataforma izq. f5 c6 → plataforma der. f3 c8 | 2 | 1 | 2 | 2,90 | +0,90 |
| P3 | suelo → plataforma f6 c4 (opcional) | 2 | 0 | 1 | 2,90 | +1,90 |
| P3 | plataforma f6 c4 → repisa f4 c2 | 2 | 1 | 2 | 2,90 | +0,90 |
| P4 | suelo c1 → suelo c4 (hueco c2–3) | 0 | 2 | 3 | 4,00 | +1,00 |
| P4 | suelo c5 → escalón 1 f6 c6 | 2 | 0 | 1 | 2,90 | +1,90 |
| P4 | escalón 1 f6 c6 → escalón 2 f4 c7 | 2 | 0 | 1 | 2,90 | +1,90 |
| P4 | escalón 2 f4 c9 → plataforma cerradura f2 c11 | 2 | 1 | 2 | 2,90 | +0,90 |
| P5 | suelo c3 → suelo c6 (hueco c4–5) | 0 | 2 | 3 | 4,00 | +1,00 |
| P5 | suelo c7 → roca f7 c8 | 1 | 0 | 1 | 3,55 | +2,55 |
| P5 | suelo c9 → suelo c7 (roca c8) | 0 | 1 | 2 | 4,00 | +2,00 |
| P5 | roca c11 → escalón 1 f5 c12 | 2 | 0 | 1 | 2,90 | +1,90 |
| P5 | escalón 1 f5 c12 → escalón 2 f3 c13 | 2 | 0 | 1 | 2,90 | +1,90 |

Comprobaciones de que no hay atajos:

- Ningún salto obligatorio usa hueco de 3 tiles (4,00 exacto, de frame perfecto) ni subida de 2,5 tiles (solo se alcanza la altura máxima en el vértice, sin avance horizontal).
- Imposibles a propósito: suelo → plataforma izquierda de P2 (3 tiles de alto); suelo → escalón 1 de P5 (3 tiles de alto); escalón 1 → plataforma de la cerradura en P4 (4 tiles).
- La repisa de P3 (fila 4) sí se puede volver a alcanzar desde el suelo pasando por la plataforma intermedia (fila 6, c4 → repisa c2: sube 2, hueco 1). No es de un solo sentido.
- Los helechos (3 tiles en P1 y P4; 4 tiles en P5) no se saltan desde el suelo (máximo 60 px). En P5, de 4 tiles, tampoco se superan desde lo alto de la roca: el salto llega a 3 tiles sobre el suelo y el helecho mide 4.
- En P2, la roca en la columna 9 solo sirve si se acepta un aterrizaje parcial en la plataforma (21 px de apoyo); con el criterio de apoyo completo, la roca debe estar en la 8, 7 o 6.
- Subir 2 tiles pegado a un muro (roca → escalón) exige mantener la dirección hacia el muro: por encima de 2 tiles de altura se dispone de 0,27 s (43 px) de avance horizontal, de sobra para recorrer 1 tile.

## 4. Fichas de pantalla

### P1 — Inicio

**Función:** enseñar movimiento, salto, recoger el hacha y cortar un helecho.

**ASCII**

```
#..............#
#..~##.........#
#..~... ###=...#
#A.~.........==#
####...........#
##...........~~#
#....===.===..~H
#.S..........~~H
################
```

**Entradas y salidas**

- Inicio del juego: el sapo aparece en `S` (fila 7, columna 2), sobre el suelo.
- Salida: borde derecho, filas 6–7, tras cortar el helecho de la columna 14.

**Elementos**

- Repisa del hacha: fila 4, columnas 0–3, sólida (`#`). Hacha (`A`) en fila 3, columna 1.
- Plataforma intermedia: fila 6, columnas 5–8 (`=`).
- Helecho del pasillo de salida: columna 14, filas 5–7 (3 tiles).
- Sin huecos mortales.

**Solución prevista**

1. Saltar del suelo (columna 4) a la plataforma de la fila 6 (columna 5): sube 2 tiles.
2. Saltar a la izquierda desde la columna 5 a la repisa (columna 3): sube 2 tiles y salva el hueco de la columna 4.
3. Coger el hacha en la columna 1.
4. Bajar al suelo, caminar hasta la columna 13 y cortar el helecho.
5. Salir por el borde derecho.

**Reset**

- Vuelve a su estado inicial al entrar y al salir. El hacha, una vez recogida, no reaparece.

### P2 — La roca y el hueco de la llave

**Función:** puzle de roca-taburete y plataformas; la llave se ve, pero no se alcanza desde la zona principal.

**ASCII**

```
#..............#
#..............#
#..====........H
#.........=====H
##..........####
#..===......#..#
H...........#..H
H.........o.#.KH
####^^##########
```

**Entradas y salidas**

- Entrada: borde izquierdo, filas 6–7 (desde P1).
- Salida superior: borde derecho, filas 2–3 → P3.
- Paso inferior: borde derecho, filas 6–7 → hueco de la llave. Solo se usa desde P3.
- El muro de la columna 12 (filas 4–7) y el techo de las columnas 12–15 (fila 4) cierran el hueco de la llave: la llave (`K`) se ve al otro lado, pero la cámara (columnas 13–14, filas 5–7) solo se abre al borde derecho en las filas 6–7. El techo deja 3 tiles de alto dentro de la cámara (72 px), inalcanzable a saltos desde el suelo, y su cara superior (fila 4) es sólida, así que tampoco se puede bajar desde la plataforma derecha.

**Elementos**

- Hueco mortal: columnas 4–5 del suelo (2 tiles). Es también el reset de la sala.
- Roca (`o`): fila 7, columna 10. Se empuja en ambos sentidos.
- Plataforma izquierda: fila 5, columnas 3–6 (`=`). Sus columnas 4–5 quedan sobre el hueco (columnas 4–5 del suelo).
- Plataforma derecha: fila 3, columnas 8–14 (`=`).
- Llave: fila 7, columna 14. El hueco abre al borde derecho en las filas 6–7.

**Solución prevista**

1. Entrar por la izquierda y saltar el hueco (columnas 4–5) desde la columna 3 hasta la 6.
2. Caminar hasta la columna 9 y saltar por encima de la roca (columna 10) para quedar a su derecha (columna 11).
3. Empujar la roca a la izquierda hasta la columna 8 u 7 (recomendadas). La columna 6 también sirve (la roca queda bajo la plataforma). La columna 9 funciona con el criterio de apoyo parcial, pero el salto es muy justo: aterriza con solo 21 px de cuerpo sobre la plataforma; con apoyo completo es imposible. En la 5 la roca cae al hueco.
4. Subir a la roca (1 tile) y saltar a la plataforma izquierda (2 tiles más).
5. Saltar a la plataforma derecha: sube 2 tiles y salva el hueco de la columna 7.
6. Caminar a la derecha y salir por arriba (filas 2–3).

**Errores y reset**

- Si la roca se empuja a la derecha hasta la columna 11, queda pegada al muro y ya no se puede recuperar.
- Si se empuja a la izquierda hasta la columna 5, cae al hueco y se pierde.
- En ambos casos (o si el sapo cae al hueco) se resetea la sala cayendo al hueco de las columnas 4–5.

**Llave**

- Desde P3, entrar al hueco por el borde derecho (filas 6–7), coger la llave y volver a P3.

**Reset**

- La roca vuelve a la columna 10 y el hueco queda como al principio. La llave reaparece si no estaba en el inventario; si ya se recogió, no vuelve a aparecer.

### P3 — Los tres murciélagos

**Función:** primer combate; bucle de ida y vuelta para conseguir la llave.

**ASCII**

```
#....B..B..B...#
#..............#
H..............#
H..............#
###............#
#..............#
H..............H
H.......~##~...H
################
```

**Entradas y salidas**

- Entrada superior: borde izquierdo, filas 2–3 (desde la plataforma superior de P2). Se aterriza en la repisa de la fila 4. La repisa no es de un solo sentido: desde el suelo se vuelve a subir por la plataforma intermedia (fila 6, c4 → repisa c2).
- Paso inferior izquierdo: borde izquierdo, filas 6–7 → hueco de la llave de P2.
- Salida: borde derecho, filas 6–7 → P4.

**Elementos**

- Repisa de entrada: fila 4, columnas 0–2 (sólida).
- Plataforma intermedia: fila 6, columnas 4–7 (`=`). Opcional; sirve de apoyo para pelear.
- Suelo continuo; sin huecos.
- Tres murciélagos aparecen en el techo (`B`, fila 0) en las columnas 5, 8 y 11 al tocar el sapo el suelo por primera vez.

**Enemigos**

- Rojo (columna 5): cae en diagonal hacia el punto del suelo donde esté el sapo, lo sobrepasa y sigue hasta salir de la pantalla.
- Morados oscuros (columnas 8 y 11): caen en vertical; al llegar a la altura del sapo se mueven hacia él en horizontal; si lo superan, siguen y desaparecen.

**Solución prevista**

1. Entrar por arriba a la izquierda y caer al suelo.
2. Al tocar el suelo se dispara la aparición de los tres murciélagos.
3. Esquivarlos o matarlos con el hacha.
4. Ir a la izquierda a ras de suelo, salir por el borde izquierdo (filas 6–7) → hueco de la llave en P2. Coger la llave y volver a P3.
5. Al volver a P3 se resetea la sala y los murciélagos vuelven a aparecer al tocar el suelo.
6. Salir por la derecha a ras de suelo → P4.

**Reset**

- Los tres murciélagos reaparecen y el trigger se rearma en cada entrada.

### P4 — La pirámide y la cerradura

**Función:** huecos mortales, helecho, escalera piramidal y cerradura que se abre con la llave.

**ASCII**

```
#....B..B......H
#.............LH
#===...==..#####
##.............#
#######........#
#....#....=====#
H....~.........#
H....~.......###
##^^#####^^#####
```

**Entradas y salidas**

- Entrada: borde izquierdo, filas 6–7.
- Salida: borde derecho, filas 0–1, sobre la plataforma de la cerradura.

**Elementos**

- Hueco mortal 1: columnas 2–3 del suelo.
- Helecho: columna 5, filas 5–7 (3 tiles). Bloquea la subida a la pirámide.
- Pirámide (sólida):
  - Escalón 1: fila 6, columnas 6–9. Superficie en la fila 6 (2 tiles sobre el suelo).
  - Escalón 2: fila 4, columnas 7–9. Superficie en la fila 4 (2 tiles sobre el escalón 1).
- La columna 9 del escalón 1 vuela sobre el hueco 2 y deja un pasillo de 1 tile de alto en las columnas 6–8 (fila 7). No hace falta usarlo.
- Hueco mortal 2: columnas 9–10 del suelo.
- Plataforma de la cerradura: fila 2, columnas 11–15, **sólida** (`#`).
- Cerradura (`L`): fila 1, columna 14. Se abre al tocarla con la llave en el inventario.

**Enemigos**

- Dos murciélagos rojos desde el techo (`B`, fila 0): columnas 5 y 8, es decir, x = 120 px (primer tercio) y x = 192 px (mitad).
- Se activan al superar el sapo esas columnas.
- El murciélago rojo se lanza en diagonal hacia el punto del suelo bajo el sapo y sigue su trayectoria hasta salir.

**Solución prevista**

1. Entrar por la izquierda y saltar el hueco 1 desde la columna 1 hasta la 4.
2. Cortar el helecho desde el suelo (columna 4).
3. Subir al escalón 1 (columna 6, fila 6): saltar en vertical desde la columna 5 y moverse a la derecha en el aire (o saltar corriendo desde la columna 3–4). Si se salta corriendo desde la columna 5, el sapo choca con el techo del pasillo bajo el escalón (fila 7, columnas 6–8). Luego subir al escalón 2 (columna 7, fila 4), 2 tiles cada salto; esquivar o matar los murciélagos.
4. Saltar desde la columna 9 del escalón 2 a la plataforma de la cerradura (columna 11): sube 2 tiles y salva el hueco de la columna 10.
5. Tocar la cerradura (columna 14) con la llave en el inventario: se abre.
6. Salir por la derecha (filas 0–1) → P5.

**Reset**

- Helecho, cerradura y murciélagos vuelven a su estado inicial. La llave se gasta al abrir la cerradura: desaparece del inventario y del HUD.

### P5 — La roca y la escalera

**Función:** puzle final de roca + helechos + escalera; salida de la mazmorra.

**ASCII**

```
H.~~#..........#
H.~.#..........H
##.............H
#.............##
#............###
#...........####
#....~......####
#..o.~~.....####
#^##############
```

**Entradas y salidas**

- Entrada: borde izquierdo, filas 0–1 (desde la plataforma de la cerradura de P4). Se aterriza en la repisa de la fila 2.
- Salida normal: borde derecho, filas 1–2, subiendo la escalera → P6.
- Salida inferior: borde derecho, filas 6–7 → salida oculta de P6 (entre los helechos de su columna 0). Las filas 6–7 de la columna 15 forman una banda `H` en P5; en P6 son `~` en la columna 0.

**Elementos**

- Repisa superior: fila 2, columnas 0–1 (sólida). Es de un solo sentido: una vez en el suelo no se puede volver a subir.
- Hueco mortal: columnas 4–5 del suelo. Es el reset de la sala.
- Roca (`o`): fila 7, columna 8, pegada a los helechos.
- Helechos: columnas 9–11, filas 4–7 (**4 tiles**, 96 px). Con 3 tiles el sapo podría encaramarse a lo alto desde la roca y saltar a la escalera; con 4 no.
- Escalera (sólida):
  - Escalón 1: filas 5–7, columnas 12–15. Superficie en la fila 5 (3 tiles sobre el suelo).
  - Escalón 2: filas 3–4, columnas 13–15. Superficie en la fila 3 (2 tiles sobre el escalón 1).
- El escalón 1 está a 3 tiles del suelo: **solo se alcanza desde la roca** (desde el suelo, 72 px > 60 px de salto).

**Solución prevista**

1. Entrar por la izquierda y aterrizar en la repisa (fila 2, columna 1).
2. Caer al suelo (columnas 1–2) y saltar el hueco de las columnas 4–5 desde la columna 3 hasta la 6 o la 7.
3. La roca está en la columna 8, pegada a los helechos (columnas 9–11): subir a la roca (columna 8, sube 1 tile) y cortar desde lo alto el helecho de la columna 9 (el hachazo alcanza la columna 9 a la altura del cuerpo).
4. Bajar al suelo por la derecha (columna 9, ya despejada) y cortar los helechos de las columnas 10 y 11 avanzando por el suelo (desde la 9 se corta la 10; desde la 10, la 11). La columna 9 no se puede cortar desde el suelo a la izquierda porque la roca tapa el hachazo.
5. Volver a la izquierda de la roca: desde el suelo de la columna 9, saltar por encima de la roca (columna 8) hasta la columna 7.
6. Empujar la roca a la derecha hasta la columna 11, pegada al escalón 1.
7. Subir a la roca (columna 11) y saltar al escalón 1 (columna 12); luego al escalón 2 (columna 13). 2 tiles cada salto.
8. Caminar a la columna 14 y salir por la derecha (filas 1–2) → FIN.

**Errores y reset**

- Sin cortar los helechos, la roca no pasa de la columna 8 y el sapo no puede cruzar: la sala no tiene solución.
- Si se empuja la roca a la izquierda hasta la columna 5, cae al hueco y se pierde (solo se puede empujar a la izquierda tras cortar la columna 9 y colocarse a la derecha de la roca).
- En ambos casos se resetea cayendo al hueco de las columnas 4–5.

**Reset**

- La roca vuelve a la columna 8 y los helechos reaparecen en cada entrada.

## 5. Supuestos

| # | Supuesto | Por qué importa |
|---|---|---|
| S1 | Al morir se resetea la pantalla y se reaparece en el borde de entrada, no en el último punto seguro. | P2, P4 y P5 usan caer al hueco para resetear. |
| S2 | El hachazo golpea sólo el tile de delante del sapo a la altura de su cuerpo (1×1 tile), se puede usar en el aire y cada helecho necesita 2 hachazos (el primero lo debilita). | Cortar desde el suelo (P1, P4, P5) y desde lo alto de la roca (P5, columna 9). |
| S3 | El hachazo mata al murciélago de un golpe; contra enemigos usa una caja algo más generosa (28×20) que contra helechos (20×18). Cualquier contacto con un murciélago mata al sapo. | Combate de P3 y P4. |
| S4 | El hacha y la llave se recogen al tocarlas; el hacha no se consume y la llave sí se gasta al abrir la cerradura. | Inventario y HUD. |
| S5 | La cerradura consume la llave: al abrirla desaparece del inventario y del HUD. | P4. |
| S6 | La roca cae cuando pierde todo el apoyo; en pasos de 6 px desde una columna entera, cae alineada en la columna siguiente. La llave cae igual hasta apoyarse. | P2: si se empuja de más, la roca pasa de la columna 6 a la 5 y cae al hueco. En P5, empujada a la izquierda hasta la 5, cae al mismo tipo de hueco. |
| S7 | La roca que cae a un hueco mortal se pierde hasta el reset. | P2 y P5. |
| S8 | El sapo cae si ninguna parte de sus pies pisa suelo; en `=` solo se aterriza desde arriba. | Plataformas atravesables. |
| S9 | La fila 0 y las columnas 0/15 sin H son límites de pantalla: muro y techo; el salto se corta al golpear el techo. | En P5, saltar en la repisa corta el salto contra el borde superior. |
| S10 | Las transiciones se disparan al entrar en la banda H (2 filas) y colocan al sapo en el dintel de la banda H equivalente de la pantalla vecina, sin control durante el deslizamiento y con ambas pantallas congeladas y sin colisiones hasta terminar. | Conexiones de 3.1. |
| S11 | El HUD muestra siempre los dos marcos; el icono aparece al obtener el objeto. El hacha no desaparece; la llave sí al usarla en la cerradura. | HUD. |
| S12 | El murciélago rojo persigue lentamente la x del sapo mientras desciende y aletea en vertical; el morado baja y se balancea en horizontal. | P3 y P4. |
| S13 | Control horizontal en el aire: la velocidad horizontal se puede mantener, soltar o invertir durante el salto. | P4 (salto vertical en la col5 y moverse a la derecha sobre el escalón 1) y P5 (saltar sobre la roca y ajustar la caída en la col7). |
| S14 | La caja de colisión del sapo es 16×18 px aunque su sprite mida 24×24; la animación de muerte lo saca de las colisiones. | Huecos y pasillos de 1 tile; pinchos y murciélagos. |
| S15 | La cámara se sacude con ruido al golpear helechos, matar enemigos y morir; es configurable y se apaga sola. | Feedback de combate y muerte. |

## 6. Checklist de implementación

### Global

- [ ] Proyecto Godot 4 con viewport 384×216, escala entera y filtro nearest (5× exacto a 1080p).
- [ ] Sapo 24×24 con carrera 160 px/s, impulso 400 px/s y gravedad 1333 px/s²; salto fijo de 60×96 px, sin salto variable.
- [ ] Colisiones en coordenadas enteras; el techo sólido corta el salto; el borde de pantalla hace de muro y techo.
- [ ] Plataformas `=` en capa one-way: se atraviesan desde abajo, se aterriza encima y se baja con Abajo + Salto.
- [ ] Hacha: recogida, ataque 1×1 delante, corte de helecho entero, muerte de murciélago de un golpe, uso en el aire.
- [ ] Roca: empuje en pasos de 6 px en ambos sentidos, caída al perder el apoyo, pegado a helecho sin cortar, pérdida en hueco.
- [ ] Persistencia de hacha y llave; reset de sala al entrar y al salir (roca, helechos, murciélagos, triggers, cerradura).
- [ ] HUD con dos marcos amarillos e iconos que aparecen al obtener el objeto; oculto en título y fin.
- [ ] Transición por deslizamiento horizontal entre salas; fundido a negro en título → P1 y P5 → fin.
- [ ] Bandas H de 2 filas alineadas entre salas vecinas; control bloqueado durante las transiciones.
- [ ] Pantallas de título y fin.

### Por pantalla

- [ ] **P1:** inicio en `S`; repisa con hacha; plataforma intermedia; el helecho de la columna 14 bloquea la salida hasta cortarlo.
- [ ] **P2:** hueco/reset en columnas 4–5; roca en la columna 10 empujable a 9, 8, 7 o 6 (recomendadas 7–8; la 9 solo con apoyo parcial; la 6 queda bajo la plataforma); la plataforma izquierda es inalcanzable sin la roca; muro y techo del hueco de la llave; llave accesible solo desde P3.
- [ ] **P3:** repisa de entrada (se vuelve a subir desde el suelo por la plataforma intermedia: c4 → c2); tres murciélagos (rojo en diagonal, dos morados en vertical y luego horizontal); bandas H superior izquierda, inferior izquierda y derecha.
- [ ] **P4:** dos huecos mortales; el helecho bloquea la pirámide; murciélagos rojos en columnas 5 y 8; cerradura solo se abre con la llave; salida solo desde la plataforma superior.
- [ ] **P5:** repisa de entrada de un solo sentido; roca en la columna 8 pegada a los helechos de 4 tiles (columnas 9–11); sin cortar los helechos la sala no se resuelve; la roca se empuja a la columna 11 tras cortar las columnas 9–11; escalón 1 inalcanzable desde el suelo sin la roca; resets por el hueco de columnas 4–5.

### Pruebas de aceptación

- [ ] Cada pantalla se completa siguiendo su solución prevista sin muertes.
- [ ] Funcionan las alternativas: roca en la columna 6, 7 u 8 (y 9 con apoyo parcial) en P2; en P5, cortar la columna 9 desde lo alto de la roca y las columnas 10–11 desde el suelo.
- [ ] Los callejones sin salida de P2 (roca en la columna 11, pegada al muro) y P5 (roca en el hueco de la columna 5) se recuperan cayendo al hueco mortal.
- [ ] Los saltos marcados como imposibles en 3.3 no se pueden hacer.

## 7. Pendientes

- Confirmar los supuestos S1–S15.
- Playtest de la física: velocidad, altura y alcance; valorar coyote time o buffer de salto para que el hueco de 2 tiles no frustre.
- Ajustar dificultad y duración (los patrones de los murciélagos son lo menos definido).
- Arte y sonido: biblia de estilo, fondos, animaciones, HUD, título y fin.
- Escenas/prefabs en Godot: sapo, muro, plataforma, helecho, roca, murciélago, llave, hacha, cerradura, HUD y transición.
- Plan de implementación por hitos (una pantalla primero, luego el resto).
