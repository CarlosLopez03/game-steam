# Cambios

Todas las versiones de *Senda de Sombras*, de la más reciente a la más antigua.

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
