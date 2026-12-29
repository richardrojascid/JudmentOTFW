# Especificación de arte externo (provisional → final)

**Proyecto:** Judgment of the Fallen Wings  
**Versión de referencia:** V0.1.0  
**Idioma:** español  

Este documento describe requisitos técnicos para sustituir los marcadores en `assets/provisional/`. **Nunca presentar el arte provisional como final.**

## Principios

- Fantasía oscura original. Sin copiar personajes, escenarios, música, UI ni diseños de Blasphemous, The Last Night, The Last Faith, Dead Cells ni Nine Sols.
- Registrar licencia y autor en `ASSET_LICENSES.md` antes de integrar.
- Pivotes y escala coherentes con ALIA (referencia: 16×32 px lógicos, personaje ~28 px de alto visible).

## Personajes (ALIA, IRIA, Sariel)

| Campo | Valor |
|-------|-------|
| Formato | PNG 32 bits, transparencia |
| Filtro en motor | Nearest (pixel art) |
| Escala lógica | 1 px = 1 unidad de arte; importar @1x para viewport 640×360 |
| Pivote | Centro inferior del cuerpo (pies en y=0 del sprite) |
| Animación | Hojas horizontales; FPS recomendado 12–15 para idle/caminar |
| Nombres | `alia_<accion>_<frame>.png` o atlas `alia_<accion>.png` |

## Enemigos

| Archetype provisional | Tamaño orientativo | Notas |
|----------------------|-------------------|-------|
| Soldado condenado | 20×28 | Silueta legible, telegraph de melé |
| Criatura alada | 20×28 | Lectura aérea, contraste con fondo |
| Guardián corrupto | 24×32 | Mayor masa, ventana de vulnerabilidad visible |

Estados mínimos: idle, move, attack_windup, attack_active, hurt, death.

## Tilesets y escenarios (Costa del Apocalipsis)

| Campo | Valor |
|-------|-------|
| Tamaño de tile | 16×16 px |
| Atlas | Suelo, plataforma one-way, decoración, bordes |
| Capas | Cielo/lejanía (parallax 0.1–0.2), arquitectura (0.3–0.5), niebla, primer plano (1.0–1.2) |
| Resolución fondo | Múltiplos de 640×360 o seamless 768×360 por capa |

## VFX

- Hitos de combate: 8–32 px, pocas partículas, paleta acotada.
- Nombres: `vfx_<efecto>_provisional.png` hasta aprobación.

## Audio

- Formato: OGG Vorbis o WAV PCM.
- Música: bucles con punto de loop marcado.
- SFX: normalizados, sin clipping; prefijo `sfx_`, `mus_`.

## Cinemáticas (futuro)

- Guion gráfico en 640×360 seguro; bandas para subtítulos en zona inferior 48 px.

## Entrega

1. Carpeta por categoría bajo `assets/<categoria>/` (no sobrescribir provisional sin revisión).
2. Entrada en `ASSET_LICENSES.md`.
3. Prueba en perfil gráfico medio y alto en hardware del propietario.