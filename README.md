# Thin Ice

Juego de puzzle en Godot 4, en inglés y español: lleva el bloque de acero **parado** hasta el agujero del hielo sin que el hielo delgado se rompa bajo su peso. Tiene **16 paquetes y 526 niveles**, desde puzles puros hasta Cumbres, que revive el gameplay de *EDGE* (2008): cámara isométrica, escalones, plataformas que se mueven y prismas.

## Cómo se juega

- El bloque mide 1 × 1 × 2 y avanza **volteándose**: parado ocupa una casilla, acostado ocupa dos.
- Ganas cuando el bloque entra **parado** al agujero del hielo (el del filo que brilla).
- Si alguna parte del bloque queda sobre el agua, te caes.
- **Nieve:** nunca se rompe. **Hielo:** aguanta dos aterrizajes. **Grieta:** aguanta uno. Las casillas se rompen cuando el bloque se va de ellas.
- **Paredes:** no se pueden atravesar (en Puentes, Troll y Laboratorio).
- **Interruptor suave (O):** se activa con cualquier parte del bloque. **Interruptor pesado (X):** solo si el bloque cae parado encima. Cada vez que se pisan, abren o cierran sus **puentes (B)**. Algunos interruptores solo abren y otros solo cierran: si pisas el equivocado toca reiniciar o dar toda la vuelta.
- **Puente abierto (A):** empieza puesto y un interruptor lo puede hundir.
- **Frágil (naranja):** aguanta el bloque acostado, pero si lo paras encima se cae con todo.
- **Partidor (T):** parado encima, el bloque se parte en dos cubos. Se mueve uno a la vez y se vuelven a juntar al quedar lado a lado. Los cubos solo activan el interruptor suave.
- **Prisma (Y):** un cubito de luz que flota sobre la nieve. Se recoge pasando por encima con cualquier parte del bloque y hay que recogerlos todos antes del hoyo. Cada uno hace al bloque un poco más rápido.
- **Cumbres (el gameplay de EDGE):** el bloque es un cubo y la cámara es **isométrica** y lo sigue. El tablero tiene alturas: el cubo sube de a **un** escalón y cae a cualquier altura. Las **plataformas que se mueven** (aristas celestes) van y vienen solas por su ruta y llevan al cubo si está encima. Los **bloques fantasma** (aristas amarillas) aparecen al pisar su interruptor. Las torres altas son paisaje: no se suben.
- **Contra el reloj:** algunos niveles de Fácil, Intermedio y Difícil (uno de cada cuatro) tienen tiempo límite.
- Terminar en el par o menos da ★★★. Al final sale un **rango** como en EDGE: **S+** (par exacto a toda velocidad), **S**, **A**, **B** o **C**, según movimientos y tiempo.

## Controles

| Tecla | Acción |
|---|---|
| W A S D o flechas | Voltear el bloque (la cámara es fija). Si se pulsa mientras rueda, el movimiento queda guardado y sale apenas termina; si se deja presionada, sigue rodando |
| R | Reiniciar el nivel |
| F11 | Pantalla completa |
| Espacio | Cambiar de cubo (bloque partido) / siguiente nivel |
| Enter | Siguiente nivel |
| Esc | Pausa (Esc otra vez: menú principal) |

## Modos

Nombres cortos, como los paquetes de Flow Free. En el menú se elige el modo y luego el nivel (30 por página); cada nivel muestra sus estrellas y, al señalarlo, un dibujo del tablero y la mejor marca.

