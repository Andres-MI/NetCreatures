# Esquemas de datos — NetCreatures

Formatos JSON de `data/` y del guardado. Claves en inglés, textos para el alumno en español. Cada archivo lleva `"schema": 1` en la raíz; el `DataLoader` rechaza versiones desconocidas. Notación: **R** = requerido, **O** = opcional. Los ids son `snake_case` (`^[a-z][a-z0-9_]*$`), únicos dentro de su archivo. Todo error de validación se acumula y se informa con `archivo > id > campo` (el `DataLoader` no se detiene en el primero). Referencias cruzadas (move en learnset, red en criatura) se validan tras cargar todos los archivos. Valores de balance: solo en `balance.json`, `moves.json` y `creatures.json`, nunca en código.

## 1. `data/type_chart.json`

```json
{ "schema": 1,
  "types": [
    {"id": "physical", "layer": 1, "name_es": "Física"},
    {"id": "datalink", "layer": 2, "name_es": "Enlace"},
    {"id": "network", "layer": 3, "name_es": "Red"},
    {"id": "transport", "layer": 4, "name_es": "Transporte"},
    {"id": "application", "layer": 7, "name_es": "Aplicación"}],
  "effectiveness": {
    "physical":    {"physical":1,"datalink":2,"network":1,"transport":0.5,"application":1},
    "datalink":    {"physical":0.5,"datalink":1,"network":2,"transport":1,"application":1},
    "network":     {"physical":1,"datalink":0.5,"network":1,"transport":2,"application":1},
    "transport":   {"physical":2,"datalink":1,"network":0.5,"transport":1,"application":1},
    "application": {"physical":1,"datalink":1,"network":1,"transport":1,"application":1}}}
```

| Campo | Tipo | Req. | Regla |
|---|---|---|---|
| `types[].id` | string | R | Exactamente los 5 ids del ejemplo (el código los conoce). |
| `types[].layer` | int | R | 1, 2, 3, 4 o 7. Único. **5 y 6 prohibidos** (no son tipos). |
| `types[].name_es` | string | R | No vacío. |
| `effectiveness[atk][def]` | number | R | Matriz completa 5×5 (sin celdas ausentes ni claves extra). Solo `0.5`, `1` o `2`. **Nunca 0** (sin inmunidades). |

Reglas extra: la fila `application` y la columna `application` valen todo `1` (neutral). No se valida el ciclo 4→1: es regla de juego, no de redes.

## 2. `data/balance.json`

```json
{ "schema": 1,
  "stab": 1.5,
  "damage": {"level_mult": 2, "level_div": 5, "level_add": 2, "divisor": 50, "flat_add": 2},
  "stat_stage": {"min": -6, "max": 6, "base": 2},
  "stat_formula": {"hp_level_add": 10, "other_add": 5, "base_div": 100},
  "combat": {"max_moves": 4, "team_max": 6, "min_accuracy": 1, "ai_best_move_chance": 0.75},
  "experience": {"win_per_foe_level": 10, "next_level_per_level": 30, "max_level": 100},
  "capture": {"apipa_failure_rate": 0.5, "dhcp_reservation_failure_rate": 0.0},
  "state_defaults": {"shield_turns": 3, "interference_accuracy_mult": 0.75}}
```

| Campo | Tipo | Regla |
|---|---|---|
| `stab` | number | R. ≥ 1. Multiplica si el tipo del movimiento ∈ tipos de la criatura. |
| `damage.*` | int | R. Constantes de `floor(((level_mult·Nivel/level_div + level_add)·Potencia·Atk/Def)/divisor + flat_add)·efectividad·STAB`. `divisor` > 0, `level_div` > 0. |
| `stat_stage` | obj | R. `min`<0<`max`. Multiplicador de un escalón `s`: `max(base, base+s) / max(base, base-s)`. Sirve para atk, def, spd, evasion y precisión. |
| `stat_formula` | obj | R. Cómo pasar stat base a stat de nivel (propuesta, ver Dudas): `hp = floor(2·base·N/base_div)+N+hp_level_add`; resto `floor(2·base·N/base_div)+other_add`. |
| `combat.max_moves` | int | R. 1–8 (design: 4). `team_max` int ≥ 1. `ai_best_move_chance` 0–1: probabilidad de que el rival elija el movimiento con más daño esperado; si no, elige al azar. |
| `experience.*` | int | R. ≥ 1. Al ganar se obtienen `win_per_foe_level · nivel del rival` puntos; subir desde el nivel N cuesta `next_level_per_level · N`. `max_level` ≤ 100. |
| `capture.apipa_failure_rate` | number | R. 0–1 (propuesta 0.5). Es la **única** fuente: `capture_networks.json` lo referencia (§5). |
| `state_defaults.*` | | O. Valores por defecto de estados (duración de escudos) y de condiciones de entorno: `interference_accuracy_mult` (×0,75) multiplica la precisión de los movimientos `affected_by: ["interference"]` mientras el entorno tiene `interference`. Un movimiento puede sobrescribir con sus params los de estados. |

