# Assets

Registro de modelos, animaciones, texturas y sonidos externos. Nada se suma sin anotar acá su origen, autor y licencia.

## En uso en la versión 3D

Ninguno externo. Los edificios, plantas, personajes y materiales se generan con código en `game/3d/`.

## Propuestos

Todavía no se descargó ninguno. Las licencias se consultaron en resultados de búsqueda el 2026-12-26; antes de sumar cada pack hay que confirmarla en su página y en el archivo descargado.

| Pack | Para qué | Precio | Licencia |
|---|---|---|---|
| [Stylized Nature MegaKit](https://quaternius.itch.io/stylized-nature-megakit), de Quaternius | Árboles, plantas, pasto y rocas | Gratis; versiones ampliadas desde USD 9,99 | CC0 |
| [City Kit (Commercial)](https://kenney.nl/assets/city-kit-commercial), de Kenney | Edificios del fondo | Gratis | CC0 |
| [Survival Kit](https://www.kenney.nl/assets/survival-kit), de Kenney | Objetos, herramientas y refugio | Gratis | CC0 |

CC0 permite guardarlos en el repositorio público.

## Animaciones de Mixamo (Fase 3)

Las descarga Facundo desde [mixamo.com](https://www.mixamo.com). Se pueden usar en juegos sin pagar, según las [preguntas frecuentes de Adobe](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html), pero los archivos originales no se redistribuyen. Por eso la carpeta `game/assets/mixamo/` queda fuera de Git.

**Personaje base:** `X Bot`, en `FBX Binary (.fbx)` y `T-pose`. Guardarlo como `base.fbx`.

**Animaciones:** con `X Bot` elegido, en `FBX Binary (.fbx)`, `Without Skin`, 30 cuadros por segundo y `Keyframe Reduction: none`. Los nombres se escribieron de memoria: si uno no aparece, sirve la animación más parecida.

| Buscar en Mixamo | `In Place` | Guardar como |
|---|---|---|
| Idle | — | `idle.fbx` |
| Walking | Sí | `walk.fbx` |
| Running | Sí | `run.fbx` |
| Crouch Idle | — | `crouch.fbx` |
| Crouched Walking | Sí | `crouch_walk.fbx` |
| Punching | — | `punch.fbx` |
| Standing Melee Attack Horizontal | — | `slash.fbx` |
| Standing Melee Attack Downward | — | `strike.fbx` |
| Hit Reaction | — | `hurt.fbx` |
| Falling Back Death | — | `down.fbx` |
| Sprinting Forward Roll | Sí | `dodge.fbx` |
| Picking Up | — | `pick.fbx` |
