# Thin Ice — Revisión crítica del PRD v0.1

**Revisor:** productor comercial / publisher de Steam / diseñador de multijugador competitivo
**Documento revisado:** `docs/PRD.md` v0.1 (12 dic 2026)
**Método:** lectura completa del PRD y comprobación puntual de sus afirmaciones contra el código del repositorio (`Assets/Scripts`, `Assets/Resources`, `Tools/solutions.json`), incluidos los cambios sin commit del árbol de trabajo.

---

## Veredicto

**Nota: 4/10. No lo aprobaría tal como está.**

El documento está bien escrito, tiene criterios de aceptación y es más honesto que la media sobre el estado del código. Pero es un PRD de un estudio de 15 personas firmado por un equipo de una persona más IA. Describe **dos juegos** (un puzle premium de 300 niveles y un battle royale competitivo con servidor autoritativo, rating, Workshop, espectadores y repeticiones) y pretende sacarlos en **10 meses**. El multijugador, que es el gancho comercial, depende de una población que el juego casi seguro no tendrá después del primer mes. Además, la mecánica de ataque de la Avalancha, tal como está escrita, es lenta, ilegible en un stream y rompe la promesa de "justo y exacto". Y el nombre del juego coincide con un minijuego de Club Penguin famoso que **también es un puzle de casillas de hielo**.

Aprobaría lo siguiente: **un vertical slice más la página de Steam**, con una prueba de diversión de la Avalancha contra bots *antes* de escribir una sola línea de red. Con los cambios aplicados al PRD sube a **7/10**. No llega más alto porque nada de esto está demostrado todavía con jugadores.

---

## Los 10 problemas, por gravedad

### 1. El alcance no cabe en el calendario ni en el equipo (fatal)

**Qué está mal.** La lista P0 incluye todo esto: extraer la simulación a una DLL determinista, una caída nueva, deshacer, mando completo, 300 niveles curados, Carrera y Duelo en línea, Avalancha de 16 con bots, servidor .NET autoritativo, Postgres, Redis, Glicko-2, OpenSkill, generador procedural, solucionador BFS, métrica de dificultad, 50.000 niveles por pool firmados, 14 pistas de música, 100+ efectos con FMOD, accesibilidad completa, Deck Verified y telemetría que cumpla el RGPD. Todo eso en 10 meses, con "1 desarrollador a tiempo completo y 1 a media jornada" (§20). Ese segundo desarrollador no existe: el equipo es el dueño más IA. La fase 0 promete cerrar de R-01 a R-05 en 6 semanas que coinciden con Navidad.

**Por qué importa.** Es la primera causa de muerte de los indies: o se lanza tarde y sin dinero, o se lanza a tiempo con todo a medias. En un puzle, una sola mecánica rota en las dos primeras horas hunde las reseñas, y el propio PRD lo dice (§3.3). Un multijugador con colas vacías y desincronizaciones genera reseñas de "juego muerto" que no se recuperan.

**Arreglo exacto.**
- Escribir el equipo real: 1 desarrollador más IA, con arte, música y tráiler por contrato.
- **Recortar la 1.0 a:** campaña de unos 200 niveles, Avalancha (casual y clasificatoria) contra humanos y "ecos", Carrera, desafío diario y semanal, editor básico con códigos (sin Workshop) y Steam básico.
- **Pasar a la actualización 1.x:** Duelo 1v1 (solo si hay población), Workshop, espectador en vivo, torneos, mapa de mundos en 3D y pantalla dividida.
- **Mover el lanzamiento a marzo de 2028**, con el Next Fest de junio de 2027 todavía como hito de la demo (ver §20 revisada).
- Añadir una **puerta de "matar o seguir"** sobre la diversión de la Avalancha antes de invertir en red (problema 3).

### 2. El multijugador depende de un CCU que no vais a tener (fatal para el battle royale)

**Qué está mal.** El §8.8 calcula que hacen falta unos 150 CCU para una Avalancha de 16 con cola ≤ 30 s. El cálculo está mal incluso con sus propias premisas: supone que entran 16 jugadores **por minuto**, que es llenar una sala en 60 s, no en 30.

