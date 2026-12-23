# Gimnasio 1 — Física (Ciudad Estrella)

Estado: **propuesta, pendiente de aprobación**. No hay nada programado.

## 1. Objetivo

El alumno aprende a buscar una avería física **sin adivinar**: mirar los LEDs, comprobar el cable y confirmar con `ping`. Solo cambia algo cuando sabe qué falla.

Duración prevista: 15-20 minutos. Con esto se cierra el MVP.

## 2. Recorrido

1. En la salida este de Pueblo Bus se abre el paso a **Ciudad Estrella**: un mapa pequeño, con una plaza central (el switch) y calles que salen de ella (los cables). Un vecino lo explica: si falla una calle, solo se aísla una casa; si falla la plaza, se aíslan todas.
2. En la ciudad hay un edificio: el **Gimnasio Física**. Dentro, la red está caída y la puerta de la líder no se abre.
3. El alumno resuelve 3 averías en orden. La partida se guarda al terminar cada una.
4. Con la red en marcha se abre la **sala de máquinas** y empieza el combate con la líder.
5. Al ganar recibe la **Insignia Física**.

## 3. La red del gimnasio

Topología en estrella. Red `192.168.50.0/24`, distinta de la red de casa para no confundirlas.

| Equipo | IP | Roseta | Puerto del panel | Puerto del switch |
|---|---|---|---|---|
| PC-1 | 192.168.50.11 | R1 | P1 | 1 |
| PC-2 | 192.168.50.12 | R2 | P2 | 2 |
| PC-3 | 192.168.50.13 | R3 | P3 | 3 |
| SRV (abre la puerta) | 192.168.50.10 | — | — | 8 |

Camino de un PC: PC → latiguillo → roseta → cable de la pared → panel de parcheo → latiguillo → switch. El servidor está en el armario y va directo al switch. Todas las rosetas, puertos del panel y puertos del switch llevan etiqueta visible. La red es 100BASE-TX, que solo usa los hilos 1, 2, 3 y 6: si se corta otro, el tester lo muestra pero el enlace funciona. Todos los cables son directos (T568B en los dos extremos) y las IP son correctas: en este gimnasio **la avería nunca es la IP**.

## 4. Herramientas

| Herramienta | Se consigue | Qué muestra |
|---|---|---|
| Inspección de LEDs | Desde el principio | LED de enlace de la tarjeta de red y del puerto del switch: encendido (hay enlace), apagado (no hay). LED de alimentación del switch. Siempre con icono, no solo color |
| `ping` | Desde el principio | Se lanza desde un PC hacia una IP que escribe el alumno |
| Tester de cables | Al resolver la avería 1 | Hilos 1 a 8 de un cable **desconectado por los dos extremos**: cuáles llegan al otro lado |

Respuestas de `ping` (textos de Windows en español):

| Situación | Mensaje |
|---|---|
| Hay conexión | `Respuesta desde 192.168.50.10: bytes=32 tiempo<1m TTL=128` |
| El PC no tiene enlace | `PING: error en la transmisión. Error general.` |
| El PC tiene enlace, pero el destino no responde a ARP | `Respuesta desde <IP del propio PC>: Host de destino inaccesible.` |
| La IP escrita está fuera de `192.168.50.0/24` | `PING: error en la transmisión. Error general.`, porque los PC no tienen puerta de enlace |

## 5. Las tres averías

Aparecen de una en una: la siguiente ocurre cuando la anterior está reparada.

### Avería 1 — Cable desconectado (guiada)

- **Síntoma**: PC-1 no llega al servidor.
- **Pistas**: LED de PC-1 apagado y LED del puerto 1 apagado. PC-2 y PC-3 funcionan, así que el switch y el servidor están bien.
- **Causa**: el latiguillo de PC-1 está suelto en la roseta R1.
- **Arreglo**: conectarlo. Los dos LEDs se encienden y el `ping` responde.
- **Aprende**: sin LED de enlace, primero se mira el cable. No tiene sentido tocar la IP.

### Avería 2 — Cable dañado (con tester)

- **Síntoma**: PC-2 no llega al servidor, aunque todo está enchufado.
- **Pistas**: LEDs apagados en los dos extremos. El tester muestra que el **hilo 3 no llega** en el latiguillo que une PC-2 con la roseta R2.
- **Arreglo**: cambiarlo por uno de los dos repuestos. La caja de repuestos está disponible desde esta avería, cuando ya se tiene el tester. **Uno de los repuestos también está mal** (hilo 6 cortado): conviene probarlo antes de ponerlo.
- **Aprende**: un cable puede estar enchufado y roto por dentro. Los repuestos también se comprueban.

### Avería 3 — Dos fallos a la vez

