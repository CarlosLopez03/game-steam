# Senda de Sombras (nombre provisional)

Roguelite ninja en 2D con combate por turnos, hecho en **Godot 4.8** (GDScript).
Cada incursión es un **mapa de caminos** de 9 pisos: eliges la ruta entre combates, élites y santuarios hasta llegar al jefe. Tras vencerlo puedes volver a la aldea o adentrarte en una segunda zona, el **Bosque de bambú** (pisos 10 a 18).

## Cómo jugar

1. Abre Godot 4.8 → **Importar** → elige `project.godot` de esta carpeta.
2. Pulsa **F5** (o el botón ▶).

También desde la terminal:

```powershell
godot --path D:\Personal\game-steam
```

**Controles**
- En el mapa: clic en un sello brillante para avanzar. Pasa el ratón por un sello para ver qué hay.
- `E` en el mapa: abrir *Equipo y bolsa* (`E` o `Esc` para volver).
- `Esc` o `P` en el mapa y en el combate: pausa con el resumen de tu build.
- Clic en un enemigo: elegir objetivo (o `Tab` para cambiarlo).
- Clic en un jutsu, o teclas `1`–`8`: usarlo.
- Pasa el ratón sobre un jutsu para ver qué hace y sobre un enemigo para ver sus estados y su próxima acción.
- `M`: silenciar o activar el sonido (se recuerda para la próxima vez).
- `F3`: contador de rendimiento (imágenes por segundo, memoria de vídeo y nodos).

## Qué hay en el prototipo

