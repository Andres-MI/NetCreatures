# Diseño — NetCreatures

Fuente de verdad: `docs/wiki.html`. Este documento es su versión para desarrollo.

Público: alumnos de 1º de SMR (Redes Locales). Contenido de redes sujeto a revisión de `network-validator`. Lo que es solo una regla de juego nunca se presenta como un hecho técnico. Todo el contenido vive en `data/` (JSON).

## 1. Tipos = capas OSI

| Tipo | Capa | Notas |
|---|---|---|
| Física | 1 | Medios y señal: cobre, fibra, radio |
| Enlace | 2 | Tramas, MAC, switches, VLAN |
| Red | 3 | IP, ICMP, NAT, filtrado |
| Transporte | 4 | TCP, UDP, puertos |
| Aplicación | 7 | Neutral: ×1 en ataque y defensa |
| *Sesión (5) y Presentación (6)* | 5, 6 | No son tipos: criaturas legendarias (post-MVP) |

### 1.1 Criaturas: ambientación, no dispositivos

Lo que se aprende está en las mecánicas (tipo = capa, movimientos = protocolos y herramientas, captura = asignar IP), no en cada criatura.
- **Criaturas normales**: solo tienen un tipo (capa) y un aspecto que encaje de forma suelta (eléctricas, metálicas, señales, bichos…). La descripción es ambientación corta, sin dato técnico obligatorio. Nunca deben contradecir un hecho de redes.
- **Criaturas especiales** (pocas, ~10-15 en todo el juego): la inicial de cada tipo, la estrella de cada líder de gimnasio y las legendarias (capas 5-6). Estas sí representan algo concreto y su descripción pasa por `network-validator`.
- El dato técnico vive en los movimientos (ficha) y en la ficha del tipo.

## 2. Efectividad (cíclica)

```
Física (1) → Enlace (2) → Red (3) → Transporte (4) → Física (1)
```

| Ataca ↓ / Defiende → | Física | Enlace | Red | Transp. | Aplic. |
|---|---|---|---|---|---|
| Física | ×1 | ×2 | ×1 | ×0,5 | ×1 |
| Enlace | ×0,5 | ×1 | ×2 | ×1 | ×1 |
| Red | ×1 | ×0,5 | ×1 | ×2 | ×1 |
| Transp. | ×2 | ×1 | ×0,5 | ×1 | ×1 |
| Aplic. | ×1 | ×1 | ×1 | ×1 | ×1 |

- **Toda la tabla es una regla de juego.** La justificación pedagógica orientativa es que cada capa depende de la de abajo; **Transporte → Física es solo una regla de equilibrio** (para que Física tenga debilidad). Nada de esto se presenta como hecho técnico.
- Sin inmunidades (×0). Bonus por usar un movimiento del mismo tipo que la criatura (STAB): ×1,5.
- Daño (ajustable en `data/`): `floor(((2·Nivel/5 + 2) · Potencia · Ataque/Defensa) / 50 + 2) · efectividad · STAB`.
- La tabla vive en `data/type_chart.json`.

## 3. Movimientos = protocolos / tecnologías reales

Cada movimiento es un protocolo, tecnología o herramienta real y se comporta como tal. La ficha muestra capa, puerto (si aplica) y función real; si una mecánica es una metáfora, la ficha lo explica. Todos sirven en combate; algunos también fuera (§5).

**Variedad:** cada especie tiene su propia lista (`learnset` en `creatures.json`), con algunos movimientos exclusivos. Los efectos son **genéricos y reutilizables** (daño, cargar 2 turnos, revelar, estadística, escudo, daño retardado, estados…), así que un movimiento nuevo es solo una entrada en `moves.json`. Hasta 4 movimientos por criatura; se aprenden más al subir de nivel. En el MVP solo aparecen los de la Región 1.

**Siglas repetidas** (FTP cable / FTP protocolo, STP cable / Spanning Tree): el nombre en el juego lo deja claro y la ficha explica la diferencia.

**Interacciones reales entre movimientos:** el apantallado (FTP, STP) y la fibra son inmunes a la interferencia electromagnética del lugar de combate; el Sniffer copia solo los movimientos `sniffable` (HTTP, FTP protocolo) y los cifrados (HTTPS, VPN) se muestran como "cifrado"; Retransmisión no funciona tras UDP; NAT solo deja pasar respuestas; IPv6 no necesita NAT (pero el Firewall sí le afecta).

