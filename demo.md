# Demo: la mazmorra del sapo

Documento de diseño de la demo. Deriva de `idea_general.txt` (sección 3) y lo sustituye como referencia detallada.

Convención: `[SUPUESTO]` = decisión tomada para poder avanzar, pendiente de confirmar.

## 1. Objetivo y alcance

- Una mazmorra de 28 pantallas fijas (`p0`–`p27`), sin scroll.
- Objetivo: escapar. La salida está al final de la última pantalla (`p27`).
- Pantalla de título y pantalla de fin.
- La pantalla inicial se define con `START_LEVEL` en `scripts/game.gd` (actualmente `p20`); desde el final se vuelve a empezar por ella.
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
- Altura de salto fija, sin salto variable, para que los puzles sean predecibles. El sapo tampoco hereda la velocidad vertical de una plataforma móvil o de una roca que rebota al saltar (`platform_on_leave = PLATFORM_ON_LEAVE_DO_NOTHING` en `scripts/frog.gd`): el salto desde ellas siempre es de 400 px/s.
- Control en el aire: se puede mantener o cambiar la dirección horizontal durante el salto [SUPUESTO: S13].
- Colisiones en coordenadas enteras. La cámara puede usar desplazamientos fraccionarios para la sacudida de pantalla.
- **Arranque directo sin `S`:** al empezar la partida en una pantalla (constante `START_LEVEL` de `scripts/game.gd`) cuyo mapa no tiene marcador `S`, el sapo aparece en la primera columna, en el primer hueco `H` que haya (fila baja de la banda, pisando el umbral). Si esa casilla estuviera ocupada, aparece en la misma fila del primer `H` pero en la siguiente columna hacia dentro (o hacia la izquierda si la puerta está en el borde derecho). Si no hay puertas `H` visibles, usa la primera casilla libre a ras de suelo (`Level.default_start_position()`). Si el mapa sí tiene `S`, manda `S`.
- **Atajos de depuración:** `T` pasa a la siguiente pantalla en el orden de `MAPS` (cicla tras la última) y coloca al sapo, con esa salida desarmada para no rebotar, en la puerta `H` más arriba de la primera columna; si no hay ninguna, en la puerta `H` más arriba de la última columna; y si ambas están ocultas (sin `H`), en la primera casilla libre a ras de suelo. `Y` obtiene al instante el hacha y la llave. `Q` cierra el juego en cualquier pantalla (título, partida o FIN). `U` muestra durante 2 s el identificador de la pantalla actual (`MAPA pXX`) en la esquina superior derecha del HUD y lo escribe en consola. No se usan en la partida normal.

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
- Cada `#` de la fila 0 (la de arriba del todo, en cualquier columna) prolonga su colisión hacia arriba como si encima hubiera más muros apilados: no se puede saltar por encima de él ni salir del nivel por ahí. Los huecos sin `#` de la fila 0 siguen abiertos.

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
- En los primeros fotogramas del hachazo el arma se estira unos píxeles (smear). Si el golpe conecta con un helecho, un murciélago o una roca, el sapo retrocede un poco en sentido contrario; ver 2.17 y 2.20.

### 2.6 Empuje de rocas

- Roca de 1 tile (24×24): el dibujo llena todo el tile con esquinas redondeadas en chaflán de 3 px y tres tonos, de modo que al apoyarse en el suelo o apilarse no queda hueco negro entre rocas.
- **Variante par/impar:** las rocas se numeran en orden de aparición en el mapa (1-based). Las impares (1ª, 3ª, 5ª…) usan la paleta original gris-azulada y las pares (2ª, 4ª, 6ª…) una piedra algo más cálida con una grieta diagonal y una pequeña muesca; la silueta y la colisión son idénticas. Se asigna en `Level._spawn_rock()` con `rock_variant_for_order()` y se dibuja en `scripts/rock.gd` (`variant`).
- Empuje en pasos de 6 px, en ambos sentidos.
- **Rocas apiladas:** al empujar una roca se reúne la pila conectada: las rocas que se apoyan encima de ella (aunque estén algo desplazadas en horizontal) y las de debajo sólo si están fusionadas, es decir, alineadas en la misma columna. Se comprueba que todas puedan moverse y se desplaza el conjunto a la vez; si una está bloqueada, no se mueve ninguna. Así, en una pila alineada el empuje mueve toda la columna sin descolocarla, pero si la roca de arriba está ligeramente desplazada respecto a la de abajo, empujar la de arriba mueve sólo a ella y a las que tenga encima, nunca a la de abajo porque no están fusionadas (ver 2.20).
- **Hachazo a una roca:** al golpear una roca con el hacha, sólo esa roca se desplaza 8 px en el sentido del golpe (si cabe; si hay un muro, otra roca o una plataforma en medio, no se mueve). No arrastra a las que tenga encima o debajo, lo que permite romper columnas y abrir huecos en una pila. Suena `hit.mp3` y el sapo recibe el retroceso habitual del hachazo (ver 2.20).
- La roca cae por bordes y huecos cuando pierde todo el apoyo. En pasos de 6 px desde una columna entera, cae alineada en la columna siguiente [SUPUESTO]. Tras un empuje en horizontal, cada roca de la pila comprueba su apoyo por separado y las que queden al aire caen. Si cae sobre una burbuja `O`, rebota hacia arriba con un arco de 480 px/s (alcanza 3 tiles) y vuelve a caer; si hay techo justo encima no rebota y se deja caer.
- Las rocas tratan las plataformas `=` como sólidas al desplazarse: se apoyan encima y no atraviesan su lateral ni se quedan pegadas bajo ellas; si una roca de la pila choca con una plataforma, la pila entera se detiene.
- Durante el deslizamiento las rocas y la llave se congelan sin tocar sus capas de colisión. Al reactivar la pantalla se espera un frame de física antes de devolverles el movimiento, para que el servidor registre sus cuerpos y su sonda de apoyo vea a las demás rocas; así no dan un paso de caída de más ni se incrustan entre sí al volver a entrar.
- Si se empuja contra un helecho sin cortar, se queda pegada (solo P5).
- Si cae a un hueco mortal, se pierde hasta el reset [SUPUESTO].
- La llave `K` también cae por gravedad en pasos de 6 px, como las rocas, hasta apoyarse en un sólido o una plataforma `=`; se recoge al tocarla.

### 2.7 Helechos

- Cada tile `~` es un helecho sólido de 24×24 px, con colisión propia y 2 hachazos para desaparecer. Se debilita visiblemente con el primer golpe.
- Cada hachazo suelta una ráfaga de hojas pixeladas que caen y se desvanecen; ver 2.17.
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
- **Animación al conseguir un objeto:** el marco recién llenado empieza a 0,82×, rebota hasta 1,30× en el 28 % de la animación (0,34 s), sube 3 px con un destello en el borde y vuelve suavemente a su tamaño y sitio. Sólo se anima el marco que se llena (hacha o llave); al gastar la llave o reiniciar se cancela. Implementado con `pop_scale()`, `pop_lift()` y el seguimiento de `inventory_changed` en `scripts/hud.gd`.

### 2.11 Murciélagos

