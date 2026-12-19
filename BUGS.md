# Fallos

Lista de fallos encontrados al probar *Senda de Sombras*. Se apuntan **siempre**, aunque no se corrijan en el momento. Cuando se corrigen pasan a *Corregidos* con la versión en que se arreglaron (y se mencionan en [CHANGELOG.md](CHANGELOG.md)).

## Cómo apuntar un fallo

Copia esta plantilla al principio de *Abiertos* y usa el siguiente número libre:

```markdown
### B-000 · Título corto
- **Fecha:** AAAA-MM-DD · **Versión:** 0.x · **Gravedad:** Grave / Media / Leve
- **Dónde:** pantalla o situación (combate, tienda, mapa…)
- **Cómo reproducirlo:** pasos, o el comando de prueba que lo muestra (`--screen=… --floor=…`)
- **Qué pasa:** lo que se ve
- **Qué debería pasar:** lo esperado
- **Notas:** captura, causa sospechada, ideas de arreglo
```

**Gravedad**
- **Grave:** el juego se cuelga, se pierde la partida o el guardado, o no se puede seguir jugando.
- **Media:** algo funciona mal o se ve roto, pero se puede seguir (botones fuera de pantalla, reglas mal aplicadas).
- **Leve:** detalles visuales, textos o mejoras que no impiden jugar.

## Abiertos

Ninguno por ahora.

## Corregidos

| Nº | Fallo | Gravedad | Corregido en |
|----|-------|----------|--------------|
| B-010 | En el dojo, con los jutsus de la 0.5 la lista no cabía y dejaba fuera de la pantalla el trofeo, el efecto de prueba y «Entrenar». Ahora la lista se desplaza | Media | 0.5 |
| B-004 | Aviso de objetos sin liberar al cerrar el juego. No se reproduce: más de 30 cierres con `--verbose` a mitad de combate, contra jefes, en la aldea y durante partidas interrumpidas, sin fugas | Leve | 0.5 (cerrado) |
| B-003 | El revisor de textos no veía los textos en MAYÚSCULAS ni los que empiezan por ¡ o ¿. Ahora los ve, y se comprueba a sí mismo con casos de prueba | Leve | 0.5 |
| B-002 | La fuente dependía de las del sistema. Ahora el juego lleva Noto Sans (licencia OFL) con Noto Sans Symbols 2 y Symbols de respaldo | Media | 0.5 |
| B-001 | Los personajes se redibujaban en cada imagen. Ahora en reposo se redibujan 30 veces por segundo (en ataques y golpes, en cada imagen): el combate pasa de 7–10 ms a 3,8 ms por imagen | Leve | 0.5 |
| B-009 | Un perfil editado a mano o dañado a medias daba errores y mostraba «-50 acero» o misiones rotas en el tablón. Ahora se limpia al cargarlo | Leve | 0.5 |
| B-008 | Los logros de enciclopedia y los espíritus ganados en una práctica llegaban con retraso, y los enemigos de práctica contaban para la Luciérnaga. Ahora se dan al terminar la práctica, y los enemigos de práctica no cuentan | Leve | 0.5 |
| B-007 | Cerrar el juego en el cruce tras Kurogane y empezar otra incursión contaba como derrota y perdía el trofeo. Ahora cuenta como volver a la aldea | Media | 0.5 |
| B-006 | Los logros de la aldea (herrería, academia, espíritus) no se daban hasta volver a entrar en ella | Media | 0.5 |
| B-005 | La misma semilla daba otra incursión con el sonido encendido o apagado (los sonidos usaban el azar de la partida) | Media | 0.5 |
| — | En la enciclopedia, los movimientos de Niebla salían con la etiqueta «fog» sin traducir | Leve | 0.5 |
| — | Poner y quitar un objeto con vida máxima curaba gratis (de 50 a 120 de vida repitiéndolo 5 veces en la bolsa). Ahora la vida baja al quitarlo igual que subió al ponerlo | Media | 0.3 |
| — | El mapa decía «Piso 0 / 9» al empezar: contaba pisos superados con la etiqueta «Piso». Ahora dice «Pisos superados» (y la pausa, «Piso N» en combate) | Leve | 0.3 |
| — | Al abandonar desde la pausa, la pantalla final decía «Has caído en el piso N». Ahora dice «Abandonaste en el piso N» | Leve | 0.3 |
| — | En la tienda, un objeto épico o legendario con efecto alargaba su tarjeta y los botones de compra quedaban fuera de la pantalla | Media | 0.3 |
| — | El contador de rendimiento mostraba «0 MB» de memoria en el `.exe` (esa medida solo existe en el editor) | Leve | 0.3 |
| — | Los encabezados «Tienda · Piso» y «Evento · Piso» no pasaban por la traducción | Leve | 0.3 |
| — | *Equipo y bolsa* se salía de la pantalla con objetos largos (primero se arregló con desplazamiento, luego se rediseñó en tres columnas) | Media | 0.3 |
| — | Con la pausa abierta se veían los textos de la pantalla de detrás | Leve | 0.3 |
| — | En la pausa, un objeto sin estadísticas dejaba una línea vacía | Leve | 0.3 |
| — | El texto de ayuda del título decía «7 pisos» (son 9) | Leve | 0.3 |
