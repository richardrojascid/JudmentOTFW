# Art Bible — Judgment of the Fallen Wings

## Identidad

Dirección prevista: pixel art oscuro con profundidad cinematográfica 2.5D. Identidad original. No copiar paletas, siluetas, UI, tipografías ni composiciones protegidas de *Blasphemous* o *The Last Night*.

## Decisiones confirmadas

- Fantasía oscura
- Protagonista: ALIA, ángel caído
- Ambientación inicial: Costa del Apocalipsis
- Jugabilidad 2D con profundidad visual mediante capas, iluminación, shaders, partículas y elementos 3D selectivos

## Configuración visual de V0.0.1

Propuesta aplicada, pendiente de confirmación del propietario:

- Resolución lógica 640×360
- Escalado entero cuando sea posible
- Presentación 1920×1080
- Filtro nearest
- Sin distorsión de escala no entera como objetivo

## Traje, armas y Llama en V0.1.14

- El traje ritual recolorea abrigo y corpiño sobre las poses aprobadas. No pega láminas de referencia y conserva rostro, pelo, alas, botas y tamaño
- Daga, aletazo y espada cadena se dibujan en la mano de ALIA. La espada celestial sigue siendo la del atlas
- La Llama de 48×72 es una gota irregular con lenguas, núcleo y cola rota. En juego se gira hacia el avance
- La carrera sigue con `run_0` a `run_3`. Los intentos de zancada opuesta no pasaron la revisión y no se integraron

## Carrera, armas y Llama en V0.1.13

- Se conserva el atlas aprobado de ALIA. Las referencias nuevas no sustituyen su rostro, proporciones ni nitidez
- La carrera sigue con `run_0` a `run_3`. No se integraron poses que fallaron la revisión a tamaño real
- Las armas nuevas son iconos de píxeles. El cuerpo sigue mostrando la espada del atlas
- La Llama de 48×72 es pixel art con núcleo, lenguas, brasas y estela
- El traje por defecto no cambia. No hay sprites aprobados para otro traje

## Carrera de ALIA en V0.1.12

- Se conservan las cuatro poses aprobadas `run_0` a `run_3`, nítidas y a la escala del atlas
- Esas cuatro poses son una sola zancada. No se espejan ni se inventan fotogramas para fingir el cruce
- Faltan la zancada opuesta y las poses intermedias de un ciclo de 12 a 16 dibujos

## Arena y cristal en V0.1.11

- El panorama de la arena es un fondo único. El suelo y las tres plataformas usan piezas del kit de Costa
- ALIA y el Heraldo conservan el arte aprobado. Los atlas candidatos no entran en juego
- El cristal sale de la celda del atlas, con alpha
- La Llama, el pergamino de la recompensa y el alma de Juicio son dibujos de píxeles provisionales. No sustituyen el arte aprobado
- La ventana de vulnerabilidad se lee con fisuras y brasas sobre la armadura
- La guía de trabajo está en `docs/art/signature-pixel-art.md` y no está aprobada por Richard

## Costa cinematográfica en V0.1.10

- Cinco planos: cielo y horizonte (0.10), arquitectura distante (0.32), plano intermedio (0.62), plano jugable (1.0) y primer plano (1.12–1.25)
- Cuanto más lejos, menos saturación y contraste y más bruma azul
- Ambiente frío azul y acentos cálidos en faroles y vitrales; la arena vira a rojo apagado
- Las superficies pisables son lo más claro y nítido del escenario y llevan un borde de luz
- Recorrido: muelle y naufragios, pasarela de piedra, ruinas góticas y arena bajo un gran arco
- La panorámica no se repite en bucle ni se estira. Sus extremos se prolongan con tramos reflejados de la misma imagen
- Filtrado lineal con mipmaps y realce suave, igual que los enemigos de V0.1.9
- El primer plano delantero se vuelve translúcido sobre ALIA, enemigos y peligros
- Arte provisional del paquete V0.1.6. *Blasphemous* y *The Last Night* solo como referencia de calidad

## Presentación de ALIA en V0.1.8

- Realce suave del detalle interior, limitado al 8 % por canal
- Pecho: hasta 1.2 px en una región por pose, sobrio y contenido por la armadura
- No se inventan vistas frontales deformando el sprite. Especificación en el apartado 9 de `docs/ALIA_ANIMATION_ASSET_REQUIREMENTS.md`

## Presentación de ALIA en V0.1.7

Propuesta aplicada, pendiente de confirmación del propietario:

- Objetivo de High Detail Pixel Art coherente con el escenario 2.5D
- ALIA se dibuja a la resolución de la ventana con filtrado lineal y mipmaps, sin enfoque artificial
- La luz directa sobre ALIA se reduce al 70 % para conservar rostro y cabello
- Movimiento secundario contenido: cabello hasta 4.5 px, faldones 3.5 px, torso 1.2 px. El pecho no tiene movimiento localizado
- El metal rígido no ondula. Las poses y máscaras de `assets/characters/alia/derived_v017/` son provisionales
- Aura de Juicio suave detrás del personaje
- Especificación de capas en `docs/ALIA_ANIMATION_ASSET_REQUIREMENTS.md`

## Recursos provisionales

Todo lo que está en `assets/provisional/` es un marcador técnico original:

- Atlas de tiles
- Sprite marcador de ALIA
- Capas de cielo, ruinas, niebla y primer plano
- Cookie de luz y partícula de ceniza
- Shader de haze
- Criaturas y retratos de V0.1.3 en `assets/provisional/v013/`

Estos recursos no son arte final y deben sustituirse cuando exista arte aprobado.

## Referencias de ALIA e IRIA

V0.1.4 incorpora las cuatro referencias de ALIA suministradas por el propietario. Tienen fondo y paneles: no se usan como sprites. Identidad a preservar: cabello rubio platino, armadura oscura con detalles rojizos, alas de luz azul y espada celestial. El sprite jugable usa el atlas provisional `assets/visual_recovery_v014/`. `hermana de ALIA.png` y `Hermana de ALIA foto .png` no estaban en el paquete. No se inventa el diseño de IRIA. Carpetas: `assets/references/alia/`, `assets/references/iria/`, `assets/characters/alia/`. Confirmar derechos de uso comercial antes de publicar.

## Paleta provisional de validación

Uso exclusivo del sandbox:

- Fondo: púrpuras y carbón
- Acento: ámbar de eclipse
- ALIA: manto burdeos, halo ocre, alas rotas grises en marcadores antiguos
- Suelo: piedra cálida oscura
- ALIA V0.1.4: atlas provisional con la identidad de las referencias
- Criaturas V0.1.4: poses provisionales del atlas de enemigos; el Heraldo sigue con silueta V0.1.3

La paleta final está pendiente.

## Iluminación

V0.0.1 usa CanvasModulate oscuro, una luz direccional de relleno y una luz puntual cálida. El objetivo es comprobar lectura de silueta y profundidad, no el look final.

## Pendiente de aprobación

- Composición y paleta de la Costa V0.1.10
- Resolución final si 640×360 no se confirma
- Paleta definitiva
- Escala de pixel de personajes y tiles
- Tipografía
- UI
- Estilo de animación
- Uso concreto de elementos 3D
- Pipeline de producción de assets
- Identidad visual definitiva de ALIA, IRIA y criaturas
