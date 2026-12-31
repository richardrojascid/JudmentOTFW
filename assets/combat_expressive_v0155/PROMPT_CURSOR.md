# PROMPT 10 — Combat Impact, Herald & Expressive HUD V0.1.5.5

Prioridad: mejorar el combate real y su presentación; conservar todo lo que el propietario aprobó. Inspeccionar develop y verificar la versión real antes de asignar numeración. No recrear personajes, no eliminar funciones, no desarrollar nuevas zonas hasta estabilizar este bloque.

## A. Recursos suministrados
Ruta base res://assets/combat_expressive_v0155/.
- sprites/ground_enemies_atlas.png, PNG RGBA 1305×1206. Fila 1 cuatro poses de caminata del Soldado, fila 2 cuatro poses de preparación/tajo/recuperación; fila 3 cuatro poses de caminata del Guardián, fila 4 cuatro poses de preparación/golpe/recuperación. Inspeccionar límites y pivotes reales de cada pose, no cortar ciegamente por cuadrícula; algunos brazos y armas exceden el ancho nominal de celda. Usar regiones AtlasTexture y SpriteFrames; descartar regiones contaminadas si es necesario.
- sprites/herald_attacks_atlas.png, PNG RGBA 1536×1024. Arriba izquierda: preparación del fuego; arriba derecha: postura ofensiva del Heraldo; abajo izquierda: tentáculo espinoso; abajo derecha: llamarada horizontal. Separar regiones inspectadas, mantener pivote y escala respecto al sprite de reposo existente. Son poses y efectos candidatos, no animaciones finales. Usar progresión de aparición, movimiento, partículas y transición de poses cuando corresponda, sin afirmar que ya existe un ciclo completo.
- hud/alia_expression_reference.png, referencia original 1280×853. hud/portrait_regions.json contiene regiones candidatas de las cinco expresiones de la parte inferior. Usar AtlasTexture o recortes no destructivos correctamente comprobados; no mostrar el póster completo, texto ni marcos ajenos en gameplay.
- Registrar procedencia, licencia y estado provisional. No modificar los PNG originales.

## B. Los enemigos deben golpear con armas
- Soldado/Guardián: separar contacto físico (colisión de cuerpo), daño por arma y animación. Contacto por sí solo no quita vida para estos enemigos.
- Al detectar ALIA, patrullar/perseguir, frenar a distancia de ataque, orientar hacia ALIA, anticipar, blandir arma, activar hitbox SOLO en fotograma/ventana activa y realizar recuperación visible.
- Vincular animaciones nuevas con estados reales; ajustar tiempo de ciclo a velocidad física. No deslizar el sprite estático ni mover todo el cuerpo como un arma.
- Soldado: tajo de espada; Guardián: levantar ancla y golpear suelo/frente. Body/hurtbox y weapon hitbox independientes, evitar impactos detrás o fuera del alcance. Daño una vez por ataque salvo multigolpe explícito.
- Aéreos/espectrales: ataques propios, telegraph, hitbox/proyectil real. No convertir todos en contacto dañino.
- Verificar ambos sentidos, muerte/reaparición, parry, invulnerabilidad, obstáculos, ausencia de oscilación y estados trabados.

## C. Heraldo siempre disponible cuando corresponda
- Investigar por qué desaparece de forma intermitente; revisar triggers, IDs, streaming/culling, visibilidad, spawners, flags de derrota/guardado, señales y arena.
- Arena válida y jefe no derrotado: crear/activar exactamente una instancia; no perderlo al cambiar cámaras o alejarse; si ALIA muere antes de vencerlo, restaurar intento y vida según reglas del encuentro. Si fue derrotado legítimamente, persistir su derrota y NO reaparecer injustificadamente.
- Registrar estado de instancia y motivo de no aparición en depuración, validar al menos diez intentos repetidos y una partida nueva.
- Entrada dramática breve, barra de vida con nombre, movimiento de acercamiento/repliegue, respiración y postura de ataque; no teletransportarlo ni hacer que se desplace rígido sin comunicar la acción.
- Mantener el diseño original del Heraldo y el sprite de reposo existente. Integrar las dos nuevas poses.

## D. Nuevos ataques del Heraldo
1. Aliento de fuego: preparación 0,8–1,2 s (valores ajustables), boca iluminada/sonido, orientar antes de liberar, emitir una llamarada visible desde la boca hacia el lado elegido, hitbox alineada, duración inicial 0,6–1,0 s, daño con intervalos explícitos si es sostenido, recuperación 0,8–1,3 s. Permitir evadir hacia zona segura; no girar instantáneamente el chorro siguiendo al jugador. Usar la textura de la llamarada y partículas con transparencia, sin rectángulo blanco.
2. Tentáculos espinosos desde el suelo: elegir posiciones válidas sobre superficie jugable; marcar las ubicaciones con grietas/aviso luminoso y señal sonora durante 1,5–2,0 s antes de erupcionar; fijar posiciones al inicio del aviso, sin rastrear al jugador después. Al vencer el aviso, el tentáculo emerge con animación, daño solo durante fase activa, luego se retrae y libera zona. Dejar siempre espacio/ruta de escape; no crear tentáculos fuera del suelo, dentro del personaje sin advertencia ni bloquear injustamente toda la arena. Usar sprite real proporcionado.
3. Mantener ataque de arma/golpe de área existente cuando funcione; alternar patrones con cooldown y recuperación, impedir ataques superpuestos injustos; segunda fase configurable sin eliminar ventanas de escape.
- Las cifras son referencias iniciales de balance, no valores rígidos.