## 3. `data/moves.json`

Raíz: `{"schema": 1, "moves": [ ... ]}`.

| Campo | Tipo | Req. | Regla |
|---|---|---|---|
| `id` | string | R | Único. |
| `name` | string | R | Nombre en juego; debe desambiguar siglas repetidas ("FTP (cable)" / "FTP (protocolo)"). |
| `type` | string | R | Id de `type_chart`. La capa se deriva de él (no se duplica). |
| `role` | enum | R | `attack`, `status`, `defense`, `info`. Un movimiento mixto (STP, Wi-Fi) usa el rol principal y lleva varios efectos. |
| `power` | int | R | 0–200. Debe ser >0 si hay un efecto `damage`/`delayed_damage`/`two_turn_charge` con daño; 0 en caso contrario. |
| `accuracy` | int o null | R | 1–100, o `null` = nunca falla (no depende de evasión). |
| `uses` | int | R | 1–40 (PP). |
| `priority` | int | O (0) | -3…+3. |
| `port` | int o array | O | 1–65535. Si el protocolo no usa puerto, se omite. |
| `affected_by` | array enum | O | Condiciones de entorno que degradan este movimiento (`["interference"]` en UTP y Wi-Fi). Ausente en FTP, STP y fibra: así son inmunes a la Interferencia del lugar. |
| `encrypted` | bool | O (false) | `true`: no se puede revelar ni copiar (HTTPS). |
| `sniffable` | bool | O (false) | `true`: el Sniffer puede copiarlo si fue el último movimiento del rival (HTTP, FTP protocolo). Si `encrypted`, debe ser `false`. |
| `real_function` | string | R | Función real en español (para la ficha). No vacío. |
| `teaches` | string | R | Qué enseña. No vacío. |
| `is_metaphor` | string | O | Si hay metáfora de juego, explicación honesta para la ficha. Obligatorio si algún efecto es regla de juego sin base técnica. |
| `miss_text` | string | O | Frase que se añade cuando el movimiento falla (UDP: "no lo reenvía"). |
| `field_use` | obj | O | `{"kind": "detect_hidden"\|"show_route"\|"travel_by_name"\|"tunnel_disguise", "badge": "<id>", "text": "..."}`. `badge` debe existir como insignia conocida (id string). |
| `effects` | array | R | Puede ser `[]` solo si `role` = `defense`/`status` sin efecto aún (no válido en MVP: mínimo 1). Se ejecutan en orden. |

Cada efecto: `{"kind": "<kind>", "params": { ... }, "target": "self"|"foe"}` (`target` por defecto según la tabla). Kind desconocido o param ausente/extra = error de carga. Campo común opcional `chance` (0–100, por defecto 100) en cualquier efecto.

### 3.1 Catálogo de `kind` (cubre todo design.md §3.2)