- `B` = murciélago rojo: persigue lentamente la x del sapo mientras desciende y aletea oscilando sobre una altura de vuelo.
- `b` = murciélago morado: se balancea horizontalmente alrededor de su columna. Se numeran por orden de aparición en la sala: los impares conservan su descenso y balanceo de siempre; los pares ajustan poco a poco su altura para igualar la del sapo (80% de la velocidad de seguimiento), se balancean un 10% más rápido y con 24 px más de amplitud, y tienen un diseño propio: orejas y colmillos más largos, ojos más juntos y un morado más profundo y menos malva (ver 2.17).
- Ambos mueven las alas continuamente (aleteo en bloques de píxel entero, incluso antes de activarse) y tienen orejas, ojos amarillos y colmillos.
- Ambos matan al tocarlos y mueren con un hachazo. Al morir no desaparecen de inmediato: desactivan su caja de impacto y hacen una breve animación de giro, encogimiento y retroceso antes de esfumarse (ver 2.17).

### 2.12 Sacudida de pantalla

- Sacudida sutil mediante ruido `FastNoiseLite` aplicado al `offset` de una `Camera2D` centrada en pantalla; el HUD, el título y el fundido no se mueven.
- Se dispara al **golpear un helecho con el hacha**, al **matar un murciélago** y al **morir el sapo**, además de una sacudida suave al **aterrizar desde una caída alta** (ver 2.17).
- Se apaga sola en unas décimas y tiene un tope de acumulación para que varios golpes seguidos no la disparen.
- Constantes ajustables en `scripts/screen_shake.gd`: `MASTER_STRENGTH` (multiplicador global; 0 la desactiva), `MAX_OFFSET` (desplazamiento máximo en px con fuerza 1), `SHAKE_DECAY` (velocidad de apagado), `MAX_STRENGTH` (tope de fuerza acumulada), `NOISE_FREQUENCY`, `NOISE_SPEED` y las fuerzas por evento `FERN_HIT_STRENGTH`, `ENEMY_DEATH_STRENGTH`, `PLAYER_DEATH_STRENGTH` y `HEAVY_LAND_STRENGTH`.

### 2.13 Título y final

- Título con el texto «SAPO» en fuente de bloques propia, controles «X, Z, cursores y S» (S activa o silencia el sonido) y un sapo que da saltitos cada 5 s y se va corriendo por la izquierda tras 25 s de inactividad. Los textos de controles y avisos usan la tipografía `PixelifySans-Regular.ttf` de `assets/font`; el rótulo «SAPO» mantiene su fuente pixelada propia y sube y baja 4 px en bucle (ver 2.20).
- El HUD se oculta en título y final; el final muestra «FIN» (también con vaivén vertical de 4 px y resplandor cálido pulsante) y se reinicia la demo con salto, ataque o reset. Su subtítulo y aviso usan asimismo `PixelifySans-Regular.ttf` (ver 2.20).

### 2.14 Cancelín

- La cerradura `L` se dibuja como un cancelín andaluz muy simple, a bloques gordos de 4 px (sin curvas ni detalles finos): dos postes laterales, dos barrotes verticales, un único travesaño claro, una banda dorada arriba y un escudo dorado con ojo de cerradura abajo.
- Varios `L` apilados se dibujan como una reja continua (la banda dorada solo en el tile de arriba y el escudo/zócalo solo en el de abajo).
- Al abrir con la llave cualquier tile de la reja apilada se abre el cancelín entero.

### 2.15 Llave

- Icono de 16×16 a bloques gruesos, a juego con el cancelín: anilla octogonal de 8×8 con hueco de 4×4, asta de 4 px y dos dientes de 2 px, con tres tonos dorados en bandas de 2 px (sin detalles de 1 px). Sin hombro, dejando 3 px de asta limpia entre la anilla y el primer diente.

### 2.16 Sonido y animación de reposo

- Sonido desactivado por defecto; la tecla `S` alterna entre activado y silenciado en cualquier momento (también en el título).
- Efectos: `jump.ogg` al saltar, `death.wav` al morir el sapo, `collect.mp3` al recoger hacha o llave y al abrir un cancelín, `hit.mp3` al golpear un helecho, un murciélago o una roca con el hacha, y `craft.mp3` cada vez que un tótem escupe una bola de fuego.
- En reposo el sapo baja la cabeza 1 px y vuelve a subir cada 2 s, cada 10 s cierra los ojos brevemente (0,18 s) y cada 4 s hincha la garganta y el estómago en dos pasos y se deshincha. Son sólo animación visual: no cambian la caja de colisión 16×18.

### 2.17 Feedback de movimiento y combate (Lote 4)

- **Salto y aterrizaje (sólo visual):** al saltar el sapo se estira a 0,8× ancho y 1,25× alto durante 0,16 s; al aterrizar se aplasta a 1,25× ancho y 0,75× alto durante 0,14 s. La escala vuelve suavemente a 1,0 y se ancla en el centro de los pies; la caja de colisión 16×18 no cambia.
- **Caída alta:** si el sapo llega al suelo a 500 px/s o más (una caída de unos 94 px), el aterrizaje usa 1,2× ancho y 0,8× alto durante 0,18 s, lo congela 0,08 s sin aceptar controles y sacude la cámara con `HEAVY_LAND_STRENGTH` (0,35). Después todo vuelve a la normalidad.
- **Smear del hacha:** durante los primeros 0,05 s del hachazo el sprite del arma se estira hasta 1,45× en horizontal y recupera su tamaño normal.
- **Retroceso:** si el hachazo conecta con un helecho, un murciélago o una roca, el sapo recibe un pequeño retroceso en sentido contrario al golpe durante 0,10 s; fallar al aire no lo produce.
- **Murciélagos `b`:** se numeran por orden de aparición en la sala. Los impares conservan su descenso y balanceo; los pares ajustan poco a poco su altura para igualar la del sapo a 25,6 px/s (80% de los 32 px/s normales), se balancean horizontalmente a 2,64 rad/s (10% más rápido) y con 60 px de amplitud (36 px + 24 px extra). Además, el `b` par tiene un diseño más distintivo: orejas más largas (4 px frente a 2), ojos más juntos, colmillos más largos que sobresalen del cuerpo y una paleta morada más profunda y menos malva.
- **Muerte de murciélagos:** al recibir el hachazo no desaparecen de golpe: desactivan su caja de impacto, giran mientras se encogen hasta 0,25×, retroceden en sentido contrario al golpe y desaparecen a los 0,45 s. Siguen sonando y sacudiendo la cámara al ser golpeados.
- **Partículas de helecho:** cada hachazo a un helecho suelta una ráfaga de 8 hojas pixeladas con gravedad y desvanecimiento (0,45–0,8 s), aunque el helecho desaparezca; cuelgan del nivel para seguir cayendo.

### 2.18 Plataforma móvil y polvo (Lote 5)

- **Plataforma móvil `-`:** cada tramo horizontal contiguo de guiones del mapa define una plataforma de 1 tile (24×24) que recorre ese tramo en vaivén. Se dibuja con el mismo tablón que las plataformas `=` (conserva el aspecto de plataforma atravesable desde abajo). Su posición inicial es el centro exacto del tramo (con `---`, el tile central; con `--`, el punto medio entre ambos) y empieza moviéndose hacia la derecha; al llegar al extremo derecho vuelve hasta el izquierdo y así en bucle.
- La plataforma es un `AnimatableBody2D` de una sola dirección: el sapo puede atravesarla desde abajo y viaja montado sobre ella en ambos sentidos. Velocidad ajustable en `scripts/moving_platform.gd` (`SPEED`, 48 px/s). El símbolo `-` no se considera suelo libre para aparecer con el atajo `T`.
- **Nubes de polvo:** al arrancar a correr, frenar en seco o cambiar bruscamente de dirección el sapo suelta una pequeña nube de polvo hacia atrás; al saltar y al aterrizar sale a ambos lados de los pies; las caídas altas sueltan una nube algo más grande. Son partículas pixeladas de tonos claros que suben un poco, caen, frenan y se desvanecen en unas décimas (0,3–0,48 s), sin afectar a la jugabilidad ni a las colisiones. Implementación en `scripts/dust_puff.gd`.

