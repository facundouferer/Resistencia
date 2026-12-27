# Arte y sonido

| Generador | Produce |
|---|---|
| `tools/people.py` | Personas y movimientos, en `game/3d/people/`. Necesita Blender 5 y las descargas de [ASSETS.md](ASSETS.md) |
| `tools/noise.py` | Manchas de paredes y pisos, `game/3d/visuals/noise.png` |
| `tools/audio.py` | Música, ambiente y efectos |

Los resultados están guardados en el repositorio, así que solo hace falta regenerarlos al cambiar algo. Después hay que importar los cambios:

```bash
godot --headless --path game --import
```

## Estilo

Las personas buscan parecer reales. El escenario es más simple: formas básicas con materiales desgastados, plantas y luz cuidada.

## Personas

- Modelos de Microsoft Rocketbox y movimientos capturados de personas reales. El origen y las licencias están en [ASSETS.md](ASSETS.md).
- La animación avanza según la distancia recorrida, no según el tiempo, para que los pies no patinen.
- La ropa, la piel y el pelo cambian de color, no de forma.
- Las fotos de los modelos se limitan a 1024 píxeles al importar.

## Cinemáticas

Se actúan con los mismos modelos y con cámara en movimiento. Hay dos: la apertura (secuestro y despertar) y el cierre del capítulo uno. Las de los tres finales están [pendientes](pendiente-del-2d.md).

## Música y efectos

Hay siete temas (título, ciudad, selva, campamento, jefe, historia y final), un ambiente y 25 efectos. Son archivos WAV sintetizados desde cero. La música incluye acordeón y ritmo de chamamé.

La música se verificó con mediciones, pero su revisión de oído quedó postergada por pedido de Facundo.
