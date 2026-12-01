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

| Movimiento | Capa | Efecto (propuesta) |
|---|---|---|
| Par trenzado | 1 | Daño medio, precisión alta |
| Señal de radio | 1 | Daño medio, puede fallar (interferencias) |
| Fibra óptica | 1 | Daño alto, prioridad alta |
| Ethernet | 2 | Daño medio estándar (envía tramas) |
| ARP | 2 * | Sin daño: "resuelve" al rival, baja su evasión |
| VLAN | 2 | Aísla: reduce el daño recibido 1 turno |
| IP | 3 | Daño medio estándar |
| ICMP (ping) | 3 | Sin daño: revela tipo y estadísticas del rival |
| TCP | 4 | 2 turnos: turno 1 "SYN → SYN-ACK" (sin daño); turno 2 "ACK + datos": nunca falla |
| UDP | 4 | Instantáneo, daño medio, precisión 70 % |
| DNS | 7 | Sin daño: revela la debilidad del rival (puerto 53) |

\* ARP trabaja entre capa 2 y 3 (traduce IP → MAC); la ficha lo indica.

Hasta 4 movimientos por criatura; se aprenden más al subir de nivel.
Daño (ajustable en `data/`): `dmg = floor(((2*L/5 + 2) * power * atk/def) / 50 + 2) * efectividad * stab`.

## 4. Captura = conectar a tu red

Cada criatura salvaje es un dispositivo sin red. Para capturarla se le asigna una **IP válida** en una de las **redes de captura** del jugador (el equivalente a las "bolas").

### 4.1 Redes de captura (las "bolas")

Cada una es una red privada de una clase, con su máscara por defecto. Definidas en `data/capture_networks.json`.

| Red | Ejemplo | Máscara | Hosts | Lo que enseña | Se obtiene en |
|---|---|---|---|---|---|
| **Red Clase C** | 192.168.1.0 | 255.255.255.0 (/24) | 254 | Solo cambia el último octeto | Región 1 |
| **Red Clase B** | 172.16.0.0 | 255.255.0.0 (/16) | 65 534 | Dos octetos de host: `172.16.0.255` y `172.16.1.0` **sí** son válidas | Región 2 |
| **Red Clase A** | 10.0.0.0 | 255.0.0.0 (/8) | 16 777 214 | Tres octetos de host | Región 3 |

Rangos privados reales (RFC 1918): `10.0.0.0/8`, `172.16.0.0/12` (de 172.16.x.x a 172.31.x.x), `192.168.0.0/16`. En el juego se explica que las clases son un sistema antiguo, todavía útil para aprender, y que hoy se usa CIDR.

**Regla de juego (revisable):** las criaturas más raras o de nivel alto solo se pueden conectar a redes de mayor clase ("necesitan una red más grande"). Cada criatura indica en `creatures.json` la clase mínima (`min_network_class`).

### 4.2 Validación (lógica pura en `src/network/`)

- La IP tiene que estar dentro de la red elegida → si no, "no se conecta" (feedback jugable).
- No puede ser la dirección de **red** ni la de **broadcast**.
- No puede ser la de la **puerta de enlace** (por convención la primera IP usable, configurable por red) ni la de otro dispositivo → **conflicto de IP**: la criatura queda **bloqueada** hasta que se reasigna una IP libre a ella o al dispositivo en conflicto.
- Los formatos inválidos (octeto > 255, menos de 4 octetos…) no conectan.

## 5. Regiones y gimnasios (alineados por capa)

La captura en cada región añade un concepto de la capa de su gimnasio.

| Región | Gimnasio | Nuevo en la captura | Puzzle de diagnóstico |
|---|---|---|---|
| 1 | Física (1) | Red Clase C; el jugador elige solo la IP del host | Cable desconectado, cable dañado/puerto equivocado, switch apagado (LEDs, tester de cables, `ping`) |
| 2 | Enlace (2) | Red Clase B; la criatura debe estar en la **VLAN** correcta del switch de la base | MAC, tabla del switch, VLAN mal asignada (tabla ARP, `show mac`) |
| 3 | Red (3) | Red Clase A; el jugador configura **máscara** (subredes /25, /26…) y **puerta de enlace** | IP/máscara/gateway erróneos, rutas (`ipconfig`, `tracert`) |
| 4 | Transporte (4) y Aplicación (7) | **DHCP** (captura automática) frente a IP estática; puertos | Firewall/ACL, puertos cerrados, DNS y DHCP caídos (`nslookup`) |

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
