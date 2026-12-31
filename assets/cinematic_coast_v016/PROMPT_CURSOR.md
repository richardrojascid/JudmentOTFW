# PROMPT 11 — Cinematic World & Seamless Camera V0.1.6

## Objetivo
Elevar visualmente la Costa del Apocalipsis a pixel art cinematográfico 2.5D de gran detalle, y corregir prioritariamente el corte, salto y mareo al atravesar un punto del mapa hacia ambos sentidos. Tomar como referencias generales de calidad la arquitectura, atmósfera y profundidad de Blasphemous y The Last Night, sin copiar sus mapas, sprites, interfaces, animaciones ni música. Preservar la identidad propia de ALIA y el gameplay aceptado.

## 1. Auditoría y reproducción del defecto de cámara
- Identificar escena y punto exacto donde se produce el corte. Grabar antes en avance lento, carrera, dash y retroceso.
- Instrumentar posición de ALIA, posición y zoom de cámara, cámara activa, límites, offset de anticipación, ID de habitación y origen/offset de parallax. Registrar valores alrededor de la frontera.
- Investigar cambios de cámara activa, instant snaps, límites que saltan, carga/descarga de habitaciones, reset de smoothing, cambio de coordenadas, repetición de un fondo no tileable y reinicio de origen de parallax. No asumir causa sin verificar.
- No ocultar con fundidos, pantallazos o shake un fallo de continuidad.

## 2. Cámara continua
- Usar una cámara de gameplay única y persistente cuando sea viable; si arquitectura exige varias, mantener continuidad efectiva de posición/zoom al transferir, sin frame de doble cámara ni salto.
- Separar posición objetivo, posición mostrada, look-ahead, zona muerta, límites y shake.
- Mantener posición global coherente durante transiciones. Suavizado independiente de FPS con delta, velocidad y aceleración acotadas; evitar lerp incorrecto por frame.
- Anticipación horizontal moderada y amortiguada, basada en dirección/velocidad, no invertir instantáneamente el offset cuando ALIA gira. Estabilizar movimiento vertical con zona muerta/histeresis, sin esconder peligros o plataformas.
- No reiniciar smoothing salvo aparición/teletransporte intencional. No modificar colisión ni respuesta del jugador.
- Transiciones de límites por sector con zona de solapamiento y mezcla progresiva si corresponde. Evitar que al cruzar una línea invisible cambie de golpe la posición o el zoom. No disparar repeatedly al oscilar en la frontera.
- Mantener zoom de gameplay estable. Zoom narrativo/jefe opcional suave, con entrada y salida explícitas. Reducir cámara dinámica y shake mediante ajustes de accesibilidad.
- Evitar doble suavizado, mezcla de actualizaciones en física/proceso incoherentes y pixel snapping que produzca vibración. Ensayar configuraciones según versión real de Godot.
- Puntos de guardado y entradas de arena se preservan. No promover cambios de nivel visual a cambios de mecánica sin necesidad.

## 3. Continuidad de nivel y parallax
- Si hay escenas modulares, precargar o tener disponibles las zonas adyacentes antes de alcanzar su frontera. Mantener una coordenada global común y transiciones bidireccionales, sin duplicar enemigos ni alterar derrota persistente.
- Capas parallax persistentes a través de límites. Calcular desplazamiento desde referencia global estable; no reiniciar el fondo al detectar nueva habitación o invertir la dirección.
- La panorámica suministrada NO es un tile perfectamente repetible. No aplicar repeat infinito directamente. Usarla extendida en su zona con escala razonable, solapamientos compositivos o fondos vecinos apropiados, evitando juntas visibles; no estirar horizontalmente causando distorsión.
- Diseñar transiciones mediante pilares, arcos, niebla, solapamiento y cambios de composición graduales; no cortar la cámara en cada fragmento.

