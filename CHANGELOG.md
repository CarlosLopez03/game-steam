# Cambios

Todas las versiones de *Senda de Sombras*, de la más reciente a la más antigua.

## [0.3.0] – Botín y equipo – 2026-12-17

### Añadido
- Sistema de guardado (`scripts/save/save_system.gd`, autoload `Save`): archivo JSON con número de versión, escritura segura con copia de seguridad, recuperación de archivos dañados, migraciones entre versiones y protección de datos de versiones más nuevas.
- Se guardan el ajuste de sonido (tecla `M`) y tus estadísticas: incursiones, victorias, mejor piso, enemigos derrotados y dónde caes. Se ven en el título; al terminar una incursión se avisa si es un nuevo récord.
- El título muestra la versión del juego.
- **Objetos de equipo con rareza** (común, raro, épico, legendario) en 3 ranuras: arma, armadura y accesorio. Cuanto más raro, más bonos y más fuertes (daño, vida máxima, crítico, esquiva, chakra máximo o chakra por turno). Los legendarios son piezas únicas con nombre propio.
- Botín: al ganar un combate puede caer un objeto (25%; los élites siempre dan uno raro o mejor). En los pisos profundos sale mejor botín.
- Pantalla de botín: el objeto nuevo junto al que llevas, para equiparlo (sustituye al anterior) o dejarlo.
- La tienda vende un objeto de equipo; se equipa al comprarlo.
- Eventos con objetos: *Forjar con el metal viejo* (forja, un arma rara o mejor) y la bolsa del ninja herido (un accesorio).
- Al vencer a Kurogane consigues un legendario como trofeo; se guarda en tu colección y el título muestra cuántos tienes.
- El mapa muestra tu equipo en el panel izquierdo (pasa el ratón para ver los bonos).
- **Bolsa** con 6 huecos y pantalla **Equipo y bolsa** (botón en el mapa o tecla `E`): ves tus 3 ranuras, tus estadísticas totales y la bolsa; puedes equipar desde la bolsa (se intercambian), guardar lo equipado o tirar objetos (con confirmación).
- **Efectos de equipo** que se combinan con los jutsus (línea dorada ◆ en la tarjeta): +daño a un elemento, a los ataques cuerpo a cuerpo o a los que golpean a todos, +daño a enemigos quemados o sangrando, más acumulación o más daño de quemadura/sangrado, críticos que dejan Marca de sombra, vida o chakra al derrotar a un enemigo, Guardia al empezar, curaciones mejores, Meditar más fuerte, chakra al usar un elemento y primer jutsu gratis. Los épicos y legendarios siempre llevan uno; los raros, a veces (40%).
- **Etiquetas de sinergia** (Fuego, Área, Quemadura, Sangrado, Cuerpo a cuerpo, Marca, Remate, Chakra, Guardia, Curación…) en jutsus y objetos: en recompensas, tienda, botín y equipo. Las que combinan con lo que ya tienes salen rellenas con ✦, y la tarjeta dice «Combina con: …». En el combate y en el mapa, ✦ marca los jutsus y objetos que se combinan.
- **Comparativa rápida**: en el botín, la tienda y la bolsa, cada bono lleva una flecha verde ▲ o roja ▼ con la diferencia frente a lo que llevas equipado (= si es igual). Los bonos que perderías salen en rojo, y también el efecto especial que perderías («▼ Pierdes: …»).
- **Pausa** con `Esc` o `P` en el mapa y en el combate: detiene el juego y resume tu build (jutsus con sus etiquetas, equipo con bonos y efectos, tus estadísticas y las **sinergias activas**: qué objeto combina con qué jutsus). Desde ahí puedes activar o quitar el sonido y abandonar la incursión (pide confirmación y cuenta como derrota).
- **Textos preparados para traducir**: todos los textos del juego (pantallas, registro del combate, intenciones de los enemigos, eventos, tienda, objetos) pasan por la traducción. `tests/i18n_extract.gd` genera la plantilla `locale/messages.pot` (425 textos) y avisa de textos sin marcar; `--lang=prueba` muestra el juego con cada texto traducible entre ‹ › para revisarlo. Todavía no hay otros idiomas.
- **Exportación para Windows** (`export_presets.cfg`, perfil «Windows»): un solo `.exe` de unos 100 MB en `builds/windows/`. Probado fuera del editor: fuentes, guardado, idioma de prueba e incursiones completas en automático.
- **Prueba de estrés** (`tests/stress_check.gd`): miles de combates, eventos, compras y cambios de equipo al azar comprobando reglas que siempre deben cumplirse (vida, chakra, estados, bolsa, estadísticas, textos). Unos 1,9 millones de comprobaciones en 11 s.
- **`BUGS.md`**: lista de fallos encontrados al probar, con plantilla, niveles de gravedad (grave, media, leve) y los fallos abiertos y corregidos de esta versión.
- **Contador de rendimiento** con `F3` (o `--fps`): imágenes por segundo, memoria de vídeo y nodos.
- En el botín, nueva opción *Guardar en la bolsa*. Al equipar un objeto nuevo (botín o tienda), el que llevabas pasa a la bolsa; solo se pierde si la bolsa está llena, y se avisa antes.

### Corregido
- *Equipo y bolsa* rediseñada para que quepa entera sin desplazarse: a la izquierda tus 3 ranuras y tus estadísticas, en el centro el detalle del objeto elegido (con la comparativa y sus botones) y a la derecha la bolsa en filas compactas con un resumen ▲▼ frente a lo que llevas.
- El texto de ayuda del título decía «7 pisos».
- Poner y quitar un objeto con vida máxima (desde la bolsa) curaba gratis cada vez. Ahora la vida baja al quitarlo lo mismo que subió al ponerlo.
- El mapa decía «Piso 0 / 9» al empezar; ahora indica «Pisos superados». La pausa muestra «Piso N» en combate y «Pisos superados» en el mapa.
- Al abandonar desde la pausa, la pantalla final dice «Abandonaste en el piso N» en vez de «Has caído».
- En la tienda, un objeto épico o legendario con efecto alargaba la tarjeta y los botones de compra quedaban fuera de la pantalla. La tarjeta de equipo es ahora más ancha y *Seguir el camino* está junto al título *Equipo y servicios*.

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