**Cuentas correctas (ley de Little):**
- Llenar 16 plazas en ≤ 30 s exige una llegada de **λ ≥ 32 jugadores/min** a la cola de Avalancha.
- Con partidas de 7 min, eso supone **32 × 7 ≈ 224 jugadores en partida** más unos 10–16 en cola: **≈ 240 personas a la vez solo en Avalancha**.
- Si en un momento dado el 25 % del CCU total del juego está en Avalancha (el resto está en la campaña, menús, resultados u otros modos), hacen falta **≈ 950 CCU totales**. Con bandas de rating (±400) y dos regiones, la población se divide en 2–3 grupos: **≈ 1.500–2.500 CCU totales** para una Avalancha solo con humanos y sin degradarla.
- Duelo 1v1 con cola ≤ 30 s, partidas de ~5 min (al mejor de 3) y unas 5 bandas de rating efectivas: hacen falta ≥ 4 llegadas/min por banda, unos 20 jugadores en Duelo por banda y **≈ 100 en Duelo**, es decir, **≈ 400 CCU totales**.

Como orden de magnitud (heurística, no un dato): un puzle indie con 30.000–60.000 deseados puede tener un pico de unos pocos cientos a algo más de mil CCU en la semana de lanzamiento. Después cae entre un 70 y un 90 % en los tres primeros meses. **La Avalancha solo con humanos funciona, si acaso, una semana.** Después no queda nada.

**Por qué importa.** El gancho del tráiler es el modo que antes se queda vacío. "Cola infinita" y "solo hay bots" son las dos reseñas negativas más letales para un juego multijugador de pago.

**Arreglo exacto.**
- **La Avalancha arranca siempre en ≤ 15 s con 16 participantes.** Se llena con humanos primero y luego con **ecos**: bots clonados del rendimiento real de jugadores humanos (tiempos de resolución por dificultad, tasa de caídas y elección de objetivo, sacados de sus repeticiones). Llevan siempre la etiqueta "eco de \<nombre\>". Esto es honesto, se percibe como jugar contra gente y funciona con 1 CCU.
- **Desafío diario de Avalancha asíncrono:** todos juegan la misma semilla contra los mismos 15 ecos, con una tabla global. Genera competencia con CCU ≈ 0.
- **Clasificatoria:** el rating cuenta solo la posición relativa entre humanos, y exige al menos 4 humanos para puntuar. Si hay menos, la partida es casual y se avisa antes de empezar.
- **Eventos a hora fija** (dos franjas: 20:00 CET y 20:00 ET) para concentrar población, más **salas para creadores** (un streamer con 15 espectadores por código).
- El Duelo sale de la 1.0 y se activa solo si el CCU medio de multijugador supera ~400 durante 4 semanas.
- Métrica nueva que manda sobre todas: **% de partidas de Avalancha con ≥ 4 humanos**.

### 3. La mecánica de ataque de la Avalancha no es divertida ni legible tal como está

**Qué está mal.**
- **El castigo llega tarde.** Se aplica "al empezar tu siguiente nivel". Si un nivel dura entre 30 s y 2 min, el ataque que te mandan tarda medio minuto en notarse. Tetris 99 funciona porque la basura llega en segundos y se ve crecer.
- **Modifica el puzle.** Las "grietas" que convierten nieve en grieta cambian la solución. El jugador vuelve a leer un nivel que ya había empezado a pensar, y el resultado depende de dónde caigan esas grietas. Eso rompe el pilar 3 ("justo") y obliga a resolver niveles en caliente en el servidor y en el cliente.
- **La condición de KO es una cola de 6 niveles pendientes.** Es una métrica de rendimiento invisible: el espectador no puede leer "tiene 4 niveles pendientes" en una miniatura. Además, el que va por detrás no puede remontar nunca, porque cada nivel de basura le roba tiempo de ataque. Es una bola de nieve sin freno.
- **15 mini-tableros 3D de puzle** no se leen ni en un monitor de 27", y menos en una Deck de 7".
- **El ritmo no encaja con el género.** Los puzles "de pensar" duran minutos. El battle royale necesita un evento cada 10–20 s. El PRD no fija el tamaño ni la duración de los niveles base.

**Por qué importa.** Si el modo estrella no engancha en los primeros 3 minutos de un stream, no hay clips, no hay boca a boca y no hay ventas. El jugador de Tetris 99 encuentra lento el puzle y el de Baba Is You odia el reloj. El diseño tiene que elegir a quién sirve.

