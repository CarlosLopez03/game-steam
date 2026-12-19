# Prueba de juego simulada – versión 0.4

Fecha: 2026-12-17. Herramienta: `tests/playtest_sim.gd` (ver «Cómo repetirla» al final).

En lugar de jugadores externos, **60 jugadores simulados** de 10 perfiles distintos jugaron **10 incursiones seguidas cada uno**. Cada uno tenía su propio perfil guardado y su progreso en la aldea. La simulación usa la lógica real del juego (`RunState`, guardado, herrería, academia, trofeos, enciclopedia, eventos, tienda, botín y desmantelar). Después se hicieron experimentos controlados para aislar causas.

En total se jugaron **unas 6.000 incursiones simuladas**, comprobando tras cada paso que no se rompiera ninguna regla (vida, chakra, ryō, bolsa, jutsus y niveles dentro de sus límites). Resultado: **0 errores y 0 combates atascados**.

> **Límites.** Son jugadores programados, no personas. Ven la intención del enemigo y la vida exacta, no se cansan ni se distraen, y no se pierden en la interfaz. Sirven para medir el equilibrio, el ritmo y la economía; no para saber si se entiende la interfaz o si el juego es divertido. Eso sigue necesitando personas reales.

## Perfiles

| Perfil | Cómo juega |
|---|---|
| Novata | Primera vez: jutsus, objetivos, caminos y recompensas casi al azar |
| Táctica | Juega con cabeza: el golpe que más rinde, se protege ante una carga, usa toda la aldea |
| Agresiva | Busca élites, siempre el golpe más fuerte, lleva siempre trofeo |
| Cauta | Evita élites, se cura pronto, elige las opciones seguras, nunca lleva trofeo |
| Coleccionista | Va a por eventos, aprende todo lo nuevo, gasta primero en la academia |
| Pirómana / Tormenta | Construyen mazos de fuego, o de viento, rayo y sangrado |
| Mercader | Va a las tiendas y desmantela todo lo que sobra |
| Prisas | No aprende jutsus, no equipa nada y no usa la aldea |
| Apostadora | Siempre la opción arriesgada y siempre con trofeo |

## Resultados principales (60 jugadores × 10 incursiones, dos semillas)

| Perfil | Victorias | 1.ª victoria (incursión) | Nunca ganó | Llega al jefe |
|---|---|---|---|---|
| Novata | 2–7 % | 2–4 | 2–5 de 6 | 10–13 % |
| Táctica | 65–73 % | 1,3 | 0 | 83–85 % |
| Agresiva | 67–68 % | 1–2 | 0 | 73–82 % |
| Cauta | 72–78 % | 1–1,2 | 0 | 85–92 % |
| Coleccionista | 70–73 % | 1–1,8 | 0 | 85–90 % |
| Pirómana | 52–70 % | 1–1,5 | 0 | 78–87 % |
| Tormenta | 48–57 % | 1,3–2,5 | 0 | 67–75 % |
| Mercader | 68–77 % | 1–1,3 | 0 | 83–93 % |
| Prisas | 18–23 % | 3 | 0–1 de 6 | 48–52 % |
| Apostadora | 30–40 % | 1,5–1,8 | 0 | 60–63 % |

Otros datos:

- Combates: 5–7 turnos de media; el más largo, 19 turnos.
- Duración estimada de una incursión: 4–5 minutos.
- Enciclopedia tras 10 incursiones: alrededor del 85 % (55 % la Novata).

## Hallazgos

Ordenados por importancia. Cada uno indica la gravedad y una propuesta.

**Decisión (2026-12-18):** H-1, H-2 y H-3 se ajustan en la 0.4. H-4, H-5 y H-7 quedan anotados en la hoja de ruta de la 0.5.

### H-1 · Demasiado fácil para quien juega bien, casi imposible para quien empieza (Alta)

