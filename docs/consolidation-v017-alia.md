# V0.1.7 — Consolidación de combate y animación de ALIA

Estado: implementada, pendiente de que el propietario la juegue. No se declara aprobada.

## Clasificación

| Característica | Clasificación | Qué hay hoy |
| --- | --- | --- |
| J con una pulsación: fases, hitbox, impacto y regreso | Implementada y probada | Lógica completa con teclado y mando, en ambos lados y en los tres estados de Juicio |
| Combo de dos y tres, buffer y ventana de continuación | Implementada y probada | Sin cambios de lógica respecto a V0.1.6.2 |
| Animación corporal y estelas de los tres golpes | Implementada provisionalmente | Poses prestadas y derivadas por código; estelas generadas por código |
| K: lógica, sincronía y ausencia del rectángulo blanco | Implementada y probada | Verificado en ambos lados y en los tres estados de Juicio |
| Animación corporal y estela de K | Implementada provisionalmente | Nueve pasos con poses prestadas y derivadas, sin estela pintada |
| Sistema de resortes (`SecondaryMotionController`) | Implementada y probada | 13 componentes con parámetros propios, paso fijo de 120 Hz y límites |
| Torso | Implementada provisionalmente | La parte superior del cuerpo se desplaza hasta 1.2 px desde la cadera; las piernas quedan fijas |
| Pecho independiente | Preparada técnicamente | Resorte propio de hasta 0.5 px, limitado por la armadura. Solo se suma al torso; no hay movimiento localizado |
| Cabello (raíz, medio y puntas) | Implementada provisionalmente | Desplazamiento continuo de la región de cabello, hasta 4.5 px |
| Alas: flexión, apertura parcial y reacción | Implementada provisionalmente | Giro de hasta 0.18 rad y extensión de hasta 12 % de la región de alas |
| Plumas de las alas | Implementada provisionalmente | Ondulación leve sobre la región de alas |
| Ganchos de aleteo, planeo y poder aéreo | Preparada técnicamente | `flap()`, `set_glide()`, `air_power()` y la señal `wing_event` |
| Faldones | Implementada provisionalmente | Una sola región de tela roja, hasta 3.5 px |
| Capa, cintas, correas y accesorios | Preparada técnicamente | Resortes independientes sin arte propio |
| Armadura rígida separada | Preparada técnicamente | Canal rígido sin oscilación. En el sprite actual la armadura superior acompaña al torso |
| Ritmo de respiración (normal, tras combatir, cansancio) | Implementada y probada | Automático según combate, esfuerzo y vida |
| Respiración visible | Implementada provisionalmente | Sube y baja el torso con hombros y cabeza, y mueve cabello y alas |
| Selector, temporizador e interrupciones de inactividad | Implementada y probada | 10–18 s, sin repetir seguidas, corte inmediato |
| Inactividad A: relajar la postura | Implementada provisionalmente | Baja hombros y cabeza y recoge las alas |
| Inactividad A: apoyar la espada | Pendiente de recursos artísticos | La espada va pintada en la mano |
| Inactividad B: sacudir el cabello y mirar atrás | Implementada provisionalmente | Latigazo de cabello y volteo visual del cuerpo |
| Inactividad B: acomodar el cabello con la mano | Pendiente de recursos artísticos | No hay pose de brazo levantado |
| Inactividad C: estirar las alas y soltar plumas | Implementada provisionalmente | Apertura parcial, dos batidas y siete plumas luminosas dibujadas por código |
| Render nítido y escalado fraccionario | Implementada y probada | Aprovecha la resolución que ya tenía el atlas |
| Arte definitivo de alta definición | Pendiente de recursos artísticos | No existe una fuente de mayor resolución en el repositorio |
| Arquitectura por capas | Preparada técnicamente | Ocho nodos visuales vacíos y tres controladores |
| Panel de AnimationLab y preferencia completo/reducido/apagado | Implementada y probada | La preferencia dura solo la sesión, igual que el resto de ajustes |
| Orientación de enemigos y jefe | Implementada y probada | Cubierta por las pruebas de V0.1.6 y por la corrección de patrulla y persecución |
| Modo de medición de rendimiento | Implementada y probada | Guardado en memoria y sin eventos de entrada |
| Voz japonesa, poderes aéreos completos y deterioro visual | Pendiente de recursos artísticos | Etapas siguientes |

## Combate

