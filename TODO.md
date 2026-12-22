# Tareas por realizar

## Lote 1

- [x] La sesión anterior terminó de manera algo inesperada ¿está todo bien? ¿hubo cambios que se quedaron a medias?

- [x] La última caja de impacto era demasiado generosa la última vez. ¿se cambió a 28x20 como se pidió?

- [x] Los cambios de las rocas: En P0 he creado una pantalla sencilla, pero da problemas. Si empujo las dos rocas apiladas de más arriba hacia la derecha, la de abajo caerá por el borde pero la de arriba se quedará "pegada" a la plataforma.

- [x] Los cambios de las rocas (II): Si sales de la pantalla P0 por la puerta y vuelves a entrar las rocas caerán o se apilarán, todo correcto salvo las dos apiladas de abajo a la izquierda que la de arriba se incrusta en la de abajo unos 8 píxeles de estos gordos y ya no se pueden mover.



## Lote 2

- [x] ¿Podrías añadirle un iddle animation al sapo? que se mueva un pixel abajo la cabeza y luego vuelva a su posición normal, que cada 10 segundos cierre los ojos o algo así... que se sienta ligeramente más viva.

- [x] Que suene el fichero jump.ogg cuando salte el sapo. Los sonidos los he puesto en la carpeta assets/snd. La tecla s servirá de toggle de los sonidos, porque intuyo que serán molestos. Por defecto que esté sin sonido.

- [x] Añade la información de que con s se quita el sonido en la pantalla de título.

- [x] Que suene el fichero death.wav cuando muere el sapo.

- [x] Que suene el fichero collect.mp3 cuando se recoja el hacha o una llave. También cuando se habra una cancela.

- [x] Que suene el fichero hit.mp3 cuando se golpee con el hacha un enemigo o helecho.

- [x] Hay otro problema: si abres una cancela te quedas sin llave en el inventario, pero si mueres antes de terminar el nivel se resetea todo... pero te quedaste sin llave. Debería resetearse todo quedando TODO como estaba al entrar en la habitación. Si entraste con llaves, deberías seguir resetearte con ella. Si entraste sin llave, resetearse sin ella. Ahora mismo te puedes quedar atrapado. Otra cosa que debería ser permanente es el estado de las cancelas, si abres una, sales del mapa no tiene sentido que al volver a entrar ahora esté cerrada de nuevo. Ahora mismo no es tan grave porque en los mapas planteados se puede volver a consguir pero puede que no ocurra así en otro momento.



## Lote 3

