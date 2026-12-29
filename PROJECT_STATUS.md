# Estado del proyecto — Judgment of the Fallen Wings

## Versión

- Versión en desarrollo: **V0.0.2**
- Estado: **implementada, pendiente de confirmación del propietario**
- V0.0.1: aprobada por el propietario (2026-12-29)

## Completado en V0.0.2

- Controlador de ALIA más estable (coyote time, jump buffer, colisiones)
- Primera sala jugable de Costa del Apocalipsis (arte provisional mejorado)
- Cámara con look-ahead y zonas
- Ciclo de interacción con reliquia de prueba
- Guardado de posición de sala en slot 0
- Pruebas de exportación condicionadas a plantillas
- Notas de revisión de perfiles gráficos (`docs/GRAPHICS_PROFILE_REVIEW.md`)

## Completado en V0.0.1

- Auditoría inicial, proyecto Godot, documentación, reglas, TechnicalSandbox, QA

## No iniciado / fuera de alcance

- V0.0.3
- Combate completo, enemigos finales, cinemáticas
- Reglas avanzadas de Juicio y catálogo definitivo de reliquias
- Arte final

## Riesgos

- Renderer Forward+ depende de Vulkan; el arranque por defecto sigue en OpenGL Compatibility
- Validación en VM usa llvmpipe; perfiles gráficos deben confirmarse en hardware del propietario
- Plantillas de exportación pueden faltar en entornos sin Godot export templates
- 640×360 sigue siendo propuesta aplicada, no decisión narrativa confirmada

## Decisiones pendientes

- Propietario debe confirmar que V0.0.2 funciona antes de declararla aprobada
- Confirmar resolución lógica y plataformas objetivo
- Definir moveset, roles de IRIA/Sariel y reglas de Juicio
- Política de perfil `high` (Forward+ vs Compatibility en escritorio)

## Publicación

El propietario autorizó commit y push. Los cambios de V0.0.2 se publican en `origin/develop` sin pull request salvo petición expresa.