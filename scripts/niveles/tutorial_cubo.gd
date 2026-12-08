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
		"nombre": "Camino oculto",
		"par": 31,
		"largo": 1,
		"mensaje": "msg_expedicion",
		"esperas": 9,
		"filas": [
			"...............NN.......",
			"..............NNN.......",
			"..........Y...NNN....NN.",
			"......NNNNNN..NNN....NNN",
			"......N..NNN..........NM",
			"......N..NNN............",
			"......N...NN............",
			"......N.................",
			"......N.................",
			"......N.................",
			"INN...N.................",
			"NNNNNNN.................",
			".NNN....................",
		],
		"alturas": [
			"000000000000000440000000",
			"000000000000003440000000",
			"000000000030003440000440",
			"000000555232003330000444",
			"000000400222000000000055",
			"000000400222000000000000",
			"000000300022000000000000",
			"000000300000000000000000",
			"000000200000000000000000",
			"000000100000000000000000",
			"222000100000000000000000",
			"111111100000000000000000",
			"011100000000000000000000",
		],
		"moviles": [
			{"ruta": [Vector2i(13, 3), Vector2i(12, 3)], "altura": 2},
			{"ruta": [Vector2i(17, 3), Vector2i(18, 3), Vector2i(19, 3), Vector2i(20, 3)], "altura": 3},
		],
	},
]
