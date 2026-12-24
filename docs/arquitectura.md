# Arquitectura

## Carpetas

```text
docs/         Documentación
odd/tasks/    Registro de tareas, pedidos textuales y evidencias
tools/        Generadores de arte y sonido en Python
game/         Proyecto de Godot
  art/        Dibujos generados
  audio/      Música y efectos generados
  scenes/     Escenas; las zonas están en scenes/zones/
  scripts/    Código en GDScript
  tests/      Pruebas automáticas
  export/     Instalables (fuera de Git)
```

El juego usa una resolución base de 1280 × 720 y el renderizador `gl_compatibility`. El código y los comentarios están en inglés; los textos que ve el jugador, en español.

## Servicios globales

Godot los carga al iniciar y están disponibles desde cualquier script.

| Nombre | Archivo | Responsabilidad |
|---|---|---|
| `InputSetup` | `input_setup.gd` | Registra teclas y botones |
| `GameState` | `game_state.gd` | Progreso, guardado y cambio de escena |
| `Sound` | `sound.gd` | Música, ambiente y efectos |
| `Missions` | `missions.gd` | Estado de las misiones |

## Scripts por tema

- **Zona:** `level.gd` conecta jugador, reloj, pantalla, salidas y jefes. `zone_exit.gd`, `block.gd`, `barrier.gd`, `water.gd`, `skyline.gd`.
- **Jugador:** `player.gd`, `backpack.gd`, `survival.gd`, `game_clock.gd`.
- **Enemigos:** `enemy.gd` es la base de `thrower.gd`, `shield_bearer.gd`, `guard.gd` y `boss.gd`. De `boss.gd` derivan `ignacio.gd` y `collector.gd`. `projectile.gd` y `fallen.gd` completan ataques y caídas.
- **Objetos que se usan:** `interactable.gd` es la base de `clue.gd`, `captive.gd`, `survivor.gd`, `workbench.gd`, `radio.gd`, `shelter.gd`, `note.gd`, `son.gd` y las puertas. `pickup.gd` se junta al tocarlo; `hideout.gd` esconde; `flood.gd` es el agua que sube.
- **Historia:** `conversations.gd` tiene los diálogos, `story.gd` el guion de las cinemáticas, `story_stage.gd` las dibuja y `endings.gd` elige el final.
- **Dibujo y animación:** `character_art.gd`, `gait.gd`, `burst.gd` y `clips.gd`, que se genera desde Python y no se edita a mano.
- **Pantallas:** `title.gd`, `creator.gd`, `hud.gd`.

## Cómo avanza una misión

El mundo no conoce las misiones: solo informa lo que pasa, por ejemplo `Missions.report("track")`. `Missions` busca qué misión activa espera ese evento y la hace avanzar. Eso permite agregar misiones sin tocar enemigos ni objetos.

| Evento | Quién lo informa |
|---|---|
| `track`, `map` | `clue.gd` |
| `talk:<personaje>` | `survivor.gd` |
| `item:<número>` | `pickup.gd` |
| `freed:plaza` | `captive.gd` |
| `filter` | `level.gd`, al salir de la zona con el filtro |
| `radio` | `radio.gd` |
| `boss:collector` | `level.gd` |

## Guardado

`GameState.data` se escribe como JSON en `user://save.json`. En Mac, esa carpeta es `~/Library/Application Support/Godot/app_userdata/Resistencia/`. Lo que ya se juntó, abrió o liberó queda anotado con la clave `zona/nodo`. Por eso, cambiar el nombre de un nodo hace que reaparezca en partidas viejas. Las partidas de versiones anteriores se completan con valores iniciales.

## Cómo agregar contenido

- **Una misión:** agregar una entrada en `Missions.ALL` con título y pasos, e informar sus eventos desde el mundo.
- **Un diálogo:** agregar una entrada en `Conversations.ALL`. Se usa la primera cuyas condiciones se cumplan, así que el orden importa.
- **Una zona:** crear la escena en `scenes/zones/` con `level.gd`, incluir los nodos `Player`, `HUD`, `Clock` y `Tint`, conectar sus salidas y sumarla a `ZONES` en las pruebas.
- **Un enemigo:** extender `Enemy` y redefinir `_walk()`, `_sheet()` y, si hace falta, `_frame()`.
- **Una cinemática:** agregar tomas en `SHOTS`, dentro de `story.gd`, y su función de dibujo en `story_stage.gd`.

## Pruebas

`tests/test_runner.gd` abre las zonas reales y las juega con controles simulados. Las 57 pruebas cubren movimiento, pelea, supervivencia, herramientas, zonas, misiones, sigilo, jefes, guardado, sonido y cinemáticas. Usan un archivo de guardado propio, así que no tocan la partida del jugador.

Al terminar, Godot muestra avisos de recursos sin liberar. Aparecen solo al cerrar las pruebas y no indican una falla.