| kind | params | Target | Uso |
|---|---|---|---|
| `damage` | `{}` (usa `power` del movimiento) | foe | UTP, Ethernet, IPv4, HTTP, UDP… |
| `two_turn_charge` | `{charge_text, hit_never_misses: bool}` | foe | TCP, FTP protocolo. Turno 1 sin daño; turno 2 daño del movimiento. |
| `delayed_damage` | `{delay_turns: int≥1}` | foe | SMTP (1). Daño en N turnos, no modificable por el movimiento siguiente. |
| `reveal` | `{what: "type"\|"hp"\|"moves"\|"weakness"\|"moves_of_layers", layers?: [int]}` | foe | `layers` solo con `moves_of_layers` (Escaneo: `[4,7]`). Los movimientos `encrypted` o con estado Cifrado no se revelan. |
| `stat_stage` | `{stat: "atk"\|"def"\|"spd"\|"evasion"\|"accuracy", stages: int ≠0 en -6…6}` | self/foe | ARP, STP, Control de flujo, VPN. |
| `apply_state` | `{state: "encrypted"\|"dns_cache"\|"firewall", turns: int≥1}` | self/foe | VPN, DNS. La Interferencia **no** es un estado aplicable: es una condición de entorno (§3.3). |
| `clear_states` | `{which: "negative"\|["state ids"]}` | self | Spanning Tree (`"negative"`). |
| `immune_to_state` | `{state: id\|"negative", turns}` | self | Spanning Tree. |
| `block_layer` | `{turns, layer: "choose"\|<capa 1-7>}` | self | Firewall: `choose` = el alumno elige la capa al usarlo; bloquea ataques de esa capa. |
| `block_move` | `{pick: "seen_by_player"}` | foe | ACL: solo entre los movimientos ya revelados al jugador. |
| `reduce_damage` | `{multiplier: 0<x<1, turns?: int, hits?: int}` | self | VLAN (`0.5`, `turns:1`), Proxy (`0.5`, `hits:1`). Al menos uno de `turns`/`hits`. |
| `priority_boost` | `{moves: int≥1, turns?: int}` | self | DNS (`moves:2`): tus próximos N movimientos van primero. |
| `retry_last_if_missed` | `{never_misses: bool, except_moves: [move ids]}` | self | Retransmisión (`except_moves:["udp"]`). Si el último falló y no está en la lista, se repite. |
| `copy_last_if_unencrypted` | `{}` | self | Sniffer: si el último movimiento del rival es `sniffable`, lo tienes para el siguiente turno. |
| `nat_reply_only` | `{turns}` | self | NAT. Estado `nat`: los ataques del rival solo impactan si tú atacaste el turno anterior. |
| `fails_against_state` | `{state: "nat"}` | foe | ICMP, Escaneo: el movimiento falla del todo. |
| `ignore_evasion` | `{}` | foe | IPv6. |
| `ignore_state` | `{state: "nat"}` | foe | IPv6 ignora NAT (el estado no lo afecta). |
| `heal_lost_hp` | `{of: "last_turn_damage", fraction: 0<x≤1}` | self | IMAP. |

Un kind nuevo requiere código; un movimiento nuevo con kinds existentes es solo datos. El motor ignora `power` si no hay efecto de daño, pero el validador lo exige coherente.

### 3.2 Ejemplos

```json
{"id":"utp","name":"UTP","type":"physical","role":"attack","power":50,"accuracy":100,"uses":25,
 "affected_by":["interference"],
 "real_function":"Cable de pares trenzados sin apantallar, el más habitual en redes locales.",
 "teaches":"Sin apantallar es sensible a interferencias.",
 "effects":[{"kind":"damage","params":{}}]}

{"id":"wifi","name":"Wi-Fi","type":"physical","role":"attack","power":45,"accuracy":80,"uses":15,
 "affected_by":["interference"],
 "real_function":"Medio compartido por radio: otras redes y aparatos (microondas, canales solapados) interfieren.",
 "teaches":"El aire es un medio compartido.",
 "is_metaphor":"La precisión del 80 % es una regla de juego.",
 "effects":[{"kind":"damage","params":{}}]}

{"id":"tcp","name":"TCP","type":"transport","role":"attack","power":90,"accuracy":100,"uses":10,"port":null,
 "real_function":"Conexión en tres pasos (SYN, SYN-ACK, ACK) y entrega garantizada.",
 "teaches":"TCP establece conexión y confirma lo recibido.",
 "effects":[{"kind":"two_turn_charge","params":{"charge_text":"SYN → SYN-ACK","hit_never_misses":true}}]}

{"id":"sniffer","name":"Sniffer","type":"datalink","role":"info","power":0,"accuracy":100,"uses":10,
 "real_function":"Captura el tráfico que pasa por la red (como Wireshark).",
 "teaches":"Lo que va sin cifrar se puede leer: por eso se cifra.",
 "effects":[{"kind":"reveal","params":{"what":"moves"}},{"kind":"copy_last_if_unencrypted","params":{}}]}

{"id":"nat","name":"NAT","type":"network","role":"defense","power":0,"accuracy":null,"uses":8,
 "real_function":"Traduce direcciones privadas a públicas y solo deja entrar respuestas a conexiones iniciadas desde dentro.",
 "teaches":"Desde fuera no se ve la red interna.",
 "is_metaphor":"En el juego 'atacar' cuenta como iniciar conexión; es una analogía.",
 "effects":[{"kind":"nat_reply_only","params":{"turns":3}}]}
```
(`port` se omite si no aplica; en TCP real no hay un único puerto, por eso no se pone.)

