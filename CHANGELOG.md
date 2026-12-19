# Cambios

Todas las versiones de *Senda de Sombras*, de la más reciente a la más antigua.

## [Sin publicar] – 0.5 Contenido

### Añadido
- **Segunda zona: el Bosque de bambú** (`scripts/data/zone_db.gd`). Al vencer a Kurogane aparece un **cruce** (`scripts/ui/crossroads_screen.gd`). Con «Volver a la aldea» la incursión termina en victoria, como antes. Con «Adentrarse en el bosque» empiezan los pisos 10 a 18, con mapa propio y Sayo, la Dama de la Niebla, al final.
  - **Al entrar**: el trofeo de Kurogane se guarda ya en la sala y pasa al botín para equiparlo. Recuperas el 50% de la vida máxima y todo el chakra.
  - **El mapa del bosque** empieza con un respiro en la fila 1 (santuario o tienda).
  - **Si caes en el bosque** conservas la mitad de los recursos, como en cualquier derrota.
  - **Si vences a Sayo**: +40 de acero y +40 de tinta, con su línea «Sayo vencida» en el desglose final. El premio por llevar trofeo también vale con esta victoria.
  - **Pisos seguidos**: se cuentan del 1 al 18 en el mapa, el combate, la pausa, el título («Continuar · Piso N»), las estadísticas y la enciclopedia. El botín, el ryō, la tienda y los eventos usan el piso real.
- **9 enemigos del bosque**, cada uno con su dibujo. Las criaturas están en `scripts/ui/forest_looks.gd`; el cuervo y Sayo, en `ninja_sprite.gd`.
  - **Zorro de niebla**: esquiva y cubre de niebla a su grupo.
  - **Cuervo tengu**: picotazo doble y marca.
  - **Araña tejedora**: veneno y debilita.
  - **Rana del pantano**: nube tóxica.
  - **Farol errante**: quema y estalla al morir.
  - **Espíritu del bambú**: cura y protege a sus aliados con Guardia.
  - **Élites**: el *Guardián de raíces* (se regenera cada turno y puede aturdir) y la *Reina tejedora* (veneno fuerte e invoca arañas).
  - **Jefa**: *Sayo, la Dama de la Niebla*. Abanico helado, Niebla del santuario para todo su grupo, llama zorros y, desde su segunda fase, prepara el *Lamento de la Dama* (golpe cargado con veneno).
- **Jefes con fases** (`phases` en `scripts/data/enemy_db.gd`). Sustituyen a la furia: el jefe ya no gana daño fijo, sino que cambia sus ataques y el escenario al bajar de vida. El cambio se anuncia con un rótulo a lo ancho de la pantalla. Lo que tenía anunciado se vuelve a elegir con los ataques nuevos, salvo un golpe que ya estaba cargando. Un golpe muy grande puede saltarse una fase.
  - **Kurogane (2 fases)**: al 50% *¡El valle arde!*. El cielo y la luna se vuelven rojos, las montañas brillan y los pétalos se vuelven brasas que suben. Deja el Rugido infernal y pasa a *Aplastar ardiente* (quema), *Pisotón sísmico* (puede aturdir), *Llamar a la manada* (dos lobos) y carga el Golpe del Oni más a menudo.
  - **Sayo (3 fases)**: al 66% *La niebla se espesa*, con un velo de niebla sobre el bosque, *Agujas de hielo* (3 golpes con veneno), *Espejismo* (niebla para ella y llama un zorro) y el Lamento. Al 33% *Luna roja*: luna y luciérnagas rojas y niebla oscura, con *Tormenta de hojas* (2 golpes con veneno), *Velo eterno* (niebla a todo su grupo) y el Lamento más a menudo.
