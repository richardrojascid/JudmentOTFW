# Notas de revisión de perfiles gráficos (V0.0.2)

Documento de apoyo para validar `low`, `medium` y `high` en hardware real. No sustituye pruebas del propietario.

## Entorno de validación CI / agente

- Renderer por defecto del proyecto: **OpenGL Compatibility** (`gl_compatibility`)
- VM sin Vulkan (`/dev/dri` ausente): render por software Mesa llvmpipe
- Objetivo de proyecto: 60 FPS con viewport 640×360 y escalado entero a 1920×1080

## Perfiles (`data/graphics/`)

| Perfil | Renderer declarado | Luces 2D | Partículas | Shader haze | Notas |
|--------|-------------------|----------|------------|-------------|-------|
| `low`  | Compatibility     | No       | No         | No          | `CanvasModulate` neutro; menor carga CPU/GPU |
| `medium` | Compatibility | Sí       | Sí         | Sí          | Perfil por defecto en runtime |
| `high` | Forward+ (objetivo) | Sí   | Sí         | Sí          | Cambiar a Forward+ requiere reinicio del motor; no se aplica en caliente en V0.0.2 |

## Qué revisar en hardware del propietario

1. Alternar perfil en runtime (cuando exista menú; hoy vía `SettingsManager.apply_profile` o guardado con `graphics_profile_id`).
2. Confirmar que `medium` mantiene ~60 FPS con luces y partículas en la Costa del Apocalipsis — Sala 01.
3. En GPU con Vulkan, probar arranque manual con Forward+ en `project.godot` y comparar estabilidad frente a Compatibility.
4. Registrar si `high` debe quedar como Compatibility en portátiles hasta tener menú de gráficos.

## Riesgos conocidos

- Forward+ sin Vulkan falla o degrada; por eso V0.0.1–V0.0.2 arrancan en Compatibility.
- Partículas y luces 2D pueden variar mucho entre integrados y dedicadas.
- El perfil guardado en slot 0 viaja con `graphics_profile_id` al autosave de sala.

## Pendiente de decisión del propietario

- Confirmar si `high` debe forzar Forward+ en escritorio al publicar.
- Umbrales de FPS para bajar automáticamente de perfil (no implementado).