- [x] Me parece que lo de las conexiones se podría evitar.
  ```const LINKS := [
	["p0", "right", "p1", "left", Vector2i(6, 7)], ...`
  ```
  Al fin y al cabo los mapas están lineales de izquierda a derecha secuencialmente (no puedes ir del 4 al 9), con lo que los huecos de entrada y salida de cada mapa coincidirán. Por ejemplo, entre p5 y p6 los huecos son estos: p5 [(0,0) y (0,1)] que coinciden con huecos en p4 y tiene otros huecos en [(15,1) y (15,2)] que coinciden con huecos en p6 [(0,1) y (0,2)]. Los últimos huecos por abajo de p5 también coinciden con huecos en p6 (ya me da pereza contar).
  ```
  	"p5": [
		"H.~~#=.........#",
		"H.~.#..........H",
		"##........B....H",
		"#.............##",
		"#............###",
		"#..........#####",
		"#....~......#..H",
		"#..o~~~.....#K.H",
		"#^##############",
	],
	"p6": [
		"#.b.......Bo...#",
		"H...~...~......#",
		"H..~~#####====.#",
		"#####.......####",
		"#.......~.....B#",
		"#...===##===####",
		"~......##......#",
		"~......~~......H",
		"###^^#######^###",
	],
  ```

  
  
## Lote 4

- [x] Al saltar, estira el sapo verticalmente (ej. escala 0.8x en ancho y 1.25x en alto) y al aterrizar aplástalo brevemente (1.25x en ancho y 0.75x en alto) antes de volver a 1.0.

- [x] Al usar el hacha estira el sprite del arma unos píxeles extra en los primeros fotogramas (smear frame).

- [x] Añade un poco de retroceso (recoil) al golpear a un enemigo o helecho con el hacha.

- [x] Al caer desde cierta altura, aplasta brevemente al personaje (1.2x ancho, 0.8x alto), congela al personaje unos pocos frames y haz que tiemble la pantalla.

- [x] Haz que los murciélagos b tengan comportamientos diferentes. Los impares mantendrán su comportamiento, pero los pares poco a poco irán modificando su altura para que coincida con la del sapo.

- [x] Haz que los murciélagos no desaparezcan inmediatamente, sino que se desactive su caja de impacto, giren sobre sí mismos un poco mientras se hacen más pequeños y se mueven en dirección contraria al hachazo y finalmente desaparezcan.

- [x] Haz que los helechos, cuando se les golpee suelten también alguna partícula como si fueran las hojas caídas.


## Lote 5

- [x] Crear una plataforma móvil. su símbolo en el mapa será -, ocupará un tile, el estilo del mismo será parecido al de las plataformas = y se moverá horizontalmente por el espacio indicado en el mapa, su posición inicial será la mitad de la plataforma y empezará a moverse hacia la derecha. Por ejemplo, si en el mapa aparece --- la plataforma tendrá de posición inicial el tile del centro y se moverá hasta un tile a la derecha, cuando llegue allí se moverá hasta dos tiles a la izquierda y al llegar allí volverá a avanzar hasta la derecha de nuevo en bucle. Si hay dos -- ocurrirá el mismo movimiento (con el límite de movimiento que corresponde y con la posición inicial la de en medio de los dos tiles).

- [x] Genera pequeñas nubes de polvo al arrancar a correr, frenar en seco, saltar y aterrizar.


## Lote 6

- [x] Añade un nuevo tipo de tile cuyo símbolo será O, que será traspasable, de manera que cuando el sapo caiga desde arriba saltará automáticamente. Si es desde abajo también lo hará, pero con algo más de potencia. El dibujo podría ser como una burbuja traslúcida (se verá principalmente el borde blanco) y se moverá un par de píxeles arriba y abajo en bucle. En principio no afectará a los enemigos.

- [x] Añade un nuevo tipo de tile cuyo símbolo será v, que será como el ^, pero mirando hacia abajo. Modifica las colisiones como corresponde.

- [x] Si el mapa en lugar de "." para representar la nada usa espacios " ", significa que esa habitación está a oscuras, haz que tenga menos brillo.  No sé cómo se hace realmente, si hay una opción de brillo general, si hay que colocar un rectángulo negro encima traslúcido... la disminución de luz debe ser notable, pero no imposible de ver en la oscuridad.


## Lote 7

- [x] Crear un nuevo enemigo: un totem escupe fuego. Mirará en la dirección que marque la flecha > a la derecha, < a la izquierda y se comportará como un bloque #, de hecho estéticamente será como un bloque #, pero más delgado (ver ejemplo abajo). Cada 5 segundos disparará una bolita de fuego que se desplazará en la dirección que indique el símbolo > o <. Para que haya algo de diferencia, si hay más de un < o >, los que sean pares empezarán a disparar a los 2.5 segundos de cargar la fase y los impares a los 5 segundos. Esta bolita matará al sapo y no se puede derrotar con el hacha. Sonará el sonido craft.mp4 cuando dispare.

Bloque normal vs totem <
```
#####          #####    
#####           ####
#####   -->      ###
#####           ####
#####          #####
```

- [x] Añade un nuevo tipo de tile cuyo símbolo en el mapa será T, que será un bloque que vibrará (moviéndose 1 o 2 píxeles a los lados) después de que el sapo lo pise y 0.25 segundos después empezará a caer hasta desaparecer por abajo de la pantalla (no tendrá colisiones con otros bloques).





## Lote 8


- [x] Añade un nuevo tile en el mapa cuyo símbolo será "a" de agua y que simulará una caída de agua (líneas verticales blancas moviéndose hacia abajo con un fondo azul, por ejemplo) de manera que se simule una cascada de agua. La caída de agua empezará desde el tile en el que aparece y llegará hasta el final de la pantalla por abajo (sólo se indicará el inicio). Ten en cuenta que cuando se apilen el efecto debe coordinarse para que no desentone. Lo único que hace esto es ocultar ligeramente al protagonista y es traspasable. En principio la cascada será opaca, pero tal vez se podría hacer traslúcida pero con mucha opacidad (80-90%) y la cascada se dibujará siempre por encima de todo.

Ejemplo de trozo de mapa sin los .
```
                 ##aa#
  #####aaa#      
               -----
                   ==
  #####   ####     
