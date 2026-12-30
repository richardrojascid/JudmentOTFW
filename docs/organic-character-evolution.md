# Organic Character Evolution

Plan de evolución del personaje y entrega V0.1.6. **V0.1.6 está pendiente de revisión del propietario y no se declara aprobada.**

## 1. Orientación de enemigos

### Auditoría

El único jefe existente en el código es **El Heraldo del Abismo** (`abyss_herald`, marcado `is_miniboss`, con perfil en `data/bosses/abyss_herald_fight.tres`). Es el enemigo más grande del juego y el que corresponde al "jefe mayor" reportado. La Bestia del Mar Escarlata solo aparece mencionada en la documentación.

| Enemigo | Dirección nativa del arte | Tolerancia | Ataques que bloquean la dirección |
| --- | --- | --- | --- |
| Soldado condenado | Izquierda | 6 px | Cuerpo a cuerpo |
| Devorador alado | Izquierda | 10 px | Picada |
| Guardián de las ruinas | Izquierda | 10 px | Golpe pesado |
| Alma errante | Izquierda | 10 px | Ninguno; el proyectil apunta al disparar |
| Heraldo del Abismo | Izquierda | 14 px | Cuerpo a cuerpo. Área y onda quedan libres |
| Maniquí | Simétrico | 8 px | — |

### Causa raíz

Los cinco sprites del atlas de V0.1.4 miran a la izquierda. `EnemyAnimation` aplicaba `flip_h = facing < 0`, la regla válida para los marcadores antiguos, que miran a la derecha. La dirección lógica y las hitboxes apuntaban bien a ALIA, pero el sprite mostraba siempre el lado contrario.

Factores secundarios: al retroceder el enemigo miraba hacia donde huía, la dirección no se actualizaba durante la entrada del jefe ni en la recuperación, y el desplazamiento del pivote no se reflejaba al voltear.

### Solución

`EnemyFacing` (`scripts/enemies/enemy_facing.gd`) es la única fuente de dirección.

- `sprite_native_facing`, `fallback_native_facing`, `facing_tolerance` y `facing_free_patterns` se configuran en cada `EnemyStats`.
- Solo voltea el `Sprite2D` con `flip_h` y refleja su pivote. Cuerpo físico, textos e interfaz no se invierten.
- `WeaponAnchor` orienta futuras armas separadas. Las actuales vienen pintadas en el sprite.
- La hitbox inactiva y el empuje siguen la dirección. La anticipación del jefe recibe el lado comprometido.
- Los ataques direccionales fijan el lado al anunciarse y lo liberan al terminar. La picada conserva el lado comprometido.
- El enemigo mira a ALIA en entrada, alerta, persecución, retirada y recuperación, y también al volver a su zona si ella está a menos de 96 px.

## 2. Locomoción de ALIA

Ajustes en `data/player/alia_movement_default.tres`:

- Arranque con un 25 % de la velocidad en el primer fotograma y aceleración algo más suave cerca del máximo.
- Giro con aceleración ×1.35 y asentamiento final del frenado ×0.75.
- Gravedad ×0.75 en el punto máximo si se mantiene salto y ×1.12 al caer.
- El dash se suaviza en su último 30 %.
- El coyote time tiene prioridad sobre el planeo. Antes, pulsar salto justo después de dejar un borde activaba el planeo.
- Se conservan coyote time (0.12 s), jump buffer (0.11 s), salto variable, doble salto, planeo y dash aéreo.

Limitación heredada: durante la caída, pulsar salto activa el planeo porque comparten tecla. El doble salto funciona mientras ALIA sube.

Fases del salto en `AliaLocomotionAnimator`:

| Fase | Activación |
| --- | --- |
| Anticipación | Señal `jumped`, primeros 50 ms. La física ya despegó |
| Impulso | Siguientes 80 ms |
| Ascenso | `velocity.y` < −55 |
| Punto máximo | `abs(velocity.y)` ≤ 55 |
| Descenso | `velocity.y` > 55 |
| Aterrizaje | Señal `landed`, 100 ms, intensidad según la velocidad de caída |
| Recuperación | 120 ms, se cancela al moverse o saltar |

## 3. Arquitectura de animación

| Opción | Ventaja | Inconveniente |
| --- | --- | --- |
| Solo fotogramas | Control artístico total | Exige arte para cada variación |
| AnimationPlayer | Línea de tiempo editable | Interpolar escala o rotación deforma píxeles; muchas pistas para estados reactivos |
| Capas con esqueleto | Mucho movimiento con poco arte | La rotación libre rompe la rejilla de píxel |

**Elección:** animación por fotogramas dirigida por código, organizada en capas y complementada con traslaciones de píxeles enteros. El estado se decide con velocidades y señales reales, algo que encaja mejor en código que en pistas fijas. AnimationPlayer queda disponible para secuencias cerradas futuras, como transformaciones o ejecuciones.

