# Fase 2 — Combate por turnos

## Qué incluye

- Motor 1 vs 1 en `src/battle/` (lógica pura, sin UI): `BattleMath` (fórmulas), `Battler` (copia de la criatura), `BattleEngine` (turnos y efectos), `BattleAI` (rival).
- El motor devuelve una lista de eventos y `BattleScreen` los muestra con los textos de `data/battle_text.json`.
- 10 movimientos: UTP, Wi-Fi, Ethernet, ARP, VLAN, IPv4, ICMP, TCP, UDP y DNS, cada uno con su ficha.
- Se entra desde la base con **Entrenar (localhost)**: combate contra una criatura propia. No se guarda nada.

## Orden del turno

Prioridad del movimiento → impulso de DNS → velocidad → azar en caso de empate. VLAN tiene prioridad 2 para que el escudo esté puesto antes del ataque.

## Decisiones provisionales (se pueden cambiar en `data/`)

1. TCP tiene potencia 130: tarda 2 turnos, y con 90 rendía menos que dos ataques normales.
2. Se añaden Ethernet e IPv4 para que las criaturas de Enlace y Red tengan un ataque de su tipo.
3. El tipo y la vida exacta del rival están ocultos hasta usar ICMP. La barra de vida sí se ve.
4. El rival elige el mejor ataque el 75 % de las veces; el resto, al azar.
5. Las criaturas capturadas antes de esta fase conservan sus movimientos antiguos.

## Encuentros, experiencia y derrota (aprobado)

- En un encuentro salvaje se elige: **capturar** (IP), **combatir** con una criatura del equipo o **marcharse**. Ganar no captura: la criatura salvaje se va.
- La experiencia se gana al vencer combates salvajes (y de gimnasio en la Fase 3), nunca en localhost.
- La vida y los usos se conservan entre combates salvajes. Entrar en casa cura a todas las criaturas.
- Al perder, el jugador aparece en la puerta de casa con las criaturas curadas y sin penalización.
- Huir conserva el daño recibido y no da experiencia.

Provisional: 10 puntos por nivel del rival y 30 × nivel para subir (unas 3 victorias contra rivales de tu nivel).

La Interferencia está en el motor y tiene tests, pero ninguna zona la usa todavía (Gimnasio 1).