Validaciones de `moves.json`: `type` existe; `power`/`accuracy` en rango; `kind` y params del catálogo exactos; `stat` y `state` en sus enums; `except_moves` y referencias a move existen; `sniffable` y `encrypted` no a la vez; `role: attack` exige un efecto con daño; `role: info` exige `reveal`; `uses`≥1; `port` entero en rango.

### 3.3 Entorno del combate (`environment`)

Un combate puede tener condiciones activas del lugar. Se declara en los datos que definen el combate (zonas de encuentros en `data/zones/*.json` y combates de gimnasio), no en el movimiento:

```json
"environment": {"conditions": ["interference"], "description_es": "Sala de máquinas: motores y fluorescentes."}
```

| Campo | Tipo | Req. | Regla |
|---|---|---|---|
| `environment.conditions` | array enum | O (`[]`) | Sin repetidos. De momento solo `"interference"`. Valor desconocido = error de carga. |
| `environment.description_es` | string | O | Texto para el alumno (causa real: motores, fluorescentes, cables de corriente). |

Efecto: mientras `interference` está activa, la precisión de los movimientos con `affected_by` que la incluya se multiplica por `balance.state_defaults.interference_accuracy_mult`. Los demás no se alteran. Validación: toda condición del entorno debe estar en el enum; todo valor de `affected_by` debe ser una condición conocida.

### 3.4 Textos del combate: `data/battle_text.json`

`text`: una frase por cada evento del motor (las claves obligatorias están en `DataLoader.BATTLE_TEXT_KEYS`). `stats`: nombre en español de cada estadística. Huecos disponibles: `{name}`, `{foe}`, `{move}`, `{value}`, `{text}`, `{stat}`, `{types}`.

Kinds con código en la Fase 2 (`BattleEngine.SUPPORTED`): `damage`, `two_turn_charge`, `reveal` (`type`, `hp`), `stat_stage`, `reduce_damage`, `priority_boost`. Un test falla si un movimiento usa otro.

## 4. `data/creatures.json`

Raíz: `{"schema": 1, "creatures": [ ... ]}`.

```json
{"id":"routo","name":"Routo","types":["network"],"region":1,"rare":false,
 "base_stats":{"hp":45,"atk":40,"def":50,"spd":35},
 "learnset":[{"level":1,"move":"ipv4"},{"level":1,"move":"icmp"},{"level":8,"move":"firewall"}],
 "wild_levels":[3,6],
 "capture_requirement":{"kind":"class","min_class":"C"},
 "sprite":{"front":"routo_front","icon":"routo_icon"},
 "description":"Texto breve en español."}
```

| Campo | Tipo | Req. | Regla |
|---|---|---|---|
| `id`, `name` | string | R | `name` original (sin PI ajena). |
| `types` | array | R | 1 o 2 ids de `type_chart`, sin repetir. |
| `region` | int | R | 1–4 en datos; MVP solo 1. |
| `rare` | bool | R | `true`: no capturable con APIPA. |
| `base_stats` | obj | R | `hp`,`atk`,`def`,`spd` enteros 1–255, sin claves extra. La evasión no es stat base: parte en escalón 0 (ver Dudas). |
| `learnset` | array | R | `{level 1–100, move}`; `move` existe; sin duplicados; ≥1 movimiento a nivel 1; no más de `max_moves` a nivel 1 (los demás se aprenden al subir). Cada criatura debe poder tener un movimiento de ataque. |
| `wild_levels` | [min,max] | O | 1–100, min≤max. |
| `capture_requirement` | obj | R | `{"kind":"class","min_class":"C"\|"B"\|"A"}` `{"kind":"subnet","network":"192.168.10.64","prefix":26}` o `{"kind":"min_hosts","min_hosts":50}` (solo Regiones 3-4). En `min_hosts`: entero ≥2; la red elegida es válida si `2^(32-prefix) - 2 >= min_hosts` (p. ej. 50 → /26 = 62 vale, /27 = 30 no); la clase no se tiene en cuenta. En `subnet`: `network` IPv4 válida, `prefix` 16–30 (rango pedagógico; ver Dudas), `network` alineada al prefijo (bits de host a 0) y dentro de RFC 1918. Si existe en `capture_networks` una red `subnet` idéntica, debe coincidir. |
| `sprite` | obj | R | `front` (obligatorio) e `icon`; ids de `assets/art/`. Solo se valida que sean string; la existencia del archivo se comprueba con un test de datos. |
| `description` | string | R | Español, no vacío. |

