class_name GameData
extends RefCounted

const START := 500
const SIZES := [1, 5, 10, 25, 50, 100]
const BASE := [80, 150, 260, 420, 650, 950, 1350, 1900]
const MULT := [1.0, 1.5, 2.0]
const NAMES := ["Piccola", "Grande", "Boss"]
const KEYS := ["1", "2", "5", "10", "CF", "PA", "CH", "CT"]

# "m" = moltiplicatore dei numeri, "n" = spicchi sulla ruota, "bonus" = apre un bonus game
const SEG := {
	"1": {"t": "1", "m": 1, "col": Color("#ffd23f"), "n": 21},
	"2": {"t": "2", "m": 2, "col": Color("#29d3ff"), "n": 13},
	"5": {"t": "5", "m": 5, "col": Color("#ff7ad9"), "n": 7},
	"10": {"t": "10", "m": 10, "col": Color("#7dff6b"), "n": 4},
	"CF": {"t": "CF", "col": Color("#ff8a3d"), "n": 4, "bonus": true, "name": "Coin Flip"},
	"PA": {"t": "PA", "col": Color("#a98bff"), "n": 2, "bonus": true, "name": "Pachinko"},
	"CH": {"t": "CH", "col": Color("#ff4d4d"), "n": 2, "bonus": true, "name": "Cash Hunt"},
	"CT": {"t": "CT", "col": Color("#ffffff"), "n": 1, "bonus": true, "name": "Crazy Time"},
}

# Prezzo di uno spicchio nel negozio
const SEG_PRICE := {"1": 1, "2": 2, "5": 3, "10": 5, "CF": 5, "PA": 6, "CH": 6, "CT": 8}

const JOKERS := [
	{"id": "coin", "n": "Moneta fortunata", "d": "Il 1 paga 2:1", "p": 4},
	{"id": "bank", "n": "Salvadanaio", "d": "+50 chip a inizio di ogni round", "p": 5},
	{"id": "tilt", "n": "Ruota truccata", "d": "+3 spicchi 5, +2 spicchi 10", "p": 5},
	{"id": "hat", "n": "Cilindro", "d": "Vincite +25%", "p": 5},
	{"id": "fan", "n": "Fan dei bonus", "d": "Bonus ×2", "p": 6},
	{"id": "ins", "n": "Assicurazione", "d": "Recuperi 25% delle puntate perse", "p": 5},
	{"id": "hot", "n": "Serie calda", "d": "+10% per ogni vittoria di fila", "p": 5},
	{"id": "tip", "n": "Mancia", "d": "+$1 a ogni vittoria", "p": 4},
	{"id": "lucky", "n": "Trifoglio", "d": "20% delle vincite sui numeri vale ×2", "p": 5},
	{"id": "lure", "n": "Calamita", "d": "Il Top Slot si sposta sulla tua puntata più alta", "p": 8},
	{"id": "rich", "n": "Banchiere", "d": "+$1 ogni 100 chip a fine blind (max 5)", "p": 6},
	{"id": "wide", "n": "Rete larga", "d": "Su 3+ caselle vincite +30%", "p": 5},
	{"id": "focus", "n": "Cecchino", "d": "Su 1 sola casella vincite +50%", "p": 5},
	{"id": "rig", "n": "Moneta truccata", "d": "Il Coin Flip vince col lato migliore", "p": 7},
	{"id": "gold", "n": "Flapper d’oro", "d": "Crazy Time parte con valori ×2", "p": 7},
	{"id": "top5", "n": "Slot truccato", "d": "Il Top Slot vale almeno ×5", "p": 7},
	{"id": "refund", "n": "Cauzione", "d": "Quando vinci, ti viene restituita la puntata vincente (i chip)", "p": 6},
]

const BOSSES := [
	{"id": "nonum", "t": "I numeri pagano 1 in meno"},
	{"id": "notop", "t": "Niente Top Slot"},
	{"id": "half", "t": "Bonus dimezzati"},
	{"id": "cap", "t": "Puntata massima 60 chip"},
	{"id": "ban", "t": "Una casella è bloccata"},
]

# [moltiplicatore, peso] per il Top Slot
const TOP_WEIGHTS := [[2, 30], [3, 25], [5, 20], [10, 12], [15, 6], [20, 4], [25, 2], [50, 1], [100, 0.5], [200, 0.3], [500, 0.1]]


