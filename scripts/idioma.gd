class_name Idioma
extends RefCounted

# TEXTOS DEL JUEGO EN INGLÉS Y ESPAÑOL. EL JUEGO EMPIEZA EN INGLÉS Y SE CAMBIA EN AJUSTES.
# EL IDIOMA ELEGIDO SE GUARDA EN user://ajustes.cfg (EL MISMO ARCHIVO DEL VOLUMEN)
# USO: Idioma.t("jugar")  ->  "Play" o "Jugar"

const RUTA := "user://ajustes.cfg"
const IDIOMAS := ["en", "es"]

static var codigo := ""

const TEXTOS := {
	# MENÚ
	"lema": ["A puzzle on ice that cracks", "Un puzzle de hielo que se rompe"],
	"jugar": ["Play", "Jugar"],
	"ajustes": ["Settings", "Ajustes"],
	"salir": ["Quit", "Salir"],
	"volver": ["Back", "Volver"],
	"elige_modo": ["Choose a mode", "Elige un modo"],
	"elige_nivel": ["Choose a level", "Elige un nivel"],
	"idioma": ["Language", "Idioma"],
	"nombre_idioma": ["English", "Español"],
	"musica": ["Music", "Música"],
	"efectos": ["Sounds", "Sonidos"],
	# MODOS (NOMBRES CORTOS, COMO LOS PAQUETES DE FLOW FREE) Y DE QUÉ VA CADA UNO
	"facil": ["Easy", "Fácil"],
	"intermedio": ["Medium", "Intermedio"],
	"dificil": ["Hard", "Difícil"],
	"puentes": ["Bridges", "Puentes"],
	"troll": ["Troll", "Troll"],
	"portales": ["Portals", "Portales"],
	"pintura": ["Paint", "Pintura"],
	"resbaloso": ["Slippery", "Resbaloso"],
	"resbaloso2": ["Slippery Mania", "Resbaloso Manía"],
	"deshielo": ["Meltdown", "Deshielo"],
	"deshielo2": ["Meltdown Mania", "Deshielo Manía"],
	"deshielo3": ["Meltdown Jumbo", "Deshielo Jumbo"],
	"puentes2": ["Bridges Mania", "Puentes Manía"],
	"pintura2": ["Paint Mania", "Pintura Manía"],
	"portales2": ["Portals Mania", "Portales Manía"],
	"forja2": ["Forge Mania", "Forja Manía"],
	"prismas2": ["Prisms Mania", "Prismas Manía"],
	"cumbres2": ["Peaks Mania", "Cumbres Manía"],
	"maestro": ["Classic Master", "Clásico Maestro"],
	"relampago": ["Lightning", "Relámpago"],
	"travesia": ["Journey", "Travesía"],
	"mundial": ["World Mania", "Manía Mundial"],
	"imposible": ["Impossible", "Imposible"],
	"forja": ["Forge", "Forja"],
	"tutorial": ["Tutorial", "Tutorial"],
	"tutorial_bloque": ["Block", "Bloque"],
	"tutorial_cubo": ["Cube", "Cubo"],
	"tutorial_pro": ["How to be a pro", "Cómo ser pro"],
	"fam_tutorial": ["Tutorial", "Tutorial"],
	"desc_tutorial_bloque": ["The 2-long block: rolling, standing, and every special square", "El bloque de dos: rodar, pararse y cada casilla especial"],
	"desc_tutorial_cubo": ["The cube: steps, magnets and every trick of Adventure", "El cubo: escalones, imanes y cada truco de Aventura"],
	"desc_tutorial_pro": ["The block turns that pros use to finish in few moves", "Los giros del bloque que usan los pros para terminar en pocos movimientos"],
	"despegue": ["Liftoff", "Despegue"],
	"quiebre": ["Breakpoint", "Quiebre"],
	"rebote": ["Rebound", "Rebote"],
	"expedicion": ["Expedition", "Expedición"],
	"agarre": ["Grip", "Agarre"],
	"sombra": ["Shadow", "Sombra"],
	"aventura": ["Adventure Mania", "Aventura Manía"],
	"cumbres": ["Peaks", "Cumbres"],
	"imanes": ["Magnets", "Imanes"],
	"imanes2": ["Magnets Mania", "Imanes Manía"],
	"archipielago": ["Archipelago", "Archipiélago"],
	"prismas": ["Prisms", "Prismas"],
	"mania6": ["6×6 Mania", "Manía 6×6"],
	"mania7": ["7×7 Mania", "Manía 7×7"],
	"mania8": ["8×8 Mania", "Manía 8×8"],
	"mania9": ["9×9 Mania", "Manía 9×9"],
	"mania10": ["10×10 Mania", "Manía 10×10"],
	"mania12": ["12×12 Mania", "Manía 12×12"],
	"desc_facil": ["Snow and a little ice, some against the clock", "Nieve y algo de hielo, algunos contra el reloj"],
	"desc_intermedio": ["Ice that wears out", "Hielo que se gasta"],
	"desc_dificil": ["Cracked ice, no second chances", "Hielo quebrado, sin segundas oportunidades"],
	"desc_puentes": ["Switches and bridges", "Interruptores y puentes"],
	"desc_troll": ["Traps everywhere", "Trampas por todos lados"],
	"desc_portales": ["Teleport from portal to portal", "Teletranspórtate de portal en portal"],
	"desc_pintura": ["Paint the block to open doors", "Pinta el bloque para abrir puertas"],
	"desc_resbaloso": ["Shiny ice: you slide until you stop", "Hielo brillante: resbalas hasta frenar"],
	"desc_resbaloso2": ["Huge rinks full of pillars", "Pistas enormes llenas de pilares"],
	"desc_deshielo": ["Melt every piece of ice", "Derrite hasta el último hielo"],
	"desc_deshielo2": ["Bigger lakes, much longer routes", "Lagos más grandes, recorridos mucho más largos"],
	"desc_deshielo3": ["Giant lakes for the patient", "Lagos gigantes para los pacientes"],
	"desc_puentes2": ["More switches, more bridges, bigger maps", "Más interruptores, más puentes, mapas más grandes"],
	"desc_pintura2": ["Three colors and many doors", "Tres colores y muchas puertas"],
	"desc_portales2": ["Portal mazes with false doors", "Laberintos de portales con puertas falsas"],
	"desc_forja2": ["Shrink and grow many times", "Encoge y crece muchas veces"],
	"desc_prismas2": ["Many prisms on big boards", "Muchos prismas en tableros grandes"],
	"desc_cumbres2": ["Long climbs and fast platforms", "Subidas largas y plataformas rápidas"],
	"desc_mundial": ["The hardest of every mode, mixed", "Lo más difícil de cada modo, mezclado"],
	"desc_imposible": ["The longest levels of every mode", "Los niveles más largos de cada modo"],
	"desc_maestro": ["Long classic boards", "Tableros clásicos largos"],
	"desc_relampago": ["Short levels of every mode", "Niveles cortos de todos los modos"],
	"desc_travesia": ["Medium levels of every mode, mixed", "Niveles medianos de todos los modos, mezclados"],
	# MODOS (GRUPOS DE PAQUETES) Y DE QUÉ VA CADA UNO
	"fam_clasico": ["Classic", "Clásico"],
	"fam_puentes": ["Bridges", "Puentes"],
	"fam_resbaloso": ["Slippery", "Resbaloso"],
	"fam_deshielo": ["Meltdown", "Deshielo"],
	"fam_pintura": ["Paint", "Pintura"],
	"fam_portales": ["Portals", "Portales"],
	"fam_forja": ["Forge", "Forja"],
	"fam_prismas": ["Prisms", "Prismas"],
	"fam_aventura": ["Adventure", "Aventura"],
	"fam_cumbres": ["Peaks", "Cumbres"],
	"fam_especial": ["Special", "Especiales"],
	"desc_fam_clasico": ["Roll the block into the hole", "Lleva el bloque hasta el hoyo"],
	"desc_fam_puentes": ["Switches, bridges and traps", "Interruptores, puentes y trampas"],
	"desc_fam_resbaloso": ["Ice you slide on", "Hielo en el que resbalas"],
	"desc_fam_deshielo": ["Melt every piece of ice", "Derrite todo el hielo"],
	"desc_fam_pintura": ["Colors that open doors", "Colores que abren puertas"],
	"desc_fam_portales": ["From portal to portal", "De portal en portal"],
	"desc_fam_forja": ["Change the size of the block", "Cambia el tamaño del bloque"],
	"desc_fam_prismas": ["Pick up every prism", "Recoge todos los prismas"],
	"desc_fam_aventura": ["Climb, hang, shrink and dodge the dark cube", "Trepa, cuélgate, encógete y esquiva al cubo oscuro"],
	"desc_despegue": ["Every trick of the cube, one by one, then all together", "Todos los trucos del cubo, uno por uno y después juntos"],
	"desc_quiebre": ["Floors that fall: think the order, or run", "Pisos que se caen: piensa el orden, o corre"],
	"desc_rebote": ["Arrows that push you, for and against", "Flechas que te empujan, a favor y en contra"],
	"desc_expedicion": ["Island maps: run, ride and cross to the right", "Mapas de islas: corre, súbete y cruza hacia la derecha"],
	"desc_agarre": ["Hang from tall columns and ride tall platforms", "Cuélgate de columnas altas y viaja en plataformas altas"],
	"desc_sombra": ["One or many dark cubes block you and press switches", "Uno o muchos cubos oscuros te tapan y pisan interruptores"],
	"desc_aventura": ["Two or three tricks in every level", "Dos o tres trucos en cada nivel"],
	"desc_fam_cumbres": ["A cube that climbs, and magnets", "Un cubo que trepa, e imanes"],
	"desc_fam_especial": ["Everything mixed, and the impossible", "Todo mezclado, y lo imposible"],
	"paquetes_palabra": ["packs", "paquetes"],
	"cerrado": ["Locked", "Cerrado"],
	"termina_antes": ["Finish %s first", "Termina primero %s"],
	# TIENDA
	"tienda": ["Shop", "Tienda"],
	"tienda_ayuda": ["Every star you win gives you a crystal ❄", "Cada estrella que ganas te da un cristal ❄"],
	"clase_metal": ["Block", "Bloque"],
	"clase_estela": ["Trail", "Estela"],
	"clase_cielo": ["Sky", "Cielo"],
	"estela_nada": ["None", "Ninguna"],
	"estela_nieve": ["Snow", "Nieve"],
	"estela_chispas": ["Sparks", "Chispas"],
	"estela_morada": ["Magnetic", "Magnética"],
	"estela_arcoiris": ["Rainbow", "Arcoíris"],
	"cielo_normal": ["Mode's own", "El del modo"],
	"cielo_esmeralda": ["Emerald", "Esmeralda"],
	"cielo_atardecer": ["Sunset", "Atardecer"],
	"cielo_medianoche": ["Midnight", "Medianoche"],
	"cielo_rosado": ["Pink dawn", "Alba rosada"],
	"comprar": ["Buy", "Comprar"],
	"tuyo": ["Owned", "Tuyo"],
	"te_faltan": ["You need %d more crystals", "Te faltan %d cristales"],
	"desc_piel_acero": ["The classic block. Brushed steel.", "El bloque de siempre. Acero cepillado."],
	"desc_piel_cobre": ["Warm copper that shines at the edges.", "Cobre cálido que brilla en las aristas."],
	"desc_piel_titanio": ["Blue titanium, cold as the lake.", "Titanio azul, frío como el lago."],
	"desc_piel_oro": ["Solid gold. For those who finish everything.", "Oro macizo. Para los que terminan todo."],
	"desc_piel_cromo": ["A mirror-bright chrome block.", "Un bloque de cromo brillante como un espejo."],
	"desc_piel_hierro": ["Dark, heavy iron.", "Hierro oscuro y pesado."],
	"desc_estela_nada": ["The block rolls clean, without a trail.", "El bloque rueda limpio, sin estela."],
	"desc_estela_nieve": ["Little snow puffs every time you roll.", "Copitos de nieve cada vez que ruedas."],
	"desc_estela_chispas": ["Golden sparks, like hot metal.", "Chispas doradas, como metal al rojo."],
	"desc_estela_morada": ["The purple dust of the magnets.", "El polvo morado de los imanes."],
	"desc_estela_arcoiris": ["Every color at once.", "Todos los colores a la vez."],
	"desc_cielo_normal": ["Each mode keeps its own aurora.", "Cada modo con su propia aurora."],
	"desc_cielo_esmeralda": ["A green aurora over every level.", "Una aurora verde sobre todos los niveles."],
	"desc_cielo_atardecer": ["Orange and pink, like the end of the day.", "Naranja y rosa, como al final del día."],
	"desc_cielo_medianoche": ["A deep blue night sky.", "Un cielo azul profundo de medianoche."],
	"desc_cielo_rosado": ["Soft pink and violet light.", "Luz suave rosada y violeta."],
	"poner": ["Use", "Usar"],
	"puesto": ["In use", "En uso"],
	"todo_libre_si": ["everything unlocked", "todo desbloqueado"],
	"desbloquear": ["Unlock", "Unlock"],
	"desc_forja": ["The block shrinks and grows", "El bloque se encoge y crece"],
	"desc_cumbres": ["A cube that climbs steps, like EDGE", "Un cubo que sube escalones, como EDGE"],
	"desc_imanes": ["Stick to the purple walls instead of falling", "Pégate a las paredes moradas en vez de caer"],
	"desc_imanes2": ["Long climbs around many magnets", "Subidas largas alrededor de muchos imanes"],
	"desc_archipielago": ["Island maps joined by magnet walls", "Mapas de islas unidas por paredes de imán"],
	"desc_prismas": ["Collect every prism before the hole", "Recoge todos los prismas antes del hoyo"],
	"desc_mania6": ["Pure puzzles on a 6×6 board", "Puzles puros en un tablero de 6×6"],
	"desc_mania7": ["Pure puzzles on a 7×7 board", "Puzles puros en un tablero de 7×7"],
	"desc_mania8": ["Pure puzzles on an 8×8 board", "Puzles puros en un tablero de 8×8"],
	"desc_mania9": ["Pure puzzles on a 9×9 board", "Puzles puros en un tablero de 9×9"],
	"desc_mania10": ["Pure puzzles on a 10×10 board", "Puzles puros en un tablero de 10×10"],
	"desc_mania12": ["Pure puzzles on a 12×12 board", "Puzles puros en un tablero de 12×12"],
	"mios": ["My levels", "Mis niveles"],
	"desc_mios": ["Build your own", "Crea los tuyos"],
	"editor": ["Test", "Prueba"],
	# MODO CREATIVO
	"creativo": ["Creative mode", "Modo creativo"],
	"ed_nombre": ["Level name", "Nombre del nivel"],
	"ed_nieve": ["Snow", "Nieve"],
	"ed_hielo": ["Ice (holds 2)", "Hielo (aguanta 2)"],
	"ed_grieta": ["Crack (holds 1)", "Grieta (aguanta 1)"],
	"ed_fragil": ["Fragile", "Frágil"],
	"ed_pared": ["Wall", "Pared"],
	"ed_resbaloso": ["Slippery", "Resbaloso"],
	"ed_brasa": ["Ember (shrinks)", "Brasa (encoge)"],
	"ed_escarcha": ["Frost (grows)", "Escarcha (crece)"],
	"ed_inicio": ["Start", "Inicio"],
	"ed_meta": ["Hole", "Hoyo"],
	"ed_borrar": ["Erase", "Borrar"],
	"ed_probar": ["Test", "Probar"],
	"ed_guardar": ["Save", "Guardar"],
	"ed_limpiar": ["Clear", "Limpiar"],
	"ed_hoyo": ["Hole size: %s", "El hoyo pide: %s"],
	"ed_cualquiera": ["any", "cualquiera"],
	"ed_ayuda": ["Left click paints, right click erases. Beat your level to save it", "Clic izquierdo pinta, clic derecho borra. Gana tu nivel para poder guardarlo"],
	"ed_falta": ["It needs exactly one start and one hole", "Hace falta exactamente un inicio y un hoyo"],
	"ed_ganado": ["Beaten in %d moves: ready to save", "Ganado en %d movimientos: ya se puede guardar"],
	"crear_nivel": ["Create level", "Crear nivel"],
	"borrar_nivel": ["Delete", "Borrar"],
	"desc_ajustes": ["Sound, screen, language", "Sonido, pantalla, idioma"],
	"mejor": ["best: %d moves, %d:%02d", "mejor: %d movimientos, %d:%02d"],
	"op_sacudida": ["Screen shake", "Sacudida de cámara"],
	"op_camara_lenta": ["Slow motion", "Cámara lenta"],
	"op_presentacion": ["First-time hints", "Pistas la primera vez"],
	"pres_meta": ["Reach the hole!", "¡Llega al hoyo!"],
	"pres_J": ["Arrows push you!", "¡Las flechas te empujan!"],
	"pres_O": ["Step on the switch!", "¡Pisa el interruptor!"],
	"pres_X": ["Stand up on the cross!", "¡Párate de pie en la cruz!"],
	"pres_U": ["Stick to the magnet!", "¡Pégate al imán!"],
	"pres_F": ["Don't stand on orange!", "¡No te pares en lo naranja!"],
	"pres_H": ["Blue ice: two hits!", "¡Hielo azul: dos golpes!"],
	"pres_G": ["Cracked ice: just one!", "¡Hielo rajado: uno solo!"],
	"pres_R": ["Shiny ice: you slide!", "¡Hielo brillante: resbalas!"],
	"pres_W": ["Portals take you over!", "¡El portal te lleva!"],
	"pres_C": ["Paint opens doors!", "¡La pintura abre puertas!"],
	"pres_D": ["Embers shrink you!", "¡La brasa te achica!"],
	"pres_E": ["Frost makes you grow!", "¡La escarcha te alarga!"],
	"pres_T": ["It splits you in two!", "¡Te parte en dos!"],
	"pres_Y": ["Grab the prism!", "¡Agarra el prisma!"],
	"pres_Q": ["It falls when you leave!", "¡Se cae cuando te bajas!"],
	"pres_movil": ["Ride the platform!", "¡Súbete a la plataforma!"],
	"pres_oscuro": ["Watch the dark cube!", "¡Ojo con el cubo oscuro!"],
	"op_nieve": ["Snow", "Nieve"],
	"op_calidad": ["Graphics", "Gráficos"],
	"calidad_auto": ["Auto", "Auto"],
	"calidad_alta": ["High", "Altos"],
	"calidad_baja": ["Low", "Bajos"],
	"niveles_palabra": ["levels", "niveles"],
	"teclas_ayuda": ["Arrows or WASD move  ·  hold to keep rolling  ·  R restart  ·  Esc pause  ·  M mute", "Flechas o WASD mueven  ·  mantén para seguir rodando  ·  R reiniciar  ·  Esc pausa  ·  M silenciar"],
	"borrar_progreso": ["Reset progress", "Borrar progreso"],
	"borrar_seguro": ["Sure? Click again to erase", "¿Seguro? Otro clic lo borra todo"],
	"siguiente": ["Next level", "Siguiente nivel"],
	"reintentar": ["Retry", "Otra vez"],
	"menu": ["Menu", "Menú"],
	"resumen": ["%d moves   ·   %d:%02d", "%d movimientos   ·   %d:%02d"],
	"nuevo_record": ["★ NEW RECORD ★", "★ NUEVO RÉCORD ★"],
	"rango": ["rank", "rango"],
	"teclas": ["R  restart   ·   Esc  pause", "R  reiniciar   ·   Esc  pausa"],
	"color_bloque": ["Block metal", "Metal del bloque"],
	"pide_estrellas": ["needs ★ %d", "pide ★ %d"],
	"piel_acero": ["Steel", "Acero"],
	"piel_cobre": ["Copper", "Cobre"],
	"piel_titanio": ["Titanium", "Titanio"],
	"piel_oro": ["Gold", "Oro"],
	"piel_cromo": ["Chrome", "Cromo"],
	"piel_hierro": ["Black iron", "Hierro negro"],
	"copiar_codigo": ["Copy code", "Copiar código"],
	"importar_codigo": ["Import code", "Importar código"],
	"codigo_copiado": ["Code copied: paste it to a friend", "Código copiado: pégaselo a un amigo"],
	"codigo_malo": ["The clipboard has no valid level code", "En el portapapeles no hay un código de nivel válido"],
	"codigo_listo": ["Level imported!", "¡Nivel importado!"],
	"h_movimientos": ["moves", "movimientos"],
	"h_tiempo": ["TIME", "TIEMPO"],
	"h_restante": ["TIME LEFT", "QUEDA"],
	"h_mejor": ["best %d · %d:%02d", "mejor %d · %d:%02d"],
	"h_par": ["par %d", "par %d"],
	"h_reiniciar": ["restart", "reiniciar"],
	"h_pausa": ["pause", "pausa"],
	"sin_niveles": ["No levels yet. Create the first one!", "Todavía no hay niveles. ¡Crea el primero!"],
	# HUD
	"nivel_de": ["Level %d / %d", "Nivel %d / %d"],
	"volteos": ["Moves: %d   (par: %d)", "Volteos: %d   (par: %d)"],
	"te_caiste": ["You fell!\nPress R to restart", "¡Te caíste!\nPulsa R para reiniciar"],
	"atascado": ["Stuck!\nPress R to restart", "¡Atascado!\nPulsa R para reiniciar"],
	"sin_tiempo": ["Time's up!\nPress R to try again", "¡Se acabó el tiempo!\nPulsa R para reintentar"],
	"llevar_parado": ["Bring the block STANDING into the hole", "Lleva el bloque PARADO hasta el hoyo"],
	"contra_reloj": ["Beat the clock! You have %d:%02d", "¡Contra el reloj!  Tienes %d:%02d"],
	# PRUEBAS IAN
	"msg_derretir": ["Melt ALL the ice before going into the hole", "Derrite TODO el hielo antes de entrar al hoyo"],
	"msg_resbaloso": ["Shiny ice: you slide until something stops you", "Hielo brillante: resbalas hasta que algo te frene"],
	"msg_portal": ["Stand on a portal to come out through its pair", "Párate en un portal para salir por su pareja"],
	"msg_color": ["Paint the block to open the doors of that color", "Pinta el bloque para abrir las puertas de ese color"],
	"msg_interruptor": ["Step on the round switch to raise the bridge", "Pisa el interruptor redondo para subir el puente"],
	"msg_pesado": ["The cross switch only works with the block STANDING on it", "El interruptor de cruz solo funciona con el bloque PARADO encima"],
	"msg_tamano": ["Embers melt the block, frost makes it grow. The hole only takes the right size", "La brasa derrite el bloque y la escarcha lo hace crecer. El hoyo solo acepta el tamaño justo"],
	"tamano": ["Size: %d   ·   the hole needs: %d", "Tamaño: %d   ·   el hoyo pide: %d"],
	"no_cabe": ["Wrong size for the hole!", "¡Ese tamaño no entra en el hoyo!"],
	"msg_prismas": ["Collect every prism before going into the hole", "Recoge todos los prismas antes de entrar al hoyo"],
	"msg_prismas_edge": ["Prisms are optional, but you need them all for 3 stars", "Los prismas son opcionales, pero sin todos no hay 3 estrellas"],
	"faltan_prismas": ["%d prisms missing!", "¡Faltan %d prismas!"],
	"prismas_listos": ["All prisms! Go to the hole", "¡Todos los prismas! Ve al hoyo"],
	"msg_imanes": ["Purple columns are magnets: roll off next to one and you stick to its side", "Las columnas moradas son imanes: si sales al vacío junto a una, te quedas pegado a su costado"],
	"msg_quebradiza": ["Red-orange floor breaks: once you step off, it falls", "El piso naranja rojizo es quebradizo: cuando te bajas, se cae"],
	"msg_empujador": ["Yellow arrows push you one square the way they point", "Las flechas amarillas te empujan una casilla hacia donde apuntan"],
	"msg_mini": ["Pink shrinks you: tiny, you fit in tunnels and climb walls. Green makes you big again", "El rosado te encoge: chiquito cabes en los túneles y trepas paredes. El verde te devuelve tu tamaño"],
	"msg_trepar": ["Tiny, you climb walls of any height. But you're too light for switches", "Chiquito trepas paredes de cualquier alto. Pero pesas muy poco para los interruptores"],
	"msg_colgar": ["Roll into a tall column or a tall platform to hang from its side. Any other arrow lets go", "Rueda contra una columna o plataforma alta y te agarras de su costado. Cualquier otra flecha te suelta"],
	"msg_oscuro": ["The dark cube walks on its own: it blocks the way and presses switches", "El cubo oscuro anda solo: tapa el paso y pisa interruptores"],
	"x_parado": ["The cross switch only works with the block standing on it", "El interruptor de cruz solo se activa con el bloque parado encima"],
	"mantener": ["HOLD %s!", "¡MANTÉN %s!"],
	"msg_correr": ["Red-orange floor crumbles under you: don't stop! Hold the arrow to run", "El piso naranja se deshace bajo tus pies: ¡no te detengas! Mantén la flecha para correr"],
	"msg_oscuros": ["Many dark cubes: watch their routes before you go", "Muchos cubos oscuros: mira sus recorridos antes de pasar"],
	"msg_expedicion": ["Island maps: the camera follows you. Hold the arrow on the crumbling paths!", "Mapas de islas: la cámara te sigue. ¡Mantén la flecha en los pasillos que se rompen!"],
	"msg_archipielago": ["Stick to the magnet walls to cross from island to island", "Pégate a las paredes de imán para cruzar de isla en isla"],
	"msg_hielo": ["Blue ice holds two landings: on the third it breaks", "El hielo azul aguanta dos golpes: al tercero se rompe"],
	"msg_grieta": ["Cracked ice holds just one: once you leave it, it's gone", "El hielo rajado aguanta uno solo: cuando te vas, se rompe"],
	"msg_partir": ["The purple square splits the block in two: SPACE switches cube; put them side by side to join them", "La casilla morada parte el bloque en dos: ESPACIO cambia de cubo; ponlos lado a lado para juntarlos"],
	"msg_pro_ritmo": ["Standing or lying lengthwise you cover 2 squares: in a 1-wide path you stand up again only every 3", "Parado o acostado a lo largo avanzas 2 casillas: en un pasillo de una casilla solo vuelves a quedar parado cada 3"],
	"msg_pro_un_paso": ["To move ONE square and end standing: lie down to the side, roll along, stand back up", "Para avanzar UNA sola casilla y quedar parado: acuéstate hacia un lado, rueda de costado y vuelve a pararte"],
	"msg_pro_esquina": ["At corners, arrive lying along the new path: arriving upright leaves you a square short or long", "En las esquinas, llega acostado a lo largo del nuevo pasillo: si llegas parado te sobra o te falta una casilla"],
	"msg_pro_carril": ["Lying sideways you move just one square: use it to change lanes without losing the rhythm", "Acostado de costado avanzas una sola casilla: úsalo para cambiar de carril sin perder el ritmo"],
	"msg_pro_planear": ["Pros think backwards: see how you must reach the hole (standing) and count from there", "Los pros piensan al revés: miran cómo tienen que llegar al hoyo (parados) y cuentan desde ahí"],
	"msg_cumbres": ["You're a cube: climb one step at a time, drop from anywhere, grab the prisms", "Eres un cubo: sube de a un escalón, cae desde donde sea y recoge los prismas"],
	"controles": ["R restart   ·   F11 fullscreen", "R reiniciar   ·   F11 pantalla completa"],
	"pantalla": ["Fullscreen", "Pantalla completa"],
	"si": ["On", "Sí"],
	"no": ["Off", "No"],
	"faltan": ["Ice left: %d", "Hielo que falta: %d"],
	"ayuda_mover": ["Use W A S D or the arrows to flip the block", "Usa  W A S D  o las flechas para voltear el bloque"],
	"espacio_cubo": ["Space switches cube", "Espacio cambia de cubo"],
	"musica_vol": ["Music: %s    ( -  +  M )", "Música: %s    ( -  +  M )"],
	"silenciada": ["muted", "silenciada"],
	# VICTORIA Y PAUSA
	"lo_lograste": ["Level complete!", "¡Lo lograste!"],
	"pulsa_espacio": ["Press Space to continue", "Pulsa Espacio para seguir"],
	"pausa": ["Paused", "Pausa"],
	"continuar": ["Resume", "Continuar"],
	"reiniciar": ["Restart level", "Reiniciar nivel"],
	"menu_principal": ["Main menu", "Menú principal"],
	"esc_otra_vez": ["Esc again: main menu", "Esc otra vez: menú principal"],
}

