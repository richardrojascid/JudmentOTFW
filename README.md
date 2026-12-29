# Judgment of the Fallen Wings

JudmentOTFW con Godot y Cursor.

**Versión actual:** V0.0.1  
**Estudio provisional:** Nexora Games  
**Motor:** Godot 4.x estable  
**Lenguaje:** GDScript tipado  

Este repositorio contiene la base técnica de *Judgment of the Fallen Wings*, un metroidvania de fantasía oscura con combate hack and slash y presentación 2.5D. La V0.0.1 solo entrega estructura, documentación, reglas y una escena de validación. No incluye combate completo, enemigos finales, cinemáticas ni sistemas avanzados.

## Estado

La V0.0.1 está implementada y **pendiente de confirmación del propietario**. No se considera aprobada hasta que el propietario verifique que el proyecto abre y que `TechnicalSandbox` funciona.

## Cómo abrir el proyecto

1. Instalar Godot 4.x estable (esta base se preparó con Godot 4.8.stable).
2. Abrir el Project Manager de Godot.
3. Importar `/workspace/project.godot` o la carpeta del repositorio.
4. Ejecutar el proyecto. La escena principal es `scenes/technical/technical_sandbox.tscn`.

Desde terminal:

```bash
godot --path . --editor
godot --path . --scene res://scenes/technical/technical_sandbox.tscn
```

Controles provisionales del sandbox:

- A / Flecha izquierda: mover a la izquierda
- D / Flecha derecha: mover a la derecha
- Espacio / W / Flecha arriba: salto de validación
- F3: mostrar u ocultar el indicador de FPS

## Documentación

- [GDD.md](GDD.md) — diseño
- [TDD.md](TDD.md) — arquitectura técnica
- [ART_BIBLE.md](ART_BIBLE.md) — dirección visual
- [STORY_BIBLE.md](STORY_BIBLE.md) — narrativa confirmada
- [ROADMAP.md](ROADMAP.md) — versiones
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

No publicar este repositorio en remoto sin autorización expresa del propietario.