### 2.19 Burbuja, pinchos hacia abajo y salas oscuras (Lote 6)

- **Burbuja `O`:** tile traspasable (no tiene colisión sólida) que hace saltar automáticamente al sapo al tocarlo. Si cae sobre ella desde arriba, rebota hacia arriba con la potencia de un salto normal (400 px/s); si llega desde abajo, el impulso es mayor (560 px/s). **Si en el mismo frame se tocan varias burbujas a la vez, el impulso no se acumula**: `Frog.bounce_from_bubble()` guarda sólo el impulso mayor (400 px/s desde arriba, 560 px/s desde abajo) y `_apply_pending_bubble_impulse()` lo aplica una sola vez en el siguiente `_physics_process`, con una única animación de estiramiento, polvo y sonido. Así caer sobre dos burbujas contiguas salta igual que caer sobre una. Las rocas también rebotan al caer sobre una burbuja: `scripts/rock.gd` detecta que el siguiente paso de caída entra en el tile de una burbuja y le aplica un rebote gravitatorio de 480 px/s (`BUBBLE_BOUNCE_SPEED`, gravedad 1333) que avanza en tramos de 6 px para conservar la rejilla; la burbuja hace su animación de rebote y la roca vuelve a caer sobre ella (o cae en otra columna si el sapo la empuja en el aire). No afecta a enemigos; es un `Area2D` fijo, sin gravedad, que permanece siempre en su tile. Se dibuja como una burbuja translúcida de borde blancoazulado con animación idle de ligero giro (±0,12 rad) y respiración de escala (±4%); cuando el sapo la toca, se encoge a 0,72×, se expande a 1,28× y vuelve suavemente a su tamaño normal en 0,36 s. Implementación en `scripts/bubble_tile.gd`; método `bounce_from_bubble()` en `scripts/frog.gd`.
- **Pinchos hacia abajo `v`:** funcionan como `^` pero mirando al techo: base metálica arriba y tres pinchos colgando, con caja mortal de 20×20 px. Mismo trato que `^` en colisiones y muerte al tocarlos.
- **Sala oscura:** si el mapa usa espacios ` ` como casillas vacías en lugar de puntos `.` (hay al menos un espacio y ningún punto; función `is_dark_map()`), se añade un velo oscuro semitransparente sobre toda la pantalla del nivel que deja la sala bastante oscura pero todavía intuible. Un espacio suelto en un mapa con puntos no oscurece la sala.
- **Ajuste de la oscuridad (`DARK_OVERLAY_ALPHA`):** la opacidad del velo está centralizada en la constante `DARK_OVERLAY_ALPHA` de `scripts/level.gd`, con valor actual **0,80** (80% de opacidad). Va de `0.0` (sin oscurecer) a `1.0` (negro total); para aclarar u oscurecer todas las salas oscuras basta con cambiar ese valor. Se aplica a un `ColorRect` llamado `DarkOverlay` que cubre los 384×216 px con color `(0.01, 0.01, 0.04, DARK_OVERLAY_ALPHA)` y `z_index = 50`, por encima de toda la sala pero por debajo del HUD y de los fundidos (que viven en `CanvasLayer`). El velo usa siempre su shader: además de los huecos de velas y luciérnagas, deja un hueco suave alrededor del sapo para que se vea más claro en las salas oscuras (ver 2.24).

### 2.20 Rocas con hacha, pila no fusionada y pantallas animadas (Lote 9)

- **Hachazo a rocas:** `hit_axe()` en `scripts/rock.gd` desplaza 8 px en horizontal sólo a la roca golpeada (constante `AXE_HIT_MOVE`), en el sentido en que mira el sapo. Antes comprueba con `_can_move()` que su caja quepa en el destino; si hay un muro, otra roca o una plataforma, se queda quieta. No usa `_connected_stack()`, así que no mueve a las rocas de arriba ni a las de abajo. Suena `hit.mp3` y el hachazo cuenta como conectado para el retroceso del sapo.
- **Pila con rocas desplazadas:** `_connected_stack()` incluye siempre las rocas que descansan encima de la actual (aunque estén desplazadas), pero sólo incluye la de debajo si está alineada en la misma columna (`ALIGN_TOLERANCE`, 0,5 px). Si la roca de arriba está 8 px desplazada sobre la de abajo, empujar la de arriba mueve a ella y a las que tenga encima, no a la de abajo; las pilas alineadas siguen moviéndose como un bloque en ambos sentidos.
- **Tipografía de título y final:** los controles y avisos del título, y el subtítulo y aviso del final, usan `assets/font/PixelifySans-Regular.ttf` (tamaños 12–14 px). El rótulo grande «SAPO» y el «FIN» conservan la fuente de bloques propia de `scripts/pixel_font.gd`.
- **Animación de título:** el rótulo «SAPO» sube y baja 4 px en píxeles enteros con un seno (2,2 rad/s) mientras el subrayado verde queda fijo; el sapo de la portada mantiene su salto y su huida.
- **Animación de final:** el rótulo «FIN» también oscila 4 px (2,4 rad/s) y el resplandor cálido de detrás late suavemente entre 0,8% y 2,2% de opacidad por anillo (2,0 rad/s). Al volver a mostrarse la pantalla final, la animación arranca de nuevo.

### 2.21 Tótems escupefuego y bloques frágiles (Lote 7)

- **Tótems `<` y `>`:** nuevo enemigo estático en `scripts/fire_totem.gd`. Ocupa un tile completo de 24×24, es sólido como un `#` (capa 1, caja completa de 24×24 y prolongación de techo si está en la fila 0) y no lo destruye el hacha. Su dibujo reutiliza el estilo del bloque `#`, pero recorta una muesca escalonada en el lado hacia el que mira: bandas de 24, 20, 16, 20 y 24 px de ancho. `<` mira y dispara a la izquierda; `>` mira y dispara a la derecha.
- **Disparo:** cada tótem dispara una bola de fuego cada 5 s (`FIRE_INTERVAL`). El primer disparo depende del orden de aparición del tótem en la sala (recorrido de filas y columnas): los impares (1.º, 3.º...) esperan 5 s y los pares (2.º, 4.º...) 2,5 s (`initial_delay_for()`). Después todos mantienen el ciclo de 5 s. Al disparar suena `craft.mp3`; la boca muestra un fogonazo y el bloque un pequeño retroceso visual de 2 px sin mover la colisión.
- **Bola de fuego:** `scripts/fireball.gd` crea un `Area2D` de 8×8 px que avanza en línea recta a 96 px/s en la dirección del tótem (`SPAWN_OFFSET`, 17 px desde su centro, para no chocar consigo mismo). Su capa de colisión es 0, de modo que el barrido del hacha no la ve y no se puede destruir; sólo detecta al sapo (capa 4), a los sólidos, plataformas, rocas, helechos, cancelas, tótems y bloques `T` (máscara 1|2|4). Al tocar al sapo lo mata; al chocar con cualquier otra cosa se deshace. Se elimina sola tras 8 s o al salir de pantalla.
- **Bloque frágil `T`:** `scripts/falling_block.gd` crea al principio un bloque sólido de 24×24 igual que un `#`, con grietas en el dibujo para distinguirlo. Una sonda fina sobre su cara superior detecta cuándo el sapo se sube encima: entonces el bloque vibra horizontalmente entre −2 y +2 px (redondeados a píxeles enteros, `SHAKE_AMPLITUDE`) durante 0,25 s. Pasado ese tiempo empieza a caer con gravedad (`FALL_GRAVITY`, 1100 px/s²), su capa y máscara de colisión pasan a 0 (atraviesa cualquier otro bloque y al propio sapo) y se elimina al salir por debajo de la pantalla. No se reactiva ni se puede volver a pisar una vez iniciada la caída.
- **Mapas:** los símbolos nuevos se colocan directamente en los mapas de `scripts/level.gd`: `<` y `>` en la casilla del tótem y `T` en la del bloque frágil. El contador de tótems se reinicia en cada pantalla (`_totem_count`), por lo que la paridad de disparo es por sala.

