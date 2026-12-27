# Guía del juego

Describe la versión actual. Contiene spoilers.

## Controles

| Acción | Teclado | Mouse | Gamepad (nombres de Xbox) |
|---|---|---|---|
| Moverse | WASD o flechas | Clic en el piso. Mantener apretado sigue al cursor | Palanca izquierda |
| Ir despacio | Shift | Shift y clic | Palanca a medio recorrido |
| Pegar | J o X | Clic en un enemigo o en las lianas: se acerca y pega | X |
| Usar o hablar | E | Clic derecho, cerca del objeto | Y |
| Esquivar | Espacio | — | A |
| Comer / beber | 1 / 2 | — | Cruceta arriba / abajo |
| Acercar o alejar la cámara | — | Rueda, o dos dedos en el trackpad | — |
| Mapa | Tab | — | Back |
| Silenciar | M | — | — |

Mover al personaje con el teclado cancela el destino marcado con un clic. El gamepad todavía no se probó con uno real.

## Cómo es el mapa

- Todo el capítulo uno es un solo mapa, sin puertas entre zonas. Al terminar la peatonal, hacia el este, está la plaza; antes de llegar, un pasaje al norte sube a las terrazas. En la plaza, el Domo, el edificio inundado y el puesto quedan al norte, el peaje al este y el puerto al sur, cruzando el agua.
- No hay salto. Las alturas se suben por escaleras.
- El bote está en el Domo. Con él en la mochila, se rema al entrar al agua. Arriba del bote no se pelea ni se esquiva.
- La barreta está en el puerto, así que hace falta el bote para alcanzarla.
- Los guardias muestran en el piso el cono de lo que ven. Quieto o despacio entre los yuyos, nadie te ve.
- Las piedras y las bolsas de monedas marcan en el piso dónde van a caer.
- Al sacar el filtro se derrumba la escalera corta del cuarto nivel y hay que volver por la larga.
- La salida del peaje hacia el río queda cerrada: es del capítulo dos.

## Reglas generales

- **Vida:** 5 puntos al empezar. Al perderlos, se reaparece en la entrada del barrio.
- **Tiempo:** una hora del juego dura 25 segundos reales, y un día, 10 minutos. Se empieza el día 1 a las 20:00.
- **Hambre, sed y cansancio:** cada barra va de 0 a 100. Por hora bajan 4, 6 y 5 puntos. Sin comida o sin agua se pierde 1 de vida por hora. Con menos de 15 de energía se corre al 60 %.
- **Dormir:** solo en refugios y con menos de 70 de energía. Pasan 8 horas, se recupera la energía y se guarda la partida.
- **Guardado:** también es automático al cambiar de barrio. Hay una sola partida guardada.
- **Pelea:** los puños quitan 1 punto y el machete, 2. Pegar en el piso frena la marcha, porque los pies quedan plantados.

## Herramientas

| Herramienta | Dónde está | Para qué sirve |
|---|---|---|
| Machete | Peatonal | Pegar más fuerte y abrir las lianas de la peatonal |
| Bote | Domo del Centenario | Cruzar el agua y llegar al puerto |
| Barreta | Puerto de Barranqueras | Nada todavía: es para el capítulo dos |

## Mapa

```text
Terrazas ── Peatonal ── Plaza 25 de Mayo ── Peaje
                          ├── Domo del Centenario
                          ├── Puerto de Barranqueras
                          ├── Edificio inundado
                          └── Puesto de Los Lapachos
```

Cada barrio es una escena en `game/3d/world/`.

| Barrio | Archivo | Qué hay |
|---|---|---|
| Peatonal | `street` | Refugio inicial, banco de trabajo, Tito, tres rastros, machete, 1 cautivo |
| Terrazas | `rooftop` | Tres repuestos y la radio |
| Plaza 25 de Mayo | `plaza` | Rosa, Benja, 3 cautivos |
| Edificio inundado | `building_inside` | Sótano con el filtro |
| Puesto de Los Lapachos | `outpost` | 6 guardias, 6 yuyales, el mapa, 1 cautivo |
| Domo del Centenario | `domo` | Refugio y bote |
| Puerto de Barranqueras | `port` | Barreta, 1 cautivo |
| Peaje | `toll` | Refugio y el recaudador |

En el capítulo uno hay 6 chicos para liberar.

## Misiones del capítulo uno

| Misión | Tipo | Cómo empieza | Qué hay que hacer |
|---|---|---|---|
| Las huellas | Obligatoria | Al soltarse | Examinar tres rastros en la peatonal y hablar con Rosa |
| Agua limpia | Opcional | Rosa | Sacar el filtro del sótano, escapar mientras sube el agua y volver con Rosa |
| El puesto de Los Lapachos | Obligatoria | Rosa | Robar el mapa sin que suene la alarma y mostrárselo a Rosa |
| Los chicos de la plaza | Opcional | Benja | Liberar a tres chicos en 14 horas del juego (5 min 50 s) |
| La radio | Opcional | Tito | Juntar tres repuestos, defender la radio 75 segundos y avisarle a Tito |
| El recaudador | Obligatoria | Rosa, al ver el mapa | Vencerlo en el peaje |

Consecuencias:

- Con «Agua limpia», cada trago recupera 60 en lugar de 40.
- Con «La radio», el recaudador no recibe guardaespaldas.
- Si vence el plazo de «Los chicos de la plaza», esos chicos ya no se pueden liberar.
- El paso de la plaza al peaje exige el mapa.
- Morir con el filtro encima reinicia la búsqueda en el edificio.

El capítulo termina con una cinemática. Lo que sigue (río, parque, Ignacio y finales) está anotado en [pendiente-del-2d.md](pendiente-del-2d.md).

## Enemigos

| Enemigo | Vida | Comportamiento |
|---|---|---|
| Lapacho | 3 | Patrulla y persigue al ver al jugador |
| Lanzador | 2 | Mantiene distancia y tira piedras |
| Portador de escudo | 4 | Bloquea los golpes de frente y gira lento: hay que rodearlo |
| Guardia | 3 | Vigila un cono de visión. Desprevenido, cae de un golpe |
| Recaudador | 32 | Tira bolsas de monedas, embiste y se cansa. Cansado, recibe el doble de daño |
| Ignacio | 16 | Avisa levantando el garrote y después embiste o salta. Todavía no aparece |

El cono pintado en el piso muestra lo que ve cada guardia. Si uno descubre al jugador, se alarman todos durante 9 segundos. Quedarse quieto entre los yuyos esconde.

## Banco de trabajo

Está junto al refugio de la peatonal. La chatarra se junta en los barrios y al vencer enemigos.

| Orden | Chatarra | Mejora |
|---|---|---|
| 1 | 6 | +2 de vida máxima |
| 2 | 10 | +1 de daño |
| 3 | 12 | La comida recupera 15 más |
| 4 | 16 | +2 de vida máxima |
| 5 | 24 | +1 de daño |