- **Élite despertado** (`awaken` en `enemy_db.gd`, `awakened` en el nodo del mapa). En cada mapa, uno de los élites, elegido al azar, está despertado. Se ve en el mapa con un aura de llamas carmesí (también en la leyenda), da un 50% más de ryō y a mitad de vida cambia sus ataques con un aviso sobre la cabeza:
  - *Samurái de hierro*: «Desenvaina la segunda espada», con Danza de dos filos (2 golpes).
  - *Guardián de raíces*: «Brotan espinas», con Lluvia de espinas (sangrado).
  - *Reina tejedora*: «Enjambre», con más crías y Seda tóxica (veneno 4).
- **Intención con varios golpes**: los ataques múltiples se anuncian con «×N» (por ejemplo, «Ataque 4 ×3»). La enciclopedia también lo indica.
- **Enciclopedia**: la ficha de jefes y élites muestra los movimientos de cada fase («Fase al 66% de vida: …», «Despertado, al 50% de vida: …») y el número de fases.
- **Estados nuevos**:
  - **Veneno**: 1 de daño por acumulación al empezar el turno. No baja solo; se quita al curarse, con Purificar o al acabar el combate.
  - **Niebla**: +40% de esquiva hasta el siguiente turno de quien la tiene. Los ataques en área no fallan contra ella.
  - **Intención «Niebla»** sobre el enemigo.
- **Fondo y mapa del bosque**. El combate, la recompensa, el santuario, el botín y la pantalla final usan un fondo de cañas de bambú en capas, con torii, niebla, luciérnagas y hojas que caen. El mapa se tiñe de verde, con luciérnagas y cañas en tinta en el pergamino.
- **Guardado**:
  - Se puede cerrar el juego en el cruce y continuar ahí.
  - La incursión guarda la zona, los jefes vencidos y si el trofeo ya está en la sala (`zone`, `bosses` y `trophy_saved`). Un guardado de la 0.4, sin esos campos, se carga en el valle.
- **Más jutsus: 8 nuevos** (`scripts/data/skill_db.gd`), con veneno y niebla también para el jugador.
  - **En el sorteo** (recompensas, tienda y eventos):
    - *Senbon venenoso* (sombra): 10 de daño y 3 de Veneno.
    - *Paso en la niebla* (agua): gratis, +15 de chakra y Niebla para ti.
    - *Golpe relámpago* (rayo): 2 golpes de 8.
    - *Temblor* (tierra): 10 a todos y puede aturdir.
  - **En la academia** (ahora 10; la lista se desplaza):
    - *Fuego tóxico* (fuego): +4 de daño por cada Veneno del objetivo, sin quitarlo.
    - *Emboscada* (viento): daño doble si empezaste el turno en la Niebla.
    - *Lluvia ácida* (agua): 6 a todos y 2 de Veneno.
    - *Sombra en la niebla* (sombra): marca y te da Niebla.
  - **Etiquetas de sinergia nuevas**: «Veneno» y «Niebla». Los efectos de equipo *Más daño contra estado*, *Estado extra* y *Más daño por turno* ya admiten el veneno.
- **Combos entre elementos** (`COMBOS` en `skill_db.gd`). Un jutsu de ataque tras otro de cierto elemento, en el turno siguiente o en el mismo, dispara un combo. Un jutsu neutral en medio lo rompe.
  - **Agua → rayo**, *Electrocutar*: +50% de daño y aturde.
  - **Viento → fuego**, *Tormenta ígnea*: +2 de Quemadura.
  - **Tierra → agua**, *Barro*: +1 de Debilidad.
  - **Fuego → tierra**, *Lava*: +50% contra quien arde.
  - **Sombra → viento**, *Corte fantasma*: no puede fallar.
  - **Dónde se ve**: el botón del jutsu muestra «¡Electrocutar!» cuando está listo, y la descripción lo explica. Al dispararse sale «¡Combo!» en pantalla y en el registro. La pausa lista los combos posibles con tus jutsus.