### 2.22 Cascadas de agua (Lote 8)

- **Tile `a`:** símbolo traspasable y puramente visual (sin colisión ni efecto físico). Cada `a` inicia una caída de agua en su columna desde la fila donde aparece hasta el borde inferior de la pantalla (y=216). Si hay varios `a` en la misma columna (apilados o separados), se funden en una sola cascada que empieza en el `a` más alto, de modo que no se duplican capas ni se reinicia el patrón.
- **Animación coordinada:** `scripts/waterfall_layer.gd` dibuja un fondo azul de tile completo con alta opacidad (≈80–90 %), una banda central más clara, bordes oscuros, espuma en el borde superior y cuatro carriles de líneas blancas que bajan. La posición de cada línea se calcula con la coordenada Y absoluta de pantalla y el tiempo global de la capa (`y - velocidad * tiempo`), así que dos cascadas apiladas o contiguas comparten fase y no muestran costuras.
- **Orden de dibujo:** las entidades (sapo en z=10, murciélagos, bolas de fuego, polvo y hojas) quedan por detrás de la cascada, que vive en z=20. En z=30 (`scripts/terrain_foreground.gd` con el arte compartido de `scripts/tile_art.gd`) se redibujan por delante sólo los muros `#`; las plataformas estáticas `=` se quedan en la capa base (z=0), igual que los pinchos `^`/`v`, las puertas `H`, las rocas y las velas `i`, de modo que la cascada pasa por encima de ellos y una puerta ya no tapa al sapo al entrar o salir. Las burbujas `O`, las plataformas móviles `-` y el resto de objetos del mapa (cancelas, tótems, bloques `T`, llave y hacha) siguen por delante del agua en z=30; los helechos `~` quedan detrás del agua en la capa base (z=0). El velo oscuro (z=50) y la iluminación (z=60) quedan por encima. Desde el Lote 10, lo que queda detrás de una cascada se pinta como silueta azul muy oscuro (ver 2.23); el micro-parallax de fondo vive en z=-20 (ver 2.24).
- **Opacidad:** el sapo se ve ligeramente a través del agua al quedar detrás de ella; las constantes de color y alfa están al principio de `scripts/waterfall_layer.gd` (`BASE_COLOR`, `LIGHT_BAND`, `EDGE_COLOR`, `FOAM_TOP`, `LANES`).
- **Salpicaduras:** cuando la cascada cruza un bloque `#` o una plataforma `=` estática, detecta la cara superior de cada tramo sólido (`splash_surfaces()`) y emite gotitas blancas/azul claro que saltan con gravedad y se desvanecen. Con las plataformas móviles `-` se comprueba en cada fotograma su posición real: si en ese momento se solapan con la columna de agua, también salpica en su superficie. Las salpicaduras son visuales y viven en la misma capa z=20.
- **Integración sin tocar los mapas:** `GameState` escucha la entrada de nodos en el árbol; al detectar un nivel con algún `a` en sus filas le añade automáticamente `WaterfallLayer` y `TerrainForeground` y sube a z=30 los objetos del mapa. Los niveles sin `a` conservan exactamente su orden de dibujo anterior. Por eso el tile `a` no necesita ninguna rama nueva en el parser de `scripts/level.gd`: al no ser sólido, el sapo lo atraviesa sin más.

### 2.23 Iluminación, luciérnagas, siluetas tras la cascada y arreglos (Lote 10)

- **Vela `i`:** decoración de fondo **sin colisión ni caja de impacto** (el sapo y los objetos la atraviesan), con el dibujo de un candelabro y vela encendida (`TileArt.draw_candle`). Se dibuja en la capa base del nivel, detrás de entidades y cascadas, y no se copia a `TerrainForeground`. Ilumina a su alrededor en un radio de **3 tiles (72 px)** con luz cálida, repartida en tres zonas circulares acumulativas: hasta 1 tile (24 px) la más iluminada, hasta 2 tiles (48 px) menos iluminada y hasta 3 tiles (72 px) levemente iluminada (`CANDLE_ZONE_RADII` y `CANDLE_ZONE_COLORS` en `scripts/lighting_layer.gd`). La llama parpadea ligeramente.
- **Luciérnaga `l`:** tile traspasable y sin colisión (`scripts/firefly.gd`). Si el sapo se acerca a menos de 56 px (`FLEE_DISTANCE`), huye en dirección contraria a 64 px/s; cuando el sapo se aleja más de 80 px de su celda original (`RETURN_DISTANCE`, con histéresis para que no oscile), vuelve suavemente a su posición a 48 px/s. Su luz es blanquecina/azulada y mucho más fría que la de la vela, con un radio de **1,5 tiles (36 px)** y tres zonas interiores de 12, 24 y 36 px (`FIREFLY_ZONE_RADII` y `FIREFLY_ZONE_COLORS`). Sólo reacciona al sapo de su misma pantalla.
- **Capa de luz (`scripts/lighting_layer.gd`):** se añade automáticamente a cualquier nivel con `i` o `l`, en `z=60` y con mezcla aditiva (`CanvasItemMaterial.BLEND_MODE_ADD`). Queda por encima de tiles, entidades, cascadas y del velo oscuro (`z=50`), pero por debajo del HUD y los fundidos. En las salas oscuras con luces, el propio `DarkOverlay` usa un shader que abre huecos suaves de oscuridad alrededor de la vela (hasta 72 px) y de la luciérnaga (hasta 36 px, siguiendo su posición si huye), con caída gradual como el hueco del sapo (34 px) pero más amplios, de modo que la luz deja ver de verdad los muros, el suelo y al sapo que tenga cerca y no sólo pinta un halo sobre negro.
- **Siluetas tras la cascada:** cuando el sapo, un murciélago, una bola de fuego o una plataforma móvil quedan detrás de una columna de agua `a`, su dibujo se pinta en azul muy oscuro (`SILHOUETTE_COLOR = #06172f`) en `z=25`, por encima del agua (`z=20`) y por debajo de los tiles en primer plano (`z=30`). Cada columna de cascada tiene una máscara con `clip_children = CLIP_CHILDREN_ONLY` que recorta la silueta a la anchura exacta del agua y usa el arte real de cada entidad (incluidos aleteo, hachazo, muerte, estela y hacha) teñido con un shader. La detección es espacial en cada fotograma: sólo se siluetea la parte de la entidad que en ese instante coincide con el agua. La plataforma móvil, que se dibuja en `z=30`, calcula dinámicamente qué tramo de su tablón pisa la cascada (`waterfall_overlap_rects()`) y pinta sólo ese tramo en azul oscuro, actualizándolo al moverse (arregla el caso de P20, donde antes se ocultaba entera o quedaba congelada).
- **Arreglos de cascadas:** `TerrainForeground` sólo redibuja por delante `#` (`is_foreground_symbol()`), por lo que la cascada ya pasa por encima de plataformas `=`, pinchos `^`/`v`, rocas y velas `i`, y las puertas `H` dejan de tapar al sapo en las entradas y salidas (P9). Las burbujas siguen por delante del agua.
- **Cancelas:** el área que abre una cancela `L` pasa de 64 px a 26×24 px centrada en su propio tile, con 1 px de margen a cada lado (`scenes/lock.tscn`): hay que llegar a tocar la reja con la llave, ya no se abre a distancia.
- **Inventario traslúcido:** el HUD de inventario tiene opacidad 0,60 (`INVENTORY_ALPHA` en `scripts/hud.gd`), de modo que el sapo se sigue viendo cuando pasa por detrás en la esquina superior izquierda.
- **Atajo `U`:** muestra durante 2 s `MAPA pXX` en la esquina superior derecha del HUD (con `PixelifySans-Regular.ttf`) y lo imprime en consola; sirve para depurar mapas. Se implementa con `show_map_name()` en `scripts/hud.gd` y la acción `show_map_name` en `scripts/game.gd` / `scripts/game_state.gd`.

