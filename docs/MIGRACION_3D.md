# Migración a 3D

Documento de seguimiento para pasar Resistencia de juego lateral en pixel art a juego 3D con cámara alta y estructura metroidvania.

**Estado:** Fase 0 aprobada el 26 de diciembre de 2026. Fases 1 a 4 terminadas. De la Fase 5 están hechos el rendimiento y los instalables; el retiro del 2D espera la aprobación de Facundo. Desde esa fecha se avanza sin pedir aprobación entre fases.

## Punto de partida

- La carpeta tiene solo el juego lateral. El prototipo «Resistencia 3D» no está en los archivos ni en el historial. Facundo decidió seguir sin él.
- La etiqueta `antes-de-3d` marca el estado previo (commit `8cc9693`).
- El repositorio nuevo, `facundouferer/Resistencia`, es público y está vacío. La carpeta local no está conectada a él y no se subió nada.
- Línea de base: en Godot 4.7.2, una copia limpia se importa sin errores y pasan las 57 pruebas automáticas.
- No existe `docs/referencia-3d.png`.
- Todo lo que este documento dice sobre 3D es una propuesta. Todavía no se probó nada en 3D.

## Resumen

La historia, las misiones, los diálogos, el reloj, la supervivencia, la mochila, las mejoras y el sonido casi no dependen de 2D y se pueden conservar. Se rehace lo que se ve y lo que ocupa espacio: movimiento, pelea, enemigos, zonas y cinemáticas.

El mayor cambio de diseño está en tres zonas basadas en trepar o saltar (edificio inundado, terrazas y río), en el garfio y en dos líneas de diálogo.

## Fase 3: personajes

- **Hecho:** protagonista mujer u hombre con los tonos de piel, pelo y ropa del creador; cuatro Lapachos distintos, reconocibles por el rosa de la ropa, y chicos cautivos. Animaciones capturadas de personas reales y pies que no patinan (menos de 2 cm por paso).
- **Creador de personaje:** «Nueva partida» en el 3D abre el creador con la persona real, que se gira arrastrando el mouse.
- **Ignacio:** tiene modelo y pelea (16 de vida, avisa, embiste y a veces salta). Deja de apuntar un cuarto de segundo antes de embestir, para que se lo pueda esquivar. Todavía no aparece en el juego: su lugar es el parque, que es del capítulo dos.
- **Sobrevivientes:** Rosa, Tito y Benja tienen modelo. Tito ya está en la peatonal y da su misión, que no se puede completar hasta que existan las terrazas. Rosa y Benja esperan la plaza.
- La cámara pasó de 19 a 10 metros para que se vean las personas.
- El esquive ahora es una rodada de 0,46 s y 3,4 m; antes duraba 0,28 s. El tiempo sin recibir daño no cambió.
- **Mouse:** `Pointer` decide qué significa cada clic. El botón izquierdo camina o pega según dónde se toque, porque no puede hacer las dos cosas en el mismo lugar. El zoom va de 6 a 16 metros.
- La ropa y el pelo no son piezas sueltas: cambian de color, no de forma.
- Cuadros por segundo en una Mac M1 a 1280×720: 172–257 en Baja, 82–136 en Media y 42–85 en Alta. El valor más bajo es el arranque. Falta medir en Windows.

![Pelea en la peatonal](capturas/personajes-3d.jpg)

## Fase 4: capítulo uno

**Hecho.** Un solo mapa (`game/3d/world/city.tscn`) con ocho barrios y sin pantallas de carga: peatonal, terrazas, plaza, Domo, edificio inundado, puesto, peaje y puerto. Las seis misiones, el bote, los guardias con cono de visión, los lanzadores, el portaescudos, el recaudador y las cinemáticas del secuestro, el despertar y el cierre.

![El capítulo uno](capturas/capitulo-uno-3d.jpg)

![Cinemática inicial](capturas/cinematica-3d.jpg)

**Decidido.**

