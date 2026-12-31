# Sistema de Juicio V0.1.5

**Estado:** implementado en `develop`. Pendiente de que el propietario lo juegue. **No se declara aprobado.**

V0.1.4.2 y V0.1.4.1 tampoco se declaran aprobadas. El PC del propietario sigue desconectado. No se actualizó.

## Suite previa

Antes de este bloque se volvió a ejecutar `./tools/run_headless_tests.sh` sobre `6df30fb`. El log mostró `commit=6df30fb`, `passed=451 failed=0` y `RESULT=OK`. El log anterior de la entrega V0.1.4.2 había quedado con `458f2b5` porque se copió antes del segundo commit.

## Qué incluye

- Estados Neutral, Expiación y Condena.
- Medidor configurable, de -100 a +100. Negativo favorece Condena, positivo favorece Expiación, el centro es Neutral.
- Umbrales provisionales: Expiación desde +25, Condena desde -25.
- Decisiones en un alma especial: liberar, condenar, absorber o seguir sin decidir.
- No aparece una decisión después de cada enemigo derrotado.
- La primera decisión moral de la Costa aparece después del Heraldo.
- Expiación prepara protección, sanación, energía celestial y liberación de almas.
- Condena prepara poder ofensivo, energía infernal, absorción de almas y ataque especial.
- Ambas rutas son usables. Expiación recibe menos daño. Condena pega más y también recibe más. Valores pendientes de balance.
- HUD con medidor y mensaje cuando cambia el estado.
- Persistencia de valor, estado, decisiones, almas liberadas, condenadas o absorbidas, y habilidades de ruta.
- Una misma alma no vuelve a acumular Juicio.
- JudgmentLab para probar estados, habilidad de ruta y decisión.
- Se conservan el combate anterior, el PNG del Heraldo, la persistencia de derrotas, el tajo de K y el daño enemigo.

## Controles nuevos

- Q usa la habilidad de la ruta activa.
- En el alma especial, E abre la decisión. 1 liberar, 2 condenar, 3 absorber, 4 seguir.
- JudgmentLab: `scenes/technical/judgment_lab.tscn`. 1 Neutral, 2 Expiación, 3 Condena, Q habilidad, 4 decisión.

## Visual

Los sprites existentes de ALIA se conservan. Alas, espada, partículas y aura son efectos provisionales dibujados encima. El alma especial usaba `assets/provisional/sprites/soul_orb_provisional.png` con un brillo provisional; en V0.1.11 el dibujo pasó a una llama cian de píxeles, sin cambiar la decisión. El rectángulo negro junto a esa alma era el interior opaco de `FortressGate`; ese relleno ya no se dibuja. El detalle está en `docs/judgment-pending-assets-v015.md`.

## Consecuencias futuras

La decisión de la Costa queda guardada. Todavía no fija finales ni abre zonas nuevas.