### 2.24 Resplandor dinámico y micro-parallax

- **Halo reutilizable (`scripts/glow_halo.gd`):** nodo hijo con mezcla aditiva (`CanvasItemMaterial.BLEND_MODE_ADD`) que dibuja tres círculos concéntricos detrás del arte del objeto (`z_index` local -1, en el grupo `dynamic_glows`). La intensidad late suavemente con `pulse_strength()`, de modo que el brillo «respira» sin mover ni tapar el sprite. `intensity` multiplica la fuerza del halo y `above_overlay` lo coloca en `z=55` absoluto (por encima del velo oscuro, por debajo de la iluminación). Las constantes `GLOW_RADIUS`, `GLOW_COLOR`, `GLOW_PULSE_SPEED`, `GLOW_PULSE_AMOUNT` y `GLOW_INTENSITY` de cada script ajustan el efecto.
- **Hacha `A` y llave `K`:** llevan un halo dorado cálido (18–19 px de radio, pulsación lenta) que las hace destacar sobre el fondo de la mazmorra. Al recogerlas el objeto desaparece con su halo. En las salas oscuras normales la llave pasa su halo a z=55 absoluto (por encima del velo), igual que la burbuja, para que siga brillando; en `_dark` no lleva halo.
- **Bola de fuego:** halo naranja/amarillo pequeño (**12 px de radio**, 0,5 tile) y sin intensidad extra, con pulsación rápida (6 rad/s) a juego con su núcleo parpadeante y su estela. Se dibuja en `z=55` absoluto, por encima del velo oscuro, para que se siga viendo en las salas oscuras. Sigue a la bola mientras viaja y desaparece con ella. En los mapas `_dark` la bola es una excepción: conserva su color y su halo para que el peligro se vea.
- **Burbuja `O`:** halo azul frío (17 px) que late despacio y, además, acompaña al rebote de la burbuja con el 65 % de su cambio de escala (`GLOW_BOUNCE_INFLUENCE`): se encoge y se expande junto con ella sin duplicar la amplitud. En las salas oscuras normales el halo pasa a `z=55` absoluto (por encima del velo oscuro, igual que el de la bola de fuego) para que se vea igual de bien que con luz; en las iluminadas sigue detrás de la burbuja. En los mapas `_dark` no hay halo.
- **Micro-parallax (`scripts/parallax_backdrop.gd`):** cada sala añade un `ParallaxBackdrop` en `z=-20`, detrás de los tiles, que pinta el fondo opaco, dos capas de siluetas de mazmorra (arcos lejanos y pilares cercanos) y polvo flotante. En los mapas `_dark` sólo se conserva el polvo, dibujado en negro. Las capas se desplazan como máximo **1,5 px** (lejana) y **3 px** (cercana) en sentido contrario al movimiento del sapo dentro de la sala, con suavizado exponencial (`FOLLOW_SPEED`); es puramente visual y no afecta a colisiones ni a la rejilla. El polvo son **24 motas** de 2–3 px con un halo tenue alrededor, a la deriva y con parpadeo; se ven bastante más que antes, con opacidad 0,62 en salas oscuras y 0,28 en las iluminadas (`DARK_DUST_ALPHA`/`LIGHT_DUST_ALPHA`).
- **Brillo del sapo en salas oscuras:** el sapo **no lleva halo aditivo ni contorno postizo**. En las salas iluminadas se dibuja con su paleta normal. En las salas oscuras normales (`is_dark_map()` y sin sufijo `_dark`) usa una paleta algo más clara (`DARK_ROOM_*` en `scripts/frog_art.gd`) y el `DarkOverlay` abre a su alrededor un hueco suave y neutro (núcleo de 15 px con 86 % de claridad y caída gradual hasta 34 px, sin añadir color): así el sapo se ve menos apagado y aclara un poco el fondo que tiene detrás. El hueco sigue al sapo cada fotograma y se apaga al morir. En los mapas `_dark` no se aplica porque allí manda la silueta negra.
- **Orden de capas resultante:** fondo con parallax (`z=-20`) → tiles base, velas y objetos del nivel (`z=0` y superiores) → entidades → cascada (`z=20`) → siluetas (`z=25`) → primer plano de cascada (`z=30`) → velo oscuro (`z=50`) → iluminación (`z=60`) → HUD y fundidos en `CanvasLayer`.

### 2.25 Mapas `_dark`, pinchos pixelados y contador de muertes (Lote 11)