- **Combate por turnos** con chakra, recargas, críticos y esquivas.
- **Intenciones visibles**: cada enemigo muestra qué hará en su turno (ataque, maldición, defensa, invocación o golpe cargado).
- **9 estados**: quemadura, sangrado, aturdido, marca de sombra, debilitado, guardia, chakra sellado, veneno (no baja solo; se quita al curarse) y niebla (+40% de esquiva; el área no falla).
- **3 personajes jugables** con estilos distintos: Kaito (fuego, equilibrado), Akane (veneno y niebla; se desbloquea al vencer a Kurogane) y Daigo (tierra y Guardia; se desbloquea al llegar al piso 13). Cada uno tiene sus estadísticas, jutsus iniciales, una pasiva y 2 jutsus exclusivos. Datos en `scripts/data/player_db.gd`.
- **Preparado para Steam**: el autoload `Platform` marca los logros en Steam en cuanto se instala GodotSteam. Los pasos están en `STEAM.md`.
- **Tablón de la aldea**: 30 logros con títulos, adornos para la aldea y 3 skins, y 3 misiones que se cobran por acero y tinta. Datos en `scripts/data/achievement_db.gd`.
- **Semillas**: cada incursión tiene un código, como K7QM-2XRA, que se puede copiar al terminar y pegar al elegir personaje para jugar la misma incursión, en modo práctica. Datos en `scripts/data/seed_db.gd`.
- **10 Sellos de dificultad** por personaje. Son reglas acumuladas a cambio de un 10% más de recursos por nivel, y se eligen al escoger personaje. Datos en `scripts/data/seal_db.gd`.
- **6 skins por mérito**, 2 por personaje, con paleta y adorno propios. Se ganan con retos de ese personaje, como ganar con él o vencer a Sayo con una condición. Datos en `scripts/data/skin_db.gd`.
- **5 espíritus acompañantes** con un bono pequeño. Se llevan de uno en uno, se ven en combate y se consiguen por logros o con acero y tinta en la aldea. Datos en `scripts/data/companion_db.gd`.
- **43 jutsus** de 6 elementos con sinergias (21 de base, 6 exclusivos de personaje, 10 de la academia y 6 definitivos), y **5 combos** entre elementos (agua → rayo electrocuta, viento → fuego aviva…). Por ejemplo, *Vendaval cortante* propaga las quemaduras, *Kunai explosivo* las detona, *Lanza de rayo* hace el doble a objetivos con sangrado y *Marca de sombra* prepara la *Ejecución*.
- **15 enemigos en 2 zonas**. En el valle: bandido, ninja renegado, monje del sello, lobo, el élite *Samurái de hierro* y el jefe *Kurogane, el Oni*, que invoca lobos y carga golpes. En el bosque: zorro de niebla, cuervo tengu, araña tejedora, rana del pantano, farol errante, espíritu del bambú, los élites *Guardián de raíces* y *Reina tejedora*, y la jefa *Sayo, la Dama de la Niebla*.
- **Jefes con fases**: al bajar de vida cambian de ataques y de escenario. Kurogane tiene 2 fases (el valle arde a mitad de vida) y Sayo 3 (la niebla se espesa al 66% y sale la luna roja al 33%). En cada mapa, además, un élite al azar está **despertado**: se ve en el mapa, da más ryō y a mitad de vida saca ataques nuevos.
- **Cruce tras Kurogane**: volver a la aldea con la victoria, o seguir al bosque. Al seguir, el trofeo ya es tuyo y recuperas media vida y todo el chakra; si caes allí conservas la mitad de los recursos, y vencer a Sayo da mucho más acero y tinta.
- **Mapa de caminos** generado al azar: 8 filas y el jefe. Los caminos se ramifican y se juntan sin cruzarse. Nodos de combate, élite (desde el piso 4), evento, tienda, santuario y jefe.
- **Santuarios**: descansar (+35% de vida) o entrenar (mejorar) un jutsu que ya tienes.
- **Eventos** (`?` en el mapa): 8 situaciones con decisiones de riesgo y recompensa. Se añaden más en `scripts/data/event_db.gd`.
- **Ryō y tienda**: ganas ryō en cada combate y lo gastas en la tienda del mapa (jutsus, entrenamiento, remedio u olvidar un jutsu). Precios y ganancias en `scripts/data/shop_db.gd`.
- **Equipo con rareza** (común, raro, épico, legendario) en arma, armadura y accesorio, más una bolsa de 6 huecos para guardar objetos y cambiarlos desde el mapa. Los objetos raros, épicos y legendarios pueden llevar un efecto especial que se combina con tus jutsus (lista en `EFFECTS`). Las etiquetas de sinergia (`scripts/data/tag_db.gd`) se calculan solas y marcan con ✦ qué jutsus y objetos combinan. Se encuentra al ganar combates, en la tienda, en algunos eventos y como trofeo del jefe. Objetos en `scripts/data/item_db.gd`.
- **Recompensas** tras cada victoria: un jutsu nuevo o una mejora (hasta Nv 3), o seguir sin pergamino.
- **Recursos de la aldea** (acero y tinta) que se conservan entre incursiones. Se ganan al terminar según lo conseguido y, si caes, conservas la mitad. Tabla de recompensas en `scripts/data/village_db.gd`.
- **Herrería** (en la aldea): mejora con acero el equipo con el que empiezas cada incursión (arma, armadura y accesorio, niveles 1 a 5).
- **Sala de trofeos** (en la aldea): los 6 legendarios de Kurogane. El jefe suelta los que te faltan. Puedes llevar uno al empezar (a la mitad de estadísticas) a cambio de enemigos más fuertes y más élites; si vences a Kurogane con él, ganas el doble de acero y tinta.
- **Academia** (en la aldea): desbloquea con tinta 10 jutsus nuevos para que puedan salir en tus incursiones.
- **Enciclopedia**: enemigos, jutsus, objetos y eventos que has descubierto; cada entrada nueva da tinta.
- **Guardado automático**: cierra cuando quieras y continúa la incursión desde el título (la sala vuelve a empezar igual, sin trampas).
- **Reciclaje**: desmantela el botín que no quieras por acero, y reinicia la herrería o la academia recuperando todo lo gastado.
- **Dojo** (en la aldea): prueba jutsus, sinergias y equipo contra muñecos que no atacan, con un medidor de daño por turno.
- **Panorama de la aldea**: los edificios evolucionan con tu progreso y tienen su NPC; pulsa uno para abrir su menú.
- **Personajes dibujados con código** con contorno de tinta, sombreado y poses (ataque, sello de manos, golpe recibido). Se pueden sustituir por sprites.
- **Sonido sintetizado** para cada acción: golpes y cortes según el arma, un sonido por elemento, curación, chakra, estados, muerte, invocación, cambio de fase, turnos, victoria y derrota. No usa archivos de audio.
- **Guardado**: se guardan el ajuste de sonido y tus estadísticas (incursiones, victorias, mejor piso). En Windows el archivo está en `%APPDATA%\Godot\app_userdata\Senda de Sombras\save\profile.json`. Si se daña, el juego recupera la copia `.bak`.

