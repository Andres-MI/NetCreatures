# Changelog

## Fase 0 — Preparación

- Proyecto Godot 4.7.2 (GL Compatibility, 1280×720) con GUT 9.7.1.
- Esquemas de datos en `docs/data_schemas.md` y datos de ejemplo en `data/` (tabla de tipos completa, balance, 4 movimientos, 2 criaturas, redes de captura C/B/A, APIPA y Reserva DHCP, insignias y temas de estadísticas).
- `DataLoader` (autoload) + `DataValidator` (lógica pura) con mensajes de error en español y tests unitarios.
- Exportación web sin threads: `tools/export_web.sh` (local) y workflow manual `Export Web` en GitHub Actions (solo `workflow_dispatch`).
- `tools/run_tests.sh` para ejecutar los tests sin interfaz.
- Contenido de redes revisado por `network-validator`; correcciones aplicadas.
