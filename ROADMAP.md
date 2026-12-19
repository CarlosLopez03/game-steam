# Hoja de ruta

Del prototipo (0.1) a la primera versión publicable (1.0). Cada versión se puede jugar entera al terminarla.

**Forma de trabajo:** el juego sale cuando esté terminado. Cada tarea se prueba al acabarla, y cada versión se cierra con 2 o 3 partidas completas. Los fallos encontrados se apuntan en `BUGS.md` aunque no se corrijan en el momento.

## 0.2 – Mapa y decisiones
- [x] Mapa de caminos entre pisos: elegir entre combate, élite, santuario y jefe (tienda y evento llegan con sus puntos).
- [x] Eventos con decisiones (riesgo a cambio de recompensa).
- [x] Tienda con monedas ganadas en combate.
- [x] Ajuste de dificultad con partidas reales.

## 0.3 – Botín y equipo
- [x] Estructura base de guardado de datos, con número de versión del archivo (para que las actualizaciones no rompan partidas guardadas).
- [x] Objetos con rareza (común, raro, épico, legendario).
- [x] Ranuras de equipo: arma, armadura, accesorio.
- [x] Efectos de equipo que se combinan con los jutsus.
- [x] Etiquetas (tags) de sinergia en objetos y jutsus para identificar combinaciones al instante.
- [x] Comparativa rápida de equipo (flechas verdes/rojas frente al objeto equipado).
- [x] Pantalla de pausa con resumen de build (equipo, jutsus y sinergias activas).
- [x] Textos preparados para traducir: el contenido nuevo usa claves `tr()` y los textos existentes se van pasando (sin traducir todavía).
- [x] Exportación de prueba para Windows (comprobar fuentes, sonido y rendimiento fuera del editor).
- [x] Archivo `BUGS.md` para apuntar fallos encontrados al probar.

## 0.4 – La aldea (progreso permanente)
- [x] Recursos que se conservan entre incursiones.
- [x] Herrería: mejorar equipo inicial.
- [x] Sala de trofeos: los legendarios ganados al jefe se exponen en la aldea (6 en total; el jefe solo suelta los que aún no tienes).
  - Llevar un trofeo al empezar la incursión, debilitado (solo su efecto, o sus estadísticas a la mitad).
  - Llevarlo tiene un precio: los enemigos hacen más daño y la incursión es más difícil (más vida, élites más frecuentes). Se avisa antes de elegirlo y se muestra durante la partida.
- [x] Academia: desbloquear jutsus nuevos para el sorteo.
- [x] Evolución visual de la aldea al mejorar edificios (nuevos detalles o NPCs).
- [x] Muñeco de entrenamiento (Dojo) para probar jutsus, sinergias y DPS.
- [x] Reciclaje o desmantelamiento de botín y reinicio de mejoras.
- [x] Guardado de partida y de progreso completo (incluyendo guardado automático a mitad de incursión).
- [x] Enciclopedia / Bestiario (registro de enemigos, objetos y jutsus descubiertos).
- [x] Primeras pruebas con 3 o 4 jugadores externos: dónde se atascan, qué no entienden, en qué piso abandonan. Se hicieron simuladas (60 jugadores de 10 perfiles, ver `PLAYTEST.md`), y con ellas se ajustaron la dificultad, el Apoyo de la aldea y el premio por llevar trofeo. Las pruebas con personas reales quedan para la 0.5.