- El bote está en el Domo y reemplaza al garfio. La grabación que lo nombraba cambia solo en 3D.
- La barreta está en el puerto, al que se llega únicamente con el bote.
- Benja dice «Buscale la espalda» en lugar de «Saltalo», también solo en 3D.
- El secuestro sigue el orden y la frase del pedido.
- El río, el parque y la pelea con Ignacio son del capítulo dos. La barrera del río queda cerrada con un aviso.
- Sin salto, «Agua limpia» es una bajada de cinco niveles: al sacar el filtro se derrumba la escalera corta.
- Los enemigos vuelven al dormir. Un jefe que gana recupera toda la vida.
- El recaudador pasa de 26 a 32 de vida y descansa 1,2 s en lugar de 1,3 s. Con los valores del 2D caía hasta sin esquivar.
- Si se abandonan las terrazas durante la transmisión, la radio se corta y hay que volver a empezar.
- Las cinemáticas necesitan un cuerpo conocido: las ataduras y los ojos cerrados se ajustan a mano para cada modelo.

**Corregido también en el 2D.** Llevarle a Rosa el filtro y el mapa en la misma visita dejaba sin empezar «El recaudador». Ahora escucha una noticia por vez.

**Probado.** Pasan 157 pruebas automáticas: 57 del 2D, 47 del 3D, 32 del capítulo y 21 de las cinemáticas. Jugadores simulados recorrieron cada misión con los enemigos activos. En una Mac con M1, a 1280 × 720 y calidad Media, todos los barrios pasan los 80 cuadros por segundo.

**Falta.** Que una persona juegue el capítulo y mire las cinemáticas en movimiento, y probar un mando y Windows. Corriendo directo al mapa del puesto, sin esconderse, se llega 3 de cada 8 veces: hay que ver jugando si es demasiado fácil.

## Fase 5: rendimiento, instalables y retiro del 2D

**Rendimiento, hecho.** Medido en una Mac con M1, de noche, sin límite de cuadros:

| | Antes | Ahora |
|---|---|---|
| Abrir la ciudad | 4,8 s congelada | 0,5 s (cerca de 1 s en el instalable) |
| Peatonal en Media, 2560 × 1440 | 28 cuadros por segundo | 71 |
| Media a 3360 × 1890 | Sin medir | 63 a 89 según el barrio |
| Tirones al caminar | Hasta 365 ms | Ninguno de más de 33 ms |

- Las fotos de los personajes se comprimen para la placa de video y se limitan a 1024 píxeles al importar. En los primeros planos no se nota.
- Las manchas de paredes y pisos salen de una imagen (`tools/noise.py`) y ya no se calculan en cada píxel.
- Cada calidad tiene un tope de líneas para el 3D: 540, 900 y 1440. La interfaz siempre se ve a resolución completa.
- Las sombras usan dos tramos en lugar de cuatro. Los enemigos recalculan el camino solo si su objetivo se mueve, y a más de 32 metros de la cámara no se animan.

**Instalables, hecho.** Mac (128 MB, Intel y Apple) y Windows (204 MB). El juego abre en el menú 3D, y desde ahí se puede volver al 2D. El de Mac se ejecutó y se midió: a 1920 × 1080 en Media, 78 cuadros por segundo en la peatonal y 114 en la plaza. Del de Windows se comprobó el contenido desde Mac, pero **no se ejecutó en Windows**.

- No activar `shader_baker` al exportar desde esta Mac: sin las herramientas de Metal de Apple genera archivos rotos.
- La versión de Mac no está notarizada.
- Pasan 158 pruebas automáticas: 57 del 2D, 47 del 3D, 33 del capítulo y 21 de las cinemáticas.

**Retiro del 2D, pendiente de aprobación.** No se borró nada. Se ensayó en una copia: sin el 2D, el 3D pasa todas sus pruebas.

Se irían 211 archivos (2,5 MB):