- Se volvió a verificar J y K desde el arranque normal de la Costa, con eventos de teclado y de mando, hacia ambos lados y en Neutral, Expiación y Condena. Las correcciones de V0.1.6.1 y V0.1.6.2 siguen vigentes.
- Golpe 2: tajo diagonal ascendente. Tres poses derivadas (`attack_diag_low`, `attack_diag_mid`, `attack_diag_high`) giran el brazo y la espada de `attack_2_clean`. No comparte poses de ataque con los otros golpes.
- Golpe 3: carga con la espada en alto y un salto visual de 7 px, cae con `attack_heavy_clean` y remata contra el suelo con `attack_slam`. La onda de suelo es más ancha y suelta esquirlas.
- K usa las copias sin estela pintada. El regreso baja la espada en tres pasos intermedios y el cuerpo se asienta con una curva suave.
- Corrección de K tras revisar `f25b1e1`: la culminación y el sostén usaban `attack_1`, con la espada detrás de la cabeza. Ahora todo el barrido y la bajada salen del mismo cuerpo (`attack_2_clean`). `attack_rise_top` sostiene la hoja arriba y al frente, y `attack_lower_high`, `attack_lower_mid` y `attack_lower_low` la bajan por delante hasta el reposo. El arco de la estela termina en la punta de la hoja, acompaña cada pose y se apaga antes de que la espada baje.
- El trazo blanco vertical sobre la pierna en la bajada 3 está pintado en `attack_3`, una pose original del atlas. K ya no la usa; solo queda en el contraataque. Se rehicieron todas las poses derivadas: el brazo gira en el hombro, la espada gira dentro del puño y la hoja se redibuja suavizada. También se suavizaron destellos parecidos en la pierna de `attack_2_clean` y `attack_heavy_clean`.
- `rig.json` guarda en `grip` la cadena hombro, puño, guarda y punta de cada pose de J y K. Una prueba comprueba que esa cadena es continua sobre píxeles opacos.
- En Expiación y Condena, las líneas del aura pensadas para el marcador de 16 × 32 cruzaban el cuerpo. Ahora hay un aura suave detrás de ALIA.
- Daño, tiempos, hitboxes, empuje de enemigos y empuje recibido por ALIA no cambian.

## Patrulla y persecución de enemigos terrestres

El soldado que aparecía de espaldas a ALIA antes de la arena del Heraldo, en la captura de `f25b1e1`, estaba a unos 210 px, fuera de su radio de detección de 140 px, y giraba hacia ella al detectarla. Al comprobarlo apareció un fallo presente desde V0.1.3:

- El rayo que detecta bordes nacía dentro del suelo. Todo enemigo terrestre creía estar ante un precipicio, cambiaba de lado en cada fotograma y no avanzaba al patrullar ni al perseguir. Ahora el rayo nace por encima de los pies.
- Al poder moverse, un enemigo terrestre que regresaba a su origen se quedaba en `RETURN`, porque ese origen está 16 px por encima del suelo. En tierra solo cuenta la distancia horizontal.
- Si ALIA está fuera de la zona de persecución, el enemigo sigue patrullando.

El cambio afecta a soldados, guardián y Heraldo, que ahora recorren las distancias y velocidades que ya tenían configuradas.

### Verificación en la Costa real

`tests/enemy_patrol_v017_tests.gd` cubre estos casos en la Costa real.

- **Aparición segura.** El primer soldado (x=260) llegaba hasta ALIA en unos 5 s. Ahora patrulla solo hacia la derecha (`patrol_min_x` = 256) y abandona la persecución si ALIA vuelve antes de x=150 (`zone_min_x`). Ambos límites son opcionales en `costa_encounters.json` y conservan la posición y la clave de guardado del soldado. El punto de aparición y el único punto de control quedan a más de 150 px, así que las inactividades vuelven a aparecer.
- **Recorrido.** Ningún enemigo terrestre cae del mapa ni cruza puertas. Si ALIA esperaba en ciertas plataformas o justo en el borde de la zona, un soldado alternaba sin fin entre perseguir y regresar. Ahora, cuando pierde de vista a ALIA o rebasa su límite, vuelve a patrullar y solo reanuda la persecución si ella se mueve más de 24 px. Con ALIA encima, fuera de alcance, el enemigo espera debajo.
- **Heraldo.** Los muros de la arena ya lo contenían. Un golpe que lo aturdía durante la presentación la cancelaba; ahora la retoma. La recompensa y el alma del Juicio no tenían forma de colisión desde V0.1.4.2 y V0.1.5, por lo que no se podían activar jugando. Ambas la tienen, y la recompensa cae hacia el interior si el Heraldo muere junto a la puerta derecha.
- **Combo.** El soldado se detenía a 36 px, fuera del alcance de J. Ahora avanza hasta unos 22–24 px antes de atacar, así que con ALIA quieta conectan los tres golpes. La distancia de parada es `engage_range` (25 px, menos el último paso); el golpe conserva sus 36 px y sus 10 de daño. El alcance y el daño de ALIA no cambian.
- **Guardián.** También se detiene fuera del alcance de J, a unos 51 px, pero se deja igual. Su diseño es un golpe lento de gran alcance, con defensa frontal y una ventana de castigo posterior. Acercarlo anularía ese rasgo y permitiría interrumpir cada golpe con J. El Heraldo tampoco cambia.

