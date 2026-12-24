# CLAUDE.md — NetCreatures (título provisional)

Juego de captura y combate por turnos (original, inspirado en el género) para enseñar **redes** a alumnos de **1º de SMR** (módulo Redes Locales). Se juega en navegador, por su cuenta, como complemento a las clases: entrenar y subir de nivel es parte del juego.

- Diseño del juego: **`docs/design.md`** (léelo antes de tocar reglas o contenido).
- Idioma: documentación y texto del juego en **español**. Código, archivos, variables y commits en **inglés**.

## 1. Reglas de oro

1. **El aprendizaje está en la mecánica, no en preguntas.** Si el jugador falla, la consecuencia es jugable (criatura bloqueada, red caída), no un "incorrecto".
2. **Datos de redes reales y correctos.** Todo contenido o lógica de red pasa por `network-validator` antes de cerrarse. Si hay duda, se pregunta; no se inventa. Las reglas que son solo de juego (p. ej. el ciclo 4→1 de tipos) nunca se presentan al alumno como hechos de redes.
3. **Sin propiedad intelectual ajena.** Nombres, diseños, música y sprites originales o con licencia que permita publicar el juego (CC0 preferente), anotados en `docs/credits.md` con sus restricciones. Los tiles de CreativaStudio se usan **sin modificar** (su licencia prohíbe modificarlos con fines comerciales): solo conversión de formato. Lo dibujado por nosotros (criaturas, personajes, equipos de red, UI) va en carpetas propias.
4. **Data-driven.** Criaturas, movimientos, tipos, redes de captura, diálogos y puzzles en JSON dentro de `data/`. El profesor amplía contenido sin tocar lógica. Valores de balance nunca en código.
5. **Una fase cada vez.** No empezar la siguiente sin aprobación del usuario.
6. **Dudas de reglas de juego o de contenido de redes: preguntar** antes de decidir.

## 2. Stack

- **Godot 4.7.x** (binario descargado en el contenedor, nunca en el PC del usuario), GDScript con tipado estático. Exportación **Web sin threads** (no necesita cabeceras COOP/COEP; sirve para itch.io).
- 1280×720, ratón + teclado. Funciona sin conexión una vez cargado.
- Guardado en `user://` (IndexedDB en web) **+ exportar/importar partida** (ver design.md §7).
- Tests con **GUT 9.x**. Publicación prevista en **itch.io**.

```bash
godot --headless --path . --import                                              # importar recursos
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit   # tests
godot --headless --path . --export-release "Web" build/web/index.html           # exportar web
tools/package_itch.sh                                                           # ZIP para itch.io (docs/publishing.md)
python3 -m http.server -d build/web 8000                                        # probar (no funciona con file://)
```

Las plantillas de exportación también se descargan en el contenedor. La web se prueba con Chromium sin ventana (Playwright). Repositorio **privado**.

**Builds manuales.** El presupuesto de GitHub Actions es bajo: los workflows solo se lanzan a mano (`workflow_dispatch`), nunca en push ni en PR. Exportar en local debe ser un solo comando (`tools/export_web.sh`). Publicación en itch.io (`butler`) solo cuando el usuario lo pida.

### Carpetas

```
data/        creatures.json, moves.json, type_chart.json, capture_networks.json, puzzles/, dialogues/
src/core/    autoloads: GameState, SaveManager, DataLoader
src/network/ lógica de IPs/subredes: clases puras, sin UI, muy testeadas
src/capture/ src/battle/ src/gym/ src/ui/
scenes/  tests/  docs/  tools/ (scripts: export, conversión de tiles, generación de sprites)  .claude/agents/
assets/tilesets/  packs originales (zip, sin modificar)
assets/art/       arte propio generado por código (criaturas, personajes, equipos, UI)
```

## 3. Fases

Cada fase termina con: código funcionando, tests pasando, exportación web probada por HTTP y nota en `docs/changelog.md`. **Parar y pedir aprobación al acabar cada fase.**

- **Fase 0 — Preparación**: proyecto Godot + GUT, esquemas JSON (`creatures`, `moves`, `type_chart`, `capture_networks`) + `DataLoader` con validación, workflow de export web manual (`workflow_dispatch`) + `tools/export_web.sh`, escena vacía exportada. *Hecho*: tests vacíos pasan y el export abre servido por HTTP.
- **Fase 1 — Captura por IP + guardado**: zona mínima, jugador que se mueve, 4 criaturas de la Región 1; UI de la base; diálogo de asignar IP; validación completa (rango, red/broadcast, gateway, duplicada) con tests exhaustivos; estado "bloqueada" y su resolución. `SaveManager` con guardado automático, **exportar/importar** y **estadísticas del alumno** (aciertos/errores por tema) en el formato del guardado. *Hecho*: se capturan 4 criaturas, el conflicto bloquea y se arregla, la partida sobrevive a recargar la página y a exportar→importar.
- **Fase 2 — Combate por turnos**: 1 vs 1, 4 movimientos, tabla de tipos, fórmula de daño, efectos de protocolo (TCP, UDP, ICMP, DNS, ARP, VLAN) testeados, ficha del movimiento.
- **Fase 3 — Gimnasio 1 (Física)**: `docs/gym1.md` primero; 3 averías crecientes; herramientas LEDs, tester de cables, `ping`; líder e insignia. *Hecho*: un alumno novato captura, diagnostica, gana la insignia y continúa con la partida guardada. **Cierra el MVP.**
- **Post-MVP** (no tocar sin aprobar el MVP): Fase 4 Región 2 + Gim. Enlace · Fase 5 Región 3 + Gim. Red · Fase 6 Región 4 + Gim. Transporte y Aplicación · Fase 7 legendarios (capas 5-6) · Fase 8 sandbox del profesor. Contenido de cada región en design.md §6.

## 4. Convenciones

- Una responsabilidad por script; señales entre sistemas.
- Tests obligatorios en `src/network/`, `src/battle/` y `SaveManager`. Tests de UI solo si son baratos.
- Commits pequeños: `feat:`, `fix:`, `test:`, `data:`, `docs:`.
- **Autoría:** commits como `Andres-MI` (config local del repo), **sin** líneas `Co-Authored-By` ni menciones a Claude.

### Gitflow
- `main`: solo versiones estables. `develop`: integración.
- Cada tarea en una rama desde `develop`: `feature/<nombre>` o `fix/<nombre>`.
- Se integra en `develop` mediante **pull request** (nunca push directo a `develop` ni a `main`).
- Versión: PR de `develop` a `main` cuando el usuario lo pida.

## 5. Agentes (`.claude/agents/`)

| Agente | Modelo | Uso |
|---|---|---|
| `game-architect` | sonnet | Diseño, esquemas, docs de diseño |
| `gameplay-dev` | sonnet | Implementación GDScript |
| `network-validator` | sonnet | Revisión de contenido y lógica de redes (solo lectura) |
| `content-writer` | haiku | Rellenar `data/` siguiendo esquemas |
| `tester` | haiku | Ejecutar tests/export y resumir fallos |

**Delegación (optimizar coste):** cada subagente arranca sin contexto, así que delegar solo sale a cuenta en tareas **grandes, paralelizables o de volumen**. Las tareas pequeñas las hace el agente principal. `network-validator` se lanza **una vez por tarea** sobre todo lo que cambió, no por archivo. Los fallos se devuelven con un resumen corto, nunca con logs enteros.