# NOMBRES DE LOS NIVELES EN INGLÉS (EN LOS ARCHIVOS DE NIVELES ESTÁN EN ESPAÑOL)
const NIVELES_EN := {
	"Primera huella": "First footprint", "Orilla": "Shoreline", "Remolino": "Eddy",
	"Rompeolas": "Breakwater", "Recodo": "The bend", "Ensenada": "Inlet",
	"Tres islotes": "Three islets", "Istmo": "Isthmus", "Arco de nieve": "Snow arch",
	"Vaivén": "Back and forth", "Muelle viejo": "Old pier", "Nieve nueva": "Fresh snow",
	"Dos orillas": "Two shores", "Terrazas": "Terraces", "Paso del norte": "North passage",
	"Bahía quieta": "Still bay", "Cabo largo": "Long cape", "Península": "Peninsula",
	"Islote": "Islet", "Tierra firme": "Solid ground", "Costa quebrada": "Jagged coast",
	"Encrucijada": "Crossroads", "Ventisca": "Blizzard", "El faro": "The lighthouse",
	"Archipiélago": "Archipelago", "Estrecho": "Strait", "Herradura": "Horseshoe",
	"Media luna": "Half moon", "Acantilado": "Cliff", "Fin de la costa": "Land's end",
	"Primer hielo": "First ice", "Pisada leve": "Light step", "Escarcha": "Hoarfrost",
	"Lago dormido": "Sleeping lake", "Dos pasadas": "Two passes", "Superficie": "Surface",
	"Poza helada": "Frozen pool", "Primera fisura": "First fissure", "Témpano": "Ice floe",
	"Hielo que cede": "Yielding ice", "Bifurcación": "The fork", "Puente de hielo": "Ice bridge",
	"Sin red": "No net", "Una sola pasada": "Single pass", "Pasos contados": "Counted steps",
	"Río dormido": "Sleeping river", "Lengua de glaciar": "Glacier tongue", "Azul profundo": "Deep blue",
	"Aliento frío": "Cold breath", "Camino de vidrio": "Glass path", "Doble capa": "Double layer",
	"Deshielo": "Thaw", "Orilla norte": "North shore", "Iceberg": "Iceberg",
	"Cristales": "Crystals", "Espejo": "Mirror", "Invierno largo": "Long winter",
	"Bajo cero": "Below zero", "Ventanas de hielo": "Ice windows", "Última capa": "Last layer",
	"Red de grietas": "Web of cracks", "El centro": "The center", "Crujido": "Creak",
	"Telaraña": "Spiderweb", "Sendero único": "Only path", "Vidrio roto": "Broken glass",
	"Una oportunidad": "One chance", "Grietas viejas": "Old cracks", "Fisuras": "Fissures",
	"Suelo frágil": "Fragile ground", "Mil grietas": "A thousand cracks", "Paso en falso": "Misstep",
	"Reacción en cadena": "Chain reaction", "Puente quebrado": "Broken bridge", "Mosaico": "Mosaic",
	"A la deriva": "Adrift", "El abismo": "The abyss", "Hielo gastado": "Worn ice",
	"Bajo presión": "Under pressure", "Agua negra": "Black water", "Cuarteado": "Crazed",
	"Tormenta": "Storm", "Polo norte": "North pole", "Cuenta exacta": "Exact count",
	"La fractura": "The fracture", "Noche polar": "Polar night", "Sin margen": "No margin",
	"Rompehielos": "Icebreaker", "Todo o nada": "All or nothing", "Corazón del hielo": "Heart of the ice",
	"Primer viento": "First wind", "Dos caminos": "Two roads", "El rodeo": "The long way",
	"Sin regreso": "No return", "Frente frío": "Cold front", "Cuenta regresiva": "Countdown",
	"Contrarreloj": "Against the clock", "Ráfaga": "Gust", "Sin tiempo": "Out of time",
	"Último segundo": "Last second", "Reloj de arena": "Hourglass", "Prisa helada": "Frozen hurry",
	"Blanco total": "Whiteout", "Minuto final": "Final minute", "Tic tac": "Tick tock",
	"Viento en contra": "Headwind", "Vuelta rápida": "Quick lap", "Ojo de la tormenta": "Eye of the storm",
	"Paso ligero": "Light pace", "Granizo": "Hail", "Cronómetro": "Stopwatch",
	"Segundos contados": "Counted seconds", "Al límite": "On the edge", "Sin respiro": "Breathless",
	"Torbellino": "Whirlwind", "Relámpago": "Lightning", "Por un pelo": "By a hair",
	"Tiempo extra": "Overtime", "Ventarrón": "Gale", "Calma": "Calm",
	"Primer interruptor": "First switch", "Todo el peso": "Full weight", "Uno tras otro": "One after another",
	"Dos mitades": "Two halves", "Engranaje": "Gearwork", "Pasillos de servicio": "Service corridors",
	"Doble puente": "Double bridge", "Botón escondido": "Hidden button", "Paso cerrado": "Closed passage",
	"Separados": "Apart", "Interruptor lejano": "Distant switch", "Peso justo": "Just enough weight",
	"Uno abre, otro pasa": "One opens, one passes", "Cruce de puentes": "Bridge crossing", "Dos botones": "Two buttons",
	"La compuerta": "The sluice gate", "Trabajo en equipo": "Teamwork", "Puente levadizo": "Drawbridge",
	"Circuito": "Circuit", "Por partes": "Piece by piece", "Cadena": "Chain",
	"Contrapeso": "Counterweight", "Cada uno a lo suyo": "Each on its own", "Palanca": "Lever",
	"Interruptor doble": "Double switch", "Reencuentro": "Reunion", "El desvío largo": "The long detour",
	"Esclusa": "Canal lock", "Mitad y mitad": "Half and half", "Tres llaves": "Three keys",
	"Hielo naranja": "Orange ice", "Falso atajo": "False shortcut", "Islas": "Islands",
	"Punto sin retorno": "Point of no return", "Laberinto": "Labyrinth", "La cruz": "The cross",
	"No confíes": "Don't trust it", "A un paso": "One step away", "Advertencia": "Warning",
	"Suelo traicionero": "Treacherous ground", "Espejismo": "Mirage", "La trampa": "The trap",
	"Sin salida": "Dead end", "Pisa con cuidado": "Tread carefully", "Hielo podrido": "Rotten ice",
	"Engaño": "Deception", "Callejón": "Alley", "Error fatal": "Fatal error",
	"Duda": "Doubt", "Cebo": "Bait", "Paciencia": "Patience",
	"Laberinto naranja": "Orange maze", "Doble filo": "Double edge", "Hielo mentiroso": "Lying ice",
	"Último error": "Last mistake", "Imposible": "Impossible", "Casi imposible": "Nearly impossible",
	"Fe ciega": "Blind faith", "Sin piedad": "No mercy", "La última trampa": "The last trap",
	"Derrite todo": "Melt it all", "Sin dejar rastro": "No trace", "Hasta el último": "To the last one",
	"Ni una gota": "Not a drop", "Camino único": "Single path", "Deshielo total": "Total thaw",
	"Tierra quemada": "Scorched earth", "Todo se va": "Nothing remains", "El gran deshielo": "The great thaw",
	"Primer resbalón": "First slip", "Choca y frena": "Hit and stop", "Pista de hielo": "Ice rink",
	"Patinazo": "Skid", "Sin frenos": "No brakes", "Curling": "Curling",
	"Billar helado": "Frozen billiards", "Derrape": "Drift", "Pista olímpica": "Olympic rink",
	"Del otro lado": "The other side", "Salto doble": "Double jump", "Tres portales": "Three portals",
	"Atajo violeta": "Violet shortcut", "Solo ida": "One way", "Puertas gemelas": "Twin gates",
	"Salto triple": "Triple jump", "Red de portales": "Portal network", "Agujero de gusano": "Wormhole",
	"Paso rojo": "Red passage", "Dos colores": "Two colors", "Pinta y pasa": "Paint and pass",
	"Tres luces": "Three lights", "Pigmento": "Pigment", "Mezcla": "Blend",
	"Aurora": "Aurora", "Tres pinturas": "Three paints", "Espectro": "Spectrum",
	"Derretido": "Melted", "Más largo": "Longer", "Ligero": "Lightweight",
	"Cambio de talla": "Size change", "Fundición": "Smelting", "Forja": "Forge",
	"Talla única": "One size", "Frío y calor": "Hot and cold", "Temple": "Tempering",
	"Tres tallas": "Three sizes",
	# NIVELES DE LOS PAQUETES NUEVOS
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	"El botón": "The button",
	"Ritmo": "Rhythm", "Un solo paso": "A single step", "La esquina": "The corner", "Cambio de carril": "Lane change", "Al revés": "Backwards",
	
	"Hielo azul": "Blue ice", "Hielo rajado": "Cracked ice",
	
	
	
	
	
	
	"¡Corre!": "Run!", "Sombras": "Shadows",
	
	
	
	
	
	
	"Despertar": "Awakening", "Ruta de prismas": "Prism route", "Chiquito": "Tiny", "Trepador": "Climber", "Agárrate": "Hold on", "La sombra": "The shadow",
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	"Paso morado": "Purple step", "Giro frío": "Cold turn", "Nudo eterno": "Eternal knot",
	"Risco antiguo": "Ancient crag", "Cubo silencioso": "Silent cube", "Laberinto salvaje": "Wild maze", "Sendero alto": "High trail",
	"Giro inverso": "Inverse turn", "Nudo gemelo": "Twin knot", "Vértice helado": "Frozen vertex", "Borde dorado": "Golden edge",
	"Laberinto secreto": "Secret maze", "Sendero vivo": "Living trail", "Horizonte negro": "Black horizon", "Polo profundo": "Deep pole",
	
	"Pilar salvaje": "Wild pillar", "Bloque alto": "High block", "Camino bajo": "Low path", "Glaciar doble": "Double glacier",
	"Campo helado": "Frozen field", "Hierro dorado": "Golden iron", "Norte antiguo": "Ancient north", "Eje silencioso": "Silent axis",
	
	"Vértice oculto": "Hidden vertex", "Borde perdido": "Lost edge", "Pilar quieto": "Still pillar", "Bloque roto": "Broken block", "Camino torcido": "Twisted path", "Glaciar lejano": "Distant glacier", "Témpano secreto": "Secret floe", "Lago vivo": "Living lake", "Río negro": "Black river", "Faro blanco": "White lighthouse", "Valle profundo": "Deep valley", "Monte inverso": "Inverse mount", "Risco gemelo": "Twin crag", "Cubo helado": "Frozen cube", "Laberinto dorado": "Golden maze", "Sendero antiguo": "Ancient trail", "Horizonte silencioso": "Silent horizon", "Polo alto": "High pole", "Campo bajo": "Low field", "Hierro doble": "Double iron", "Norte morado": "Purple north", "Eje frío": "Cold axis", "Cristal eterno": "Eternal crystal", "Arco oculto": "Hidden arch", "Puente perdido": "Lost bridge", "Muro quieto": "Still wall", "Salto roto": "Broken leap", "Paso torcido": "Twisted step", "Giro lejano": "Distant turn", "Nudo secreto": "Secret knot", "Vértice vivo": "Living vertex", "Borde negro": "Black edge", "Pilar blanco": "White pillar", "Bloque profundo": "Deep block", "Camino inverso": "Inverse path", "Glaciar gemelo": "Twin glacier", "Témpano helado": "Frozen floe", "Lago dorado": "Golden lake", "Río antiguo": "Ancient river", "Faro silencioso": "Silent lighthouse", "Valle salvaje": "Wild valley", "Monte alto": "High mount", "Risco bajo": "Low crag", "Cubo doble": "Double cube", "Laberinto morado": "Purple maze", "Sendero frío": "Cold trail", "Horizonte eterno": "Eternal horizon", "Polo perdido": "Lost pole", "Campo quieto": "Still field", "Hierro roto": "Broken iron", "Norte torcido": "Twisted north", "Eje lejano": "Distant axis", "Cristal secreto": "Secret crystal", "Arco vivo": "Living arch",
	"Horizonte bajo": "Low horizon", "Polo morado": "Purple pole", "Campo frío": "Cold field", "Hierro eterno": "Eternal iron", "Norte oculto": "Hidden north", "Eje perdido": "Lost axis", "Cristal quieto": "Still crystal", "Arco roto": "Broken arch", "Puente torcido": "Twisted bridge", "Muro lejano": "Distant wall", "Salto secreto": "Secret leap", "Paso vivo": "Living step", "Giro negro": "Black turn", "Nudo blanco": "White knot", "Vértice profundo": "Deep vertex", "Borde inverso": "Inverse edge", "Pilar gemelo": "Twin pillar", "Bloque helado": "Frozen block", "Camino dorado": "Golden path", "Glaciar antiguo": "Ancient glacier", "Témpano silencioso": "Silent floe", "Eje antiguo": "Ancient axis", "Cristal silencioso": "Silent crystal", "Arco salvaje": "Wild arch", "Puente alto": "High bridge", "Muro bajo": "Low wall", "Lago salvaje": "Wild lake", "Río alto": "High river", "Faro bajo": "Low lighthouse", "Valle doble": "Double valley", "Monte morado": "Purple mount", "Risco frío": "Cold crag", "Cubo eterno": "Eternal cube", "Laberinto oculto": "Hidden maze", "Sendero perdido": "Lost trail", "Hierro helado": "Frozen iron", "Norte dorado": "Golden north", "Horizonte quieto": "Still horizon", "Polo torcido": "Twisted pole", "Campo lejano": "Distant field", "Hierro secreto": "Secret iron", "Norte vivo": "Living north", "Polo inverso": "Inverse pole", "Campo gemelo": "Twin field", "Eje negro": "Black axis", "Cristal blanco": "White crystal", "Arco profundo": "Deep arch", "Puente inverso": "Inverse bridge", "Muro gemelo": "Twin wall", "Laberinto vivo": "Living maze", "Sendero negro": "Black trail", "Horizonte blanco": "White horizon", "Salto helado": "Frozen leap", "Paso dorado": "Golden step", "Giro antiguo": "Ancient turn", "Nudo silencioso": "Silent knot", "Cubo secreto": "Secret cube", "Vértice salvaje": "Wild vertex", "Borde alto": "High edge", "Pilar bajo": "Low pillar", "Bloque doble": "Double block", "Camino morado": "Purple path", "Glaciar frío": "Cold glacier", "Témpano eterno": "Eternal floe", "Lago oculto": "Hidden lake", "Río perdido": "Lost river", "Faro quieto": "Still lighthouse", "Valle roto": "Broken valley", "Monte torcido": "Twisted mount", "Risco lejano": "Distant crag",
	"Pilar antiguo": "Ancient pillar", "Bloque silencioso": "Silent block", "Camino salvaje": "Wild path", "Río morado": "Purple river", "Glaciar alto": "High glacier", "Témpano bajo": "Low floe", "Lago doble": "Double lake", "Faro frío": "Cold lighthouse", "Valle eterno": "Eternal valley", "Monte oculto": "Hidden mount", "Risco perdido": "Lost crag", "Cubo quieto": "Still cube", "Laberinto roto": "Broken maze", "Sendero torcido": "Twisted trail", "Horizonte lejano": "Distant horizon", "Polo vivo": "Living pole", "Campo negro": "Black field", "Hierro blanco": "White iron", "Norte profundo": "Deep north", "Glaciar negro": "Black glacier", "Témpano blanco": "White floe", "Lago profundo": "Deep lake", "Río inverso": "Inverse river", "Faro gemelo": "Twin lighthouse", "Valle helado": "Frozen valley", "Monte dorado": "Golden mount", "Eje inverso": "Inverse axis", "Cristal gemelo": "Twin crystal", "Arco helado": "Frozen arch", "Puente dorado": "Golden bridge", "Pilar lejano": "Distant pillar", "Bloque secreto": "Secret block", "Camino vivo": "Living path", "Muro antiguo": "Ancient wall", "Salto silencioso": "Silent leap", "Paso salvaje": "Wild step", "Giro alto": "High turn", "Salto eterno": "Eternal leap", "Paso oculto": "Hidden step", "Giro perdido": "Lost turn", "Nudo quieto": "Still knot", "Vértice roto": "Broken vertex", "Borde torcido": "Twisted edge", "Nudo bajo": "Low knot", "Vértice doble": "Double vertex", "Borde morado": "Purple edge", "Pilar frío": "Cold pillar", "Bloque eterno": "Eternal block", "Camino oculto": "Hidden path", "Glaciar perdido": "Lost glacier", "Témpano quieto": "Still floe", "Lago roto": "Broken lake", "Río torcido": "Twisted river", "Faro lejano": "Distant lighthouse", "Valle secreto": "Secret valley", "Campo antiguo": "Ancient field", "Norte salvaje": "Wild north", "Cristal bajo": "Low crystal", "Puente morado": "Purple bridge", "Monte vivo": "Living mount", "Risco negro": "Black crag", "Cubo blanco": "White cube", "Laberinto profundo": "Deep maze", "Sendero inverso": "Inverse trail", "Horizonte gemelo": "Twin horizon", "Polo dorado": "Golden pole", "Hierro silencioso": "Silent iron", "Eje alto": "High axis", "Arco doble": "Double arch", "Muro frío": "Cold wall",
	"Campo inverso": "Inverse field", "Hierro gemelo": "Twin iron", "Norte helado": "Frozen north", "Eje dorado": "Golden axis", "Cristal antiguo": "Ancient crystal", "Arco silencioso": "Silent arch", "Puente salvaje": "Wild bridge", "Muro alto": "High wall", "Salto bajo": "Low leap", "Paso doble": "Double step", "Giro morado": "Purple turn", "Nudo frío": "Cold knot", "Vértice eterno": "Eternal vertex", "Borde oculto": "Hidden edge", "Pilar perdido": "Lost pillar", "Bloque quieto": "Still block", "Camino roto": "Broken path", "Glaciar torcido": "Twisted glacier", "Témpano lejano": "Distant floe", "Lago secreto": "Secret lake", "Río vivo": "Living river", "Faro negro": "Black lighthouse", "Valle blanco": "White valley", "Horizonte frío": "Cold horizon", "Polo oculto": "Hidden pole", "Campo perdido": "Lost field", "Hierro quieto": "Still iron", "Norte roto": "Broken north", "Eje torcido": "Twisted axis", "Cristal lejano": "Distant crystal", "Arco secreto": "Secret arch", "Puente vivo": "Living bridge", "Muro negro": "Black wall", "Salto blanco": "White leap", "Paso profundo": "Deep step", "Monte profundo": "Deep mount", "Risco inverso": "Inverse crag", "Cubo gemelo": "Twin cube", "Sendero dorado": "Golden trail", "Horizonte antiguo": "Ancient horizon", "Polo salvaje": "Wild pole", "Campo alto": "High field", "Hierro bajo": "Low iron", "Norte doble": "Double north", "Eje morado": "Purple axis", "Cristal frío": "Cold crystal", "Arco eterno": "Eternal arch", "Puente oculto": "Hidden bridge", "Muro perdido": "Lost wall", "Salto quieto": "Still leap", "Paso roto": "Broken step", "Giro torcido": "Twisted turn", "Nudo lejano": "Distant knot", "Valle silencioso": "Silent valley", "Monte salvaje": "Wild mount", "Risco alto": "High crag", "Laberinto doble": "Double maze", "Sendero morado": "Purple trail", "Vértice secreto": "Secret vertex", "Borde vivo": "Living edge", "Pilar negro": "Black pillar", "Bloque blanco": "White block", "Camino profundo": "Deep path", "Témpano gemelo": "Twin floe", "Glaciar inverso": "Inverse glacier", "Río dorado": "Golden river", "Faro antiguo": "Ancient lighthouse", "Cubo bajo": "Low cube",
	"Norte secreto": "Secret north", "Eje vivo": "Living axis", "Cristal negro": "Black crystal", "Arco blanco": "White arch", "Puente profundo": "Deep bridge", "Muro inverso": "Inverse wall", "Salto gemelo": "Twin leap", "Paso helado": "Frozen step", "Giro dorado": "Golden turn", "Nudo antiguo": "Ancient knot", "Vértice silencioso": "Silent vertex", "Borde salvaje": "Wild edge", "Pilar alto": "High pillar", "Bloque bajo": "Low block", "Camino doble": "Double path", "Glaciar morado": "Purple glacier", "Témpano frío": "Cold floe", "Lago eterno": "Eternal lake", "Río oculto": "Hidden river", "Faro perdido": "Lost lighthouse", "Valle quieto": "Still valley", "Monte roto": "Broken mount", "Risco torcido": "Twisted crag", "Cubo lejano": "Distant cube",
	
	"Cristal salvaje": "Wild crystal", "Arco alto": "High arch", "Giro eterno": "Eternal turn", "Puente bajo": "Low bridge", "Muro doble": "Double wall", "Salto morado": "Purple leap", "Borde quieto": "Still edge", "Paso frío": "Cold step", "Nudo oculto": "Hidden knot", "Vértice perdido": "Lost vertex", "Camino lejano": "Distant path", "Río blanco": "White river", "Faro profundo": "Deep lighthouse", "Monte gemelo": "Twin mount", "Polo bajo": "Low pole", "Hierro morado": "Purple iron", "Muro roto": "Broken wall", "Bloque inverso": "Inverse block", "Lago antiguo": "Ancient lake", "Pilar roto": "Broken pillar", "Bloque torcido": "Twisted block", "Cubo dorado": "Golden cube", "Horizonte salvaje": "Wild horizon", "Glaciar secreto": "Secret glacier", "Lago negro": "Black lake", "Eje eterno": "Eternal axis", "Giro secreto": "Secret turn", "Monte bajo": "Low mount", "Témpano vivo": "Living floe", "Valle inverso": "Inverse valley", "Norte frío": "Cold north", "Arco perdido": "Lost arch", "Risco helado": "Frozen crag", "Laberinto antiguo": "Ancient maze", "Sendero silencioso": "Silent trail", "Puente quieto": "Still bridge", "Salto torcido": "Twisted leap", "Paso lejano": "Distant step", "Glaciar helado": "Frozen glacier", "Valle alto": "High valley", "Cubo morado": "Purple cube", "Laberinto frío": "Cold maze", "Hierro torcido": "Twisted iron", "Puente blanco": "White bridge", "Salto inverso": "Inverse leap", "Campo doble": "Double field", "Cristal oculto": "Hidden crystal", "Vértice negro": "Black vertex", "Borde blanco": "White edge", "Cristal vivo": "Living crystal", "Borde silencioso": "Silent edge", "Pilar profundo": "Deep pillar", "Horizonte oculto": "Hidden horizon", "Arco negro": "Black arch", "Muro profundo": "Deep wall", "Nudo vivo": "Living knot", "Témpano dorado": "Golden floe", "Río silencioso": "Silent river", "Risco doble": "Double crag", "Sendero eterno": "Eternal trail", "Polo quieto": "Still pole", "Eje secreto": "Secret axis", "Paso gemelo": "Twin step", "Nudo dorado": "Golden knot", "Faro salvaje": "Wild lighthouse", "Giro helado": "Frozen turn", "Vértice antiguo": "Ancient vertex", "Camino gemelo": "Twin path", "Campo roto": "Broken field", "Norte lejano": "Distant north",
	"Pilar helado": "Frozen pillar", "Camino antiguo": "Ancient path", "Monte frío": "Cold mount", "Polo gemelo": "Twin pole", "Témpano salvaje": "Wild floe", "Lago perdido": "Lost lake", "Horizonte profundo": "Deep horizon", "Borde gemelo": "Twin edge", "Glaciar silencioso": "Silent glacier", "Faro doble": "Double lighthouse", "Polo lejano": "Distant pole", "Salto dorado": "Golden leap", "Río quieto": "Still river", "Cubo vivo": "Living cube", "Valle torcido": "Twisted valley", "Monte lejano": "Distant mount", "Sendero blanco": "White trail", "Río bajo": "Low river", "Hierro vivo": "Living iron", "Muro helado": "Frozen wall", "Bloque dorado": "Golden block", "Lago alto": "High lake", "Risco eterno": "Eternal crag", "Horizonte roto": "Broken horizon", "Borde bajo": "Low edge", "Bloque morado": "Purple block", "Faro roto": "Broken lighthouse", "Risco secreto": "Secret crag", "Laberinto negro": "Black maze", "Laberinto perdido": "Lost maze", "Puente gemelo": "Twin bridge", "Sendero quieto": "Still trail", "Norte negro": "Black north", "Eje blanco": "White axis", "Paso antiguo": "Ancient step", "Vértice alto": "High vertex", "Pilar doble": "Double pillar", "Témpano oculto": "Hidden floe", "Valle morado": "Purple valley", "Cubo oculto": "Hidden cube", "Campo secreto": "Secret field", "Arco inverso": "Inverse arch", "Giro silencioso": "Silent turn", "Nudo salvaje": "Wild knot", "Cristal profundo": "Deep crystal", "Camino frío": "Cold path", "Glaciar eterno": "Eternal glacier",
	"Nudo negro": "Black knot", "Risco morado": "Purple crag", "Cubo frío": "Cold cube", "Laberinto eterno": "Eternal maze", "Sendero oculto": "Hidden trail", "Salto lejano": "Distant leap", "Paso secreto": "Secret step", "Giro vivo": "Living turn", "Faro alto": "High lighthouse", "Valle bajo": "Low valley", "Monte doble": "Double mount", "Hierro lejano": "Distant iron", "Puente roto": "Broken bridge", "Muro torcido": "Twisted wall", "Campo torcido": "Twisted field", "Eje oculto": "Hidden axis", "Cristal perdido": "Lost crystal", "Arco quieto": "Still arch", "Norte eterno": "Eternal north", "Polo roto": "Broken pole", "Horizonte inverso": "Inverse horizon", "Polo helado": "Frozen pole", "Campo dorado": "Golden field", "Hierro antiguo": "Ancient iron", "Norte silencioso": "Silent north", "Eje salvaje": "Wild axis", "Cristal alto": "High crystal", "Arco bajo": "Low arch", "Puente doble": "Double bridge", "Muro morado": "Purple wall", "Salto frío": "Cold leap", "Paso eterno": "Eternal step", "Giro oculto": "Hidden turn", "Nudo perdido": "Lost knot", "Vértice quieto": "Still vertex", "Borde roto": "Broken edge", "Cubo antiguo": "Ancient cube", "Laberinto silencioso": "Silent maze", "Sendero salvaje": "Wild trail", "Horizonte perdido": "Lost horizon", "Risco vivo": "Living crag", "Cubo negro": "Black cube", "Laberinto blanco": "White maze", "Sendero profundo": "Deep trail", "Faro inverso": "Inverse lighthouse", "Valle gemelo": "Twin valley", "Monte helado": "Frozen mount", "Risco dorado": "Golden crag", "Río roto": "Broken river", "Faro torcido": "Twisted lighthouse", "Valle lejano": "Distant valley", "Monte secreto": "Secret mount", "Témpano negro": "Black floe", "Lago blanco": "White lake", "Río profundo": "Deep river", "Hierro frío": "Cold iron", "Lago quieto": "Still lake", "Glaciar vivo": "Living glacier", "Campo morado": "Purple field", "Bloque lejano": "Distant block", "Camino secreto": "Secret path", "Témpano perdido": "Lost floe", "Pilar torcido": "Twisted pillar", "Río salvaje": "Wild river", "Polo doble": "Double pole", "Bloque frío": "Cold block", "Camino eterno": "Eternal path", "Glaciar oculto": "Hidden glacier", "Borde doble": "Double edge", "Pilar morado": "Purple pillar", "Paso silencioso": "Silent step", "Giro salvaje": "Wild turn", "Nudo alto": "High knot", "Vértice bajo": "Low vertex", "Muro dorado": "Golden wall", "Salto antiguo": "Ancient leap", "Arco gemelo": "Twin arch", "Puente helado": "Frozen bridge", "Lago silencioso": "Silent lake", "Glaciar dorado": "Golden glacier", "Témpano antiguo": "Ancient floe", "Eje profundo": "Deep axis", "Cristal inverso": "Inverse crystal", "Camino helado": "Frozen path", "Hierro negro": "Black iron", "Norte blanco": "White north", "Pilar inverso": "Inverse pillar", "Bloque gemelo": "Twin block", "Horizonte alto": "High horizon", "Borde profundo": "Deep edge", "Campo vivo": "Living field", "Vértice blanco": "White vertex", "Horizonte torcido": "Twisted horizon", "Polo secreto": "Secret pole",
	"Témpano morado": "Purple floe", "Lago frío": "Cold lake", "Río eterno": "Eternal river", "Faro oculto": "Hidden lighthouse", "Valle perdido": "Lost valley", "Monte quieto": "Still mount", "Risco roto": "Broken crag", "Cubo torcido": "Twisted cube", "Laberinto lejano": "Distant maze", "Sendero secreto": "Secret trail", "Horizonte vivo": "Living horizon", "Polo blanco": "White pole", "Campo profundo": "Deep field", "Hierro inverso": "Inverse iron", "Norte gemelo": "Twin north", "Eje helado": "Frozen axis", "Cristal dorado": "Golden crystal", "Arco antiguo": "Ancient arch", "Puente silencioso": "Silent bridge", "Muro salvaje": "Wild wall", "Salto alto": "High leap", "Paso bajo": "Low step", "Giro doble": "Double turn", "Nudo morado": "Purple knot", "Vértice frío": "Cold vertex", "Borde eterno": "Eternal edge", "Pilar oculto": "Hidden pillar", "Bloque perdido": "Lost block", "Camino quieto": "Still path", "Glaciar roto": "Broken glacier", "Témpano torcido": "Twisted floe", "Lago lejano": "Distant lake", "Río secreto": "Secret river", "Faro vivo": "Living lighthouse", "Valle negro": "Black valley", "Monte blanco": "White mount", "Risco profundo": "Deep crag", "Cubo inverso": "Inverse cube", "Laberinto gemelo": "Twin maze", "Sendero helado": "Frozen trail", "Horizonte dorado": "Golden horizon", "Polo silencioso": "Silent pole", "Campo salvaje": "Wild field", "Hierro alto": "High iron", "Norte bajo": "Low north", "Eje doble": "Double axis", "Cristal morado": "Purple crystal", "Arco frío": "Cold arch", "Puente eterno": "Eternal bridge", "Muro oculto": "Hidden wall", "Salto perdido": "Lost leap", "Paso quieto": "Still step", "Giro roto": "Broken turn", "Nudo torcido": "Twisted knot", "Vértice lejano": "Distant vertex", "Borde secreto": "Secret edge", "Pilar vivo": "Living pillar", "Bloque negro": "Black block", "Camino blanco": "White path", "Glaciar profundo": "Deep glacier", "Témpano inverso": "Inverse floe", "Lago gemelo": "Twin lake", "Río helado": "Frozen river", "Faro dorado": "Golden lighthouse", "Valle antiguo": "Ancient valley", "Monte silencioso": "Silent mount", "Risco salvaje": "Wild crag", "Cubo alto": "High cube", "Laberinto bajo": "Low maze", "Sendero doble": "Double trail", "Horizonte morado": "Purple horizon", "Polo eterno": "Eternal pole", "Campo oculto": "Hidden field", "Hierro perdido": "Lost iron", "Norte quieto": "Still north", "Eje roto": "Broken axis", "Cristal torcido": "Twisted crystal", "Arco lejano": "Distant arch", "Puente secreto": "Secret bridge", "Muro vivo": "Living wall", "Salto negro": "Black leap", "Paso blanco": "White step", "Giro profundo": "Deep turn", "Nudo inverso": "Inverse knot", "Vértice gemelo": "Twin vertex", "Borde helado": "Frozen edge", "Pilar dorado": "Golden pillar", "Bloque antiguo": "Ancient block", "Camino silencioso": "Silent path", "Glaciar salvaje": "Wild glacier", "Témpano alto": "High floe", "Lago bajo": "Low lake", "Río doble": "Double river", "Faro morado": "Purple lighthouse", "Valle frío": "Cold valley", "Monte eterno": "Eternal mount", "Risco oculto": "Hidden crag", "Cubo perdido": "Lost cube", "Laberinto quieto": "Still maze", "Sendero roto": "Broken trail",
	"Puente negro": "Black bridge", "Muro blanco": "White wall", "Salto profundo": "Deep leap", "Paso inverso": "Inverse step", "Giro gemelo": "Twin turn", "Nudo helado": "Frozen knot", "Vértice dorado": "Golden vertex", "Borde antiguo": "Ancient edge", "Pilar silencioso": "Silent pillar", "Bloque salvaje": "Wild block", "Camino alto": "High path", "Glaciar bajo": "Low glacier", "Témpano doble": "Double floe", "Lago morado": "Purple lake", "Río frío": "Cold river", "Faro eterno": "Eternal lighthouse", "Valle oculto": "Hidden valley", "Monte perdido": "Lost mount", "Risco quieto": "Still crag", "Cubo roto": "Broken cube", "Laberinto torcido": "Twisted maze", "Sendero lejano": "Distant trail", "Horizonte secreto": "Secret horizon", "Polo negro": "Black pole", "Campo blanco": "White field", "Hierro profundo": "Deep iron", "Norte inverso": "Inverse north", "Eje gemelo": "Twin axis", "Cristal helado": "Frozen crystal", "Arco dorado": "Golden arch", "Puente antiguo": "Ancient bridge", "Muro silencioso": "Silent wall", "Salto salvaje": "Wild leap", "Giro bajo": "Low turn", "Nudo doble": "Double knot", "Vértice morado": "Purple vertex", "Borde frío": "Cold edge", "Pilar eterno": "Eternal pillar", "Bloque oculto": "Hidden block", "Camino perdido": "Lost path", "Glaciar quieto": "Still glacier", "Témpano roto": "Broken floe", "Lago torcido": "Twisted lake", "Río lejano": "Distant river", "Faro secreto": "Secret lighthouse", "Valle vivo": "Living valley", "Monte negro": "Black mount", "Risco blanco": "White crag", "Cubo profundo": "Deep cube", "Laberinto inverso": "Inverse maze", "Sendero gemelo": "Twin trail", "Horizonte helado": "Frozen horizon", "Polo antiguo": "Ancient pole", "Campo silencioso": "Silent field", "Hierro salvaje": "Wild iron", "Norte alto": "High north", "Eje bajo": "Low axis", "Cristal doble": "Double crystal", "Arco morado": "Purple arch", "Puente frío": "Cold bridge", "Muro eterno": "Eternal wall", "Salto oculto": "Hidden leap", "Paso perdido": "Lost step", "Giro quieto": "Still turn", "Nudo roto": "Broken knot", "Vértice torcido": "Twisted vertex", "Borde lejano": "Distant edge", "Pilar secreto": "Secret pillar", "Bloque vivo": "Living block", "Camino negro": "Black path", "Glaciar blanco": "White glacier", "Témpano profundo": "Deep floe", "Lago inverso": "Inverse lake", "Río gemelo": "Twin river", "Faro helado": "Frozen lighthouse", "Valle dorado": "Golden valley", "Monte antiguo": "Ancient mount", "Risco silencioso": "Silent crag", "Cubo salvaje": "Wild cube", "Laberinto alto": "High maze", "Sendero bajo": "Low trail", "Horizonte doble": "Double horizon", "Polo frío": "Cold pole", "Campo eterno": "Eternal field", "Hierro oculto": "Hidden iron", "Norte perdido": "Lost north", "Eje quieto": "Still axis", "Cristal roto": "Broken crystal", "Arco torcido": "Twisted arch", "Puente lejano": "Distant bridge", "Muro secreto": "Secret wall", "Salto vivo": "Living leap", "Paso negro": "Black step", "Giro blanco": "White turn", "Nudo profundo": "Deep knot", "Vértice inverso": "Inverse vertex",
	
	
	
	
	"Trampa mortal": "Death trap", "Falsa esperanza": "False hope", "Laberinto cruel": "Cruel maze", "Emboscada": "Ambush", "Tela de araña": "Spider web", "Ratonera": "Mousetrap", "Arenas movedizas": "Quicksand", "Doble trampa": "Double trap", "Pesadilla": "Nightmare", "Sótano": "Basement", "Calabozo": "Dungeon", "Mazmorra": "Keep", "Abismo frío": "Cold abyss", "Burla": "Mockery", "Risa final": "Last laugh", "Bromista": "Prankster", "Payaso": "Clown", "Truco sucio": "Dirty trick", "Anzuelo": "Hook", "Red": "Net", "Jaula": "Cage", "Cárcel de hielo": "Ice prison", "El troll": "The troll", "Rey troll": "Troll king",
	"Aurora austral": "Southern lights", "Mar de hielo": "Sea of ice", "Polo norte magnético": "Magnetic north", "Rosa de los vientos": "Compass rose", "Mapamundi": "World map", "Planeta": "Planet",
	"Leyenda": "Legend", "Mito": "Myth", "Olimpo": "Olympus", "Cero absoluto": "Absolute zero", "El fin": "The end",
	"Todo junto": "All together", "Mezcla final": "Final mix", "Vuelta al mundo": "Around the world", "Pasaporte": "Passport", "Equinoccio frío": "Cold equinox", "Meridiano": "Meridian", "Ecuador helado": "Frozen equator", "Trópico": "Tropic", "Hemisferio": "Hemisphere", "Antípodas": "Antipodes", "Continente": "Continent", "Bahía": "Bay", "Golfo": "Gulf", "Atolón": "Atoll", "Fiordo negro": "Black fjord", "Delta helado": "Frozen delta", "Meseta": "Plateau", "Cañón": "Canyon", "Volcán dormido": "Sleeping volcano", "Géiser": "Geyser",
	"Uno de mil": "One in a thousand", "Cabeza fría": "Cool head", "Sin errores": "No mistakes", "Ojo de halcón": "Hawk eye", "Cálculo": "Calculation", "Ajedrez": "Chess", "Teorema": "Theorem", "Axioma": "Axiom", "Paradoja": "Paradox", "Infinito": "Infinity", "Laberinto de Creta": "Labyrinth", "Nudo gordiano": "Gordian knot", "Esfinge": "Sphinx", "Criptograma": "Cryptogram", "Rompecabezas": "Brain teaser", "Insomnio": "Insomnia", "Madrugada": "Small hours", "Sudor frío": "Cold sweat", "Último aliento": "Last breath", "Sin retorno": "Point of no return",
	
	"Pico helado": "Icy summit", "Paso alto": "High pass", "Desfiladero": "Gorge", "Glaciar colgante": "Hanging glacier", "Risco": "Crag", "Peñasco": "Boulder", "Cima nevada": "Snowy top", "Collado": "Saddle", "Ladera": "Slope", "Mirador alto": "High lookout", "Refugio": "Mountain hut", "Campamento base": "Base camp", "Cuerda fija": "Fixed rope", "Piolet": "Ice axe", "Crampones": "Crampons", "Alpinista": "Mountaineer", "Grieta profunda": "Deep crevasse", "Cornisa de nieve": "Snow cornice", "Arista": "Arête", "Aguja": "Spire", "Monolito": "Monolith", "Muralla alta": "High wall", "Ascensión": "Ascension", "Ochomil": "Eight-thousander", "Cumbre final": "Final summit", "Más allá": "Beyond",
	"Destello": "Flash", "Haz": "Beam", "Reflejo": "Reflection", "Refracción": "Refraction", "Láser": "Laser", "Fotón": "Photon", "Lente": "Lens", "Vitral": "Stained glass", "Neón": "Neon", "Fosforito": "Glow stick", "Luciérnaga": "Firefly", "Estrella fugaz": "Shooting star", "Cometa": "Comet", "Nebulosa": "Nebula", "Galaxia": "Galaxy", "Quásar": "Quasar", "Arco de luz": "Arc of light", "Esmeralda pura": "Pure emerald", "Amatista": "Amethyst", "Ópalo": "Opal",
	
	
	
	
	
	"Interruptor oculto": "Hidden switch", "Compuerta": "Floodgate", "Pasarela rota": "Broken walkway", "Puente colgante": "Rope bridge", "Bisagra": "Hinge", "Cerrojo": "Bolt", "Engranajes": "Gears", "Relé": "Relay switch", "Botonera": "Button panel", "Conmutador": "Toggle", "Cortocircuito": "Short circuit", "Fusible": "Fuse", "Cable": "Wire", "Cruce de vías": "Rail crossing", "Señal": "Signal", "Andén": "Platform edge", "Tranvía": "Tram", "Muelle de carga": "Loading dock", "Grúa vieja": "Old crane", "Polea": "Pulley", "Contrapeso doble": "Double weight", "Puerto helado": "Frozen harbor", "Dique": "Dike", "Represa": "Dam", "Acueducto": "Aqueduct",
	
	"Liebre ártica": "Arctic hare", "Albatros": "Albatross", "Charrán": "Tern", "Frailecillo": "Puffin", "Cachalote": "Sperm whale", "Escarabajo de hielo": "Ice beetle", "Medusa": "Jellyfish", "Coral frío": "Cold coral", "Ostra": "Oyster", "Caracola": "Seashell", "Ancla": "Anchor", "Brújula vieja": "Old compass", "Sextante": "Sextant", "Velero": "Sailboat",
	"Glaciar azul": "Blue glacier", "Escarcha fina": "Fine frost", "Copo": "Snowflake", "Témpano duro": "Hard floe", "Hielo eterno": "Eternal ice", "Ventisquero": "Snowdrift", "Cellisca": "Sleet", "Iglú": "Igloo", "Trineo rojo": "Red sled", "Foca": "Seal", "Morsa": "Walrus", "Pingüino": "Penguin", "Oso polar": "Polar bear", "Narval": "Narwhal", "Zorro ártico": "Arctic fox", "Búho nival": "Snowy owl", "Reno": "Reindeer", "Lobo blanco": "White wolf",
	"Mirada al vacío": "Edge of the void",
	"Doblar el borde": "Over the edge", "Imantado": "Magnetized",
	
	
	"Pista de carreras": "Race track", "Esquí": "Ski run", "Patinaje artístico": "Figure skating", "Pirueta": "Pirouette", "Medio tubo": "Halfpipe", "Trineo de perros": "Dog sled", "Pista infinita": "Endless rink", "Laberinto helado": "Icy maze", "Rebotes": "Rebounds", "Pilares": "Pillars", "Columnata": "Colonnade", "Tablero de billar": "Pool table", "Banda a banda": "Cushion to cushion", "Tiro de fantasía": "Trick shot", "Hielo negro": "Black ice", "Pista nocturna": "Night rink", "Gran premio": "Grand prix", "Final olímpica": "Olympic final", "Podio": "Podium", "Medalla de oro": "Gold medal",
	"Glaciar": "Glacier", "Lago helado": "Frozen lake", "Fiordo": "Fjord", "Avalancha": "Avalanche", "Banquisa": "Pack ice", "Morrena": "Moraine", "Grieta azul": "Blue crevasse", "Estalactita": "Icicle", "Polo": "Pole", "Escarcha negra": "Black frost", "Sol de medianoche": "Midnight sun", "Equinoccio": "Equinox", "Solsticio": "Solstice", "Cambio de clima": "Climate shift", "Fusión": "Meltdown", "Inundación": "Flood", "Catarata": "Waterfall", "Río nuevo": "New river", "Desierto blanco": "White desert", "Antártida": "Antarctica", "Groenlandia": "Greenland", "Último glaciar": "Last glacier", "Mar abierto": "Open sea",
	
	"Pegajoso": "Sticky", "Trepar": "Climb up", "Imán": "Magnet", "Cornisa morada": "Purple ledge", "Atracción": "Attraction", "Polo sur": "South pole", "Brújula": "Compass", "Limaduras": "Iron filings", "Campo magnético": "Magnetic field", "Escalada": "Climbing", "Ventosa": "Suction cup", "Araña": "Spider", "Pared viva": "Living wall", "Abismo": "Abyss", "Colgado": "Hanging on", "Sin soltarse": "Don't let go", "Agarre": "Grip", "Equilibrista": "Tightrope", "Corriente": "Current", "Bobina": "Coil", "Dínamo": "Dynamo", "Magnetita": "Magnetite", "Aurora boreal": "Northern lights", "Tormenta solar": "Solar storm", "Imán gigante": "Giant magnet", "Gravedad cero": "Zero gravity", "Vértigo morado": "Purple vertigo", "Polo opuesto": "Opposite pole",
	
	
	
	
	"Plataforma": "Platform", "Fantasma": "Ghost", "Ascensor": "Lift", "La muralla": "The wall", "Relevo": "Relay", "Al pie de la torre": "At the foot of the tower", "Péndulo": "Pendulum", "Andamio": "Scaffold", "Pasarela": "Walkway", "Grúa": "Crane", "Muelle colgante": "Hanging dock",
	
	
	
	
	
	
	
	
	
	
	"Primera chispa": "First spark", "Brasa": "Ember", "Cubito": "Little cube", "Estirón": "Growth spurt", "Fragua": "Forge", "Yunque": "Anvil", "Martillo": "Hammer", "Lingote": "Ingot", "Molde": "Mold", "Herrero": "Blacksmith", "Crisol": "Crucible", "Talla justa": "Right size", "Dieta": "Diet", "Gigante": "Giant", "Enano": "Dwarf", "Horno": "Furnace", "Hielo y fuego": "Ice and fire", "Encogido": "Shrunken", "Metamorfosis": "Metamorphosis", "Laminado": "Rolling mill", "Acero largo": "Long steel", "Chatarra": "Scrap", "Forjado": "Forged", "Soldadura": "Welding", "Fundidor": "Smelter", "Obra de hierro": "Ironwork",
	"Primer deshielo": "First thaw", "Gota a gota": "Drop by drop", "Sin dejar nada": "Leave nothing", "Barrido": "Sweep", "Pasada limpia": "Clean pass", "Sol de mediodía": "Midday sun", "Charco": "Puddle", "Ruta única": "Single route", "Cada casilla": "Every tile", "Escoba": "Broom", "Recorrido": "Tour", "Trazo": "Stroke", "Caminata": "Walk", "Serpiente": "Snake", "Espiral": "Spiral", "Rastro": "Trail", "Primavera": "Spring", "Calor": "Heat", "Goteo": "Drip", "Vapor": "Steam", "Hilo": "Thread", "Costura": "Seam", "Paseo largo": "Long walk", "Todo el lago": "The whole lake", "Cuerda": "Rope", "Maratón": "Marathon", "Ola de calor": "Heat wave", "Verano": "Summer",
	"Primer desliz": "First slide", "Patinaje": "Skating", "Pista": "Rink", "Frenazo": "Hard stop", "Resbalón": "Slip", "Hielo liso": "Smooth ice", "Deslizamiento": "Glide", "Trineo": "Sled", "Carambola": "Carom", "Pista larga": "Long rink", "Tobogán": "Slide", "Espejo helado": "Frozen mirror", "Patín": "Skate", "Vidrio": "Glass", "Rampa": "Ramp", "Giro en seco": "Sharp turn", "Billar": "Billiards", "Carrusel": "Carousel", "Pulido": "Polished", "Cristal liso": "Smooth crystal", "Zigzag helado": "Icy zigzag", "Pista doble": "Double rink", "Fricción cero": "Zero friction", "Velódromo": "Velodrome", "Pista negra": "Black run", "Gran desliz": "The big slide",
	"Primer color": "First color", "Charco rojo": "Red puddle", "Puerta amarilla": "Yellow door", "Verde": "Green", "Dos tintas": "Two inks", "Paleta": "Palette", "Brocha": "Brush", "Cambio de tono": "Change of tone", "Puerta morada": "Purple door", "Mancha": "Stain", "Tres colores": "Three colors", "Acuarela": "Watercolor", "Pincelada": "Brushstroke", "Tinte": "Dye", "Lienzo": "Canvas", "Semáforo": "Traffic light", "Matiz": "Hue", "Degradado": "Gradient", "Esmalte": "Enamel", "Barniz": "Varnish", "Taller": "Workshop", "Óleo": "Oil paint", "Galería": "Gallery", "Arcoíris": "Rainbow", "Obra maestra": "Masterpiece",
	"Primer salto": "First jump", "Puerta violeta": "Violet door", "Dos aros": "Two rings", "Ida y vuelta": "Round trip", "Atajo": "Shortcut", "Pasadizo": "Passage", "Eco": "Echo", "Túnel": "Tunnel", "Anillo": "Ring", "Trampa violeta": "Violet trap", "Lazo": "Loop", "Puerta falsa": "False door", "Teletransporte": "Teleport", "Tres aros": "Three rings", "Rebote": "Bounce", "Laberinto violeta": "Violet maze", "Desvío": "Detour", "Puerta trasera": "Back door", "Cruce de aros": "Ring crossing", "Portal perdido": "Lost portal", "Enlace": "Link", "Salto de fe": "Leap of faith", "Cuatro aros": "Four rings", "Último portal": "Last portal", "Otro mundo": "Another world",
	"Primer escalón": "First step", "Subida": "Climb", "Terraza": "Terrace", "Dos pisos": "Two floors", "Balcón": "Balcony", "Escalera": "Stairs", "Torre chica": "Small tower", "Mirador": "Lookout", "Salto al vacío": "Leap", "Cornisa": "Ledge", "Azotea": "Rooftop", "Peldaños": "Steps", "Pirámide": "Pyramid", "Repisa": "Shelf", "Muralla": "Rampart", "Ascenso": "Ascent", "Cima": "Summit", "Descenso": "Descent", "Zigurat": "Ziggurat", "Bastión": "Bastion", "Atalaya": "Watchtower", "Alero": "Eave", "Cresta": "Ridge", "Cordillera": "Mountain range", "Vértigo blanco": "White vertigo", "Campanario": "Bell tower", "Rascacielos": "Skyscraper", "Nido de águila": "Eagle's nest", "Techo del mundo": "Roof of the world", "Cumbre": "Peak",
	"Tablero 1": "Board 1", "Tablero 2": "Board 2", "Tablero 3": "Board 3", "Tablero 4": "Board 4", "Tablero 5": "Board 5", "Tablero 6": "Board 6", "Tablero 7": "Board 7", "Tablero 8": "Board 8", "Tablero 9": "Board 9", "Tablero 10": "Board 10", "Tablero 11": "Board 11", "Tablero 12": "Board 12", "Tablero 13": "Board 13", "Tablero 14": "Board 14", "Tablero 15": "Board 15", "Tablero 16": "Board 16", "Tablero 17": "Board 17", "Tablero 18": "Board 18", "Tablero 19": "Board 19", "Tablero 20": "Board 20", "Tablero 21": "Board 21", "Tablero 22": "Board 22", "Tablero 23": "Board 23", "Tablero 24": "Board 24", "Tablero 25": "Board 25", "Tablero 26": "Board 26", "Tablero 27": "Board 27", "Tablero 28": "Board 28", "Tablero 29": "Board 29", "Tablero 30": "Board 30",
	"Primer temblor": "First tremor", "Corre": "Run", "Sin pausa": "No pause", "Detrás de ti": "Behind you", "Pisadas": "Footsteps", "Marea": "Tide", "No mires atrás": "Don't look back", "Ola": "Wave", "Hundimiento": "Sinking", "Rápido": "Quick", "Carrera": "Race", "Alud": "Avalanche", "Fuga": "Getaway", "Huida": "Escape", "Cuenta atrás": "Countdown", "Desplome": "Cave-in", "Suelo que cede": "Giving ground", "Vértigo": "Vertigo", "Sin freno": "No brakes", "Temblor": "Tremor", "Apurado": "In a hurry", "A todo vapor": "Full steam", "Sobre la marcha": "On the go", "Último suspiro": "Last breath", "Grieta viva": "Living crack", "Deslave": "Landslide", "Zancada": "Stride", "Tras los pasos": "After the steps", "Grieta final": "Final crack", "Adiós, hielo": "Goodbye, ice",
	"Primer destello": "First glint", "Dos luces": "Two lights", "Tres gemas": "Three gems", "Lucero": "Morning star", "Centella": "Spark", "Cristal": "Crystal", "Faro": "Beacon", "Joyas": "Jewels", "Rubí": "Ruby", "Zafiro": "Sapphire", "Esmeralda": "Emerald", "Ámbar": "Amber", "Prisma doble": "Double prism", "Brillo": "Shine", "Fulgor": "Glow", "Luciérnagas": "Fireflies", "Caleidoscopio": "Kaleidoscope", "Constelación": "Constellation", "Resplandor": "Radiance", "Diamante": "Diamond", "Cosecha de luz": "Light harvest", "Tesoro": "Treasure", "Gema perdida": "Lost gem", "Cofre": "Chest", "Collar": "Necklace", "Corona": "Crown", "Todas las luces": "Every light",
}

