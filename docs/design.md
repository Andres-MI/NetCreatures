# Diseño — NetCreatures

Público: alumnos de 1º de SMR (Redes Locales). Contenido de redes sujeto a revisión de `network-validator`.

## 1. Tipos = capas OSI

| Tipo | Capa | Notas |
|---|---|---|
| Física | 1 | Medios y señal: cobre, fibra, radio |
| Enlace | 2 | Tramas, MAC, switches, VLAN |
| Red | 3 | IP, enrutamiento, ICMP |
| Transporte | 4 | TCP, UDP, puertos |
| Aplicación | 7 | Neutral: ×1 en ataque y defensa |
| *Sesión (5) y Presentación (6)* | 5, 6 | No son tipos: criaturas legendarias (post-MVP) |

## 2. Efectividad (cíclica)

```
Física (1) → Enlace (2) → Red (3) → Transporte (4) → Física (1)
```

- Atacar a la capa inmediatamente superior (1→2, 2→3, 3→4) y 4→1: **×2**.
- Sentido inverso (2→1, 3→2, 4→3, 1→4): **×0,5**.
- Resto: ×1. Aplicación siempre ×1. STAB ×1,5. Sin inmunidades (×0).
- Justificación de 1→2→3: "cada capa depende de la de abajo". **4→1 es solo una regla de equilibrio** (para que Física tenga debilidad); en el juego no se presenta como un hecho técnico.
- La tabla vive en `data/type_chart.json`.

## 3. Movimientos = protocolos / tecnologías reales

La ficha muestra capa, puerto (si aplica) y función real. Si una mecánica es una metáfora, la ficha lo explica (p. ej. UDP no "falla un 30 %": no confirma la entrega).

**Variedad:** cada especie tiene su propia lista de movimientos (`learnset` en `creatures.json`), con movimientos propios por especie, para que los combates no sean siempre iguales. Los efectos se implementan como **efectos genéricos reutilizables** (daño, cargar 2 turnos, revelar, bajar/subir estadística, escudo, daño retardado…), así que un movimiento nuevo solo es una entrada en `moves.json`.

**Siglas repetidas:** algunas siglas significan cosas distintas según la capa (FTP cable / FTP protocolo, STP cable / Spanning Tree). Se aprovecha para enseñarlo: los nombres en el juego lo dejan claro y la ficha explica la diferencia.

Catálogo semilla (efectos orientativos; todo pendiente de `network-validator` y de balance en `data/`):

| Capa | Movimiento | Efecto (propuesta) |
|---|---|---|
| 1 | UTP | Daño medio, barato; sensible a interferencias |
| 1 | FTP (cable apantallado) | Daño medio; inmune a "interferencias" del rival |
| 1 | STP (cable apantallado) | Como FTP, más daño y más lento |
| 1 | Fibra multimodo | Daño alto, alcance corto |
| 1 | Fibra monomodo | Daño muy alto, prioridad alta, pocos usos |
| 1 | Coaxial | Daño bajo, alta precisión |
| 1 | Wi-Fi | Daño medio, puede fallar (interferencias) |
| 1 | Bluetooth | Daño bajo, siempre acierta (corto alcance) |
| 2 | Ethernet | Daño medio estándar (envía tramas) |
| 2 | ARP * | Sin daño: "resuelve" al rival, baja su evasión |
| 2 | VLAN (802.1Q) | Aísla: reduce el daño recibido 1 turno |
| 2 | Spanning Tree | Corta bucles: anula efectos repetidos del rival |
| 3 | IPv4 | Daño medio estándar |
| 3 | IPv6 | Daño algo mayor (más espacio de direcciones), menos usos |
| 3 | ICMP (ping) | Sin daño: revela tipo y estadísticas del rival |
| 3 | NAT | Oculta: sube la evasión propia |
| 3 | Enrutamiento | Redirige: el siguiente ataque elige el mejor camino (×1,2) |
| 4 | TCP | 2 turnos: turno 1 "SYN → SYN-ACK" (sin daño); turno 2 "ACK + datos": nunca falla |
| 4 | UDP | Instantáneo, daño medio, precisión 70 % |
| 4 | Retransmisión | Si el ataque anterior falló, lo repite garantizado |
| 4 | Control de flujo | Baja la velocidad del rival |
| 7 | DNS (53) | Sin daño: revela la debilidad del rival |
| 7 | DHCP (67/68) | Sin daño: reasigna, cura una parte de la vida |
| 7 | HTTP (80) | Daño medio |
| 7 | HTTPS (443) | Daño medio; no puede ser revelado ni copiado (cifrado) |
| 7 | SMTP (25) | Daño retardado: llega el turno siguiente (envío del correo) |
| 7 | POP3 (110) / IMAP (143) | Recupera: cura según el daño recibido el turno anterior |
| 7 | FTP (20/21, protocolo) | Daño alto, 2 turnos (transferencia) |
| 7 | SSH (22) / Telnet (23) | Telnet: daño alto pero el rival "lee" tu siguiente movimiento; SSH: igual sin esa pega |

\* ARP trabaja entre capa 2 y 3 (traduce IP → MAC); la ficha lo indica.

Hasta 4 movimientos por criatura; se aprenden más al subir de nivel. Solo los movimientos de la región actual aparecen en el MVP (Región 1).
Daño (ajustable en `data/`): `dmg = floor(((2*L/5 + 2) * power * atk/def) / 50 + 2) * efectividad * stab`.

## 4. Captura = conectar a tu red

Cada criatura salvaje es un dispositivo sin red. Para capturarla se le asigna una **IP de host utilizable** en una de las **redes de captura** del jugador (el equivalente a las "bolas").

