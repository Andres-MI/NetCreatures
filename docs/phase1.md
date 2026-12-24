# Fase 1 — Captura por IP + guardado

Alcance: Pueblo Bus (una calle larga, casas a ambos lados, la casa del jugador = base, hierba alta en los dos extremos). El profesor da la red `192.168.1.0/24` con su Router en `.1`. 4 criaturas salvajes de la Región 1, todas de clase C: 2 Física (cable, antena), 1 Enlace (switch), 1 Red (router pequeño). Sin combate: entrar en hierba alta puede lanzar un encuentro que abre directamente el diálogo de captura. Sin bola APIPA. Equipo máx. 6; Servidor ilimitado, accesible solo si la red tiene salida. Tiles 48x48 (CreativaStudio, sin modificar, convertidos a TileSet); personajes 32x48, 3 frames de paseo, 4 direcciones; movimiento por rejilla.

Reglas de redes: `docs/design.md` §4.5-4.6; formatos: `docs/data_schemas.md` §4-6. Este documento no las repite.

## 1. Datos nuevos (data/)

- `data/zones/pueblo_bus.json`: tabla de encuentros por zona de hierba: `{zone_id, encounter_rate, entries:[{species, weight}], environment?}`. Todo el balance (probabilidad por paso, pesos) aquí.
- `data/dialogues/professor_intro.json`: diálogo de inicio (entrega de red + explicación de máscara y /24).
- `data/creatures.json`: 4 especies de Región 1, `capture_requirement: class C`, `wild_levels`, sprites. Sin movimientos de combate nuevos más allá de los mínimos que el esquema exige (el learnset es obligatorio).
- `data/capture_networks.json`: solo `class_c`. `data/topics.json`: nombres en español de los temas de estadísticas.
- Sprites propios en `assets/art/` (criaturas, personaje, profesor, hierba, UI). Tiles en `assets/tilesets/` sin tocar; conversión con `tools/`.

## 2. Árbol de escenas

```
scenes/main.tscn                     Main (Node): cambia entre mundo / pantallas
scenes/world/pueblo_bus.tscn         Node2D
  TileMapLayer "Ground"              suelo, calle
  TileMapLayer "Objects"             casas, vallas, árboles (con colisión)
  TileMapLayer "Grass"               hierba alta (capa visual)
  Node2D "Doors"                     Door (Area2D): casa del jugador -> base; otras casas: cerradas
  Node2D "Npcs"                      Npc profesor (instancia de npc.tscn)
  Node2D "EncounterZones"            EncounterZone x2 (extremo oeste y este)
  Player                             instancia de player.tscn
  Camera2D                           hijo del Player, límites del mapa
scenes/world/player.tscn             CharacterBody2D (movimiento por rejilla, Tween por casilla)
  AnimatedSprite2D                   walk 4 dirs x 3 frames
  RayCast2D                          colisión con la casilla siguiente
  Area2D "Interact"                  frente al jugador (hablar / puerta)
scenes/world/npc.tscn                Node2D + AnimatedSprite2D + Area2D; export: dialogue_id
scenes/world/encounter_zone.tscn     Area2D + CollisionShape2D; export: zone_id (clave en data/zones)
scenes/ui/dialogue_box.tscn          CanvasLayer: caja de texto con avance por tecla/clic
scenes/ui/capture_dialog.tscn        CanvasLayer (ver §5)
scenes/ui/base_screen.tscn           Control a pantalla completa (ver §6)
scenes/ui/save_menu.tscn             Exportar/importar (ver §9)
scenes/ui/stats_screen.tscn          Estadísticas del alumno por tema
scenes/ui/title_screen.tscn          Nueva partida / Continuar / Importar
```

Reglas: la lógica (probabilidad de encuentro, validación, cambio de estado) no vive en las escenas; las escenas leen datos y emiten/escuchan señales. `EncounterZone` solo notifica "paso dado dentro de zona"; la tirada la hace `EncounterRoller` (clase pura en `src/capture/`, con RNG inyectable para tests).

## 3. Autoloads

