extends RefCounted

# TUTORIAL DEL BLOQUE (EL DE DOS): MOVERSE, LLEGAR PARADO Y CADA CASILLA ESPECIAL, UNA POR NIVEL

const LISTA := [
	{
		"nombre": "Primera huella",
		"par": 5,
		"sin_caida": true,
		"filas": [
			"NNNNNNNNN",
			"NINNNNNNN",
			"NNNNNNNMN",
			"NNNNNNNNN",
		],
	},
	{
		"nombre": "Orilla",
		"par": 7,
		"filas": [
			"NNM..",
			"NNNNN",
			"..NNI",
			"..NNN",
		],
	},
	{
		"nombre": "Hielo azul",
		"par": 4,
		"mensaje": "msg_hielo",
		"filas": [
			"INNHHNM",
		],
	},
	{
		"nombre": "Hielo rajado",
		"par": 4,
		"mensaje": "msg_grieta",
		"filas": [
			"INNGNNM",
		],
	},
	{
		"nombre": "El botón",
		"par": 15,
		"mensaje": "msg_interruptor",
		"filas": [
			"INNN..NNN",
			"NNNOBBNNM",
			"......NNN",
		],
		"interruptores": {
			Vector2i(3, 1): [Vector2i(4, 1), Vector2i(5, 1)],
		},
	},
	{
		"nombre": "La cruz",
		"par": 16,
		"mensaje": "msg_pesado",
		"filas": [
			"NNNX..NNN",
			"INNNBBNNM",
			"NNN...NNN",
		],
		"interruptores": {
			Vector2i(3, 0): [Vector2i(4, 1), Vector2i(5, 1)],
		},
	},
	{
		"nombre": "Valle perdido",
		"par": 14,
		"mensaje": "msg_partir",
		"filas": [
			"NINNNNNNN..",
			"NNNNNNNNNTN",
			"NNNN...NNNN",
			"NNNN.......",
			".........NN",
			".........NN",
			"NNN..NNN.NN",
			"NNMNNNNNNNN",
		],
		"partir": {
			Vector2i(9, 1): [Vector2i(5, 7), Vector2i(0, 7)],
		},
	},
	{
		"nombre": "Primer desliz",
		"par": 6,
		"mensaje": "msg_resbaloso",
		"filas": [
			"NN.......NN..",
			"MNRPRRRPPRRR.",
			"NNRRRRRRRRRRN",
			"..RRRRPRRRRRI",
			"..RRRRPRRRRR.",
		],
	},
	{
		"nombre": "Primer deshielo",
		"par": 5,
		"mensaje": "msg_derretir",
		"derretir_todo": true,
		"filas": [
			"I...",
			"GGGG",
			"GGGG",
			"...M",
		],
	},
	{
		"nombre": "Primer color",
		"par": 7,
		"mensaje": "msg_color",
		"filas": [
			"NNN......",
			"NNC..NNNN",
			"NNN..MNNN",
			"NNIKKNNNN",
		],
		"colores": {
			Vector2i(2, 1): "rojo",
			Vector2i(3, 3): "rojo",
			Vector2i(4, 3): "rojo",
		},
	},
	{
		"nombre": "Primer salto",
		"par": 5,
		"mensaje": "msg_portal",
		"filas": [
			"......WNNI",
			"WM.WW.NNWN",
			"NN.NN.....",
			"NW.NN.....",
		],
		"portales": [
			[Vector2i(8, 1), Vector2i(4, 1)],
			[Vector2i(3, 1), Vector2i(1, 3)],
			[Vector2i(6, 0), Vector2i(0, 1)],
		],
	},
	{
		"nombre": "Primera chispa",
		"par": 6,
		"meta_largo": 1,
		"mensaje": "msg_tamano",
		"filas": [
			".......NNN",
			".......NNN",
			"...DNNNNNN",
			"...NNNNENN",
			"....DN..NN",
			"....NM..NN",
			"NNNNNNDNNN",
			"NNNNNNNIN.",
			"NNN..NNN..",
		],
	},
	{
		"nombre": "Primer destello",
		"par": 12,
		"mensaje": "msg_prismas",
		"filas": [
			"YNNN..NM",
			"YNNNNNNN",
			"NNNNNNNN",
			"NNIN....",
		],
	},
]
