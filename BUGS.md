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

### B-004 · Aviso de objetos sin liberar al cerrar el juego
- **Fecha:** 2026-12-17 · **Versión:** 0.3 · **Gravedad:** Leve
- **Dónde:** al cerrar el programa (visto una vez en 6 sesiones de pulsaciones al azar, cerrando durante un combate)
- **Cómo reproducirlo:** no se ha conseguido a propósito (cerrar a mitad de un ataque no lo provoca).
- **Qué pasa:** la consola muestra `WARNING: 8 ObjectDB instances were leaked at exit`.
- **Qué debería pasar:** cerrar sin avisos.
- **Notas:** solo ocurre al salir del programa y no afecta a la partida. Si vuelve a salir, ejecutar con `--verbose` para ver qué objetos quedan.

### B-003 · El revisor de textos no ve los textos escritos en mayúsculas
- **Fecha:** 2026-12-17 · **Versión:** 0.3 · **Gravedad:** Leve
- **Dónde:** herramienta `tests/i18n_extract.gd`
- **Cómo reproducirlo:** escribir en una pantalla `UITheme.label("TIENDA · PISO %d" …)` sin `tr()` y ejecutar el extractor.
- **Qué pasa:** dice «TODO OK»; solo se descubre con `--lang=prueba` (el texto sale sin ‹ ›).
- **Qué debería pasar:** avisar también de esos textos.
- **Notas:** los encabezados de *Tienda* y *Evento* se escaparon así. Mientras tanto, escribir los textos en tipo oración y pasarlos a mayúsculas con `.to_upper()` después de `tr()`.

### B-002 · La fuente depende de las del sistema
- **Fecha:** 2026-12-17 · **Versión:** 0.3 · **Gravedad:** Media (para Steam)
- **Dónde:** todo el juego (`scripts/ui/ui_theme.gd`, `SystemFont` con Segoe UI → Noto Sans → Arial)
- **Qué pasa:** en Windows se ve bien, pero en Linux o Steam Deck no hay Segoe UI y el aspecto (y el ancho de los textos) cambia.
- **Qué debería pasar:** verse igual en todos los equipos.
- **Notas:** incluir una fuente libre en el proyecto (por ejemplo, de licencia OFL) que tenga tildes, ñ y los signos que usamos (ō, ✦, ◆, ▲, ▼, ‹ ›). Encaja en la 0.6 (arte y pulido).

### B-001 · Los personajes cuestan mucho de dibujar en el combate
- **Fecha:** 2026-12-17 · **Versión:** 0.3 · **Gravedad:** Leve (hoy) / Media (en equipos básicos)
- **Dónde:** combate (`scripts/ui/ninja_sprite.gd`)
- **Cómo reproducirlo:** `--screen=combat --floor=3 --fps` y comparar con el mapa.
- **Qué pasa:** una imagen del combate tarda unos 10 ms (unos 3 ms en el mapa). Cada personaje se vuelve a dibujar en cada imagen: ~1,3 ms de cálculo por personaje y ~2,4 ms en total por los contornos suavizados. En un PC normal va a más de 100 FPS, pero en una Steam Deck o un portátil básico puede quedarse justo.
- **Qué debería pasar:** 60 FPS estables en equipos básicos.
- **Notas:** opciones: redibujar los personajes 30 veces por segundo en vez de en cada imagen (no se notaría en la respiración), quitar el suavizado de los contornos, o pasar a sprites cuando haya arte definitivo. Decidir antes de tocar nada porque cambia el aspecto. Encaja en la 0.7 (optimización).

## Corregidos

| Nº | Fallo | Gravedad | Corregido en |
|----|-------|----------|--------------|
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