**Reglas de combate confirmadas:**
- **NAT**: "atacaste" = usaste un movimiento de rol Ataque en tu acción anterior, aunque fallara; el turno en que activas NAT no cuenta. Los movimientos de estado del rival siguen funcionando; ICMP y Escaneo fallan.
- **Firewall**: el jugador elige la capa; la IA elige la capa que más ha usado el rival. Bloquea todos los movimientos de esa capa (ataque, estado e info).
- **ACL**: el jugador elige entre los movimientos ya vistos del rival.
- **TCP / FTP (2 turnos)**: cambiar de criatura o ser derrotado los cancela. **SMTP** llega igualmente (el correo ya se envió); VLAN/Proxy se aplican al llegar.
- **Encuentros salvajes**: se elige entre combatir, capturar o marcharse. Ganar da experiencia, no captura.
- **Experiencia**: solo en combates salvajes y de gimnasio, no en localhost.
- **Derrota**: vuelta a casa con las criaturas curadas, sin penalización. Entrar en casa también cura.

### 3.1 Estados

- **Interferencia** (condición del **lugar de combate**, no de un movimiento): zonas como una zona industrial o la sala de máquinas del Gimnasio 1. Mientras está activa, baja la precisión de UTP y Wi-Fi (×0,75, valor en `balance.json`); FTP, STP y fibra son inmunes. Realidad: en cobre la causan motores, fluorescentes y cables de corriente; el Wi-Fi sufre además interferencias de otras redes y aparatos (microondas, canales solapados).
- **Cifrado**: tus movimientos no se pueden revelar ni copiar.
- **Revelado**: el rival ve tu información (tipo, vida, movimientos o debilidad).

Roles: **Ataque** (hace daño), **Estado** (cambia estadísticas o estados), **Defensa** (protege), **Info** (revela datos del rival).

### 3.2 Catálogo

| Movimiento | Capa | Rol | Efecto en combate | Qué enseña |
|---|---|---|---|---|
| UTP | 1 | Ataque | Daño medio, muchos usos. Afectado por la Interferencia del lugar | El cable más común; sin apantallar |
| FTP (cable) | 1 | Ataque | Daño medio-bajo; inmune a la Interferencia del lugar | Apantallado general con lámina: protege de interferencias |
| STP (cable) | 1 | Ataque + Defensa | Daño medio y sube tu defensa; pocos usos | Cada par apantallado: más protección, más caro y grueso |
| Fibra multimodo | 1 | Ataque | Daño alto; ignora Interferencia | Luz, no electricidad: inmune a interferencias; distancias cortas |
| Fibra monomodo | 1 | Ataque | Daño muy alto, prioridad alta, muy pocos usos | Láser, largas distancias, la más cara |
| Wi-Fi | 1 | Ataque | Ataque simple, daño medio, precisión 80 % (regla de juego). Afectado por la Interferencia del lugar | Medio compartido por radio; sufre interferencias de otras redes y aparatos |
| Ethernet | 2 | Ataque | Daño medio estándar | Envía tramas a una MAC concreta |
| Spanning Tree | 2 | Defensa | Quita tus estados negativos y te protege de nuevos 3 turnos | Corta los bucles antes de que tumben la red: prevenir mejor que curar |
| ARP | 2 | Estado | "Resuelve" al rival: baja su evasión | Traduce IP → MAC (entre capa 2 y 3) |
| VLAN (802.1Q) | 2 | Defensa | Reduce a la mitad el daño recibido 1 turno | Segmenta la red: el tráfico de otra VLAN no te llega |
| Sniffer | 2 | Info | Revela los movimientos del rival; si su último movimiento iba sin cifrar (HTTP, FTP), lo copias para el siguiente turno | Captura de tráfico (Wireshark); por qué cifrar |
| IPv4 | 3 | Ataque | Daño medio estándar | Direccionamiento y envío de paquetes |
| IPv6 | 3 | Ataque | Daño medio; ignora la evasión del rival y su NAT | Direcciones de sobra: extremo a extremo sin NAT |
| ICMP (ping) | 3 | Info | Revela el tipo y la vida exacta del rival. Falla contra NAT | Comprobar si un equipo responde |
| Tracert | 3 | Info | Revela la debilidad del rival (el "salto" donde falla) | Muestra los saltos y dónde se corta la conexión |
| NAT | 3 | Defensa | 3 turnos: los ataques del rival solo te alcanzan si tú le atacaste el turno anterior (si usas un movimiento de estado o defensa, fallan). ICMP y Escaneo fallan contra ti | NAT solo deja entrar las respuestas a conexiones que tú iniciaste; desde fuera no se ve la red interna |
| Firewall | 3 | Defensa | 3 turnos: bloquea los ataques de la capa que elijas | Filtra tráfico por reglas |
| ACL | 3 | Defensa | Bloquea un movimiento concreto del rival que ya hayas visto | Reglas de permitir/denegar en un router |
| VPN | 3 | Defensa | 3 turnos: Cifrado y sube tu evasión | Túnel cifrado: protege tu información |
| TCP | 4 | Ataque | 2 turnos: "SYN → SYN-ACK" sin daño, luego "ACK + datos": daño alto, nunca falla (el 100 % es regla de juego) | Conexión en tres pasos; entrega garantizada con retransmisiones |
| UDP | 4 | Ataque | Instantáneo, daño medio, precisión 70 % (regla de juego) | Sin conexión ni confirmación: rápido pero sin garantías; normalmente llega |
| Retransmisión | 4 | Ataque | Repite tu ataque anterior si falló, sin fallo. No funciona si era UDP | TCP reenvía lo perdido; UDP no |
| Control de flujo | 4 | Estado | Baja la velocidad del rival | El receptor frena al emisor (ventana) |
| Escaneo de puertos | 4 | Info | Revela los movimientos de capa 4 y 7 del rival. Falla contra NAT | Puertos abiertos y servicios (nmap) |
| HTTP (80) | 7 | Ataque | Daño medio; el Sniffer puede copiarlo | Web sin cifrar |
| HTTPS (443) | 7 | Ataque | Daño algo menor que HTTP; no se puede revelar ni copiar | Web cifrada con TLS: cifrar tiene un pequeño coste |
| DNS (53) | 7 | Estado | Caché DNS: tus 2 siguientes movimientos van primero | Traduce nombres a IPs; la caché ahorra tiempo |
| SMTP (25) | 7 | Ataque | Daño alto que llega el turno siguiente | Envío de correo: no es instantáneo |
| IMAP (143) | 7 | Defensa | Recuperas la vida perdida el turno anterior | Los correos se quedan en el servidor y se sincronizan: no pierdes nada |
| FTP (20/21, protocolo) | 7 | Ataque | Daño alto en 2 turnos; el Sniffer puede copiarlo | Transferencia de archivos sin cifrar |
| Proxy | 7 | Defensa | El siguiente ataque recibido hace la mitad de daño | Intermediario entre cliente y servidor |