- **Mapas `_dark` (silueta negra):** si el identificador del mapa termina en `_dark` (por ejemplo `p17_dark`; `Level.is_blackout_level()` / `Blackout.is_blackout_level()`), todos los elementos de la sala se dibujan en negro puro sobre el fondo liso: muros, plataformas, pinchos, puertas, cascadas y sus salpicaduras, rocas, burbujas, murciélagos, tótems, bloques `T`, helechos, plataformas móviles, hacha, sapo y partículas. No se añaden `DarkOverlay` ni `LightingLayer`. **Fondo y adornos:** el `ParallaxBackdrop` no pinta arcos ni pilares (`shows_decorations()` es `false`), pero sí conserva las motas de polvo en negro (`BLACKOUT_DUST_ALPHA`); las velas `i` y las luciérnagas `l` sí aparecen, como siluetas negras sin luz de color. **Helechos `~`:** en `_dark` se omite su base verde más oscura (`DARK`) y sólo se pintan en negro las frondas y el tallo, de modo que la silueta tiene huecos y se reconoce como helecho en vez de un bloque macizo. Los halos de color del hacha, la llave, la burbuja y el sapo se desactivan. **Excepciones que conservan su color:** los ojos del sapo, la hoja del hacha (el mango pasa a negro), las llaves, las cancelas, los ojos y colmillos de los murciélagos y **la bola de fuego** (con su halo naranja, para que el peligro se vea). El estilo se implementa con `scripts/blackout_style.gd` (`Blackout.BLACK` y `Blackout.color()`), que conserva el alfa al convertir un color a negro. No requiere mapas nuevos: basta renombrar una clave de `MAPS` o usar `map_override` con un `level_id` terminado en `_dark`.
- **Pinchos pixelados:** `TileArt.draw_pit()` y `TileArt.draw_ceiling_pit()` dibujan cada pincho como seis escalones de 2 px de alto (`SPIKE_STEPS` en `scripts/tile_art.gd`), con sólo dos tonos planos (`SPIKE_BODY_COLOR` y `SPIKE_SHADOW_COLOR`) y una base metálica de dos bloques, sin brillos, degradados ni remates suaves. El tile no pinta fondo opaco: es transparente y deja ver el paralaje y el polvo en suspensión tanto en `^` como en `v`. El resultado son pinchos de bloques gruesos, coherentes con el pixel-art de 24×24.
- **Contador de muertes:** `GameState.deaths` es persistente durante la partida y empieza en 0. Cada muerte del sapo suma 1 (`GameState.register_death()`, llamado desde `Level._on_frog_died()`). La pantalla de fin muestra `MUERTES: N` bajo los marcos del inventario (`EndScreen.death_text_for()` / `death_text()`).
- **Cronómetro de partida:** `GameState.run_time_seconds` acumula el tiempo transcurrido desde que aparece el primer mapa (`START_LEVEL`) hasta que se termina el último (antes del fundido a FIN). `Game._process()` llama a `GameState.add_run_time(delta)` mientras `_timer_running` está activo; el cronómetro arranca al terminar el fundido de entrada del primer mapa y se detiene al entrar en `_finish_demo()`, así que incluye muertes, reseteos y transiciones. En la pantalla de fin se muestra junto a las muertes en la misma línea (`TIEMPO: mm:ss    MUERTES: N`, minutos totales) mediante `EndScreen.time_text_for()` / `stats_text_for()` (`DEATH_TEXT_Y` en `scripts/end_screen.gd`). Empezar una partida nueva reinicia muertes y cronómetro (`GameState.reset_inventory()`).

### 2.27 Adornos ambientales, título renovado y tipografía nítida (Lote 12)

- **Tipografía nítida:** `assets/font/PixelifySans-Regular.ttf` se importa con `antialiasing=0`, `hinting=0` y `subpixel_positioning=0` (`.import`). Así los textos de `PixelifySans` en título, HUD (nombre de mapa), pantalla final y avisos se dibujan con píxeles enteros y sin bordes borrosos; el rótulo `SAPO`/`FIN` sigue usando la fuente de bloques de `scripts/pixel_font.gd`.
- **Pantalla de título:** conserva el sapo saltarín, el rótulo `SAPO` con vaivén y los controles, ahora enmarcados en paneles pixelados con teclas doradas. La escena añade viga y pilares de piedra, arcos lejanos, antorchas con llama y resplandor parpadeantes, haces de luz diagonales, polvo flotante, luciérnagas, telarañas en las esquinas superiores, suelo con musgo y hierbas, un lema bajo el subrayado y una placa de aviso con latido suave (siempre legible).
- **Adornos ambientales (`scripts/ambient_decor.gd`):** cada nivel normal (también las salas oscuras con espacios) añade un nodo `AmbientDecor` en `z=-10`, por detrás de tiles y entidades y sin ninguna colisión:
  - **Gotas:** caen desde la cara inferior de algunos bloques `#` con hueco debajo (hasta 6 por mapa), se forman un instante en el borde, bajan 9–15 px y se desvanecen antes de desaparecer.
  - **Telarañas:** en esquinas interiores donde dos bloques `#` perpendiculares forman un rincón (hasta 2 por mapa), dibujadas con hilos pixelados de 1 px.
  - **Bichillos:** uno o dos gusanos, escarabajos o mariquitas pasean despacio de un lado a otro por superficies horizontales de `#` (suelo o bloques flotantes), con animación pixelada propia.
  - **Haces de luz:** en uno de cada tres mapas (`ordinal % 3 == 0`), siempre que la fila superior tenga una abertura de al menos dos tiles y la sala no sea oscura, entran haces diagonales cálidos y muy tenues desde arriba (`should_show_light_shafts()`).
  - En mapas `_dark` no se añade `AmbientDecor`: la sala mantiene su silueta negra pura.
- **Luz del exterior en la salida final (`scripts/exit_light.gd`):** la última pantalla de `MAPS` (la que enlaza con el FIN; actualmente `p29`) recibe un nodo `ExitLight` en `z=58` con mezcla aditiva y sin colisión. Un abanico cálido en tres capas entra por sus bandas de salida derecha, acompañado de cuatro haces estrechos parpadeantes, un resplandor dorado pegado al marco derecho y motas de polvo flotando dentro de la luz. Las bandas se derivan de `exit_zones` o, si el nivel se crea aislado, del propio mapa (`right_openings()`), y la pantalla final se obtiene de la última clave de `MAPS` (`last_map_id()`), de modo que añadir o reordenar mapas mueve la luz automáticamente sin tocar sus filas. Queda por encima de tiles, entidades y velo oscuro pero por debajo del HUD y los fundidos; en mapas `_dark` se omite para conservar la silueta negra.

### 2.26 Niveles nuevos p25–p27

- **p25 — Jardín de luciérnagas:** sala oscura (espacios en vez de puntos) iluminada por velas `i` y luciérnagas `l`, con una cascada `a` y una burbuja `O`. Se entra por la izquierda desde `p24_dark` (filas 0–1 y 6–7) y se sale por la derecha arriba (filas 0–1) subiendo por plataformas `=` de dos en dos tiles. Sin enemigos ni pinchos.
- **p26 — La cascada del helecho:** sala iluminada con cascada `a`, hacha `A` al lado de la entrada alta, dos helechos `~` que se pueden cortar o saltar, una burbuja `O` que impulsa hasta la primera plataforma `=` y una segunda plataforma hasta la salida superior derecha. Enlaza con `p25` y `p27` por las filas 0–1.
- **p27 — El mirador:** sala con llave `K` junto a la entrada, cancela `L` de dos tiles antes de la salida superior derecha, plataforma móvil `-`, burbuja `O`, una roca `o` empujable y luces `i`/`l`. La salida derecha (filas 0–1) es el FIN de la demo y, por ser la última pantalla de `MAPS`, recibe la luz cálida del exterior (`ExitLight`, ver 2.27).


### 2.28 Mapas editables, puertas espejadas y paleta por fases (Lote 13)

