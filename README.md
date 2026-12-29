# Judgment of the Fallen Wings

JudmentOTFW con Godot y Cursor.

**Versión actual:** V0.1.0  
**Estudio provisional:** Nexora Games  
**Motor:** Godot 4.x estable (preparado con 4.8)  
**Lenguaje:** GDScript tipado  

Metroidvania de fantasía oscura con combate hack and slash y presentación 2.5D. V0.1.0 integra la **Costa del Apocalipsis (sección 01)** con movimiento avanzado de ALIA, combate v1, enemigos provisionales, almas, reliquias, HUD y guardado versión 3.

## Estado

V0.0.1 confirmada por el propietario (2026-12-29). **V0.1.0 está implementada y pendiente de confirmación del propietario.**

## Cómo abrir el proyecto

1. Instalar Godot 4.8+ o 4.x estable.
2. Importar `project.godot`.
3. Ejecutar. Escena principal: `scenes/world/costa_apocalipsis_sala01.tscn`.

```bash
./tools/run_editor.sh   # editor
./tools/run_game.sh     # jugar
./tools/run_tests.sh    # QA
```

Windows: `tools\run_game.ps1`, `tools\run_editor.ps1`, `tools\run_tests.ps1` (Git Bash/WSL para tests completos).

### Controles provisionales

| Acción | Teclado |
|--------|---------|
| Mover | A / D |
| Salto | Espacio |
| Ataque ligero / combo | J |
| Ataque pesado | K |
| Dash / esquiva | L / Shift |
| Bloqueo / contra (ventana) | U |
| Interactuar | E |
| Pausa | Esc |
| FPS / diagnóstico | F3 |

Durante el desarrollo, la esquina inferior izquierda muestra `V0.1.0 | rama | commit`. Si esa línea no aparece, Godot no está ejecutando esta copia del proyecto.

Mando: A salto, X ligero, Y pesado, B dash, LB bloqueo, stick izquierdo mover.

## Documentación

- [GDD.md](GDD.md) — diseño
- [TDD.md](TDD.md) — arquitectura
- [docs/consolidated-v010-report.md](docs/consolidated-v010-report.md) — informe V0.1.0
- [assets/art_pipeline/ESPECIFICACION_ARTE_ES.md](assets/art_pipeline/ESPECIFICACION_ARTE_ES.md) — pipeline arte externo
- [ROADMAP.md](ROADMAP.md), [PROJECT_STATUS.md](PROJECT_STATUS.md), [TEST_PLAN.md](TEST_PLAN.md), [CHANGELOG.md](CHANGELOG.md)

## QA

```bash
./tools/qa_all.sh
```

Los archivos en `assets/provisional/` son marcadores técnicos originales, no arte final.

## Publicación

El propietario autorizó commit y push a `origin/develop` para probar de inmediato.