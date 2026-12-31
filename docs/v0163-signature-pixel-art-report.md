# Informe V0.1.6.3 — firma pixel art y combate cinematográfico

Entrega real: **V0.1.11**. El paquete del propietario se llama V0.1.6.3. El repositorio ya estaba en V0.1.10, así que la nomenclatura no retrocede.

Estado: **implementada y jugable en lo que el arte aprobado permite. Pendiente de que el propietario la juegue. No se declara aprobada.** La guía `docs/art/signature-pixel-art.md` tampoco está aprobada por Richard.

## Qué queda jugable

- Cámara continua de V0.1.10 extendida con exploración, aproximación, combate, victoria y retorno. El alejamiento dura unos 1.25 s. El combate no se cierra hasta que el encuadre de la arena está listo. Retroceder antes del umbral no bloquea.
- Arena con suelo continuo y tres plataformas de piedra del kit de Costa: dos laterales y una central más alta. Se alcanzan con doble salto. El panorama de la arena es un fondo único, sin colisión y sin recortarse en planos falsos.
- Punto de control antes de la arena. El último encuentro de soldados queda antes de ese tramo.
- Heraldo: pausa de giro, salto con anticipación, arco, aterrizaje y onda, desvanecimiento y reaparición avisada 1.0 s antes. Fuego, tentáculos y arma se conservan. No hay daño por contacto.
- ALIA: giro más corto (160 ms en reposo, 120 ms en carrera) sin bloquear el control. Planeo breve de 0.8 s que se recarga al aterrizar. J, L y K se conservan.
- Cristal de fuego tras la derrota real. E lo recoge. Q dispara la Llama del Abismo si el Juicio no usa esa tecla. El sello derecho se abre y deja un cierre seguro porque la zona 2 sigue planificada.
- Opción para reducir el parallax. Sacudida y destellos ya tenían alternativa.

## Decisiones de arte

| Recurso | Decisión |
| --- | --- |
| `assets/visual_recovery_v014/derived/alia_atlas_clean.png` | Sigue en juego. El atlas candidato trae halo blanco/cian y no sustituye el arte aprobado. |
| Perfil izquierdo de ALIA | Espejo documentado del perfil derecho. No hay pose izquierda dibujada. |
| `assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png` y atlas de ataques | Siguen en juego. El atlas candidato tiene fondo gris y un acabado más pictórico. |
| `assets/herald_arena_v0161/derived/abyss_fire_crystal.png` | Extraído de la celda del atlas candidato. El PNG original no se reescribe. |
| `herald_arena_panorama.png` | Fondo compuesto de la arena. Una sola copia. |
| PNG de `assets/cinematic_coast_v016/` | Intactos. Coinciden con el paquete. |

Comparativa de nitidez en la franja central, misma resolución y zoom, energía de borde:

| Toma | Base | Después |
| --- | --- | --- |
| Costa | 14.999 | 15.050 |
| ALIA quieta | 14.846 | 14.908 |
| ALIA giro | 15.285 | 15.424 |
| Combate | 15.477 | 15.431 |

La diferencia de combate es 0.045 y no muestra pérdida de detalle en la ampliación x3. El atlas de ALIA, el filtro y la escala siguen iguales: filtro 4, escala ≈ 0.23188.

## Parallax

Se conservan los cinco planos aprobados de V0.1.10: 0.10, 0.32, 0.62, 1.00 y 1.25. Se añaden partículas propias hasta 1.50. No hay fuente separada para cielo 0.02, horizonte 0.12, arquitectura 0.30 ni ruinas 0.65. Esas capas quedan **pendientes**. No se duplicó la panorámica.

## Controles nuevos o ampliados

- E recoge el cristal.
- Q dispara la Llama del Abismo cuando el Juicio está en Neutral. En Expiación y Condena, Q sigue siendo el Juicio.
- El planeo dura como máximo 0.8 s y se recarga al aterrizar.

## Pruebas

Suite headless: `passed=1314 failed=0`. `./tools/qa_all.sh` terminó con código 0 después del redibujo de la Llama. Incluye `tests/signature_v0111_tests.gd`: hashes del arte aprobado, migración de guardado, aproximación, 40 cruces, tres plataformas, cristal, Llama en suelo y aire, silueta de la Llama, sello, 10 inicios del Heraldo y muerte con reintento.

La primera captura de la Llama mostró un rectángulo amarillo. Se revirtió ese dibujo y se sustituyó por una llama de píxeles con punta, núcleo y cola.

Renderer de esta VM: OpenGL Compatibility, Mesa llvmpipe. Ventana 1920×1080, viewport 640×360. Medición sin límite de FPS, 4 s, commit `6117244`, versión 0.1.11:

| Caso | FPS medios | Mediana | p95 |
| --- | --- | --- | --- |
| Medio, render clásico, sin secundaria | 44.5 | 22.0 ms | 27.5 ms |
| Medio, render nítido, sin secundaria | 9.1 | 109.7 ms | 115.5 ms |
| Medio, render nítido, con secundaria | 9.3 | 107.5 ms | 110.6 ms |
| Bajo | 57.5 | 17.2 ms | 19.0 ms |
| Alto | 8.7 | 112.6 ms | 119.0 ms |

Coste de CPU: física secundaria 34.2 µs por fotograma; giro y paso 9.0 µs. Estas cifras son del rasterizador por software de la VM. No representan la MSI ni el PC del propietario, y no afirman 60 FPS.

## Pendiente

- Capas de parallax 0.02, 0.12, 0.30 y 0.65: faltan fuentes originales separadas.
- Pose frontal dibujada del Heraldo y perfil izquierdo dibujado de ALIA.
- Ciclos definitivos de salto y aleteo. El aleteo actual usa las poses ya aprobadas de doble salto y planeo.
- El alma de Juicio sigue usando el marcador provisional anterior, con una cruz cian. La recompensa anterior «Sello del Abismo» sigue siendo un círculo. Ninguno se sustituyó, para no romper el Juicio ni la reliquia ya existente.
- Zona 2, Santuario de las Cenizas: solo planificada en `docs/v017-ash-sanctuary-plan.md`.
- Confirmación artística y de juego por Richard.
- Medición de 60 FPS en el equipo del propietario.

## Capturas y videos

Las capturas de referencia están en el almacén del proyecto con prefijo `v0111-baseline-`. Las tomas posteriores y los videos de entrada, arena, giro, aleteo, ataques, cristal y poder se copian junto a ellas con prefijo `v0111-`.