Regla: una criatura `rare` nunca tiene que ser capturable por APIPA; el resto lo es siempre (no hay campo, se deduce).

## 5. `data/capture_networks.json`

Raíz: `{"schema": 1, "networks": [ ... ]}`.

```json
{"id":"class_c","name":"Red clase C","kind":"class","class":"C",
 "network":"192.168.1.0","prefix":24,"gateway":"192.168.1.1",
 "region_unlocked":1,"failure_rate":0.0,"needs_router":true,
 "description":"Solo cambia el último octeto."}

{"id":"apipa","name":"Bola APIPA","kind":"apipa","class":null,
 "network":"169.254.0.0","prefix":16,"gateway":null,
 "region_unlocked":1,"failure_rate":"@balance.capture.apipa_failure_rate","needs_router":false,
 "description":"Sin servidor DHCP: el equipo se autoasigna una 169.254.x.x."}
```

| Campo | Tipo | Req. | Regla |
|---|---|---|---|
| `id`, `name` | string | R | |
| `kind` | enum | R | `class`, `subnet`, `cidr`, `apipa`, `dhcp_reservation`. `cidr` (Regiones 3-4): bloque de cualquier tamaño (p. ej. `172.16.32.0/20`, `10.4.0.0/22`), `class: null`, prefijo 16–30, red alineada y dentro de RFC 1918; sirve para requisitos `min_hosts`. Se trata como `subnet` en `gateway` (`network+1`) y solapamientos. |
| `class` | "A"\|"B"\|"C"\|null | R | Solo `kind=class` lo lleva no nulo. Coherencia: C→/24, B→/16, A→/8. |
| `network` | IPv4 string o null | R | `null` solo en `dhcp_reservation`. Dirección **de red** del prefijo (bits de host a 0). `class`/`subnet`/`cidr`: dentro de RFC 1918 (`10/8`, `172.16/12`, `192.168/16`). `apipa`: exactamente `169.254.0.0`. |
| `prefix` | int o null | R | `class`: 8, 16 o 24 según clase; `subnet`/`cidr`: 16–30; `null` solo en `dhcp_reservation`. `apipa`: 16. |
| `gateway` | IPv4 o null | R | Almacenada explícita. Para `class`/`subnet`/`cidr` **debe ser `network+1`** (convención del juego, no obligación técnica; el validador la exige para mantener coherente la regla `.1`) y host utilizable. `null` en `apipa` y `dhcp_reservation`. |
| `region_unlocked` | int | R | 1–4. Clase C→1, B→2, A→3 por design; no se fuerza. |
| `failure_rate` | number o string | R | 0–1. Solo `apipa` puede ser >0. Puede ser el literal `"@balance.capture.apipa_failure_rate"`, que el loader resuelve (una sola fuente del valor). |
| `needs_router` | bool | R | `true` en class/subnet; `dhcp_reservation` indica Router con DHCP (Región 4), tratado como regla de juego. |
| `description` | string | R | |

Validaciones extra: ids únicos; no hay dos redes `class` con la misma letra; las redes class/subnet propias no se solapan entre sí; `dhcp_reservation` nunca falla (`failure_rate` 0).

## 6. Guardado (`user://save.json` y exportación)

```json
{"save_version":1,"game_version":"0.1.0","saved_at":"2026-12-02T10:00:00Z",
 "player":{"name":"Ana","zone":"town_1","pos":[12,8],"region":1},
 "team":["c_0001"],
 "storage":["c_0002"],
 "creatures":{
   "c_0001":{"uid":"c_0001","species":"routo","level":5,"xp":0,"hp":22,
             "moves":[{"id":"ipv4","uses":25}],
             "status":"ready","network":"class_c","ip":"192.168.1.10"},
   "c_0003":{"uid":"c_0003","species":"routo","level":4,"xp":0,"hp":18,
             "moves":[{"id":"ipv4","uses":25}],
             "status":"blocked","blocked_reason":"ip_conflict",
             "network":"class_c","ip_attempt":"192.168.1.10"}},
 "networks":[{"id":"class_c","router":{"present":true},
              "devices":{"192.168.1.10":"c_0001"},
              "pending":["c_0003"]}],
 "inventory":{"apipa":3,"tool_cable_tester":1},
 "badges":[], "flags":{"intro_done":true},
 "stats":{"ip_range":{"attempts":5,"correct":3,"errors":2},
          "network_broadcast":{"attempts":2,"correct":1,"errors":1}}}
```

