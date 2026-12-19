# Integración con Steam (para la 0.7)

El juego ya avisa a Steam de los logros a través del autoload **Platform** (`scripts/platform/platform.gd`). Sin Steam no hace nada, así que el juego funciona igual. Para activarlo hace falta lo que sigue; se hará en la 0.7, antes de la demo.

## 1. App ID
1. Pagar Steam Direct y crear la app en Steamworks.
2. Poner el App ID en `Platform.APP_ID`.
3. Crear un `steam_appid.txt` con el App ID junto al ejecutable, solo para probar fuera de Steam. No se sube a Steam.

## 2. GodotSteam
- Instalar la versión **GDExtension** de GodotSteam para Godot 4.8 (desde la AssetLib o su web oficial) en `addons/godotsteam`.
- `Platform` lo detecta solo con `Engine.has_singleton("Steam")`, arranca con `steamInitEx` y llama a `run_callbacks` en cada fotograma.
- Para probar sin Steam aunque esté instalado: `--no_steam`.

## 3. Logros
- En Steamworks → Estadísticas y logros, dar de alta los 30 logros con estos nombres de API (`Platform.steam_name`). Los iconos se harán en la 0.6.
- Al conseguir un logro en el tablón, `Save` emite `achievements_unlocked` y `Platform` lo marca. Al arrancar se vuelven a marcar todos los que ya tienes, para cubrir los conseguidos sin conexión o antes de Steam.
- Si se añade o cambia un logro en `achievement_db.gd`, hay que darlo de alta aquí también.

| Nombre de API | Logro | Condición |
|---|---|---|
| `ACH_PRIMERA_VICTORIA` | Primera victoria | Gana una incursión. |
| `ACH_PISO_10` | Hacia el bosque | Llega al piso 10. |
| `ACH_SAYO` | Niebla disipada | Vence a Sayo, la Dama de la Niebla. |
| `ACH_VICTORIAS_10` | Diez victorias | Gana 10 incursiones. |
| `ACH_SAYO_5` | Señor del bosque | Vence a Sayo 5 veces. |
| `ACH_INCURSIONES_25` | Incansable | Termina 25 incursiones. |
| `ACH_KILLS_100` | Cien enemigos | Derrota a 100 enemigos. |
| `ACH_KILLS_500` | Quinientos enemigos | Derrota a 500 enemigos. |
| `ACH_KILLS_1500` | Mil quinientos enemigos | Derrota a 1500 enemigos. |
| `ACH_ELITES_10` | Cazador de élites | Vence a 10 élites. |
| `ACH_ELITES_50` | Rompeélites | Vence a 50 élites. |
| `ACH_GANA_KAITO` | Fuego que no se apaga | Gana una incursión con Kaito. |
| `ACH_GANA_AKANE` | Veneno lento | Gana una incursión con Akane. |
| `ACH_GANA_DAIGO` | La montaña no se mueve | Gana una incursión con Daigo. |
| `ACH_GANA_TRES` | Tres caminos | Gana una incursión con cada personaje. |
| `ACH_SAYO_TRES` | Tres nieblas | Vence a Sayo con cada personaje. |
| `ACH_SELLO_1` | Primer sello | Gana una incursión con el Sello 1. |
| `ACH_SELLO_3` | Tres sellos | Gana una incursión con el Sello 3. |
| `ACH_SELLO_5_KAITO` | Kaito, quinto sello | Gana con Kaito con el Sello 5. |
| `ACH_SELLO_5_AKANE` | Akane, quinto sello | Gana con Akane con el Sello 5. |
| `ACH_SELLO_5_DAIGO` | Daigo, quinto sello | Gana con Daigo con el Sello 5. |
| `ACH_SELLO_10` | Décimo sello | Gana una incursión con el Sello 10. |
| `ACH_FORJA_1` | Pieza maestra | Sube una pieza de la herrería al nivel máximo. |
| `ACH_FORJA_3` | Equipo legendario | Sube las tres piezas de la herrería al nivel máximo. |
| `ACH_ACADEMIA` | Biblioteca completa | Aprende todos los jutsus de la academia. |
| `ACH_TROFEOS` | Sala llena | Consigue los 6 trofeos de Kurogane. |
| `ACH_CODEX_MITAD` | Medio libro | Completa la mitad de la enciclopedia. |
| `ACH_CODEX_TODO` | El libro entero | Completa la enciclopedia. |
| `ACH_ESPIRITUS` | Santuario lleno | Consigue los 5 espíritus acompañantes. |
| `ACH_SKINS_6` | Armario ninja | Consigue 6 skins. |

## 4. Guardado en la nube (Steam Auto-Cloud)
- No necesita código. En Steamworks → Nube de Steam, activar la Nube automática con unos 5 MB por usuario.
- **Raíz**: `WinAppDataRoaming`.
- **Subcarpeta**: `Godot/app_userdata/Senda de Sombras/save`.
- **Patrones**: dos reglas, sin subcarpetas: `profile.json` para el perfil y `run.save` para la incursión en curso. No hace falta subir los `.bak` ni los `.tmp`.
- Si antes se activa `application/config/use_custom_user_dir` (para que la carpeta sea `%APPDATA%\Senda de Sombras`), hay que cambiar la subcarpeta a juego.
- El guardado ya es seguro: se escribe a un `.tmp` y se renombra, y queda una copia `.bak`. Así la nube nunca sube un archivo a medias.

## 5. Comprobar
- Ejecutar con Steam abierto. Conseguir un logro, por ejemplo ganar una incursión, y ver que aparece en Steam.
- Borrar la carpeta del perfil y arrancar: la nube la descarga y `Platform` vuelve a marcar los logros.