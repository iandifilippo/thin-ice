extends RefCounted

# TUTORIAL DEL CUBO: ESCALONES, IMANES, QUEBRADIZAS, CORRER, EMPUJADORES, COLGARSE, CUBOS OSCUROS Y NIVELES GIGANTES

const LISTA := [
	{
		"nombre": "Primer escalón",
		"par": 9,
		"largo": 1,
		"mensaje": "msg_cumbres",
		"filas": [
			"..N..N..N.",
			"INNNNNNNNM",
			"..........",
		],
		"alturas": [
			"..4..5..6.",
			"0011223333",
			".2..3..5..",
		],
	},
	{
		"nombre": "Pegajoso",
		"par": 11,
		"largo": 1,
		"mensaje": "msg_imanes",
		"filas": [
			"....UUU.....",
			"INNN...NNNNM",
		],
		"alturas": [
			"....111.....",
			"000000000000",
		],
	},
	{
		"nombre": "Pisa con cuidado",
		"par": 7,
		"largo": 1,
		"mensaje": "msg_quebradiza",
		"filas": [
			".Y....",
			"INQQNM",
		],
		"alturas": [
			"010000",
			"000001",
		],
	},
	{
		"nombre": "¡Corre!",
		"par": 10,
		"largo": 1,
		"mensaje": "msg_correr",
		"filas": [
			".......Y.",
			"INQQQQQNM",
		],
		"alturas": [
			"000000010",
			"000000000",
		],
	},
	{
		"nombre": "Rebote",
		"par": 5,
		"largo": 1,
		"mensaje": "msg_empujador",
		"empujes": {Vector2i(2, 0): Vector2i(1, 0), Vector2i(3, 0): Vector2i(1, 0), Vector2i(4, 0): Vector2i(1, 0)},
		"filas": [
			"INJJJNM",
			".....Y.",
		],
		"alturas": [
			"0000001",
			"0000000",
		],
	},
	{
		"nombre": "Agárrate",
		"par": 3,
		"largo": 1,
		"mensaje": "msg_colgar",
		"agarre": true,
		"esperas": 4,
		"filas": [
			"......",
			"I...NM",
		],
		"alturas": [
			"000000",
			"000000",
		],
		"moviles": [
			{"ruta": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)], "altura": 2},
		],
	},
	{
		"nombre": "La sombra",
		"par": 5,
		"largo": 1,
		"mensaje": "msg_oscuro",
		"esperas": 1,
		"oscuro": {"ruta": [Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2)]},
		"filas": [
			"INNNNM",
			"..N...",
			"..N...",
		],
		"alturas": [
			"000000",
			"000000",
			"000000",
		],
	},
	{
		"nombre": "Sombras",
		"par": 7,
		"largo": 1,
		"mensaje": "msg_oscuros",
		"esperas": 1,
		"oscuros": [{"ruta": [Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2)]}, {"ruta": [Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0)]}],
		"filas": [
			"INNNNNNM",
			"..N.N...",
			"..N.N...",
		],
		"alturas": [
			"00000000",
			"00000000",
			"00000000",
		],
	},
	{
		"nombre": "Témpano secreto",
		"par": 36,
		"largo": 1,
		"mensaje": "msg_expedicion",
		"agarre": true,
		"esperas": 9,
		"oscuros": [{"ruta": [Vector2i(10, 3), Vector2i(11, 3), Vector2i(12, 3)]}, {"ruta": [Vector2i(15, 2), Vector2i(15, 1), Vector2i(15, 0)]}],
		"filas": [
			".....Y.........N..........",
			"INNNNN.........N.......NNM",
			".....N.........NNNNN...N..",
			".....NN..NNNO..N...N...N..",
			"..........N....N...NNNNN..",
			"..........N...AN..........",
		],
		"alturas": [
			"00000300000000000000000000",
			"11112200000000000000000111",
			"00000200000000000000000100",
			"00000230033330000000000100",
			"00000000003000000000001100",
			"00000000003000000000000000",
		],
		"moviles": [
			{"ruta": [Vector2i(13, 5), Vector2i(12, 5), Vector2i(11, 5)], "altura": 3},
			{"ruta": [Vector2i(6, 2), Vector2i(7, 2), Vector2i(8, 2), Vector2i(9, 2)], "altura": 5},
		],
		"interruptores": {
			Vector2i(12, 3): [Vector2i(14, 5)],
		},
	},
]
