# Plan de pruebas — V0.1.4.1

## Objetivo

Validar el hotfix de combate: Heraldo visible, enemigos que dañan, derrotas persistentes, ataque K ascendente, y que V0.1.4 y V0.1.3 no regresionan.

## Entorno

- Godot 4.8.stable
- Linux: `./tools/qa_all.sh`

## Pruebas automatizadas

1. `./tools/detect_import_errors.sh`
2. `./tools/validate_gdscript.sh`
3. `./tools/run_headless_tests.sh` — usa un `user://` aislado para que una partida abierta no reescriba las derrotas a mitad del test
4. `SANDBOX_HEADLESS=1 ./tools/run_playable_scene.sh`
5. `SANDBOX_HEADLESS=1 ./tools/run_technical_sandbox.sh`
6. Laboratorio: `SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/graphics_lab.tscn ./tools/run_playable_scene.sh`
7. CombatLab: `SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/combat_lab.tscn ./tools/run_playable_scene.sh`
8. EnemyLab: `SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/enemy_lab.tscn ./tools/run_playable_scene.sh`
9. `./tools/qa_all.sh`
10. FPS con display: `godot --path . --scene res://tools/measure_fps_runner.tscn`
11. Captura: `godot --path . --scene res://tools/capture_v014.tscn -- --out-dir=ruta --shot=idle`

## Criterios de aceptación V0.1.4.1

- F5 abre la Costa y el Heraldo no aparece como cuadrado
- Soldado, devorador, guardián, alma y Heraldo causan daño real a ALIA quieta
- El soldado también daña a ALIA en movimiento
- Tras más de 4 s un enemigo herido no recupera HP
- Matar y reentrar o reactivar encuentros no revive ni duplica
- K barre de abajo a arriba, pega una vez y sale del estado en ambas direcciones
- Indicador `V0.1.4.1 | rama | commit`
- Informe: `docs/hotfix-v0141.md`

## Criterios de aceptación V0.1.4

- ALIA y los cuatro enemigos muestran figuras reconocibles, no cuadrados
- Filtro nearest, pies alineados, giro lateral
- Colisiones independientes de la textura
- Indicador `V0.1.4 | rama | commit`
- Heraldo y maniquí documentados como pendientes

## Criterios de aceptación V0.1.3

- Escena principal Costa carga
- Compatibilidad con movimiento y combate de V0.1.2
- Cada criatura aparece, se mueve, persigue o se posiciona, ataca con anticipación, recibe daño y suelta recompensa
- Parry aturde al soldado en ataque
- Proyectiles del alma se reciclan
- Heraldo: arena, segunda fase, muerte y reinicio
- Guardado de bestiario y migración v3→v4
- Reaparición de encuentros
- Indicador `V0.1.3 | rama | commit`
- Tests headless: `RESULT=OK` sin bajar de la cobertura previa (152)

## Qué no se prueba automáticamente

Balance fino, mando real, Forward+ en Vulkan, 60 FPS en RTX 3050, arte final.

## Registro

`docs/hotfix-v0141.md`  
`docs/v014-visual-recovery.md`  
`docs/v013-closing-report.md`