- **Jutsus definitivos**: 6, uno por elemento: *Fénix carmesí*, *Tifón de cuchillas*, *Juicio del trueno*, *Caída de la montaña*, *Diluvio* y *Noche eterna*.
  - **Cuándo salen**: desde el piso 6, con un 35% en cada recompensa. Solo puedes llevar uno, y no salen si no te queda hueco.
  - **Cómo son**: caros (60–70 de chakra), con 5 turnos de recarga, y no se mejoran.
  - **Cómo se distinguen**: borde dorado en la recompensa («✦ Jutsu definitivo ✦») y en el botón del combate.
- **Personajes jugables** (`scripts/data/player_db.gd`). Se elige personaje antes de cada incursión, en una pantalla nueva tras «Nueva incursión» (`scripts/ui/character_select_screen.gd`). Cada uno tiene estadísticas, 4 jutsus iniciales, una pasiva y 2 jutsus exclusivos que solo le salen a él.
  - **Kaito**, ninja del fuego (el de siempre):
    - Estadísticas: 120 de vida y poder ×1,25.
    - Pasiva *Llama viva*: al aplicar Quemadura recupera 5 de chakra, una vez por turno.
    - Exclusivos: *Puño ígneo* y *Espiral de brasas*.
  - **Akane**, kunoichi del veneno, se desbloquea al vencer a Kurogane:
    - Estadísticas: 100 de vida, poder ×1,3 y 18% de esquiva.
    - Empieza con Senbon venenoso y Paso en la niebla.
    - Pasiva *Toxina*: +25% de daño contra envenenados.
    - Exclusivos: *Beso de víbora* (duplica el Veneno) y *Velo de humo* (Debilita a todos y te da Niebla).
  - **Daigo**, monje de piedra, se desbloquea al llegar al piso 13:
    - Estadísticas: 150 de vida, 80 de chakra y poder ×1,05.
    - Empieza con Puño de roca y Piel de piedra.
    - Pasiva *Cuerpo de roca*: un 10% menos de daño y Guardia al empezar cada combate.
    - Exclusivos: *Golpe sísmico* (aturde seguro si tienes Guardia) y *Palma de montaña* (más daño cuanta más vida te falte).
  - **Desbloqueo**: los bloqueados salen en sombra con su condición. Se desbloquean para siempre, también en perfiles que ya lo cumplían, y la pantalla final avisa del nuevo personaje.
  - **Guardado y estadísticas**: el perfil guarda el personaje elegido y las incursiones, victorias y mejor piso de cada uno. La incursión guardada recuerda el personaje; las de antes son de Kaito.
  - **Dibujos nuevos** para Akane (coleta, media máscara y agujas) y Daigo (brazales de piedra y collar de cuentas).
  - **Dónde se ve**: la enciclopedia indica de quién es cada exclusivo y cada jutsu inicial. El dojo usa el personaje elegido.
  - **Equilibrio** (`playtest_sim`, semilla 9): Kaito y Daigo ganan el 13% de las incursiones y Akane el 9%.
- **Espíritus acompañantes** (`scripts/data/companion_db.gd`). Se lleva uno a la vez, elegido en la pestaña nueva «Espíritus» de la aldea. En combate flota o camina junto al ninja (`scripts/ui/companion_sprite.gd`) y da un bono pequeño:
  - **Por logro**:
    - *Zorro de niebla*: +3% de esquiva. Se consigue al vencer a Sayo.
    - *Cuervo mensajero*: +5% de ryō en los combates. Se consigue al descubrir 60 entradas de la enciclopedia.
    - *Luciérnaga guía*: +3% de crítico. Se consigue al derrotar a 100 enemigos en total.
  - **Con recursos**:
    - *Tanuki*: +8 de vida máxima, por 150 de acero.
    - *Carpa koi espiritual*: +10 de chakra al empezar cada combate, por 150 de tinta.
  - **En la aldea**:
    - Los que aún no tienes salen en sombra con su condición y tu progreso, o con su precio.
    - El panorama tiene un santuario nuevo con una llama por espíritu, y el que llevas aparece a su lado.
  - **Dónde más se ve**: la elección de personaje recuerda qué espíritu llevas, y la pantalla final avisa cuando consigues uno.
  - **Guardado**: el perfil guarda los comprados, el elegido y las veces que has vencido a Sayo. La incursión guardada recuerda el espíritu.