## E. Reacciones de ALIA al recibir daño
- Distinguir golpe ligero (reacción breve, sin lanzamiento excesivo) y golpe pesado (knockback controlado, salida de equilibrio o caída).
- Flujo pesado: impacto -> retroceso/aire -> caída -> contacto con suelo real -> estado derribada -> levantarse -> volver a control. No arrastrar a ALIA horizontalmente indefinidamente, no teletransportarla al suelo ni quedarse atascada.
- Limitar duración del bloqueo de control, conservar cámara, gravedad, colisión, invulnerabilidad breve, respetar daño letal y transición a muerte. Asegurar reaparición correcta.
- No derribar en todos los impactos; respetar bloqueo/parry, dash, estado aéreo y suelo.
- Si faltan fotogramas reales de caída/reacción/levantarse, especificar poses, pivotes y duración en ALIA_ANIMATION_ASSET_REQUIREMENTS.md. La lógica puede probarse provisionalmente sin afirmar que las poses inexistentes son animación final.

## F. Feedback de daño visible y preciso
- En el evento real de daño exitoso (no en cualquier pulsación ni al inicio del ataque): breve flash localizado del enemigo, reacción de hit/stagger si corresponde, partículas/impacto en el punto de contacto, sonido disponible y hitstop breve configurable.
- Opcional: número flotante de daño, legible y discreto; interruptor en preferencias. Mostrar el daño real aplicado, sin inventar valor ni mostrar números al fallar.
- Daño en los tres golpes del combo L y K existente; no alterar sus animaciones aceptadas ni balance sin motivo.
- Impacto bloqueado, fallido o invulnerable: feedback distinto y sin daño. Evitar destellos blancos que tapen el personaje o al enemigo.
- Reducir flashes y shake según accesibilidad.

## G. HUD expresivo de ALIA
- Añadir retrato miniatura junto a las barras de vida y energía, sin tapar el área de juego. Usar las expresiones de la referencia original. Mantener HUD adaptable a resoluciones, contraste y escala.
- Neutral: reposo/exploración.
- Asombro: anticipación de amenaza clara cercana; no activar por distancia sin amenaza.
- Enojo: recepción efectiva de daño.
- Rabia/determinación: inicio/impacto de ataque propio.
- Sonrisa de victoria: enemigo eliminado por ALIA (no por desaparición/spawner); breve duración.
- Prioridad sugerida: muerte/estado crítico > daño recibido > victoria breve > ataque > amenaza > neutral. Ajustar prioridades para que cada expresión se observe, no parpadear entre eventos. Temporizadores configurables, cambios por eventos, hold mínimo, crossfade breve; no animar por cada frame.
- Sonrisa disponible en el recurso original; la risa audible se integrará en fase de voz japonesa original, no fingir que existe audio nuevo.
- Reutilizar textura, preservar cara original, no cambiar arbitrariamente rasgos.

## H. Apariencia de ALIA e iluminación
- Tomar ALIA.png como referencia del diseño adulto original: proporciones voluptuosas, cabello rubio platino, armadura estilizada oscura, detalles rojos, alas azules y espada celestial.
- Revisar silueta de torso/pecho frente a referencia; mantener anatomía y proporciones coherentes entre vistas, física secundaria independiente y armadura. No agrandar todo el sprite ni deformar el torso para simular nuevas capas; no perder la definición ni alterar colisiones para cambiar aspecto. Si faltan dibujos coherentes por capas, documentar y conservar sprite funcional.
- Enemigos legibles aunque ALIA esté lejos: revisar CanvasModulate, máscaras de luz, normal maps/materiales y sombras. Usar iluminación ambiental mínima y/o contorno/rim light local moderado; preservar atmósfera oscura y coherencia. No depender solo de la luz de ALIA, no iluminar todo al máximo.
- Comparar captura sin ALIA cerca, misma zona y exposición, y luego con ALIA cerca. Heraldo también se reconoce desde entrada a arena. Evitar pérdida de detalle y sobreexposición.

## I. Aceptación y entrega
- Probar daño por arma, no contacto; soldado y guardián caminando y golpeando con poses visibles.
- Boss: 10 ciclos válidos de aparición/reintento, exactamente una instancia, derrota persistente; fuego y tentáculos, telegraph visible y tiempo suficiente para escapar.
- Probar golpe ligero/pesado de ALIA, caída/suelo/levantamiento y retorno de controles; prueba letal.
- Probar L1/L2/L3 y K: evidenciar salud antes/después, impacto visual al contacto y ausencia de números al fallar.
- Probar las cinco expresiones del HUD y su prioridad; luz de enemigos sin cercanía; comparar referencia de ALIA.
- Guardar prueba manual/video en entorno con render y pruebas automatizadas; marcar estados como funcional, provisional o pendiente; no confundir hoja de poses con animación definitiva.
- Actualizar docs, CHANGELOG, TEST_PLAN, estado de proyecto y licencias, commit por bloque; sincronizar develop según permisos existentes; entregar informe con evidencias y facilitar F5. No afirmar aprobación si no se verificó.
- No iniciar la siguiente fase antes de corregir los fallos críticos, pero planificar la producción artística faltante en paralelo.