**Arreglo exacto (ya aplicado al §8.2):**
- **Microniveles:** de 5×5 a 8×8, par de 5 a 14, resolución mediana objetivo de 10–25 s. Es puzle de velocidad, no de contemplación.
- **El KO pasa a ser la "banquisa":** tu tablero flota sobre una placa de hielo con **10 capas**. Los ataques que te llegan se avisan 3 s en un medidor y, si no los cancelas resolviendo, **cada ❄ rompe una capa** al instante. Caerte al agua cuesta 1 capa. Con 0 capas, la placa se parte y se hunde con tu bloque: ese es el KO, y es el GIF del tráiler.
- **Los ataques nunca modifican el puzle en la clasificatoria.** Las grietas inyectadas pasan a una variante casual llamada "Caos".
- **Miniaturas de rivales = icono, nombre y barra de capas.** Nada de tableros 3D. Una línea animada muestra quién ataca a quién.
- **Prueba de diversión con bots, sin red,** al final de la fase 1: 10 testers juegan 5 partidas cada uno. Si menos del 60 % pide "otra" espontáneamente, se rediseña o se recorta el modo.

### 4. El gancho, el nombre y la cápsula no venden en 5 segundos

**Qué está mal.**
- **"Thin Ice" es un nombre inviable.** Club Penguin tuvo un minijuego llamado *Thin Ice* que es, literalmente, un puzle de casillas de hielo que se derriten al pisarlas. Hay riesgo de marca de Disney y el SEO queda muerto (buscar "thin ice game" devuelve Club Penguin). Encima, el jugador que lo reconozca pensará que es un fangame. El PRD lo califica de "Probabilidad media" y deja la pregunta a "Legal", un departamento que no existe.
- **El posicionamiento "Bloxorz reconstruido para 2027"** se vende como un remake de un juego gratuito de Flash. Invita a la reseña "esto lo jugaba gratis en el navegador".
- **El documento se contradice sobre el gancho.** En §3.3 el GIF es la caída de un bloque solitario; en §18 y §20 es la Avalancha. No hay ni una línea sobre la cápsula.

**Por qué importa.** En Steam, la decisión de añadir a la lista de deseados se toma con la cápsula pequeña, el título y los 5 primeros segundos del tráiler o del GIF. Un bloque gris sobre un fondo oscuro no detiene el scroll.

**Arreglo exacto.**
- **Cambiar el nombre antes de crear la página de Steam.** Hacer una búsqueda de marcas en USPTO, EUIPO y la propia Steam, y elegir un nombre que se pueda poseer en búsqueda. El PRD usa "Thin Ice" como nombre de trabajo hasta entonces.
- **Frase gancho:** *"Battle royale de puzles: resuelve rápido y rompe el hielo bajo tus 15 rivales."* La campaña es el valor de fondo, no el gancho.
- **Cápsula:** el bloque de acero en mitad de un volteo, en primer plano; detrás, una placa de hielo partiéndose con otros bloques hundiéndose en agua iluminada por la aurora. Logo legible a 184×69 px. **Probar 3 cápsulas** con una prueba A/B en redes sociales o con los datos de impresiones de Steam antes del Next Fest.
- **Tráiler:** del segundo 0 al 5, Avalancha con 16 jugadores, una banquisa partiéndose y "1.º de 16". Del 5 al 25, cómo funciona el ataque. Del 25 al 45, el puzle en solitario con 3 mecánicas. Del 45 al 60, la llamada a la acción y la fecha.

### 5. La arquitectura de red está sobredimensionada para un desarrollador solo

**Qué está mal.** Un servidor .NET 8 autoritativo con WebSocket/TLS, Postgres, Redis, matchmaker propio, despliegue activo/pasivo y monitorización. Es operar un servicio 24/7 en solitario. El PRD descarta Steam P2P con el argumento "sin autoridad: incompatible con la clasificatoria". Eso es falso en un juego determinista donde los únicos datos de entrada son movimientos.

**Por qué importa.** Cada semana dedicada a infraestructura es una semana que no se dedica a sensación de juego ni a contenido. Una caída del servidor el día del lanzamiento se paga en reseñas.

**Arreglo exacto.**
- **Partidas en vivo:** lobbies de Steam y Steam Networking Sockets (con relay, sin exponer IPs). Cada cliente simula **todos** los tableros con la misma DLL determinista. Un movimiento ilegal lo rechazan todos los pares. El anfitrión del lobby solo **ordena los eventos** (marca de tiempo y desempate determinista), y se migra si se cae. Los ecos y bots son deterministas a partir de la semilla: todos los clientes los simulan igual.
- **Integridad de la clasificatoria y las tablas:** un **verificador sin estado** (un contenedor .NET pequeño) recibe la repetición completa, la vuelve a simular y solo entonces escribe el rating o la puntuación. El rating se confirma al terminar la partida, no en vivo.
- **Base de datos:** una sola Postgres gestionada (o SQLite con copias de seguridad para empezar). Redis queda fuera.
- El servidor autoritativo en vivo queda como **plan B** si las trampas de orden de eventos resultan ser un problema real.