| Autoload | Responsabilidad | No hace |
|---|---|---|
| `DataLoader` | Carga y valida `data/*.json` al arrancar (acumula errores `archivo > id > campo`); expone consultas `get_species(id)`, `get_network(id)`, `get_zone(id)`, `get_balance()`. | No guarda estado de partida. |
| `GameState` | Única fuente de la partida en memoria: jugador, criaturas por `uid`, equipo, almacén, redes (`devices`, `pending`, Router), inventario, flags, estadísticas. Aplica las operaciones de captura/reasignación usando `CaptureNetwork` y `CaptureRules`, y emite señales. Genera `uid` (`c_0001`...). | No toca disco ni UI. |
| `SaveManager` | Serializa/deserializa `GameState` (`save_version`, migraciones), guardado atómico (temporal + renombrar), exportar/importar (archivo y `NC1:`), copia de seguridad previa a importar. Escucha señales de `GameState` para el autoguardado. | No contiene reglas de juego. |

Los tres son tolerantes al arranque: si `DataLoader` falla, el juego muestra pantalla de error de datos (útil para el profesor que edita JSON) en vez de continuar.

## 4. Señales entre sistemas

| Emisor | Señal | Quién escucha |
|---|---|---|
| `EncounterZone` | `step_in_zone(zone_id)` | `EncounterRoller` (vía `Main`) |
| `EncounterRoller` | `encounter_triggered(species_id, level)` | `Main` -> abre `capture_dialog` |
| `Player` | `interacted(target)`; `entered_door(door_id)` | `Main`, `dialogue_box` |
| `capture_dialog` | `capture_attempted(creature_draft, ip_text)` ; `capture_cancelled` | `GameState` |
| `GameState` | `capture_resolved(result, creature_uid, details)` | `capture_dialog`, `StatsTracker` (dentro de `GameState`) |
| `GameState` | `creature_status_changed(uid)`; `network_changed(network_id)`; `team_changed`; `storage_changed` | `base_screen`, HUD, `SaveManager` |
| `GameState` | `network_exit_changed(network_id, has_exit)` | `base_screen`, `Door` (puerta de salida), HUD |
| `GameState` | `stats_changed(topic)` | `stats_screen`, `SaveManager` |
| `GameState` | `flag_changed(key)` | `SaveManager`, NPC (el profesor cambia de diálogo) |
| `SaveManager` | `saved`; `import_failed(reason_code)`; `import_ready(summary)` | `save_menu`, indicador "guardado" |

`capture_resolved.result` es el código `CaptureNetwork.AssignResult` (OK, INVALID_FORMAT, OUT_OF_RANGE, NETWORK_ADDRESS, BROADCAST_ADDRESS, GATEWAY_CONFLICT, IP_CONFLICT) o `NOT_ALLOWED` si `CaptureRules.can_capture` lo rechaza (no ocurre en Fase 1 con clase C, pero el camino existe).

## 5. Flujo de captura paso a paso

1. El jugador pisa hierba alta; cada paso en `EncounterZone` emite `step_in_zone`. `EncounterRoller` tira con `encounter_rate` de la zona; si sale, elige especie por pesos y nivel en `wild_levels`.
2. `Main` congela el movimiento y abre `capture_dialog` con la criatura salvaje (sprite, nombre, tipo, nivel) mostrada **sin red**: LED apagado, icono "sin enlace".
3. El diálogo muestra la red de captura activa (`class_c`): `192.168.1.0/24`, máscara `255.255.255.0`, gateway `192.168.1.1` (Router). Un campo de texto para la IP (cuatro octetos o una línea) y botones "Conectar" y "Dejarla".
4. Si la red no tiene Router o no tiene salida, el diálogo avisa de antemano con el icono de "sin salida" (la criatura se captura igual, pero quedará en la base; ver §7).
5. Al pulsar "Conectar": `GameState.attempt_capture(...)` comprueba `CaptureRules.can_capture`, llama a `CaptureNetwork.assign()` y aplica el resultado. Cada intento actualiza estadísticas (§8).
6. Resultado y feedback (solo consecuencias jugables y en tono neutro; nunca "incorrecto"; el texto describe lo que ocurre en la red):