- **Skins por mérito** (`scripts/data/skin_db.gd`). Hay 2 por personaje, y cada una cambia la paleta y añade un adorno propio. Se eligen con miniaturas bajo cada tarjeta en la pantalla de elección de personaje. Las que faltan salen en sombra con su reto, y la pantalla final avisa al ganar una.
  - **Kaito**:
    - *Brasa* (negro y naranja, llama en la bandana): gana una incursión con él.
    - *Fénix dorado* (blanco y oro, máscara de oni): vence a Sayo sin comprar nada en la tienda.
  - **Akane**:
    - *Orquídea* (lila, flor en el moño): gana una incursión con ella.
    - *Víbora de jade* (blanco y jade, capucha): remata a Sayo con el veneno.
  - **Daigo**:
    - *Granito* (gris piedra, rosario oscuro): gana una incursión con él.
    - *Montaña sagrada* (azafrán y rojo, sombrero de paja): vence a Sayo sin descansar en ningún santuario.
  - **Guardado**: la incursión cuenta las compras, los descansos y si Sayo cayó por veneno, también al continuar una incursión guardada. El perfil guarda las skins ganadas y la elegida por personaje.
- **Sellos: dificultad voluntaria** (`scripts/data/seal_db.gd`). Son 10 niveles por personaje y se elige con «‹ Sello N ›» en la pantalla de personaje. La primera victoria con un personaje le abre el Sello 1, y ganar en el Sello N abre el N+1. Cada nivel suma su regla a las anteriores:
  1. Enemigos +10% de vida.
  2. Más élites en el mapa.
  3. Enemigos +10% de daño.
  4. El respiro tras cada combate cura la mitad.
  5. La tienda cuesta un 25% más.
  6. Los santuarios curan la mitad.
  7. Kurogane y Sayo +20% de vida.
  8. Dos élites despertados por mapa.
  9. Empiezas con un 10% menos de vida máxima.
  10. Enemigos otro +10% de vida y de daño.
  - **Premio**: +10% de acero y tinta por nivel, ganes o pierdas.
  - **Dónde se ve**: la tarjeta de cada personaje muestra su sello más alto ganado y el mapa recuerda el sello de la incursión. La pantalla final avisa cuando se abre uno nuevo.
  - **Con trofeo**: se puede jugar con sello y llevando un trofeo a la vez, y sus efectos se suman.
  - **Perfiles de antes**: si ya habías ganado con un personaje, empieza con el Sello 1 abierto.
  - **Simulación**: con la aldea al máximo, los jugadores simulados ganan el 24% de las incursiones sin sello, el 14% en el Sello 3, el 6% en el 6 y el 1% en el 10.
- **Semillas** (`scripts/data/seed_db.gd`). Cada incursión tiene un código de 8 letras y números, por ejemplo K7QM-2XRA, sin letras que se confundan. El código fija todo su azar, así que con las mismas decisiones sale la misma incursión.
  - **Para jugar una**: se pega en el campo «Semilla (opcional)» de la pantalla de personaje. Si está vacío, la incursión sale al azar. Un código no válido se avisa en rojo y no deja empezar.
  - **Son de práctica**: cuentan como incursión jugada, con sus enemigos derrotados y la enciclopedia, pero no dan victorias, récords, recursos, trofeos ni desbloqueos. Se avisa antes de empezar y en la pantalla final.
  - **Para compartirla**: la pantalla final muestra «Semilla K7QM-2XRA · Kaito · Sello 3» con un botón «Copiar». El personaje y el sello cambian la incursión, así que conviene compartirlos con el código.
  - **Guardado**: al continuar una incursión guardada se conservan la semilla y el modo práctica.