## 0.5 – Contenido
- [x] Segunda zona con enemigos y jefe nuevos: Bosque de bambú encantado (pisos 10–18) tras un cruce opcional después de Kurogane; 6 comunes, 2 élites y Sayo, la Dama de la Niebla; estados nuevos Veneno y Niebla.
- [x] Jefes con fases distintas (cambian patrones de ataque o escenario al bajar de vida): Kurogane 2 fases y Sayo 3, con ataques y escenario nuevos; además, un élite despertado al azar por mapa.
- [x] Más jutsus y sinergias: 8 jutsus nuevos (4 en el sorteo y 4 en la academia), veneno y niebla para el jugador, 5 combos entre elementos y 6 jutsus definitivos (uno por elemento, desde el piso 6).
- [x] Varios personajes jugables con estilos distintos: Kaito, Akane (kunoichi del veneno, al vencer a Kurogane) y Daigo (monje de piedra, al llegar al piso 13), cada uno con estadísticas, jutsus iniciales, pasiva y 2 exclusivos. Pendientes para más adelante: invocadora de rayo y espadachín ronin.
- [x] Mascotas o espíritus acompañantes: 5 espíritus con un bono pequeño (esquiva, ryō, crítico, vida o chakra), uno a la vez, elegidos en la pestaña «Espíritus» de la aldea y visibles junto al ninja en combate; 3 por logro (vencer a Sayo, 60 entradas de la enciclopedia, 100 enemigos) y 2 de compra (150 de acero o de tinta).
- [x] Skins por mérito: 2 por personaje (paleta y adorno propios), elegidas al escoger ninja. Una por ganar con él y otra por vencer a Sayo con una condición: Kaito sin comprar en la tienda, Akane rematándola con veneno y Daigo sin descansar en santuarios.
- [x] Dificultad escalable: 10 Sellos por personaje (ganar en uno abre el siguiente), con reglas acumuladas y +10% de recursos por nivel. Se elige al escoger personaje y se combina con llevar un trofeo.
- [x] Semillas (Seeds): cada incursión tiene un código (p. ej. K7QM-2XRA) que se copia al terminar y se pega al elegir personaje para jugar la misma incursión, en modo práctica (sin recursos, trofeos ni desbloqueos).
- [x] Tablón de logros y misiones de la aldea: 30 logros con títulos, 6 adornos para la aldea y 3 skins, y 3 misiones que se cobran por acero y tinta.
- [x] ~~Integración con Steam (GodotSteam) probada~~: pasa a la 0.7, porque necesita el App ID. Queda preparado el autoload `Platform`, que marca los logros del tablón en Steam en cuanto esté GodotSteam, y la guía `STEAM.md`.
- [ ] Pruebas con jugadores externos de la nueva zona y los personajes.
- [x] Ajustes pendientes de la prueba simulada de la 0.4 (ver `PLAYTEST.md`):
  - [x] H-4: gastos de final de partida. Hecho: ofrendas a los espíritus (niveles 2 y 3); en 20 incursiones ya no sobra.
  - [x] H-5: que el camino, la tienda y los eventos importen más. Hecho: ryō más escaso, premio del élite (una opción con un nivel extra) y el doble de tiendas (dos garantizadas por mapa). Medido: el ryō ya se gasta (25–30 %) y los élites ya no penalizan. Que lo que se compra pese más pasa a la 0.6.
  - ~~H-7: reforzar Prisión de agua, Kunai explosivo y Torrente, y los efectos "Empiezas con Guardia" y "Chakra al derrotar".~~ Hecho con los jutsus nuevos.

## 0.6 – Arte, sonido y pulido (Game Feel)
- [ ] Tienda más fuerte (viene de H-5): que lo que se compra pese en la partida, con objetos épicos a la venta o un servicio potente y caro. Medir con `playtest_sim` que «no comprar nunca» gane claramente menos que la base.
- [ ] Sprites y animaciones finales.
- [ ] Animaciones espectaculares para ultimates o sinergias raras (gancho visual).
- [ ] Música por zona y efectos de sonido definitivos.
- [ ] Menú de opciones (volumen, pantalla completa, velocidad de animación).
- [ ] Feedback visual de combate: hitstop y efectos de estado más vistosos (ya hay números de daño, críticos, esquivas y temblor de pantalla).
- [ ] Telegraphing más claro antes de los ataques enemigos fuertes (ya existen las intenciones y el aviso de golpe cargado).
- [ ] Accesibilidad (modo daltónico, tamaño de texto, desactivar screen shake y dificultad asistida).
- [ ] Controles remapeables y soporte de mando (navegación por foco en toda la interfaz; pensado también para Steam Deck).
- [ ] Pantalla de resumen final (Run Summary) con botón para generar tarjeta de "Compartir Build" en imagen.
- [ ] Nombre definitivo del juego (comprobar que no esté registrado).
- [ ] Página de Steam «Próximamente» publicada para empezar a sumar listas de deseados.

## 0.7 – Beta, balance y demo
- [ ] Tutorial integrado (primera incursión corta y avisos contextuales en la aldea), con las mecánicas ya estables.
- [ ] Balance de economía, curva de dificultad y jutsus.
- [ ] Pruebas internas y externas para detectar bloqueos o sinergias rotas.
- [ ] Corrección de bugs y optimización de rendimiento (FPS en equipos básicos).
- [ ] Traducción al inglés (los textos ya están preparados desde la 0.3).
- [ ] Integración con Steam (GodotSteam) probada con el App ID del juego: logros y guardado en la nube (pasos en `STEAM.md`; el código ya avisa a través de `Platform`).
- [ ] Demo gratuita (ej. Zona 1 con 1 personaje) para conseguir listas de deseados y participar en Steam Next Fest.
- [ ] Sección de créditos, enlaces a la comunidad y botón para reportar bugs.

## 1.0 – Publicación
- [ ] Exportación final para Windows.
- [ ] Tráiler de 45–60 segundos centrado en la acción y sinergias.
- [ ] Logros y guardado en la nube activos en Steam.
- [ ] Última ronda de pruebas con jugadores y corrección de errores.

## Después del lanzamiento
- [ ] Desafío Diario con tabla de clasificación.
- [ ] Integración opcional con Twitch / Creadores (votación de eventos en el chat).
