# Resistencia

Videojuego de exploración, pelea y supervivencia, hecho en Godot para Mac y Windows. Transcurre en una Resistencia (Chaco, Argentina) futura, inundada y tomada por la selva. Una madre o un padre busca a su hijo, secuestrado por Los Lapachos, una tribu esclavista liderada por Ignacio.

![El capítulo uno](docs/capturas/capitulo-uno-3d.jpg)

## Descargar y jugar

[![Descargar para Windows](docs/botones/windows.svg)](https://github.com/facundouferer/Resistencia/releases/latest/download/Resistencia-windows.exe) [![Descargar para Mac](docs/botones/mac.svg)](https://github.com/facundouferer/Resistencia/releases/latest/download/Resistencia-mac.zip)

- **Windows:** abrir el archivo descargado con doble clic. No hay que instalar nada. La primera vez puede aparecer «Windows protegió su PC», porque el juego no está firmado: tocar «Más información» y después «Ejecutar de todas formas».
- **Mac:** descomprimir el archivo y abrir `Resistencia.app`. Si macOS lo bloquea: Ajustes del Sistema → Privacidad y seguridad → «Abrir igualmente».

Los botones bajan siempre la última versión. Las anteriores están en [Releases](https://github.com/facundouferer/Resistencia/releases).

## Estado

El capítulo uno se puede jugar entero, con seis misiones. Falta que una persona lo juegue de punta a punta para medir la duración y la dificultad. El detalle está en [avance.md](docs/avance.md).

Empezó como un juego lateral en 2D y pasó a 3D. La versión 2D se retiró el 27 de diciembre de 2026 y sigue completa en la etiqueta `ultima-version-2d`. La historia del cambio está en [MIGRACION_3D.md](docs/MIGRACION_3D.md).

## Documentación

| Documento | Contenido |
|---|---|
| [Diseño](docs/diseno.md) | Historia, mundo, personajes, finales y decisiones abiertas |
| [Guía del juego](docs/guia-del-juego.md) | Controles, reglas, zonas, misiones, enemigos y mejoras, con sus valores |
| [Arquitectura](docs/arquitectura.md) | Cómo está organizado el código y cómo agregar contenido |
| [Arte y sonido](docs/arte-y-sonido.md) | Cómo se hacen las personas, los materiales y la música |
| [Migración a 3D](docs/MIGRACION_3D.md) | Diagnóstico, arquitectura propuesta, fases y preguntas |
| [Pendiente del 2D](docs/pendiente-del-2d.md) | Río, parque y finales, que todavía no están en 3D |
| [Assets](docs/ASSETS.md) | Origen y licencia de los recursos externos |
| [Avance](docs/avance.md) | Qué se hizo, qué se probó, decisiones y pendientes |
| [Cambios](CHANGELOG.md) | Historial de versiones |
| [Registro de tareas](odd/tasks/resistencia-game.md) | Pedidos textuales, tareas y evidencias (en inglés) |

## Requisitos

- Godot 4.7.2, y sus plantillas de exportación para generar los instalables.
- Python 3, solo para regenerar los sonidos o las manchas de los materiales. No usa bibliotecas externas.
- Blender 5, solo para regenerar las personas.

Los comandos siguientes se ejecutan desde la raíz del repositorio. En Mac, `godot` suele ser `/Applications/Godot.app/Contents/MacOS/Godot`.

## Abrir el juego

En una copia recién clonada, primero hay que importar los recursos. La primera vez tarda unos 4 minutos:

```bash
godot --headless --path game --import
```

```bash
godot --path game
```

## Probar

```bash
godot --headless --fixed-fps 60 --path game res://tests/test_3d.tscn
godot --headless --fixed-fps 60 --path game res://tests/test_chapter.tscn
godot --headless --fixed-fps 60 --path game res://tests/test_story_3d.tscn
```

Para ir más rápido, en `test_chapter` se pueden correr tres partes a la vez agregando al final `-- 1/3`, `-- 2/3` y `-- 3/3`.

Si se corren dos copias del proyecto a la vez, cada una necesita su propia carpeta `HOME`: comparten los archivos de prueba.

Para medir el rendimiento de cada barrio (abre una ventana):

```bash
godot --path game --disable-vsync res://tests/measure_3d.tscn -- levels=1 size=1920x1080
```

## Publicar una versión

GitHub arma y publica los instalables al subir una etiqueta con el número de versión:

```bash
git tag v0.3.0
git push origin v0.3.0
```

Antes de publicar corre las pruebas y abre el juego en un Windows y un Mac de GitHub, sin mostrar imagen. Si algo falla, no publica nada. El avance se ve en [Actions](https://github.com/facundouferer/Resistencia/actions).

## Generar los instalables en esta computadora

```bash
mkdir -p game/export/macos game/export/windows
```

```bash
godot --headless --path game --export-release macOS export/macos/Resistencia.zip
```

```bash
godot --headless --path game --export-release Windows export/windows/Resistencia.exe
```

Los instalables no se guardan en Git: pesan mucho y se regeneran con estos comandos.