- Un jugador que piensa sus turnos gana **más del 80 % desde la primera incursión, sin la aldea**. El perfil Táctica sin aldea y sin trofeo ganó el 81–84 %, y su primera victoria llegó de media en la incursión 1,2.
- Un jugador que pulsa casi al azar gana el **5 %**, y 12 de 20 no ganaron ni una vez en 10 incursiones.
- Un experimento lo confirma: a la Táctica solo se le cambió la forma de combatir, que pasó a ser al azar, y bajó del 84 % al 14 %. **El combate es lo que decide la partida.** Eso es bueno (es un juego de habilidad), pero la distancia entre saber y no saber es enorme.
- En un roguelite, la primera victoria suele costar varias horas. Aquí llega en la primera o segunda incursión, unos 5–10 minutos.

**Propuesta.** Subir la dificultad base (vida y daño de los enemigos, sobre todo en los pisos 5–9) hasta que la Táctica sin aldea gane alrededor del 30–40 %. Que la aldea sea lo que la lleve al 70–80 %. Para quien empieza, añadir ayudas que enseñen el combate: explicar la intención «Cargando golpe» y para qué sirve Meditar, y sugerir el objetivo.

### H-2 · La aldea ayuda poco a quien ya juega bien y mucho a quien empieza, pero quien empieza apenas la mejora (Alta)

Efecto medido sobre las mismas condiciones:

| | Sin aldea | Aldea al máximo |
|---|---|---|
| Novata | 5 % | 30 % |
| Táctica | 81 % | 99 % |
| Cauta | 67 % | 80 % |

- El problema: la Novata gana **unos 12 de acero y 12 de tinta por incursión** (cae pronto), frente a unos 60 de cada uno de la Táctica. Tras 10 incursiones solo tiene la herrería en 6/15 y la academia en 2/6. Quien más necesita la aldea es quien más tarda en tenerla.

**Propuesta.** Un mínimo de recursos por incursión jugada, o premiar más los primeros pisos (por ejemplo, más acero por piso en los pisos 1–4) para que una derrota temprana también haga avanzar.

### H-3 · Llevar un trofeo es una trampa (Alta)

Ganas con trofeo frente a sin él, en el mismo perfil:

| Perfil | Con trofeo | Sin trofeo |
|---|---|---|
| Táctica | 54–68 % | 80–82 % |
| Mercader | 58–71 % | 86–89 % |
| Apostadora | 24–37 % | 55–67 % |
| Pirómana | 35–65 % | 65–78 % |
| Aldea al máximo, Táctica | 80 % | 99 % |
| Aldea al máximo, Cauta | 57 % | 80 % |

- El trofeo (mitad de estadísticas y su efecto) no compensa los +15 % de vida y daño enemigos ni las élites extra.
- **No da nada a cambio**: ni más recursos ni otra recompensa. Un jugador listo no lo llevará nunca.

**Propuesta.** Que llevar trofeo multiplique lo que ganas (por ejemplo, +50 % de acero y tinta, o una recompensa propia al vencer al jefe con trofeo). Así sería un reto voluntario con premio. Encaja con los «modificadores voluntarios» de la 0.5.

### H-4 · La tinta y el acero se acumulan sin uso (Media)

- La academia se completa hacia la incursión 6–8 y la herrería llega a 11–12 de 15 tras 10 incursiones.
- Después, la tinta se acumula sin nada en que gastarla: entre 75 y 169 de tinta sin usar al final, y 685 con la aldea al máximo. La enciclopedia añade más tinta justo cuando ya no hace falta.
- Los 6 trofeos se completan en unas 6 victorias; para quien juega bien, eso es la incursión 7–8.

**Propuesta.** Para la 0.5, pensar en gastos de final de partida: más jutsus en la academia, una segunda tanda de mejoras y cosméticos.

### H-5 · El camino, la tienda y los eventos casi no cambian el resultado (Media)

Experimento sobre la Táctica, cambiando una sola decisión cada vez (base: 84 %):

