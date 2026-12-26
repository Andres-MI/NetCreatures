# Fase 4 — Región 2 y Gimnasio Enlace

Estado: **propuesta, pendiente de aprobación**. Solo está programado el modelo de red conmutada (`src/network/switched_lan.gd`: tabla MAC, VLAN, seguridad de puerto, bucles y Spanning Tree), que hace falta sea cual sea la respuesta a las preguntas del final.

## 1. Objetivo

En la Región 1 el alumno aprendió que sin LED no hay enlace. Ahora se encuentra lo contrario: **el LED está encendido y aun así no hay comunicación**. El problema está en la capa 2: MAC, VLAN o un bucle.

Se juega por su cuenta, así que la dificultad supone entrenar entre gimnasios.

## 2. Recorrido

1. Con la Insignia Física se abre la salida de Ciudad Estrella hacia **Villa Anillo**.
2. **Villa Anillo**: una calle circular. Un vecino cuenta que hace poco se cortó un tramo y nadie se quedó aislado, porque se iba por el otro lado. La administradora de la red da la **Red clase B con su Router** y explica las VLAN.
3. **Ruta con hierba alta** entre los dos pueblos: criaturas nuevas de nivel 8 a 12.
4. **Ciudad Árbol**: una plaza alta (núcleo), dos plazas medias (distribución) y las calles con las casas (acceso). Allí está el **Gimnasio Enlace**.
5. Tres averías, combate con el líder e **Insignia Enlace**.

## 3. Captura: clase B y VLAN

- Las criaturas nuevas piden una red de **clase B** (regla de juego, `design.md` §4.1). La validación de la IP es la misma; lo nuevo es que `172.16.0.255` y `172.16.1.0` **sí** son válidas.
- Al capturar se elige también la **VLAN del puerto** al que se conecta la criatura. En la base hay una VLAN por red, como es habitual en la realidad:

| VLAN | Nombre | Red | Puerta de enlace |
|---|---|---|---|
| 10 | Clase C | `192.168.1.0/24` | `192.168.1.1` |
| 20 | Clase B | `172.16.0.0/16` | `172.16.0.1` |

- **Si la VLAN no corresponde a la red de su IP**, la criatura se captura pero queda **aislada**: tiene enlace e IP correcta, pero no llega a su puerta de enlace. No puede ir en el equipo hasta que se cambia la VLAN de su puerto en la base.
- Las criaturas que ya se tenían pasan a la VLAN 10 sin que el alumno haga nada.
- Estadística nueva: `vlan_assignment` ("Asignar VLAN").

## 4. Criaturas y movimientos

![Criaturas propuestas](screens/region2_creatures.png)

| Criatura | Tipo | Sprite de Tuxemon | Autor (CC-BY-SA 4.0) | Movimientos propios |
|---|---|---|---|---|
| Lumotl | Física | Axolightl | Cavalcadeur y josepharaoh99 | Fibra multimodo |
| Bitboar | Enlace | Pigabyte | josepharaoh99 | Spanning Tree |
| Peekit | Enlace | Eyenemy | Cavalcadeur | Sniffer |
| Portray | Transporte | Nostray | Sanglorian | Control de flujo |
| Webug | Aplicación | Vamporm | Spalding004 | HTTP y HTTPS |
| **Bridgon** (solo del líder) | Enlace | Allagon | Spalding004 y Chickenshowman | Spanning Tree |

Los **6 movimientos nuevos** ya están definidos en `design.md` §3.2: Fibra multimodo, Spanning Tree, Sniffer, Control de flujo, HTTP y HTTPS. Requieren efectos nuevos en el motor: revelar movimientos, copiar el último si iba sin cifrar, limpiar cambios negativos y protegerse de ellos.

Bridgon representa el **switch**: aprende dónde está cada equipo por su MAC. Si conoce la MAC de destino, envía la trama solo por ese puerto; si es un broadcast o aún no la conoce, por todos los de la VLAN.

## 5. Gimnasio Enlace

Topología en árbol: **SW-N** (núcleo) con **SW-A** y **SW-B** colgando de él, unidos por enlaces troncales (802.1Q).

| Equipo | IP | VLAN | Conectado a |
|---|---|---|---|
| SRV (abre la puerta) | 192.168.10.10/24 | 10 | SW-N, puerto 5 |
| PC-1 | 192.168.10.11/24 | 10 | SW-A, puerto 1 |
| PC-2 | 192.168.10.12/24 | 10 | SW-B, puerto 1 |
| PC-3 (invitados) | 192.168.20.13/24 | 20 | SW-B, puerto 2 |

