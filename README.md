# Senda de Sombras (nombre provisional)

Roguelite ninja en 2D con combate por turnos, hecho en **Godot 4.8** (GDScript).
Cada incursión es un **mapa de caminos** de 9 pisos: eliges la ruta entre combates, élites y santuarios hasta llegar al jefe.

## Cómo jugar

1. Abre Godot 4.8 → **Importar** → elige `project.godot` de esta carpeta.
2. Pulsa **F5** (o el botón ▶).

También desde la terminal:

```powershell
godot --path D:\Personal\game-steam
```

**Controles**
- En el mapa: clic en un sello brillante para avanzar. Pasa el ratón por un sello para ver qué hay.
- Clic en un enemigo: elegir objetivo (o `Tab` para cambiarlo).
- Clic en un jutsu, o teclas `1`–`8`: usarlo.
- Pasa el ratón sobre un jutsu para ver qué hace y sobre un enemigo para ver sus estados y su próxima acción.
- `M`: silenciar o activar el sonido.

## Qué hay en el prototipo

- **Combate por turnos** con chakra, recargas, críticos y esquivas.
- **Intenciones visibles**: cada enemigo muestra qué hará en su turno (ataque, maldición, defensa, invocación o golpe cargado).
- **7 estados**: quemadura, sangrado, aturdido, marca de sombra, debilitado, guardia y chakra sellado.
- **16 jutsus** de 6 elementos con sinergias. Por ejemplo, *Vendaval cortante* propaga las quemaduras, *Kunai explosivo* las detona, *Lanza de rayo* hace el doble a objetivos con sangrado y *Marca de sombra* prepara la *Ejecución*.
- **6 enemigos**: bandido, ninja renegado, monje del sello, lobo, el élite *Samurái de hierro* y el jefe *Kurogane, el Oni*, que invoca lobos, carga golpes y entra en furia.
- **Mapa de caminos** generado al azar: 8 filas y el jefe. Los caminos se ramifican y se juntan sin cruzarse. Nodos de combate, élite (desde el piso 4), evento, tienda, santuario y jefe.
- **Santuarios**: descansar (+35% de vida) o entrenar (mejorar) un jutsu que ya tienes.
- **Eventos** (`?` en el mapa): 8 situaciones con decisiones de riesgo y recompensa. Se añaden más en `scripts/data/event_db.gd`.
- **Ryō y tienda**: ganas ryō en cada combate y lo gastas en la tienda del mapa (jutsus, entrenamiento, remedio u olvidar un jutsu). Precios y ganancias en `scripts/data/shop_db.gd`.
- **Recompensas** tras cada victoria: un jutsu nuevo o una mejora (hasta Nv 3), o seguir sin pergamino.
- **Personajes dibujados con código** con contorno de tinta, sombreado y poses (ataque, sello de manos, golpe recibido). Se pueden sustituir por sprites.
- **Sonido sintetizado** para cada acción: golpes y cortes según el arma, un sonido por elemento, curación, chakra, estados, muerte, invocación, furia, turnos, victoria y derrota. No usa archivos de audio.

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
  player_db.gd                Estadísticas iniciales del ninja
scripts/ui/                   Pantallas, vistas de luchadores y efectos
  ninja_sprite.gd             Dibujo y poses de los personajes
scripts/audio/sfx.gd          Autoload "Sfx": efectos de sonido sintetizados
tests/sim_combat.gd           Simulación de 300 incursiones para el equilibrio
tests/gallery.gd              Captura con todos los personajes y sus poses
tests/sfx_check.gd            Revisa (y exporta a .wav) los sonidos
```

La lógica (`combat_manager.gd`) no sabe nada de la interfaz: devuelve una lista de eventos (`damage`, `status`, `death`…) que `combat_screen.gd` anima en orden. Gracias a eso el combate se puede simular sin abrir el juego.

## Herramientas de prueba

```powershell
# Simular 300 incursiones con una IA sencilla (equilibrio y errores)
godot --headless --path . -s res://tests/sim_combat.gd

# Jugar una incursión completa en automático, acelerada x10
godot --headless --path . -- --autoplay --speed=10 --quit_on_end

# Abrir directamente el jefe y guardar una captura
godot --path . -- --screen=combat --floor=8 --shot=C:/temp/jefe.png --delay=3

# Abrir el mapa ya avanzado 3 pisos (otras pantallas: rest, reward, end)
godot --path . -- --screen=map --floor=3

# Abrir un evento concreto (zorro, herido, cascada, forja, duelo, pergamino, niebla, estatua)
godot --path . -- --screen=event --event=forja

# Abrir la tienda con cierta cantidad de ryō
godot --path . -- --screen=shop --gold=150

# Galería de personajes (--zoom=1.5 --only=hero,oni para ampliar)
godot --path . -s res://tests/gallery.gd -- --shot=C:/temp/galeria.png

# Revisar los sonidos y exportarlos a .wav
godot --headless --path . -s res://tests/sfx_check.gd -- --export=C:/temp/sfx
```

## Versión y planes

- Versión actual: **0.2.0** (mapa y decisiones). Los cambios de cada versión están en [CHANGELOG.md](CHANGELOG.md).
- El plan hasta la 1.0 está en [ROADMAP.md](ROADMAP.md).