| Cambio | Victorias |
|---|---|
| Combatir al azar | 14 % |
| No aprender jutsus nunca | 35 % |
| Recompensas al azar | 72 % |
| No equipar nada | 73 % |
| Camino al azar | 82 % |
| No comprar nunca | 82 % |
| Eventos siempre arriesgados | 85 % |

- Las decisiones del mapa, la tienda y los eventos **apenas importan**. Al jugador le parecerán poco significativas.
- Además, acaba las incursiones con **unos 100 ryō sin gastar**: sobra dinero.
- Las élites dan poco premio por su riesgo: los perfiles que las buscan no ganan más.

**Propuesta.** Que el camino importe más, por ejemplo con mejores premios en las élites (botín épico, más recursos) o salas con recompensas distintas. Hacer más valiosa la tienda (objetos únicos, quitar jutsus a mejor precio) o el ryō más escaso. Que los riesgos de los eventos se noten más.

### H-6 · Kurogane y el Samurái de hierro son el muro (Informativo)

- De todas las derrotas, el **33–40 % son contra Kurogane** (piso 9) y el **20 % contra el Samurái de hierro** (élite).
- Al jefe se llega con un 75–85 % de vida (la Cauta, con un 96–99 %).
- No hay muertes en el piso 8, la fila de descanso antes del jefe.
- El jefe como reto final está bien. Si se sube la dificultad general (H-1), conviene vigilar que no se dispare aquí.

### H-7 · Equilibrio de jutsus y efectos (Bajo)

- **Jutsus.** Porcentaje de victorias cuando el jutsu está en tu mazo al final:

  | | Jutsus | Victorias |
  |---|---|---|
  | Mejor | Llamarada del dragón | 76 % |
  | Peores | Prisión de agua, Kunai explosivo, Torrente | 49–51 % |
  | Media | El resto | 55–65 % |

  La diferencia es razonable. Ningún jutsu queda sin elegir.
- **Efectos de equipo.**
  - Los más débiles: Empiezas con Guardia (`start_guard`, 48 %) y Chakra al derrotar (`kill_chakra`, 50 %).
  - El mejor: Cuerpo a cuerpo (`melee_dmg`, 78 %). Ojo: es el efecto del Tantō de la herrería a nivel 4–5, así que va unido a tener la aldea avanzada.
- **Prisas.** Sin aprender ni equipar nada, gana el 18–23 % y llega al jefe en la mitad de las incursiones. El equipo inicial (los 4 jutsus básicos y la herrería) es bastante fuerte por sí solo.

**Propuesta.** Revisar Prisión de agua, Kunai explosivo y Torrente, y los efectos `start_guard` y `kill_chakra`, cuando se toque el equilibrio.

### Sin problemas

- **Errores:** ninguno, ni ningún valor fuera de rango, en unas 6.000 incursiones.
- **Combates atascados:** ninguno. El más largo duró 19 turnos.
- **Frustración por repetición:** «3 derrotas seguidas en el mismo piso» casi solo le pasa a la Novata, la Prisas y la Apostadora.
- **Guardado:** probado aparte con la prueba de continuar y con 59 interrupciones aleatorias. Al continuar, todo sale igual.

## Tras ajustar H-1 (2026-12-18)

Prueba completa repetida con 3 semillas (60 jugadores × 10 incursiones cada una, 1.800 incursiones): **0 errores y 0 combates atascados**.

| Perfil | Antes | Después |
|---|---|---|
| Táctica | 65–73 % | 32–53 % |
| Mercader | 68–77 % | 30–38 % |
| Coleccionista | 70–73 % | 20–38 % |
| Cauta | 72–78 % | 8–30 % |
| Pirómana / Tormenta | 48–70 % | 13–32 % |
| Agresiva (siempre con trofeo) | 67–68 % | 15–27 % |
| Apostadora (siempre con trofeo) | 30–40 % | 13–18 % |
| Prisas | 18–23 % | 0–2 % |
| Novata | 2–7 % | 0–2 % |
| **Total** | 53 % | 21–23 % |