| Campo | Tipo | Regla |
|---|---|---|
| `save_version` | int R | Entero ≥1. Mayor que la versión del juego → importación rechazada ("partida de una versión más nueva"). Menor → se migra con funciones `migrate_N_to_N+1` encadenadas, probadas. |
| `game_version`, `saved_at` | string R | Informativos (ISO 8601 UTC). |
| `player` | obj R | `name` 1–20 car.; `zone` string; `pos` [int,int]; `region` 1–4. |
| `team` / `storage` | array de uid R | `team` ≤ `team_max`; sin uid repetido entre ambas; cada uid existe en `creatures`. |
| `creatures` | dict uid→obj R | Clave = `uid`. `species` existe en `creatures.json`; `level` 1–100; `hp` 0…máx; `moves` ≤ `max_moves`, cada `id` existe y `uses` ≤ `uses` del dato. |
| `creatures[].status` | enum R | `ready`, `blocked` (conflicto), `unusable_apipa` (capturada por APIPA, sin IP correcta). |
| `blocked_reason` | enum | Solo con `blocked`: `ip_conflict` o `gateway_conflict` (tomó la `.1`). |
| `network` / `ip` / `ip_attempt` | string | `ready`: `network` existe e `ip` es host utilizable dentro de ella (la `.1` no). `blocked`: `ip_attempt` (la IP rechazada), sin `ip`. `unusable_apipa`: `ip` en `169.254.x.x`, `network:"apipa"`. |
| `networks[]` | array R | `id` existe en `capture_networks` y no se repite. `router.present` bool. `devices`: dict **ip→uid**; IP válida de host de la red, sin `.1`; el uid existe, `status:"ready"` y su `ip` coincide; un uid aparece una sola vez. `pending`: uids bloqueados de esa red. En un conflicto de IP quedan bloqueadas **ambas** criaturas (la nueva y la que ya tenía la IP): las dos pasan a `blocked` con `ip_attempt` = la IP en conflicto, salen de `devices` y entran en `pending`. Reasignar una IP libre a cualquiera de las dos desbloquea a ambas (`ready`, la otra recupera la IP en conflicto si queda libre para ella). El conflicto con el Router en `.1` mantiene su regla (`gateway_conflict`, la red entera pierde la salida). |
| `inventory` | dict id→int ≥0 | R. Ids de bolas y herramientas. |
| `badges` | array string R | Sin repetidos. |
| `flags` | dict string→bool\|int\|string | R. Progreso de historia y puzzles. |
| `stats` | dict topic→obj | R. Cada tema: `attempts`, `correct`, `errors` enteros ≥0 con `attempts == correct + errors`. Temas conocidos: `ip_range`, `network_broadcast`, `gateway_conflict`, `ip_conflict`, `ip_format`, `class_choice`, `subnetting`, `gateway_config`, `diagnosis_physical`, `diagnosis_datalink`, `diagnosis_network`, `diagnosis_transport`. Un tema desconocido se **conserva** sin error (compatibilidad futura); id `snake_case`. |

Derivado, no se guarda: una red "sin salida" = `router.present == false` o hay un `pending` con `gateway_conflict`. El guardado automático escribe en archivo temporal y renombra (evita partidas corruptas).

### 6.1 Exportar / importar

- **Archivo**: el JSON anterior en UTF-8, tal cual (`netcreatures_<nombre>_<fecha>.json`).
- **Código de texto**: `"NC1:" + base64(gzip(JSON UTF-8 compacto))`, base64 estándar sin saltos de línea. El prefijo `NC1` es la versión del formato del código (distinto de `save_version`).
- **Importar** (archivo o código pegado), por pasos; al primer fallo se aborta y la partida actual **no se toca**:
  1. Entrada ≤ 2 MB; si empieza por `NC1:` → quitar prefijo, base64 → gunzip (límite de descompresión 5 MB); si no, parsear como JSON.
  2. JSON válido y objeto raíz.
  3. `save_version` entero, ≤ versión actual; migrar si es menor.
  4. Validar estructura y referencias según la tabla (§6), incluidas especies/movimientos/redes contra los datos cargados.
  5. Mostrar resumen (nombre, insignias, nº de criaturas) y pedir confirmación; solo entonces sustituir. Conservar una copia de seguridad de la partida anterior hasta confirmar.