static func t(clave: String) -> String:
	_cargar()
	if not TEXTOS.has(clave):
		return clave
	return TEXTOS[clave][IDIOMAS.find(codigo)]

static func nivel(nombre: String) -> String:
	_cargar()
	if codigo == "en":
		return NIVELES_EN.get(nombre, nombre)
	return nombre

# NÚMERO CON SEPARADOR DE MILES: 12.681 EN ESPAÑOL, 12,681 EN INGLÉS
static func num(n: int) -> String:
	_cargar()
	var sep := "," if codigo == "en" else "."
	var txt := str(absi(n))
	var out := ""
	while txt.length() > 3:
		out = sep + txt.substr(txt.length() - 3) + out
		txt = txt.substr(0, txt.length() - 3)
	return ("-" if n < 0 else "") + txt + out

# PASA AL SIGUIENTE IDIOMA Y LO GUARDA
static func cambiar() -> void:
	_cargar()
	codigo = IDIOMAS[(IDIOMAS.find(codigo) + 1) % IDIOMAS.size()]
	var cfg := ConfigFile.new()
	cfg.load(RUTA)   # SI NO EXISTE NO PASA NADA: SE CREA AL GUARDAR
	cfg.set_value("general", "idioma", codigo)
	cfg.save(RUTA)

static func _cargar() -> void:
	if codigo != "":
		return
	var cfg := ConfigFile.new()
	codigo = "en"
	if cfg.load(RUTA) == OK:
		codigo = str(cfg.get_value("general", "idioma", "en"))
	if not codigo in IDIOMAS:
		codigo = "en"