- **Dónde se cae.** Kurogane causa el 30–34 % de las derrotas y el Samurái de hierro el 19–22 %. Las derrotas se reparten por los pisos 4–7 (ningún piso supera el 24 %).
- **Lo que conviene vigilar con H-2 y H-3:**
  - La Novata y la Prisas casi no progresan.
  - Los perfiles que siempre llevan trofeo son los que más caen (H-3).
  - En 10 incursiones la curva de victorias apenas sube: la aldea se gana despacio.
- **Juego real** (con interfaz y modo automático): 4 incursiones con un perfil nuevo cayeron en los pisos 4–7. De 3 con la aldea al máximo, una venció a Kurogane (con trofeo y recursos correctos) y las otras cayeron en los pisos 7 y 9. No hubo errores en ninguna y el guardado se borró al terminar.
- **Prueba de caos:** 45 interrupciones al azar, sin errores.
- **Pistas:** su prueba pasó 8 veces seguidas.

## Tras ajustar H-2 (2026-12-18)

**Apoyo de la aldea:** +25% de recursos por cada derrota seguida en combate, hasta +100%. Mismas semillas que tras H-1 (1 y 2):

| Perfil | Acero/incursión antes | Acero/incursión después | Herrería tras 10 incursiones |
|---|---|---|---|
| Novata | 8–9 | 15–18 | 5,0–5,7 → 6,5–6,8 de 15 |
| Táctica | 33–45 | 44–51 | 8,8–10,2 → 9,8–10,7 |
| Cauta | 20–30 | 36–40 | 7,3–8,7 → 9,0–9,8 |

- Las victorias totales no cambian (21–23 %): el apoyo acelera la aldea, no regala partidas.
- 0 errores.
- **Prueba de caos:** con la nueva dificultad, cortar un combate cada segundo lo reiniciaba sin fin, porque un combate cortado vuelve a empezar, tal como está diseñado. La prueba ahora corta menos durante los combates. Con 3 semillas, 6 incursiones (una de ellas victoria), sin errores.

## Tras ajustar H-3 (2026-12-18)

**Premio por llevar trofeo:** +100% de acero y tinta, solo si vences a Kurogane con él. Medido con la aldea al máximo (20 jugadores por perfil):

| | Sin trofeo | Con trofeo, premio +50% | Con trofeo, premio +100% |
|---|---|---|---|
| Táctica: victorias | 73 % | 41 % | 44 % |
| Táctica: acero / tinta por incursión | 67 / 54 | 63 / 49 | 78 / 62 |
| Cauta: acero / tinta por incursión | 53 / 40 | 46 / 36 | 51 / 40 |

- Con +50 % llevar trofeo seguía sin compensar. Con +100 %, a quien juega bien le sale a cuenta (un 15 % más de recursos) y a quien juega con cautela, más o menos igual. Con +150 % no mejoraba más.
- Simulación completa (semillas 1 y 2): 0 errores.
- Pruebas de siempre, prueba de pistas y prueba de caos (2 incursiones, 7 interrupciones): sin errores.

## Prueba de escenarios – versión 0.5 (2026-12-19)

Antes de los ajustes H-4 y H-5, 1000 jugadores simulados (dos tandas de 500, semillas 1 y 2) con `tests/scenario_sim.gd`. Cada uno empieza con un perfil distinto y juega de 1 a 5 incursiones con una forma de jugar al azar. Los perfiles de partida son 10, repartidos por igual:

- nuevo, a medias, veterano o con Sellos;
- antiguo de la 0.3 o de la 0.4;
- con datos imposibles;
- de una versión más nueva;
- dañado con copia de seguridad;
- con una incursión guardada a medias.

El simulador sigue los pasos de `main.gd`: semillas (práctica), espíritus, skins, Sellos 0–10, trofeo llevado, guardar y continuar a mitad de incursión, abandonar desde la pausa o empezando otra, cerrar el juego y volver a leer el perfil del disco. En la aldea prueba la herrería, la academia, los espíritus, los títulos, el cobro de misiones y los Sellos. Tras cada paso comprueba que todo cuadra.

