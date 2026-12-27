# Cambios

## Sin publicar

### Migración a 3D

- **Fase 0 (2026-12-26):** diagnóstico del juego lateral y plan en `docs/MIGRACION_3D.md`. Sin cambios en el código. La etiqueta `antes-de-3d` marca el estado previo.
- **Fase 1 (2026-12-26):** renderizador `Forward+`, personaje 3D provisorio, cámara inclinada, edificios que se transparentan y tres niveles de calidad gráfica.
- **Fase 2 (2026-12-26):** peatonal 3D jugable con pelea, un enemigo, lianas, atajo, necesidades, día y noche, mapa y guardado propio. Se entra desde «Probar la versión 3D» en el menú.
- **Fase 3 (2026-12-26):** personas realistas con movimiento capturado en lugar de los muñecos provisorios, cuatro Lapachos distintos, cámara más cercana y esquive con rodada.
- **Fase 3, elenco (2026-12-26):** creador de personaje con vista previa 3D, Ignacio con su pelea, Tito en la peatonal y modelos para Rosa y Benja.
- **Mouse (2026-12-26):** clic para caminar o pegar, clic derecho para usar y rueda para acercar o alejar la cámara.
- **Fase 4 (2026-12-26):** capítulo uno completo en un solo mapa conectado: peatonal, terrazas, plaza, Domo, edificio inundado, puesto, peaje y puerto. Las seis misiones, el bote, las zonas inundadas, guardias con cono de visión, lanzadores, portaescudos, el recaudador y las cinemáticas del secuestro, el despertar y el cierre del capítulo.
- **Corrección (2026-12-27):** «El recaudador» ya no queda sin empezar si se le llevan a Rosa el filtro y el mapa juntos. Vale para el 2D y el 3D.
- **Fase 5 (2026-12-27):** la ciudad abre en medio segundo y el juego anda más del doble de rápido en pantallas grandes. El juego abre en la versión 3D. Instalables 0.2.0 para Mac y Windows.
- **Retiro del 2D (2026-12-27):** se borraron las escenas, los scripts, los dibujos, las pruebas y los generadores del juego lateral. Sigue completo en la etiqueta `ultima-version-2d`. Lo que todavía no está en 3D quedó anotado en `docs/pendiente-del-2d.md`.

### Descargas

- **2026-12-27:** botones de descarga en el README y publicación automática de los instalables al subir una etiqueta de versión.

## 0.1.0 (2026-12-24)

- Juego lateral en 2D con el capítulo uno: seis misiones, diez zonas, dos jefes, cinemáticas, música original y versiones para Mac y Windows.