- `game/art/`: todos los dibujos.
- `game/scenes/`: todo menos `hud.tscn`.
- `game/scripts/`: 35 scripts. Quedan `backpack`, `conversations`, `creator`, `endings`, `game_clock`, `game_state`, `hud`, `input_setup`, `missions`, `sound`, `survival` y `vitals`.
- `game/tests/test_runner.*`: las 57 pruebas del 2D.

También sobrarían los generadores `characters.py`, `motion.py`, `scenery.py` y `pixel.py`, en `tools/`. Habría que quitar el botón «Volver al juego 2D», el dibujo del creador viejo y las rutas 2D de `game_state.gd`. La conversión de partidas 2D sigue funcionando.

**Lo que hoy existe solo en 2D:** el Río Negro, el parque, el encuentro con Ignacio en su lugar, el reencuentro con el hijo y los tres finales («Juntos», «El camino de vuelta» y «Demasiado tarde»). Son posteriores al capítulo uno. Si se retira el 2D, se consultan en el historial de Git.

**Falta en el juego 3D:** un menú de pausa para salir durante la partida y una opción de pantalla completa.

## Inventario y clasificación

- **Se conserva:** sirve como está o con cambios mínimos.
- **Se adapta:** la lógica sirve, pero hay que separarla de lo 2D.
- **Se rehace:** cumple la misma función con código o escena nuevos.
- **Se descarta:** no hace falta en 3D. No se borra nada hasta la Fase 5 y con aprobación.

### Servicios globales (autoloads)

| Servicio | Destino | Motivo |
|---|---|---|
| `missions.gd` | Se conserva | Recibe eventos y no conoce el mundo. Solo cambian textos que nombren lugares |
| `sound.gd` | Se conserva | No usa posiciones. El sonido con posición 3D puede sumarse después |
| `game_state.gd` | Se adapta | `capture` y `apply` piden el `Player` 2D, y el progreso se guarda con la ruta de cada zona |
| `input_setup.gd` | Se adapta | Faltan arriba, abajo, esquive, agacharse y la palanca analógica: hoy el joystick solo usa la cruceta. `W` y flecha arriba dejan de saltar |

### Lógica

| Script | Destino | Motivo |
|---|---|---|
| `survival.gd`, `backpack.gd`, `game_clock.gd`, `endings.gd` | Se conserva | No dependen de 2D. A la mochila se le agrega el bote al final de la lista, porque los objetos se guardan por número |
| `conversations.gd` | Se conserva | Dos líneas de Benja describen el mapa viejo (ver «Preguntas») |
| `workbench.gd` | Se adapta | Sirven los costos y las mejoras. Cambia el nodo |
| `level.gd` | Se adapta | Une reloj, pantalla, misiones y zona. Se separa lo general de lo que es de una zona |
| `gait.gd` | Se rehace | Se conserva la idea: la animación avanza según la distancia y no patina |

### Jugador y enemigos

| Script | Destino | Motivo |
|---|---|---|
| `player.gd` | Se rehace | Junta controles, física, pelea, necesidades y dibujo en 322 líneas. Se reutilizan los valores y las reglas |
| `enemy.gd`, `thrower.gd`, `shield_bearer.gd` | Se rehace | Deciden en una sola dimensión, izquierda o derecha. Se reutilizan vida, tiempos y comportamiento |
| `guard.gd` | Se rehace | Sirven el cono de visión, la alarma compartida y la diferencia entre día y noche |
| `boss.gd`, `collector.gd`, `ignacio.gd` | Se rehace | Sirven las fases, los tiempos y las frases |
| `projectile.gd` | Se rehace | La cuenta del arco se traslada a 3D |
| `fallen.gd`, `burst.gd` | Se rehace | Pasan a animación de caída y partículas |

### Objetos del mundo

