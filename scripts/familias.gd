class_name Familias
extends RefCounted

# LOS PAQUETES AGRUPADOS POR MODO, COMO EN FLOW FREE: CADA MODO TIENE SU PAQUETE NORMAL Y SUS MANÍAS (MÁS GRANDES
# Y MÁS DIFÍCILES). EL PRIMER PAQUETE DE CADA MODO ESTÁ ABIERTO; LOS DEMÁS SE ABREN AL TERMINAR EL ANTERIOR
# (TODOS SUS NIVELES GANADOS). "DESBLOQUEAR TODO" (tienda.gd) LOS ABRE TODOS.
# SOLO SE MUESTRAN LOS PAQUETES QUE EXISTEN EN niveles.gd

const LISTA := [
	{"id": "fam_clasico", "paquetes": ["facil", "intermedio", "dificil", "mania6", "mania7", "mania8", "mania9", "mania10", "mania12"]},
	{"id": "fam_puentes", "paquetes": ["puentes", "puentes2", "troll"]},
	{"id": "fam_resbaloso", "paquetes": ["resbaloso", "resbaloso2"]},
	{"id": "fam_deshielo", "paquetes": ["deshielo", "deshielo2", "deshielo3"]},
	{"id": "fam_pintura", "paquetes": ["pintura", "pintura2"]},
	{"id": "fam_portales", "paquetes": ["portales", "portales2"]},
	{"id": "fam_forja", "paquetes": ["forja", "forja2"]},
	{"id": "fam_prismas", "paquetes": ["prismas", "prismas2"]},
	{"id": "fam_cumbres", "paquetes": ["cumbres", "imanes", "cumbres2"]},
	{"id": "fam_especial", "paquetes": ["mundial", "imposible"]},
]
# ESPECIALES: EL PRIMERO TAMBIÉN PIDE ALGO (NO ESTÁ ABIERTO DE ENTRADA)
const PIDE_ANTES := {"mundial": "dificil"}

static func familias() -> Array:
	var out := []
	for f in LISTA:
		var hay := paquetes(f)
		if not hay.is_empty():
			out.append(f)
	return out

static func paquetes(f: Dictionary) -> Array:
	var out := []
	for p in f["paquetes"]:
		if Niveles.PAQUETES.has(p):
			out.append(p)
	return out

static func de(pack: String) -> Dictionary:
	for f in LISTA:
		if (f["paquetes"] as Array).has(pack):
			return f
	return {}

# EL PAQUETE QUE HAY QUE TERMINAR ANTES DE ABRIR ESTE ("" = NINGUNO)
static func requisito(pack: String) -> String:
	if PIDE_ANTES.has(pack):
		return PIDE_ANTES[pack]
	var f := de(pack)
	if f.is_empty():
		return ""
	var lista := paquetes(f)
	var i := lista.find(pack)
	return "" if i <= 0 else str(lista[i - 1])

static func abierto(pack: String) -> bool:
	if Tienda.todo_libre():
		return true
	var antes := requisito(pack)
	return antes == "" or completo(antes)

# TODOS LOS NIVELES DEL PAQUETE GANADOS (CON AL MENOS UNA ESTRELLA)
static func completo(pack: String) -> bool:
	var n := Niveles.lista_de(pack).size()
	for i in n:
		if Progreso.estrellas(pack, i) <= 0:
			return false
	return n > 0