PC-3 está en otra VLAN y otra red **a propósito**: no debe llegar al servidor.

Herramientas: LEDs y `ping` (ya se tienen), **`ipconfig /all`** (muestra la IP y la MAC de un PC) y **`arp -a`** (qué MAC responde por cada IP) y **la gestión del switch** (tabla MAC, VLAN de cada puerto y Spanning Tree).

### Avería 1 — El impostor (guiada)

- **Síntoma**: todos tienen LED y el `ping` a `192.168.10.10` responde, pero la puerta no se abre.
- **Pistas**: `arp -a` en PC-1 muestra qué MAC contesta por esa IP, y no es la de la etiqueta del servidor. Es una impresora mal configurada con la **IP del servidor**, y nadie sabe dónde está enchufada.
- **Arreglo**: buscar esa MAC en la tabla del switch, que indica el puerto, y desconectar la impresora. Desconectar otro equipo cuenta como error.
- **Aprende**: la IP se puede repetir por error; la MAC identifica la tarjeta de red. ARP dice qué MAC tiene una IP y la tabla del switch dice en qué puerto está esa MAC.

### Avería 2 — En la VLAN equivocada

- **Síntoma**: PC-2 no llega al servidor. Hay LED y su IP es correcta.
- **Pistas**: su MAC sí aparece en la tabla de SW-B, pero en la **VLAN 20**.
- **Arreglo**: pasar el puerto 1 de SW-B a la VLAN 10.
- **Trampa**: pasar SRV a la VLAN 20 hace que PC-2 responda, pero deja sin servidor a PC-1. La avería solo se resuelve si llegan los dos y PC-3 sigue en una VLAN distinta de la del servidor (se comprueba la VLAN, no solo el `ping`).
- **Aprende**: dos equipos en el mismo switch pueden estar en redes separadas.

### Avería 3 — El bucle

- **Síntoma**: nadie llega a nadie y **todos los LEDs parpadean sin parar**.
- **Pistas**: alguien conectó un cable entre SW-A y SW-B "para tener otro camino". Con Spanning Tree desactivado, los broadcast dan vueltas sin fin: es una **tormenta de broadcast**. Mientras dura, la tabla MAC sale como "inestable": las direcciones saltan de un puerto a otro.
- **En la ficha**: los switches gestionables suelen traer Spanning Tree activado; aquí alguien lo había desactivado.
- **Arreglo**: activar **Spanning Tree**, que bloquea uno de los enlaces y lo deja de reserva. Quitar el cable también para la tormenta, pero el técnico pide conservar el segundo camino: lo comprueba desconectando un enlace, y todo debe seguir funcionando.
- **Aprende**: la redundancia es buena, pero en capa 2 necesita Spanning Tree. Es la misma idea que Villa Anillo.

Estadística `diagnosis_datalink`, con las mismas reglas que el Gimnasio 1: un acierto por avería resuelta y un error por cada cambio en algo que estaba bien. Mirar no cuenta como error.

## 6. Líder

- **Hugo**, administrador de sistemas. Tranquilo, lo quiere todo documentado y etiquetado.
- **Equipo**: Peekit nv. 12, Bitboar nv. 13 y Bridgon nv. 15. Los niveles finales se ajustan con la simulación: que entrenar 1 o 2 criaturas a nivel 14-16 baste si se eligen bien los ataques.
- **Lo que enseña**: un sniffer captura todo lo que le llega, pero no puede leer lo cifrado. En el juego, Peekit copia HTTP y no HTTPS (regla de juego). Spanning Tree se activa antes de que haya problemas.
- **Cómo ganar**: Física es muy eficaz contra Enlace (regla de juego).

## 7. Orden de trabajo

1. **4a**: Ruta, Villa Anillo, clase B, VLAN en la captura y en la base.
2. **4b**: criaturas y movimientos nuevos, con sus efectos y tests.
3. **4c**: Ciudad Árbol, Gimnasio Enlace y líder.

## 8. Preguntas

1. **VLAN en la captura**: ¿una VLAN por red y criatura "aislada" si no coincide (propuesta)? La alternativa es dejar las VLAN solo para el gimnasio y que la captura solo añada la clase B.
2. **Avería 3**: ¿exigir Spanning Tree (propuesta) o dar por bueno también quitar el cable?
3. **Seguridad de puerto**: decidido, no se usa (no se da en 1º). La avería 1 pasa a ser la IP duplicada que se localiza con ARP y la tabla MAC.
4. **Criaturas y nombres**: ¿te valen las seis y el líder Hugo?
5. **Ping de campo** (detectar criaturas ocultas): ¿lo dejo para más adelante (propuesta) o entra en esta fase?