## Física secundaria

`AliaSecondaryMotion` agrupa resortes `SecondarySpring`. Cada uno tiene masa, elasticidad, amortiguación, gravedad, inercia, arrastre por velocidad, ganancia de viento, balanceo propio y límites de desplazamiento y giro.

- Integración con paso fijo de 1/120 s y un máximo de 0.1 s por fotograma.
- La amortiguación nunca baja del 25 % de la crítica, así que toda oscilación se extingue.
- Responde a arranque, caminar, correr, frenar, girar, saltar, doble salto, caer, planear, aterrizar, dash, ataques y daño.
- El torso está limitado a 1.2 px. El resorte del pecho llega a 0.5 px y la armadura recorta su entrada al 35 %.

### Representación provisional

`tools/build_v017_alia_layers.py` genera una máscara de peso por cada una de las 27 poses (R cabello, G alas, B faldones). El peso es cero en la raíz y crece hacia la punta. `alia_body.gdshader` desplaza esas regiones de forma continua, sin recortar piezas, por lo que no aparecen huecos ni costuras. Rostro y piernas quedan fuera de las regiones móviles. Durante los ataques el recorrido se reduce a la mitad. Los PNG originales no se modifican.

## Respiración

| Variante | Cuándo | Ciclos/s | Amplitud |
| --- | --- | --- | --- |
| Normal | Reposo | 0.28 | 0.55 px |
| Tras combatir | 6 s después de atacar o recibir daño | 0.75 | 0.85 px |
| Cansancio | Vida al 30 % o menos, o unos 8 s de esfuerzo seguido | 0.55 | 1.05 px |

Con la física secundaria activa se sostiene `idle_0`, porque los cuatro dibujos de reposo del atlas tiemblan entre sí. Al apagarla vuelven esos cuatro dibujos. La respiración no mueve el cuerpo físico ni las colisiones.

## Inactividad

`AliaIdleController` espera entre 10 y 18 s y elige una variación distinta de la anterior. Se corta de inmediato con cualquier tecla, botón o stick, al recibir daño, al salir del reposo o si hay un enemigo vivo a 150 px o menos. Con la física secundaria apagada no se reproduce.

| Variación | Duración | Representación provisional |
| --- | --- | --- |
| A `idle_variation_1` | 4.0 s | Baja hombros y cabeza y recoge las alas. No apoya la espada |
| B `idle_variation_2` | 4.0 s | Sacude el cabello y mira hacia atrás. El volteo es solo visual |
| C `idle_variation_3` | 3.6 s | Abre parcialmente las alas, bate dos veces y suelta siete plumas luminosas |

## Auditoría gráfica

| Aspecto | Antes (V0.1.6.2) | V0.1.7 |
| --- | --- | --- |
| Fuente | Atlas 1261 × 1247, poses de unos 276 px de alto | La misma. No hay otra fuente jugable en el repositorio |
| Resolución lógica y escala | 640 × 360, ALIA de 64 px, escala 0.23188 | Igual. Colisiones intactas |
| Importación | Sin pérdida, sin mipmaps | Igual en disco. Al cargar se crea una copia por pose con mipmaps |
| Filtrado de ALIA | Nearest: tomaba 1 de cada 4.3 texels por eje | Lineal con mipmaps y sesgo −0.35 |
| Escalado de pantalla | `viewport` entero. En 1920 × 1060 dibujaba 1280 × 720 con bordes negros | `canvas_items` fraccionario. Dibuja a la resolución de la ventana y llena el lado limitante |
| Cámara | Zoom dinámico 0.97 al correr, 0.94 en cinemática | Igual. El filtrado evita el temblor de píxeles con zoom no entero |
| Iluminación | Luz cálida de energía 1.45 sobre ALIA que quemaba rostro y cabello | ALIA recibe el 70 % de la luz directa |
| Shaders y postproceso | Shaders de fondo y niebla; tinte leve en el perfil alto | Se añade solo el shader de ALIA. Sin enfoque ni reescalado artificial |

Las referencias de `assets/references/alia/` son láminas frontales con fondo y no sirven como sprites. La mejora muestra detalle que ya existía en el atlas. El escenario conserva el filtro nearest. En pantallas que no son 16:9 siguen quedando franjas en un eje.

Para comparar en el juego: `godot --path . -- --classic-render` fuerza el escalado anterior y `--hd-render` el nuevo.

