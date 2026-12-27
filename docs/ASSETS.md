# Assets

Registro de modelos, animaciones, texturas y sonidos externos. Nada se suma sin anotar acá su origen, autor y licencia.

## En uso en la versión 3D

Los edificios, las plantas y los materiales se generan con código en `game/3d/`. Los personajes son externos y están en `game/3d/people/`, con el texto de cada licencia.

| Origen | Qué se usa | Autor | Licencia | Descarga |
|---|---|---|---|---|
| [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox) | Modelos `Female_Adult_08`, `Male_Adult_04`, `05`, `06`, `18` y `20`, `Business_Female_02`, `Business_Male_04`, `Female_Child_01`, `Delivery_Male_01`, `Male_Child_01` y `02`. Movimientos de estar quieto, caminar, correr y agacharse | Microsoft | MIT: se puede redistribuir con su aviso | 2026-12-26 |
| [Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) | Golpes, machetazo, golpe recibido, caída, rodada, juntar y usar | Quaternius | CC0 | 2026-12-26 |

- La biblioteca de Quaternius se bajó de una [copia en GitHub](https://github.com/NafisRayan/Animate-Rigged-Humanoid-No-Blender) que incluye su licencia, no de la página del autor.
- `Ignacio.glb` combina tres modelos de Rocketbox: cuerpo y cara de `Sports_Male_01`, pantalón y botas de `Wood_Male_01` y barba de `Male_Adult_05`, teñida de rojo.
- En el repositorio de Rocketbox hay una [consulta sin respuesta](https://github.com/microsoft/Microsoft-Rocketbox/issues/24) sobre si la licencia MIT alcanza a las animaciones. Es la única licencia publicada allí.

### Convertir personajes

`tools/people.py` pasa los originales a un esqueleto común con Blender 5.3. Los originales no se guardan en el repositorio.

```bash
blender -b --factory-startup -P tools/people.py -- person <carpeta del modelo> game/3d/people/<nombre>.glb
blender -b --factory-startup -P tools/people.py -- ignacio <Sports_Male_01> <Wood_Male_01> <Male_Adult_05> game/3d/people/Ignacio.glb
```

```bash
blender -b --factory-startup -P tools/people.py -- motion <f|m> <carpeta del modelo> <carpeta de animaciones> <UAL1.glb> game/3d/people/motion_<f|m>.glb
```

## Propuestos

Ninguno de estos se descargó. Las licencias se consultaron en resultados de búsqueda el 2026-12-26; antes de sumar cada pack hay que confirmarla en su página y en el archivo descargado.

| Pack | Para qué | Precio | Licencia |
|---|---|---|---|
| [Stylized Nature MegaKit](https://quaternius.itch.io/stylized-nature-megakit), de Quaternius | Árboles, plantas, pasto y rocas | Gratis; versiones ampliadas desde USD 9,99 | CC0 |
| [City Kit (Commercial)](https://kenney.nl/assets/city-kit-commercial), de Kenney | Edificios del fondo | Gratis | CC0 |
| [Survival Kit](https://www.kenney.nl/assets/survival-kit), de Kenney | Objetos, herramientas y refugio | Gratis | CC0 |

CC0 permite guardarlos en el repositorio público.