| | Total |
|---|---|
| Incursiones | 3019 (473 de práctica, 727 con trofeo, 542 en Sello 1–10) |
| Combates / eventos / compras | 15 484 / 4417 / 968 |
| Cerrar y continuar a mitad de incursión | 2263 |
| Cerrar el juego y volver (perfil leído del disco) | 1059 |
| Incursiones repetidas con la misma semilla | 454 |
| Abandonos a mitad (pausa / cerrando y empezando otra) | 15 / 35 |
| Misiones cobradas · logros concedidos | 594 · 320 |

**Fallos encontrados** (apuntados en [BUGS.md](BUGS.md)):

- **B-005 (Media):** la misma semilla no da la misma incursión con el sonido encendido o apagado. Los sonidos usan el azar general, y la tienda, el botín y las recompensas también lo usan. Confirmado en el juego real con `--run_seed`.
- **B-006 (Media):** los logros de la aldea (herrería, academia, espíritus) no se dan hasta volver a entrar en ella.
- **B-007 (Media):** cerrar el juego en el cruce tras vencer a Kurogane y pulsar *Nueva incursión* cuenta como derrota y pierde el trofeo.
- **B-008 (Leve, de diseño):** la práctica suma a la enciclopedia y a los enemigos totales, y con eso da espíritus y algunos logros (con retraso).
- **B-009 (Leve):** un perfil editado a mano o dañado a medias no se limpia: errores de script y textos como «-50 acero» o «Derrota a 0 enemigos · -2 / 0» en el tablón.

**Sin problemas:**

- La lógica es determinista. Las 454 repeticiones con la misma semilla y las mismas decisiones salieron idénticas, también tras cerrar y continuar.
- Continuar una incursión guardada recupera el mismo estado y el mismo azar de la sala. La única diferencia son decimales de la posición de los nodos del mapa (1e-16, invisible).
- Recursos al terminar (victoria, derrota, abandono), derrotas seguidas, Sellos que se abren, trofeos, skins, misiones y cobros: todo cuadra en las ~3000 incursiones.
- La práctica no cambia recursos, trofeos, victorias, récords, misiones ni Sellos.
- Los perfiles de la 0.3 y la 0.4 cargan y se juegan bien.
- El de versión nueva queda en solo lectura y no se toca en disco.
- El dañado recupera la copia.
- Las guardadas sin los campos de la 0.5 continúan bien. Las que no encajan se descartan con aviso.
- Ningún combate atascado. Vida, chakra, ryō, bolsa y jutsus siempre dentro de sus límites.
- 12 incursiones automáticas reales (3 personajes, Sellos 0–10, los 5 espíritus, skins, semillas, perfil nuevo o veterano): 0 errores.
- Con un perfil normal, ninguna pantalla de la aldea, la elección de personaje ni la pantalla final da errores. Con datos imposibles, ver B-009.

```
godot --headless --path . -s res://tests/scenario_sim.gd -- --n=500 --seed=1
godot --headless --path . -s res://tests/scenario_sim.gd -- --n=50 --only=guardada
```

**Tras corregir B-005 a B-009 (2026-12-19):**

- Dos tandas de 500 escenarios (semillas 1 y 2, 3022 incursiones): **sin errores**.
- Con la misma semilla, con sonido y sin él, la incursión sale idéntica línea a línea.
- Con el perfil de datos imposibles, ninguna pantalla da errores.
- Una prueba en el juego confirmó dos cosas: el logro de la herrería se da al momento, y cerrar en el cruce cuenta como volver a la aldea.
## Lo que la simulación no puede medir

Queda para cuando juegue gente real:

- Si se entiende la interfaz: qué significan las intenciones, las sinergias, la aldea.
- Si es divertido y dónde se aburre la gente.
- Cuánto tarda de verdad una incursión. Los 4–5 minutos son una estimación con 6 s por turno.
- En qué piso abandonaría alguien por cansancio, no por derrota.

## Cómo repetirla