### 6. El precio y el modelo filtran justo la población que el multijugador necesita

**Qué está mal.** Un juego premium de 14,99 USD con un battle royale dentro tiene dos problemas: el muro de pago reduce el embudo del modo que más población necesita, y el precio se justifica con "pagar el servidor durante años", que no es un argumento de valor para el comprador. Además, 14,99 USD por un juego del género de Bloxorz, de un estudio desconocido, compite contra el recuerdo de un juego gratis.

**Arreglo exacto.**
- **Precio: 12,99 USD**, con precios regionales de Valve y un 15 % de descuento de lanzamiento. Validarlo con la encuesta de la demo; 14,99 queda como alternativa si la demo convierte muy bien.
- **Demo permanente y gratuita** con mundo 1, **Avalancha casual con ecos** y Carrera. La demo llena las colas, genera las repeticiones que alimentan a los ecos antes del lanzamiento y actúa como embudo hacia la compra.
- **Exclusivo de la versión completa:** clasificatoria (las cuentas de pago reducen las cuentas secundarias y las trampas), la campaña completa, el editor, cosméticos y el desafío diario con tabla.
- Se mantiene "sin microtransacciones". El "paquete de apoyo" se revisa a los 6 meses, como estaba.

### 7. Faltan las piezas que un lanzamiento en Steam necesita de verdad

**Qué está mal.** No hay plan de página ni de activos. La página sale en abril–mayo, solo 8 semanas antes del Next Fest, cuando los deseados se acumulan con el tiempo. No hay estrategia de creadores de contenido. La localización al lanzamiento es solo EN/ES, con el resto en P1. No hay presupuesto para la cápsula ni el tráiler. Y hay un riesgo legal no listado: **algunos de los 4.114 niveles pueden ser copias de los de Bloxorz**. Las mecánicas no tienen derechos de autor, pero la disposición concreta de un nivel puede tenerlos.

**Arreglo exacto (nuevo §21 del PRD):**
- **Página "Próximamente" en marzo de 2027** como muy tarde, con una cápsula provisional pero profesional y un GIF.
- **Activos obligatorios:** cápsula de cabecera 920×430, pequeña 462×174, principal 1232×706, vertical 748×896, biblioteca 600×900, héroe 3840×1240 y logo; ≥ 5 capturas en 16:9 de partida real, 3 GIFs y un tráiler de ≤ 60 s.
- **Para streamers:** modo streamer (oculta códigos de sala y nombres), **música con licencia segura para streams** (cláusula en el contrato del compositor, o una opción para silenciar solo la música con licencia), salas de 16 plazas por código ("juega contra tu chat"), **exportación del último KO o la última victoria como clip MP4 o GIF de 10 s** y una vista de espectador legible.
- **Localización de la interfaz y la página al lanzamiento (P0):** EN, ES, ZH-Hans, PT-BR, DE, FR, JA y RU. El juego tiene unas 300–400 cadenas: es barato. El chino simplificado es de forma recurrente uno de los dos idiomas principales de la encuesta de Steam.
- **Auditoría de niveles** contra Bloxorz y EDGE antes de usar cualquiera en la campaña o en material público.
- **Prensa y creadores:** kit de prensa, Discord, lista de correo, claves por una plataforma de distribución a creadores y una lista de 100 creadores de puzle y de juegos competitivos contactados 4 semanas antes del Next Fest.

### 8. Faltan requisitos de sensación de juego

**Qué está mal.** El §7 es bueno con el volteo, la caída y el deshacer. No dice nada de esto:
- **Controles relativos a la cámara.** La cámara es una perspectiva inclinada en los modos clásicos y una isometría en Cumbres. ¿Qué significa "arriba" en el stick? En los juegos isométricos de este género, la asignación de direcciones es la queja número uno.
- **Latencia de audio.** El búfer DSP por defecto de Unity añade decenas de ms. El sonido del volteo tiene que coincidir con el inicio de la animación.
- **Asignaciones del recolector de basura.** Las asignaciones de memoria del recolector de basura (GC) son la causa clásica de tirones en Unity. Los presupuestos de picos de §13.2 no se cumplen sin "0 B/frame".
- **La sensación del multijugador:** cuánto tarda en salir el proyectil de ataque, cuánto dura su vuelo, cómo se celebra un KO, la cuenta atrás y el ritmo del final de partida.
- **Precarga del siguiente nivel durante la animación de victoria,** necesaria para cumplir los ≤ 500 ms.

