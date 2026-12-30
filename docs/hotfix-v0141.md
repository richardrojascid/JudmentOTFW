# Hotfix V0.1.4.1

**Estado:** implementado en `develop`. Pendiente de confirmación del propietario. **No se declara aprobado.**

Base: `5406f11`, versión previa `0.1.4`. Este hotfix no avanza a V0.1.5.

## Causas medidas antes del cambio

Reproducción en Costa, Godot 4.8, commit `5406f11`.

### 1. Jefe al final de la Costa

El actor es **El Heraldo del Abismo** (`abyss_herald`), minijefe de la arena. No es el jefe definitivo del juego. Usaba `enemy_herald_provisional.png` de 24×40, escala 1.35, y se veía como un bloque oscuro pequeño. Captura previa: bloque junto a ALIA, sin la figura del PNG nuevo.

### 2. Enemigos que no dañaban

No todos fallaban igual:

- Soldado quieto y en movimiento, guardián y Heraldo sí dañaron en la primera reproducción (`100→90`, `100→78`, `100→84`).
- Devorador alado: `PATROL`, `can_see=false`, distancia 132.2, sin daño.
- Alma errante: distancia 116.3, `can_see=false`, sin daño.

Causa de esos dos: la línea de visión chocaba con plataformas y el alcance de detección era euclídeo, así que un volador encima de ALIA quedaba fuera. Además el volador cuerpo a cuerpo colisionaba con plataformas y no bajaba hasta el suelo. La embestida se amortiguaba en el estado de ataque, y el golpe `slam` quedaba corto y bajo respecto al cuerpo de ALIA. El soldado podía renovar el bloqueo en cada cuadro y dejar de atacar. El daño también se descartaba si la vida de ALIA volvía al valor que tenía en un golpe anterior de la misma hitbox: el identificador del impacto se armaba con la vida actual.

### 3. «Recuperan 4»

Medido, sin asumir la frase del propietario:

- Soldado: vida 28. Tras un golpe, 20. A los 4.5 s seguía en 20. No regenera HP.
- `recovery_sec` del soldado: 0.400. No hay un temporizador de 4 segundos.
- Recovery de IA no cura.
- Matar al soldado y reentrar en la zona: no reapareció en esa medición (`key_count=0`).
- Volver a llamar `start_all`: enemigos 8→17. Duplicaba y revivía al derrotado.
- Muerte de ALIA: soldados otra vez en 4. Esa restauración por muerte ya existía.
- Recargar Costa: el Heraldo volvía y `herald_defeated` seguía en false. La arena se reactivaba porque la derrota no se persistía.
- El punto de reaparición, al tocarlo, disparaba una reaparición completa y restauraba encuentros. ALIA aparece sobre ese punto al cargar Costa.

La frase «recuperan 4» no coincide con curación de HP ni con un timer de 4 s. Lo medido es reaparición, duplicado y falta de persistencia.

### 4. Ataque fuerte K

La hitbox pesada estaba fija en `(16, -12)`, abajo. La pose era `attack_heavy`. Tras 1.1 s el estado seguía en `ACTIVE` porque el hitstop ponía `Engine.time_scale=0.05` y el propio hitstop descontaba tiempo escalado, así que 0.07 s reales se alargaban. El maniquí bajó de 160 a 142. Hacia la izquierda el ataque no llegó a reiniciarse porque el primero no había terminado.

## Qué se cambió

- PNG original `assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png` (1536×1024 RGBA). Alfa máximo 254; ningún píxel opaco. En la captura de juego la figura se ve; no hizo falta copia derivada. Pose única, sin animación cuadro a cuadro. Escala uniforme ≈0.176, altura visual ≈176 px (unas 2.75 veces ALIA), pivote al suelo, filtro lineal. Colisión del Heraldo sigue en 20×36. Se conservan vida, barra, arena y muerte. Queda pendiente animación real del Heraldo.
- Voladores: sin línea de visión contra plataformas, detección por ejes, máscara de colisión libre para bajar, embestida mantenida durante el ataque.
- Golpe `slam` alineado al cuerpo. Hitbox cuerpo a cuerpo cubre el alcance de ataque.
- Bloqueo del soldado con pausa entre intentos.
- Daño único por activación de hitbox, sin depender de la vida actual.
- Derrota persistida por `spawn_key`. Guardado versión 5. `start_all` no revive ni duplica. Reaparición del jugador restaura enemigos normales. Jefe derrotado no revive al reactivar la arena ni al recargar. El contacto con el checkpoint guarda el punto y no reinicia encuentros.
- K: anticipación 0.18 s, arco activo 0.24 s, recuperación 0.28 s. La hitbox barre de abajo a arriba. Estela provisional ascendente, dibujada como arco cian de abajo hacia arriba en cada cuadro del tajo. Sin pose ascendente propia: secuencia provisional `heavy` → `light_1` → `light_3`. Hitstop medido en tiempo real.
- Versión e indicador `V0.1.4.1`.

## Pruebas después del cambio

