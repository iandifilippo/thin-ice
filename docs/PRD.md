# Thin Ice — Documento de requisitos de producto (PRD)

**Versión:** 0.2 (revisada tras la crítica de `docs/PRD_critica.md`)
**Fecha:** 12 de diciembre de 2026
**Plataforma objetivo:** Steam (Windows, macOS, Linux/Steam Deck)
**Motor:** Unity 6 (6000.6.12f1), URP 17.6
**Nombre:** "Thin Ice" es **nombre de trabajo**. Se sustituye antes de publicar la página de Steam (ver §18 y R-00).
**Estado del documento:** propuesta. Las cifras de mercado son **estimaciones o heurísticas** salvo que se indique lo contrario; las cifras del juego se han comprobado contra el código del repositorio, incluidos los cambios sin commit del árbol de trabajo a 12 de diciembre de 2026.

---

## 1. Resumen ejecutivo

Thin Ice es un puzle 3D de bloque rodante: un bloque de acero de 1×1×2 avanza volteándose sobre casillas de hielo y hay que meterlo **parado** en el hoyo sin hundirse. La versión Godot 4 ya demostró el núcleo y acumuló mucho contenido: **45 paquetes y 4.114 niveles**, 11 familias de modos, unas 20 mecánicas de casilla, tienda cosmética, editor con códigos para compartir y soluciones grabadas para 4.094 de los 4.114 niveles. El port a Unity 6 URP funciona de principio a fin, pero no está pulido: la caída se está rehaciendo (hay cambios sin commit), los puentes, los portales y las salpicaduras se ven rotos o faltan, y reiniciar tras una caída tarda unos 3 segundos con fundido a negro.

**El gancho comercial es el multijugador; el valor de fondo es la campaña.** La propuesta es lanzar en Steam un juego premium (**12,99 USD**) con una **demo gratuita permanente** que incluye la Avalancha casual:

1. **Avalancha, un battle royale de puzles para 16:** cada micronivel que resuelves (10–25 s) lanza escarcha contra un rival. La escarcha que recibes rompe la placa de hielo sobre la que flota tu tablero. Cuando se rompe la última capa, te hundes. **Funciona siempre con 16 participantes:** humanos primero y, si no hay suficientes, "ecos" (bots clonados del rendimiento real de jugadores, siempre etiquetados). Se juega con 1 CCU o con 10.000.
2. **Carrera** (2–8 jugadores o contra fantasmas, gana el primero que termina N niveles) y un **desafío diario y semanal** con tablas globales, que funcionan de forma asíncrona.
3. **Una campaña curada para un jugador** de unos 200 niveles en 12 mundos, con una sensación de juego de primer nivel: reinicio en menos de 1 s, deshacer ilimitado y casillas legibles sin depender del color.

La decisión técnica central es **separar la simulación en una biblioteca C# pura y determinista.** Con ella, cada cliente simula todos los tableros de una partida, las partidas se juegan por **Steam P2P con relay**, un verificador sin estado vuelve a simular las repeticiones de la clasificatoria y de las tablas, y los bots y ecos son reproducibles a partir de la semilla. No hay servidor autoritativo en vivo que operar.

Equipo real: **1 desarrollador (el dueño) asistido por IA**, con arte, VFX, música, cápsula, tráiler y localización por contrato. Calendario: página de Steam en **marzo de 2027**, demo en el **Steam Next Fest de junio de 2027**, demo permanente desde entonces y **1.0 en marzo de 2028**, sin Acceso Anticipado. Antes de invertir en red hay una **puerta de "matar o seguir"** sobre la diversión de la Avalancha (§20).

---

## 2. Visión y pilares de diseño

**Visión:** *"El primer battle royale de puzles lógicos: resuelve rápido y rompe el hielo bajo tus 15 rivales. Y, cuando quieras pensar a solas, el puzle de bloque rodante más pulido de Steam."*

### Pilares (cada uno con una prueba verificable)

| Pilar | Qué significa | Cómo se verifica |
|---|---|---|
| **1. Todo fluye** | Ninguna acción del jugador espera a una animación que no aporta información. | Entrada→movimiento visible ≤ 50 ms; caída→control de nuevo ≤ 1,0 s; victoria→siguiente nivel en 1 pulsación y ≤ 0,8 s; ninguna transición a negro durante la partida. |
| **2. Se lee de un vistazo** | Cada casilla y cada estado de la partida (también los de un rival) se identifican sin color, sin texto y en una pantalla de 7" (Steam Deck). | Prueba de **identificación forzada**: se muestra la casilla 2 s y el tester elige su comportamiento entre 6 opciones. ≥ 90 % de aciertos en Deck y con cada paleta daltónica. Espectadores sin experiencia aciertan "quién va ganando" en un clip de 10 s de Avalancha en ≥ 80 % de los casos. |
| **3. Justo y exacto** | El par es el óptimo real; la partida multijugador es idéntica para todos; los ataques nunca cambian el puzle en la clasificatoria; nadie gana haciendo trampa. | 100 % de los niveles de la campaña y de los pools tiene una solución verificada en la Sim sin interfaz (incluidas las mecánicas con tiempo); el verificador vuelve a simular el 100 % de las partidas clasificatorias y de las entradas de las tablas. |
| **4. Profundidad con entrada corta** | Se aprende en 60 segundos y hay techo de habilidad. | El primer nivel se gana sin texto en ≤ 60 s (mediana). En la Avalancha, la posición media de los jugadores del cuartil superior de rating es ≤ 4.º de 16 (la habilidad pesa más que el azar). |
| **5. Respeto al jugador** | Sin microtransacciones, sin pase de batalla, sin temporizadores de energía. Todo cosmético se gana jugando. | Auditoría de la tienda: 0 artículos comprables con dinero real dentro del juego al lanzamiento. |

---

## 3. Problema y oportunidad de mercado

### 3.1 El problema

