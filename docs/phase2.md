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

## Pendiente de decidir

1. Encuentros salvajes: ¿combate antes de capturar, elegir entre combatir o capturar, o solo captura como ahora?
2. Experiencia y subida de nivel: ¿con qué combates y a qué ritmo?
3. Qué pasa al perder un combate que no sea de práctica.

La Interferencia está en el motor y tiene tests, pero ninguna zona la usa todavía (Gimnasio 1).