| Script | Destino | Motivo |
|---|---|---|
| `interactable.gd` | Se rehace | Es corto. Además, hoy se elige el primer objeto tocado y no el más cercano, lo que en 3D sería confuso |
| `clue.gd`, `captive.gd`, `survivor.gd`, `radio.gd`, `shelter.gd`, `note.gd`, `son.gd`, `pickup.gd`, `hideout.gd` | Se adapta | La lógica es de pocas líneas. Cambian el nodo base y el dibujo |
| `flood.gd` | Se adapta | Sirven el ritmo y el daño. El agua sube en altura real |
| `barrier.gd` | Se rehace | Los bloqueos pasan a ser datos |
| `zone_exit.gd` | Se rehace | En un mapa único no hay cambio de escena. Sirve el bloqueo por misión |
| `block.gd`, `skyline.gd`, `water.gd` | Se descarta | Son piezas de plataformas, parallax y agua pintada |

### Pantallas y cinemáticas

| Script | Destino | Motivo |
|---|---|---|
| `hud.gd` | Se conserva | Es interfaz y funciona sobre 3D. Se le suman mapa y mochila visual |
| `title.gd`, `creator.gd` | Se adapta | Los menús sirven. Cambian el fondo y la vista previa del personaje |
| `story.gd` | Se adapta | Sirven textos, duraciones, sonidos, saltos y transiciones. La cámara 2D se reemplaza |
| `story_stage.gd` | Se rehace | Son 425 líneas de dibujo 2D. Pasa a escenas con los modelos 3D |
| `character_art.gd` | Se adapta | Sirven las paletas de piel, pelo y ropa. El resto es dibujo 2D |
| `clips.gd` | Se descarta | Es un índice de cuadros de pixel art |

### Escenas

| Escenas | Destino |
|---|---|
| 10 zonas en `scenes/zones/` | Se rehacen como sectores de un mapa. Se conservan textos, objetos, enemigos y requisitos |
| 21 escenas de personajes y objetos, contando `block.tscn` | Se rehacen con la misma función, salvo `block.tscn`, que se descarta |
| `hud`, `title`, `creator`, `story` | Se adaptan |

### Assets, herramientas y pruebas

| Elemento | Destino | Motivo |
|---|---|---|
| 33 sonidos en `audio/` | Se conserva | Son originales. La música no se revisa ahora |
| 20 hojas de personajes y 32 imágenes de escenario | Se descarta | Las reemplaza el arte 3D |
| `tools/audio.py` | Se conserva | Genera el sonido |
| `tools/characters.py`, `motion.py`, `scenery.py`, `pixel.py` | Se descarta | Generan pixel art |
| `tests/test_runner.gd` | Se adapta | La misma forma de probar sirve en 3D |
| `export_presets.cfg` | Se conserva | Mac y Windows ya están definidos |

De las 57 pruebas, cinco dejan de tener sentido si se elimina el salto: saltar, salto corto, pararse en una plataforma, caer al vacío y segundo salto. Las demás comprueban reglas que siguen vigentes, pero las que usan zonas hay que reescribirlas sobre el mapa 3D.

## Las seis misiones

| Misión | Hoy | En 3D | Depende de plataformas |
|---|---|---|---|
| Las huellas | Tres rastros en el piso. El machete está en altura y las lianas cortan la única calle antes del tercer rastro | Los rastros guían por la peatonal y sus pasajes. El machete queda dentro de un local en ruinas | **Un poco** |
| Agua limpia | Bajar seis niveles y volver a subir mientras el agua crece | Subsuelo con pasillos y escaleras. Al tomar el filtro sube el agua y se cierran caminos | **Sí, por completo** |
| El puesto de Los Lapachos | Seis guardias en línea, yuyos para esconderse y el mapa al final. Las plataformas llevan a cosas opcionales | Campamento con varias rutas, rondas y conos de visión en el piso. Es la que más gana con el cambio | **Casi no** |
| Los chicos de la plaza | Tres chicos: sobre los techos, pasando el agua y con el del escudo, en 14 horas del juego (5 min 50 s) | Los mismos tres, en puntos distintos de la plaza | **Sí, dos de tres** |
| La radio | Trepar las terrazas, juntar tres repuestos y defender la radio 75 segundos | Terrazas unidas por escaleras y tablones. La defensa recibe ataques desde varios lados | **Sí, por completo** |
| El recaudador | Combate en el peaje. Tira monedas, embiste y se cansa | Arena abierta. Los mismos ataques, avisados en el piso, y el esquive como defensa | **Casi no** |