- Los puzles de bloque rodante tienen un público nostálgico enorme (Bloxorz, de 2007, fue uno de los juegos Flash más jugados de su género) pero **no hay en Steam un referente moderno y pulido**. Lo que existe son clones pequeños o juegos para móvil.
- Los puzles "de pensar" (Baba Is You, Stephen's Sausage Roll) venden por su profundidad, pero son experiencias solitarias que se terminan. Los puzles competitivos (Tetris 99, TETR.IO, Puyo Puyo) generan comunidades de años, pero dependen de la destreza en tiempo real. **Nadie ha unido el puzle lógico determinista con el formato battle royale.** Esa es la apuesta.

### 3.2 Comparables (precios y datos aproximados; verificar antes de usarlos en material público)

| Juego | Año | Precio aprox. | Qué toma Thin Ice | Qué evita |
|---|---|---|---|---|
| **Bloxorz** (Flash) | 2007 | Gratis | La mecánica base de 1×1×2, interruptores, puentes, casilla frágil. | Arte plano y sin progresión; ser visto como "un clon de un juego gratis". |
| **EDGE** (Mobigame) | 2008 | — | El cubo que trepa, los prismas, el rango por tiempo. | Cualquier referencia a la marca "EDGE" en la tienda (ver Riesgos). |
| **Baba Is You** | 2019 | 14,99 USD | La claridad de las reglas, el mapa de mundos y el boca a boca de "puzle brillante". | Una dificultad que frena al jugador casual sin salida. |
| **Stephen's Sausage Roll** | 2016 | 29,99 USD | El rigor de los rodamientos en una cuadrícula, la ausencia de relleno. | Una curva hostil y un precio que filtra demasiado. |
| **Patrick's Parabox / A Monster's Expedition** | 2020–22 | ~20 USD | La pulcritud de la interfaz, deshacer ilimitado y reinicio instantáneo como estándar del género. | — |
| **Tetris 99** | 2019 | Incluido en Switch Online | Objetivos de ataque (aleatorio, KO, insignias, atacantes), insignias, tensión de la cola. | Partidas de 99 jugadores: imposible de llenar con la población de un indie. |
| **TETR.IO** | 2020– | Gratis (navegador) | La liga 1v1 con Glicko, las repeticiones y la cultura de la optimización. | El modelo gratuito con donaciones. |
| **Puyo Puyo Tetris / Champions** | 2017–18 | ~20–30 USD | La cancelación de ataques (*offset*). | — |

### 3.3 Qué vende un puzle en Steam (hipótesis de trabajo)

1. **Un GIF de 3 segundos que se entienda solo.** El GIF principal es **una placa de hielo partiéndose bajo un rival y su bloque hundiéndose en el agua, con "3.º de 16" en pantalla.** El secundario es la caída del bloque en solitario. Las dos caídas tienen que ser *espectaculares*, no un fallo técnico.
2. **Reseñas "Muy positivas" o mejores.** En los puzles, la calidad percibida pesa más que la cantidad de contenido. Una sola mecánica rota en las dos primeras horas (la ventana de reembolso de Steam) cuesta muchos puntos de reseñas.
3. **Un precio que no exija pensarlo** (10–15 USD), descuentos regulares y una demo que deje probar el gancho.
4. **Una razón para volver y para que lo vean en streams**: el diario, la clasificatoria y el caos de 16. Un battle royale de puzle es mucho más fácil de emitir en stream que un puzle en solitario, **siempre que se lea en una miniatura de Twitch** (§8.2, interfaz).
5. **Next Fest y listas de deseados.** Heurísticas de la industria, solo para dimensionar: entre el 10 y el 20 % de los deseados convierten en la primera semana; las ventas del primer año suelen estar entre 3 y 5 veces las de la primera semana; hay entre 30 y 60 ventas por reseña.

### 3.4 Posicionamiento

> *"Battle royale de puzles: resuelve rápido y rompe el hielo bajo tus 15 rivales. Más de 200 puzles de autor para jugar a solas."*

**No** se menciona Bloxorz en la página ni en el tráiler. La comparación la harán los jugadores; nosotros no la invitamos, porque "remake de un juego gratis de Flash" es una reseña negativa anunciada. El público nostálgico llega igualmente por las etiquetas y las búsquedas.

Precio: **12,99 USD** con precios regionales de Valve y 15 % de descuento de lanzamiento. La **demo gratuita permanente** (mundo 1, Avalancha casual con ecos y Carrera) es el embudo. Justificación: por debajo de la línea de 14,99 USD de los puzles de referencia, que un estudio desconocido no tiene la reputación para pedir; la demo llena las colas del multijugador, que es lo que más vende; y lo que se paga es claro (campaña completa, clasificatoria, editor, diario con tabla y cosméticos). La encuesta de la demo valida 12,99 frente a 14,99 USD.

---

## 4. Público objetivo y personas

| Persona | Perfil | Qué busca | Qué lo hace abandonar |
|---|---|---|---|
| **Lucía, la resolvedora** | 29 años, juega en PC con teclado. Terminó Baba Is You y Patrick's Parabox. Sesiones de 45 minutos. | Puzles con una idea clara, par exigente, deshacer y reinicio instantáneos. | Niveles de relleno generados que se sienten iguales; esperar animaciones. |
| **Diego, el competitivo** | 21 años, juega TETR.IO y Tetris 99 con mando y con teclado. Ve streams. | Clasificatoria con rating visible, latencia mínima, repeticiones y estadísticas. | Partidas injustas (niveles distintos, tramposos), colas de más de 60 s. |
| **Marta, la de la Deck** | 36 años, juega en Steam Deck en el sofá o en el tren. Sesiones de 10–20 minutos. | Retomar con un botón, batería larga, texto legible y control con mando completo. | Menús que exigen ratón, texto diminuto, ventiladores a tope. |
| **Andrés, el creador** | 17–30 años, hace niveles y los comparte en Discord. | Un editor con todas las casillas, publicación en Workshop y par calculado automáticamente. | Un editor recortado (hoy: 10 casillas y borrar, solo ratón). |
| **Nostálgico de Flash** | 30–40 años, jugó Bloxorz en el colegio. | Reconocimiento inmediato y "lo mismo pero precioso". | Que se aleje demasiado del original en los primeros minutos. |
| **Sara, la streamer** | 20–35 años, emite variedad o juegos competitivos con 50–5.000 espectadores. | Un modo que su chat entienda en 10 s, partidas cortas, poder jugar contra su chat y música sin avisos de derechos de autor. | Pantallas ilegibles en una miniatura, esperas, música que le silencia el VOD. |

Público primario para el lanzamiento: **Diego y Sara** (el gancho, los clips y las colas) y **Lucía** (las reseñas de la campaña). Público secundario: Marta (volumen de ventas en la Deck) y Andrés (cola larga del contenido, con el editor completo y Workshop en la 1.x).

---

## 5. Objetivos medibles y no-objetivos

### 5.1 Objetivos de negocio (supuestos que hay que revisar en cada hito)

Se dan tramos, no una cifra única. El tramo "base" es el plan; el "optimista" no se usa para decidir gasto.

| Métrica | Bajo (alarma) | Base | Optimista | Fuente |
|---|---|---|---|---|
| Deseados al terminar el Next Fest (jun 2027) | < 7.000 → rehacer gancho, cápsula y tráiler antes de la producción | 15.000 | 30.000 | Steamworks |
| Deseados el día del lanzamiento (mar 2028) | < 15.000 → retrasar un trimestre y reinvertir en marketing | 35.000 | 60.000 | Steamworks |
| Unidades en 12 meses | Se derivan de los deseados del lanzamiento: 10–20 % en la primera semana × 3–5 en el año (heurística) | ≈ 15.000–30.000 | ≈ 50.000+ | Steamworks |
| Reseñas positivas (90 días) | < 80 % | ≥ 90 % | ≥ 95 % | Steam |
| Tasa de reembolsos | > 12 % | ≤ 8 % | ≤ 5 % | Steamworks |
| Demo: tiempo de juego mediano | < 12 min | ≥ 25 min | ≥ 45 min | Steamworks (sin sesgo) |
| Demo → deseado (jugadores de la demo que añaden a deseados) | < 10 % | ≥ 20 % | ≥ 35 % | Steamworks |

La retención D1/D7 se mide con la telemetría voluntaria, pero **solo como tendencia entre versiones**, no como cifra absoluta: quienes aceptan la telemetría son los jugadores más comprometidos.

### 5.2 Objetivos de multijugador

| Métrica | Objetivo | Por qué |
|---|---|---|
| Espera mediana hasta empezar Avalancha | ≤ 15 s, siempre (se rellena con ecos) | Una cola larga es la reseña "juego muerto". |
| **% de partidas de Avalancha con ≥ 4 humanos** | Mes 1 ≥ 60 %; mes 6 ≥ 25 % en las franjas de evento | Es la métrica que dice si hay comunidad o solo ecos. |
| % de compradores que juegan ≥ 3 partidas de multijugador en su primera semana | ≥ 40 % | Mide si el gancho cumple lo que promete el tráiler. |
| Partidas de multijugador por jugador activo de multijugador y semana | ≥ 8 | Retención del modo. |
| Partidas con desincronización detectada entre pares | < 0,1 % | Determinismo. |
| Repeticiones de la clasificatoria rechazadas por el verificador | Se monitoriza; cada rechazo se investiga | Trampas y errores. |

Umbrales de población (deducidos en §8.8): Avalancha solo con humanos y espera ≤ 30 s ≈ **240 jugadores en el modo a la vez (≈ 1.000+ CCU totales)**; Duelo 1v1 con espera ≤ 30 s ≈ **400 CCU totales**. No se espera alcanzarlos de forma sostenida, y por eso el diseño no depende de ellos.

### 5.3 Objetivos de experiencia

- Primer nivel ganado sin leer texto: mediana ≤ 60 s.
- El 70 % de quienes empiezan el mundo 1 lo terminan.
- Ningún nivel de la campaña con más del 25 % de abandono tras 3 intentos fallidos.

### 5.4 No-objetivos (explícitamente fuera del alcance de la 1.0)

- **No** hay microtransacciones, pase de batalla, monedas premium ni cajas de botín.
- **No** se lanza en móvil ni en consolas (se evalúa después de la 1.0).
- **No** hay chat de texto ni de voz libre en partida (solo emotes predefinidos). Se reduce la moderación a cero.
- **No** hay juego cruzado fuera de Steam.
- **No** hay Avalancha de 99 jugadores. El formato es de 16.
- **No** se intenta conservar los 4.114 niveles en primer plano: la campaña se cura y el resto pasa al Archivo.
- **No** se hace multijugador en tiempo real con física: todo es determinista y por turnos de cada jugador.
- **No** se usan las mecánicas en tiempo real (plataformas móviles, cubos oscuros, losas quebradizas con temporizador) en la clasificatoria de la 1.0.
- **No** hay servidor autoritativo en vivo propio en la 1.0 (Steam P2P más un verificador de repeticiones; §8.10).
- **No** entran en la 1.0: Duelo 1v1, Workshop, espectador en vivo, torneos, mapa de mundos en 3D, pantalla dividida y migración del progreso de la versión de Godot. Todo eso va a la 1.x si los datos lo justifican.
- **No** hay ataques que modifiquen el puzle en la clasificatoria.

---

## 6. Estado actual (inventario honesto, verificado contra el código)

### 6.1 Lo que existe y funciona

| Área | Estado | Dónde |
|---|---|---|
| Lógica de movimiento y reglas de todas las casillas | Portada 1:1 de Godot | `Assets/Scripts/Game/GameController.cs` (1.379 líneas en el árbol de trabajo) |
| Tipos de casilla | N nieve, H hielo (aguanta 2), G grieta (1), F frágil, P pared, R resbaloso, D brasa (encoge), E escarcha (crece), O interruptor suave, X interruptor pesado, B/A puentes, T partidor, W portal, C pintura, K puerta de color, Y prisma, U imán, Q quebradiza, J empujador, M hoyo, I inicio; alturas (Cumbres), plataformas móviles, cubos oscuros | `Game/Tile.cs`, `Data/LevelData.cs` |
| No portado | Mini cubo (V, Z) y túneles (L). Ningún paquete los usa. | `Level.NeedsUnportedMechanics()` |
| Contenido | **45 paquetes, 4.114 niveles** (3 de tutorial con 26 niveles; 42 de juego, casi todos de 100 niveles). 11 familias: Clásico, Aventura, Puentes, Resbaloso, Deshielo, Pintura, Portales, Forja, Prismas, Cumbres, Especiales. | `Resources/Levels/*.json`, `Data/Families.cs` |
| Desbloqueo | Los paquetes base y las manías (`mania6`…`mania12`, `maestro`) están **abiertos desde el principio**. Se bloquean hasta terminar el paquete previo los "2" (`puentes2`, `resbaloso2`…), `troll`, `deshielo3`, `archipielago`, `travesia`, `mundial` e `imposible`. | `Families.Requires` |
| Puntuación | ★★★ si movimientos ≤ par; ★★ si ≤ 1,5×par; ★ si no. En los paquetes con alturas, los prismas que faltan limitan las estrellas. Rango S+/S/A/B/C según estrellas, movimientos, tiempo (objetivo = 0,45 s × par + 0,6 s × esperas + 1 s) y caídas. | `GameController.Win()`, `Hud.RankOf()` |
| Soluciones | Soluciones grabadas para **44 de 45 paquetes (4.094 de 4.114 niveles)**. **Falta `volcan` (20 niveles).** `solutions.json` incluye además un paquete `mini` (100 soluciones) que no existe en `Resources/Levels`. El ejecutor (`SolutionRunner`) corre en `FastMode`, que **se salta el temporizador de las casillas Q** y las esperas reales, así que no verifica las mecánicas con tiempo. | `Tools/solutions.json`, `Dev/SolutionRunner.cs` |
| Tienda | Cristales = estrellas + prismas − gastados. 6 metales (0–260 ❄), 5 estelas (0–220 ❄) y 5 cielos (0–200 ❄). **Las compras, los gastados y "Desbloquear todo" se guardan en `PlayerPrefs`**, no en JSON. | `Data/Shop.cs` |
| Editor | Tablero de 14×9 con 10 casillas (nieve, hielo, grieta, frágil, pared, resbaloso, brasa, escarcha, inicio, hoyo) más borrar. Hay que ganar el nivel para guardarlo. Códigos `THINICE1:` + JSON en base64. | `Data/MyLevels.cs`, `UI/EditorScreen.cs` |
| Cámara | Perspectiva con **FOV 50°** en los paquetes clásicos (antes 75°, el valor por defecto de Godot); ortográfica e isométrica en los paquetes con alturas. | `Game/GameCamera.cs` |
| Ambiente | Noche polar con aurora propia por paquete; el paquete Volcán convierte el agua en lava; nieve; cielos comprables. | `Game/Ambience.cs` |
| Audio | **1 pista de música** (`calma.ogg`) y **9 efectos** (volteo, golpe, grieta, rotura, salpicadura, interruptor, puente, prisma, estrella), generados por scripts de Python. | `Resources/Audio`, `thin-ice/herramientas/` |
| Idiomas | EN/ES, 298 cadenas, más 1.487 nombres de nivel en inglés (hay 4.114 niveles: confirmar si los nombres se repiten o si faltan traducciones). | `Resources/Texts.json` |
| Opciones | Sacudida, cámara lenta, nieve; calidad auto/alta/baja (escala de render). Se guardan en `PlayerPrefs`. | `Data/Options.cs` |
| Rendimiento | El guardado del **progreso** pasó de PlayerPrefs (~350 ms en macOS, hasta 3 veces por victoria) a JSON (`progreso.json`, escritura atómica); los niveles propios ya iban en `mis_niveles.json`. Los shaders se precalientan al arrancar y hay un detector de picos de frame. | commit `829575f`, `Data/Progress.cs` |

### 6.2 Lo que está roto, falta o no sirve para un lanzamiento comercial

| Problema | Evidencia | Prioridad |
|---|---|---|
| **La caída** (resuelto en el árbol de trabajo, falta validarlo con jugadores). | `Block.Fall()` ya no gira libre: se inclina 1 rad acelerando sobre el borde y se suelta con la velocidad y el giro que traía, cae con gravedad 46, comprueba una **malla de puntos sobre toda la superficie** del bloque (esquinas, aristas y caras) contra las casillas en pie y rebota si toca una; al tocar el agua salpica (corona de gotas, bruma y 4 ondas), se hunde 2,5 en 0,35 s y desaparece. Pendiente: cumplir los tiempos de §7.3 y pruebas en todos los tipos de casilla. | P0 (validar) |
| **De la caída al control pasaban ~3 s** (mejorado a ~2 s). | Reintentar el mismo nivel (caída, R, botón) ya no hace fundido a negro ni la ola de entrada: el tablero se rehace al instante y el bloque cae desde poco más arriba. Queda: vuelco + caída + hundimiento + 0,55 s de cartel ≈ 2 s; el objetivo de §7.3 es ~1 s. | P0 |
| **Compras y opciones en `PlayerPrefs`** | `Shop` y `Options` no usan JSON. En Windows, `PlayerPrefs` es el registro: Steam Auto-Cloud no lo sincroniza, y `Shop.Buy()` escribe en el hilo principal. | P0 antes de Steam Cloud |
| **Soluciones incompletas** | `volcan` no tiene solución grabada; `mini` sobra; las casillas Q y las esperas no se verifican en `FastMode`. | P0 para R-01 |
| **Cámara** (corregido: FOV 50° y encuadre al cambiar de modo). | Con FOV 75° los bordes se deformaban; ahora es 50°. Además, al pasar de un paquete con alturas a uno clásico la cámara quedaba a la distancia isométrica (60) y el tablero se veía diminuto: arreglado. Pendiente: los niveles grandes con alturas empiezan con parte del tablero fuera de cuadro. | P1 (§7.2) |
| **Puentes, portales y salpicaduras** (funcionaban pero no se leían; rehechos). | Puentes: las tablas se levantan como un puente levadizo, una tras otra desde el interruptor, con polvo al encajar; el interruptor se hunde y lanza un anillo. Portales: el bloque se hunde girando, una chispa viaja en arco con estela violeta y emerge girando en el otro portal. Bloque por defecto en acero oscuro para que contraste con el hielo. Verificado: 1.100/1.100 soluciones de 11 paquetes siguen ganando. | P1 (pulir) |
| **No hay deshacer.** | No existe en `GameController`. | P0 |
| **Solo teclado.** | `Update()` lee `Keyboard.current`; no hay mando; el editor exige ratón. | P0 |
| **"Desbloquear todo"** está en la tienda (herramienta de pruebas). | `Shop.AllFree()` | P0 (quitarlo de las builds de lanzamiento) |
| Las descripciones dicen "como EDGE". El código usa `IsEdge`, `EdgeMode` y comentarios "like EDGE" (`Hud.RankOf`). | `desc_cumbres`, `LevelData.IsEdge`, `Block.EdgeMode` | P0 en los textos (riesgo legal); renombrar los identificadores al extraer la Sim para que no salgan en logs, repeticiones ni herramientas de mods |
| La campaña es una lista plana de 4.114 niveles, muchos generados por lotes. | `Families.cs` | P0 (curar) |
| No hay solucionador ni generador en C#. | El par se calculó con herramientas offline de Godot. | P0 para el multijugador |
| La simulación está mezclada con corutinas y animaciones de Unity. | `MoveBlock`, `Tick` | P0 para el multijugador |
| Sin integración con Steam, sin multijugador, sin telemetría. | — | P0 |
| Una sola pista de música. | — | P1 |

---

## 7. Experiencia core (sensación de juego)

### 7.1 Movimiento

- **Duración del volteo:** 140 ms (hoy `BaseRollTime = 0.14`) con curva *ease-in-out* y un rebote de 2 frames (escala 1,00→0,97→1,00 en el eje del impacto) al aterrizar. Los prismas ya aceleran el bloque: se mantiene, con un mínimo de 100 ms.
- **Búfer de entrada:** ya existe (150 ms tras el volteo). Se conserva y se amplía a **una cola de 2 movimientos**, para que un jugador rápido encadene 3 pulsaciones sin perder ninguna.
- **Repetición al mantener:** 280 ms hoy; se puede ajustar entre 150 y 400 ms en Accesibilidad.
- **Choque contra una pared:** amago de 40 ms hacia la pared, sonido `golpe` y vibración suave en el mando (20 ms al 30 %).

### 7.2 Cámara

- **Cambio respecto al código actual:** en los modos de cuadrícula se pasa de una perspectiva con FOV 75° a una **perspectiva con FOV estrecho (25–35°) y cámara más alejada**, casi ortográfica: los bordes no se deforman y las alturas se siguen leyendo. Se mantiene la isométrica ortográfica que sigue al cubo en los paquetes con alturas (ya existe). El valor final se elige en el vertical slice con la prueba de legibilidad del pilar 2.
- Encuadre automático: el tablero ocupa entre el 70 y el 85 % del alto útil y deja libre el HUD. Cero recortes en 16:10 (Deck) y 21:9.
- Sacudida máxima de 0,05 unidades y siempre opcional (la opción "sacudida" ya existe).

### 7.3 Secuencia de caída (especificación)

La caída es el momento más visto del juego (GIFs, tráiler, streams). Tiene que ser **espectacular, físicamente creíble, sin atravesar nada y breve**.

| Fase | Tiempo | Qué pasa |
|---|---|---|
| 0. Pérdida de apoyo | 0 ms | La simulación emite `Fall{causa, celdas, pivote}`. 2 frames de *hitstop* (el bloque se congela). Sonido de crujido si se rompió hielo. |
| 1. Vuelco | 0–180 ms | Rotación sobre la arista **superior** del último apoyo, acelerando (*ease-in*). La rotación se limita para que la caja envolvente del bloque nunca entre en una celda con casilla sólida; si la siguiente celda está ocupada, el vuelco se convierte en un deslizamiento hacia fuera de 0,5 celdas. |
| 2. Despegue | 180–300 ms | Traslación hacia fuera del tablero hasta que el punto más alto del bloque baja del plano inferior de las casillas (−0,3). **Antes de eso, sin giro libre.** Si se rompió la casilla de debajo, sus trozos caen con el bloque. |
| 3. Caída libre | 300–650 ms | Gravedad de 18 u/s², giro libre amortiguado; la cámara se inclina un 3 % hacia el punto de impacto. La primera vez en una sesión puede activarse la cámara lenta (opción existente) con una duración máxima de 250 ms. |
| 4. Impacto | ~650 ms | Salpicadura en capas: anillo de espuma, corona de gotas, niebla y una marca de onda en el shader del agua. En lava: chorro de lava, ascuas y humo. Sonido en capas: zumbido de aire → salpicadura → burbujeo. |
| 5. Reinicio en el sitio | 650–950 ms | **Sin fundido a negro.** Las casillas rotas se recomponen en una ola inversa (200 ms) y el bloque cae desde arriba sobre el inicio (150 ms, rebote suave). |
| 6. Control | ≤ 1.000 ms | Se acepta entrada. Cualquier dirección o R pulsada desde los 150 ms **salta** directamente a la fase 6. |

Criterios: 0 fotogramas con intersección de mallas, medida como **caja orientada del bloque contra la caja de cada casilla sólida** (no basta con las 8 esquinas, que es lo que hace hoy `Block.Hits`), en una prueba automática sobre los 4.114 niveles que provoca una caída en cada borde accesible; p95 entre la caída y el control ≤ 1,0 s; ≤ 0,4 s si se salta.

### 7.4 Reiniciar, deshacer y victoria

- **R (Y en el mando): reinicio en el sitio** en ≤ 300 ms, sin fundido. Mantener R 400 ms reinicia también el reloj del récord.
- **Z / Retroceso (B en el mando): deshacer ilimitado** dentro del intento, con una animación inversa de 80 ms. Deshacer después de una caída vuelve al estado anterior al movimiento fatal.
  - Regla de puntuación: las estrellas se calculan sobre el camino final (los movimientos deshechos se restan). Usar deshacer **limita el rango a S** (S+ exige una partida limpia, sin deshacer ni caídas). Así se respeta al jugador casual sin abaratar el rango máximo.
- **Victoria:** el bloque se hunde en el hoyo (600 ms, ya existe), las estrellas aparecen en 0,35 s cada una y **se pueden saltar con cualquier pulsación desde los 300 ms**. "Siguiente" queda seleccionado: Entrar/A carga el siguiente nivel en ≤ 500 ms con una transición de cámara, no con fundido a negro.

### 7.5 Legibilidad de cada casilla (doble codificación obligatoria: color + forma)

| Casilla | Forma o lectura principal | Pista secundaria (modo daltónico) | Sonido |
|---|---|---|---|
| Nieve (N) | Mate, blanca, textura de nieve | — | Volteo sordo |
| Hielo (H) | Translúcido azul, **2 puntos** grabados que se apagan | Puntos | Tintineo con el primer golpe |
| Grieta (G) | **1 punto**, grietas visibles | Punto y líneas | Crujido de aviso |
| Frágil (F) | Rayado diagonal con un icono de "no parar" | Rayado | Chirrido si se para encima |
| Pared (P) | Columna alta oscura | Altura | Golpe |
| Resbaloso (R) | Brillo especular con chevrones de velocidad | Chevrones | Siseo continuo al deslizar |
| Brasa (D) / Escarcha (E) | Brillo rojo con "−" / cristales cian con "+" | Glifo − / + | Chisporroteo / cristalización |
| Interruptor suave (O) / pesado (X) | Glifo ○ / ✕ en relieve | Glifo | Clic / golpe pesado |
| Puentes (B/A) | Cristal con aristas encendidas / losa sólida | Aristas discontinuas | Deslizamiento mecánico |
| Partidor (T) | Glifo de separación | Glifo | Corte metálico |
| Portal (W) | Remolino; **las parejas se identifican con un símbolo** (◆ ▲ ●), no solo con el color | Símbolo | Absorción → emisión |
| Pintura (C) / Puerta (K) | Color + símbolo (círculo, triángulo, cuadrado) | Símbolo | Salpicón / puerta |
| Prisma (Y) | Cubo de luz flotante | Brillo pulsante | Notas ascendentes (ya existe) |
| Imán (U) | Morado a rayas con glifo de imán | Rayas | Zumbido |
| Quebradiza (Q) | Anillo de cuenta atrás | Anillo | Tictac |
| Empujador (J) | Flecha en relieve | Flecha | Muelle |
| Hoyo (M) | Borde brillante; si pide un tamaño, el número | Número | Campana al entrar |

Regla: **ningún estado del juego se comunica solo con el color**.

### 7.6 Requisitos de sensación que faltaban

| Área | Requisito | Cómo se verifica |
|---|---|---|
| **Controles relativos a la pantalla** | "Arriba" siempre mueve el bloque hacia el borde del tablero más alejado en pantalla. En el stick, la dirección se cuantiza en 4 sectores de 90° alineados con los ejes del tablero **tal como se ven en pantalla**, no con los del mundo. Zona muerta del 25 % e histéresis de 10° para que no salten las diagonales. En la isometría hay dos esquemas: "rotado 45°" (por defecto) y "en diagonal", más una opción para invertirlos. La cruceta tiene prioridad sobre el stick. | 10 testers con mando: ≤ 2 % de movimientos en una dirección no deseada en los niveles 1–10 (telemetría de deshacer inmediato < 300 ms). |
| **Latencia de audio** | Búfer DSP en "mejor latencia". El sonido del volteo sale en el mismo frame que empieza la animación. | Pulsación → sonido ≤ 50 ms, medido con grabación a 240 fps y micrófono. |
| **Sin tirones del recolector** | **0 B asignados por frame** en partida (en estado estable). Pools para partículas, proyectiles y eventos de la Sim. | Prueba automática con el Profiler: 0 asignaciones del recolector en 2 min de partida grabada. |
| **Ritmo de frames** | VSync activado; en la Deck, 60 Hz o 40 Hz con un ritmo de frames estable (sin alternar entre 16 y 33 ms). | Captura con la superposición de rendimiento de la Deck. |
| **Precarga** | El siguiente nivel (y su tablero) se construye durante la animación de victoria. | Victoria → siguiente nivel jugable ≤ 500 ms. |
| **Aterrizaje por superficie** | Cada tipo de casilla tiene su sonido y su micro-reacción al aterrizar (el hielo vibra 1 frame, la nieve suelta polvo, el resbaloso deja una estela). | Lista de comprobación visual por casilla (R-04). |
| **Ataque enviado** | Al resolver, el proyectil de escarcha sale en ≤ 100 ms con un sonido propio y vuela 400–600 ms hasta el icono del objetivo. | Captura de vídeo. |
| **Ataque recibido** | Aviso de 3 s con un medidor que **se llena** (no parpadea), sonido grave inconfundible y vibración de 60 ms. Al impactar, las capas de la banquisa se rompen con un crujido y salen trozos en pantalla. | Prueba de espectador del pilar 2. |
| **KO y final de partida** | KO propio: 300 ms de cámara lenta (desactivable) y la placa partiéndose. KO que provocas: insignia que vuela a tu perfil. Cuenta atrás 3-2-1 de 2,4 s al empezar. Resultados → "Otra" en 1 pulsación. | Prueba de flujo de R-08. |

---

## 8. Modos multijugador

### 8.1 Principios

1. **Funciona con 1 CCU.** Ningún modo de la 1.0 exige que haya otros humanos conectados para empezar en ≤ 15 s. Los humanos mejoran la partida; su ausencia no la impide (§8.8).
2. **Determinismo:** todos los participantes de una partida reciben la misma semilla y la misma secuencia base de niveles. Cada cliente simula **todos** los tableros a partir de los movimientos que recibe.
3. **Sin latencia percibida:** cada jugador juega su tablero en local. La red solo transporta movimientos. Como nadie toca el tablero de otro, una latencia de 150–250 ms no se nota.
4. **Integridad sin servidor en vivo:** los pares rechazan los movimientos ilegales al simularlos, y un verificador sin estado vuelve a simular cada repetición de la clasificatoria y de las tablas antes de escribir un resultado (§8.10).
5. **Los ataques nunca modifican el puzle en la clasificatoria.** Presionan el tiempo y la supervivencia, no la lógica del nivel. Así el par y la solución verificada siguen siendo válidos.
6. **Solo mecánicas por turnos** en la clasificatoria: N, H, G, F, P, R, D, E, O, X, B/A, T, W, C/K, Y. Las plataformas, los cubos oscuros y las quebradizas quedan para los modos casuales cuando tengan ticks discretos.

### 8.2 Avalancha (battle royale de 16)

**Bucle en una frase:** resuelves microniveles lo más rápido posible; cada uno lanza escarcha contra un rival; la escarcha que recibes rompe la placa de hielo sobre la que flota tu tablero; cuando se rompe la última capa, te hundes. Gana el último en pie.

**Microniveles (el ritmo).** Los niveles de la Avalancha **no** son los de la campaña. Son microniveles generados y verificados (§8.9) de 5×5 a 8×8, con par de 5 a 14 y una resolución mediana objetivo de **10–25 s** para un jugador medio. Así hay un evento (resolver → ataque) cada 10–25 s, que es el ritmo que exige un battle royale. La dificultad sube con el minuto de partida (minutos 0–2: par 5–8; 2–4: par 7–11; 4+: par 9–14 y aparecen mecánicas de la familia del día). Todos reciben la misma secuencia; cada uno avanza a su ritmo.

**La banquisa (vida).** Cada tablero flota sobre una placa con **10 capas**, visibles como una barra vertical y como grietas en el borde del tablero.
- La escarcha que te llega se avisa durante **3 s** en un medidor que se llena. Si en esos 3 s resuelves un nivel, tu escarcha **cancela** primero la pendiente (*offset*) y solo el resto sale hacia tu objetivo.
- Al acabar el aviso, **cada ❄ no cancelada rompe una capa** al instante, aunque estés a mitad de un nivel. El nivel no cambia: lo que cambia es tu margen.
- **Caerte al agua cuesta 1 capa** y te reinicia el nivel en el sitio (≤ 1 s). El error propio también castiga.
- **Con 0 capas** la placa se parte y se hunde con tu bloque: KO. Esa secuencia es el GIF del tráiler.
- **Peligro:** con ≤ 3 capas, el borde del tablero brilla en rojo y entra una capa de música; los rivales lo ven en tu icono (mecánica de "KO" de Tetris 99).

**Escarcha enviada por nivel resuelto:**

| Fuente | ❄ |
|---|---|
| Base | 2 |
| Resuelto **en el par** | +1 |
| Resuelto por debajo del tiempo objetivo del nivel (calculado por el generador con datos de telemetría) | +1 |
| Combo: niveles seguidos sin caída ni reinicio | +1 por eslabón desde el 3.º (máx. +3) |
| Insignias (por KOs; el KO se atribuye a quien hizo daño en los últimos 10 s) | ×1,25 / ×1,5 / ×1,75 / ×2 |

**Marea (para que la partida acabe):** desde el minuto 2, todos pierden 1 capa cada 20 s; el intervalo baja 2 s por minuto hasta un mínimo de 8 s. Duración objetivo: **5–7 minutos**. Valores iniciales, que se ajustan con bots y en el Playtest.

**Objetivo del ataque** (se cambia con el stick derecho o con Q/E): Aleatorio, Atacantes (quien te ataca), KO (quien tiene menos capas) e Insignias (quien tiene más).

**Deshacer** está permitido (es un puzle), pero rompe el combo de ese nivel.

**Variante casual "Caos"** (nunca en la clasificatoria): parte de la escarcha recibida se convierte en grietas inyectadas en tu siguiente nivel o en niveles basura en la cola. El solucionador verifica que siga siendo resoluble. Es más caótica y menos justa, y se etiqueta así.

**Interfaz (pensada para una miniatura de Twitch):**
- Tu tablero en el centro, ocupando ≥ 55 % del ancho.
- Tu banquisa: barra vertical de 10 capas a la izquierda, con el medidor de escarcha entrante encima.
- **15 rivales como iconos** (avatar, nombre corto, barra de capas, insignias y "eco" si lo es), en dos columnas. **Nada de mini-tableros 3D**: no se leen.
- Una línea animada muestra quién te ataca y a quién atacas.
- Contador grande "Quedan 7" arriba. La tabla en vivo se abre con Tab o Select.

**Prueba de diversión obligatoria antes de la red (puerta de la fase 1):** prototipo local contra 15 bots. 10 testers externos juegan 5 partidas cada uno. Se sigue adelante si: ≥ 60 % pide "otra" sin que se lo sugieran; duración mediana de 5–7 min; los testers explican el KO con sus palabras después de 1 partida. Si no se cumple, se itera 3 semanas y se repite. Si vuelve a fallar, la Avalancha pasa a ser un modo secundario y el gancho pasa a la Carrera.

**Prototipo local (hecho, 12 dic 2026).** Menú principal → "Avalancha · 16 jugadores". Código: `Game/Avalanche.cs` (simulación pura, sin Unity en la lógica), `Game/GameController.Avalanche.cs` (integración con el tablero) y `UI/AvalancheHud.cs`. Valores ajustados con 200 partidas simuladas:

| Parámetro | Valor | Nota |
|---|---|---|
| Capas de la placa | 10 | Aviso de 4 s antes de que llegue la escarcha; se cancela resolviendo. |
| Escarcha enviada | +1 en par, +1 rápido (≤ 2 + 1,1·par s), +1 desde la 4.ª resolución seguida | × (1 + 0,25·insignias, máx. 4) |
| Resolución limpia | **repara 1 capa** | Añadido: sin esto las partidas duraban < 2 min. Caer, reiniciar o deshacer rompe la cadena. |
| Caer | −1 capa | El reintento sigue siendo de 1 s. |
| Marea | desde 150 s, cada 20 s → mínimo 8 s | −1 capa a todos; cierra la partida. |
| KO | +1 insignia (+ la mitad de las del hundido) | Modos de objetivo Q/E: aleatorio, atacantes, KO, insignias. |
| Microniveles | 461 de los packs (≤ 10×8, par 4–14, sin mecánicas en tiempo real ni textos) | Bandas de par por minuto: 4–8, 6–11, 8–14. Se sustituyen por generados (§8.9). |

Resultado simulado: duración mediana **5,4 min** (p10 4,7; p90 6,1), primer KO a los ~45 s, un jugador medio queda ~7.º. Falta: la prueba con 10 testers externos y medir el % de "otra".

### 8.3 Ecos y bots

- **Ecos:** bots que imitan a un jugador humano concreto. Se construyen con sus repeticiones: tiempo de resolución por banda de dificultad (distribución log-normal ajustada a sus datos), tasa de caídas, uso de deshacer y preferencia de objetivo. Se muestran como "eco de \<nombre\>", con su avatar. El jugador original recibe una notificación ("tu eco quedó 2.º en 14 partidas hoy"), que es un motivo para volver.
- **Bots genéricos:** para cuando todavía no hay repeticiones (antes de la demo). Usan el solucionador con tiempos humanos y fallos según su nivel.
- **Todo es determinista a partir de la semilla de la partida:** todos los clientes y el verificador simulan los mismos ecos con el mismo resultado.
- **Etiquetado siempre visible.** Nunca se hace pasar un eco por un humano.
- La demo permanente es la **fuente de ecos** antes del lanzamiento: cada partida de la demo deja repeticiones.

### 8.4 Carrera (de 2 a 8 o contra fantasmas)

- Todos reciben **la misma lista de N niveles** (5, 10 o 20; 10 por defecto). Gana el primero en terminar la lista.
- Sin ataques. Las caídas cuestan tiempo (reinicio ≤ 1 s).
- Variantes: **Par estricto** (un nivel solo cuenta si se resuelve en el par), **Sin caídas** (si caes, vuelves al nivel 1 de la lista) y **Mixta** (un nivel de cada familia).
- Desempate: tiempo total y luego movimientos totales.
- **Fantasmas:** la silueta translúcida del líder en ese mismo nivel (se puede desactivar). Si no hay humanos en 15 s, la Carrera se juega **contra los fantasmas** de las mejores repeticiones de esa lista.

### 8.5 Desafíos diario y semanal (asíncronos)

- **Diario de Avalancha:** misma semilla y mismos 15 ecos para todo el mundo durante 24 h (UTC). Tabla global por posición final y luego por tiempo de supervivencia. Un intento que puntúa al día; los demás, de práctica.
- **Diario de puzle:** un nivel de campaña generado, con tabla de movimientos y tiempo. El **semanal** es más grande.
- Todos los resultados pasan por el verificador antes de entrar en la tabla.

### 8.6 Clasificatoria

- **Un solo sistema de rating: OpenSkill (Weng-Lin)**, que sirve para partidas de varios jugadores (y para el Duelo si llega en la 1.x). No se usa TrueSkill por posibles problemas de licencia (ver Preguntas abiertas). Glicko-2 sale del alcance.
- **Avalancha clasificatoria** solo en la versión completa. Hacen falta al menos **4 humanos** para que la partida puntúe; si hay menos al empezar, se juega como casual y **se avisa antes de la cuenta atrás**. El rating se calcula solo con la posición relativa entre humanos.
- Divisiones visibles (Escarcha, Nieve, Hielo, Glaciar, Aurora y Polar = top 100) por percentil, con 10 partidas de calibración.
- Sin temporadas en la 1.0; un reinicio suave se evalúa a los 6 meses.
- Abandonar = última posición, más un bloqueo de cola de 5/15/60 min si se repite en 24 h.
- **Ventanas clasificatorias** en dos franjas diarias (20:00–23:00 CET y 20:00–23:00 ET) para concentrar humanos; fuera de ellas, la clasificatoria sigue abierta, pero con más ecos.

### 8.7 Duelo 1v1 (1.x, condicionado)

Avalancha reducida para dos, al mejor de 3. **No entra en la 1.0.** Se activa si el CCU medio de multijugador supera ~400 durante 4 semanas seguidas (umbral deducido en §8.8). Hasta entonces, el 1v1 existe solo en salas privadas.

### 8.8 Población, colas y viabilidad (cuentas)

**Avalancha solo con humanos.** Llenar 16 plazas en ≤ 30 s exige una llegada a la cola de λ ≥ 32 jugadores/min. Con partidas de 7 min, por la ley de Little hay 32 × 7 ≈ 224 jugadores en partida más unos 10–16 en cola: **≈ 240 a la vez en el modo**. Si un 25 % del CCU total está en Avalancha en cada momento, hacen falta **≈ 950 CCU totales**, y entre 1.500 y 2.500 si se divide por bandas de rating y regiones. (La v0.1 decía 150: suponía 16 llegadas por minuto, es decir, salas de 60 s, y no contaba a los jugadores que están fuera del modo.)

**Duelo 1v1.** Espera ≤ 30 s, partidas de ~5 min y unas 5 bandas de rating efectivas: hacen falta ≥ 4 llegadas/min por banda, unos 20 jugadores por banda y **≈ 100 en el modo, ≈ 400 CCU totales**.

**Expectativa (heurística):** un puzle indie con 30.000–60.000 deseados puede tener un pico de unos cientos a algo más de mil CCU en la semana del lanzamiento, con una caída del 70–90 % en tres meses. **Conclusión: el diseño no puede depender de estos umbrales.**

**Política de cola:**
- **Avalancha:** se espera a humanos hasta **15 s** (10 s si ya hay ≥ 8). Después se rellena con ecos de un rating parecido y empieza. Se muestra "Humanos: 6/16" antes de la cuenta atrás.
- **Carrera:** se espera a humanos hasta 15 s; después, fantasmas.
- **Eventos a hora fija:** "Avalancha de las 20:00" diaria por región, anunciada en el menú y en Discord.
- **Salas de creador:** un streamer abre una sala de 16 con código o lista de amigos; su chat entra con la demo gratuita.
- Matchmaking global con el relay de Steam. El partido tolera 250 ms de RTT porque nadie toca el tablero de otro.

### 8.9 Generación de niveles para el multijugador

- **Generador procedural en C#** sobre la biblioteca de simulación: tableros aleatorios con restricciones por familia → **solucionador BFS** sobre el estado completo (posición, orientación, tamaño, golpes por casilla, estado de puentes y pintura, prismas, bloque partido) → se descartan los que no tienen solución o tienen un par fuera de rango. Los microniveles (≤ 8×8, par ≤ 14) tienen espacios de estados pequeños, así que el BFS basta.
- **Métrica de dificultad** por nivel: par, tamaño del espacio de estados alcanzable, proporción de estados sin salida ("trampas") y variedad de casillas, combinadas en un índice de 0 a 100 y **calibradas con el tiempo mediano real** medido en la demo.
- **Pools incluidos en el cliente:** unos 20.000 microniveles por banda de dificultad, generados offline y con un hash. En red solo se envía `(pool, índice)`. Los pools nuevos llegan con parches normales; no hay descargas firmadas en la 1.0.
- Todos reciben la misma secuencia: `secuencia = PCG32(semilla de la partida)` sobre el pool.

### 8.10 Red y antitrampas

**Arquitectura de la 1.0 (sin servidor de partida propio):**
- **Lobbies de Steam** para emparejar, invitar y unirse, y **Steam Networking Sockets con relay** (no expone IPs, atraviesa NAT, sin coste).
- **Cada cliente simula los 16 tableros** con la DLL determinista a partir de los movimientos `Move{jugador, nivel, n.º, dirección, t}` que recibe. Un movimiento ilegal lo rechazan todos.
- **El anfitrión del lobby solo ordena los eventos:** pone un número de secuencia a los movimientos para resolver empates de ataques simultáneos (desempate determinista por marca de tiempo y luego por ID). Si el anfitrión se va, se migra al siguiente par con la menor latencia media.
- **Hash de estado cada 10 s** entre pares. Si alguien no coincide, se resincroniza a partir de la lista de movimientos del anfitrión y se registra `mp_desync`.
- **Verificador sin estado** (contenedor .NET pequeño con la misma DLL y una base de datos gestionada): recibe las repeticiones de la clasificatoria y de las tablas, las vuelve a simular y solo entonces escribe el rating o la puntuación. El rating se confirma al terminar la partida.

**Antitrampas:**
1. Simulación cruzada entre pares más una nueva simulación en el verificador: es imposible "ganar" un nivel sin resolverlo.
2. Intervalo mínimo entre movimientos = duración del volteo menos 10 ms.
3. El nivel siguiente se deriva de la semilla, pero el cliente oficial no lo construye hasta empezarlo. Un cliente modificado podría verlo antes; eso se mitiga con el punto 4 y con niveles de 10–25 s, donde ver uno por adelantado da poca ventaja.
4. Detección estadística de solucionadores externos: tiempo hasta el primer movimiento frente a la dificultad, varianza entre movimientos y tasa de soluciones en par en niveles difíciles. Las cuentas marcadas van a revisión manual con repeticiones; no hay baneo automático en la 1.0.
5. La clasificatoria exige la versión completa (más caro hacer cuentas secundarias) y un ticket de sesión de Steam (`GetAuthTicketForWebApi`) validado por el verificador.
6. **Plan B:** si las trampas con el orden de eventos del anfitrión son un problema real en el Playtest, el mismo verificador pasa a hacer de anfitrión autoritativo en las partidas clasificatorias (misma DLL; cambia el transporte, no las reglas).

### 8.11 Salas privadas, repeticiones y espectadores

- **Salas privadas:** se invita a amigos de Steam o con un código de 6 caracteres. Reglas editables: capas, marea, familias, N niveles, ecos sí/no y 1v1. Pueden usar los niveles del editor (por código) en la Carrera.
- **Repetición = semilla + versión de reglas + lista de movimientos con marcas de tiempo** (2–10 KB por jugador y partida). Se guardan las 50 últimas propias. **Exportar el último KO o la última victoria como clip de 10 s (MP4 o GIF)** es P0: es marketing gratuito.
- **Espectador en vivo y repeticiones del top:** 1.x.

---

## 9. Contenido

### 9.1 Estructura de la campaña

- **12 mundos**, uno por familia más un final: 1. Lago (clásico básico), 2. Hielo fino (hielo y grietas), 3. Puentes, 4. Resbaloso, 5. Forja, 6. Pintura, 7. Portales, 8. Deshielo, 9. Prismas, 10. Cumbres, 11. Aventura (cubo, imanes, cubo oscuro y volcán), 12. Polar (todo mezclado).
- **Entre 15 y 20 niveles por mundo, unos 200 en total al lanzamiento** (no 300: la curación es trabajo de diseño con pruebas de juego, no un filtro). Ampliable a 300 en actualizaciones gratuitas.
- **Proceso de curación (sustituye al "índice de elegancia" sin definir):**
  1. **Filtro automático** con la Sim: par entre 6 y 40; espacio de estados alcanzable ≥ 200; ≥ 1 "trampa" (estado sin salida) a menos de 5 movimientos del inicio; sin duplicados por simetría o rotación; y descarte de cualquier nivel con la misma disposición que un nivel de Bloxorz o de EDGE (auditoría del §21.5).
  2. **Muestreo manual:** el dueño juega los ~600 candidatos que pasan el filtro y los puntúa de 1 a 5 por "idea clara". Pasan los de 4 y 5.
  3. **Prueba con 5 testers por mundo:** se miden el tiempo y el abandono, y se ordenan en la sierra del §9.3.
  4. Los niveles que presentan cada mecánica se **hacen a mano**.
- Para abrir un mundo hacen falta estrellas (por ejemplo, 30 ★ de los mundos anteriores), así que no hace falta resolver todos los niveles. Siempre hay **al menos 3 niveles abiertos** a la vez para no bloquear.
- **Archivo "Clásicos":** los paquetes actuales (Manía 6×6…12×12, Maestro, Mundial, Imposible, etc.) se abren al terminar el mundo correspondiente. Dan estrellas y cristales pero no cuentan para la historia. En la tienda se presentan como "un archivo de miles de niveles clásicos", nunca como cifra principal: "4.114 niveles" suena a relleno para el público de puzles exigente.
- **Diario y Semanal:** ver §8.5.
- **Infinito/Zen** (1.x): niveles generados sin fin con dificultad adaptativa (sube si resuelves en par y baja si caes 3 veces).

### 9.2 Incorporación (tutorial)

- Se eliminan los menús "Tutorial" separados. Los 26 niveles de tutorial se integran en los mundos 1, 10 y 11.
- Patrón por mecánica: **enseñar → comprobar → giro**, en 3–5 niveles. La primera aparición se presenta con un nivel donde la mecánica es inevitable y sin texto; como mucho, un icono animado.
- Sin muros de texto: como máximo 8 palabras en pantalla, y solo la primera vez.
- Pista opcional tras 3 caídas en el mismo nivel: se ilumina el primer movimiento de la solución (cuesta 5 ❄ y anula el rango S+).

### 9.3 Curva de dificultad

- Dentro de un mundo hay una **sierra**: dificultad creciente con un nivel de descanso cada 5.
- Objetivos por posición dentro del mundo (calibrados con telemetría): niveles 1–5 con ≥ 85 % de éxito en el primer intento; niveles finales con un tiempo mediano de 3–8 min.
- Cualquier nivel con más del 25 % de abandono tras 3 fallos o más de 15 min de mediana en los mundos 1–4 se marca para rediseño.

---

## 10. Metajuego y progresión

### 10.1 Economía (se conserva el sistema actual y se amplía)

- **Cristales (❄)** = estrellas + prismas + bonos del multijugador (1 ❄ por partida, 3 por victoria o top 3, como máximo 30 por día) + diario (5 ❄). **Toda la economía se guarda en JSON** (hoy `Shop` usa `PlayerPrefs`; ver R-12).
- **Catálogo de la 1.0:** de 16 cosméticos se pasa a unos **40** (no 60: cada uno cuesta arte y VFX). Metales (10), estelas (8), cielos/auroras (8), **efectos de KO: cómo se rompe tu banquisa** (6), **efectos de caída/salpicadura** (4) y títulos de perfil (4+). Todos se lucen en el multijugador, en tu icono y en tu KO: ahí está su valor social.
- **La demo** tiene 3 metales y 2 estelas para probar la tienda. El resto es de la versión completa.
- **Cosméticos de prestigio** que no se compran: el metal "Polar" por estar en el top 100 de la Avalancha clasificatoria, la aurora "Imposible" por terminar el paquete Imposible y el título "S+" por 100 rangos S+.

### 10.2 Decisión de monetización: premium, sin DLC cosmético

**Decisión:** **12,99 USD** con todo el contenido incluido, **más una demo gratuita permanente** y **sin DLC cosmético de pago en la 1.0**. Después del lanzamiento: **banda sonora (4,99 USD)** y, si la retención lo justifica, **expansiones de niveles (4,99 USD)**, cuyos niveles siempre se pueden jugar en salas privadas con quien los tenga.

| | Demo gratuita (permanente) | Versión completa (12,99 USD) |
|---|---|---|
| Campaña | Mundo 1 (≈ 15 niveles) | 12 mundos (≈ 200) + Archivo |
| Avalancha | Casual con humanos y ecos | Casual + **clasificatoria** + Caos |
| Carrera | Sí | Sí, con todas las variantes |
| Diario / Semanal | Jugar sin tabla | Con tabla global |
| Editor | No | Sí (códigos para compartir) |
| Cosméticos | 3 metales, 2 estelas | Catálogo completo |
| Salas privadas | Unirse | Crear y unirse |

**Justificación:**
1. El multijugador necesita población (§8.8). Un muro de pago delante del modo que más población necesita es la forma más rápida de matarlo. La demo llena las colas y produce los ecos antes del lanzamiento.
2. Lo que se paga es claro y distinto: la campaña completa, la clasificatoria, el editor y la tabla del diario.
3. El público de puzles castiga en las reseñas cualquier sensación de monetización agresiva, y las reseñas son el principal canal de venta (§3.3).
4. El valor de los cosméticos en el multijugador viene de que **se ganan**. Venderlos lo diluye.
5. Sin servidor de partidas propio (§8.10), el coste fijo es de decenas de dólares al mes, no de cientos: el precio no tiene que "pagar servidores".
6. Se revisa a los 6 meses: si el multijugador crece y lo justifica, se considera un "paquete de apoyo" cosmético, siempre visible y sin efecto en el juego.

---

## 11. Rediseño de UX/UI

El dueño permite romper la interfaz actual. Propuesta:

### 11.1 Flujos (con límites medibles)

```
Arranque (≤5 s) → Título ("pulsa cualquier botón")
  → Inicio: [Continuar] [Campaña] [Multijugador] [Crear]   ·   Perfil · Tienda · Opciones
      Continuar → último nivel jugado (1 pulsación desde el título)
      Campaña → mapa de mundos → nivel (≤ 3 pulsaciones)
      Multijugador → [Avalancha] [Carrera] [Diario] [Sala privada]   (Duelo y Repeticiones del top: 1.x)
      Crear → Mis niveles / Editor   (Workshop: 1.x)
```

- **Del arranque a jugar: ≤ 2 pulsaciones** con "Continuar".
- **De la victoria al siguiente nivel: 1 pulsación.**
- **De la derrota en multijugador a la siguiente partida: 1 pulsación** ("Jugar otra vez" ya pone en cola).
- **Todo navegable con mando y con teclado.** El ratón es opcional salvo en el editor (que también se puede usar con mando).
- **1.0:** selector de mundos en 2D, limpio y navegable con mando (una tarjeta por mundo y una rejilla de 15–20 niveles). **1.x:** mapa de mundos en 3D (islas de hielo sobre el lago, con los niveles como losas que se recorren con el propio bloque).
- **"Jugar Avalancha" está a 2 pulsaciones del título** y es el botón más grande del menú de multijugador.

### 11.2 HUD de partida

- En solitario: movimientos/par (arriba a la izquierda), prismas (solo si hay), reloj (solo si hay límite) y nada más. Los avisos contextuales actuales (`hud.Help`) pasan a iconos sobre la casilla correspondiente.
- En multijugador: lo descrito en §8.2. El tablero propio ocupa ≥ 55 % del ancho.

### 11.3 Accesibilidad (requisitos)

| Función | Detalle |
|---|---|
| Paletas para daltonismo | Deuteranopía, protanopía y tritanopía, más una opción de "símbolos siempre visibles". Se valida con simulación (por ejemplo, Coblis) y con al menos 3 testers daltónicos. |
| Reasignación total | Todas las acciones, en teclado y en mando, con perfiles guardados en la nube. |
| Movimiento reducido | Desactiva la sacudida, la cámara lenta, la ola de entrada, los destellos y el balanceo de la cámara. Las salpicaduras se reducen al 30 % de las partículas. |
| Texto | 100/125/150 %; tamaño mínimo de 18 px a 1280×800 (Deck). |
| Contraste | Contorno de alto contraste en las casillas y fondo atenuado. |
| Tiempos | Repetición al mantener de 150 a 400 ms; en solitario, opción de ignorar los límites de tiempo (desactiva el rango S/S+ en esos niveles). |
| Fotosensibilidad | Ningún destello de más de 3 Hz; el aviso de escarcha entrante no parpadea, se llena. |
| Una mano | Esquema opcional con todas las acciones en el lado izquierdo del mando o del teclado. |

---

## 12. Arte, VFX y audio

### 12.1 Dirección de arte

Se conserva la identidad actual (noche polar, aurora y bloque de acero) y se eleva la calidad:

- **Hielo:** translucidez con refracción en pantalla (opaque texture de URP), grietas en el shader según los golpes restantes y biselado (ya existe `Bevel.cs`).
- **Agua:** reflejo planar de baja resolución o SSR barato, espuma en los bordes del tablero, ondas al impacto y cáusticas falsas bajo las losas de hielo.
- **Iluminación:** tonemapping neutro (ya aplicado), bloom controlado y AO en pantalla solo en calidad Alta.
- **Aurora:** cortinas volumétricas falsas (capas de ruido) con movimiento lento, una paleta por mundo y variantes en la tienda.

### 12.2 VFX

- Se reemplaza el sistema de partículas por CPU portado (`Particles.cs`) por **Shuriken (Particle System) de Unity** con GPU instancing. Es compatible con la Deck y con Metal, y es fácil de afinar. VFX Graph solo si el perfilado lo justifica.
- Inventario mínimo: salpicadura de agua y de lava (4 capas cada una), rotura de hielo (trozos que se hunden), apertura y cierre de puentes (cristal que se ensambla), portal (entrada/salida con distorsión), pintura, brasa y escarcha (cambio de tamaño con destello), recogida de prisma, victoria (columna de luz en el hoyo), y en multijugador: proyectil de escarcha que viaja hacia el icono del objetivo, impacto en la banquisa (capas que se rompen) y KO (la placa se parte y se hunde con el bloque).

### 12.3 Audio

- Hoy hay 1 pista y 9 efectos procedurales: **insuficiente para un lanzamiento comercial**.
- **Música:** 8 pistas por contrato para la 1.0 (menú, 6 temas compartidos entre mundos, resultados) y una **pista adaptativa para la Avalancha** en 4 capas que se suman según las capas de banquisa que te quedan y los jugadores vivos. Se amplía a una pista por mundo en la 1.x.
- **Licencia apta para streams (P0):** el contrato del compositor permite emitir y monetizar vídeos y streams sin reclamaciones, y la música no se registra en sistemas de identificación de contenido. Hay además una opción "Modo streamer" que oculta códigos de sala y nombres.
- **Efectos:** unos 80, con 3–5 variaciones cada uno y aleatorización de tono (ya se usa). Audio con el sistema nativo de Unity y mezcladores; **FMOD solo si la pista adaptativa lo exige** (verificar su licencia indie actual).
- Mezcla: los efectos de las acciones propias siempre por encima de la música; en multijugador, los ataques entrantes tienen un sonido inconfundible.

---

## 13. Requisitos técnicos y rendimiento

### 13.1 Arquitectura

```
ThinIce.Sim (C# netstandard2.1, sin Unity)     ← reglas, estado, eventos, RNG (PCG32), solucionador, generador, bots/ecos
   ├── Cliente Unity (presentación: anima los eventos de Sim; red con Steamworks.NET o Facepunch.Steamworks)
   ├── Verificador .NET 8 sin estado (vuelve a simular repeticiones; escribe rating y tablas)
   └── Herramientas (generación de pools, verificación de los 4.114 niveles, métricas de dificultad, modelos de ecos)
```

- La simulación es **completamente entera** (cuadrícula, contadores y ticks). Nada de `float` en las reglas. El tiempo se cuenta en milisegundos enteros. Las mecánicas que hoy dependen de `WaitForSeconds` (casilla Q con `BrittleTime = 0.55`, plataformas con `PlatformTravel = 0.5`, esperas) pasan a ticks enteros de la Sim.
- `GameController` pasa a ser solo un **reproductor de eventos** (`Rolled`, `Cracked`, `Fell`, `Portal`, `Split`, `Won`…). Las corutinas animan y nunca deciden reglas.
- Se renombran los identificadores heredados `IsEdge` y `EdgeMode` (por ejemplo, a `HasHeights` y `HeightMode`).
- Prueba de regresión en CI: las soluciones de `solutions.json` se reproducen sin interfaz con la Sim en < 60 s **para los 45 paquetes** (antes hay que grabar las soluciones de `volcan` y quitar la entrada huérfana `mini`), **incluidas las mecánicas con tiempo**, que hoy `FastMode` se salta. El resultado debe coincidir con el de la versión de Unity (*golden tests*).

### 13.2 Presupuestos de rendimiento

| Métrica | PC de referencia (GTX 1060 / RX 580, 1080p) | Steam Deck (1280×800) |
|---|---|---|
| FPS | ≥ 144 sin límite (mínimo 60) | 60 fijos; 40/45 como opción de batería |
| Frame p99 en partida | ≤ 8 ms | ≤ 16,6 ms |
| Picos > 33 ms en partida | 0 en una sesión de 30 min | 0 |
| Latencia de entrada (pulsación → primer frame del volteo) | ≤ 1 frame + ≤ 30 ms | ≤ 50 ms |
| Arranque en frío hasta el título | ≤ 5 s (SSD) | ≤ 8 s |
| Cargar nivel / reiniciar | ≤ 300 ms | ≤ 400 ms |
| Memoria | ≤ 1,5 GB | ≤ 1,5 GB |
| Consumo en Deck | — | ≤ 9 W de media (≥ 3,5 h de batería) |
| Tamaño de la build | ≤ 600 MB | — |
| Guardado | ≤ 2 ms en el hilo principal (escritura asíncrona); **nada** en `PlayerPrefs` | igual |
| Asignaciones del recolector en partida | 0 B/frame | 0 B/frame |

### 13.3 Entrada

- Unity Input System con **Steam Input** (configuración oficial para Xbox, PlayStation, Switch Pro y Deck). Los iconos de botones cambian al último dispositivo usado.
- Vibración con patrones definidos (choque, rotura, caída, ataque recibido).

### 13.4 Opciones de backend

| Opción | Ventajas | Desventajas | Veredicto |
|---|---|---|---|
| **Steam Lobbies + Networking Sockets (relay) + verificador .NET sin estado + Postgres gestionada** | Sin coste de transporte; NAT y relay resueltos por Valve; comparte la DLL de la Sim; un solo servicio pequeño que operar; si el verificador se cae, las partidas siguen y los resultados se encolan. | El anfitrión ordena los eventos (trampas de orden posibles, mitigadas en §8.10); migración de anfitrión. | **Elegida para la 1.0** |
| Servidor .NET 8 autoritativo en vivo + Postgres + Redis | Autoridad total en vivo. | Operar un servicio 24/7 en solitario: despliegue, escalado, monitorización y guardias. Semanas de trabajo que no van a la sensación de juego. | **Plan B** solo para la clasificatoria si el Playtest demuestra trampas de orden |
| Nakama (Heroic Labs) | Cuentas, tablas de clasificación y matchmaker hechos; código abierto. | La lógica autoritativa va en Go/TS/Lua, así que habría que duplicar la Sim. | Descartado |
| Unity Gaming Services (Lobby, Relay, Matchmaker) | Integración con el editor. | Coste por uso; pensado para netcode de Unity en tiempo real; duplica lo que Steam da gratis. | Descartado |

### 13.5 Estimación de costes de servidor (supuestos)

- Verificador: volver a simular una repetición de 7 min cuesta milisegundos de CPU. Una VM de 2 vCPU verifica decenas de miles de partidas al día (hay que medirlo con una prueba de carga en la fase 3).
- Lanzamiento: 1 VM pequeña (con una segunda en espera fría) + Postgres gestionada + almacenamiento de repeticiones ≈ **30–80 USD/mes**. Con un éxito de varios miles de CCU, ≈ 150–300 USD/mes.
- Telemetría: PostHog o GameAnalytics en su plan gratuito al principio.

---

## 14. Integración con Steam

| Función | Requisito |
|---|---|
| **Logros** | ~40: progreso de la campaña (12), mecánicas (12), rangos (S+ ×1, ×25, ×100), multijugador (primera victoria en Avalancha, 5 KOs en una partida, sobrevivir con 1 capa, división Glaciar, tu eco gana una partida) y secretos (5). Ninguno exige más de 100 horas, salvo "Imposible". Los de Workshop llegan con la 1.x. |
| **Steam Cloud** | Auto-Cloud de `progreso.json`, `mis_niveles.json`, **`tienda.json` y `opciones.json` (requiere migrar `Shop` y `Options` fuera de `PlayerPrefs`, R-12)** y las repeticiones guardadas. Resolución de conflictos por campo: estrellas = máximo, compras = unión, cristales gastados = máximo. |
| **Workshop** (1.x) | Publicación desde el editor solo si el **solucionador confirma** que hay solución. Par automático. Etiquetas por familia y dificultad calculada. Valoraciones y colecciones. Se puede jugar en salas privadas. En la 1.0 se comparten niveles con los códigos `THINICE1:` que ya existen (con el prefijo renombrado). |
| **Cromos** | Valve los habilita según métricas de confianza: **no se puede planificar para el lanzamiento**. Arte preparado como P2. |
| **Steam Deck** | Objetivo **Verificado**: configuración de mando por defecto, texto legible (≥ 9 px a 1280×800, nuestro mínimo es 18 px), teclado en pantalla para los nombres de nivel y códigos (API `ShowFloatingGamepadTextInput`), sin lanzador y resolución por defecto de 1280×800. |
| **Presencia enriquecida** | "Mundo 4 · Nivel 12", "Avalancha · 3.º de 16", "Creando un nivel". |
| **Invitaciones** | Salas privadas a través de los lobbies de Steam ("Unirse a la partida"). |
| **Remote Play Together** | 1.x, junto con la pantalla dividida. |
| **Tablas de clasificación** | Diario y Semanal: se envían al verificador y se publican en tablas de Steam (subidas solo desde el servicio verificado) o en el backend. Por nivel de la campaña: tablas de Steam (movimientos y tiempo), sin verificación estricta. |
| **Redes** | Lobbies de Steam y Steam Networking Sockets con relay para todas las partidas en línea (§8.10). |
| **Demo** | Aplicación de demo separada, permanente desde el Next Fest, con su propio progreso que se transfiere a la versión completa (lectura del `progreso.json` de la demo en el primer arranque). |

---

## 15. Requisitos priorizados

### P0: imprescindibles para la 1.0

**R-00 Nombre definitivo y auditoría legal** (antes de la página de Steam).
- [ ] Búsqueda de marcas (USPTO, EUIPO y Steam) del nombre elegido en la clase 9/41, con una consulta a un abogado de marcas (presupuesto en §19).
- [ ] El nombre no devuelve un juego existente en las 10 primeras búsquedas de Google ni de Steam.
- [ ] Auditoría de niveles: ningún nivel de la campaña ni del material público tiene la misma disposición que un nivel de Bloxorz o de EDGE.

**R-01 Simulación determinista separada.**
- [ ] `ThinIce.Sim` compila sin referencias a UnityEngine.
- [ ] `solutions.json` tiene soluciones para los 45 paquetes (se graban las de `volcan` y se quita `mini`).
- [ ] Dado `solutions.json`, cuando la CI reproduce los 4.114 niveles **con las mecánicas con tiempo activas**, entonces el 100 % termina en victoria con el mismo número de movimientos, en < 60 s.
- [ ] Dadas la misma semilla y la misma lista de movimientos, el hash del estado final es idéntico en Windows, macOS, Linux y el verificador.

**R-02 Caída sin intersecciones y fluida** (§7.3).
- [ ] Dada una caída en cualquier borde accesible de cualquier nivel, cuando se ejecuta la prueba automática, entonces hay 0 frames con intersección **caja orientada contra caja** entre el bloque y las casillas (no basta con las esquinas).
- [ ] Entre la pérdida de apoyo y el control: p95 ≤ 1,0 s; ≤ 0,4 s si se salta.
- [ ] Salpicadura de agua y de lava presente en el 100 % de las caídas (salvo con movimiento reducido, que la deja al 30 %).

**R-03 Reinicio y deshacer.**
- [ ] Dado un nivel en curso, cuando se pulsa R, entonces se puede jugar en ≤ 300 ms sin pantalla negra.
- [ ] Dados N movimientos, cuando se deshace N veces, entonces el estado es idéntico (por hash) al inicial.
- [ ] Usar deshacer limita el rango a S. La regla "mantener R reinicia también el reloj" se muestra en la pantalla de pausa.

**R-04 Puentes, portales, pintura y salpicaduras pulidos.**
- [ ] Cada mecánica tiene animación, VFX y sonido según §7.5, §7.6 y §12.2, revisados con una lista de comprobación visual por mecánica.
- [ ] 0 errores visuales de categoría A en la pasada de QA de las 20 mecánicas.

**R-05 Mando completo, Steam Input y controles relativos a la pantalla.**
- [ ] Todos los menús, el juego y el editor se pueden usar sin teclado ni ratón.
- [ ] Los iconos cambian en ≤ 1 frame al cambiar de dispositivo.
- [ ] Asignación de direcciones relativa a la pantalla según §7.6, con ≤ 2 % de movimientos en una dirección no deseada.

**R-06 Rendimiento** (§13.2).
- [ ] Prueba automática de 30 min en la Deck: p99 ≤ 16,6 ms, 0 picos > 33 ms, 0 B de asignaciones del recolector por frame en partida.
- [ ] Arranque en frío ≤ 8 s en la Deck.
- [ ] Pulsación → sonido ≤ 50 ms.

**R-07 Legibilidad y daltonismo.**
- [ ] Cada casilla tiene una codificación secundaria (§7.5).
- [ ] Prueba de identificación forzada (pilar 2): ≥ 90 % de aciertos en la Deck con cada paleta.
- [ ] Prueba de espectador: ≥ 80 % acierta "quién va ganando" en un clip de 10 s de Avalancha.

**R-08 Nueva interfaz y flujos** (§11).
- [ ] Del arranque a jugar con "Continuar": ≤ 2 pulsaciones. De la victoria al siguiente nivel: 1. Del título a una Avalancha: 2.
- [ ] Ningún texto se sale de su caja en ninguno de los 8 idiomas con un tamaño del 150 %.

**R-09 Campaña curada y tutorial integrado** (§9).
- [ ] 12 mundos y ≥ 180 niveles, todos verificados por la Sim y pasados por el proceso de curación del §9.1.
- [ ] En las pruebas con 20 jugadores nuevos, la mediana para ganar el primer nivel es ≤ 60 s y ≥ 70 % termina el mundo 1.

**R-10 Avalancha de 16 con ecos** (§8.2, §8.3).
- [ ] Puerta de diversión de la fase 1 superada (§8.2).
- [ ] La tabla de escarcha, la banquisa y la marea se aplican tal como están especificadas (pruebas unitarias por fila).
- [ ] Ninguna partida tarda más de 15 s en empezar (relleno con ecos), con ≥ 99 % de las partidas iniciadas en el Playtest.
- [ ] Duración mediana de 5–7 minutos en las pruebas con bots y con humanos.
- [ ] Los ecos y bots producen el mismo resultado en todos los clientes y en el verificador (hash).

**R-11 Red P2P y verificador** (§8.10).
- [ ] Dado un cliente modificado que envía un movimiento ilegal, los pares lo rechazan y el verificador anula el resultado.
- [ ] Dados movimientos más rápidos que el volteo, se rechazan.
- [ ] Migración de anfitrión sin cortar la partida en ≥ 95 % de los casos probados.
- [ ] OpenSkill implementado y validado con los vectores de prueba de su implementación de referencia.
- [ ] Desincronizaciones < 0,1 % de las partidas en el Playtest.

**R-12 Steam básico y guardado:** Cloud (con `Shop` y `Options` migrados de `PlayerPrefs` a JSON), logros, presencia enriquecida, invitaciones, tablas, demo separada con transferencia de progreso y compatibilidad con la Deck.

**R-13 Limpieza para el lanzamiento:** quitar "Desbloquear todo" de las builds de lanzamiento, quitar las referencias a "EDGE" de los textos (`desc_cumbres`) y renombrar `IsEdge`/`EdgeMode`, y eliminar las herramientas de desarrollo (`FrameSpikes`, `SolutionRunner`, `Recorder`) de la build.

**R-14 Telemetría con consentimiento** (§17), conforme al RGPD.

**R-15 Audio comercial:** ≥ 8 pistas (incluida la adaptativa de la Avalancha) y ≥ 80 efectos, con licencia apta para streams.

**R-16 Carrera, diario y semanal** (§8.4, §8.5). *Dado el mismo día UTC, todos los jugadores reciben el mismo diario y los mismos ecos.*

**R-17 Herramientas para streamers:** modo streamer, salas de 16 por código y **exportación de clip de 10 s (MP4 o GIF)** del último KO o victoria.

**R-18 Localización de la interfaz y la página de Steam** en EN, ES, ZH-Hans, PT-BR, DE, FR, JA y RU (§21.4).

### P1: muy deseables (1.0 si da tiempo; si no, la primera actualización)

- **R-19 Editor ampliado:** todas las casillas, tablero de hasta 20×14, uso con mando, par automático con el solucionador. *Dado un nivel sin solución, cuando se intenta publicar, entonces se bloquea con el motivo.*
- **R-20 Variante casual "Caos"** de la Avalancha.
- **R-21 Salas privadas con reglas editables y 1v1 privado.**
- **R-22 Cámara con FOV estrecho y nuevo encuadre** (§7.2), si no entra antes en el vertical slice.

### 1.x: después del lanzamiento, según los datos

- R-23 Workshop (§14).
- R-24 Duelo 1v1 clasificatorio (si el CCU medio de multijugador supera ~400 durante 4 semanas).
- R-25 Espectador en vivo y repeticiones del top.
- R-26 Mapa de mundos en 3D.
- R-27 Pantalla dividida y Remote Play Together.
- R-28 Infinito/Zen.
- R-29 Torneos dentro del juego (brackets automáticos de 32).
- R-30 Mecánicas en tiempo real en el multijugador casual (ticks discretos).
- R-31 Cromos y fondos de perfil.
- R-32 Mini cubo y túneles (V, Z, L) si un mundo nuevo los necesita.
- R-33 Versión para consolas o móvil.

---

## 16. Historias de usuario por persona

**Lucía (resolvedora)**
- Como resolvedora, quiero deshacer sin límite para explorar ideas sin pagar el castigo de empezar de nuevo. → R-03
- Como resolvedora, quiero que el par sea el óptimo real para que las 3 estrellas signifiquen algo. → R-01, R-09
- Como resolvedora, quiero que los niveles de la campaña sean distintos entre sí para no sentir relleno. → R-09 (proceso de curación del §9.1)

**Diego (competitivo)**
- Como competitivo, quiero un rating visible y una división para medir mi progreso. → R-11 (OpenSkill), §8.6
- Como competitivo, quiero saber que mis rivales resolvieron los mismos niveles que yo y que nadie hizo trampa. → §8.9, R-11
- Como competitivo, quiero que la partida empiece en segundos aunque sea de madrugada. → R-10 (ecos)
- Como competitivo, quiero que los tramposos con solucionador no lleguen al top 100. → §8.10

**Sara (streamer)**
- Como streamer, quiero jugar contra mi chat en una sala de 16 y que entren gratis con la demo. → R-17, §10.2
- Como streamer, quiero que mi audiencia entienda quién va ganando sin explicárselo. → R-07 (prueba de espectador)
- Como streamer, quiero exportar el KO de la partida como clip para redes. → R-17
- Como streamer, quiero que la música no me silencie el VOD. → R-15

**Marta (Deck)**
- Como jugadora de Deck, quiero retomar con un botón donde lo dejé. → R-08
- Como jugadora de Deck, quiero más de 3,5 h de batería y que el texto se lea sin acercarme. → R-06, R-07
- Como jugadora de Deck, quiero una Avalancha corta (< 7 min) en el viaje. → R-10

**Andrés (creador)**
- Como creador, quiero compartir mis niveles con un código y jugarlos con amigos en una Carrera privada. → R-21
- Como creador, quiero todas las casillas en el editor y publicar en Workshop. → R-19 (P1), R-23 (1.x)

**Nostálgico de Flash**
- Como nostálgico, quiero reconocer el bloque y los puentes en el primer minuto. → mundos 1 y 3, R-09

---

## 17. Métricas de éxito y telemetría

### 17.1 Indicadores adelantados (antes del lanzamiento)

| Indicador | Fuente | Objetivo base |
|---|---|---|
| Deseados por semana (sin contar picos de festival) | Steamworks | ≥ 300/semana desde la publicación de la página; ≥ 1.000/semana tras el Next Fest |
| Visitas a la página → deseado | Steamworks (UTM por canal) | Se fija una línea base en las 4 primeras semanas; luego no debe bajar al cambiar la cápsula |
| CTR de la cápsula en impresiones de Steam | Steamworks | Se comparan las 3 variantes de cápsula; se queda la mejor |
| Tiempo de juego mediano de la demo | Steamworks | ≥ 25 min |
| % de jugadores de la demo que juegan ≥ 1 Avalancha | Telemetría | ≥ 50 % |
| Demo → deseado | Steamworks | ≥ 20 % |
| Horas vistas en Twitch y número de creadores con ≥ 1 vídeo o stream | API pública de Twitch y lista manual | Línea base en el Next Fest; ≥ 30 creadores en la semana del lanzamiento |

### 17.2 Indicadores retrasados (después del lanzamiento)

Ventas frente a los tramos de §5.1, % de reseñas positivas, reembolsos (objetivo ≤ 8 %), tiempo de juego mediano, **% de partidas de Avalancha con ≥ 4 humanos**, espera mediana por modo y franja, partidas por jugador de multijugador y semana, y tendencias D1/D7 entre versiones (con el sesgo de autoselección de §5.1).

### 17.3 Eventos de telemetría (solo con consentimiento; sin datos personales, con un ID de instalación con hash)

| Evento | Campos clave |
|---|---|
| `session_start` / `session_end` | plataforma, Deck sí/no, demo sí/no, calidad, duración |
| `level_start` | pack, nivel, intento n.º |
| `level_complete` | movimientos, par, tiempo_ms, caídas, deshacer, estrellas, rango |
| `level_fail` | causa (agua, frágil, reloj, lava), celda, movimiento n.º |
| `level_quit` | tiempo en el nivel, intentos |
| `restart` / `undo` | n.º en el intento, ms desde el movimiento anterior (para detectar direcciones no deseadas) |
| `hint_used` | nivel |
| `ui_nav` | pantalla de origen y destino, ms |
| `shop_unlock` | artículo, ❄ |
| `mp_queue_join` / `mp_queue_leave` / `mp_matched` | modo, espera_ms, humanos, ecos |
| `mp_match_end` | modo, posición, KOs, ❄ enviados/recibidos, capas perdidas por ataque y por caída, delta de rating, humanos |
| `mp_desync` | partida, movimiento n.º, hashes |
| `mp_verify_reject` | partida, motivo |
| `clip_export` | modo, formato |
| `perf_spike` | frame_ms, escena, evento activo |
| `crash` | pila, versión |

### 17.4 Paneles

Embudo de la campaña por nivel (inicio → éxito → abandono), mapa de calor de las causas de caída, salud del multijugador (espera, % de partidas con ≥ 4 humanos, % de ecos y franjas horarias), demo → compra y rendimiento por hardware.

---

## 18. Riesgos y mitigaciones

| Riesgo | Prob. | Impacto | Mitigación |
|---|---|---|---|
| **La Avalancha no es divertida** | Media | Muy alto | Prueba de diversión con bots **antes de la red** (puerta de la fase 1); microniveles de 10–25 s; banquisa legible. Si falla dos veces, el gancho pasa a la Carrera y la Avalancha queda como modo secundario. |
| **CCU de multijugador insuficiente** | Muy alta | Alto | Diseño "funciona con 1 CCU": ecos, diario asíncrono, Carrera contra fantasmas, eventos a hora fija, salas de creador y demo gratuita permanente como embudo. La métrica de control es el % de partidas con ≥ 4 humanos. |
| **Alcance excesivo para un equipo de una persona** | Alta | Muy alto | Alcance de la 1.0 recortado (Duelo, Workshop, espectador, mapa 3D y pantalla dividida pasan a la 1.x); sin servidor de partidas propio; puertas de decisión en cada fase; cortar antes que retrasar. |
| **Nombre "Thin Ice"**: Club Penguin tuvo un minijuego muy conocido con ese nombre que es **un puzle de casillas de hielo**; marca de terceros y SEO imposible | **Alta** | Alto | Cambio de nombre obligatorio antes de la página de Steam (R-00). |
| **Niveles derivados de Bloxorz o EDGE** (la disposición de un nivel puede tener derechos de autor) | Media | Alto | Auditoría de niveles (R-00) antes de la curación y de cualquier material público. |
| **Errores de determinismo** | Media | Alto | Sim entera, pruebas doradas multiplataforma, hash de estado entre pares cada 10 s y verificador. |
| **Trampas con el orden de eventos del anfitrión P2P** | Media | Medio | El verificador vuelve a simular; detección estadística; plan B de anfitrión autoritativo para la clasificatoria (§8.10). |
| **Tramposos con solucionadores** | Media | Medio | §8.10; clasificatoria solo en la versión completa; revisión manual del top 100 con repeticiones. |
| **Los ecos se perciben como "bots disfrazados"** | Media | Medio | Etiquetado siempre visible, contador de humanos antes de la cuenta atrás y comunicación clara en la página ("juega siempre, a cualquier hora"). |
| **Niveles generados aburridos** | Media | Medio | En la campaña, curación manual (§9.1); los generados se usan en el multijugador, donde la velocidad importa más que la sorpresa. |
| **Referencias a EDGE** (la marca tiene antecedentes de litigios) | Baja | Alto | Quitar las menciones y renombrar los identificadores (R-13); Cumbres se presenta con identidad propia. |
| **Se percibe como "un clon de Bloxorz"** | Media | Medio | El gancho es la Avalancha; no se menciona Bloxorz en el material; cápsula y tráiler con la banquisa rompiéndose. |
| **Rendimiento en la Deck** con agua y aurora | Media | Medio | Presupuestos desde el vertical slice; perfil de calidad Deck dedicado. |
| **Coste de arte, audio, cápsula, tráiler y localización** | Media | Medio | Presupuesto cerrado por partidas (§19, pregunta 4); el audio procedural actual queda como provisional. |
| **Depender de una sola persona** (enfermedad, agotamiento) | Media | Muy alto | Calendario con un 25 % de colchón, semanas de descanso planificadas y documentación de la Sim y del proceso de compilación. |

---

## 19. Preguntas abiertas

El equipo es una persona. Cada pregunta tiene un dueño real y, cuando hace falta, un presupuesto externo.

| # | Pregunta | Dueño | Fecha límite |
|---|---|---|---|
| 1 | ¿Nombre definitivo? Búsqueda de marcas y consulta a un abogado de marcas (presupuesto estimado: 500–1.500 USD). | Dueño + abogado externo | Antes de la página de Steam (marzo de 2027) |
| 2 | ¿OpenSkill tiene alguna restricción de licencia para uso comercial? (Supuesto: no; se evita TrueSkill.) | Dueño | Fase 1 |
| 3 | ¿Licencias de la tipografía actual (`Resources/Fonts`) y del audio generado? ¿Hay algún recurso de terceros en el port? | Dueño | Fase 0 |
| 4 | ¿Presupuesto externo total? Supuesto por partidas: arte y VFX 10.000–20.000; música y efectos 6.000–12.000; cápsula y arte de la tienda 1.500–4.000; tráiler 2.000–5.000; localización a 7 idiomas 2.000–4.000; legal 500–1.500 (USD, estimaciones). | Dueño | Fase 0 |
| 5 | ¿Publisher o autoedición? Un publisher aporta marketing y acceso a festivales a cambio de un porcentaje; hay que decidirlo antes del Next Fest. | Dueño | Fase 2 |
| 6 | ¿Precio final: 12,99 o 14,99 USD? Se prueba con la encuesta de la demo. | Dueño | Fase 3 |
| 7 | ¿Capas de banquisa, marea y tabla de escarcha? Valores iniciales en §8.2; se ajustan con bots y Playtest. | Dueño | Fase 1 |
| 8 | ¿Se cobra cristal por la pista? ¿Penaliza demasiado a los jugadores casuales? | Dueño | Fase 3 |
| 9 | ¿Qué paquetes del Archivo se mantienen? ¿Se reducen las 6 Manías a 3? | Dueño | Fase 3 |
| 10 | ¿Se pueden pasar las mecánicas en tiempo real (casilla Q, plataformas, cubos oscuros) a ticks discretos sin cambiar las soluciones existentes? | Dueño | Fase 0 |
| 11 | ¿Tamaño máximo del espacio de estados del solucionador en los niveles más grandes (Deshielo 3, Imposible)? ¿Hace falta A* con heurística? (Los microniveles del multijugador no lo necesitan.) | Dueño | Fase 3 |
| 12 | ¿Hosting del verificador: Hetzner o Fly.io? ¿Un contenedor o dos? | Dueño | Fase 2 |
| 13 | ¿Steamworks.NET o Facepunch.Steamworks? | Dueño | Fase 1 |

---

## 20. Roadmap por fases

Supuesto de equipo: **1 desarrollador a tiempo completo (el dueño) asistido por IA**; arte 3D/VFX, música y efectos, cápsula, tráiler y localización por contrato. Las duraciones incluyen un 25 % de colchón.

| Fase | Fechas (aprox.) | Duración | Entregables | Criterio de salida |
|---|---|---|---|---|
| **0. Fundaciones** | dic 2026 – feb 2027 | 10 sem | `ThinIce.Sim` separada con pruebas doradas (incluidas las soluciones de `volcan`); caída nueva (§7.3); reinicio en el sitio; deshacer; mando con controles relativos a la pantalla; `Shop` y `Options` a JSON; R-13; **nombre decidido (R-00)** | R-01, R-03 y R-05 cumplidos en desarrollo; R-02 con la prueba de caja orientada en verde |
| **1. Prototipo de Avalancha** | feb – mar 2027 | 6 sem | Avalancha local contra 15 bots (sin red), generador de microniveles y BFS, banquisa, marea, interfaz de iconos. **En paralelo (contratos):** cápsula, logo y un GIF. | **Puerta de diversión** (§8.2) superada |
| **Hito: página de Steam** | **marzo 2027** | — | Página "Próximamente" con cápsula profesional, 3 GIFs y un teaser de 30 s | Publicada ≥ 12 semanas antes del Next Fest |
| **2. Vertical slice y demo** | abr – may 2027 | 9 sem | Dirección de arte final en el mundo 1 (agua, hielo, aurora); interfaz nueva; Avalancha en línea (Steam P2P), ecos, Carrera; verificador mínimo; demo con mundo 1, Avalancha casual y Carrera; tráiler | Prueba con 15 jugadores externos: ≥ 4/5 en "se siente fluido"; 0 errores A; Playtest con ≥ 200 jugadores sin desincronizaciones graves |
| **Hito: Steam Next Fest** | **junio 2027** | 1 sem | Demo en vivo; Avalanchas programadas con el dueño en stream; 100 creadores contactados 4 semanas antes. La demo queda **permanente** después | Deseados en el tramo base (15.000) o mejor |
| **3. Producción** | jul 2027 – ene 2028 | 28 sem | 12 mundos (~200 niveles) con su curación; clasificatoria (OpenSkill y verificador); diario y semanal; editor con códigos; audio; logros, Cloud y Steam básico; localización a 8 idiomas; herramientas para streamers | Contenido cerrado; Playtest abierto con ≥ 500 jugadores; % de partidas con ≥ 4 humanos medido por franja |
| **4. Pulido y certificación** | feb 2028 | 5 sem | Solo corrección de errores; revisión de Deck Verified; prueba de carga del verificador al doble de lo esperado; build de revisión de Valve | 0 errores A/B abiertos; Verified solicitado |
| **Lanzamiento 1.0** | **marzo 2028** (evitando semanas con lanzamientos AAA y festivales grandes) | — | Lanzamiento con 15 % de descuento; demo actualizada | — |
| **5. Post-lanzamiento** | abr 2028 – | continuo | Parche semanal durante 4 semanas y luego mensual; P1 pendientes; 1.x según los datos (Workshop, Duelo, mapa 3D); banda sonora; revisión de la monetización a los 6 meses | Reseñas ≥ 90 %; % de partidas con ≥ 4 humanos en las franjas de evento ≥ 25 % |

**¿Acceso Anticipado?** **No.** Una campaña de puzle no gana nada con el Acceso Anticipado (las reseñas tempranas se fijan en la calidad incompleta). El multijugador se prueba gratis con la demo permanente y con Steam Playtest. Si en la fase 3 la clasificatoria no está estable, el plan B es lanzar la 1.0 con la clasificatoria marcada como "Beta", no retrasar la campaña.

**Puertas de decisión:**
- **Fase 1:** si la Avalancha no supera la prueba de diversión, 3 semanas más de iteración. Si vuelve a fallar, el gancho pasa a la Carrera y la Avalancha a modo secundario, y se rehace el plan de la página.
- **Fase 2:** si la prueba de "fluidez" da < 4/5, 4 semanas más de pulido antes de la demo (se recorta el contenido de la demo, no la fecha del Next Fest).
- **Tras el Next Fest:** con < 7.000 deseados, se rehacen el gancho, la cápsula y el tráiler y se reconsidera el alcance. Con 7.000–15.000, se sigue con el plan y se invierte más en creadores.
- **Fase 3:** si el Playtest no consigue partidas con ≥ 4 humanos fuera de los eventos, la clasificatoria se limita a las ventanas horarias y se refuerzan el diario y la Carrera.
- **Antes del lanzamiento:** con < 15.000 deseados, se retrasa un trimestre y se reinvierte en marketing.

---

## 21. Plan de lanzamiento en Steam

### 21.1 Gancho, nombre y cápsula

- **Gancho en una frase:** *"Battle royale de puzles: resuelve rápido y rompe el hielo bajo tus 15 rivales."*
- **Lo que hace añadir a deseados en 5 segundos:** 16 jugadores, una placa de hielo partiéndose, un bloque hundiéndose y "1.º de 16". Se entiende sin texto.
- **Cápsula:** el bloque de acero en primer plano, en mitad de un volteo; detrás, una placa de hielo partiéndose con otros bloques hundiéndose en agua iluminada por la aurora. Logo legible a 184×69 px. Se encargan **3 variantes** y se comparan en redes y con el CTR de impresiones de Steam.
- **Nombre:** se sustituye "Thin Ice" (R-00). Criterios: corto, pronunciable en EN/ES/ZH, sin juegos homónimos en las búsquedas y registrable.

### 21.2 Activos obligatorios de la tienda

| Activo | Especificación |
|---|---|
| Cápsula de cabecera | 920×430 |
| Cápsula pequeña | 462×174 (legible a 184×69) |
| Cápsula principal | 1232×706 |
| Cápsula vertical | 748×896 |
| Biblioteca | Cápsula 600×900, héroe 3840×1240 y logo con transparencia |
| Capturas | ≥ 5 en 16:9 de partida real: 2 de Avalancha, 2 de puzle y 1 de la Deck |
| GIFs en la descripción | 3: KO de Avalancha, caída en solitario y una mecánica (portal o puentes) |
| Tráiler | ≤ 60 s. Del segundo 0 al 5, Avalancha con un KO; del 5 al 25, cómo funciona el ataque; del 25 al 45, el puzle en solitario con 3 mecánicas; del 45 al 60, llamada a la acción y fecha. Sin logos de introducción. |
| Descripción corta | ≤ 300 caracteres, empieza con el gancho |

### 21.3 Estrategia de demo

- **Demo separada y permanente:** mundo 1, Avalancha casual con ecos, Carrera y diario sin tabla (§10.2).
- Se publica 1–2 semanas antes del Next Fest para llegar con datos de tiempo de juego y sin errores graves.
- Encuesta dentro de la demo (precio, modo favorito, "¿lo comprarías?").
- La demo alimenta los ecos (§8.3) y los pools calibrados (§8.9) antes del lanzamiento.
- Al comprar, el progreso de la demo se transfiere.

### 21.4 Localización

- **P0 al lanzamiento (interfaz y página de la tienda):** EN, ES, ZH-Hans, PT-BR, DE, FR, JA y RU. El juego tiene unas 300–400 cadenas y el tutorial no tiene texto: el coste es bajo. El chino simplificado es de forma recurrente uno de los dos idiomas principales de la encuesta de hardware de Steam.
- Los nombres de los niveles (1.487 en inglés hoy) solo se traducen en los niveles de la campaña.
- Revisión con un hablante nativo de cada idioma en la fase 4.

### 21.5 Legal

- Cambio de nombre y búsqueda de marcas (R-00).
- **Auditoría de los 4.114 niveles** contra Bloxorz y EDGE: la mecánica no tiene derechos de autor, pero la disposición concreta de un nivel puede tenerlos. Se marcan los dudosos y se excluyen de la campaña y del material público.
- Licencias de tipografía, música y efectos, con cláusula de uso en streams.
- Política de privacidad para la telemetría (RGPD).

### 21.6 Creadores de contenido y comunidad

- **Funciones (R-17):** modo streamer, salas de 16 por código ("juega contra tu chat"), clip de 10 s exportable, música apta para streams y una vista legible en miniatura.
- **Plan:** lista de 100 creadores (puzle, juegos competitivos de puzle, variedad y Steam Deck), contactados 4 semanas antes del Next Fest y del lanzamiento, con claves por una plataforma de distribución a creadores.
- **Comunidad:** Discord con un canal de eventos de Avalancha, lista de correo desde la página, kit de prensa (logo, capturas, GIFs y hoja de datos).
- **Festivales:** Next Fest (junio de 2027, una sola vez por juego) y festivales temáticos de Steam y de terceros (puzle, multijugador) en los que se pueda entrar con la demo.

---

## 22. Cambios tras la revisión crítica

Resumen de lo que cambió de la v0.1 a la v0.2 a raíz de `docs/PRD_critica.md`:

1. **Alcance y calendario:** el lanzamiento pasa de octubre de 2027 a **marzo de 2028**. El equipo se describe como es (1 desarrollador más IA y contratos), no "1–2 desarrolladores". Salen de la 1.0 el Duelo, Workshop, el espectador en vivo, los torneos, el mapa 3D, la pantalla dividida y la migración desde Godot. La campaña baja de ~300 a ~200 niveles, el catálogo de cosméticos de 60 a 40, la música de 14 a 8 pistas y los efectos de 120 a 80.
2. **Multijugador que funciona con 1 CCU:** ecos (bots clonados de jugadores reales y etiquetados), espera máxima de 15 s, diario de Avalancha asíncrono, Carrera contra fantasmas, eventos a hora fija y salas de creador (§8.3–§8.8).
3. **Cuentas de CCU corregidas:** la Avalancha solo con humanos y espera ≤ 30 s necesita unos 240 jugadores en el modo (≈ 1.000+ CCU totales), no 150. El Duelo necesita ≈ 400 CCU totales (§8.8).
4. **Rediseño del ataque de la Avalancha:** microniveles de 10–25 s, banquisa de 10 capas como vida, ataques que se aplican a los 3 s y nunca modifican el puzle en la clasificatoria, marea por capas, rivales como iconos en vez de mini-tableros 3D, y la variante casual "Caos" para las grietas inyectadas (§8.2).
5. **Puerta de diversión** de la Avalancha contra bots antes de invertir en red (§8.2, §20).
6. **Red:** el servidor .NET autoritativo con Postgres y Redis se sustituye por Steam Lobbies y Networking Sockets con relay, simulación cruzada entre pares y un verificador sin estado. El servidor autoritativo queda como plan B (§8.10, §13.4). Costes de 150–300 a 30–80 USD/mes.
7. **Un solo sistema de rating** (OpenSkill); Glicko-2 sale del alcance.
8. **Precio y modelo:** de 14,99 a **12,99 USD**, con una **demo gratuita permanente** que incluye la Avalancha casual como embudo y fuente de ecos. La clasificatoria y la campaña completa son de pago (§3.4, §10.2).
9. **Gancho y posicionamiento:** se deja de vender como "Bloxorz reconstruido"; el gancho es el battle royale de puzles; cápsula, GIF y tráiler especificados (§3.3, §3.4, §21.1–§21.2).
10. **Nombre:** "Thin Ice" pasa a ser nombre de trabajo; cambio obligatorio antes de la página de Steam por la coincidencia con el minijuego de Club Penguin (R-00, §18).
11. **Sensación de juego:** nueva §7.6 (controles relativos a la pantalla, latencia de audio, 0 B de asignaciones del recolector por frame, ritmo de frames, precarga y feedback de ataque y KO).
12. **Métricas:** se quitan "se domina en 100 horas", el test de nombrar casillas, las "menciones en streams" sin fuente y las ventas sin derivar. Entran tramos (bajo / base / optimista), métricas de Steamworks sin sesgo, **% de partidas con ≥ 4 humanos**, identificación forzada y prueba de espectador (§2, §5, §17).
13. **Contradicciones con el código corregidas en §6:** la caída ya reescrita en el árbol de trabajo (y la limitación de comprobar solo las esquinas); las manías no están bloqueadas; faltan las soluciones de `volcan` y sobra `mini`; `FastMode` no verifica las casillas Q; la cámara usa FOV 75°, no 30°; `Shop` y `Options` siguen en `PlayerPrefs` (incompatible con Auto-Cloud); 1.487 nombres de nivel en inglés; 1.379 líneas en `GameController`.
14. **Requisitos:** nuevos R-00 (nombre y auditoría legal), R-16 (Carrera y diarios), R-17 (herramientas para streamers) y R-18 (localización a 8 idiomas como P0). R-01, R-02, R-10, R-11 y R-12 se reescribieron. Se añade el nivel "1.x" para lo que depende de los datos (§15).
15. **Nuevo §21, plan de lanzamiento en Steam:** activos con medidas, estrategia de demo, localización, legal (auditoría de niveles), creadores y festivales.
16. **Persona nueva:** Sara, la streamer (§4, §16).
17. **Preguntas abiertas** con dueño real, fecha límite y presupuesto externo desglosado (cápsula, tráiler, localización y legal incluidos) (§19).

*Fin del documento. Las cifras de mercado y costes son supuestos de trabajo; revisarlas en cada puerta de decisión.*
