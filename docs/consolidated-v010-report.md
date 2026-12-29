# Informe consolidado V0.1.0 — Judgment of the Fallen Wings

**Rama:** `develop`  
**Estado:** Implementada en repositorio. **No aprobada** hasta confirmación del propietario.  
**Documento Maestro de Preproducción V0.1:** no encontrado en repositorio, Project store ni user store (ausencia registrada; no se inventó contenido).

## Resumen

V0.1.0 entrega una build integrada jugable de la **Costa del Apocalipsis (sección 01 ampliada)** con movimiento avanzado de ALIA, combate v1, tres arquetipos de enemigo provisionales, almas y reliquias, HUD, guardado v3, parallax 2.5D y herramientas de QA/automatización.

## Implementado

1. Movimiento ALIA (accel/decel, doble salto, dash, aire, coyote, buffer, salto variable).
2. Combate v1 (combo 3 golpes, pesado, aéreo, esquiva, bloqueo, contra preliminar, hitbox/hurtbox, hitstop, sacudida de cámara).
3. Enemigos: soldado condenado, criatura alada, guardián corrupto (IA con telegraphs provisionales).
4. Salud, almas, reliquias, respawn, guardado local versión 3.
5. Cámara: look-ahead, zoom por zona, límites ampliados (~1536 px).
6. Nivel modular Costa (96 tiles de ancho, rutas verticales, entrada bloqueada, zona jefe futuro).
7. HUD y menú de pausa (perfil gráfico, locale, reinicio).
8. Overlay F3 con FPS, renderer, ms, enemigos y partículas.
9. Scripts `tools/*.sh` y `tools/*.ps1` (Windows).
10. Especificación de arte externo en español (`assets/art_pipeline/ESPECIFICACION_ARTE_ES.md`).

## Pendiente / fuera de alcance V0.1.0

- Arte y animación final; catálogo definitivo de reliquias y Juicio avanzado.
- Jefe jugable; desbloqueo de entrada bloqueada.
- Confirmación de Forward+ en hardware del propietario.
- Documento Maestro de Preproducción V0.1 (no localizado).

## Cómo probar (propietario)

```bash
git clone https://github.com/richardrojascid/JudmentOTFW.git
cd JudmentOTFW
git checkout develop
git pull origin develop
```

Abrir `project.godot` en Godot 4.8+ (o 4.x estable) y ejecutar, o:

```bash
godot --path .
```

Controles provisionales: mover A/D, salto Espacio, ataque ligero J, pesado K, dash L/Shift, bloqueo U, interactuar E, pausa Esc, FPS F3.

## Pruebas reales (VM cloud, 2026-12-29)

| Paso | Comando | Resultado |
|------|---------|-----------|
| QA completo | `./tools/qa_all.sh` | Ver log abajo |
| Godot | `godot --version` | `4.8.stable.official.6b1d9928d` |
| Display | `DISPLAY=:1`, OpenGL Compatibility, Mesa llvmpipe |

**FPS (VM cloud, perfil medio, 180 fotogramas en Costa):**

```bash
DISPLAY=:1 godot --path . --scene res://tools/measure_fps_runner.tscn
```

Salida medida: `[fps_sample] frames=180 fps=60 renderer=gl_compatibility profile=medium`

## Activos provisionales

Sprites de enemigos, almas, tilesets y fondos en `assets/provisional/` — originales, sustituibles sin cambiar lógica de gameplay.

## Riesgos conocidos

- Rendimiento en VM sin GPU no representa el PC del propietario.
- Exportación omitida si faltan plantillas oficiales de Godot.