Los eventos de las misiones no cambian. Solo `filter` necesita otro disparador: hoy se informa al cambiar de escena, y en un mapa único se informará al salir del edificio.

Fuera del capítulo uno, el **Río Negro** también depende de plataformas: se cruza con el segundo salto del garfio.

## Diferencias entre el pedido y el juego

No se resolvió ninguna. Cada una tiene su pregunta más abajo.

1. **Lianas.** El pedido las usa para abrir pasajes. Hoy cortan la calle principal, así que el machete es obligatorio para avanzar.
2. **Bote.** No existe. Hoy el agua se cruza con el garfio, que se encuentra en el Domo del Centenario.
3. **Portón del parque.** El pedido dice que se abre con algo del final. Hoy se abre con la barreta, que se puede buscar en el puerto apenas se llega a la plaza. Un diario de la plaza menciona la barreta.
4. **Frase del secuestro.** El pedido dice «Ignacio necesita de su sangre». La cinemática dice «Ignacio necesita su sangre».
5. **Orden del secuestro.** En el pedido le pegan, lo atan y se llevan al hijo. En la cinemática lo atan, le hablan, se llevan al hijo y al final lo golpean.
6. **Enemigo de la peatonal.** El pedido habla de un guardia. En el juego, «Guardia» es el enemigo de sigilo del puesto. En la peatonal hay cuatro Lapachos comunes y un lanzador.

## Arquitectura propuesta

La idea es convivir: el 3D crece en una carpeta nueva dentro del mismo proyecto, comparte la lógica, y el juego 2D sigue abriendo y pasando sus pruebas hasta que se retire.

```text
game/
  scripts/      Lógica actual, compartida, y código 2D
  3d/
    player/     Movimiento, pelea y cámara
    enemies/    Enemigos y jefes
    world/      Mapa, sectores, bloqueos, luz y objetos
    data/       Bloqueos y sectores como recursos
    visuals/    Modelos, materiales y animaciones, sin reglas del juego
  tests/        Pruebas 2D y pruebas 3D
```

**Lógica compartida.** Vida, daño y mejoras salen del `Player` 2D a un nodo propio, como ya pasa con la mochila y la supervivencia. `GameState` deja de pedir un jugador concreto. Es el único cambio necesario en código que usa el 2D, y las 57 pruebas lo cubren.

**Escala.** 1 metro equivale a 50 píxeles actuales: un adulto de 88 píxeles mide 1,76 m, y correr a 300 px/s son 6 m/s. Permite trasladar los valores probados como punto de partida.

**Modelo separado de la lógica.** Cada personaje u objeto tiene una escena de reglas con un nodo `Visual` reemplazable. El script informa qué pasa (velocidad, golpe, caída) y el visual decide cómo se ve.

**Cámara.** En perspectiva, con ángulo fijo de 45 a 50 grados. Lo que esté entre la cámara y el jugador se desvanece. Los interiores ocultan su techo al entrar.

**Pelea.** El golpe se orienta al enemigo más cercano dentro de un ángulo y una distancia. El esquive da un instante sin daño. Una pausa muy breve al impactar, el retroceso y el sonido dan peso.

**Animación.** Un esqueleto humanoide y un `AnimationTree`. La velocidad de cada marcha se ajusta a la velocidad real para que los pies no patinen.

**Mapa.** Una escena principal con un sector por zona, todos cargados. Solo se agregará carga por partes si las mediciones muestran que hace falta.