Los combates pueden tener un **entorno** con condiciones activas (p. ej. `interference`), definido en los datos (`docs/data_schemas.md`).

Los valores numéricos son orientativos y se ajustan en `data/moves.json`.

**Movimientos quitados:** Coaxial, Bluetooth, Enrutamiento, POP3, SSH/Telnet (reservados para legendarios), DHCP (solo captura) y Broadcast (pasa a ser una avería del Gimnasio 2).

## 4. Captura = conectar a tu red

Cada criatura salvaje es un dispositivo sin red. Para capturarla se le asigna una **IP de host utilizable** en una de tus **redes de captura** (el equivalente a las bolas), definidas en `data/capture_networks.json`.

### 4.1 Redes por clase

Una criatura se captura con una red de su clase **o superior** (C < B < A) en las Regiones 1 y 2. Es una **regla de juego** y un peldaño didáctico: en la realidad la clase no limita qué equipos se conectan. Al principio todas son de clase C. La **notación CIDR se muestra siempre desde el principio** (`192.168.1.0/24` junto a `255.255.255.0`).

| Red | Ejemplo | Máscara | Hosts | Lo que enseña | Región |
|---|---|---|---|---|---|
| Clase C | 192.168.1.0 | 255.255.255.0 (/24) | 254 | Solo cambia el último octeto | 1 |
| Clase B | 172.16.0.0 | 255.255.0.0 (/16) | 65 534 | `172.16.0.255` y `172.16.1.0` **sí** son válidas | 2 |
| Clase A | 10.0.0.0 | 255.0.0.0 (/8) | 16 777 214 | Tres octetos de host | 3 |

Rangos privados reales (RFC 1918): `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`. El juego explica que las clases son un sistema antiguo y que hoy se usa CIDR.

### 4.1b Región 3: el fin de las clases (CIDR)

Un personaje explica que las clases están obsoletas desde 1993 (CIDR). Desde ahí las redes de captura son **bloques CIDR de cualquier tamaño** (p. ej. `172.16.32.0/20`, `10.4.0.0/22`) y la regla "clase igual o superior" se sustituye por "**red con al menos N hosts**": la criatura dice que necesita una red para, p. ej., 50 hosts y el alumno elige o crea un prefijo que dé suficientes (`/26` = 62). Los requisitos de subred concretos (§4.2) se mantienen. Solo afecta a las Regiones 3 y 4.

