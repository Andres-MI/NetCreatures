# Changelog

## Fase 0 — Preparación

- Proyecto Godot 4.7.2 (GL Compatibility, 1280×720) con GUT 9.7.1.
- Esquemas de datos en `docs/data_schemas.md` y datos de ejemplo en `data/` (tabla de tipos completa, balance, 4 movimientos, 2 criaturas, redes de captura C/B/A, APIPA y Reserva DHCP, insignias y temas de estadísticas).
- `DataLoader` (autoload) + `DataValidator` (lógica pura) con mensajes de error en español y tests unitarios.
- Exportación web sin threads: `tools/export_web.sh` (local) y workflow manual `Export Web` en GitHub Actions (solo `workflow_dispatch`).
- `tools/run_tests.sh` para ejecutar los tests sin interfaz.
- Contenido de redes revisado por `network-validator`; correcciones aplicadas.

## Fase 1 — Captura por IP + guardado

- `GameState` (captura, conflictos de IP y de puerta de enlace, equipo/Servidor, estadísticas por tema) y `SaveManager` (autoguardado atómico, exportar/importar en archivo y código `NC1:`), con tests.
- 4 criaturas de la Región 1 (Cablisk, Wyfox, Portoise, Routowl), zona de encuentros de Pueblo Bus, diálogo del profesor y textos de feedback revisados por `network-validator`.
- Pueblo Bus con tiles de CreativaStudio sin modificar, jugador por rejilla, profesor y NPC, hierba alta, diálogo de captura, pantalla de la base, estadísticas y menú de guardado.
- Arte provisional (placeholders) para criaturas y personajes.
- Probado en web: captura, recarga de página y continuar.

- Pueblo Bus rehecho con los tilesets 16x16 de Tuxemon (CC-BY-SA 4.0) escalados x3; personajes placeholder de 16x24.
- Criaturas de la Región 1 y personajes con sprites de Tuxemon: Cablorm, Wavolt, Framix y Routron (antes Cablisk, Wyfox, Portoise y Routowl).
- Probado también en web: importar archivo, resolver una IP duplicada desde la base (desbloquea a las dos), descargar la partida y recargar.
- Corregido: el cuadro de importar mostraba una copia recortada de los archivos grandes.

## Fase 2 — Combate por turnos

- Motor de combate 1 vs 1 con tabla de tipos, fórmula de daño y efectos de TCP, UDP, ICMP, DNS, ARP y VLAN, con tests.
- 6 movimientos nuevos (Ethernet, ARP, VLAN, IPv4, UDP, DNS) y listas de movimientos nuevas para las 4 criaturas.
- Pantalla de combate con ficha del movimiento y modo de práctica en localhost desde la base.
- Encuentros salvajes: elegir entre combatir, capturar o marcharse. Experiencia, subida de nivel y movimientos nuevos; al perder se vuelve a casa sin penalización y entrar en casa cura al equipo.
- Contenido revisado por `network-validator`; correcciones aplicadas.
- Probado en web: combate de práctica completo, y encuentros salvajes ganado y perdido.

## Fase 3 — Gimnasio 1 (Física)

- Ciudad Estrella (salida este de Pueblo Bus) y el interior del gimnasio, con una clase base común para los mapas.
- Puzzle de cableado con 3 averías: el estado de los enlaces y del `ping` se calcula a partir de los cables, no está escrito a mano. LEDs y `ping` desde el principio; tester de cables tras la primera avería. Se guarda tras cada una.
- Combate por equipos contra Vera (Wavolt y Coilith), con interferencia en la sala. Movimientos nuevos: FTP y STP (cable).
- Insignia Física y estadísticas del tema de diagnóstico físico.

## Preparación para itch.io

- Pantalla de créditos (autores de los gráficos y licencias de Godot) desde el título.
- La exportación ya no incluye los packs de CreativaStudio ni los placeholders, que no se usan y no se pueden redistribuir.
- `tools/package_itch.sh` genera el ZIP para subir. Guía en `docs/publishing.md`.