| Resultado | Efecto en el juego | Feedback |
|---|---|---|
| OK | Criatura `ready`, IP registrada en `devices`. Va al equipo si hay hueco y la red tiene salida; si no, al Servidor (§7). | LED verde con icono de "enlace" (forma, no solo color), animación de la criatura "conectándose", ficha con su IP. |
| INVALID_FORMAT | No se conecta; sin consumo ni cambio de estado. | La criatura no reconoce la dirección: LED apagado y parpadeo de "sin enlace"; texto "Esa dirección no tiene el formato de una IPv4." |
| OUT_OF_RANGE | No se conecta. | LED apagado; la criatura mira a otra red. Texto "Esa IP está fuera de la red 192.168.1.0/24." |
| NETWORK_ADDRESS | No se conecta. | LED apagado; texto "Esa dirección identifica a la red entera, no a un equipo." |
| BROADCAST_ADDRESS | No se conecta. | Igual; texto "Esa dirección es la de difusión: llega a todos los equipos de la red." |
| IP_CONFLICT | **Las dos** criaturas (la nueva y la que tenía la IP) pasan a `blocked` (`ip_conflict`), salen de `devices` y entran en `pending`. | LED rojo con icono de "candado" en ambas; texto "Dos equipos con la misma IP: ninguno puede comunicarse." La criatura nueva queda capturada pero bloqueada. |
| GATEWAY_CONFLICT | Criatura `blocked` (`gateway_conflict`); **toda la red pierde la salida**. | LED rojo + candado en la criatura; el Router de la base se muestra con LED ámbar y "conflicto"; texto "La .1 es del Router: la red se ha quedado sin salida." |

7. Los errores de formato/rango/dirección permiten reintentar sin límite (ver Dudas). "Dejarla" cierra el diálogo y la criatura se va (ver Dudas).
8. Tras OK/conflicto: el diálogo cierra, `GameState` emite `team_changed` o `storage_changed` y `network_changed`; `SaveManager` autoguarda.

## 6. Pantalla de la base (`base_screen`)

Se abre al entrar en la casa del jugador. Paneles:

- **Red**: nombre, `192.168.1.0/24`, máscara en decimal punteado (`255.255.255.0`) **y** `/24` siempre juntos, gateway `192.168.1.1`, estado de salida (icono + texto "Con salida" / "Sin salida").
- **Router**: dispositivo especial con IP `.1`, LED y estado (OK / conflicto). Visible como un dispositivo más de la lista.
- **Dispositivos**: lista con icono de especie, nombre, IP y estado (`ready`: enlace; `blocked`: candado + motivo). Ordenada por IP; los bloqueados aparecen al final con la IP rechazada en gris.
- **Equipo** (6 huecos) y **Servidor** (lista con scroll). Mover equipo <-> Servidor solo si la red tiene salida; si no, los botones aparecen desactivados con el motivo ("Sin salida: el Router no responde").
- Botones: Estadísticas, Guardar/Exportar, Salir.

### Arreglar una criatura bloqueada

1. El jugador selecciona una criatura `blocked` y pulsa "Cambiar IP"; se abre el mismo campo de IP del diálogo de captura (reutilizado como componente `ip_input`).
2. `GameState.reassign_ip(uid, ip_text)` valida con `CaptureNetwork.assign()` igual que en la captura.
3. Si el resultado es OK: la criatura pasa a `ready` y, en un `ip_conflict`, **la otra criatura bloqueada también se desbloquea** (recupera la IP si está libre). Si era `gateway_conflict`, la red recupera la salida cuando no quede ningún `pending` con ese motivo.
4. Si el resultado es otro código, se muestra el mismo feedback de §5 y la criatura sigue bloqueada.
5. Cada reasignación cuenta en estadísticas (§8) y dispara autoguardado.

## 7. Red sin salida

Derivado, no guardado (`router.present == false` o algún `pending` con `gateway_conflict`):

- Las criaturas de esa red **no pueden salir de la base**: la puerta de la casa muestra el aviso "Tu equipo no puede salir: la red no tiene salida" y el jugador solo puede salir si su equipo (criaturas `ready` con red con salida) cumple la regla definida en Dudas.
- No hay acceso al Servidor ni transferencia equipo <-> Servidor.
- Una criatura capturada en el campo cuya red no tiene salida ocupa hueco de equipo (o de Servidor si el equipo está lleno) pero no puede salir de la base. Siempre aparece en la lista de dispositivos de su red, desde donde se le cambia la IP aunque el Servidor no sea accesible.