## Estructura

```
scenes/main.tscn              Escena raíz
scripts/main.gd               Cambia entre pantallas
scripts/run_state.gd          Autoload "Run": estado de la incursión
scripts/combat/
  combatant.gd                Datos de un luchador
  combat_manager.gd           Reglas del combate (sin interfaz) → lista de eventos
scripts/data/
  skill_db.gd                 Jutsus, elementos y estados  ← añadir jutsus aquí
  enemy_db.gd                 Enemigos y encuentros        ← añadir enemigos aquí
  zone_db.gd                  Zonas (valle y bosque), sus jefes y el respiro al entrar
  player_db.gd                Personajes jugables: estadísticas, pasivas y desbloqueos
scripts/ui/                   Pantallas, vistas de luchadores y efectos
  ninja_sprite.gd             Dibujo y poses de los personajes
  forest_looks.gd             Criaturas del bosque (zorro, arañas, rana, farol, bambú, guardián)
  crossroads_screen.gd        Cruce tras Kurogane: volver a la aldea o seguir al bosque
scripts/audio/sfx.gd          Autoload "Sfx": efectos de sonido sintetizados
scripts/save/save_system.gd   Autoload "Save": guardado con versión, copia y migraciones
tests/sim_combat.gd           Simulación de 300 incursiones para el equilibrio
tests/save_check.gd           Pruebas del guardado (archivos dañados, versiones…)
tests/item_check.gd           Pruebas de los objetos (rarezas, equipar/quitar)
tests/stress_check.gd         Prueba de estrés: miles de situaciones al azar contra las reglas
tests/resume_check.tscn       Continuar la incursión guardada: todo sale igual al volver
tests/forest_check.gd         Mecánicas del bosque: veneno, niebla, golpes dobles, estallido, regeneración
tests/phase_check.gd          Jefes con fases y élite despertado (umbrales, cargas, manada, mapa)
tests/skills_check.gd         Jutsus de la 0.5: veneno, niebla, combos y definitivos
tests/character_check.gd      Personajes: pasivas, exclusivos, desbloqueos y guardado
tests/companion_check.gd      Espíritus acompañantes: bonos, logros, compra y guardado
tests/board_check.gd          Tablón: logros, misiones, títulos, skins de logro y práctica
tests/seed_check.gd           Semillas: códigos, misma incursión con la misma semilla, práctica
tests/seal_check.gd           Sellos de dificultad: reglas, efectos, premio y guardado
tests/skin_check.gd           Skins por mérito: retos, contadores de la incursión y guardado
tests/companion_draw_check.gd Dibujo de los espíritus sin polígonos cruzados (con ventana, sin --headless)
tests/playtest_sim.gd         Prueba de juego simulada: 60 jugadores de 10 perfiles (ver PLAYTEST.md)
tests/scenario_sim.gd         Prueba de escenarios: 500 jugadores con perfiles distintos, guardar/continuar, aldea y tablón
tests/i18n_extract.gd         Genera locale/messages.pot y avisa de textos sin tr()
scripts/i18n/test_locale.gd   Idioma de prueba (marca los textos entre ‹ ›)
locale/messages.pot           Plantilla con todos los textos para traducir
tests/gallery.gd              Captura con todos los personajes y sus poses (--zone=1: los del bosque)
tests/sfx_check.gd            Revisa (y exporta a .wav) los sonidos
```

La lógica (`combat_manager.gd`) no sabe nada de la interfaz: devuelve una lista de eventos (`damage`, `status`, `death`…) que `combat_screen.gd` anima en orden. Gracias a eso el combate se puede simular sin abrir el juego.

## Herramientas de prueba