**Arreglo exacto (añadido como §7.6):** dirección relativa a la pantalla, con el stick cuantizado en 4 sectores alineados con los ejes del tablero en pantalla y una opción de rotación en isometría. Pulsación → sonido ≤ 50 ms. 0 B de asignaciones del recolector por frame en partida. Resolver → proyectil ≤ 100 ms, vuelo de 400–600 ms, aviso de 3 s y KO con 300 ms de cámara lenta (desactivable). Precarga del siguiente nivel.

### 9. Métricas de vanidad o imposibles de medir

**Qué está mal.**
- *"Se domina en 100 horas"* y *"la distribución del rating tiene una cola superior con separación clara"* no se pueden verificar de forma útil.
- *"≥ 90 % nombra cada tipo de casilla en 5 s"*: los testers no saben los nombres inventados de las casillas, así que el test mide vocabulario, no legibilidad.
- *"Menciones en streams"*: no tiene fuente ni umbral.
- *"Unidades 40.000–80.000"*: no se deriva de nada.
- *"Deseados ≥ 30.000 en el Next Fest"* se presenta como objetivo base cuando es el escenario optimista para un primer juego en solitario.
- D1/D7/D30 con telemetría voluntaria tendrán un sesgo de autoselección: los que aceptan la telemetría son los más comprometidos.
- *"CCU de multijugador ≥ 300"* no dice si son humanos jugando juntos.

**Arreglo exacto.**
- Test de legibilidad = **identificación forzada**: la casilla se muestra 2 s y el tester elige entre 6 comportamientos. Objetivo ≥ 90 %.
- Las ventas se derivan de los deseados con heurísticas explícitas y escenarios (bajo / base / alto).
- Los deseados del Next Fest se dan en tramos: 7.000 (seguir), 15.000 (base) y 30.000 (optimista).
- Métricas que Steam da sin sesgo: tiempo de juego mediano de la demo, tasa de reembolsos, % de reseñas positivas y conversión de deseados.
- Multijugador: **% de partidas con ≥ 4 humanos**, espera mediana por modo y franja, y % de compradores que juegan ≥ 3 partidas de multijugador en su primera semana.
- Streams: horas vistas en Twitch (API pública) y número de creadores con ≥ 1 vídeo (lista manual).

### 10. El "inventario honesto" contradice al código

Comprobaciones puntuales contra el repositorio:

| Afirmación del PRD | Lo que dice el código | Gravedad |
|---|---|---|
| §6.2: la caída "gira 70° en 0,22 s y cae libre a 140°/s sin considerar las casillas vecinas" | Eso describe el commit `829575f`. El árbol de trabajo (sin commit) ya reescribió `Block.Fall()`: se inclina 1 rad (~57°) durante `BaseRollTime·(1+0,35·(L−1))+0,12 s`, cae con una gravedad de 46 y rebota si **una de las 8 esquinas** entra en una casilla (`Hits`). | Media: el PRD está desactualizado. Además, comprobar solo las 8 esquinas deja que aristas y caras atraviesen las casillas, así que R-02 ("0 frames de intersección") exige una prueba de caja orientada contra caja, no de esquinas. |
| §6.1: "las manías se abren al terminar el paquete requerido" | `Families.Requires` **no contiene** `mania6`…`mania12` ni `maestro`: están abiertas desde el principio. Los paquetes bloqueados son los "2", `troll`, `archipielago`, `travesia`, `mundial` e `imposible`. | Baja, pero demuestra que el inventario no se comprobó línea a línea. |
| §6.1: "una solución por nivel para los 45 paquetes"; R-01: "la CI reproduce los 4.114 niveles" | `Tools/solutions.json` no tiene soluciones para **`volcan` (20 niveles)** y tiene un paquete `mini` (100 soluciones) que no existe en `Resources/Levels`. Hay 4.094 de 4.114 niveles cubiertos. | Media: R-01 no puede pasar tal como está escrita. |
| §6.1: "un ejecutor automático las verifica" | `SolutionRunner` usa `FastMode`, que **se salta `BrittleTimer`** (casillas Q) y las esperas reales. La verificación no ejercita las mecánicas que dependen del tiempo. | Media: la palabra "verificado" es más débil de lo que parece. |
| §7.2: "cámara fija ortográfica-perspectiva (FOV 30°)" | `GameCamera`: `fieldOfView = 75f` (el valor por defecto de Godot) en los paquetes clásicos y ortográfica solo en los paquetes con alturas. | Media: el PRD presenta como existente algo que es un cambio. Un FOV de 75° distorsiona los bordes del tablero. |
| §6.1 Rendimiento y §14 Cloud: "el guardado pasó a JSON"; "Auto-Cloud de `progreso.json`"; conflicto "cristales gastados = máximo" | Solo `Progress` y `MyLevels` usan JSON. **`Shop` (compras, `gastados`, `todo_libre`) y `Options` siguen en `PlayerPrefs`**, que en Windows es el registro. Auto-Cloud no sincronizaría las compras, y `Shop.Buy` sigue escribiendo en `PlayerPrefs` en el hilo principal. | Alta para el lanzamiento: se pierden compras entre máquinas y se incumple el presupuesto de guardado de ≤ 2 ms. |
| §6.1 Idiomas: "más los nombres de nivel en inglés" | `Texts.json` tiene 298 cadenas y **1.487** nombres de nivel en inglés para 4.114 niveles. | Baja: hay que confirmar si los nombres se comparten o faltan traducciones. |
| §6.1: `GameController.cs` (1.372 líneas) | 1.379 en el árbol de trabajo. | Trivial. |
| §6.2: "Solo teclado" | Correcto: `Keyboard.current` y ninguna referencia a `Gamepad`. El paquete Input System 1.20 ya está instalado. | Coincide. |
| §6.1: precios de la tienda y fórmula de cristales | Coinciden con `Shop.cs`. | Coincide. |
| R-13: quitar "EDGE" de los textos | `desc_cumbres` lo confirma. Además el código usa `IsEdge`, `EdgeMode` y comentarios "like EDGE" en `Hud.RankOf`. No es público, pero conviene renombrarlo al extraer la Sim para que no aparezca en logs, archivos de mods ni repeticiones. | Baja. |

**Arreglo exacto:** se corrigió el §6 con estos datos, R-01 ahora exige soluciones para `volcan` y eliminar `mini`, R-02 exige una prueba de caja orientada y R-12 exige migrar `Shop` y `Options` a JSON antes de Steam Cloud.

---

## Problemas menores (no entran en el top 10, pero hay que arreglarlos)

- **Dos sistemas de rating** (Glicko-2 para el Duelo y OpenSkill para la Avalancha) es trabajo duplicado. OpenSkill cubre el 1v1 y las partidas de varios jugadores: se usa uno solo.
- **Las preguntas abiertas se asignan a "Legal", "Negocio" e "Ingeniería".** Son la misma persona. Hay que asignar un dueño real y un presupuesto de asesoría externa (marca y contratos).
- **El presupuesto de arte y audio (15.000–30.000 USD)** no incluye cápsula, tráiler, localización ni asesoría legal. Hay que añadir esas partidas.
- **"Mantener R 400 ms reinicia también el reloj del récord"** es una regla oculta que nadie va a descubrir. Debe mostrarse en la pantalla de pausa.
- **El índice de elegancia** para curar 300 niveles no está definido. La curación es trabajo de diseño con pruebas de juego, no un filtro automático. Al lanzamiento se pasa a unos 200 niveles.
- **"4.114 niveles"** no es argumento de venta para el público de puzles exigente (suena a relleno). En la página se habla de "200 puzles de autor y un archivo de miles de niveles clásicos".
- **Migración del progreso desde la versión de Godot/itch:** si nadie la ha pedido, se descarta.

---

## Resumen para el dueño

1. Cambia el nombre ya.
2. Prueba la diversión de la Avalancha contra bots antes de escribir código de red.
3. Diseña el multijugador para que funcione con 1 CCU (ecos, diarios asíncronos y eventos programados). Los humanos son un extra.
4. Steam P2P más un verificador de repeticiones, no un servidor autoritativo propio.
5. Demo gratuita permanente con Avalancha casual, para que sea el embudo y la fuente de ecos.
6. La página de Steam, en marzo de 2027. El lanzamiento, en marzo de 2028.