## 8. Estadísticas del alumno (temas)

Cada intento (captura o reasignación) suma `attempts` y `correct` o `errors` en `stats[topic]`, con `attempts == correct + errors`:

| Resultado | Tema | Cuenta como |
|---|---|---|
| INVALID_FORMAT | `ip_format` | error |
| OUT_OF_RANGE | `ip_range` | error |
| NETWORK_ADDRESS / BROADCAST_ADDRESS | `network_broadcast` | error |
| GATEWAY_CONFLICT | `gateway_conflict` | error |
| IP_CONFLICT | `ip_conflict` | error |
| OK | `ip_range` (propuesta; ver Dudas) | acierto |
| Resolver un bloqueo con OK | `ip_conflict` o `gateway_conflict` según el motivo | acierto |

`class_choice` y `subnetting` no se usan en la Fase 1 (solo hay red clase C). `stats_screen` muestra aciertos/errores por tema con nombre de `data/topics.json`; temas desconocidos se conservan.

## 9. Guardado

Disparadores del autoguardado (agrupados con un retardo corto para no escribir varias veces):
- Fin de captura (cualquier resultado, incluidos los bloqueos).
- Reasignación de IP.
- Cambio de equipo/Servidor.
- Entrada y salida de la base y cambio de zona.
- Cambio de flags (p. ej. `intro_done` al hablar con el profesor).
- Antes de cerrar la pestaña (`NOTIFICATION_WM_CLOSE_REQUEST` / equivalente web).

No se guarda durante un diálogo de captura abierto: se guarda al resolverse.

**Exportar/importar** (`save_menu`, accesible desde título y base; formato en `data_schemas.md` §6.1):
- Exportar: botón "Descargar archivo" (`netcreatures_<nombre>_<fecha>.json`) y cuadro de texto de solo lectura con el código `NC1:...` y botón "Copiar".
- Importar: botón "Elegir archivo" (en web, selector de archivo del navegador) y cuadro de texto para pegar el código `NC1:...`, con botón "Importar".
- Al validar: pantalla de resumen (nombre, insignias, nº de criaturas) y confirmación. Si falla, mensaje con el motivo (versión más nueva, estructura, referencias, tamaño) y la partida actual no se toca. La copia de seguridad se conserva hasta confirmar.

## 10. Orden de implementación sugerido

1. `DataLoader` + datos de 4 criaturas y zona. 2. `GameState` con operaciones de captura/reasignación (sin escenas) + tests. 3. `SaveManager` + exportar/importar + tests. 4. Mundo (mapa, jugador, NPC). 5. `capture_dialog` y `base_screen`. 6. Estadísticas y menú de guardado. 7. Export web y prueba.

## 11. Criterios de hecho (tests y verificación)

Tests GUT:
- `src/network/` (agente paralelo): todos los códigos de `AssignResult` y `can_capture`; no se duplican aquí.
- `GameState`: captura OK; cada código de error no cambia el estado; IP_CONFLICT bloquea a las dos y reasignar a una desbloquea a ambas; GATEWAY_CONFLICT quita la salida y arreglarlo la devuelve; equipo lleno envía al Servidor; sin salida bloquea transferencias; límite de 6.
- Estadísticas: cada resultado de §8 suma el tema correcto y `attempts == correct + errors`.
- `SaveManager`: guardar -> cargar idéntico; migración encadenada (con una versión sintética); guardado atómico (el temporal no sustituye al válido si falla); exportar -> importar idéntico (archivo y `NC1:`); rechazos: JSON inválido, `save_version` mayor, uid inexistente, especie inexistente, IP fuera de red, entrada > 2 MB, descompresión > 5 MB; importación fallida no altera `GameState`.
- `EncounterRoller`: con RNG fijo respeta tasa y pesos.
- Datos: `DataLoader` carga todo sin errores; los sprites referenciados existen.