**Bloqueos.** Un recurso `Gate` con identificador, herramienta o misión necesaria, texto si está cerrado y si queda abierto para siempre. Lianas, agua, portones, el peaje y los atajos usan el mismo recurso.

**Mapa que se descubre.** Una cuadrícula marca lo explorado y se guarda con la partida.

**Guardado.** Se agrega un número de versión, e identificadores cortos (`street/Machete`) en lugar de rutas de escenas. Mientras convivan los dos juegos, el 3D usa otro archivo: importa la partida 2D sin modificarla. Hay una partida real en esta Mac, en el día 2 y con el machete, que sirve para probar la conversión sobre una copia.

**Renderizador.** Hoy es `gl_compatibility`, pensado para equipos viejos. Se propone `Forward+`: según la documentación de Godot 4.7, es el único con niebla volumétrica y maneja muchas más luces por escena. El cambio afecta a todo el proyecto, así que en la Fase 1 hay que revisar que el 2D se siga viendo bien. La calidad se regula con sombras, niebla, resolución interna y sombreado. No hace falta actualizar Godot.

## Riesgos

| Riesgo | Cómo se reduce |
|---|---|
| El movimiento realista depende de animaciones de terceros y de ajustarlas bien | Probar un personaje con quieto, caminar, correr y golpear antes de encargar toda la lista |
| Los archivos de Mixamo no se pueden publicar sueltos | Resuelto: se usan Rocketbox (MIT) y Quaternius (CC0), que sí se pueden redistribuir |
| El juego puede no ser divertido en 3D | La Fase 2 es una sola zona completa, y se decide ahí |
| Rediseñar tres zonas de plataformas puede costar más que las otras siete | Se hacen en la Fase 4, después de validar la peatonal |
| Pocas luces con sombra alcanzan para bajar los cuadros por segundo | Medir en la Fase 1 y limitar cuántas dan sombra |
| Lo que tapa al jugador puede parpadear | Probarlo en la escena de la Fase 1 con árboles, techos y paredes |
| Un mapa conectado alarga los recorridos y desajusta plazos y necesidades | Medir en la Fase 2 antes de tocar horas, hambre y finales |
| Los enemigos hoy vuelven al recargar la zona, y en un mapa único no hay recarga | Regla propuesta: vuelven al dormir |

## Orden de trabajo

1. **Fase 1.** Separar vida y mejoras del jugador 2D. Escena de prueba con personaje provisorio, cámara, colisiones, transparencia y pruebas.
2. **Fase 2.** Peatonal con formas simples, luego bloqueos, machete, un enemigo, pelea, necesidades, mapa y guardado. La luz se trabaja desde el principio. Se proponen los paquetes de arte con enlace, precio y licencia.
3. **Fase 3.** Modelos, personalización, animaciones e Ignacio.
4. **Fase 4.** Plaza, puesto y peaje; después edificio y terrazas; al final bote, agua y cinemáticas.
5. **Fase 5.** Rendimiento, instalables y retiro del 2D.

**La peatonal sin el prototipo.** Se propone diseñarla a mano, inspirada en la real y con distancias comprimidas. Es más simple de mantener que un generador con datos de mapas, y deja decidir dónde van pasajes, atajos y peleas.

## Preguntas

Cada una tiene una recomendación. Con «sí a todo» alcanza para avanzar.

**Necesarias para la Fase 1**

1. **¿Se elimina el salto?** Recomendación: sí. El botón pasa a ser esquive, y las alturas se suben con escaleras o trepando en puntos marcados. Soltarse de las ataduras usa el mismo botón.
2. **¿Se pasa a `Forward+`?** Recomendación: sí. A cambio, las computadoras muy viejas quedan afuera.

**Necesarias para la Fase 2**

