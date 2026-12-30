# HOTFIX V0.1.4.1 — Jefe visible, IA ofensiva, persistencia de enemigos y ataque K

El propietario aprobó el avance visual, pero reporta cuatro fallos: el jefe final de la escena aparece como cuadrado; los enemigos no atacan; parece que los enemigos recuperan 4 (interpretación pendiente de verificar: HP, cantidad de enemigos reaparecidos o tiempo de recuperación); y el ataque fuerte con K se queda en la parte baja del enemigo sin completar el movimiento ascendente.

## 1. Alcance y auditoría
- Trabajar sobre la rama develop y la escena real que se abre con F5.
- Verificar el commit actual, reproducir los cuatro fallos y registrar su causa.
- Preservar sprites, arte 2.5D, colisiones y mecánicas funcionales.
- No agregar nuevas funciones ajenas al hotfix.
- No modificar main, descartar cambios locales ni sobrescribir recursos existentes.

## 2. Jefe final de la escena
- Identificar el actor que aparece cuadrado al final de la escena; no asumir que se trata del jefe definitivo del juego.
- Usar res://assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png, PNG RGBA de 1536x1024, como arte provisional del Heraldo del Abismo si corresponde al jefe actual y no tiene arte aprobado. Si el actor tiene otra identidad narrativa, preservar su nombre y documentar que el sprite es un sustituto temporal.
- Usar Sprite2D o la capa visual existente; definir pivote al suelo, escala uniforme coherente (referencia de diseño inicial 2.5–3.5 veces la altura de ALIA, ajustar visualmente a arena y colisión), filtro adecuado y dirección correcta.
- No deformar la textura; separar el sprite de las colisiones/hitboxes.
- Sustituir el cuadrado visible; conservar su lógica de combate, vida, barra, arena y muerte. Deshabilitar polígonos/rectángulos de depuración en gameplay normal.
- La imagen es una pose individual: no afirmar que tiene animaciones cuadro a cuadro. Usar telegraph, leve movimiento, efectos o animación provisional sin exagerar; registrar animaciones pendientes.

## 3. Enemigos que atacan de verdad
- Reproducir con ALIA quieta y en movimiento. Inspeccionar detección, máscaras/capas de colisión, alcance, estados, señales, ventanas activas y hurtbox de ALIA. No limitarse a reproducir una animación.
- Los cuatro arquetipos ya existentes deben detectar, perseguir o posicionarse, anticipar ataques y dañar correctamente dentro de su alcance.
- Soldado: persecución, golpe cercano, recuperación. Alado: advertencia y embestida descendente. Guardián: golpe pesado anunciado y recuperación. Alma errante: proyectil visible y direccionado, con ventana para esquivar.
- Asegurar un único impacto por acción salvo ataques multiimpacto explícitos, respetar invulnerabilidad, permitir esquivar, parry/bloqueo cuando corresponda. El jugador recibe daño real si permanece en la zona activa.
- Evitar daño permanente por simple contacto, ataques en cadena sin ventana y ataques desde dentro de paredes.
- Probar también al jefe.

## 4. Recuperación y reaparición
- Investigar el informe «recuperan 4»: rastrear salud antes/después de atacar, temporizadores del estado recovery, spawners, duplicados y restauración por checkpoints.
- Regla: enemigos normales no regeneran HP por tiempo, distancia o finalización de un ataque. Recuperación del estado de ataque no es curación.
- Al morir, el actor debe desaparecer o quedar inerte, no seguir atacando y no reaparecer espontáneamente en la misma partida/encuentro. No crear cuatro duplicados al reactivar una zona.
- Persistir la derrota por ID único de spawn durante la exploración. Restaurar enemigos solo en eventos explícitos de reinicio del encuentro, muerte/reaparición del jugador o descanso/checkpoint si ya existe una regla de diseño documentada; no al salir y volver a entrar en pantalla. Los jefes derrotados no reviven por un checkpoint.
- Si se descubre un temporizador fijo de cuatro segundos de recuperación, medirlo e impedir bloqueos; configurar duraciones por arquetipo y equilibrar sin aplicar cuatro segundos indistintamente.
- No eliminar los tiempos de recuperación y vulnerabilidad necesarios para un combate justo.
- Registrar causa encontrada, antes/después y regla implementada, sin inventar resultados.

## 5. Reparación ataque fuerte K
- Mapear K a la acción existente de ataque pesado; mantener compatibilidad con mando. Verificar el evento de input, estado, animación, hitbox y reset.
- El ataque es un tajo ascendente: desde abajo al frente, pasando por zona media, hasta arriba con un arco fluido. ALIA no queda pegada abajo; el arma y su estela completan el recorrido. No forzar a ALIA a saltar si no está previsto.
- Separar anticipación, arco activo y recuperación. Como referencia ajustable: 0,15–0,22 s anticipación; 0,18–0,28 s arco activo; 0,20–0,35 s recuperación. Usar tiempos coherentes con animación y física real. No son valores definitivos.
- Sincronizar varios segmentos hitbox o una forma barrida configurable con el arco visual; evitar una hitbox fija limitada a los pies. Debe alcanzar zonas bajas, medias y superiores cercanas delante de ALIA conforme al recorrido, no enemigos detrás o fuera de alcance.
- Un mismo enemigo recibe daño una vez por tajo salvo mecánica multiimpacto intencional; conservar energía, daño y cooldown existentes. Alinear dirección izquierda/derecha, offsets, pivote, capa de colisión y animaciones.
- Asegurar salida del estado al finalizar, al recibir daño o cancelar de forma permitida; restablecer hitboxes y estelas, no dejar al jugador bloqueado.
- Si faltan poses ascendentes, usar animación de arma/estela sobre las poses disponibles claramente provisional; no reutilizar una pose agachada congelada como resultado final.

## 6. Pruebas reales y aceptación
- F5 abre la escena correcta y no muestra cuadrado de jefe.
- Cada enemigo y jefe puede detectar, atacar y causar daño al jugador quieto dentro del alcance; esquivar/parry funciona en ataques compatibles.
- Demostrar HP enemigo antes y después de esperar más de cuatro segundos; no se recupera por sí solo. Matar y atravesar zona de activación repetidamente: no reaparece ni duplica. Reinicios autorizados se comportan según regla.
- K completa su recorrido ascendente en ambas direcciones, golpea objetivos bajos, medios y altos que estén dentro de su arco, no golpea objetivos fuera del arco, no genera daño duplicado, no deja el estado atascado.
- Ejecutar test de regresión y prueba manual de combate en Godot cuando sea posible, grabar captura de jefe y video corto de K y de ataques enemigos.
- Actualizar indicador de versión, PROJECT_STATUS, CHANGELOG, TEST_PLAN y licencias de recursos. Crear informe hotfix-v0141.md con causas, pruebas reales, pendientes y commit. Sincronizar develop según autorizaciones existentes y facilitar ejecución local.
- No declarar aprobación visual ni pruebas manuales si no se ejecutaron. No seguir a V0.1.5 hasta entregar este hotfix.
