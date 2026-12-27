# Avance

Última actualización: 27 de diciembre de 2026.

## Estado actual

- El capítulo uno está completo en 3D y el juego 2D se retiró. El detalle está en [MIGRACION_3D.md](MIGRACION_3D.md).
- Pasan las 107 pruebas automáticas.
- **Sin verificar:** duración, dificultad y diversión con una persona, un gamepad real y Windows.

### Pendiente

1. Jugar el capítulo uno de punta a punta y ajustar duración y dificultad.
2. Sumar menú de pausa y pantalla completa.
3. Probar en una PC con Windows y con un gamepad.
4. Revisar la música.
5. Rehacer el río, el parque y los finales ([pendiente-del-2d.md](pendiente-del-2d.md)), y escribir los capítulos dos a siete.
6. Antes de publicar: firmar y notarizar la versión de Mac, y reemplazar el identificador provisorio `com.example.resistencia`.

---

Lo que sigue es el registro del juego 2D al 24 de diciembre de 2026.

## Hecho

1. **Documento de diseño** con la historia, los personajes, las mecánicas y el mapa.
2. **Prototipo** con movimiento, salto, golpe y parallax.
3. **Supervivencia:** mochila, hambre, sed, cansancio, sueño y paso de los días.
4. **Historia y mundo:** creación del personaje, apertura, zonas, herramientas, cautivos, Ignacio, tres finales y guardado.
5. **Pixel art original** en todo el juego.
6. **Versiones para Mac y Windows.**
7. **Música y efectos originales.**
8. **Cinemáticas animadas** en lugar de ilustraciones.
9. **Capítulo uno:** seis misiones, diálogos, cuatro zonas nuevas, tres enemigos nuevos, el recaudador y el banco de trabajo.
10. **Movimiento humano realista:** cuerpos y animaciones rehechos por completo.

## Verificado

- Las 57 pruebas automáticas pasan en Godot 4.7.2.
- La versión de Mac abre y cierra sin errores.
- Un robot de prueba baja por el filtro en 28 s, escapa de la inundación en otros 28 s y sube las terrazas en 29 s.
- Las zonas nuevas y las cinemáticas se revisaron en capturas.

## Sin verificar

- **Duración:** nadie jugó el capítulo de punta a punta. La estimación es de 25 a 40 minutos, menos que la hora buscada.
- **Dificultad y diversión:** solo las probó un robot.
- **Windows:** el archivo se genera, pero nunca se abrió en una PC.
- **Sonido:** nadie lo revisó de oído.

## Decisiones

| Decisión | Motivo |
|---|---|
| 2D y no 3D | Suele ser más rápido y barato de producir |
| Godot | Exporta a Mac y Windows |
| Arte y sonido generados por código | Son originales y se pueden rehacer completos |
| Capítulo uno antes que los demás | Medir duración y diversión antes de multiplicar el trabajo |
| Final bueno hasta el día 8 y 5 chicos liberados | Antes eran el día 4 y 3 chicos; se amplió porque el juego es más largo |
| Instalables fuera de Git | Pesan unos 180 MB y se regeneran |

## Supuestos a confirmar

- El título «Resistencia».
- Los límites de los finales.
- El garfio y la barreta como herramientas.
- La lectura de «una semana» como siete capítulos de una hora.