- **Tablón de la aldea** (`scripts/data/achievement_db.gd`). Es una sexta pestaña con su propio edificio, un tablón de anuncios con un papel por misión que brilla al cumplirla.
  - **30 logros** en 6 grupos: progreso, combate, personajes, Sellos, aldea y colección. Son permanentes y cada uno da un título.
    - Seis dan además un **adorno para la aldea**: guirnalda de faroles, estandartes, gran cerezo, torre de la campana, estatua del zorro y torii en la colina.
    - Tres dan una **skin nueva**, una por personaje, al ganar con el Sello 5: Tormenta (Kaito, con bufanda), Luna nueva (Akane, con horquilla de luna) y Guardián de jade (Daigo, con aro de luz).
    - Sus ids servirán para los logros de Steam.
  - **3 misiones activas**, por ejemplo «Vence 3 élites», «Llega al piso 12 con Daigo» o «Compra 5 cosas en la tienda». Su progreso se acumula entre incursiones. Al cumplirla se cobra en el tablón, por 40–150 de acero o tinta, y sale otra de otro tipo.
  - **El título** se elige en el tablón y se ve junto al nombre del ninja al elegir personaje y en la pantalla final.
  - **La pantalla final** avisa de los logros y misiones cumplidos. Las incursiones de práctica, con semilla elegida, no cuentan.
  - **Perfiles antiguos**: al entrar en la aldea se dan los logros que ya se cumplen con lo que tenías, y el tablón lo avisa.
- **Preparado para Steam**: hay un autoload nuevo, `Platform` (`scripts/platform/platform.gd`). Marca en Steam los logros del tablón cuando estén GodotSteam y el App ID; sin Steam no hace nada. La guía `STEAM.md` tiene los pasos, los 30 nombres de API y la configuración de la nube. La integración real pasa a la 0.7.
- **Pantalla final**: los botones van en una fila fija abajo y el contenido se desplaza si no cabe. Antes, con varios avisos a la vez (personaje, sello, skins o espíritu), los botones se salían de la pantalla.
- **Pruebas**:
  - `tests/board_check.gd`: datos de logros y misiones, progreso, cobro, títulos, skins de logro, adornos, práctica y perfiles antiguos.
  - `tests/seed_check.gd`: códigos, misma semilla = misma incursión, sello, continuar y práctica. Además, dos incursiones automáticas con la misma semilla dejan un registro idéntico.
  - Para abrir el juego directamente en una pantalla: `--run_seed=CÓDIGO`.
  - `tests/seal_check.gd`: reglas, efectos en combate, mapa, tienda y curaciones, premio y guardado.
  - El simulador de jugadores acepta `--seal=N`.
  - Para abrir el juego directamente en una pantalla: `--seal=N`.
  - `tests/skin_check.gd` (25 comprobaciones): retos, Sayo rematada por veneno, contadores, continuar y perfil.
  - Para abrir el juego directamente en una pantalla: `--skin=ID` y `--screen=end --won --record --bosses=2` (pantalla final que sí cuenta).
  - `tests/companion_check.gd` (22 comprobaciones): bonos, ryō del cuervo, chakra del koi, logros, compra, elección y guardado.
  - `tests/companion_draw_check.gd`: anima los 5 espíritus (con ventana) y comprueba que ningún polígono se cruza. Las alas del cuervo se cruzaban al bajar y llenaban la consola de «Invalid polygon data».
  - Para abrir el juego directamente en una pantalla: `--companion=ID` y `--screen=village --tab=spirits`.
  - `tests/character_check.gd` (32 comprobaciones): personajes, pasivas, exclusivos, desbloqueos, guardado y estadísticas.
  - `playtest_sim -- --character=ID` simula con un personaje.
  - Para abrir el juego directamente en una pantalla: `--screen=characters`, y `--character=ID` en las pantallas de prueba.
  - `tests/skills_check.gd` (36 comprobaciones): jutsus nuevos, los 5 combos, los definitivos (piso, probabilidad, uno a la vez), las etiquetas y H-7.
  - `playtest_sim` sabe usar veneno, niebla y combos.
  - Para abrir el juego directamente en una pantalla: `--skills=a,b,c` elige tus jutsus en `--screen=combat` o `--screen=reward`, y `--ultimate=ID` mete ese definitivo en la recompensa.
  - `tests/forest_check.gd`: veneno, niebla, golpes dobles, estallido, regeneración y niebla en grupo.
  - `tests/resume_check.tscn` cubre ahora el cruce, la entrada al bosque, continuar en el piso 10 y caer allí sin duplicar el trofeo.
  - `tests/playtest_sim.gd`: cada perfil decide en el cruce (`forest`: siempre, nunca o «sano», que solo sigue con al menos el 50% de vida), y hay un informe nuevo del bosque.
  - `tests/gallery.gd -- --zone=1`: galería de los 9 enemigos nuevos.
  - `tests/phase_check.gd`: umbrales de las fases, cambio de movimientos, golpe cargado que se conserva, salto de fases, manada, élite despertado (uno por mapa en 300 mapas) y enciclopedia.
  - Para abrir el juego directamente en una pantalla: `--screen=crossroads`, y `--zone=1` con `--screen=map` o `--screen=combat`. Además, `--phase=N` hace que el combate empiece ya en la fase N (1 = la normal) y `--awakened[=id]` abre un combate contra un élite despertado.

