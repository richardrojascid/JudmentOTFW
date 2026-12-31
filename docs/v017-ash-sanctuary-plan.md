# Plan V0.1.7 — Santuario de las Cenizas

Estado: **planificado**. Esta versión no crea la zona 2 ni declara assets nuevos del santuario.

Nombre provisional: Puerta del Infierno — Santuario de las Cenizas. Si el canon confirmado usa otro nombre, se conserva ese.

La producción empieza después de cerrar el tramo de Costa y Heraldo. El sello de la puerta derecha puede abrirse con la Llama del Abismo; detrás solo hay un cierre seguro, no un nivel jugable.

## Identidad

Santuario volcánico en ruinas: obsidiana, grietas, cadenas, puente, fragua y ceniza carmesí/ámbar, contrastada con el cian de ALIA. Misma nitidez y escala aparente que `docs/art/signature-pixel-art.md`.

## Kit previsto

Capas separadas, sin reutilizar la panorámica de la Costa ni la de la arena:

- Cielo y volcanes, horizonte, arquitectura media, fondo cercano y primer plano
- Suelo, plataformas, escalones, bordes, interiores y puentes
- Lava, niebla, puertas, sellos, punto de control, reliquias, iconos y partículas
- Alpha real, manifiesto y colisión separada del arte

El poder abre rutas o un reto. No es obligatorio en cada combate.

## Enemigos previstos

Ninguno de estos atlas existe todavía.

- Centinela de Brasa: patrulla, espada y escudo
- Monje Carbonizado: carga y proyectiles
- Polilla de Ceniza: vuelo y picado
- Verdugo de Obsidiana: golpe pesado con anticipación

Cada uno necesitará idle, marcha o vuelo, giro, anticipación, ataque, daño y muerte, con silueta propia e hitboxes reales.

## Jefe previsto

Custodio de la Llama Extinta, provisional y distinto del Heraldo. Dos fases, arena vertical, sellos interactivos, fuego y ondas esquivables. Cualquier plataforma que cambie debe dejar una ruta de evasión.

## Orden de producción

1. Concepto y trazado
2. Kit original
3. Greybox interno, sin sustituir el arte aprobado visible
4. Colisiones y cámara
5. Arte y enemigos
6. Jefe
7. Progresión
8. QA

Esta entrega de V0.1.13 no inicia ese greybox. El sello abierto sigue cerrado por `Zone2Guard`. Un borrador geométrico no se integró: no alcanza la nitidez de la Costa.
