# Cambios

Todas las versiones de *Senda de Sombras*, de la más reciente a la más antigua.

## [0.4.0] – La aldea – 2026-12-18

### Añadido
- **Recursos de la aldea** que se conservan entre incursiones: **acero** (para la herrería) y **tinta** (para la academia). Se ganan al terminar la incursión según lo conseguido: pisos superados, enemigos, élites, eventos y Kurogane (tabla en `scripts/data/village_db.gd`). Si caes o abandonas conservas la mitad, redondeando a tu favor. La pantalla final muestra el desglose y la pantalla de título lo que tienes en la aldea. Se guardan en el perfil (`village.resources`); los perfiles de la 0.3 se completan solos con 0.
- **La aldea** (botón «Aldea» en el título y «Ir a la aldea» en la pantalla final) con la **herrería**: empiezas cada incursión con tres piezas propias (Tantō, Chaleco y Amuleto de la herrería) que se mejoran con acero del nivel 1 al 5 (30, 60, 110 y 180 de acero). Suben sus estadísticas y pasan de común a raro (nivel 3), ganan su efecto especial (nivel 4) y llegan a épico (nivel 5). Durante la incursión son objetos normales; en la siguiente vuelves a empezar con ellas. Tabla en `scripts/data/village_db.gd`.
- **Sala de trofeos** (pestaña en la aldea): los 6 legendarios de Kurogane se exponen y los que faltan salen como «sin descubrir». Kurogane ahora solo suelta trofeos que aún no tienes; con los 6, suelta uno repetido y da +25 de acero y de tinta. Puedes llevar un trofeo al empezar la incursión: va a su ranura con la mitad de estadísticas y el efecto entero (la pieza de la herrería pasa a la bolsa). A cambio, la incursión es más difícil: enemigos con +15% de vida y de daño y más élites en el mapa (de unos 2 a unos 2,6). Se avisa en la sala y en el título, y se recuerda en el mapa y en la pausa.

