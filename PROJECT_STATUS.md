# Estado del proyecto — Judgment of the Fallen Wings

## Versión

- Versión en desarrollo: **V0.1.1**
- Estado: **implementada, pendiente de confirmación del propietario**
- V0.1.0: implementada; el propietario la abrió en su PC. **No se declara aprobada en este documento.**
- V0.0.1: aprobada (2026-12-29)
- V0.0.2: sustituida por V0.1.0 en `develop`

## Completado en V0.1.1

- Motor de profundidad 2.5D con cinco planos (`DepthStage`)
- Costa ampliada: playa, mar animado, pecios, columnas, ruinas, vegetación, almas, lluvia, relámpagos, niebla, fortaleza y zona de jefe
- Controlador de clima reutilizable (lluvia, niebla, cenizas, nieve, viento, relámpagos, magia, almas)
- Cámara con seguimiento, anticipación, zoom moderado, límites, sacudida y encuadres
- Presentación de ALIA separada del combate, con variantes Expiación y Condena provisionales
- VFX de combate conectados a impactos, bloqueo, contraataque, daño y muerte
- Perfiles Bajo / Medio / Alto con diferencias reales
- Laboratorio gráfico `scenes/technical/graphics_lab.tscn`
- TechnicalSandbox conservado como regresión
- Indicador `V0.1.1 | rama | commit`

## Conservado de V0.1.0

Movimiento, combate v1, enemigos, almas, reliquias, HUD, guardado, respawn, entrada bloqueada y escena principal Costa.

## Pendiente

- Confirmación del propietario de V0.1.1 y de V0.1.0
- Arte y animación finales (los recursos actuales son provisionales)
- Jefe jugable y desbloqueo de la fortaleza
- Documento Maestro de Preproducción V0.1 (no localizado; no se inventó su contenido)
- Confirmación de 60 FPS en el PC del propietario (RTX 3050)

## Riesgos

- FPS de esta VM (llvmpipe) no representa el PC del propietario
- Forward+ del perfil `high` requiere reinicio y Vulkan
- Presentación de ALIA usa hoja provisional sustituible

## Publicación

Push directo a `origin/develop` autorizado por el propietario. Sin merge a `main`.