Verificación manual y web:
- Se capturan las 4 criaturas (una por clase de resultado relevante).
- El conflicto de IP bloquea y se arregla desde la base; el conflicto con `.1` quita la salida y se arregla.
- La partida sobrevive a recargar la página (IndexedDB) y a exportar -> importar (archivo y código).
- Exportación web probada servida por HTTP; nota en `docs/changelog.md`; `network-validator` sobre textos de feedback y datos de redes.

## Decisiones provisionales (para probar; el usuario puede cambiarlas)

Valores numéricos en `data/balance.json`.

1. **Huida**: 3 IP fallidas en un mismo encuentro → la criatura huye. "Dejarla" la deja ir. En ambos casos puede volver a aparecer.
2. **Feedback**: reacción visual + texto corto y neutro de §5 (textos en `data/dialogues/capture_feedback.json`).
3. **Acierto**: un OK suma en el tema nuevo `ip_assignment` ("Asignar IP").
4. **Red sin salida**: el jugador puede salir de la base; las criaturas de esa red no.
5. **Equipo lleno**: la criatura va al Servidor. Si el equipo está lleno y la red no tiene salida, no se puede capturar (aviso en el diálogo).
6. **Bloqueada**: ocupa hueco del equipo (máx. 6) pero se queda en la base hasta arreglarla.
7. **Especies**: repetibles.
8. **Profesor**: solo entrega la red; el Router está operativo desde el inicio.

Arte: **placeholders** (formas de color con la inicial) para criaturas, jugador y NPC hasta decidir el estilo.

## 12. Contrato de API entre núcleo y escenas

Para trabajar en paralelo. Los nombres son vinculantes; los detalles internos, libres.

**`GameState`** (autoload)
- Señales: `capture_resolved(result: String, uid: String, details: Dictionary)`, `creature_status_changed(uid)`, `network_changed(network_id)`, `network_exit_changed(network_id, has_exit)`, `team_changed`, `storage_changed`, `stats_changed(topic)`, `flag_changed(key)`.
- `new_game(player_name: String)`; `player_name`, `player_pos: Vector2i`, `team: Array[String]` (uids), `storage: Array[String]`.
- `attempt_capture(species_id, level, ip_text) -> Dictionary` → `{result, uid, message, fled}`. `result` en texto: `"OK"`, `"INVALID_FORMAT"`, `"OUT_OF_RANGE"`, `"NETWORK_ADDRESS"`, `"BROADCAST_ADDRESS"`, `"IP_CONFLICT"`, `"GATEWAY_CONFLICT"`, `"NO_SPACE"`, `"NOT_ALLOWED"`. `message`: texto neutro en español. `fled`: true si se agotaron los intentos.
- `start_encounter(species_id, level)` / `end_encounter()`: reinicia el contador de intentos.
- `can_capture_now() -> Dictionary` → `{ok, reason}` (hueco en equipo o Servidor accesible).
- `reassign_ip(uid, ip_text) -> Dictionary` → `{result, message}`.
- `get_creature(uid) -> Dictionary` → `{uid, species, name, level, ip, status ("ready"|"blocked"), reason, network_id}`.
- `get_network_view(network_id := "home") -> Dictionary` → `{id, name, cidr, mask, gateway, has_exit, router_status ("ok"|"conflict"), devices: [get_creature...]}`.
- `active_network_id() -> String`; `has_exit(network_id) -> bool`.
- `move_to_storage(uid) -> bool`; `move_to_team(uid) -> bool` (false sin salida o equipo lleno).
- `get_flag(key, default)`, `set_flag(key, value)`; `stats: Dictionary` `{topic: {attempts, correct, errors}}`.

**`SaveManager`** (autoload): `has_save()`, `save_now()`, `load_game() -> bool`, `request_autosave()`, `export_code() -> String` (`NC1:`), `export_json() -> String`, `import_text(text) -> Dictionary` `{ok, reason, summary}` (no toca la partida), `confirm_import() -> bool`. Señales `saved`, `import_failed(reason)`, `import_ready(summary)`.

**`EncounterRoller`** (`src/capture/encounter_roller.gd`, clase pura): `roll(zone: Dictionary, rng: RandomNumberGenerator) -> Dictionary` → `{}` o `{species, level}`.

**`DataLoader`**: añade `get_zone(id)`, `get_dialogue(id)`, `get_feedback(result) -> String`.
