# Guía de firma pixel art

Estado: **propuesta de trabajo**. No está aprobada por Richard. La aprobación artística final le corresponde.

Esta guía describe la firma que el juego ya muestra y las reglas para no bajarla. No sustituye `ART_BIBLE.md`.

## Identidad

- Contraste: cian celestial frente a carmesí y ámbar abisal.
- ALIA: cabello rubio, alas azul celestial, armadura negra y roja, una sola espada luminosa, rostro aprobado.
- Heraldo: criatura abisal oscura, armadura, cadenas y fuego propios.
- Escenario: arquitectura gótica celestial, mar, luna, ruinas, vitrales y sellos originales.
- No copiar sprites, niveles, UI ni coreografías de otras obras.

## Arte en juego

| Uso | Ruta | Nota |
| --- | --- | --- |
| ALIA | `assets/visual_recovery_v014/derived/alia_atlas_clean.png` | Atlas aprobado. Escala de juego ≈ 0.23188. Filtro linear con mipmaps, igual que la captura de referencia. |
| Heraldo | `assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png` y atlas de ataques aprobado | Más oscuro y denso que el atlas candidato. |
| Cristal | `assets/herald_arena_v0161/derived/abyss_fire_crystal.png` | Derivado de la celda del atlas candidato. El PNG original no se reescribe. |
| Arena | `assets/herald_arena_v0161/backgrounds/herald_arena_panorama.png` | Ilustración compuesta. Una sola copia. No es colisión ni siete planos. |
| Suelo y plataformas | Piezas de `assets/cinematic_coast_v016/` | La colisión coincide con la superficie dibujada. |

Los atlas `alia_turn_wings_atlas.png` y `herald_motion_crystal_atlas.png` son candidatos. El de ALIA trae un contorno blanco/cian. El del Heraldo trae fondo gris y un acabado más pictórico. No sustituyen el arte aprobado.

## Paleta de ejemplo

Muestras tomadas de los PNG aprobados, no de una paleta inventada:

- ALIA, ala: `#8090A8`, `#90A0B8`
- ALIA, tela: `#783840`
- Heraldo, carmesí: `#602028`, `#702030`
- Cristal: `#A81828` con núcleo cálido
- Arena, sombra: `#101020`, `#080810`

## Escala, pivote y filtro

- Viewport lógico 640×360. Ventana de referencia 1920×1080. Stretch `canvas_items`.
- No reducir la resolución de los sprites ni recomprimirlos con pérdida.
- Pivote estable en los pies. No deformar un idle con escala o giro para fingir un ciclo.
- Nearest solo si una comparación A/B lo pide. El filtro global actual es nearest; ALIA en juego usa el filtro ya capturado.
- No mostrar celdas de atlas, fondos grises, cuadrados provisionales ni bordes blancos.
- El perfil izquierdo de ALIA sigue siendo un espejo documentado del perfil derecho, no una pose final dibujada.

## Iluminación y VFX

- La luz realza metal, tela, piedra y energía. No usar bloom, blur, DOF ni viñeta que borren el rostro o las plataformas.
- Los enemigos siguen legibles fuera del radio de ALIA.
- Un aviso de ataque, reaparición o sello usa forma y color, no un rectángulo blanco.
- El perfil Low reduce partículas, luces, niebla y primer plano antes de tocar la resolución o el filtro.
- Accesibilidad: reducir parallax, sacudida y destellos.

## Permitido y no permitido

Permitido:

- Derivados versionados para alpha, recorte y pivote.
- Un panorama único como fondo de la arena.
- Partículas propias como capa cercana, sin presentarlas como un plano pintado nuevo.

No permitido:

- Sustituir un atlas limpio por otro con halo.
- Repetir la misma panorámica como si fueran capas distintas.
- Declarar esta guía aprobada sin confirmación de Richard.

## Procedencia

- Paquete del propietario V0.1.6.3, integrado como entrega V0.1.11 porque el repositorio ya estaba en V0.1.10.
- Candidatos: panorama de arena, atlas de giro y alas de ALIA, atlas de movimiento y cristal del Heraldo.
- El manifiesto del paquete los describe como candidatos originales, no como animaciones verificadas.
- Licencia: ver `ASSET_LICENSES.md`. El paquete no declara autoría.
