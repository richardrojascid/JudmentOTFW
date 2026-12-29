# Informe de cierre V0.1.3 — Infernal Creatures & AI

**Rama:** `develop`  
**Estado:** implementada en repositorio. **No aprobada** hasta confirmación del propietario.  
**Documento Maestro de Preproducción V0.1:** no encontrado; no se inventó su contenido.

## Referencias originales de ALIA e IRIA

Búsqueda repetida en `/workspace`, historial git, stores del proyecto y store de usuario. Además se recibió el informe de solo lectura del PC del propietario (`internal/alia-original-designs-search.md`).

| Archivo pedido | Resultado |
| --- | --- |
| `ALIA.png` | Ausente |
| `ALIA - mixboard-image.png` | Ausente |
| `ALIA - mixboard-image (3).png` | Ausente |
| `ALIA - mixboard-image (4).png` | Ausente |
| `hermana de ALIA.png` | Ausente |
| `Hermana de ALIA foto .png` | Ausente |

No se recuperaron. No se inventó que aparecieron. No se usaron fotos personales ni capturas. No se copió nada desde el PC del propietario.

`STORY_BIBLE.md` nombra a IRIA como personaje central. Sin los archivos, no se documenta un diseño de IRIA ni de la hermana de ALIA.

El sprite jugable de ALIA sigue siendo el provisional de V0.1.2. No se rediseñó rostro, cabello, armadura, proporciones, alas, vestimenta ni arma.

Manifiesto: `assets/references/alia_iria_manifest.json`.

## Implementado

- Framework modular: `EnemyBase` (controlador), `EnemyStats`, `EnemyBrain`, `EnemyMovement`, `EnemyCombat`, `EnemyAnimation`, `EnemyHealth`, `EnemySensors`, `EnemyRewards`, `EnemySpawner`, `EnemyFactory`
- IA: Idle, Patrol, Alert, Chase, Telegraph, Attack, Recovery, Stagger, Retreat, Death; intro y segunda fase en el minijefe
- Criaturas provisionales: Soldado condenado, Devorador alado, Guardián de las ruinas, Alma errante
- Minijefe: El Heraldo del Abismo. No se creó la Bestia del Mar Escarlata
- Director de encuentros, proyectiles en pool, bestiario, EnemyLab
- Costa conservada: aprendizaje, terrestre, aéreo, mixto, pesado y arena del Heraldo
- Guardado versión 4 (bestiario y Heraldo)

## Recursos provisionales y faltantes

Provisionales: `assets/provisional/v013/` (sprites y retratos originales de criaturas).  
Faltantes: arte y animación finales de ALIA, IRIA, criaturas y Heraldo; SFX definitivos; originales de referencia.

## Pruebas reales (VM cloud, 2026-12-29)

Godot: `4.8.stable.official.6b1d9928d`  
Display: `DISPLAY=:1`, OpenGL Compatibility, Mesa llvmpipe.

| Paso | Resultado real |
|------|----------------|
| Importación | OK |
| Validación GDScript | `checked=71 failed=0 RESULT=OK` |
| Tests headless | `passed=269 failed=0 RESULT=OK` |
| Costa headless | exit 0 |
| TechnicalSandbox headless | exit 0 |
| Laboratorio gráfico headless | exit 0 |
| CombatLab headless | exit 0 |
| EnemyLab headless | exit 0 |
| Exportación | omitida: faltan plantillas |

La cobertura anterior era 152. Esta corrida amplía a 269 aserciones, todas en verde.

## FPS medidos en esta VM

No son el FPS del PC del propietario. Hardware: Mesa llvmpipe. Renderer: `gl_compatibility`. Escena: Costa. Muestra: 180 fotogramas.

| Perfil | FPS medido en esta VM |
|--------|------------------------|
| low | 29 |
| medium | 21 |
| high | 22 |

Medición en HEAD `7518f99` (`V0.1.3 | develop | 7518f99`). Las capturas se tomaron en el mismo commit.

Objetivo 60 FPS: PC del propietario (RTX 3050).

## Capturas

Capturas reales, no negras, con ventana visible de la Costa: ALIA, soldado condenado, devorador alado, guardián de las ruinas, alma errante y Heraldo del Abismo. El indicador visible muestra `V0.1.3`, `develop` y el commit de HEAD en el momento de cada captura.

## Pendiente

- Confirmación del propietario
- Originales de ALIA / hermana de ALIA si aparecen más adelante
- Arte final
- 60 FPS en el PC del propietario