const RARITY := [
	{"n": "Comune", "col": Color("#009dff")},
	{"n": "Non comune", "col": Color("#35c25f")},
	{"n": "Raro", "col": Color("#fe5f55")},
]

const UPGRADES := [
	{"id": "chips", "n": "+25 chip iniziali", "d": "In ogni round parti con 25 chip in più. Per sempre.", "p": 4},
	{"id": "slot", "n": "Slot jolly", "d": "+1 posto per i jolly (massimo 7).", "p": 10},
	{"id": "reroll", "n": "Nuova offerta", "d": "Cambia le offerte del negozio. Costa $1 in più a ogni uso e si azzera a ogni round.", "p": 2},
]

# Come i mazzi di Balatro: per ora ce n'è una sola.
const WHEELS := [
	{"id": "normal", "n": "Ruota normale", "d": "La ruota classica di Crazytory: 54 spicchi e nessuna modifica alle regole."},
	{
		"id": "hunt", "n": "Ruota della caccia",
		"d": "Tutti i 10 diventano Cash Hunt, mentre gli altri bonus diventano 1.",
		"cnt": {"1": 28, "2": 13, "5": 7, "10": 0, "CF": 0, "PA": 0, "CH": 6, "CT": 0},
	},
	{
		"id": "flip", "n": "Ruota delle monete",
		"d": "Tutti i 5 e i 10 diventano Coin Flip. Tutto il resto diventa 1.",
		"cnt": {"1": 39, "2": 0, "5": 0, "10": 0, "CF": 15, "PA": 0, "CH": 0, "CT": 0},
	},
]

# Come le "stake" di Balatro: gli effetti si sommano, e si sblocca la successiva vincendo la precedente.
const STAKES := [
	{"n": "Bianca", "col": Color("#e8eef0"), "d": "Nessuna modifica alle regole."},
	{"n": "Rossa", "col": Color("#fe5f55"), "d": "Obiettivi +15%."},
	{"n": "Verde", "col": Color("#35c25f"), "d": "Parti con 100 chip in meno."},
	{"n": "Nera", "col": Color("#3a4446"), "d": "I prezzi del negozio salgono del 25%."},
	{"n": "Blu", "col": Color("#009dff"), "d": "Solo 4 slot jolly all'inizio."},
	{"n": "Oro", "col": Color("#eac058"), "d": "Obiettivi +30% invece di +15%."},
]


static func rarity_of(price: int) -> Dictionary:
	return RARITY[0 if price <= 4 else (1 if price <= 6 else 2)]


static func joker_card(j: Dictionary) -> Dictionary:
	var r := rarity_of(j["p"])
	return {"emblem": j["id"], "name": j["n"], "desc": j["d"], "tag": r["n"], "tag_col": r["col"], "tint": Emblem.tint(j["id"])}


static func upgrade_card(u: Dictionary) -> Dictionary:
	return {"emblem": u["id"], "name": u["n"], "desc": u["d"], "tag": "Potenziamento", "tag_col": Color("#eac058"), "tint": Emblem.tint(u["id"])}


static func seg_card(k: String) -> Dictionary:
	var s: Dictionary = SEG[k]
	var desc := ""
	if is_bonus(k):
		desc = "Sostituisce uno spicchio a scelta con un %s: più probabilità di attivare il bonus." % s["name"]
	else:
		desc = "Sostituisce uno spicchio a scelta con un %s (paga %d:1)." % [s["t"], s["m"]]
	var nm: String = s["name"] if s.has("name") else "Numero " + s["t"]
	return {"emblem": "seg_" + k, "name": nm, "desc": desc, "tag": "Spicchio", "tag_col": s["col"], "tint": Emblem.tint("seg_" + k)}


static func wheel_card(w: Dictionary) -> Dictionary:
	return {"emblem": "wheel_" + w["id"], "name": w["n"], "desc": w["d"], "tag": "Ruota", "tag_col": Color("#eac058"), "tint": Emblem.tint("wheel_" + w["id"])}


static func wheel(id: String) -> Dictionary:
	for w in WHEELS:
		if w["id"] == id:
			return w
	return WHEELS[0]


static func joker(id: String) -> Dictionary:
	for j in JOKERS:
		if j["id"] == id:
			return j
	return {}


static func is_bonus(key: String) -> bool:
	return SEG[key].has("bonus")


static func display_name(key: String) -> String:
	return SEG[key]["name"] if SEG[key].has("name") else SEG[key]["t"]
