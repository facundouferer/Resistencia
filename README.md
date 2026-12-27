# Resistencia

Videojuego de exploración, pelea y supervivencia, hecho en Godot para Mac y Windows. Transcurre en una Resistencia (Chaco, Argentina) futura, inundada y tomada por la selva. Una madre o un padre busca a su hijo, secuestrado por Los Lapachos, una tribu esclavista liderada por Ignacio.

![La peatonal](docs/media/peatonal.png)

[Video corto del movimiento](docs/media/movimiento.mp4)

## Estado

El capítulo uno se puede jugar entero, con seis misiones. Falta que una persona lo juegue de punta a punta para medir la duración y la dificultad. El detalle está en [avance.md](docs/avance.md).

El juego está en migración a 3D y abre en esa versión, con el capítulo uno completo. Desde el menú, «Volver al juego 2D» lleva a la versión anterior. El plan y el estado están en [MIGRACION_3D.md](docs/MIGRACION_3D.md).

## Documentación

| Documento | Contenido |
|---|---|
| [Diseño](docs/diseno.md) | Historia, mundo, personajes, finales y decisiones abiertas |
| [Guía del juego](docs/guia-del-juego.md) | Controles, reglas, zonas, misiones, enemigos y mejoras, con sus valores |
| [Arquitectura](docs/arquitectura.md) | Cómo está organizado el código y cómo agregar contenido |
| [Arte y sonido](docs/arte-y-sonido.md) | Cómo se generan los dibujos, el movimiento humano y la música |
| [Migración a 3D](docs/MIGRACION_3D.md) | Diagnóstico, arquitectura propuesta, fases y preguntas |
| [Assets](docs/ASSETS.md) | Origen y licencia de los recursos externos |
| [Avance](docs/avance.md) | Qué se hizo, qué se probó, decisiones y pendientes |
| [Cambios](CHANGELOG.md) | Historial de versiones |
| [Registro de tareas](odd/tasks/resistencia-game.md) | Pedidos textuales, tareas y evidencias (en inglés) |

## Requisitos

- Godot 4.7.2, y sus plantillas de exportación para generar los instalables.
- Python 3, solo para regenerar dibujos o sonidos. No usa bibliotecas externas.

Los comandos siguientes se ejecutan desde la raíz del repositorio. En Mac, `godot` suele ser `/Applications/Godot.app/Contents/MacOS/Godot`.

## Abrir el juego

En una copia recién clonada, primero hay que importar los recursos. La primera vez tarda unos 4 minutos:

```bash
godot --headless --path game --import
```

```bash
godot --path game
```

Para entrar directo a la versión 2D:

```bash
godot --path game res://scenes/title.tscn
```

## Probar

```bash
godot --headless --fixed-fps 60 --path game res://tests/test_runner.tscn
```

```bash
godot --headless --fixed-fps 60 --path game res://tests/test_3d.tscn
godot --headless --fixed-fps 60 --path game res://tests/test_chapter.tscn
godot --headless --fixed-fps 60 --path game res://tests/test_story_3d.tscn
```

Para ir más rápido, en el primer comando se pueden correr tres partes a la vez agregando al final `-- 1/3`, `-- 2/3` y `-- 3/3`.

Si se corren dos copias del proyecto a la vez, cada una necesita su propia carpeta `HOME`: comparten los archivos de prueba.

Para medir el rendimiento de cada barrio (abre una ventana):

```bash
godot --path game --disable-vsync res://tests/measure_3d.tscn -- levels=1 size=1920x1080
```

## Generar los instalables

```bash
mkdir -p game/export/macos game/export/windows
```

```bash
godot --headless --path game --export-release macOS export/macos/Resistencia.zip
```

```bash
godot --headless --path game --export-release Windows export/windows/Resistencia.exe
```

Los instalables no se guardan en Git: pesan mucho y se regeneran con estos comandos. La versión de Mac no está notarizada, así que macOS puede bloquearla la primera vez; se habilita en Ajustes del Sistema → Privacidad y seguridad → «Abrir igualmente».
