# Resistencia

Videojuego en Godot 4.7.2 para Mac y Windows. Está en migración de 2D lateral a 3D.

## Antes de trabajar

- Leer `docs/MIGRACION_3D.md`: tiene el estado, las decisiones, el orden y las preguntas abiertas.
- El trabajo va por fases y se avanza de corrido, sin pedir aprobación entre una y otra (pedido de Facundo del 2026-12-26). Ante una duda de diseño, seguir la recomendación de ese documento y anotar la decisión.
- Frenar solo para borrar algo del 2D, subir a GitHub, comprar, o definir historia que no esté escrita. Las descargas gratuitas con licencia verificada están aprobadas (pedido de Facundo del 2026-12-26).
- Los personajes tienen que parecer personas reales. El escenario puede seguir estilizado.
- Verificar que no haya cambios sin guardar. La carpeta `.atl/` la generan herramientas externas y no se incluye en los commits.

## Reglas

- Trabajar en `main`, con commits chicos y mensajes en español con prefijo convencional (`feat:`, `fix:`, `docs:`).
- No subir nada a GitHub sin pedido: el repositorio es público. No reescribir el historial.
- No borrar escenas, scripts ni arte 2D hasta que Facundo apruebe el reemplazo. La etiqueta `antes-de-3d` marca el estado previo.
- No inventar misiones ni diálogos. Si un pedido contradice el juego, avisar.
- No sumar un asset sin verificar su licencia y registrarlo en `docs/ASSETS.md`. Los que no se puedan redistribuir quedan fuera de Git.
- No decir que algo funciona sin haberlo ejecutado.
- No revisar ni cambiar la música por ahora.

## Convenciones

- Código y comentarios en inglés. Textos del jugador y documentación en español.
- El mundo informa eventos con `Missions.report()`. No conoce las misiones.
- El progreso está en `GameState.data` y se guarda como JSON en `user://save.json`. Es la partida real de Facundo: las pruebas usan otro archivo.
- Los objetos de la mochila se guardan por número: agregar los nuevos al final de `Backpack.Item`.
- `scripts/clips.gd` se genera con `tools/characters.py` y no se edita a mano.

### Versión 3D

- Está en `game/3d/`: `player`, `enemies`, `world`, `visuals` y `data`. La lógica compartida con el 2D sigue en `game/scripts/`.
- Escala: 1 metro son 50 píxeles del 2D. La cámara mira desde +Z hacia −Z.
- El mapa es `world/city.tscn`: `city.gd` une personaje, reloj, luz, pantalla, misiones y guardado, y contiene todos los barrios.
- Cada barrio es una escena con `district.gd`, su `id`, su `area` y un `Start`. Uno nuevo se suma a `city.tscn` sin superponer su `area`.
- Las paredes y pisos sueltos son `Piece`, las escaleras `Ramp` y los adornos `Prop`. El agua (`Water`) se cruza solo con el bote.
- Las cinemáticas están en `3d/story_3d.gd` y se piden con `Save3D.tell_story()`.
- Los bloqueos son recursos `GateData` en `game/3d/data/`.
- Lo que se usa con E hereda de `UsePoint`. Lo que tapa al personaje hereda de `Fadeable`.
- El nombre del nodo identifica al objeto en la partida (`street/Machete`): no renombrar nodos ya publicados.
- Los jefes heredan de `Boss3D` y los sobrevivientes son `SurvivorPoint`. Los diálogos salen de `conversations.gd`.
- `Person` es el cuerpo de todos: modelos y movimientos de `game/3d/people/`, que se generan con `tools/people.py` y no se editan a mano (ver `docs/ASSETS.md`).
- Las texturas nuevas se importan comprimidas y a 1024 píxeles (`importer_defaults` en `project.godot`). No activar `shader_baker` al exportar.
- En los `.tscn`, los colores se escriben `Color(r, g, b, a)`; la forma hexadecimal no carga.

La organización del código actual está en `docs/arquitectura.md`.

## Comandos

Se ejecutan desde la raíz. En esta Mac, Godot está en `/Applications/Godot.app/Contents/MacOS/Godot`.

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --import
```

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 --path game res://tests/test_runner.tscn
```

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 --path game res://tests/test_3d.tscn
```

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 --path game res://tests/test_chapter.tscn
```

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 --path game res://tests/test_story_3d.tscn
```

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path game
```

Medir el rendimiento:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path game --disable-vsync res://tests/measure_3d.tscn -- levels=1 size=1920x1080
```

Los comandos para exportar están en `README.md`.