3. **¿Las lianas cierran el camino principal o pasajes?** Recomendación: las dos cosas. Una cierra el paso a la plaza, como hoy, y otras esconden atajos y recompensas.
4. **¿Qué enemigo va en la peatonal?** Recomendación: el Lapacho común, que patrulla y persigue. El guardia de sigilo queda para el puesto.
5. **¿La peatonal se diseña a mano?** Recomendación: sí, por lo explicado arriba.

**Pueden esperar a la Fase 4**

6. **¿Qué pasa con el garfio?** Recomendación: el bote ocupa su lugar en el Domo y el garfio se retira. Hay que cambiar una grabación que lo nombra.
7. **¿Qué abre el portón del parque?** Recomendación: la barreta, pero en el puerto y accesible solo con el bote. Así llega más tarde y el diario de la plaza sigue siendo cierto.
8. **¿Cómo quedan las líneas de Benja?** Hoy dicen «Uno arriba de los techos de mármol» y «Al del escudo no le pegues de frente. Saltalo». Recomendación: conservar la primera, con una escalera, y cambiar «Saltalo» por «Buscale la espalda».
9. **¿Qué frase y qué orden lleva el secuestro?** Recomendación: los del pedido, por ser lo más reciente.

## Registro

| Fecha | Qué pasó |
|---|---|
| 2026-12-26 | Facundo pide llevar el juego a 3D por fases y decide seguir sin el prototipo |
| 2026-12-26 | Fase 0: etiqueta `antes-de-3d`, línea de base verificada y este diagnóstico |
| 2026-12-26 | Facundo aprueba la Fase 0, sin salto y con `Forward+`, y pide avanzar sin aprobar cada fase. Las demás preguntas siguen la recomendación |
| 2026-12-26 | Fase 1: personaje, cámara, transparencia, calidad gráfica y pruebas |
| 2026-12-26 | Fase 2: peatonal jugable en `game/3d/world/street.tscn` |
| 2026-12-26 | Facundo juega la peatonal: el escenario puede quedar así, pero los personajes tienen que parecer reales. Aprueba las descargas y lo necesario para terminar el juego |
| 2026-12-26 | Facundo pide hacer la Fase 4 y frenar |
| 2026-12-27 | Fase 4: capítulo uno completo en 3D. Se frena acá |
| 2026-12-27 | Facundo pide hacer la Fase 5 y frenar. Rendimiento e instalables listos; retiro del 2D ensayado y sin aplicar |

### Cierre de la Fase 2

**Hecho.** Refugio, tres pasajes, callejón trasero, local con el machete, lianas, persiana que se abre solo desde atrás, Lapacho común, pelea, mochila, necesidades, día y noche, mapa y guardado. Las 32 pruebas 3D y las 57 del 2D pasan. Un recorrido automático busca el machete, corta las lianas y vuelve por el atajo en 35 segundos, sin enemigos.

**Decidido.**

- Estilo: formas simples con materiales desgastados, hojas y luz cuidada, sin texturas ni packs. [Versión simple](capturas/peatonal-3d-simple.jpg), [noche](capturas/peatonal-3d.jpg) y [día](capturas/peatonal-3d-dia.jpg). Facundo lo aceptó para el escenario.
- La partida 3D se guarda en `user://save_3d.json`. La del 2D se puede traer y el archivo original solo se lee.
- La salida a la plaza queda cerrada con un aviso hasta la Fase 4.

**Medido** en una Mac con M1, a 1280 × 720 y noche, sin límite de cuadros: Baja, 147 a 207 por segundo; Media, 73 a 107; Alta, 62 a 92. Al entrar hay una pausa mientras se preparan los materiales. No se midió en Windows.

**Falta.** Jugarla para saber si es divertida, probar un mando real, y la puerta a las terrazas (Fase 4).

## Fuentes

- [Comparación de renderizadores, documentación de Godot 4.7](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/rendering/renderers.rst)
- [Preguntas frecuentes de Mixamo](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html)
- [Copia de esas preguntas en el foro de Adobe](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400)