```

Cómo se vería aproximadamente:
```
                 ##aa#
  #####aaa#        aa
       aaa       - aa
       aaa         ==
  #####aaa####     aa
```
    - [x] Cuando una cascada atraviese una plataforma =, - o bloque # podría verse algun efecto de partícula como de agua saltando como si golpeara algo de agua en las plataformas. Es una idea.
    - [x] Si lo de traslúcido no queda bien, se podría hacer opaca. Los demás tiles se colocarán por delante (no sé si esto quedará bien o no, pero me gustaría verlo así). Si es una plataforma móvil como - o una como = se tendrá que dibujar primero el sapo, lueo la cascada y luego la plataforma.

    
## Lote 9
    
- [x] Haz que si se golpea con el hacha una roca, ésta se moverá 8 píxeles, pero sólo esa roca (aunque tenga otras arriba o abajo). Esto debe permitir romper columnas y creo que puede ser interesante en algún puzzle.

- [x] FIX: Ahora mismo si tienes dos bloques apilados, pero con un ligero desplazamiento del de arriba, puedes montarte en el de abajo y empujar al de arriba. Lo que debería pasar es que se moviera el de arriba (y los que éste tenga arriba), pero no los de abajo porque no se han fusionado.

- [x] Utiliza la tipografía PixelifySans-Regular.ttf que está en assets/font para el texto de la pantalla de inicio y fin. Ojo al texto que indica los botones, no al SAPO.

- [x] Haz que ese SAPO se mueva arriba y abajo unos cuántos de píxeles para que sea más atractiva la pantalla de inicio. Haz algo también con la de fin.



## Lote 10

- [x] Con la tecla u debería indicar el nombre del mapa, sería útil para depurarlos.

- [x] FIX: Las cancelas se abren con muchísima distancia.

- [x] FIX: En p9 cuando sapo entra en la sala se queda detrás del color de la H. Lo mismo en la salida. Parece ocurrir en algunas salas donde hay cataratas.

- [x] FIX: En p9 la catarata no pasa por delante de los pinchos (se interrumpe en ellos). Tampoco queda por encima de la piedra. No quiero que quede la catarata encima de las burbujas (como está ahora mismo está bien).

- [x] FIX: Tampoco queda (en otro nivel) encima de las plataformas móviles, sin embargo en P20 sí queda por encima de la plataforma móvil de abajo, pero no como el sapo que sólo se dibuja oscuro la parte que realmente queda detrás, sino que se dibuja TODA la plataforma (parece que al cargar el mapa se decide si estará oculta o no y esa decisión se mantiene en todo el nivel a pesar de que por el movimiento de la plataforma ya no estará detrás).

- [x] Añade un símbolo nuevo para los mapas, un "i" que será una vela o candelabro que iluminará lo que tenga alrededor en un radio de un tile y medio. Evidentemente crea varias zonas de iluminación, la primera a medio tile estará más iluminada, la segunda a un tile estará menos iluminada y la última estará levemente iluminada. La luz es de una vela, así que será cálida.

- [x] Crea un nuevo tipo de tile que será una luciérnaga "l". Esta luciérnaga huirá del sapo si se acerca a él por miedo. Cuando se aleje de ellas, volverán a su posición. También iluminarán como el "i", pero en un radio de medio tile únicamente. Esta luz o será tan cálida, sino más blanquecina.


- [x] Cuando el sapo, un enemigo, plataforma o proyectil esté detrás de una cascada dibuja en azul muy oscuro sus formas.

- [x] FIX: Hacer el inventario traslúcido, ahora mismo si el sapo está en esas posiciones no se verá porque estará tapado por el inventario.

## Extras visuales

- [x] Los candelabros `i` son decoración de fondo: no tienen caja de impacto ni colisión.

- [x] Resplandor dinámico en el hacha, la llave, las bolas de fuego y las burbujas.

- [x] Micro-parallax de fondo con polvo flotante.
- [x] Halos de burbujas visibles también en salas oscuras (por encima del velo).
- [x] En mapas `_dark`: bola de fuego visible con color/halo y adornos de fondo ocultos.
- [x] Arranque directo en mapas sin S: primera columna en el primer hueco H (o siguiente columna si está ocupada).
- [x] Las rocas rebotan al caer sobre una burbuja (arco de 3 tiles, con animación de la burbuja).
- [x] FIX: caer sobre dos burbujas a la vez no duplica el impulso vertical (salta como con una sola).

- [x] Polvo en suspensión más abundante y visible (24 motas con halo tenue, más opacas en salas oscuras).

- [x] Animación en el HUD al conseguir un objeto: el marco rebota, sube un poco y destella.

- [x] Rocas pares con una variante visual ligeramente distinta (tono más cálido y grieta) para romper la monotonía.

- [x] Brillo del sapo en salas oscuras sin halo postizo (paleta más clara y hueco suave en el velo).

## Lote 11

- [x] Si el nombre del mapa termina en "_dark" (como p17_dark), tienes que dibujar todos los elementos del mismo usando sólo el negro, salvo los ojos del sapo, la hoja del hacha, las llaves, cancelas y los ojos y colmillos de los murciélagos.

- [x] Los pinchos tienen demasiada definición y deberían parecer más pixelados.

- [x] Debería contarse el número de muertes y mostrarla en la pantalla de fin.
- [x] Mostrar en la pantalla de fin el tiempo total de la partida (TIEMPO: mm:ss) desde el primer mapa hasta el FIN.
- [x] En mapas `_dark`: velas y luciérnagas visibles en silueta negra; el polvo flotante también se ve (en negro); los helechos `~` se dibujan sin la base verde oscura para parecerse más a un helecho.
- [x] FIX: saltar desde una roca que rebota sobre una burbuja ya no hereda su velocidad vertical ni dispara el salto.

## Lote 12

- [x] Mejorar la estética de la pantalla de título manteniendo su aire de mazmorra: viga y pilares de piedra enmarcando la escena, arcos lejanos, antorchas con llama y resplandor parpadeantes, haces de luz diagonales, polvo flotante y luciérnagas, telarañas en las esquinas, suelo con musgo y hierbas, teclas enmarcadas en paneles pixelados, lema bajo el rótulo y placa de aviso con latido suave.
- [x] Arreglar la legibilidad de la tipografía `PixelifySans-Regular.ttf`: importarla sin antialias, sin hinting y sin posicionamiento subpíxel para que los textos de título, HUD y final se vean nítidos.
- [x] Gotas que caen desde la cara inferior de algunos bloques `#` (sin colisión), se desvanecen tras caer unos pocos píxeles y nunca se dibujan en mapas `_dark`.
- [x] Telarañas pixeladas en algunas esquinas interiores formadas por bloques `#` (máximo dos por mapa, sin colisión).
- [x] Bichillos decorativos (gusano, escarabajo o mariquita) paseando despacio por superficies de bloques `#` flotantes o del suelo, con animación propia y sin afectar a la jugabilidad.
- [x] Haces de luz diagonal desde aberturas del techo en uno de cada tres mapas iluminados (nunca con techo completo, en salas oscuras ni en `_dark`).
- [x] Todo lo anterior vive en `scripts/ambient_decor.gd` (z=-10, sin cuerpos ni áreas de colisión) y se omite en mapas `_dark` para respetar la silueta negra.
- [x] Luz cálida del exterior entrando por la salida derecha de la última pantalla de `MAPS` (hacia el FIN): abanico dorado con haces, resplandor en el marco y motas flotantes; se asigna dinámicamente a la última clave de `MAPS` y se omite en mapas `_dark`.

