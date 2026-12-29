# Estado del proyecto — Judgment of the Fallen Wings

## Versión

- Versión en desarrollo: **V0.1.0**
- Estado: **implementada, pendiente de confirmación del propietario**
- V0.0.1: aprobada (2026-12-29)
- V0.0.2: sustituida por V0.1.0 en `develop` (hitos de sala y movimiento absorbidos)

## Completado en V0.1.0

- Movimiento avanzado ALIA (accel/decel, doble salto, dash, aire, coyote, buffer)
- Combate v1 (combo, pesado, aéreo, esquiva, bloqueo, contra preliminar)
- Tres enemigos provisionales con IA y telegraphs
- Salud, almas, reliquias, respawn, guardado v3
- Costa del Apocalipsis ampliada (exploración, combate, entrada bloqueada, zona jefe futuro)
- HUD, pausa, overlay de rendimiento (F3)
- Indicador visible de versión, rama y commit
- Herramientas `tools/*.sh` y `tools/*.ps1`
- Especificación de arte externo (español)

## Pendiente

- Confirmación del propietario de que V0.1.0 funciona en su PC
- Documento Maestro de Preproducción V0.1 (no localizado en repositorio ni stores)
- Arte final, animaciones de combate, jefe jugable, Juicio avanzado
- Plantillas de exportación en todos los entornos

## Riesgos

- Perfiles gráficos validados en VM llvmpipe; hardware real puede diferir
- Forward+ en perfil `high` requiere reinicio y Vulkan en el equipo del propietario

## Publicación

Push directo a `origin/develop` autorizado por el propietario (sin merge a `main` en esta entrega).