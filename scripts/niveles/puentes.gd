extends RefCounted

# PAQUETE PUENTES: INTERRUPTORES Y PUENTES. LETRAS NUEVAS:
# P = PARED (NO SE PUEDE PASAR)
# O = INTERRUPTOR SUAVE: SE ACTIVA CON CUALQUIER PARTE DEL BLOQUE
# X = INTERRUPTOR PESADO: SOLO SI EL BLOQUE CAE PARADO ENCIMA
# B = PUENTE: EMPIEZA CERRADO Y SE ABRE (O SE CIERRA) CON SU INTERRUPTOR
# T = PARTIDOR: PARADO ENCIMA, EL BLOQUE SE PARTE EN DOS CUBOS (ESPACIO CAMBIA DE CUBO).
#     CUANDO LOS CUBOS QUEDAN LADO A LADO SE VUELVEN A JUNTAR. LOS CUBOS SOLO ACTIVAN LA O
# "interruptores" DICE QUÉ PUENTES MUEVE CADA INTERRUPTOR (x, z)
# "partir" DICE EN QUÉ DOS CASILLAS CAEN LOS CUBOS
# EL PAR DE CADA NIVEL SE SACÓ CON UN BUSCADOR DE CAMINO MÁS CORTO

const LISTA := [
	{
		"nombre": "Primer interruptor",
		"par": 14,
		"filas": [
			"NNN...........",
			"NINNNNO.......",
			"NNNNNNNBBBNNN.",
			"..........NNMN",
			"..........NNNN",
		],
		"interruptores": {
			Vector2i(6, 1): [Vector2i(7, 2), Vector2i(8, 2), Vector2i(9, 2)],
		},
	},
	{
		"nombre": "Todo el peso",
		"par": 15,
		"filas": [
			"NNNN..........",
			"NINNN.........",
			"NNNNN...NNNN..",
			"..NXNBBBNNNN..",
			"..NNN...NNMN..",
			"........NNNN..",
		],
		"interruptores": {
			Vector2i(3, 3): [Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3)],
		},
	},
	{
		"nombre": "Uno tras otro",
		"par": 17,
		"filas": [
			"NNN.............",
			"NINNO...........",
			"NNNNNBBNNNN.....",
			".......NNNN..NNN",
			".......NXNNBBNMN",
			".......NNNN..NNN",
		],
		"interruptores": {
			Vector2i(4, 1): [Vector2i(5, 2), Vector2i(6, 2)],
			Vector2i(8, 4): [Vector2i(11, 4), Vector2i(12, 4)],
		},
	},
	{
		"nombre": "Dos mitades",
		"par": 15,
		"filas": [
			"NNN...........",
			"NINNT.....NNN.",
			"NNNN......NNN.",
			"...........N..",
			"...NN......N..",
			"...NNNNNNNNNNN",
			"..........NNMN",
			"..........NNNN",
		],
		"partir": {
			Vector2i(4, 1): [Vector2i(11, 1), Vector2i(4, 4)],
		},
	},
	{
		"nombre": "Engranaje",
		"par": 30,
		"filas": [
			"NNNN.............",
			"NINNT....NNO.....",
			"NNNN.....NNN.....",
			"..........N......",
			"..NNN.....N......",
			"..NNNBBNNNNN..NNN",
			".......NNXNNBBNNN",
			".......NNNNN..NMN",
			"..............NNN",
		],
		"partir": {
			Vector2i(4, 1): [Vector2i(10, 1), Vector2i(3, 4)],
		},
		"interruptores": {
			Vector2i(11, 1): [Vector2i(5, 5), Vector2i(6, 5)],
			Vector2i(9, 6): [Vector2i(12, 6), Vector2i(13, 6)],
		},
	},
	{
		"nombre": "Pasillos de servicio",
		"par": 16,
		"filas": [
			"NNN.........",
			"NINNPPPPNNN.",
			"NNNNNNNPNMN.",
			"..PPPHHPNNN.",
			".NNNNNHHNNP.",
			".NNPPPPNNNN.",
			"..NNNNNNNN..",
		],
	},
	{
		"nombre": "Doble puente",
		"par": 19,
		"filas": [
			".N......N.",
			".N......N.",
			"NNX....NNN",
			"NNNIBBNNNN",
			"NNNN..MNNN",
			"NNN....NNN",
			".N......N.",
			".N......N.",
		],
		"interruptores": {
			Vector2i(2, 2): [Vector2i(4, 3), Vector2i(5, 3)],
		},
	},
	{
		"nombre": "Botón escondido",
		"par": 19,
		"filas": [
			"..N.....N..",
			"NNMBNNN.INN",
			"..N.NNN.N..",
			".NNNNNNNNN.",
			"..NN.N.NN..",
			"NNNN...NNNN",
			"NNNN...NNNN",
			"NNNN...NONN",
			"..NN...NN..",
		],
		"interruptores": {
			Vector2i(8, 7): [Vector2i(3, 1)],
		},
	},
	{
		"nombre": "Paso cerrado",
		"par": 21,
		"filas": [
			".NNNNNN....",
			".NN..NINN..",
			"NNNNBN.NXN.",
			".NNN.N.NNNN",
			"..NNMN..NN.",
			"....NNNNNN.",
		],
		"interruptores": {
			Vector2i(8, 2): [Vector2i(4, 2)],
		},
	},
	{
		"nombre": "Separados",
		"par": 20,
		"filas": [
			"NNN.NTNN",
			"NNINNNNN",
			".N.B...N",
			".N.B...N",
			"NNMONNNN",
			"NNN.NNNN",
		],
		"interruptores": {
			Vector2i(3, 4): [Vector2i(3, 2), Vector2i(3, 3)],
		},
		"partir": {
			Vector2i(5, 0): [Vector2i(2, 1), Vector2i(6, 0)],
		},
	},
	{
		"nombre": "Interruptor lejano",
		"par": 24,
		"filas": [
			"NNNNNNNN",
			"MNN.NN.N",
			".NN.NNNN",
			"..N..NNN",
			".NN.NNNN",
			"INN.NN.N",
			"NNNNNNNN",
		],
	},
	{
		"nombre": "Peso justo",
		"par": 25,
		"filas": [
			"NNNNINNN",
			"XNNNN.NN",
			"NNNN...B",
			"N......N",
			"....NNNN",
			"NN.NNNNN",
			"NNNMNNNN",
		],
		"interruptores": {
			Vector2i(0, 1): [Vector2i(7, 2)],
		},
	},
	{
		"nombre": "Uno abre, otro pasa",
		"par": 17,
		"filas": [
			"NNNNNNNN",
			"NIN..NNN",
			"NN....NN",
			"NN....NN",
			"NNN..NMN",
			"NNNTNNNN",
		],
		"partir": {
			Vector2i(3, 5): [Vector2i(2, 1), Vector2i(0, 0)],
		},
	},
	{
		"nombre": "Cruce de puentes",
		"par": 26,
		"filas": [
			"NNNNNNNNN....",
			".NNN.NMNNN...",
			".NNN...NNNN..",
			"NNNBN..NN.N..",
			"..N.NN..N.NNN",
			"..NNNN...NNN.",
			"...NNNIN.NNN.",
			"....NNXNNNNNN",
		],
		"interruptores": {
			Vector2i(6, 7): [Vector2i(3, 3)],
		},
	},
	{
		"nombre": "Dos botones",
		"par": 28,
		"filas": [
			"...NBNNNN",
			"ONNNNNMNN",
			".NNNNN..N",
			".N....NNN",
			".NNNNN..N",
			"NNNNNOINN",
			"...NBNNNN",
		],
		"interruptores": {
			Vector2i(0, 1): [Vector2i(4, 0)],
			Vector2i(5, 5): [Vector2i(4, 6)],
		},
	},
	{
		"nombre": "La compuerta",
		"par": 27,
		"filas": [
			"NNNBBNNN",
			"NNO..NNN",
			".NN..NN.",
			".NNBBNN.",
			"NNN..NNN",
			"NNN..ONN",
			"N.NNNN.N",
			"I.N..N.M",
		],
		"interruptores": {
			Vector2i(2, 1): [Vector2i(3, 0), Vector2i(4, 0)],
			Vector2i(5, 5): [Vector2i(3, 3), Vector2i(4, 3)],
		},
	},
	{
		"nombre": "Trabajo en equipo",
		"par": 27,
		"filas": [
			"NNNN..NNN..",
			"N.NNIN.NNNN",
			".TNNNO..N..",
			"..N..NNNNN.",
			"NNNN.NMNN.N",
			".BNNN..NNNN",
		],
		"interruptores": {
			Vector2i(5, 2): [Vector2i(1, 5)],
		},
		"partir": {
			Vector2i(1, 2): [Vector2i(3, 5), Vector2i(0, 1)],
		},
	},
	{
		"nombre": "Puente levadizo",
		"par": 30,
		"filas": [
			"NNNN.NNNN",
			"NNNNNMNNN",
			".N.N.N.N.",
			".N.N.N.N.",
			"NNNINNNNN",
			"NNNN.NNNN",
		],
	},
	{
		"nombre": "Circuito",
		"par": 28,
		"filas": [
			"..N.....N....",
			"NNNN....N..NN",
			"N.N...NMNNNNN",
			"NNNNNNNNNNNNN",
			"NNNNNIN...N.N",
			"NN..N....NNNN",
			"....N.....N..",
		],
	},
	{
		"nombre": "Por partes",
		"par": 27,
		"filas": [
			"NNNN..NNNN",
			"BNN.NN.NN.",
			"B.ONNNNN..",
			"NNNN..NNNN",
			"NNN....NNT",
			"IN......NM",
		],
		"interruptores": {
			Vector2i(2, 2): [Vector2i(0, 1), Vector2i(0, 2)],
		},
		"partir": {
			Vector2i(9, 4): [Vector2i(2, 1), Vector2i(1, 0)],
		},
	},
	{
		"nombre": "Cadena",
		"par": 28,
		"filas": [
			".NNN...NNN.",
			".NNNNBNNNN.",
			".NNN...NNN.",
			".N.NN.NX.N.",
			".NN.N.N.NN.",
			".NM.NNN.IN.",
			"NNNNNNNNNNN",
			"NNN.NNN.NNN",
		],
		"interruptores": {
			Vector2i(7, 3): [Vector2i(5, 1)],
		},
	},
	{
		"nombre": "Contrapeso",
		"par": 27,
		"filas": [
			"..NN..NN..",
			"NNNNNNNNNN",
			"NN.MNNN.NN",
			"NN.B....NN",
			"NN.NNXI.NN",
			"NNNNNNNNNN",
			"..NN..NN..",
		],
		"interruptores": {
			Vector2i(5, 4): [Vector2i(3, 3)],
		},
	},
	{
		"nombre": "Cada uno a lo suyo",
		"par": 34,
		"filas": [
			"NNNNNNNN.",
			"NNI.NN.NN",
			"N.NNNNNN.",
			"BN..B..T.",
			".ONNNNN.N",
			"NN.NN.MNN",
			".NNNONNNN",
		],
		"interruptores": {
			Vector2i(4, 6): [Vector2i(0, 3)],
			Vector2i(1, 4): [Vector2i(4, 3)],
		},
		"partir": {
			Vector2i(7, 3): [Vector2i(7, 6), Vector2i(4, 0)],
		},
	},
	{
		"nombre": "Palanca",
		"par": 35,
		"filas": [
			"NNMNNNNNNINN",
			"N...N..NB..N",
			"NNN.N..NBNNN",
			"NNNXN..NNNNN",
			"NNN.NNNN.NNN",
			".NNNN..NNNN.",
		],
		"interruptores": {
			Vector2i(3, 3): [Vector2i(8, 1), Vector2i(8, 2)],
		},
	},
	{
		"nombre": "Interruptor doble",
		"par": 34,
		"filas": [
			"NNNNNNNNNNIN",
			"NN.NNNNN.NNN",
			"NN.B.N...N.N",
			"NN.B.N...N.N",
			"NN.NNNNN.NNN",
			"ONNNNNNNNNMN",
		],
		"interruptores": {
			Vector2i(0, 5): [Vector2i(3, 2), Vector2i(3, 3)],
		},
	},
	{
		"nombre": "Reencuentro",
		"par": 28,
		"filas": [
			"NNNNNNNNNT",
			"NNN....NNN",
			"N.IN..NN.N",
			"N.NNBBNM.N",
			"NNN....NNN",
			"NNNNNNNONN",
		],
		"interruptores": {
			Vector2i(7, 5): [Vector2i(4, 3), Vector2i(5, 3)],
		},
		"partir": {
			Vector2i(9, 0): [Vector2i(0, 5), Vector2i(6, 5)],
		},
	},
	{
		"nombre": "El desvío largo",
		"par": 38,
		"filas": [
			"NNNN..NNNN",
			"NNNN..NNNN",
			"N.NNNNNN.N",
			".NNN..NNN.",
			".NNN..NNN.",
			"MNN....NNI",
			".NN....NN.",
		],
	},
	{
		"nombre": "Esclusa",
		"par": 29,
		"filas": [
			".NNNMN...N..",
			".NN.NNNNONNN",
			"NNNN.N.NNN..",
			"NN.N.NBBNNN.",
			"NN.N.N..NNN.",
			"NNNN.N.NNN..",
			".NN.NNNNNNNN",
			".NNNIN...N..",
		],
		"interruptores": {
			Vector2i(8, 1): [Vector2i(6, 3), Vector2i(7, 3)],
		},
	},
	{
		"nombre": "Mitad y mitad",
		"par": 33,
		"filas": [
			".NN..NN.",
			"NNNNNNNM",
			".TNNNNN.",
			"...B..B.",
			".NNONXN.",
			"INNNNNNN",
			".NN..NN.",
		],
		"interruptores": {
			Vector2i(3, 4): [Vector2i(3, 3)],
			Vector2i(5, 4): [Vector2i(6, 3)],
		},
		"partir": {
			Vector2i(1, 2): [Vector2i(4, 4), Vector2i(1, 5)],
		},
	},
	{
		"nombre": "Tres llaves",
		"par": 40,
		"filas": [
			"NNNNN..NNNNNN",
			"N.NNNNNBNNNNN",
			"NNNNN....I..N",
			"N..M....NNNNN",
			"NNNNN.NNNNN.N",
			"NNNNNN..NNNNX",
		],
		"interruptores": {
			Vector2i(12, 5): [Vector2i(7, 1)],
		},
	},
]
