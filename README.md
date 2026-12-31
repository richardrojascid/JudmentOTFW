# Judgment of the Fallen Wings

JudmentOTFW con Godot y Cursor.

**Versión actual:** V0.1.14  
**Estudio provisional:** Nexora Games  
**Motor:** Godot 4.x estable (preparado con 4.8)  
**Lenguaje:** GDScript tipado  

Metroidvania de fantasía oscura con combate hack and slash y presentación 2.5D. V0.1.14 integra el traje ritual, dibuja el arma equipada en ALIA y rehace la Llama para que se lea como fuego. V0.1.13 añade armas, una Llama más detallada, efectos y música original, y corrige el aviso del cristal. El ciclo de carrera sigue sin cruce de piernas porque faltan poses aprobadas. El Santuario de las Cenizas sigue planificado. V0.1.12 corrige el patinaje de la bota de apoyo, la reaparición de la oleada final guardada y añade una sesión de prueba F8 solo en desarrollo. V0.1.11 (paquete V0.1.6.3) cierra la arena del Heraldo, añade el cristal de fuego y la Llama del Abismo, y conserva el arte aprobado. V0.1.10 (paquete V0.1.6) elimina los cortes de cámara y rehace la Costa en cinco planos. V0.1.9 (paquete V0.1.5.5) da armas y poses a los enemigos, corrige la aparición del Heraldo y le añade fuego y tentáculos, y suma reacciones de ALIA, feedback de impacto y un HUD expresivo. V0.1.8 añade la lógica de giro y transferencia de espada, movimiento provisional e independiente del pecho, inercia del cabello y pisadas sincronizadas. V0.1.7 consolida el combate de ALIA y añade física secundaria, respiración, tres inactividades provisionales y un render más nítido. V0.1.6.2 da a cada golpe ligero una animación completa y corrige el encadenado del combo. V0.1.6.1 sustituye el rectángulo del ataque pesado por una estela curva provisional. V0.1.6 inicia Organic Character Evolution: corrige la orientación de los enemigos y mejora la locomoción de ALIA. V0.1.5 añadió el sistema de Juicio. Se conservan el combate de jefe, el hotfix V0.1.4.1, combate, IA, Energía Celestial, Costa 2.5D, clima, parallax y CombatLab. No incluye la Bestia del Mar Escarlata.

**V0.1.14, V0.1.13, V0.1.12, V0.1.11, V0.1.10, V0.1.9, V0.1.8, V0.1.7, V0.1.6.2, V0.1.6.1, V0.1.6, V0.1.5, V0.1.4.2, V0.1.4.1, V0.1.4, V0.1.3, V0.1.2, V0.1.1 y V0.1.0 no se declaran aprobadas** hasta confirmación del propietario.

## Cómo abrir el proyecto

1. Instalar Godot 4.8+ o 4.x estable.
2. Importar `project.godot`.
3. Ejecutar. Escena principal: `scenes/world/costa_apocalipsis_sala01.tscn`.

```bash
./tools/run_editor.sh
./tools/run_game.sh
./tools/run_tests.sh
```

Laboratorio gráfico: `scenes/technical/graphics_lab.tscn` (teclas 1–5).  
CombatLab (fuera de la experiencia comercial): `scenes/technical/combat_lab.tscn`.  
EnemyLab: `scenes/technical/enemy_lab.tscn`.  
AnimationLab: `scenes/technical/animation_lab.tscn` o F9 en el juego. Y abre el panel de física secundaria y 7/8/9 lanzan las inactividades. F2 muestra los anclajes de las manos.

### Controles

Ver [CONTROLS.md](CONTROLS.md). Resumen: A/D, Espacio, J ligero, K pesado, L/Shift dash, U bloqueo/parry, F ejecución, E interactuar, Tab cambia de arma, B bestiario, Esc pausa, F3 diagnóstico, F4 hitboxes de ALIA, F8 sesión de prueba de la zona 2 solo en desarrollo y F10 repetir el combate del Heraldo en desarrollo.

La esquina inferior izquierda muestra `V0.1.14 | rama | commit`.

### Flag de desarrollo

`judgment/dev_unlock_all_abilities=true` en `project.godot` abre todas las habilidades para probar. Documentado también en `App.DEV_UNLOCK_ALL_ABILITIES`.

## Documentación

- [GDD.md](GDD.md), [TDD.md](TDD.md), [ROADMAP.md](ROADMAP.md)
- [CONTROLS.md](CONTROLS.md), [docs/alia_animation_spec.md](docs/alia_animation_spec.md)
- [docs/consolidation-v017-alia.md](docs/consolidation-v017-alia.md)
- [docs/organic-character-evolution.md](docs/organic-character-evolution.md)
- [docs/ALIA_ANIMATION_ASSET_REQUIREMENTS.md](docs/ALIA_ANIMATION_ASSET_REQUIREMENTS.md)
- [docs/judgment-v015.md](docs/judgment-v015.md)
- [docs/judgment-pending-assets-v015.md](docs/judgment-pending-assets-v015.md)
- [docs/boss-combat-v0142.md](docs/boss-combat-v0142.md)
- [docs/boss-pending-animations-v0142.md](docs/boss-pending-animations-v0142.md)
- [docs/hotfix-v0141.md](docs/hotfix-v0141.md)
- [docs/v014-visual-recovery.md](docs/v014-visual-recovery.md)
- [docs/v0163-signature-pixel-art-report.md](docs/v0163-signature-pixel-art-report.md)
- [docs/art/signature-pixel-art.md](docs/art/signature-pixel-art.md)
- [docs/v017-ash-sanctuary-plan.md](docs/v017-ash-sanctuary-plan.md)
- [docs/v013-closing-report.md](docs/v013-closing-report.md)
- [docs/consolidated-v012-report.md](docs/consolidated-v012-report.md)
- [TEST_PLAN.md](TEST_PLAN.md), [CHANGELOG.md](CHANGELOG.md), [ASSET_LICENSES.md](ASSET_LICENSES.md)

Los archivos en `assets/provisional/` y los atlas de `assets/visual_recovery_v014/` son provisionales, no arte final. Las referencias de ALIA están en `assets/references/alia/` y no se usan como sprites. Confirmar derechos de uso comercial antes de publicar.
