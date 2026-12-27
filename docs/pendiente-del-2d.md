# Contenido del 2D que todavía no está en 3D

El juego 2D se retiró el 27 de diciembre de 2026. Estas partes, posteriores al capítulo uno, no llegaron a rehacerse. Los textos están copiados tal cual.

El juego 2D completo sigue en la etiqueta `ultima-version-2d`. Para ver un archivo sin cambiar nada:

```bash
git show ultima-version-2d:game/scripts/story_stage.gd
```

## Río Negro

- Viene después del peaje y lleva al parque. Se cruzaba con el segundo salto del garfio, que en 3D no existe.
- Tenía dos Lapachos, un chico cautivo, comida y dos bebidas.
- Nota: «Diario: Nadie decidió que el río se quedara. Un día dejamos de esperar que se fuera.»

## Parque 2 de Febrero

- Campamento de Los Lapachos. Un portón se abría con la barreta.
- Tenía un refugio, dos Lapachos, un chico cautivo, comida, bebida, Ignacio y el hijo.
- Nota: «Pintada con flores de lapacho: IGNACIO NOS SALVÓ.»

## Ignacio y el hijo

- La pelea con Ignacio ya está hecha y probada en 3D, pero todavía no aparece en ningún barrio.
- Al hijo no se le puede hablar mientras Ignacio siga en pie: «Ignacio sigue en pie». Después, hablarle termina la historia.

## Finales

Las condiciones están en [diseno.md](diseno.md#finales) y se siguen calculando en `game/scripts/endings.gd`. Faltan las cinemáticas.

### Juntos

1. Tu hijo te mira y tarda apenas un segundo en correr.
2. —Sabía que ibas a venir.
3. Vuelven a la peatonal cuando empieza a amanecer.

Cierra con: **JUNTOS**

### El camino de vuelta

1. Tu hijo no se mueve. Lleva una flor de lapacho en el pecho.
2. Entonces llegan los chicos que liberaste, y uno le toma la mano.
3. No dice nada, pero camina con ustedes.

Cierra con: **EL CAMINO DE VUELTA**

### Demasiado tarde

1. Tu hijo te mira como a alguien que no conoce.
2. —Ignacio me cuidó. Vos no viniste.
3. Levanta el garrote del suelo y se va hacia el río.

Cierra con: **DEMASIADO TARDE**