### 4.2 Redes de subred específicas (desde la Región 3)

Algunas criaturas solo se conectan a una subred concreta (p. ej. `192.168.10.64/26`, "la red del laboratorio"). El alumno calcula su rango (`.65`–`.126`) para elegir una IP válida. Más adelante crea él mismo sus subredes. Cada criatura indica su requisito en `creatures.json` (`capture_requirement`: clase mínima, subred concreta o mínimo de hosts).

### 4.3 Bola APIPA

- No se escribe IP: la criatura se pone una `169.254.x.x`, como un equipo sin servidor DHCP.
- Captura cualquier criatura **no rara**, sin requisito de clase ni de subred, con **porcentaje de fallo alto** (en los datos; propuesta inicial ~50 %).
- La criatura queda **inutilizable** (no combate) hasta que en la base se le asigna una IP correcta. Si el alumno se equivoca, se aplican las reglas de validación normales.
- La ficha explica que el fallo es una regla de juego. Lo real: APIPA usa `169.254.0.0/16` (no es RFC 1918), no tiene puerta de enlace y solo comunica con el mismo enlace local.

### 4.4 Bola maestra: Reserva DHCP

Al lanzarla, el juego explica que el servidor DHCP tiene una reserva que asocia la MAC del dispositivo a una IP fija, y la criatura queda capturada automáticamente. **Regla de juego:** el jugador elige la red (con Router); la reserva se crea al momento con la siguiente IP libre, que se muestra ("Reserva: 192.168.1.23 → <MAC>"); en la realidad la configura el administrador. **Nunca falla.** Es rara. Necesita el Router como servidor DHCP (Región 4, §4.6).

### 4.5 Validación (lógica pura en `src/network/`)

- Fuera de la red elegida → no se conecta.
- Dirección de red o de broadcast → no se conecta (no son direcciones de host).
- IP ya en uso → **conflicto de IP**: **las dos criaturas** (la recién asignada y la que ya tenía la IP) quedan bloqueadas; reasignar una IP libre a cualquiera de ellas desbloquea a ambas.
- IP `.1` (puerta de enlace, ocupada por el Router) → conflicto, con efecto en toda la red (§4.6).
- Formato inválido (octeto mayor que 255, faltan octetos) → no se conecta.

### 4.6 Router y Servidor de la base

La puerta de enlace es fija en la `.1` y la ocupa el **Router**, un dispositivo especial de la base que se ve como uno más.

- Cada red de captura necesita su Router. Al conseguir una red nueva (clase B, A…) hace falta también su Router.
- **Sin Router, la red no tiene salida**: sus criaturas no pueden salir de la base ni ir en el equipo.
- El Router activa el **Servidor de la base** (almacén de criaturas), al que desde fuera solo se llega a través del Router. Sin Router no hay almacenamiento ni transferencia equipo ↔ almacén; el equipo es de 6 criaturas y el almacén es ilimitado en el MVP.
- Asignar la `.1` a una criatura choca con el Router: **toda esa red pierde la salida** hasta arreglarlo.
- Mejoras del Router: Región 3, enruta entre tus redes (mover criaturas de una red a otra); Región 4, hace de servidor DHCP (necesario para la Reserva DHCP) y de firewall.
- El juego explica que la `.1` es una convención, no una obligación.
- En la Región 3: configurar la puerta de enlace de cada criatura en Región 3 (si está mal, funciona en su subred pero no sale de ella); avería del Gimnasio 3 (ping al vecino sí, a otra red no); Tracert de campo muestra los routers del camino.

## 5. Herramientas y movimientos de campo

- **Herramientas de seguridad** (Firewall, ACL, VPN, Sniffer, Escaneo de puertos, Proxy): movimientos de combate (§3.2).
- **Herramientas de diagnóstico**: objetos de los puzzles, se desbloquean en los gimnasios: inspección de LEDs, tester de cables, `ping`, `ipconfig`, tabla ARP, `tracert`, `nslookup`.

### Movimientos de campo

Se usan en combate y fuera de él. Se desbloquean con insignias y una criatura del equipo debe conocerlos.

