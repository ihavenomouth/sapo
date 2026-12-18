# Tareas por realizar

- [_] La sesión anterior terminó de manera algo inesperada ¿está todo bien? ¿hubo cambios que se quedaron a medias?

- [_] La última caja de impacto era demasiado generosa la última vez. ¿se cambió a 28x20 como se pidió?

- [_] Las rocas: En P0 he creado una pantalla sencilla, pero da problemas. Si empujo las dos rocas apiladas de más arriba hacia la derecha, la de abajo caerá por el borde pero la de arriba se quedará "pegada" a la plataforma.

- [_] LAs rocas (II): Si sales de la pantalla P0 por la puerta y vuelves a entrar las rocas caerán o se apilarán, todo correcto salvo las dos apiladas de abajo a la izquierda que la de arriba se incrusta en la de abajo unos 8 píxeles de estos gordos y ya no se pueden mover.

- [_] ¿Podrías añadirle un iddle animation al sapo? que se mueva un pixel abajo la cabeza y luego vuelva a su posición normal, que cada 10 segundos cierre los ojos o algo así... que se sienta ligeramente más viva.

- [_] Que suene el fichero jump.ogg cuando salte el sapo.

- [_] Que suene el fichero collect.wav cuando se recoja el hacha o una llave. También cuando se habra una cancela.

- [_] Crear una plataforma móvil. su símbolo en el mapa será -, ocupará un tile, el estilo del mismo será parecido al de las plataformas = y se moverá horizontalmente por el espacio indicado en el mapa, su posición inicial será la mitad de la plataforma y empezará a moverse hacia la derecha. Por ejemplo, si en el mapa aparece --- la plataforma tendrá de posición inicial el tile del centro y se moverá hasta un tile a la derecha, cuando llegue allí se moverá hasta dos tiles a la izquierda y al llegar allí volverá a avanzar hasta la derecha de nuevo en bucle. Si hay dos -- ocurrirá el mismo movimiento (con el límite de movimiento que corresponde y con la posición inicial la de en medio de los dos tiles).

- [_] Crear un nuevo enemigo: un totem escupe fuego. Mirará en la dirección que marque la flecha > a la derecha, < a la izquierda y se comportará como un bloque #, de hecho estéticamente será como un bloque #, pero más delgado (ver ejemplo abajo). Cada 5 segundos disparará una bolita de fuego que se desplazará en la dirección que indique el símbolo > o <. Esta bolita matará al sapo y no se puede derrotar con el hacha.

Bloque normal vs totem <
```
#####       #####    
#####        ####
#####         ###
#####        ####
#####       #####
```