## Niveles nuevos (28 en total)

- [x] p25 «Jardín de luciérnagas»: sala oscura con velas, luciérnagas, cascada, burbuja y plataformas `=`; sin enemigos ni pinchos.
- [x] p26 «La cascada del helecho»: cascada, hacha, helechos cortables o saltables, burbuja y plataformas hasta la salida alta.
- [x] p27 «El mirador»: llave y cancela, plataforma móvil, burbuja, roca empujable y luces; salida final al FIN.


# Lote 13
- [x] El dibujo de las puertas H es el mismo tanto si está a la izquierda o a la derecha. Ahora las del borde derecho se dibujan espejadas respecto a las del izquierdo; se quitaron los flecos amarillos que parecían una flecha y ambos lados usan madera oscura con herrajes metálicos.
- [x] Cuando una llave (o una roca) cae sobre una plataforma móvil debería moverse con ella como lo hace el propio sapo, ahora mismo cae, se desplaza la plataforma permanece en la posición hasta que cae. La llave y las rocas (también apiladas) heredan el desplazamiento de la plataforma móvil que las sostiene.
- [x] Si miras el mapa p29, las plataformas = se dibujan por delante del sapo, de modo que cuando bajas al pasillo de en medio se ve medio sapo. Es curioso porque si saltas desde abajo sí se dibuja el sapo encima. No sé si es algo que se puede corregir. Las plataformas `=` ya no se copian en la capa de primer plano: quedan siempre en la capa base (detrás de la cascada y del sapo), así se ve entero tanto al bajar como al saltar desde abajo y nunca cambian de capa al cruzar el agua.
- [x] Los helechos se dibujan siempre detrás de la cascada de agua: se quedan en la capa base (z=0), por debajo del agua (z=20), sin copiarse en el primer plano.
- [x] Cambiar la estética de los bloques #, a partir del décimo mapa que sea más verdoso, a partir del vigésimo que sea rojizo. A partir de ahí cada 10 niveles vuelta a empezar: original, diez después verdoso, diez después rojizo, etc. Los bloques frágiles `T` usan la misma paleta que los `#` de su pantalla.
- [x] ¿Se podría sacar el diseño de los niveles a un fichero maps.txt? Para no tener que estar modificando el propio levels.gd y que cualquiera pueda crear sus proios niveles? He hecho un editor de niveles, pero claro, necesitas tener instalado Godot para modificarlos, cuando en realidad con un bloc de notas debería ser suficiente. Los 30 mapas actuales viven en `maps.txt` (cabeceras `[id]` y filas ASCII); `scripts/level.gd` los carga en tiempo de ejecución y el editor de niveles también importa/exporta ese formato.