| Modo | Niveles | De qué va |
|---|---|---|
| **Fácil** | 40 | Solo nieve; uno de cada cuatro es contra el reloj |
| **Intermedio** | 40 | Hielo que se gasta, algunas grietas; uno de cada cuatro contra el reloj |
| **Difícil** | 40 | Hielo quebrado, sin segundas oportunidades; uno de cada cuatro contra el reloj |
| **Puentes** | 30 | Interruptores, puentes, el partidor y paredes (antes "Extensión") |
| **Laboratorio** | 46 | Todas las mecánicas, una por una, de más fácil a más difícil (antes "Pruebas Ian") |
| **Troll** | 30 | Casillas frágiles, interruptores de una sola vía y trampas |
| **Cumbres** | 30 | El gameplay de EDGE: cámara isométrica, escalones, plataformas que se mueven, bloques fantasma y prismas. Los 8 primeros son hechos a mano (el 8 imita el nivel del video) |
| **Prismas** | 30 | Recoge todos los prismas antes del hoyo |
| **Portales** | 30 | Parado sobre un portal sales por su pareja |
| **Pintura** | 30 | Pinta el bloque para abrir las puertas de ese color |
| **Resbaloso** | 30 | Hielo brillante: resbalas hasta frenar |
| **Deshielo** | 30 | Derrite hasta el último hielo: cada casilla una sola vez |
| **Forja** | 30 | La brasa encoge el bloque, la escarcha lo agranda, el hoyo pide un tamaño |
| **Manía 6×6** | 30 | Puzles puros en un tablero de 6×6 |
| **Manía 8×8** | 30 | Puzles puros en un tablero de 8×8 |
| **Manía 10×10** | 30 | Puzles puros en un tablero de 10×10 |
| **Mis niveles** | — | Los que haces en el modo creativo; se comparten con un código |

- En todos los paquetes los niveles van de más fácil a más difícil y el **par** es el camino más corto, sacado con un buscador que prueba todos los movimientos (`herramientas/` y los generadores de cada paquete).
- Los metales del bloque se desbloquean con las estrellas de todos los modos (45, 150, 330, 600 y 1000).
- El progreso se guarda por nombre de nivel: al renombrar o mover paquetes las estrellas y marcas se migran solas (`scripts/nombres_viejos.gd`).

## Inspiración

- **EDGE** (Mobigame, 2008): el cubo que trepa escalones, los prismas, el rango por tiempo y la sensación de ir siempre al borde. Ese tipo de juego desapareció y Cumbres es nuestra manera de revivirlo.
- **Bloxorz**: el bloque de 1×1×2 que se voltea, los interruptores y los puentes.
- **Flow Free**: paquetes cortos con nombre simple y los "Mania" por tamaño de tablero.

## Lo nuevo de esta versión

1. Paquete **Cumbres** (homenaje a EDGE): alturas, escalones y prismas.
2. Mecánica de **alturas**: columnas de varios pisos, el bloque sube de a uno y cae con peso.
3b. **Plataformas que se mueven** y llevan al cubo, **bloques fantasma** que aparecen con un interruptor y **cámara isométrica** que sigue al cubo (Cumbres).
3. Mecánica de **prismas**: recoger todos, cada uno acelera el bloque y suena más agudo.
5. **Rango S+/S/A/B/C** al terminar cada nivel.
6. **Movimiento fluido**: la flecha pulsada mientras rueda sale apenas termina; dejarla presionada hace al bloque seguir rodando.
7. Volteo un poco más rápido.
8. Paquetes **Prismas, Portales, Pintura, Resbaloso, Deshielo, Forja, Manía 6×6, 8×8 y 10×10** (270 niveles nuevos).
9. **Reto** repartido en Fácil, Intermedio y Difícil: uno de cada cuatro niveles es contra el reloj.
10. **Extensión → Puentes** y **Pruebas Ian → Laboratorio**, con nombres cortos para todos los modos.
11. Migración automática de estrellas y marcas al mover paquetes.
12. Menú de modos en **rejilla de 18 tarjetas** con la descripción debajo (ningún texto se sale).
13. Selección de niveles **por páginas** en vez de scroll.
14. **Dibujo chiquito del nivel** al señalarlo, con su par, su tiempo límite y su mejor marca.
15. En Ajustes, el bloque de la isla **se pinta del metal** que se está mirando.
16. Ajuste de **Gráficos** (auto / altos / bajos) con escala de resolución 3D.
17. Ajuste de **Nieve** (sí / no).
18. Las teclas explicadas en Ajustes.
19. Cambiar el idioma o borrar el progreso **ya no recarga la escena** (se traba menos).
20. El **hielo agrietado se distingue** de lejos (escarcha, hundido, fracturas anchas); el sano es liso.
21. Polvo de hielo al agrietarse una placa.
22. **Interruptores** azul (redondo, con aro) y naranja (de cruz) que se ven de lejos.
23. **Partículas redondas**: nieve, polvo, rocío y pedazos de hielo; nada de cuadritos.
24. Salpicadura nueva: columna, gotas de lado, rocío y dos ondas.
25. **Agua sin cuadros**: luz blanda de ruido, destellos sueltos, sin manchas de reflejo.
26. **Sombra** del bloque más definida, con la luz desde arriba a la derecha.
27. HUD: el nombre del nivel se corta con puntos suspensivos; los avisos largos se parten en dos líneas.
28. HUD: contador de prismas.
29. Sonido nuevo: campanita del prisma.
30. Tiempo límite visible en la lista de niveles (⏱).
31. Umbrales de metales ajustados a los 526 niveles.
32. Generadores y buscadores de solución para cada paquete nuevo, y prueba automática que juega los 526 niveles.