- **Ofrendas a los espíritus** (H-4). En la pestaña «Espíritus», cada espíritu tuyo sube a nivel 2 (60 de acero y 60 de tinta) y a nivel 3 (120 y 120), y su bono pasa a ×1,5 y ×2: por ejemplo, el Tanuki da +12 y +16 de vida. Es un gasto para cuando ya se tiene casi todo. El nivel se ve en la tarjeta y se guarda con la incursión (`spirit_levels` en el perfil, `companion_level` en el ninja).
- **Premio del élite** (H-5). Tras un élite, una de las 4 opciones de jutsu sale marcada con «★ Premio del élite: un nivel extra»: un jutsu nuevo llega a nivel 2, o uno que ya tienes sube dos niveles.
### Cambiado
- **Más tiendas** (H-5, `scripts/data/map_gen.gd`). Salen el doble (peso 2,2; antes 1,1) y cada mapa garantiza dos: una entre las filas 2 y 4 y otra entre la 5 y la 6. Se pasa por una tienda por incursión, frente a 0,6 antes.
- **Ryō más escaso** (H-5, `ShopDB.gold_for`). Los combates normales dan 11–15 + 1,2 por fila (antes 18–24 + 2) y los de evento 8–12 (antes 14–20). Los élites, 40–50 (antes 45–55), así que su premio pesa más que antes. Los precios de la tienda no cambian.
- **Dificultad del bosque** (constantes `ZONE_*` en `scripts/data/enemy_db.gd`). Sus enemigos empiezan con +60% de vida y +40% de daño, y crecen un 7% y un 4% más por fila. Los élites llevan ×1,15 de vida y ×1,05 de daño; Sayo, ×1,75 y ×1,45 (subido al quitarle la furia y darle fases). Ajustado con `playtest_sim` (aldea al máximo y entrando siempre, semillas 3 y 21): los perfiles que juegan bien vencen a Sayo en un 30–48% de las entradas y la Cauta en un 19–27%. Kurogane sigue siendo la principal causa de derrota (31%), con el mismo porcentaje total de victorias que antes de las fases (13–14%).
- **La furia desaparece**: Kurogane y Sayo ya no ganan un 20% de daño al 40% de vida; en su lugar tienen fases.
- **H-7, jutsus y efectos flojos reforzados**:
  - *Prisión de agua*: coste 25 y daño 13.
  - *Torrente*: coste 25, recarga 2 y daño 11.
  - *Kunai explosivo*: daño 14 y +8 por Quemadura.
  - *Guardia al empezar*: dura 2 turnos.
  - *Chakra al derrotar*: base 18.