- **Síntoma**: ningún equipo llega al servidor.
- **Fallo A**: el switch está apagado. Pista: no tiene ningún LED encendido, ni el de alimentación. Al encenderlo vuelven PC-1, PC-2 y el servidor.
- **Fallo B**: PC-3 sigue sin enlace. El latiguillo del panel está en **P4** en vez de P3, y P4 no va a ninguna roseta en uso. El cable da bien en el tester. Las etiquetas muestran que la roseta R3 llega a P3.
- **Arreglo**: encender el switch y pasar el latiguillo de P4 a P3.
- **Aprende**: si fallan todos, se busca lo que tienen en común. Tras arreglar algo hay que volver a comprobar: puede quedar otra avería.

Las averías son fijas, pero están en los datos: el profesor puede cambiarlas sin tocar código.

## 6. Si se equivoca

No hay "incorrecto" ni se puede quedar atascado.

- **Cambiar un cable sano**: no arregla nada, y el cable retirado vuelve a la caja. Los que el tester ha dado por malos quedan marcados.
- **Poner el repuesto roto**: el LED sigue apagado.
- **Desconectar un equipo que funcionaba**: ese equipo pierde el enlace hasta que se vuelve a conectar.
- **Pista**: el técnico del gimnasio la da si se le pregunta, primero general ("¿Quién más falla?") y luego concreta. No penaliza.

Estadística `diagnosis_physical`: un acierto por avería resuelta y un error por cada pieza sana cambiada. Desconectar un cable para medirlo **no** cuenta como error.

## 7. Combate con la líder

- **Líder**: Vera, técnica de cableado. Seria y directa.
- **Lugar**: la sala de máquinas, con **Interferencia** activa (motores y fluorescentes): UTP y Wi-Fi bajan su precisión a ×0,75.
- **Equipo**:

| Criatura | Nivel | Movimientos |
|---|---|---|
| Wavolt | 6 | Wi-Fi, DNS, UDP, ICMP |
| Coilith (nueva, estrella) | 8 | STP (cable), FTP (cable), ARP |

- **Lo que enseña**: el apantallado protege de las interferencias; por eso los cables de Coilith aguantan en la sala de máquinas y el UTP del alumno falla más. En la realidad las reduce mucho, no las elimina: que no le afecten nada es **regla de juego**.
- **Cómo ganar**: la Interferencia solo afecta a UTP y Wi-Fi, y UDP y TCP son muy eficaces contra Física. Las dos cosas son **reglas de juego** (en la realidad UDP y TCP también viajan por el cable) y la ficha lo dice. Las 4 criaturas de la Región 1 tienen UDP o TCP a nivel 5 como máximo.
- **Coilith** representa el cable apantallado. Solo la tiene la líder. Sprite propuesto: `pythwire` de Tuxemon, si se confirman autor y licencia.
- **Si pierde**: vuelve a casa curado. La red del gimnasio **sigue arreglada** y puede repetir el combate.

Movimientos nuevos: **FTP (cable)** y **STP (cable)**, ya definidos en `design.md` §3.2. Usan efectos que ya existen, así que son solo datos.

## 8. Qué hay que programar

1. **Lógica del puzzle** (`src/gym/`, pura y con tests): equipos, cables y puertos. A partir de ellos calcula enlaces, LEDs, tester y `ping`. Las averías no llevan la respuesta escrita: se resuelven cuando el `ping` de todos los equipos funciona.
2. **Datos**: `data/puzzles/gym1.json` (topología, averías, pistas) y `data/gyms.json` (líder, equipo, entorno, insignia).
3. **Pantalla del puzzle**: esquema de la red en el que se selecciona un equipo o cable y se usa una herramienta.
4. **Combate por equipos**: hoy es 1 contra 1. Al caer una criatura entra la siguiente (ver pregunta 2).
5. **Mapas**: Ciudad Estrella e interior del gimnasio.
6. **Guardado**: averías resueltas, herramientas e insignia. Los campos ya existen (`flags`, `inventory`, `badges`).

Ejemplo del formato:

```json
{"schema": 1, "id": "gym1", "network": "192.168.50.0/24",
 "faults": [
  {"id": "unplugged", "reward_tool": "cable_tester",
   "changes": [{"cable": "pc1_wall", "end": "b", "plug": null}],
   "hints": ["¿Quién más falla?", "Mira el LED de PC-1 y el cable de su roseta."]}]}
```

## 9. Preguntas

1. **Ciudad Estrella**: ¿mapa pequeño con un solo edificio (propuesta) o meter el gimnasio en Pueblo Bus para acabar antes?
2. **Combate por equipos**: al caer tu criatura, ¿eliges la siguiente (propuesta), sin poder cambiarla a mitad de combate?
3. **Insignia**: `design.md` §5 dice que desbloquea movimientos de campo. Propuesta: que esta solo abra el paso a la Región 2 y dejar el Ping de campo para después del MVP. ¿De acuerdo?
4. **Requisito de entrada**: ¿ninguno (propuesta) o un mínimo, por ejemplo 2 criaturas conectadas?
5. **Nombres**: ¿te valen Vera y Coilith?