- **`maps.txt` editable con un bloc de notas:** los diseños de las 30 pantallas ya no viven en `scripts/level.gd`, sino en `maps.txt`, en la raíz del proyecto. Cada sala empieza por una cabecera `[id]` (por ejemplo `[p0]`) y debajo van sus 9 filas ASCII tal cual se ven en el juego; las líneas que empiezan por `;` o `//` son comentarios y las líneas vacías se ignoran. Los espacios al principio y al final de cada fila se conservan (son tiles de salas oscuras). `Level.MAPS` se mantiene como API y se rellena al cargar con `Level.load_maps()` / `Level.parse_maps_text()`; el orden de las cabeceras sigue siendo el orden de la mazmorra y de ahí se derivan los enlaces. El editor `mapcreator/` también importa y exporta este formato además de `scripts/level.gd`.
- **Puertas `H` espejadas:** `TileArt.draw_door()` dibuja las puertas del borde derecho (columna ≥ 8) como espejo horizontal de las del borde izquierdo: marco exterior y bisagras hacia fuera, picaporte hacia dentro. Se eliminaron los detalles amarillos que parecían una flecha; ahora son madera oscura con herrajes metálicos grises. La colisión y las zonas de salida no cambian.
- **Paleta de muros `#` en ciclos de 10:** `TileArt.block_theme_for_ordinal()` asigna piedra original (índices 0–9), verdosa (10–19) y rojiza (20–29), y repite cada 30 pantallas. `TileArt.block_colors()` define las tres variantes de cada paleta. Los bloques frágiles `T` (`scripts/falling_block.gd`) reciben el mismo `block_theme` que el nivel y usan la misma paleta que los `#` de su pantalla, conservando sus grietas. En mapas `_dark` todo sigue en silueta negra.
- **Llave y roca sobre plataformas móviles:** `key_pickup.gd` y `rock.gd` detectan la plataforma móvil que los sostiene y aplican cada fotograma su desplazamiento horizontal/vertical, igual que el sapo. Las rocas apiladas heredan el arrastre de la roca inferior (`carrying_platform()`). Si la plataforma desaparece o dejan de apoyarse, vuelven a caer con normalidad.
- **Plataformas `=` en cascadas y p29:** `TerrainForeground` ya no copia las plataformas `=` (sólo los muros `#`). Las plataformas se quedan siempre en la capa base (z=0), detrás de la cascada (z=20) y del sapo (z=10): así el sapo nunca les pasa por detrás de golpe al saltar hasta una plataforma que cruza el agua, y en p29 se ve entero al bajar al pasillo central y al saltar desde abajo. Orden de capas: plataformas, helechos y base (z=0) < sapo (z=10) < cascada (z=20) < siluetas (z=25) < muros en primer plano (z=30).
- **Helechos detrás del agua:** los helechos `~` se quedan siempre en la capa base (`z=0`), por detrás de la cascada (`z=20`) y de las siluetas (`z=25`), conservando su colisión y su tallado en dos hachazos.


### 2.29 Llaves usadas persistentes (Lote 16)

- **Una llave recogida no reaparece:** `GameState.collected_keys` guarda la celda de origen (`"nivel:col,fila"`) de cada llave recogida, igual que `opened_locks` guarda las cancelas abiertas. `Level._spawn_key()` no crea la llave si el sapo ya lleva una o si esa celda ya se recogió antes en la partida; así, tras abrir una cancela y salir de la sala, volver a entrar no permite recoger otra vez la misma llave.
- **Reset de sala coherente:** `snapshot_room_state()` / `restore_room_state()` incluyen también `collected_keys`, de modo que morir dentro de la sala devuelve el estado exacto con el que se entró (si la llave se cogió en esa misma sala, vuelve a aparecer; si ya se había usado antes, sigue sin aparecer). Empezar una partida nueva limpia también `collected_keys` en `reset_inventory()`.


### 2.30 Nuevos enemigos: avispa, erizo y pez (Lote 14)

- **Avispa `V` (`scripts/wasp.gd`):** permanece fija en su casilla con el aguijón girando para apuntar al sapo. Su sprite pixelado es sencillo, con cuerpo rayado, alas translúcidas, ojo y aguijón rojo; en reposo tiene una animación idle de aleteo y balanceo vertical (más rápido al lanzarse). Cuando el sapo entra a menos de un tercio del ancho de pantalla (128 px), fija la dirección hacia él y sale disparada a 260 px/s en línea recta hasta desaparecer por el borde. Mata al contacto y se puede eliminar con el hacha.
- **Erizo `*` (`scripts/hedgehog.gd`):** patrulla en horizontal sobre bloques `#`, plataformas `=` y bloques `T`, comprobando la casilla siguiente y su apoyo para dar media vuelta antes de caer o chocar con una pared. Su diseño es una variante propia de erizo bola: cuerpo verde con púas y brillo salvia, cara crema abajo a la derecha con el hocico rosado y pegado a la base; se apoya directamente sobre la plataforma, tiene animación de andar en dos pasos alternos con leve balanceo y parpadea cada pocos segundos como idle. Es invencible y mata al sapo por contacto; si el hacha lo alcanza suena `craft.mp3` y el sapo retrocede como al golpear un helecho, pero el erizo no cambia de dirección ni de posición.
- **Pez `p` (`scripts/fish.gd`):** estilo Mario Bros 2: mira hacia arriba con la cabeza plana y permanece oculto por debajo de la pantalla. Salta en su columna cada 3 s (primer pez de la sala), 4 s (segundo), 5 s (tercero) y vuelve a repetir 3/4/5; la columna del `p` marca su carril y la altura no depende de la fila del mapa: los peces impares llegan a la cuarta fila desde abajo y los pares a la tercera. El salto simula gravedad: sale rápido, se frena, queda un instante suspendido en el vértice y cae acelerando. La cabeza plana funciona como plataforma móvil one-way: el sapo puede caer encima y subir montado con el pez sin recibir daño. La caja de impacto es pequeña, está situada sobre la franja azul oscuro de la cola y sólo hace daño al entrar por un lateral (no desde arriba ni alineado por debajo). Tiene animación de cola y aletas, se puede eliminar con el hacha y, tras la animación de muerte, reaparece oculto en su columna manteniendo su orden y periodo de salto.
- **Integración:** los tres símbolos se cargan desde `maps.txt`/`level.gd`, se dibujan como silueta negra en salas `_dark` (conservando el ojo), quedan detrás de la cascada con su propia silueta azul y aparecen en la paleta y el renderizador de `mapcreator/`.


### 2.31 Caracol final `I`/`C` (Lote 15)

- **Huella y símbolos:** `I` son los 2 tiles de la cabeza (columna de 2 filas) y `C` los 4 tiles del caparazón (bloque 2×2). `Level.snail_spawns()` agrupa las casillas `I`/`C` conectadas y crea un único caracol de 72×48 px por grupo, estático en su sitio y mirando hacia donde esté la cabeza (`I` a la izquierda o a la derecha). Admite varios caracoles en la misma sala.
- **Contacto y hachazo:** el caparazón no hace daño al tocarlo; la cabeza `I` mata al sapo. Golpear el caparazón con el hacha suena `craft.mp3`, hace vibrar un poco la concha y no resta vidas; golpear la cabeza resta una de sus 5 vidas, suena `hit.mp3` y provoca la sacudida de pantalla. La caja de impacto de las `I` sólo está activa con la cabeza fuera: escondida o en el frame intermedio, el hueco de la cabeza no se puede golpear.
- **Ocultarse en la concha:** tras cada golpe en la cabeza (salvo el último), el caracol se esconde 3 s con un frame intermedio de la cabeza medio metida al entrar y otro al salir. El caparazón se dibuja en blanco brevemente como feedback del impacto y su color se va tiñendo ligeramente hacia el rojo con cada golpe acumulado. La cabeza usa verdes más claros para que el contorno no parezca una silueta al abrir la boca. Durante el último tramo de la espera (0,65 s) el caparazón vibra horizontalmente antes de reaparecer.
- **Pinchos y ataques:** al salir, aparecen pinchos en el caparazón que impiden campear (tocarlos mata al sapo) y dispara un abanico de 3 bolas de fuego (recta y ±15° respecto a su mirada). Después de una pausa de 1,1 s lanza una cuarta bola dirigida a la posición actual del sapo. Sus bolas usan `configure_velocity()` de `fireball.gd`: atraviesan muros, plataformas y enemigos (sólo detectan al sapo) y suenan con `Shoot_01.mp3`; la boca se abre brevemente al disparar. El ciclo se repite cada 4 s mientras está expuesto. Con sólo dos vidas o menos lanza una andanada 3-1-3-1 con la pausa rápida original (0,55 s).
- **Muerte:** al quinto golpe muere, desaparece tras una breve animación y suelta una llave con identificador propio en la celda bajo el caparazón, que cae y se apoya en el suelo como las demás; esa llave abre la cancela `L` de salida si la sala la tiene (como en `p33`). En salas `_dark` se dibuja en silueta negra; en salas oscuras normales la llave conserva su halo.
- **Integración:** `snail.gd` se añade al grupo `snails`, queda detrás de las cascadas con su silueta y las casillas `I`/`C` se tratan como ocupadas al calcular apariciones y adornos. No se modifica `mapcreator/renderer.js`.