# Lote 14
- [x] Crear un nuevo enemigo V que será como una avispa que se quede fijo en la pantalla "apuntando" su parte puntiaguda hacia el sapo. Cuando se acerque a una distancia menor de un tercio de pantalla, fijará una dirección y se moverá rápidamente hasta desaparecer de la pantalla. Implementada en `scripts/wasp.gd`: apunta al sapo, al entrar en 128 px (un tercio de 384) fija el vector y se lanza a 260 px/s hasta salir; se puede matar con el hacha. Tiene un pixel art sencillo (cuerpo rayado, alas translúcidas, ojo y aguijón) y animación idle de aleteo y balanceo.
- [x] Otro enemigo podría ser un erizo que se mueva por los bloques sin caerse de ellos (como las tortugas rojas del mario). Su símbolo podría ser el *. Este erizo será invencible, pero matará al sapo por contacto. Cuando se golpee con el hacha sonará craft.mp3 y el sapo retrocederá como cuando golpea un helecho, pero el erizo no se verá perturbado. Implementado en `scripts/hedgehog.gd`: patrulla sobre `#`/`=`/`T` y gira en bordes y paredes; el hachazo sólo reproduce `craft` y provoca el retroceso normal del sapo. Su diseño es una variante propia de erizo bola: cuerpo verde con púas y brillo salvia, cara crema abajo a la derecha con el hocico rosado y pegado a la base; se apoya directamente sobre la plataforma, tiene animación de andar alterna de dos pasos con leve balanceo y parpadea cada pocos segundos como idle.
- [x] Otro enemigo podría ser un pez como los del mario 1, pero con el movimiento de las bolas de fuego del castillo del mario, que suba y bajem una vez subirá 3 tiles y otra vez 4. Su símbolo será una p. Implementado en `scripts/fish.gd` con estética y comportamiento estilo Mario Bros 2: pez mirando hacia arriba con cabeza plana sobre la que se puede montar y ascender como plataforma móvil one-way, caja de daño pequeña situada sobre la franja azul oscuro de la cola que sólo hiere al entrar por el lateral, animación de cola y aletas, y salto desde debajo del mapa cada 3 s (primer pez), 4 s (segundo) y 5 s (tercero), repitiendo 3/4/5; la columna del `p` marca el carril, los peces impares alcanzan la cuarta fila desde abajo y los pares la tercera; simula gravedad con frenado y una breve pausa en el vértice antes de caer. Se puede matar con el hacha y, tras la breve animación de muerte, reaparece oculto en su columna y retoma su ciclo.