| Movimiento | Uso fuera de combate | Por qué tiene sentido |
|---|---|---|
| Ping (ICMP) | Detecta criaturas y objetos ocultos cerca | Comprueba si un equipo responde |
| Tracert | Muestra en el mapa el camino hasta un lugar, con los routers por los que pasa | Enseña los saltos hasta un destino |
| DNS | Viajar a una ciudad ya visitada escribiendo su nombre | Traduce nombres a direcciones |
| VPN | Cruzar zonas bloqueadas por un túnel. **Disfraz**: entrar en lugares "solo para la red interna" porque da una IP de esa red | Apareces como un equipo de la red remota |

### Modo entrenamiento (localhost)

Combates de práctica contra tu propio equipo, sin consecuencias, como probar un servidor en tu propia máquina (`127.0.0.1`).

### Estadísticas del alumno

El juego cuenta aciertos y errores por tema (IPs, subredes, diagnóstico…). El alumno las ve en un menú y viajan dentro de la partida exportada, así que el profesor puede pedir el archivo. Sin servidor.

## 6. Regiones y gimnasios (alineados por capa)

En cada región la captura añade un concepto de la capa de su gimnasio.

| Región | Gimnasio | Novedad en la captura | Averías del puzzle |
|---|---|---|---|
| 1 | Física (1) | Red clase C; solo se elige la IP del host | Cable desconectado, cable dañado o puerto equivocado, switch apagado |
| 2 | Enlace (2) | Red clase B; la criatura debe estar en la VLAN correcta | MAC, tabla del switch, VLAN mal asignada, **bucle entre switches** (tormenta de broadcast: la red se satura y todos los LEDs parpadean) |
| 3 | Red (3) | Fin de las clases: redes CIDR y "al menos N hosts"; subredes específicas; máscara y puerta de enlace; mejora del Router (enrutado) | IP, máscara o puerta de enlace erróneas, rutas |
| 4 | Transporte (4) y Aplicación (7) | DHCP frente a IP estática; Router como DHCP y firewall; puertos | Firewall/ACL, puertos cerrados, DNS y DHCP caídos |

### 6.1 Pueblos y topologías

Cada pueblo lleva el nombre de una topología, su mapa tiene esa forma y tiene un evento que muestra su debilidad o fortaleza.

| Región | Pueblo | Forma del mapa | Evento / lo que enseña |
|---|---|---|---|
| 1 | Pueblo Bus (inicio) | Una única calle larga | Si se corta, todo el pueblo queda aislado: punto único de fallo |
| 1 | Ciudad Estrella (Gim. Física) | Plaza central = switch | Cableado estructurado |
| 2 | Villa Anillo | Calle circular | Si se corta un tramo se va por el otro lado: doble anillo |
| 2 | Ciudad Árbol (Gim. Enlace) | Switches jerárquicos | Núcleo, distribución y acceso |
| 3 | Ciudad Malla (Gim. Red) | Muchas calles interconectadas | Redundancia y enrutamiento |
| 4 | Metrópolis Híbrida (Gim. Transporte y Aplicación) | Barrios mixtos | Las redes reales mezclan topologías |

Cada gimnasio tiene dos fases: **(1)** puzzle de diagnóstico de abajo hacia arriba (cable → enlace → IP → puertos → servicios), con herramientas que se desbloquean como objetos; **(2)** combate contra el líder, solo cuando la red funciona. Los LEDs y estados llevan forma o icono además de color.

## 7. Guardado

- Automático en `user://` (IndexedDB en el navegador).
- **Exportar partida**: descarga un `.json` y muestra un **código de texto** para copiar (útil en ordenadores compartidos del aula).
- **Importar partida**: subir el archivo o pegar el código. Se valida versión y estructura; si es inválido, la partida actual no se toca.
- El guardado lleva `save_version` para migrar entre versiones. Incluye las estadísticas del alumno (§5).

## 8. Arte y audio

- **Tileset**: packs de CreativaStudio (48×48, formato RPG Maker); detalles y licencia en `docs/credits.md`. Los packs prohíben modificar los tiles para uso comercial, así que se usan **sin modificar** (solo conversión de formato).
- **Tejados**: los del pack si los hay; si no, tejados simples dibujados por nosotros y recoloreados por casa.
- **Personajes**: jugador y 4-5 NPC dibujados por nosotros, estilo clásico de RPG de monstruos, acorde a la paleta del pack.
- **Dibujado por nosotros**: criaturas (preferentemente tecnológicas, sin ser obligatorio), equipos de red, iconos de objetos, hierba alta y UI. Se adaptan a la escala y paleta del pack.
- **Fuente**: pixel font con licencia OFL de Google Fonts.
- **Audio**: CC0 (elección pendiente).
- Los LEDs y estados no dependen solo del color: llevan forma o icono (accesible para daltónicos).