```
godot --headless --path . -s res://tests/playtest_sim.gd
godot --headless --path . -s res://tests/playtest_sim.gd -- --players=20 --runs=10 --seed=5
godot --headless --path . -s res://tests/playtest_sim.gd -- --only=Táctica --set=village:nada,carry:nunca
godot --headless --path . -s res://tests/playtest_sim.gd -- --only=Novata,Táctica --maxed
```

- `--only` elige perfiles.
- `--set` cambia una decisión a todos (campos: `fight`, `path`, `reward`, `event`, `rest`, `loot`, `shop`, `village`, `carry`).
- `--maxed` empieza con la aldea al máximo.
- `--seals` sube al Sello siguiente tras cada victoria.
- No toca tus datos: los perfiles se crean en `user://playtest_sim/` y se borran al terminar.

## Economía de la 0.5: H-4 y H-5 medidos de nuevo (2026-12-19)

Antes de ajustar H-4 y H-5 se repitió la prueba de juego simulada (`tests/playtest_sim.gd`) con la 0.5. La simulación ahora también cobra misiones, compra los espíritus de pago, lleva un espíritu y puede subir de Sello al ganar (`--seals`). El informe tiene dos tablas nuevas: «Economía de la aldea (H-4)» y «Ryō (H-5)».

- **Tandas**: 3 tandas normales (semillas 1–3) y 2 subiendo de Sello (semillas 4–5), cada una de 10 perfiles × 6 jugadores × 20 incursiones (6000 incursiones en total).
- **Experimentos de H-5**: la Táctica con 30 jugadores × 10 incursiones (300 incursiones), cambiando una sola decisión cada vez.

### H-4 · Recursos de la aldea: mejor que en la 0.4, pero sigue pasando en partidas largas

- La academia (ahora 10 jutsus) se completa hacia la **incursión 12–17**, y no en la 6–8 como en la 0.4. La herrería, hacia la 13–17. Todo lo comprable (academia, herrería y los 2 espíritus de pago) queda completo hacia la **incursión 13–18**, y solo para la mitad de los jugadores que juegan bien.
- **Cuando ya no queda nada que comprar**, siguen entrando unos **130–240 de acero y tinta por incursión** sin uso. Tras 20 incursiones sobran 400–1350 de acero y 200–770 de tinta, según el perfil.
- **Las misiones** dan unos 25–30 por incursión a quien juega bien: una ayuda pequeña.
- **Subiendo de Sello**, casi nadie lo completa todo en 20 incursiones (1–3 de 6) y apenas sobra. Los Sellos alargan la progresión, pero solo para quien los usa.

### H-5 · El ryō sobra porque casi no hay tiendas

| Táctica | Victorias | Ryō gastado / incursión |
|---|---|---|
| Base | 37 % | 27 |
| No comprar nunca | 32 % | 0 |
| Camino al azar | 31 % | 22 |
| Buscar élites | 30 % | 27 |
| Buscar tiendas | 30 % | 34 |
| Eventos siempre arriesgados | 35 % | 29 |

- **Se gana mucho más ryō del que se gasta.** Quien juega bien gana unos 120–200 por incursión y gasta 15–50. Acaba con más de 100 sin gastar, y llega a Kurogane con unos 60 que ya no puede usar.
- **El motivo es que casi no hay tiendas**: se pasa por **0,5–0,7 tiendas por incursión**, incluso el perfil que las busca. El mapa da tienda en un 9 % de los nodos y solo garantiza una. Cuando se entra, se lleva de media unos 80 ryō, y en el 90 % de las visitas falta para algo que se quería.
- **Decisiones**: el camino, la tienda y los eventos ya pesan algo más que en la 0.4 (5–7 puntos frente a 0–2), pero poco.
- **Élites**: buscarlos baja las victorias (30 % frente a 37 %), así que su premio no compensa el riesgo.

**Decisión (2026-12-19):**

