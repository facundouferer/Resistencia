# Arquitectura

## Carpetas

```text
docs/         Documentación
odd/tasks/    Registro de tareas del juego 2D original, pedidos textuales y evidencias
tools/        Generadores de sonido, manchas y personas en Python
game/         Proyecto de Godot
  3d/         El juego
    player/   Personaje, cámara y mouse
    enemies/  Enemigos y jefes
    world/    Mapa, barrios, objetos, luz y calidad gráfica
    visuals/  Personas, formas y materiales, sin reglas del juego
    people/   Modelos y movimientos generados
    data/     Bloqueos
  audio/      Música y efectos generados
  scenes/     La pantalla de juego (`hud.tscn`)
  scripts/    Reglas que no dependen del espacio: misiones, diálogos, reloj, mochila y guardado
  tests/      Pruebas automáticas y medición de rendimiento
  export/     Instalables (fuera de Git)
```

El juego usa una resolución base de 1280 × 720 y el renderizador `Forward+`. El código y los comentarios están en inglés; los textos que ve el jugador, en español.

## Servicios globales

Godot los carga al iniciar y están disponibles desde cualquier script.

| Nombre | Archivo | Responsabilidad |
|---|---|---|
| `InputSetup` | `input_setup.gd` | Registra teclas y botones |
| `GameState` | `game_state.gd` | Progreso, guardado y cambio de escena |
| `Sound` | `sound.gd` | Música, ambiente y efectos |
| `Missions` | `missions.gd` | Estado de las misiones |

## Scripts por tema

Las rutas son dentro de `game/3d/`, salvo que se indique `scripts/`.

- **Mapa:** `world/city.gd` une personaje, reloj, luz, pantalla, misiones y guardado. Cada barrio usa `world/district.gd`.
- **Jugador:** `player/hero.gd`, `hero_camera.gd` y `pointer.gd`, con `vitals.gd`, `survival.gd` y `backpack.gd` de `scripts/`.
- **Enemigos:** `enemies/raider.gd` es la base de `thrower_3d.gd`, `shield_3d.gd`, `guard_3d.gd` y `boss_3d.gd`. De `boss_3d.gd` derivan `ignacio_3d.gd` y `collector_3d.gd`.
- **Objetos que se usan:** heredan de `world/use_point.gd`: cautivos, sobrevivientes, refugios, notas, radio y banco de trabajo. `item_drop.gd` se junta al acercarse.
- **Construcción:** `piece.gd`, `ramp.gd`, `prop.gd`, `building.gd`, `plant.gd`, `water.gd`. Lo que tapa al personaje hereda de `fadeable.gd`.
- **Personas:** `visuals/person.gd` es el cuerpo de todos.
- **Historia:** `scripts/conversations.gd` tiene los diálogos, `story_3d.gd` el guion de las cinemáticas, `story_stage_3d.gd` las actúa y `scripts/endings.gd` elige el final.
- **Pantallas:** `start.gd`, `creator.gd` y `scripts/hud.gd`.

## Cómo avanza una misión

El mundo no conoce las misiones: solo informa lo que pasa, por ejemplo `Missions.report("track")`. `Missions` busca qué misión activa espera ese evento y la hace avanzar. Eso permite agregar misiones sin tocar enemigos ni objetos.

| Evento | Quién lo informa |
|---|---|
| `track`, `map` | `note_point.gd` |
| `talk:<personaje>` | `survivor_point.gd` |
| `item:<número>` | `item_drop.gd` |
| `freed:plaza` | `captive_point.gd` |
| `filter` | `city.gd`, al salir del edificio con el filtro |
| `radio` | `radio_point.gd` |
| `boss:collector` | `city.gd`, al caer el recaudador |

## Guardado

`GameState.data` se escribe como JSON en `user://save_3d.json`. En Mac, esa carpeta es `~/Library/Application Support/Godot/app_userdata/Resistencia/`. Lo que ya se juntó, abrió o liberó queda anotado con la clave `barrio/nodo`, por ejemplo `street/Machete`. Por eso, cambiar el nombre de un nodo hace que reaparezca en partidas viejas. Las partidas de versiones anteriores se completan con valores iniciales.

Si existe una partida del 2D (`user://save.json`), el menú ofrece traerla. Ese archivo solo se lee.

## Cómo agregar contenido

- **Una misión:** agregar una entrada en `Missions.ALL` con título y pasos, e informar sus eventos desde el mundo.
- **Un diálogo:** agregar una entrada en `Conversations.ALL`. Se usa la primera cuyas condiciones se cumplan, así que el orden importa.
- **Un barrio:** crear la escena en `3d/world/` con `district.gd`, su `id`, su `area` y un `Start`, y sumarla a `city.tscn` sin superponer su `area`.
- **Un enemigo:** extender `Raider` y su escena.
- **Un bloqueo:** crear un recurso `GateData` en `3d/data/`.
- **Una cinemática:** agregar tomas en `story_3d.gd` y su acción en `story_stage_3d.gd`.

## Pruebas

Hay 107 pruebas que juegan con controles simulados: 53 en `test_3d.tscn`, 33 en `test_chapter.tscn` (el capítulo uno en el mapa real) y 21 en `test_story_3d.tscn` (cinemáticas). Usan archivos de guardado propios, así que no tocan la partida del jugador. `measure_3d.tscn` mide el rendimiento.