- `AliaMarker`: física y señales `jumped`, `landed`, `turned`, `dash_started`, `dash_ended`, `locomotion_reset`.
- `AliaPresentation`: integra lo anterior y emite `locomotion_phase_changed`. Conserva el respaldo de la hoja 16 × 32.
- `AliaAnimationLibrary`: catálogo de clips con su procedencia.
- `AliaLocomotionAnimator`: fases y desplazamientos.
- `AliaRig`: diez capas, de `vfx_back` a `vfx_front`.
- `AliaSecondaryMotion`: canales `breath`, `hair`, `torso`, `cloth`, `wings`, `feathers`.
- `AliaMotionVfx`: polvo, anillo de doble salto y estelas de dash.
- `AliaHeavySlashVfx` (V0.1.6.1): estela curva e impacto del ataque pesado. Ver [hotfix-v0161-estela-k.md](hotfix-v0161-estela-k.md).
- `AliaLightSlashVfx` (V0.1.6.2): estelas e impactos de los tres golpes ligeros. Ver [hotfix-v0162-ataque-j.md](hotfix-v0162-ataque-j.md).

Las colisiones permanecen en `AliaMarker` y `AliaCombat`.

## 4. Estado real en V0.1.6

| Categoría | Contenido |
| --- | --- |
| Fotogramas propios | Reposo y carrera (4 cada uno). Poses únicas de ascenso, descenso, aterrizaje, doble salto y los tres ligeros |
| Procedural provisional | Inicio, caminar, frenado, giro, anticipación, impulso, punto máximo, recuperación, dash, planeo, reposo alterno, resto del combate y efectos de movimiento |
| Solo preparado | Capas separadas, canales secundarios, tres inactividades, aleteo y poder aéreo |

## 5. Etapas futuras

V0.1.7 adelanta de forma provisional las etapas 2 y 3 y parte de la 5. Ver [consolidation-v017-alia.md](consolidation-v017-alia.md). La versión con arte definitivo sigue pendiente. El orden es una propuesta y cada una requiere aprobación.

### Etapa 1 — Arte de locomoción por capas
Producir el primer lote de [ALIA_ANIMATION_ASSET_REQUIREMENTS.md](ALIA_ANIMATION_ASSET_REQUIREMENTS.md) y ampliar `AliaRig` para reproducir tiras sincronizadas. Retirar los desplazamientos provisionales de cada clip que reciba arte.
Criterio: todos los clips de locomoción figuran como fotogramas propios en AnimationLab.

### Etapa 2 — Respiración, cabello y animación secundaria
Conectar los canales a capas reales. Respiración ligada al esfuerzo y a la vida. Cabello y tela con variantes de arrastre. Plumas sueltas según el viento del clima.
Criterio: sin huecos entre capas y con amplitudes dentro de los límites.

### Etapa 3 — Tres animaciones de inactividad
`idle_variation_1..3` tras periodos crecientes sin entrada, sin repetir la misma dos veces seguidas y cancelables en el mismo fotograma. Posibles matices por ruta de Juicio.
Criterio: nunca se activan en combate ni retrasan la respuesta.

### Etapa 4 — Aleteo, planeo y poderes aéreos
Alas con ciclo independiente del cuerpo, planeo con entrada y salida, y poderes aéreos con coste de Energía Celestial. Revisar la tecla compartida entre salto y planeo.
Criterio: el aleteo acompaña al impulso físico y el consumo de energía es legible.

### Etapa 5 — Combate avanzado
Fotogramas de anticipación, impacto y recuperación sincronizados con las hitboxes, cancelaciones, reacciones direccionales y ejecuciones.
Criterio: cada fotograma activo coincide con la ventana de daño en ambos lados.

### Etapa 6 — Voz japonesa original
Guion y grabación originales con interpretación autorizada: esfuerzos, daño, combate, Juicio y frases breves. Bus de voz propio, subtítulos, tiempos de espera para evitar repetición y opción de volumen.
Criterio: derechos documentados y ninguna línea que tape avisos de combate.

### Etapa 7 — Deterioro de armadura y transformaciones
Estados de desgaste por umbrales de vida mediante capas o variantes, y formas de Expiación y Condena con silueta, paleta y transición propias. El desgaste será sobrio y no alterará colisiones.
Criterio: cada estado se reconoce a 1× y se restaura al reaparecer.

## 6. Herramientas

AnimationLab se abre con F9. Controles en [CONTROLS.md](../CONTROLS.md). Pruebas en `tests/organic_v016_tests.gd`.

## 7. V0.1.7

Añade `SecondarySpring`, `AliaBreathing`, `AliaIdleController`, `AliaBodyRenderer` y los nodos `*Visual` de `AliaRig`. Pruebas en `tests/consolidation_v017_tests.gd`.