## Renderizador y web

El proyecto usa el renderizador **Compatibility** (OpenGL), que es el que funciona al exportar a web. Todo lo nuevo se probó pensando en eso: shaders sin texturas, partículas de CPU y nada de SSAO, SSR ni niebla volumétrica. Si alguien mete un shader pesado, hay que probarlo con Compatibility antes de subirlo.

## Estética: acero sobre hielo delgado

La idea del juego en una imagen: **un bloque de acero macizo avanzando de noche sobre placas de hielo que flotan en agua negra, bajo una aurora.** El bloque pesa; el hielo apenas aguanta. Todo el aspecto sale de ahí.

- **El bloque** es una pieza de acero con las aristas biseladas, cepillado a lo largo, más claro donde roza y con una línea grabada que brilla en cada punta (`materiales/metal.gdshader`). No se deforma al caer: se asienta. Los metales se desbloquean con estrellas (acero, cobre, titanio, oro, cromo y hierro negro).
- **Las placas** son losas biseladas (`scripts/bisel.gd`): nieve compacta arriba con destellos que cambian con el ángulo, cantos de hielo que se oscurecen hacia abajo y grietas de verdad cuando les queda un golpe (`materiales/losa.gdshader`).
- **La meta** es un agujero en el hielo con agua negra adentro y un filo de luz del color de la aurora.
- **La noche**: cielo con estrellas, vía láctea y dos cortinas de aurora (`materiales/cielo.gdshader`); agua oscura que refleja la aurora a lo lejos (`materiales/agua.gdshader`); una luz suave en el agua debajo del tablero, como si el hielo la dejara pasar. Cada modo tiene su aurora (`scripts/ambiente.gd`).
- **La interfaz** casi no tiene cajas: texto blanco con sombra suave sobre el juego, Unbounded para títulos y números y Sora para el resto. El menú tiene de fondo la misma noche en 3D con una isla y el bloque (`scripts/vitrina.gd`).
- **Las columnas** de Cumbres son la misma losa estirada hacia abajo, con el canto degradado en todo el alto; los prismas son cubitos biselados con luz propia que giran y recorren el arcoíris.
- **El hielo agrietado se nota**: la placa se escarcha, se hunde un pelo y le salen fracturas anchas con el filo blanco; el hielo sano es liso y azul.
- **Rendimiento**: el 3D se dibuja a lo sumo a 1920 de ancho (en una pantalla Retina se dibujaba cuatro veces más grande de lo necesario). Se cambia en Ajustes → Gráficos.

Todo es shader y geometría hecha en código: no hay texturas descargadas. Funciona con el renderizador Compatibility.

## Referencias

Videos en inglés (2025-2026) que usamos para la estética, la interfaz y la sensación del juego. Las texturas no salen de ningún pack: todo se hizo con shaders siguiendo estas técnicas.