```powershell
# Simular 300 incursiones con una IA sencilla (equilibrio y errores)
godot --headless --path . -s res://tests/sim_combat.gd
godot --headless --path . -s res://tests/sim_combat.gd -- --academia   # con los jutsus de la academia

# Jugar una incursión completa en automático, acelerada x10
godot --headless --path . -- --autoplay --speed=10 --quit_on_end

# Abrir directamente el jefe y guardar una captura
godot --path . -- --screen=combat --floor=8 --shot=C:/temp/jefe.png --delay=3

# Abrir el mapa ya avanzado 3 pisos (otras pantallas: rest, reward, end)
godot --path . -- --screen=map --floor=3

# Bosque de bambú: el cruce tras Kurogane, el mapa del bosque y un combate o la jefa
godot --path . -- --screen=crossroads
godot --path . -- --screen=map --zone=1
godot --path . -- --screen=combat --zone=1 --floor=5
godot --path . -- --screen=combat --zone=1 --floor=8

# Fases: el jefe empieza ya en la fase N (1 = normal, 2 = segunda, 3 = tercera); élite despertado (samurai, raices, reina)
godot --path . -- --screen=combat --floor=8 --phase=2
godot --path . -- --screen=combat --zone=1 --floor=8 --phase=2
godot --path . -- --screen=combat --floor=5 --awakened --phase=2

# Personajes: la pantalla de elección y un combate con Akane o Daigo
godot --path . -- --screen=characters
godot --path . -- --screen=combat --floor=3 --character=akane

# Espíritus: la pestaña de la aldea y un combate con la carpa koi
godot --path . -- --screen=village --tab=spirits
godot --path . -- --screen=combat --floor=3 --companion=koi

# Semillas: jugar una incursión concreta (de práctica)
godot --path . -- --run_seed=K7QM-2XRA

# Sellos: una incursión con el Sello 5 sin tenerlo abierto
godot --path . -- --seal=5

# Skins: un combate con una skin (de su personaje)
godot --path . -- --screen=combat --floor=3 --character=akane --skin=akane_vibora

# Combos y definitivos: elegir tus jutsus, y una recompensa con un definitivo
godot --path . -- --screen=combat --floor=2 --skills=kunai,meditar,paso_niebla,golpe_relampago,hoja_viento,bola_fuego
godot --path . -- --screen=reward --floor=6 --ultimate=fenix

# Abrir un evento concreto (zorro, herido, cascada, forja, duelo, pergamino, niebla, estatua)
godot --path . -- --screen=event --event=forja

# Abrir la tienda con cierta cantidad de ryō
godot --path . -- --screen=shop --gold=150

# Tienda en el peor caso de espacio: objeto legendario y un arma ya equipada
godot --path . -- --screen=shop --gold=200 --rarities=legendario --equipped

# Cualquier pantalla con el contador de rendimiento (también F3 en el juego)
godot --path . -- --screen=combat --floor=8 --fps

# Botín de prueba (rarezas: comun, raro, epico, legendario; --equipped = ya llevas un arma)
godot --path . -- --screen=loot --rarities=epico,legendario --equipped

# Combate con un efecto de equipo (ids en EFFECTS de item_db.gd; parámetro opcional tras ":")
godot --path . -- --screen=combat --effect=first_free
godot --path . -- --screen=combat --effect=extra_status:burn

# Pantalla de equipo con objetos puestos y 6 en la bolsa
godot --path . -- --screen=equipment --bag=6

# Mapa con equipo puesto, y pantalla de victoria con trofeo
godot --path . -- --screen=map --floor=3 --equipped
godot --path . -- --screen=end --won

# Pantalla final de una derrota con logros de prueba (recursos de la aldea; no se guarda)
godot --path . -- --screen=end --floor=5 --kills=11 --elites=1 --events=2

# La aldea (usa tu perfil; con --save_dir usa otra carpeta y no toca tus datos)
godot --path . -- --screen=village --save_dir=C:/temp/prueba_aldea
godot --path . -- --screen=village --tab=trophies --save_dir=C:/temp/prueba_aldea
godot --path . -- --screen=village --tab=academy --save_dir=C:/temp/prueba_aldea
godot --path . -- --screen=village --tab=dojo --save_dir=C:/temp/prueba_aldea
godot --path . -- --screen=village --tab=board --save_dir=C:/temp/prueba_aldea
godot --path . -- --screen=dojo --save_dir=C:/temp/prueba_aldea
godot --path . -- --screen=codex --section=enemies   # la enciclopedia (enemies, skills, items, events)           # entra directo a practicar

# Galería de personajes (--zoom=1.5 --only=hero,oni para ampliar)
godot --path . -s res://tests/gallery.gd -- --shot=C:/temp/galeria.png

# Prueba de estrés de las reglas (--seed=N para otra tanda, --n=3 para el triple de casos)
godot --headless --path . -s res://tests/stress_check.gd

# Probar el guardado (usa una carpeta temporal, no toca tus datos)
godot --headless --path . -s res://tests/save_check.gd

# Prueba de juego simulada: 60 jugadores × 10 incursiones con la aldea (informe en la consola)
godot --headless --path . -s res://tests/playtest_sim.gd
godot --path . res://tests/resume_check.tscn -- --mute --save_dir=C:/temp/prueba_continuar   # con ventana; carpeta temporal

# Prueba de escenarios: 500 jugadores con perfiles de todo tipo (nuevos, antiguos, dañados…) y la aldea
godot --headless --path . -s res://tests/scenario_sim.gd -- --n=500 --seed=1

# Partida automática que sí cuenta en las estadísticas, guardando en otra carpeta
godot --headless --path . -- --autoplay --speed=10 --quit_on_end --save_dir=C:/temp/save

# Revisar los sonidos y exportarlos a .wav
godot --headless --path . -s res://tests/sfx_check.gd -- --export=C:/temp/sfx
```