## 4. Recursos gráficos suministrados
Base: res://assets/cinematic_coast_v016/.
- backgrounds/coast_panorama.png: paisaje de catedrales costeras, luna, tormenta, océano y naufragios. Fondo lejano original. No es un escenario jugable ni una textura seamless.
- atlases/gothic_ruins.png: seis props candidatos. Fila superior arco gótico, muro con vitral, torre; fila inferior mástil/naufragio, escalera decorativa, farol. Inspeccionar regiones reales, no cortar ciegamente en celdas iguales; mantener transparencia y pivotes.
- atlases/platforms_foreground.png: seis piezas. Superior pasarela de piedra, plataforma corta, muelle de madera; inferior ruina vertical, rocas/vegetación, estandarte y cadenas. Alinear superficies visuales con colisiones existentes. La escalera decorativa no implica una escalera física.
- asset_manifest.json: dimensiones y formatos verificados de los PNG.
Incorporar estos archivos como recursos reales, nunca como simples ilustraciones de documentación. Artículos candidatos, revisar alpha, bordes, escala y contraste. Registrar procedencia y licencia. No crear fondos o tiles de cuadrados como solución final.

## 5. Dirección visual de la Costa
Construir una sección representativa usando recursos existentes y los nuevos, sin rediseñar mecánicas o mapa completo:
- Cielo y horizonte; luna, nubes y mar lejano.
- Arquitectura distante; catedrales, fortificaciones, acantilados.
- Plano intermedio; arcos, vitrales, naufragios y torres. Velocidades parallax diferentes (ejemplos iniciales 0.15, 0.35, 0.65; ajustar a escena).
- Plano jugable; suelo y plataformas con piedra tallada, muelles, relieve, bordes, musgo y detalles. No mostrar rectángulos monótonos; mantener colisiones alineadas.
- Primer plano; pilares, cadenas, estandartes y vegetación, con parallax más rápido y transparencia/fade si ocultan ALIA o avisos de enemigos.
- Luz ambiental fría, faroles cálidos, contraste protagonista/adversarios, niebla por profundidad, mar/lluvia/partículas moderadas, iluminación de ALIA y del entorno. No depender solamente de la luz de ALIA para ver enemigos.
- Variar composición y siluetas, evitar repetición evidente de módulos y exceso de elementos. Respetar legibilidad de plataformas, rutas, amenazas y HUD.
- Efectos de profundidad mediante capas, luces, oclusión y shaders sutiles. No convertir toda la escena a 3D sin necesidad. Mantener filtrado pixel art coherente, escala, rendimiento y nitidez.
- Diferenciar visualmente entrada costera, pasarela, ruinas/fortaleza y arena del Heraldo, manteniendo continuidad geográfica.

## 6. Rendimiento y protección de funciones
- Mantener controles, sprites/animaciones de ALIA, física secundaria, combo L y K, daño, HUD expresivo, IA, Heraldo, guardado y Juicio existentes.
- Conservar perfiles Bajo/Medio/Alto; limitar luces, partículas, niebla y postprocesamiento sin perder el aspecto básico.
- Medir FPS y frame time en entorno real, informar GPU/renderizador y límites del entorno. No afirmar 60 FPS sin medición.
- Evitar cargar atlas enteros repetidamente en cada habitación; compartir texturas y recursos.

## 7. Validación
- Cruzar el punto problemático al menos 20 veces en ambos sentidos: caminar, correr, dash, saltar, cambiar dirección y detenerse cerca de la frontera.
- Verificar visualmente vídeo real sin saltos de cámara, zoom, parallax o reinicio de fondo; registrar trayectoria/zoom antes y después y cuantificar discontinuidades. Comprobar baja y alta tasa de fotogramas cuando sea posible.
- Verificar no aparición de zonas vacías, costuras, colisiones incoherentes, enemigos duplicados o desaparición del Heraldo.
- Entregar capturas antes/después de las mismas coordenadas en al menos tres sectores, incluyendo entrada y arena. El cambio debe ser visible en gameplay, no solo en una escena de laboratorio.
- Grabar recorrido continuo avance/retroceso y combate.
- Ejecutar regresiones, actualizar documentación maestra, ART_BIBLE, CHANGELOG, TEST_PLAN y PROJECT_STATUS, registrar assets provisionales y decisiones. Crear commits por bloque y sincronizar develop según permisos existentes. Facilitar arranque F5 en Godot.
No declarar arreglado el corte sin reproducir y verificar la corrección. Trabajar autónomamente, priorizar la cámara antes de efectos decorativos y no iniciar nuevas zonas hasta entregar una sección estable y visualmente convincente.