- **Descripción del jutsu en combate**: queda en dos líneas, con el nombre, el coste y las etiquetas arriba, y el efecto y el combo debajo.
- **Prueba de escenarios** (`tests/scenario_sim.gd`): 500 jugadores simulados con perfiles de todo tipo (nuevos, veteranos, con Sellos, de la 0.3 y la 0.4, dañados, de una versión más nueva, con una incursión guardada). Juegan siguiendo los pasos del juego (práctica, cerrar y continuar, abandonar, la aldea y el tablón) y se comprueba que todo cuadre.

### Corregido
- **B-005**: la misma semilla daba otra incursión según estuviera el sonido encendido o apagado, o según se pasara el ratón por los botones. Los sonidos usaban el azar de la partida. Ahora la tienda, las líneas del botín y las recompensas salen del azar de la incursión, y los sonidos tienen el suyo.
- **B-006**: los logros que se consiguen en la aldea (*Pieza maestra*, *Equipo legendario*, *Biblioteca completa*, *Santuario lleno*) se dan al momento, con un aviso bajo las pestañas. Antes no aparecían hasta volver a entrar.
- **B-007**: cerrar el juego en el cruce tras vencer a Kurogane y empezar otra incursión contaba como derrota y perdía el trofeo. Ahora cuenta como volver a la aldea (victoria, recursos y trofeo), y el título lo avisa.
- **B-008**: la práctica sigue sumando a la enciclopedia, pero sus logros y el Cuervo se dan al terminarla, con su aviso, no la próxima vez que entras en la aldea. Los enemigos derrotados en práctica ya no cuentan para la Luciérnaga, igual que no cuentan para los logros.
- **B-009**: un perfil editado a mano o dañado a medias se limpia al cargarlo: se quitan ids desconocidos o repetidos, números negativos y misiones incompletas. Antes daba errores y mostraba cosas como «-50 acero» o «Derrota a 0 enemigos» en el tablón.
- **B-001, rendimiento del combate**: los personajes y espíritus en reposo se redibujan 30 veces por segundo; en ataques, sellos y golpes, en cada imagen. Se ven igual y una imagen del combate pasa de 7–10 ms a 3,8 ms (de unos 100–150 a unos 260 FPS en el PC de pruebas).
- **B-002, fuente propia**: el juego lleva Noto Sans (normal y negrita) en `assets/fonts/`, con Noto Sans Symbols 2 y Noto Sans Symbols para los signos (▲ ◆ ✦ ★ ✓ 🔒 →). Se ve igual en Windows, Linux y Steam Deck. Las fuentes de símbolos tienen el interlineado ajustado al de Noto Sans para que no separen las líneas. Licencia OFL en `assets/fonts/OFL.txt`. Como es algo más ancha, el nombre del luchador en combate se achica (hasta 12) si no cabe y nunca se corta («Sayo, la Dama de la Niebla» se cortaba), y las miniaturas de skins en «Elige tu ninja» pasan de 72 a 92 px para que no salga «…».
- **B-003**: el revisor de textos (`tests/i18n_extract.gd`) ve también los textos en MAYÚSCULAS y los que empiezan por ¡ o ¿, y se comprueba a sí mismo con casos de prueba.
- **B-004**: cerrado sin cambios. No se reproduce en más de 30 cierres a mitad de partida con `--verbose`.
- **B-010**: en el dojo, la lista de jutsus se desplaza. Con los de la 0.5 dejaba fuera de la pantalla el trofeo, el efecto de prueba y «Entrenar».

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