# Lote 15
- [x] Crea un enemigo final. Quiero que sea un caracol que ocupe 6 tiles (4 el caparazón + 2 de la cabeza). Cuando el sapo le golpee se ocultará en su caparazón (que se dibuje en blanco para dar sensación de que se ha golpeado). Quiero que tenga 5 vidas. Añádele un filtro de color ligeramente más rojizo cada vez que se le golpea. Permanecerá estático donde le corresponda, por ejemplo, (los dos I más a la izquierda será donde esté la cabeza, que se ocultará cuando sea golpeada).
```
 S            <
 ===          <
         ICC LH
         ICC LH
###############
```
El enemigo atacará disparando tres bolas de fuego como la de los < en abanico (izquierda, 15 grados hacia abajo en diagonal y otros 15 grados hacia arriba en diagonal). Y luego una única bola de fuego que irá hacia la posición del sapo. Estos disparos lo atravesarán todo. Cuando se oculte permanecerá en la concha 3 segundos, luego aparecerán pinchos por su caparazón (para impedir que el sapo "campee") y en cuanto salga la cabeza volverá a disarar las 3 bolas de fuego. Cuando muera dejará una llave. Cuando dispare sonará Shoot_01.mp3, si el sapo golpea con el hacha el caparazón sonará craft.mp3. El caparazón no hará daño por contacto, pero la I sí.

# Lote 17

- [ ] Puede haber más de un caracol en la fase y pueden mirar para la derecha o la izquierda. En este caso sólo soltará la llave el segundo de ellos
```
            ICC#
 S		    ICC#
 ===    O  ====#
 ICC          LH
 ICC    O     LH
###############
```
- [ ] Mejora la animación del caracol, especialmente el idle, cuando se oculta y reaparece y cuando dispara (que abra la boca al disparar).


# Lote 16
- [x] Si en un mapa hay una llave y una cancela, puedo coger la llave, abrir la cancela, salir del mapa, volver a entrar y volver a coger la llave (¡porque vuelve a aparecer) y seguir hacia adelante. Una vez que una llave ha sido usada y se pasa a otro nivel, no debería volver a aparecer. Cada llave recuerda su celda de origen en `GameState.collected_keys`, de modo que no vuelve a aparecer al revisitar la sala aunque ya se haya gastado; la fotografía de sala conserva/restaura ese estado al morir.
- [x] La llave brilla en las habitaciones claras, pero no en las oscuras. Por ejemplo en la p22. En las salas oscuras normales la llave marca `dark_room` y su halo dorado se dibuja por encima del velo (z=55), igual que el de la burbuja; en `_dark` sigue sin halo para conservar la silueta negra.
- [x] De hecho en las habitaciones oscuras me gustaría que las i y las l iluminaran algo más a su alrededor, permitiendo ver algo más en su cercanía. De la misma manera que lo hace el sapo, pero con una "distancia de iluminado" mayor. La vela `i` pasa a alumbrar 3 tiles (72 px) y la luciérnaga `l` 1,5 tiles (36 px), y el velo oscuro abre a su alrededor huecos suaves con caída gradual (como el del sapo, cuyo radio exterior es 34 px) que llegan a 72 y 36 px respectivamente.