## 3. Mapa de la mazmorra

### 3.1 Conexiones

Las conexiones ya **no se declaran a mano**. Se derivan automáticamente de los mapas cargados desde `maps.txt` en `scripts/level.gd` (`edge_openings()`, `match_edge_openings()` y `derive_links()`), y `scripts/game.gd` sólo consume la lista resultante en `_links`:

1. Se recorren las pantallas en el orden de `MAPS` (de izquierda a derecha, secuencialmente).
2. En cada pantalla se detectan los **huecos** de sus bordes izquierdo (columna 0) y derecho (columna 15): bandas contiguas de filas cuya celda en el borde no es un muro `#`. Cuenta igual una puerta visible `H` que una salida oculta tras helechos `~`, como la columna 0 inferior de P6.
3. Se comparan los huecos del borde derecho de cada pantalla con los del borde izquierdo de la siguiente. Cada pareja de bandas que coincide en filas crea un enlace bidireccional; la banda del enlace cubre la unión de ambos lados, de modo que cualquier fila abierta en cualquiera de los dos bordes tiene su zona de salida y su punto de entrada.
4. Varias bandas separadas en la misma frontera generan varios enlaces independientes (por ejemplo, P2 ⇄ P3 tiene dos: filas 2–3 y filas 6–7; P5 ⇄ P6 tiene otras dos: filas 1–2 y filas 6–7).
5. Un hueco derecho que no coincide con ningún hueco izquierdo de la pantalla siguiente (o que está en la última pantalla de `MAPS`) se enlaza con el FIN de la demo. Un hueco izquierdo sin pantalla anterior no genera enlace.

Así, para añadir una pantalla nueva basta con colocarla en el orden deseado dentro de `maps.txt` (una cabecera `[id]` con sus 9 filas) y dibujar sus huecos de entrada/salida en las mismas filas que los de las pantallas vecinas; no hay que tocar `LINKS` ni ninguna tabla de conexiones. Las filas de la puerta son las mismas en ambos lados del enlace (la banda puede incluir una fila extra abierta sólo en un lado) y el sapo aparece en el dintel o, si está tapado, en la primera casilla libre con suelo hacia dentro.

```
P0 ⇄ P1 ⇄ P2 ⇄ P3 ⇄ P4 ⇄ P5 ⇄ P6 ⇄ P7 ──▶ FIN
            │       │       ▲      │
            └───────┘       └──────┘
   P3 izquierda (filas 6–7) ⇄ hueco de la llave en P2 derecha (filas 6–7)
   P5 derecha (filas 6–7)   ⇄ P6 izquierda (filas 6–7), salida oculta de P6 entre helechos
```

| Pantallas | Borde A | Borde B | Filas | Notas |
|---|---|---|---|---|
| P0 ↔ P1 | derecha | izquierda | 6–7 | en P0 sólo está abierta la fila 7; la banda se amplía a 6–7 por P1 |
| P1 ↔ P2 | derecha | izquierda | 6–7 | helecho de P1 cortado |
| P2 ↔ P3 | derecha | izquierda | 2–3 | plataforma superior |
| P2 ↔ P3 | derecha | izquierda | 6–7 | hueco de la llave en P2 |
| P3 ↔ P4 | derecha | izquierda | 6–7 | — |
| P4 ↔ P5 | derecha | izquierda | 0–1 | cerradura de P4 abierta con llave |
| P5 ↔ P6 | derecha | izquierda | 1–2 | paso normal |
| P5 ↔ P6 | derecha | izquierda | 6–7 | paso inferior; en P6 la columna 0 está tapada con `~`, no con `H` |
| P6 ↔ P7 | derecha | izquierda | 7 | ambos bordes sólo tienen abierta la fila 7 |
| P7 → FIN | derecha | — | 6–7 | salida sin coincidencia con P8, que tiene su entrada en la fila 2 |
| P8 → FIN | derecha | — | 7 | última pantalla de `MAPS`; P8 queda desconectada de P7 salvo por el atajo T |

Notas:

- **Salida oculta de P6 (abajo a la izquierda):** no hay `H` en la columna 0, filas 6–7, sino helechos `~`. Aun así se detecta como hueco y coincide con la salida derecha de P5 (filas 6–7); el sapo que llega desde P5 aparece una casilla hacia dentro (columna 1, fila 7), junto al helecho, con la salida izquierda desarmada. Para volver a P5 hay que cortar los helechos de la columna 0 y cruzar el borde; retroceder antes de cortarlos no es posible porque los helechos son sólidos.
- Si el dintel de entrada está tapado, `_entry_position()` busca la primera casilla libre con suelo hacia dentro en esas mismas filas.
- P2 y P3 comparten dos huecos en su frontera: el superior (salida normal) y el inferior (hueco de la llave), ambos de doble sentido.
- El código de conexiones está en `edge_openings()`, `match_edge_openings()` y `derive_links()` de `scripts/level.gd`; `scripts/game.gd` los usa en `_links`, `_find_link()` y `_exit_zones_for()`, y las zonas de salida se crean en `_spawn_exits()` de `scripts/level.gd`.

### 3.2 Convención ASCII

Cada pantalla se dibuja en **16 columnas × 9 filas**. Cada carácter es un tile de 24×24 px.

```
#  muro / suelo / techo     =  plataforma atravesable
.  aire                     -  recorrido de plataforma móvil
^  hueco mortal              ~  helecho (sólido; 1 tile, 2 hachazos)
o  roca (1 tile)
O  burbuja traspasable (rebote automático)    v  pinchos hacia abajo (techo)
<  tótem escupefuego (mira/dispara a la izquierda)
>  tótem escupefuego (mira/dispara a la derecha)
T  bloque frágil (vibra al pisarlo y cae atravesando bloques)
I  cabeza del caracol final (2 tiles en columna; mata al contacto)
C  caparazón del caracol final (4 tiles en 2×2; no hace daño)
a  cascada de agua (traspasable; cae desde su tile hasta el fondo)
i  vela / candelabro de fondo sin colisión (luz cálida en radio de 3 tiles)
l  luciérnaga traspasable (huye del sapo y vuelve; luz fría de 1,5 tiles)
(espacio)  vacío en sala oscura (en lugar de puntos)
A  hacha (16×16)            K  llave (16×16)
L  cerradura                S  inicio del sapo
B  aparición de murciélago
H  borde de transición
```

- Los mapas vigentes de la demo jugable están en `maps.txt` (editable con cualquier editor de texto); las fichas de las secciones 3 y 4 son el diseño original de referencia y pueden estar desactualizadas respecto a los ajustes hechos en el juego.
- Filas de 0 (arriba) a 8 (suelo). Columnas de 0 a 15.
- Columnas 0 y 15: muro `#` en todo su alto, salvo los **huecos de salida** (`H` visibles o `~` ocultos tras helechos), que coinciden en fila con los de la pantalla vecina y se detectan automáticamente para crear los enlaces.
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
