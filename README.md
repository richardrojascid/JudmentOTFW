# Judgment of the Fallen Wings

JudmentOTFW con Godot y Cursor.

**Versión actual:** V0.0.2  
**Estudio provisional:** Nexora Games  
**Motor:** Godot 4.x estable  
**Lenguaje:** GDScript tipado  

Este repositorio contiene la base técnica de *Judgment of the Fallen Wings*, un metroidvania de fantasía oscura con combate hack and slash y presentación 2.5D. La V0.0.2 añade la primera sala jugable provisional de Costa del Apocalipsis, un controlador de ALIA más estable, cámara con look-ahead y zonas, reliquia de prueba con interacción y guardado de posición. Sigue sin incluir combate completo, enemigos finales, cinemáticas ni sistemas avanzados de Juicio.

## Estado

La V0.0.1 fue confirmada por el propietario el 2026-12-29. V0.0.2 está **implementada y pendiente de confirmación del propietario**; no se declara aprobada hasta que el propietario confirme que funciona.

## Cómo abrir el proyecto

1. Instalar Godot 4.x estable (esta base se preparó con Godot 4.8.stable).
2. Abrir el Project Manager de Godot.
3. Importar `project.godot` o la carpeta del repositorio.
4. Ejecutar el proyecto. La escena principal es `scenes/world/costa_apocalipsis_sala01.tscn`.

Desde terminal:

```bash
godot --path . --editor
godot --path .   # escena principal: Costa del Apocalipsis — Sala 01
godot --path . --scene res://scenes/technical/technical_sandbox.tscn
```

Controles provisionales:

- A / Flecha izquierda: mover a la izquierda
- D / Flecha derecha: mover a la derecha
- Espacio / W / Flecha arriba: salto (coyote time y jump buffer en V0.0.2)
- E / Enter: interactuar (reliquia de prueba)
- F3: mostrar u ocultar el indicador de FPS

El juego guarda la posición en el slot 0 de forma periódica y al salir.

## Documentación

- [GDD.md](GDD.md) — diseño
- [TDD.md](TDD.md) — arquitectura técnica
- [ART_BIBLE.md](ART_BIBLE.md) — dirección visual
- [STORY_BIBLE.md](STORY_BIBLE.md) — narrativa confirmada
- [ROADMAP.md](ROADMAP.md) — versiones
- [docs/GRAPHICS_PROFILE_REVIEW.md](docs/GRAPHICS_PROFILE_REVIEW.md) — notas de perfiles gráficos
- [ASSET_LICENSES.md](ASSET_LICENSES.md) — licencias
- [CHANGELOG.md](CHANGELOG.md) — historial
- [TEST_PLAN.md](TEST_PLAN.md) — plan de pruebas
- [PROJECT_STATUS.md](PROJECT_STATUS.md) — estado y pendientes

## QA

```bash
./tools/qa_all.sh
```

Los recursos de `assets/provisional/` son marcadores técnicos originales, no arte final.

## Publicación

El propietario autorizó commit y push para que los cambios queden disponibles en GitHub.