- Reproducción posterior: soldado, guardián, alma, devorador y Heraldo causan daño. Soldado en movimiento también.
- Soldado 28→20; a los 4.5 s sigue en 20.
- Muerte y reentrada: `key_count=0`. `start_all`: sigue en 0 y el total no sube.
- Heraldo derrotado: cuenta 0, arena inactiva, guardado true; reactivar no lo revive.
- `./tools/qa_all.sh` tras la implementación: tests headless `passed=382 failed=0`, `RESULT=OK`. Exportación omitida: faltan plantillas. Tras el ajuste de la estela, la suite headless volvió a dar `passed=382 failed=0`.
- Captura del Heraldo visible. Videos de K y del golpe del soldado con ALIA, el objetivo, la estela o el cambio de vida, y el indicador del commit.

## Inestabilidad posterior de `start_all`

Al reejecutar `./tools/run_headless_tests.sh` en `e774bf1`, el assert `start_all no duplica ni revive al soldado derrotado` fallaba a veces y otras no.

Causa medida: varias partidas de Godot seguían abiertas y reescribían el mismo `user://saves/slot_0.json`. En unos segundos el archivo alternó versión 4 y versión 3, sin `defeated_spawn_keys`. El test guardaba la derrota y, antes de `start_all`, esa escritura ajena podía borrar la clave. Con `XDG_DATA_HOME` aislado, la misma suite pasó de forma repetida. La persistencia dentro de una sola partida no era la que fallaba; el test compartía el guardado con procesos que no conocen esas claves.

Qué se cambió:
- La suite headless usa un `user://` propio en `tools/qa_output/headless_userdata`.
- El director recuerda las derrotas de la sesión aunque el disco se reescriba.
- Una escritura de vida, posición o checkpoint conserva las claves de derrota ya guardadas. Solo la reaparición de ALIA y la limpieza explícita del test las reemplazan.
- El assert de `start_all` se mantiene. Se añadió la comprobación de que la clave queda en el guardado y de que una escritura posterior no la borra.

Tras ese cambio, tres corridas seguidas de `./tools/run_headless_tests.sh` dieron `passed=385 failed=0`. El conteo sube porque hay asserts nuevos, no porque se haya quitado la comprobación.

Una verificación posterior en `e774bf1` todavía vio el assert intermitente. En el árbol con el guardado aislado y la fusión de `defeated_spawn_keys`, tres corridas seguidas volvieron a dar `passed=385 failed=0`, incluido `start_all no duplica ni revive al soldado derrotado`.

## Errores de física en la partida del propietario

El log de `83cb668` en la RTX 3050 registró `Can't change this state while flushing queries` y `Function blocked during in/out signal`.

- Al morir un enemigo, `enemy_rewards.gd` añadía el alma dentro de `area_entered`.
- Al morir ALIA, `herald_arena.gd` reiniciaba la arena y `enemy_factory.gd` daba de alta al Heraldo dentro de esa misma señal. Hurtbox y hitbox cambiaban `monitorable` en `_ready`.

El alma y el reinicio de arena quedan diferidos. Hurtbox, hitbox y el alma aplazan el estado de física. La barra del Heraldo se oculta fuera de la arena.

El bloque oscuro que tapaba la parte baja del Heraldo es el interior opaco de `World/Props/FortressGate` (`fortress_gate_provisional.png`, 160×180, centro RGB ≈ 18, 10, 14). No es un resto del cuadrado ni un nodo de debug. Ocultar solo esa puerta deja ver garras, piernas y capa hasta el suelo. Subir el `z_index` del Heraldo o de su sprite a 40 no lo destapa. Bajar la puerta a `z_index` -1 la deja a medias. La figura queda entera con la puerta en `z_index` absoluto -21, detrás de `SeaLayer` (`z_index` -20). El arco de la fortaleza sigue en el fondo. En `83cb668` el sprite de primer plano tenía `z_index` 20 y tapaba a ALIA en la Costa; `Foreground` pasa a `z_index` -1 y el sprite a 0, detrás de los actores.

La prueba mata al soldado y reinicia la arena al morir ALIA, y un logger falla si aparece `flushing queries` o `blocked during in/out`. Tras este cambio, `./tools/run_headless_tests.sh` dio `passed=402 failed=0`.

## Pendiente

- Confirmación del propietario. Este documento no declara aprobación.
- Animación cuadro a cuadro del Heraldo y pose ascendente propia de ALIA.
- El alfa del PNG original no llega a 255. Si en otro equipo se ve lavado, valorar una copia derivada sin sustituir el original.
- Maniquí y retratos de bestiario siguen provisionales.
- No se actualizó el PC del propietario en este turno.

## Commit

- Implementación: `539fd3f`
- Estela del tajo: `b59b317`
- Documentación previa: `e774bf1`
- Corrección de la persistencia inestable: `a1b0e0e`
- Estela del tajo ascendente: `62a4955`
- El indicador de las capturas nuevas es el commit de esta nota.