## Arquitectura

Bajo `AliaPresentation`: `SecondaryMotionController`, `AnimationController`, `CombatEffects` (estelas de J y K) y, en `RigLayers`, `BodyVisual`, `TorsoVisual`, `HeadVisual`, `HairVisual`, `WingVisual`, `ClothingVisual`, `ArmorVisual` y `WeaponVisual`. El arte separado se conecta con `AliaRig.attach_visual()`. La especificación está en [ALIA_ANIMATION_ASSET_REQUIREMENTS.md](ALIA_ANIMATION_ASSET_REQUIREMENTS.md).

## Panel y preferencias

1. Pulsar F9 en el juego y luego Y, o lanzar `godot --path . res://scenes/technical/animation_lab.tscn -- --panel`.
2. Ajustar intensidad, elasticidad, amortiguación, viento, cabello, pecho y torso, alas, vestimenta, respiración, velocidad, ritmo y preferencia.
3. Z alterna la comparación antes/después. El lado "antes" simula el muestreo clásico y apaga la física secundaria.
4. 7, 8 y 9 lanzan las inactividades A, B y C; 0 elige una al azar. En vista previa se repiten. Con Tab se pasa a modo en vivo, donde se lanzan una vez y se pueden interrumpir.

Los deslizadores solo afectan al laboratorio. El menú de pausa ofrece movimiento secundario completo, reducido o apagado. El perfil bajo lo limita a la mitad y conserva el escalado clásico.

## Rendimiento

```bash
godot --path . res://tools/benchmark_v017.tscn -- --isolated-save --seconds=8 --out=bench.json
```

Recorre cinco casos en la Costa (unos 50 s con 8 s por caso) y se cierra solo. El guardado vive en memoria, la entrada del usuario se desvincula y ALIA se mueve por código. Opciones: `--uncapped` quita el límite de 60 FPS y la sincronía vertical; `--case=nitido_con_secundaria` mide un solo caso. Tras actualizar el repositorio hay que importar antes con `godot --headless --path . --import`.

### Medición en el PC del propietario

MSI con NVIDIA GeForce RTX 3050 6GB Laptop, ventana de 1920 × 1055, 8 s por caso, commit `f25b1e1`, 30-12-2026. Una pasada completa por modo.

| Caso | FPS medio | Mediana | p95 | FPS sin límite | Mediana sin límite | p95 sin límite |
| --- | --- | --- | --- | --- | --- | --- |
| Clásico sin física secundaria | 60.0 | 16.67 ms | 18.30 ms | 729.5 | 1.29 ms | 1.83 ms |
| Nítido sin física secundaria | 60.0 | 16.67 ms | 17.19 ms | 721.9 | 1.31 ms | 1.84 ms |
| Nítido con física secundaria | 60.0 | 16.67 ms | 17.01 ms | 730.1 | 1.30 ms | 1.76 ms |
| Perfil bajo | 59.5 | 16.67 ms | 17.07 ms | 772.3 | 1.22 ms | 1.71 ms |
| Perfil alto | 60.0 | 16.67 ms | 17.01 ms | 713.5 | 1.33 ms | 1.84 ms |

La física secundaria cuesta 23 µs de CPU por fotograma. Sin límite, la diferencia entre los casos nítidos con y sin ella es del orden del ruido. Los logs no mostraron errores ni advertencias y el guardado quedó intacto.

### Medición en la VM de desarrollo

Medición en la VM de desarrollo (render por software llvmpipe, 1280 × 720, 6 s por caso, commit `8bd23d6`):

| Caso | FPS medio | Mediana |
| --- | --- | --- |
| Clásico sin física secundaria | 21.8 | 43.8 ms |
| Nítido sin física secundaria | 10.5 | 95.4 ms |
| Nítido con física secundaria | 10.4 | 92.8 ms |
| Perfil bajo | 25.4 | 37.6 ms |
| Perfil alto | 9.7 | 97.1 ms |

La simulación secundaria cuesta unos 0.08 ms de CPU por fotograma. El coste viene de rasterizar toda la escena a la resolución de la ventana, que en software pesa mucho. Si en otro equipo no se alcanzan 60 FPS, el perfil bajo o `--classic-render` recuperan el coste anterior.

## Límites

- Los movimientos son de pocos píxeles y se aprecian mejor en pantalla grande.
- Las regiones siguen unidas al cuerpo: no hay oclusión real ni piezas que se crucen.
- La apertura de alas es parcial.
- Los ataques aéreo, descendente y la ejecución conservan la estela pintada.
- La preferencia de física secundaria no se guarda entre sesiones.

## Etapas siguientes

Voz japonesa, poderes aéreos completos y deterioro visual definitivo.
