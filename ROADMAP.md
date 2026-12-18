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
- [ ] Segunda zona con enemigos y jefe nuevos.
- [ ] Jefes con fases distintas (cambian patrones de ataque o escenario al bajar de vida).
- [ ] Más jutsus y sinergias.
- [ ] Varios personajes jugables con estilos distintos.
- [ ] Mascotas o espíritus acompañantes (cosméticos o con bonos mínimos en la aldea).
- [ ] Skins o cosméticos desbloqueables por mérito (completando retos difíciles).
- [ ] Sistema de dificultad escalable (modificadores voluntarios tras ganar una incursión).
- [ ] Semillas (Seeds): jugar o compartir una incursión concreta.
- [ ] Tablón de logros y misiones de la aldea con recompensas extra o cosméticos.
- [ ] Integración con Steam (GodotSteam) probada: logros y guardado en la nube.
- [ ] Pruebas con jugadores externos de la nueva zona y los personajes.
- [ ] Ajustes pendientes de la prueba simulada de la 0.4 (ver `PLAYTEST.md`):
  - H-4: gastos de final de partida; la academia se completa hacia la incursión 6–8 y luego sobran tinta y acero.
  - H-5: que el camino, la tienda y los eventos importen más; élites con mejor premio, tienda más valiosa o ryō más escaso (se acaba con ~100 ryō sin gastar).
  - H-7: reforzar Prisión de agua, Kunai explosivo y Torrente, y los efectos "Empiezas con Guardia" y "Chakra al derrotar".

## 0.6 – Arte, sonido y pulido (Game Feel)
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