**Luz y ambiente**
- [How to Make Your Godot 4 Scenes Look Better – WorldEnvironment and Lighting Guide (Godot 4.6)](https://www.youtube.com/watch?v=JpqmxcFoAtU)
- [Godot Baked LightMaps – Make Your Scenes Beautiful (Godot 4.6)](https://www.youtube.com/watch?v=P8gaK8O6VFg)
- [Make your game look nicer using LUTs in Godot 4](https://www.youtube.com/watch?v=I-MPiZ7lvcE)

**Cielo y aurora**
- [Godot Night Sky Shader – cielo nocturno hecho solo con matemática](https://www.youtube.com/watch?v=y-gjOMfRH2o)
- [Godot shader: Aurora Borealis (Godot 4.3)](https://www.youtube.com/watch?v=hkaKiDbJWhA)

**Agua y hielo**
- [Stylized Animated Water in Godot Tutorial – ithappy](https://www.youtube.com/watch?v=8NxaIVT3J5s)
- [How to make Super Mario Sunshine style water shader in Godot](https://www.youtube.com/watch?v=U20foZ_axG4)
- [Godot Realistic Water Shader](https://www.youtube.com/watch?v=Ohu2SQ18Ogk)
- [Godot Ice VFX](https://www.youtube.com/watch?v=JO__tSVVjuE)

**Interfaz**
- [How to Make Your Games UI Look 10x Better (temas en Godot)](https://www.youtube.com/watch?v=5ek3e423sHw)
- [Stop Using Default UI Theme in Godot](https://www.youtube.com/watch?v=gcWyeOdkrD8)
- [Godot UI, theming and layout: getting started with modular UI](https://www.youtube.com/watch?v=zIQGKe5DC_Q)
- [Your Godot UI Is Boring. Fix It in ONE Line](https://www.youtube.com/watch?v=uQNBTToA_LI)

**Sensación de juego**
- [Your Game is a Lemon – JUICE IT! (GodotCon Boston 2026)](https://www.youtube.com/watch?v=HbO2A83m2A4)
- [Godot 4.6 Tweens: Adding Juice to Your Game](https://www.youtube.com/watch?v=V7wv01CJ41c)
- [Make Your Godot Game 10x Better by Adding Game Juice](https://www.youtube.com/watch?v=Y1AzjkE49xs)

**Páginas de assets**
- [Free 3D Scenes For Download! (Poly Haven Collections)](https://www.youtube.com/watch?v=l02bpbSMeNs)
- [Free Godot game kits from Kenney.nl y otros assets gratis](https://www.youtube.com/watch?v=grJ8niZpGI8)

### Créditos

- Letras: [Unbounded](https://github.com/googlefonts/unbounded) y [Sora](https://github.com/sora-xor/sora-font), licencia SIL Open Font License (`fuentes/OFL-*.txt`). Las estrellas usan un pedacito de DejaVu Sans (`fuentes/LICENCIA-DejaVu.txt`).

## Música y volumen

La música de fondo es `musica/calma.ogg` (piano suave y pad, casi 5 minutos, en bucle). Se generó con código, igual que los efectos, así que no tiene derechos de autor de terceros (`python3 herramientas/generar_musica.py`, necesita numpy y ffmpeg).

- `scripts/musica.gd` es un autoload llamado `Musica`: sigue sonando al pasar del menú al juego y se repite sola.
- Hay dos buses de audio (`default_bus_layout.tres`): **Musica** y **Efectos**. Los sonidos de `sonidos.gd` van al bus Efectos.
- Para el control de volumen de opciones: `Musica.poner_volumen_musica(valor)` y `Musica.poner_volumen_efectos(valor)`, con valores de 0.0 a 1.0. Se guardan solos en `user://ajustes.cfg`. Para leerlos: `Musica.volumen_musica()` y `Musica.volumen_efectos()`.
- Para agregar otra canción: ponerla en `musica/` (`.ogg` o `.mp3`) y añadir su ruta a `PISTAS` en `musica.gd`. Anotar autor, licencia y enlace en `CREDITOS.md`.

## Equipo

Cada integrante trabaja en su rama y todo se fusiona en `main`.

| Integrante | Rama | Se encarga de |
|---|---|---|
| Matheus Aponte | `rama-matheus` | Niveles Intermedios, Pitch Deck e itch.io |
| Ian Di Filippo | `rama-ian` | Mecánicas nuevas, Cumbres y Puentes |
| Juan Coba | `rama-coba` | Shaders, ambiente y música |
| Stephanie Ortiz | `rama-stephanie` | Interfaz y pruebas (QA) |

## Estado y pendientes

### Matheus

- [x] HUD separado en `scripts/hud.gd`
- [x] Botón y paquete Intermedio
- [x] 5 niveles Intermedios escritos, con el par verificado
- [ ] Probar los niveles 2 a 5 jugándolos
- [x] Subir los cambios y fusionarlos en `main` (desbloquea a Ian y Stephanie)
- [x] Pitch
- [ ] Página de itch.io
- [x] Reto, Extensión y Troll con 30 niveles cada uno, con el par verificado
- [ ] Probar los niveles nuevos jugándolos
- [x] Códigos para compartir niveles de Mis niveles
- [x] Nombres nuevos de los niveles, una región por modo
- [x] Referencias en video en el README
- [x] Alturas y escalones (la mecánica de Cumbres), rango S/A/B/C
- [x] Paquetes Prismas, Resbaloso, Deshielo, Forja y los tres Manía
- [x] Rendimiento: escala 3D y menú sin recargar
- [ ] Probar Cumbres jugándolo de punta a punta

### Ian

- [x] Interruptor suave y pesado, con puentes
- [x] Bloque que se divide en dos (partidor T)
- [x] Niveles de Extensión (6 en total)
- [x] Cámara fija para todos los niveles
- [x] Casilla frágil, puente abierto e interruptores que solo abren o solo cierran
- [x] Niveles Troll (6 en total)
- [x] Fácil, Intermedio y Difícil con 30 niveles cada uno, con el par verificado
- [x] Pack Pruebas Ian: derretir todo, hielo resbaloso, portales y colores
- [ ] Probar el pack Pruebas Ian jugándolo
- [x] Interruptores y puentes en Fácil, Intermedio y Difícil
- [x] Mando, pantalla completa y progreso guardado por nombre de nivel
- [x] El bloque cambia de tamaño (brasa y escarcha)
- [x] Caída con física, hielo que flota, zoom de la muerte y aviso de Atascado
- [x] Modo creativo: editor de niveles y pack Mis niveles
- [x] Mejor marca por nivel (movimientos y tiempo)
- [x] Estética nueva: bloque de acero, placas biseladas, noche polar con aurora
- [x] HUD sin cajas, menú con fondo 3D y letras nuevas
- [x] Prismas (homenaje a EDGE) y movimiento fluido con cola de teclas
- [x] Hielo agrietado que se distingue, interruptores azul y naranja
- [x] Paquetes Portales, Pintura y Cumbres; menú nuevo con páginas y miniaturas
- [x] Plataformas que se mueven y bloques fantasma (Cumbres al estilo EDGE)

### Coba

- [ ] Recuperar el shader de hielo cristal (hoy no se usa)
- [x] Distinguir el hielo de la grieta
- [x] Mejorar agua, cielo e iluminación
- [x] Música de fondo con licencia libre
- [x] Cielo de un color distinto en cada modo
- [x] Colores del bloque que se desbloquean con estrellas
- [x] Partículas redondas, salpicadura nueva y agua sin cuadros
- [x] El rango al terminar
- [x] Reparto de Reto en los tres modos y migración del progreso
- [ ] Música distinta para Cumbres

### Stephanie

- [x] Menú principal y selector de dificultad
- [x] Selector de niveles
- [x] Pantallas de victoria y pausa
- [x] Pantalla de derrota con botones
- [x] Menú que cabe en cualquier ventana, con un color por modo
- [x] Victoria con mejor marca y aviso de récord
- [x] HUD y opciones (idioma y volumen)
- [ ] Pruebas de todo el juego (los 526 niveles pasan la prueba automática; falta jugarlos a mano)

### Por decidir en grupo

- ~~Publicar en itch.io como descarga de Windows o para jugar en el navegador~~ Decidido: el juego usa Compatibility, así que se publica para jugar en el navegador.

## Sonidos

Hay seis efectos de sonido (`golpe`, `volteo`, `grieta`, `rotura`, `salpicadura` y `estrella`). Los generó **Claude** (Anthropic) con código, sin grabaciones ni bancos de sonido. El script queda en el repo para volver a crearlos (hoy regenera cinco: `grieta.wav` no está incluido):

```bash
python3 herramientas/generar_sonidos.py
```

Este fue el pedido que se le hizo a Claude:

> Necesito los efectos de sonido para Thin Ice, un puzzle 3D en Godot donde un bloque de hielo se voltea sobre casillas de nieve y hielo. Quiero cinco sonidos cortos, suaves y "family friendly": un golpe seco cuando el bloque aterriza, un soplido leve cuando se voltea, hielo que se quiebra en pedacitos cuando una casilla se rompe, una salpicadura con burbujitas cuando el bloque cae al agua, y un arpegio alegre cuando llega a la meta. Créalos con un script de Python que no necesite librerías extra, para poder regenerarlos cuando queramos.

Claude no es colaborador del repo ni sube commits: cada integrante sube su trabajo desde su propia cuenta.