- **H-5, ryō**: el ryō pasa a ser más escaso (menos por combate) y las tiendas siguen como están, para que cada compra pese más.
- **H-5, élites**: mejor premio. Tras un élite, la recompensa de jutsus ofrece 4 opciones y una sube de nivel, y el objeto que sueltan es siempre raro o mejor.
- **H-4**: ofrendas a los espíritus. Cada espíritu sube a nivel 2 y 3 con acero y tinta, y su bono crece.

### Tras los ajustes (2026-12-19)

Mismas tandas: semillas 1–5, 6000 incursiones, y los experimentos de la Táctica.

**H-4 resuelto en partidas de 20 incursiones.** Con las ofrendas (unos 1800 de acero y tinta en total), casi nadie lo completa todo en 20 incursiones (0–1 de 6 jugadores por perfil) y ya no quedan incursiones en las que sobre todo. Quien juega bien hace 3–5 ofrendas. La academia y la herrería se completan un poco más tarde, hacia la incursión 14–19, porque las ofrendas compiten con ellas.

**H-5 no mejora con estos dos cambios:**

| | Antes | Ahora |
|---|---|---|
| Ryō ganado por incursión (Táctica) | 150 | 89–112 |
| Ryō gastado | 27 | 12–21 |
| Ryō sin gastar al final | 120 | 73–91 |
| Tiendas en las que falta para algo que se quería | 90 % | 94–100 % |
| Táctica sin comprar nunca | 32 % (base 37 %) | 35 % (base 34 %) |
| Táctica buscando élites | 30 % (base 37 %) | 27 % (base 34 %) |

- **Ryō más escaso**: se gasta todavía menos, porque con menos ryō se puede pagar menos en las pocas tiendas que hay (0,6 por incursión). Al final sigue sobrando ryō, porque se gana después de la última tienda.
- **Premio del élite**: no compensa el riesgo; buscar élites sigue bajando las victorias.
- **Conclusión**: el cuello de botella es que casi no hay tiendas.
- **Sin errores**: las victorias totales se quedan igual (16–17 %, con Sellos 12–13 %), y tanto las 6000 incursiones como los 1000 escenarios terminan sin errores.

### Con más tiendas (2026-12-19)

El doble de tiendas y dos garantizadas por mapa, manteniendo el ryō más escaso. Mismas tandas: semillas 1–4, 4800 incursiones, y los experimentos de la Táctica.

| Táctica | 0.4 / inicio 0.5 | Ryō escaso | + más tiendas |
|---|---|---|---|
| Tiendas por incursión | 0,6 | 0,6 | 1,0–1,1 |
| Ryō ganado | 150 | 89 | 84–97 |
| Ryō gastado | 27 (18 %) | 14 (16 %) | 21–29 (25–30 %) |
| Ryō sin gastar al final | 120 | 73 | 63–68 |
| Ryō al llegar a Kurogane | 58 | 42–48 | 30–37 |
| Victorias, base | 37 % | 34 % | 31 % |
| Victorias, sin comprar nunca | 32 % | 35 % | 32 % |
| Victorias, buscando élites | 30 % | 27 % | 31 % |
| Victorias, camino al azar | 31 % | 33 % | 30 % |

- **Economía del ryō**: mucho mejor. Se gasta el doble de lo que se gastaba con el ryō escaso y una parte mayor de lo que se gana. El que se pierde al llegar a Kurogane baja a la mitad.
- **Élites**: buscarlos ya no penaliza (31 % frente a 31 % de la base).
- **Lo que no cambia**: las decisiones de camino y tienda siguen sin mover las victorias más allá del ruido (unos ±5 puntos con 300 incursiones). Es lo mismo que mostró H-1: el combate decide la partida y lo que se compra pesa poco frente a jugar bien.
- **Totales**: 18–21 % de victorias (14 % subiendo de Sello). Sin errores en 4800 incursiones ni en 1000 escenarios.

**Decisión (2026-12-19):** H-5 se cierra en la 0.5 con estos tres cambios. Que lo que se compra pese más (una tienda más fuerte) pasa a la hoja de ruta de la 0.6.
