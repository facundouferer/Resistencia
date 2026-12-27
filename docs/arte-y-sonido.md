# Arte y sonido

Todo es original y se genera con Python, sin bibliotecas externas. Los resultados están guardados en el repositorio, así que solo hace falta regenerarlos al cambiar algo.

| Generador | Produce |
|---|---|
| `tools/characters.py` | Personajes, y el archivo `game/scripts/clips.gd` |
| `tools/scenery.py` | Fondos, pisos, objetos y efectos visuales |
| `tools/audio.py` | Música, ambiente y efectos |
| `tools/noise.py` | Manchas de paredes y pisos del 3D, `game/3d/visuals/noise.png` |
| `tools/pixel.py` | Base común: volúmenes con sombra, contornos y PNG |
| `tools/motion.py` | Base común: movimiento humano |

Sin argumentos generan todo; con nombres, solo esas piezas:

```bash
python3 tools/characters.py woman guard
```

Después hay que importar los cambios:

```bash
godot --headless --path game --import
```

## Estilo

Pixel art con volumen, contorno oscuro y mucha animación, inspirado en Metal Slug. El escenario se dibuja a 2 píxeles de pantalla por píxel de arte. Las personas usan 1 a 1, el doble de detalle.

## Movimiento de las personas

El pedido fue que el movimiento fuera extremadamente real y nada caricaturesco.

- **Proporciones:** un adulto mide 88 píxeles, con largos de huesos y cabeza de una persona real.
- **Marcha:** caminar, trotar y correr usan curvas de ángulos de cadera, rodilla y tobillo, con 16 cuadros por ciclo.
- **Pies plantados:** la pierna de apoyo se corrige para que el pie quede fijo. El desvío horizontal medido es de 1 píxel como máximo, y casi siempre 0.
- **Velocidad:** el ciclo avanza según la distancia recorrida, no según el tiempo (`gait.gd`). Por eso los pies no patinan a ninguna velocidad.
- **Peso:** hay cuadros propios para frenar, caer de un salto, girar, recibir un golpe y desplomarse. Los golpes adelantan el cuerpo sobre los pies.

| Marcha | Velocidad aproximada (px/s) | Avance por ciclo (px) |
|---|---|---|
| Caminar | Hasta 112 | 68 |
| Trotar | 112 a 205 | 97 |
| Correr | Más de 205 | 146 |

Las hojas de personajes tienen 12 columnas de cuadros de 192 × 160 píxeles (264 × 220 los jefes). Los cuerpos del protagonista y del hijo se separan en capas para cambiar los colores sin redibujar.

## Cinemáticas

Son animaciones dibujadas por el motor, con cámara, no imágenes fijas. Hay cinco secuencias: apertura, cierre del capítulo uno y tres finales.

## Música y efectos

Hay siete temas (título, ciudad, selva, campamento, jefe, historia y final), un ambiente y 25 efectos. Son archivos WAV sintetizados desde cero. La música incluye acordeón y ritmo de chamamé.

La música se verificó con mediciones, pero su revisión de oído quedó postergada por pedido de Facundo.