- **Academia** (pestaña en la aldea): 6 jutsus nuevos, uno por elemento, que empiezan bloqueados y se desbloquean con tinta (40 el primero y 15 más cada siguiente: 465 en total). Una vez desbloqueados pueden salir en recompensas, tienda y eventos: Llama devoradora (fuego, cura al acertar), Danza de cuchillas (viento, sangrado en área), Rayo conductor (rayo, doble daño a un Debilitado), Estacas de piedra (tierra, 3 de Sangrado), Torrente (agua, debilita a todos) y Sello maldito (sombra, marca y debilita). Nueva etiqueta de sinergia «Debilitar».
- **La aldea se ve y evoluciona** (`scripts/ui/village_view.gd`): panorama dibujado arriba de la pantalla de la aldea con la herrería, la sala de trofeos y la academia; al pulsar un edificio se abre su pestaña. Cada edificio cambia con su progreso: la herrería gana chimenea, humo y fuego en la puerta, armero, estandarte y adornos dorados según los niveles subidos; la sala muestra en sus pedestales los trofeos que tienes (el que llevas deja el pedestal vacío), un segundo piso y faroles con 3, y dorados con los 6; la academia cuelga un pergamino del color de cada jutsu aprendido, enciende faroles, planta un cerezo con 3 y levanta un torii con los 6. Un NPC por edificio en cuanto tiene progreso: herrero, guardián samurái y maestra de la academia.
- **Dojo** (cuarto edificio y pestaña de la aldea): combate de práctica contra 1 o 3 muñecos de entrenamiento que no atacan, no caen y recuperan la vida cada turno. Eliges libremente hasta 8 jutsus (los 4 básicos, los 12 normales y los de la academia que hayas aprendido) y su nivel; llevas tu equipo de la herrería y, si quieres, un trofeo completo y un talismán de prueba con el efecto de equipo que elijas. Un medidor sustituye al registro: daño este turno, último y mejor turno, total, media por turno y reparto por jutsu y por estado (quemadura, sangrado). Botones para reiniciar, cambiar entre 1 y 3 muñecos y salir (también con Esc). La elección se guarda en el perfil (`village.dojo`) y el dojo no cuenta para estadísticas ni da recursos.
- **Desmantelar botín**: en la pantalla de botín y en la bolsa puedes deshacer un objeto por acero para la aldea (común 3, raro 6, épico 12, legendario 20). Se suma a lo ganado en la incursión, con la misma regla de conservar la mitad si caes, y aparece en el desglose final. Las piezas de la herrería y el trofeo que llevas no se desmantelan (solo se tiran). En la bolsa pide confirmación.
- **Reiniciar mejoras** sin coste: cada pieza de la herrería vuelve al nivel 1 y devuelve todo su acero; la academia olvida sus jutsus y devuelve toda la tinta (el primero vuelve a costar 40). Botón «Reiniciar» con un segundo clic de confirmación. El dojo deja de usar los jutsus olvidados.
- **Guardado automático a mitad de incursión** (`run.save`, junto al perfil): se guarda al empezar cada pantalla (mapa, combate, evento, tienda, santuario, recompensa, botín) y justo después de elegir en un evento. El título muestra «Continuar · Piso N» con tu vida, ryō y enemigos derrotados; la aldea cambia «Nueva incursión» por «Continuar incursión». En la pausa, «Guardar y salir al título». Al continuar, la sala vuelve a salir igual (mismos enemigos, intenciones, daños, críticos y recompensas): cerrar el juego no da ventaja, y un combate a medias empieza de nuevo. Empezar otra incursión con una guardada pide confirmación y la guardada cuenta como abandonada (derrota, mitad de sus recursos). Un guardado dañado o de otra versión se descarta con aviso. El dojo no toca la incursión guardada. Prueba nueva: `tests/resume_check.tscn`.
- **Enciclopedia** (botón en el título y en la aldea; `scripts/ui/codex_screen.gd`, datos en `scripts/data/codex_db.gd`): 70 entradas en cuatro pestañas. **Enemigos**: dibujo, vida, esquiva, crítico, pisos donde aparece, movimientos con su intención y veces vencido. **Jutsus**: elemento, coste, recarga, efecto, mejoras, etiquetas y dónde se consigue. **Objetos**: piezas, los 6 legendarios y los efectos de equipo. **Eventos**: texto, opciones y los resultados que ya has visto (los demás, «Resultado sin ver»). Lo no visto sale como «???». Se descubre al verlo: el enemigo al encontrarlo (también los invocados), el jutsu al ofrecértelo o aprenderlo, el objeto al encontrarlo o verlo en la tienda, el evento al llegar. Cada entrada nueva da +3 de tinta al terminar la incursión (mitad si caes), con su línea en el desglose final. Los trofeos que ya tienes cuentan como vistos. Se guarda en el perfil (`codex`). Lo descubierto en una incursión guardada sin terminar ya se ve, marcado con ● como «pendiente» (y los vencidos como «+N pendientes»); pasa al perfil, con su tinta, al terminarla.
- **Prueba de juego simulada** (`tests/playtest_sim.gd`): 60 jugadores de 10 perfiles (novata, táctica, agresiva, cauta, coleccionista, pirómana, tormenta, mercader, prisas, apostadora) juegan 10 incursiones seguidas con su perfil y su aldea, usando la lógica real del juego; opciones para experimentos (`--only`, `--set`, `--maxed`). Hallazgos en `PLAYTEST.md`.
- **Pistas de combate** para quien empieza: un aviso breve encima de los jutsus explica la intención de los enemigos, qué hacer ante un golpe cargado, cuándo meditar por falta de chakra, cuándo curarte y por qué conviene centrarse en un enemigo. Como mucho una por turno y cada una 2 veces; desaparecen al actuar y se apagan solas tras tu primera victoria. Botón «Pistas: sí/no» en la pausa (ajuste `hints` del perfil).
- **Apoyo de la aldea** (hallazgo H-2 de `PLAYTEST.md`): cada derrota seguida en combate da un +25% más de acero y tinta en la siguiente incursión, hasta +100%. Al ganar vuelve a 0; abandonar no lo sube ni lo reinicia, para que no se pueda aprovechar. Se suma antes de conservar la mitad si caes. Sale como línea propia en el desglose final y como «Apoyo +N%» en la aldea, con explicación al pasar el ratón. Se guarda en el perfil (`stats.loss_streak`). En la simulación, quien cae pronto pasa de ganar unos 9 de acero y tinta por incursión a unos 16.
- **Premio por llevar trofeo** (hallazgo H-3 de `PLAYTEST.md`): si vences a Kurogane llevando un trofeo ganas un +100% de acero y tinta. Si caes no hay premio. Sale como «Trofeo llevado (+100%)» en el desglose final y se anuncia en la sala de trofeos, el título, el mapa y la pausa. El premio y el Apoyo de la aldea se calculan los dos sobre lo ganado en la incursión, no uno encima del otro. En la simulación con la aldea al máximo, quien juega bien gana menos con trofeo (41–44% frente a 73%), pero saca un 15% más de recursos por incursión: es un reto voluntario que compensa a quien lo domina. Constante `TROPHY_REWARD` en `scripts/data/village_db.gd`.
### Cambiado
- **Dificultad** (hallazgo H-1 de `PLAYTEST.md`): los pisos 1–3 siguen igual para aprender, y desde el piso 4 los enemigos comunes ganan un +11% de vida y un +7% de daño extra por piso (en el piso 7, el último con combates normales: +65% de vida y +40% de daño sobre su base, antes +21% y +12%). El Samurái de hierro tiene +20% de vida y +10% de daño, y Kurogane +25% de vida y +15% de daño. En la simulación, un jugador que juega bien pasa de ganar el 84% sin aldea al 38%, y con la aldea al máximo al 75%: ahora la aldea se nota. Constantes en `scripts/data/enemy_db.gd`.
### Corregido
- El título cuenta los trofeos distintos (`3 / 6`), no los repetidos.
- Al abandonar desde el mapa, el piso en el que estabas (ya superado) no contaba como superado en la pantalla final.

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
