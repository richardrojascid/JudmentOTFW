# Notas de revisión de perfiles gráficos (V0.1.1)

Documento de apoyo para validar `low`, `medium` y `high`. No sustituye pruebas del propietario.

## Entorno de validación de esta VM

- Renderer: OpenGL Compatibility
- GPU: Mesa llvmpipe (software). **No representa el PC del propietario.**
- Viewport 640×360

## Perfiles

| Perfil | Partículas | Shaders | Niebla | Sombras | Postproceso | Complejidad | Notas |
|--------|------------|---------|--------|---------|-------------|-------------|-------|
| `low` | No | No | No | No | No | 0 | Clima reducido; Compatibility |
| `medium` | Sí (0.7) | Sí | Sí | Sí | No | 1 | Perfil por defecto |
| `high` | Sí (1.0) | Sí | Sí | Sí | Sí | 2 | Declara Forward+; el cambio de renderer requiere reinicio |

## Medición V0.1.1 en esta VM (llvmpipe, Costa, 180 fotogramas)

- low: 60 FPS
- medium: 46 FPS
- high: 44 FPS

Estas cifras son de la VM. El objetivo de 60 FPS corresponde al equipo del propietario (RTX 3050), que ya midió 60 FPS en V0.1.0.

## Pendiente

- Confirmar 60 FPS en hardware real con perfil medio y alto
- Confirmar Forward+ en Vulkan

## V0.1.7

`low`: movimiento secundario al 50 % y escalado entero clásico. `medium` y `high`: movimiento completo y render a la resolución de la ventana. Mediciones en [consolidation-v017-alia.md](consolidation-v017-alia.md).

## V0.1.11

El perfil por defecto sigue siendo Medio. Bajo reduce partículas, luces y primer plano antes de tocar la resolución. Hay opción para reducir parallax, además de sacudida y destellos. Medición de esta VM en `docs/v0163-signature-pixel-art-report.md`. No es una medición de la MSI.

## V0.1.10

Los tres perfiles conservan los planos de fondo y el suelo. `low` apaga niebla, oleaje animado, luces de faroles y primer plano delantero. `medium` los activa. `high` añade viñeta y más luces. Mediciones en [cinematic-coast-v0110.md](cinematic-coast-v0110.md).