- El código no es seguro contra manipulación (el alumno puede editarlo); las estadísticas son orientativas, no una evaluación fiable.

## 7. Fase 1: zonas, diálogos y textos de captura

- `data/zones/*.json` (uno o varios archivos): `{"schema":1,"zones":[{"zone_id":"west","encounter_rate":0.15,"entries":[{"species":"cablisk","weight":4}],"environment":{...}?}]}`. `encounter_rate` 0–1 por paso en hierba; `weight` > 0; `species` debe existir; `zone_id` único entre archivos. `DataLoader.get_zone(id)`.
- `data/dialogues/<id>.json`: `{"schema":1,"id":"<nombre del archivo>","speaker":"...","lines":["..."]}`. `DataLoader.get_dialogue(id)`.
- `data/dialogues/capture_feedback.json`: `{"schema":1,"feedback":{"OK":...,"INVALID_FORMAT":...,"OUT_OF_RANGE":...,"NETWORK_ADDRESS":...,"BROADCAST_ADDRESS":...,"IP_CONFLICT":...,"GATEWAY_CONFLICT":...,"NO_SPACE":...,"NOT_ALLOWED":...,"fled":...}}` (todas obligatorias). `DataLoader.get_feedback(code)`.
- `balance.capture.max_attempts_per_encounter` (int ≥ 1): intentos de IP fallidos antes de que la criatura huya.
- Sprites: `sprite.front`/`icon` se resuelven a `res://assets/art/placeholder/creatures/<clave>.png` (`DataLoader.get_sprite_path`); si falta el archivo solo hay un aviso.
- Guardado: cada red lleva `"source"` (id de `capture_networks.json`, p. ej. `class_c`) además de su `id` interno (`home`). `devices` solo contiene criaturas `ready`; las bloqueadas van en `pending` (con `ip_attempt` y `blocked_reason`) y el conflicto se reconstruye al cargar. Códigos de rechazo de importación: `too_large`, `decompress_too_large`, `bad_code`, `invalid_json`, `not_object`, `version_invalid`, `version_newer`, `structure`, `unknown_species`, `unknown_move`, `unknown_network`, `unknown_uid`, `bad_ip`, `no_data`.

## 8. Fase 3: puzzles y gimnasios

- `data/puzzles/<id>.json`: `network` (CIDR), `used_wires` (hilos que usa el enlace), `devices` (`pc`, `server`, `switch`, con sus puertos), `runs` (cableado fijo roseta-panel), `cables` y `spares` (`broken` = hilos cortados) y `faults`. Cada avería parte de la red en buen estado y le aplica sus `changes`: `{cable, end, plug}`, `{cable, broken}` o `{device, powered}`. Lleva también `hints`, `learned` y, opcionales, `spares` y `reward_tool`.
- `data/gyms.json`: `puzzle`, `topic` (tema de estadísticas), `badge`, `environment`, `leader` (equipo con niveles y diálogos `intro`, `win`, `after`) y `technician` (diálogos `broken`, `fixed`).
- Guardado: el progreso va en `flags["<gym>_faults"]`, el tester en `inventory["tool_cable_tester"]`, la insignia en `badges` y el mapa en `player.zone`.

## Dudas (histórico)

Todas resueltas: ver "Decisiones confirmadas" más abajo.