## Exportar para Windows

Hace falta tener instaladas las plantillas de exportación de Godot 4.8 (*Editor → Administrar plantillas de exportación → Descargar e instalar*). El perfil «Windows» está en `export_presets.cfg`: crea un solo `.exe` (unos 100 MB) con todo dentro, deja fuera `tests/` e incluye `locale/messages.pot` para el idioma de prueba.

```powershell
# Desde el editor: Proyecto → Exportar… → Windows → Exportar proyecto. O por línea de comandos:
godot --headless --path . --export-release "Windows" builds/windows/SendaDeSombras.exe
```

El `.exe` acepta las mismas opciones de prueba que el editor (después de `--`), y guarda la partida en `%APPDATA%\Godot\app_userdata\Senda de Sombras\`. La carpeta `builds/` no se sube a git.

## Textos y traducción

El juego está en español y preparado para traducirse (todavía no hay otros idiomas). El texto en español es a la vez el original y la clave de traducción.

- En las pantallas, todo texto para el jugador pasa por `tr("…")`; en el código estático de datos, por `TranslationServer.translate("…")`. En textos con números se traduce la plantilla y luego se rellenan: `tr("Vida %d / %d") % [hp, max]`.
- Los textos de los datos van en campos `name`, `desc`, `text`, `hint`, `title` o `short`, o en tablas marcadas con el comentario `# i18n`. Un texto técnico que no es para el jugador se marca con `# notr`.
- Para comprobarlo:

```powershell
# Regenera locale/messages.pot y lista los textos que se hayan quedado sin tr()
godot --headless --path . -s res://tests/i18n_extract.gd

# Idioma de prueba: lo preparado sale entre ‹ ›; un texto sin marcas falta por pasar (salvo nombres como Kaito)
godot --path . -- --lang=prueba
```

Para traducir, se crea a partir de `messages.pot` un archivo por idioma (`en.po`, `pt_BR.po`…) con Poedit o Weblate y se añade en *Proyecto → Configuración → Localización*.

## Versión y planes

- Versión actual: **0.4.0** (la aldea). Los cambios de cada versión están en [CHANGELOG.md](CHANGELOG.md).
- El plan hasta la 1.0 está en [ROADMAP.md](ROADMAP.md).
- Los fallos encontrados al probar se apuntan en [BUGS.md](BUGS.md) (con una plantilla y niveles de gravedad), aunque no se corrijan en el momento.

## Créditos

- Fuentes: [Noto Sans, Noto Sans Symbols y Noto Sans Symbols 2](https://github.com/notofonts) (The Noto Project Authors), con licencia SIL Open Font License 1.1 ([assets/fonts/OFL.txt](assets/fonts/OFL.txt)). Las dos de símbolos llevan el interlineado ajustado al de Noto Sans.
