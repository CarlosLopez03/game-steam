# Cambios

Todas las versiones de *Senda de Sombras*, de la más reciente a la más antigua.

## [0.2.0] – Mapa y decisiones – 2026-12-16

Cada incursión es distinta: eliges tu camino por un mapa con combates, eventos, tiendas y santuarios.

### Añadido
- Mapa de caminos generado al azar, dibujado como un pergamino ninja: 8 filas y el jefe, con rutas que se ramifican sin cruzarse.
- Tipos de nodo: combate, élite (desde el piso 4), santuario y jefe. Siempre hay un santuario antes del jefe.
- Santuario: descansar (+35% de vida) o entrenar un jutsu que ya tienes.
- Los combates se eligen según la profundidad (fácil, medio, difícil).
- Eventos (nodo «?» del mapa): 8 situaciones con 2 o 3 decisiones cada una, con ilustración propia. Los riesgos se muestran antes de elegir. Pueden curar, herir, subir vida máxima, daño, crítico o esquiva, enseñar o mejorar jutsus, o terminar en combate. No se repiten en la misma incursión.
- Moneda **ryō**: se gana al vencer combates (más en élites) y en algunos eventos; un evento permite gastarla.
- **Tienda** (nodo con moneda en el mapa, al menos una por mapa): 3 pergaminos de jutsu, entrenamiento a elección, remedio (+30% de vida) y olvidar un jutsu (Kunai y Meditar no se pueden olvidar). La recompensa de combate muestra los ryō ganados.

### Cambiado
- La incursión pasa de 7 pisos fijos a 9 pisos en el mapa.
- Tras ganar, la opción de descansar se sustituye por «Seguir sin pergamino» (descansar está en los santuarios).
- La curación tras cada victoria baja del 25% al 20%.
- Ajuste de dificultad para el mapa de 9 pisos:
  - Los enemigos comunes crecen menos por piso (+3,5% de vida y +2% de daño, antes +5% y +3%).
  - Más grupos de 2 enemigos en los pisos medios y altos.
  - El élite crece con el piso a partir del 4.
  - Kurogane: 170 de vida (antes 220), *Aplastar* 12 y *Golpe del Oni* 28. Entra en furia al 40% de vida con +20% de daño (antes 50% y +30%), e invoca como mucho un lobo a la vez.

### Corregido
- En el mapa podía faltar la línea entre dos nodos conectados cuando quedaban muy juntos.

## [0.1.0] – Prototipo de combate – 2026-12-16

Primer prototipo jugable: una incursión completa de principio a fin.

### Juego
- Incursión de 7 pisos: 3 combates, un élite, 2 combates y un jefe.
- Combate por turnos con chakra, recargas, críticos y esquivas.
- Intenciones visibles: cada enemigo muestra su próxima acción.
- 7 estados: quemadura, sangrado, aturdido, marca de sombra, debilitado, guardia y chakra sellado.
- 16 jutsus de 6 elementos (fuego, viento, rayo, tierra, agua, sombra) con sinergias entre ellos.
- 6 enemigos: bandido rōnin, ninja renegado, monje del sello, lobo sombrío, el élite *Samurái de hierro* y el jefe *Kurogane, el Oni* (invoca, carga golpes y entra en furia).
- Recompensa tras cada victoria: jutsu nuevo, mejora (hasta Nv 3) o descanso.
- Pantallas de título, combate, recompensa y final con estadísticas.

### Arte y sonido
- Personajes dibujados por código con contorno de tinta, sombreado y animación de reposo.
- Poses de ataque, sello de manos y golpe recibido.
- Escenario nocturno con luna, pagoda y pétalos de sakura.
- 34 efectos de sonido sintetizados (golpes según el arma, un sonido por elemento, estados, turnos, victoria y derrota). Tecla `M` para silenciar.

### Herramientas
- Simulación de 300 incursiones para medir el equilibrio (`tests/sim_combat.gd`).
- Modo automático y capturas desde la línea de comandos.
- Galería de personajes (`tests/gallery.gd`) y revisión de sonidos (`tests/sfx_check.gd`).

### Pendiente
- Ajustar la dificultad con partidas reales: la IA de prueba gana alrededor del 2 % de las incursiones.