1. **Fórmula de stats**: design.md no define cómo pasar stats base a nivel ni progresión de XP/niveles. `balance.stat_formula` es una propuesta tipo clásico; confirmar o dar otra.
2. **Evasión y precisión**: se tratan como escalones (±6) sobre 100 %, sin stat base. ¿Confirmar? ¿Evasión base por criatura?
3. **Qué copia el Sniffer**: ¿solo movimientos marcados `sniffable` (HTTP, FTP protocolo) o cualquiera sin cifrar (UDP, IPv4…)? Se modeló con flag explícito. Además, un movimiento cifrado, ¿aparece oculto o como "???" al revelar?
4. **NAT**: ¿"atacaste el turno anterior" incluye atacar con daño 0 o fallar? ¿Qué cuenta en el turno 1 de NAT? ¿Y los movimientos de estado/defensa del rival que no son ataques (siguen funcionando)?
5. **Firewall/ACL**: ¿quién elige la capa/movimiento (alumno) y qué hace la IA rival? ¿Bloquear una capa incluye movimientos de estado/info o solo ataques?
6. **IPv6 ignora NAT**: se modela como `ignore_state`; ¿también ignora Firewall? Faltaría decirlo.
7. **Daño retardado (SMTP) y TCP/FTP en dos turnos**: ¿qué pasa si el usuario cambia de criatura, es derrotado o el rival usa un movimiento de protección entre medias? ¿Se pierde el cargado?
8. **Interferencia**: duración y penalización exactas (propuesta 3 turnos y precisión ×0,75, en `balance`). ¿Afecta a la precisión de todos los movimientos `affected_by` o a todos los del portador?
9. **Máscaras/prefijos de subred**: rango permitido (propuesta /16–/30, `/31` y `/32` excluidos). ¿Se confirma, y el requisito de subred puede estar fuera de RFC 1918?
10. **Clase B real**: 172.16.0.0/16 está dentro del bloque privado 172.16.0.0/12; ¿se muestra también la red real 172.16.0.0/12 al alumno? (Para `network-validator`.)
11. **Conflicto de IP y `.1`**: se guarda al bloqueado en `pending` sin ocupar la IP. ¿Debe ocupar físicamente la IP y desplazar al original, o lo hace el original? Define qué criatura queda bloqueada.
12. **Reserva DHCP**: es rara y sin red; ¿qué IP recibe (la siguiente libre de qué red) y se muestra al alumno? El esquema deja `network:null`.
13. **Tamaño del equipo y del Servidor**: `team_max`=6 es supuesto; falta la capacidad del almacén (¿ilimitado o dependiente de la red?).
14. **Insignias**: `field_use.badge` usa ids libres; ¿lista cerrada en un `data/badges.json`?
15. **Temas de estadísticas**: la lista inicial es una propuesta; ¿se quiere un `data/topics.json` con nombres en español para el menú del alumno?

### Decisiones confirmadas

Técnicas (valores en `balance.json`, ajustables): 1) fórmula de stats clásica propuesta; 2) evasión/precisión por escalones ±6, sin stat base; 8) Interferencia: **condición del entorno del combate** (§3.3), no estado ni efecto de Wi-Fi; precisión ×0,75 solo en movimientos `affected_by` mientras dure el entorno (sustituye a la propuesta de 3 turnos); 9) prefijos /16–/30, siempre dentro de RFC 1918; 10) sí, la ficha muestra que 172.16.0.0/16 está dentro del bloque 172.16.0.0/12; 13) equipo 6, Servidor ilimitado en el MVP; 14) sí, `data/badges.json`; 15) sí, `data/topics.json` con nombres en español.

De juego (confirmadas por el usuario):
3) Sniffer copia solo movimientos `sniffable` (HTTP, FTP protocolo). Los cifrados aparecen como "cifrado" al revelar.
4) NAT: "atacaste" = usaste un movimiento de rol Ataque en tu acción anterior, aunque fallara. El turno en que activas NAT no cuenta como ataque. Los movimientos de estado del rival funcionan; ICMP y Escaneo fallan.
5) Firewall: el jugador elige la capa; la IA elige la capa que más ha usado el rival. Bloquea todos los movimientos de esa capa (ataque, estado e info). ACL: el jugador elige entre los movimientos ya vistos.
6) IPv6 ignora NAT pero no Firewall (los firewalls también filtran IPv6).
7) Cambiar de criatura o ser derrotado cancela TCP/FTP (se cierra la conexión). SMTP llega igualmente al hueco del rival (el correo ya se envió); VLAN/Proxy se aplican al llegar.
11) **Cambiada:** quedan bloqueadas **las dos** criaturas (la recién asignada y la que ya tenía la IP); reasignar una IP libre a cualquiera de ellas desbloquea a ambas. El conflicto con el Router en `.1` mantiene su regla (toda la red pierde la salida).
12) Reserva DHCP: el jugador elige la red (con Router); el servidor asigna la siguiente IP libre y la muestra: "Reserva: 192.168.1.23 → <MAC>" (nota: regla de juego; en la realidad la configura el administrador).

Además (decisión de diseño): Región 3 "el fin de las clases": `capture_requirement.kind = "min_hosts"` y redes `cidr` (solo Regiones 3-4); la notación CIDR se muestra siempre.