### 4.1 Redes de captura (las "bolas")

Cada "bola" es una red: dirección + máscara. Definidas en `data/capture_networks.json`.

**Redes por clase (Regiones 1-3).** Una criatura se captura con una red de su clase **o superior** (C < B < A). Al principio todas las criaturas son de clase C.

| Red | Ejemplo | Máscara | Hosts | Lo que enseña | Se obtiene en |
|---|---|---|---|---|---|
| **Clase C** | 192.168.1.0 | 255.255.255.0 (/24) | 254 | Solo cambia el último octeto | Región 1 |
| **Clase B** | 172.16.0.0 | 255.255.0.0 (/16) | 65 534 | Dos octetos de host: `172.16.0.255` y `172.16.1.0` **sí** son válidas | Región 2 |
| **Clase A** | 10.0.0.0 | 255.0.0.0 (/8) | 16 777 214 | Tres octetos de host | Región 3 |

Rangos privados reales (RFC 1918): `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`. En el juego se explica que las clases son un sistema antiguo, todavía útil para aprender, y que hoy se usa CIDR.

**Redes de subred específicas (desde la Región 3).** Como las bolas especiales de otros juegos del género: algunas criaturas **solo** se conectan a una subred concreta (p. ej. `192.168.10.64/26`, "la red del laboratorio"). El jugador tiene que calcular el rango de esa subred para elegir una IP válida. Más adelante él mismo crea subredes a partir de una red mayor. Cada criatura indica su requisito en `creatures.json` (`capture_requirement`: clase mínima o subred concreta).

**Redes especiales (late game).** Para no enseñar nada falso, no se usan `127.0.0.1` ni APIPA como bola "infalible" (ver §4.3). La "bola maestra" es la **Reserva DHCP**: el servidor asigna siempre una IP libre y válida, así que la captura nunca falla (de acuerdo con la Región 4, donde se aprende DHCP).

### 4.2 Validación (lógica pura en `src/network/`)

- La IP tiene que estar dentro de la red elegida → si no, "no se conecta" (feedback jugable).
- No puede ser la dirección de **red** ni la de **broadcast** (no son direcciones de host).
- La **puerta de enlace** (por convención la primera IP usable, configurable por red) sí es una dirección de host, pero ya está ocupada → como cualquier IP ya usada provoca un **conflicto de IP**: la criatura queda **bloqueada** hasta que se le reasigna una IP libre a ella o al dispositivo en conflicto.
- Los formatos inválidos (octeto > 255, menos de 4 octetos…) no conectan.

### 4.3 Loopback y APIPA (objetos, no bolas)

- **Loopback (`127.0.0.1`)**: es la propia máquina, no sirve para conectarse a otra red. Objeto de combate: "autodiagnóstico", cura a tu criatura (como `ping 127.0.0.1` comprueba tu propia pila TCP/IP).
- **APIPA (`169.254.x.x`)**: aparece cuando falla el DHCP. Se usa como **estado**: si una captura con DHCP falla (p. ej. servidor caído en un puzzle), la criatura se queda con APIPA, solo ve su enlace local y no se puede usar hasta arreglarlo.

## 5. Regiones y gimnasios (alineados por capa)

La captura en cada región añade un concepto de la capa de su gimnasio.

| Región | Gimnasio | Nuevo en la captura | Puzzle de diagnóstico |
|---|---|---|---|
| 1 | Física (1) | Red Clase C; el jugador elige solo la IP del host | Cable desconectado, cable dañado/puerto equivocado, switch apagado (LEDs, tester de cables, `ping`) |
| 2 | Enlace (2) | Red Clase B; la criatura debe estar en la **VLAN** correcta del switch de la base | MAC, tabla del switch, VLAN mal asignada (tabla ARP, `show mac`) |
| 3 | Red (3) | Red Clase A; **redes de subred específicas**; el jugador configura **máscara** (/25, /26…) y **puerta de enlace** | IP/máscara/gateway erróneos, rutas (`ipconfig`, `tracert`) |
| 4 | Transporte (4) y Aplicación (7) | **DHCP** (captura automática, Reserva DHCP) frente a IP estática; APIPA si el DHCP falla; puertos | Firewall/ACL, puertos cerrados, DNS y DHCP caídos (`nslookup`) |

Cada gimnasio: **(1)** puzzle de diagnóstico de abajo hacia arriba (cable → enlace → IP → puertos → servicios), con herramientas que se desbloquean como objetos; **(2)** combate contra el líder, solo cuando la red funciona.

## 6. Guardado

- Automático en `user://` (IndexedDB en el navegador).
- **Exportar partida**: descarga un archivo `.json` y además muestra un **código de texto** (JSON comprimido en base64) para copiar. Útil en ordenadores compartidos del aula.
- **Importar partida**: subir el archivo o pegar el código. Se valida la versión y la estructura antes de cargar; si es inválido, no se toca la partida actual.
- El guardado lleva `save_version` para migrar entre versiones del juego.

## 7. Arte y accesibilidad

- **Tileset**: pendiente de elegir. Requisitos: exteriores **e interiores** (base, gimnasios, casas), estilo RPG visto desde arriba y licencia que permita publicar el juego.
- **Criaturas y objetos tecnológicos** (cables, switches, PCs, tester): **originales, dibujados por código** (cuadrícula de texto → PNG con `tools/sprites/`). Se adaptan al tileset elegido: tamaño proporcional al tile, paleta extraída del pack, 3 tonos por color, contorno oscuro que no es negro puro y sombra en el suelo. Preferentemente tecnológicas, sin ser obligatorio.
- Los LEDs y estados no dependen solo del color: llevan también forma o icono (accesible para daltónicos).
