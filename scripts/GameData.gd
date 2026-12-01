class_name GameData
extends RefCounted

const START := 500
const SIZES := [1, 5, 10, 25, 50, 100]
const BASE := [80, 150, 260, 420, 650, 950, 1350, 1900]
const MULT := [1.0, 1.5, 2.0]
const NAMES := ["Piccola", "Grande", "Boss"]
const KEYS := ["1", "2", "5", "10", "21", "CF", "PA", "CH", "CT"]

# "m" = moltiplicatore dei numeri, "n" = spicchi sulla ruota, "bonus" = apre un bonus game
const SEG := {
	"1": {"t": "1", "m": 1, "col": Color("#ffd23f"), "n": 21},
	"2": {"t": "2", "m": 2, "col": Color("#29d3ff"), "n": 13},
	"5": {"t": "5", "m": 5, "col": Color("#ff7ad9"), "n": 7},
	"10": {"t": "10", "m": 10, "col": Color("#7dff6b"), "n": 4},
	"21": {"t": "21", "m": 21, "col": Color("#ff9d3d"), "n": 0},
	"CF": {"t": "CF", "col": Color("#ff8a3d"), "n": 4, "bonus": true, "name": "Coin Flip"},
	"PA": {"t": "PA", "col": Color("#a98bff"), "n": 2, "bonus": true, "name": "Pachinko"},
	"CH": {"t": "CH", "col": Color("#ff4d4d"), "n": 2, "bonus": true, "name": "Cash Hunt"},
	"CT": {"t": "CT", "col": Color("#ffffff"), "n": 1, "bonus": true, "name": "Crazy Time"},
}

# Prezzo di uno spicchio nel negozio
const SEG_PRICE := {"1": 1, "2": 2, "5": 3, "10": 5, "21": 9, "CF": 5, "PA": 6, "CH": 6, "CT": 8}

const JOKERS := [
	{"id": "coin", "n": "Moneta fortunata", "d": "Il 1 paga 2:1", "p": 4},
	{"id": "tilt", "n": "Ruota truccata", "d": "+3 spicchi 5, +2 spicchi 10", "p": 5},
	{"id": "hat", "n": "Cilindro", "d": "Vincite +25%", "p": 5},
	{"id": "fan", "n": "Fan dei bonus", "d": "Bonus ×2", "p": 6},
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
]

## Nuovi jolly. `unlock.event` è il contatore permanente passato a SaveData.record_joker_event().
const NEW_JOKERS := [
	{"id": "two_faces", "r": "comune", "n": "Due Facce", "d": "Il segmento 2 paga +1:1.", "p": 4, "unlock": {"event": "win_round_2", "target": 1, "hint": "Vinci un round usando una puntata sul 2."}},
	{"id": "five_fold", "r": "comune", "n": "Cinquina", "d": "Il segmento 5 paga +1:1.", "p": 4, "unlock": {"event": "win_spin_5", "target": 1, "hint": "Vinci un giro puntando sul 5."}},
	{"id": "perfect_ten", "r": "comune", "n": "Dieci Perfetto", "d": "Il segmento 10 paga +2:1.", "p": 5, "unlock": {"event": "win_spin_10", "target": 1, "hint": "Vinci su 10."}},
	{"id": "number_hunter_c", "r": "comune", "n": "Cacciatore di Numeri", "d": "+20% alle vincite sui numeri.", "p": 5, "unlock": {"event": "numeric_wins", "target": 5, "hint": "Vinci 5 giri con puntate numeriche."}},
	{"id": "specialist", "r": "comune", "n": "Specialista", "d": "+35% se punti su una sola casella, anche bonus.", "p": 5, "unlock": {"event": "single_slot_round", "target": 1, "hint": "Supera un round puntando sempre su una sola casella."}},
	{"id": "rising_scale", "r": "comune", "n": "Scala Crescente", "d": "Se punti su 1, 2, 5 e 10, le vincite numeriche aumentano del 50%.", "p": 6, "unlock": {"event": "four_numbers_round", "target": 1, "hint": "Punta su 1, 2, 5 e 10 senza bonus nello stesso giro e vinci il round."}},
	{"id": "loaded_die", "r": "comune", "n": "Dado Truccato", "d": "+25% se punti su esattamente due caselle numeriche.", "p": 5, "unlock": {"event": "two_numbers_round", "target": 1, "hint": "Vinci con puntate su due sole caselle numeriche, senza bonus."}},
	{"id": "even_time", "r": "comune", "n": "Pari Time", "d": "+20% ai numeri 2 e 10.", "p": 4, "unlock": {"event": "even_only_win", "target": 1, "hint": "Vinci un giro puntando solo sul 2 o sul 10."}},
	{"id": "hot_number", "r": "comune", "n": "Numero Caldo", "d": "Ogni vittoria numerica consecutiva dà +20% alle successive, fino a una perdita.", "p": 5, "unlock": {"event": "numeric_streak_2", "target": 1, "hint": "Ottieni due vittorie consecutive sui numeri."}},
	{"id": "minimum_cover", "r": "comune", "n": "Copertura Minima", "d": "Con almeno 4 caselle puntate recuperi 5 chip per ogni casella non vincente.", "p": 5, "unlock": {"event": "six_nonwinning_bets", "target": 1, "hint": "Punta esattamente su 6 caselle e nessuna deve vincere in quel giro."}},
	{"id": "violet_carrot", "r": "comune", "n": "Carota Viola", "d": "+50% a tutte le vincite; ha il 20% di deteriorarsi a ogni round.", "p": 5, "unlock": {"event": "round_win", "target": 1, "hint": "Vinci un round."}},
	{"id": "dry_bet", "r": "comune", "n": "Scommessa Secca", "d": "Su una sola casella: +50% punti; se perdi, perdi anche il 10% dei chip rimasti.", "p": 6, "unlock": {"event": "one_spin_single_bet_round", "target": 1, "hint": "Vinci un round in un giro puntando una sola casella."}},
	{"id": "prudent_double", "r": "comune", "n": "Raddoppio Prudente", "d": "Le puntate da 10 chip o meno per casella vincono +100%.", "p": 6, "unlock": {"event": "round_max10", "target": 1, "hint": "Vinci un round con puntate da 10 chip o meno per casella."}},
	{"id": "heavy_hand", "r": "comune", "n": "Mano Pesante", "d": "La casella con la puntata più alta paga +20%.", "p": 6, "unlock": {"event": "heavy_bet_round", "target": 1, "hint": "Vinci un round dopo aver puntato almeno 450 chip su una casella."}},
	{"id": "minimum_bet", "r": "comune", "n": "Puntata Minima", "d": "Se ogni casella ha 5 chip o meno, la vincita aumenta del 75%.", "p": 6, "unlock": {"event": "max5_fast_round", "target": 1, "hint": "Supera un round in meno di 7 giri senza superare 5 chip per casella."}},
	{"id": "cf_fan", "r": "comune", "n": "Fan del Coin Flip", "d": "Coin Flip paga +25% punti.", "p": 5, "unlock": {"event": "cf_wins", "target": 20, "hint": "Vinci 20 Coin Flip."}},
	{"id": "coin_collector", "r": "comune", "n": "Collezionista di Monete", "d": "Ogni Coin Flip vinto dà $3.", "p": 5, "unlock": {"event": "cf_win_rich", "target": 1, "hint": "Vinci un Coin Flip con almeno $20."}},
	{"id": "treasure_hunt", "r": "comune", "n": "Caccia al Tesoro", "d": "Cash Hunt paga +30%.", "p": 5, "unlock": {"event": "ch_wins", "target": 20, "hint": "Vinci 20 Cash Hunt."}},
	{"id": "lucky_hand", "r": "comune", "n": "Mano Fortunata", "d": "In Cash Hunt hai una scelta extra.", "p": 6, "unlock": {"event": "ch12_wheel", "target": 1, "hint": "Completa la run con almeno 12 Cash Hunt sulla ruota."}},
	{"id": "gold_ball", "r": "comune", "n": "Pallina d'Oro", "d": "Pachinko paga +30%.", "p": 5, "unlock": {"event": "pa_wins", "target": 15, "hint": "Vinci 15 Pachinko."}},
	{"id": "extra_bounce", "r": "comune", "n": "Rimbalzo Extra", "d": "In Pachinko il moltiplicatore minimo aumenta di 10.", "p": 6, "unlock": {"event": "pa_min_hits", "target": 5, "hint": "Ottieni il valore minimo in Pachinko 5 volte."}},
	{"id": "showtime", "r": "comune", "n": "Showtime", "d": "Crazy Time paga +25%.", "p": 5, "unlock": {"event": "ct_wins", "target": 12, "hint": "Vinci 12 Crazy Time."}},
	{"id": "gold_ticket", "r": "comune", "n": "Biglietto Dorato", "d": "Ogni bonus vinto dà $2.", "p": 5, "unlock": {"event": "two_bonus_types_round", "target": 1, "hint": "Vinci due tipi diversi di bonus nello stesso round."}},
	{"id": "lucky_slice_plus", "r": "comune", "n": "Spicchio Fortunato Plus", "d": "Due caselle casuali ricevono +50% alle vincite per il round.", "p": 6, "unlock": {"event": "five_types_run", "target": 1, "hint": "Vinci su 5 tipi di casella diversi nella stessa partita."}},

	{"id": "chain_bonus", "r": "non comune", "n": "Bonus a Catena", "d": "Dopo un bonus vinto, il bonus successivo paga +25%.", "p": 6, "unlock": {"event": "two_bonuses_round", "target": 1, "hint": "Vinci due bonus nello stesso round."}},
	{"id": "bonus_fanatics", "r": "non comune", "n": "Fanatici dei Bonus", "d": "Ogni tipo di bonus diverso vinto nel round aumenta i successivi del 30%, fino al 120%.", "p": 7, "unlock": {"event": "three_bonus_types_round", "target": 1, "hint": "Vinci tre tipi diversi di bonus nello stesso round."}},
	{"id": "bonus_return", "r": "non comune", "n": "Bonus di Ritorno", "d": "Dopo una perdita, la puntata successiva paga +120%.", "p": 7, "unlock": {"event": "two_losses_then_bonus", "target": 1, "hint": "Perdi due puntate di fila e poi vinci un bonus."}},
	{"id": "house_wins", "r": "non comune", "n": "La Casa Vince", "d": "Bonus +20%; numeri -10%.", "p": 7, "unlock": {"event": "bonus_last_round_win", "target": 1, "hint": "Supera un round con un bonus come ultima vincita."}},
	{"id": "free_spin", "r": "non comune", "n": "Free Spin", "d": "Ogni 3 bonus vinti, la ruota gira ancora gratis con la puntata precedente.", "p": 8, "unlock": {"event": "three_bonus_streak", "target": 1, "hint": "Vinci 3 bonus consecutivamente."}},
	{"id": "historic_max", "r": "non comune", "n": "Massimo Storico", "d": "Con Top Slot ×10 o più, +25% alla vincita colpita.", "p": 7, "unlock": {"event": "top10_win", "target": 1, "hint": "Vinci con un Top Slot di almeno ×10."}},
	{"id": "safe_top", "r": "non comune", "n": "Top Slot Assicurato", "d": "Se il Top Slot non è su una casella puntata, guadagni $1.", "p": 6, "unlock": {"event": "unbet_top", "target": 25, "hint": "Completa 25 giri con il Top Slot su una casella non puntata."}},
	{"id": "tight_net", "r": "non comune", "n": "Rete Stretta", "d": "Con 3 o meno tipi di casella attivi, +50% alle vincite.", "p": 7, "unlock": {"event": "narrow_round", "target": 1, "hint": "Vinci un round puntando solo 3 o meno caselle."}},
	{"id": "full_wheel", "r": "non comune", "n": "Ruota Completa", "d": "Se sono presenti gli 8 tipi di casella, +20% alle vincite.", "p": 7, "unlock": {"event": "full_wheel_round", "target": 10, "hint": "Vinci 10 round puntando tutti gli 8 tipi di casella."}},
	{"id": "compass", "r": "non comune", "n": "Bussola", "d": "Dopo un'uscita non puntata, il Top Slot successivo evita quella casella.", "p": 6, "unlock": {"event": "three_losses_round_win", "target": 1, "hint": "Vinci un round dopo almeno 3 giri senza vincite."}},
	{"id": "number_hunter_u", "r": "non comune", "n": "Cacciatore di Numeri", "d": "Ogni vittoria su un numero aggiunge +5% alle future vincite numeriche.", "p": 7, "unlock": {"event": "numeric_caselle_wins", "target": 50, "hint": "Vinci 50 volte su caselle numeriche."}},
	{"id": "restructuring", "r": "non comune", "n": "Ristrutturazione", "d": "Dopo un round boss ricevi $5.", "p": 7, "unlock": {"event": "boss_350", "target": 1, "hint": "Supera un boss con più di 350 chip al completamento."}},
	{"id": "emergency_brake", "r": "non comune", "n": "Freno d'Emergenza", "d": "Una volta per round, sotto 100 chip e senza vincite fa uscire la puntata più alta.", "p": 8, "unlock": {"event": "five_losses_round", "target": 1, "hint": "Supera un round dopo almeno 5 perdite consecutive."}},
	{"id": "dealer_discount", "r": "non comune", "n": "Sconto del Croupier", "d": "I jolly costano $1 in meno, minimo $1.", "p": 7, "unlock": {"event": "jokers_bought", "target": 50, "hint": "Acquista 50 jolly."}},
	{"id": "regular_customer", "r": "non comune", "n": "Cliente Abituale", "d": "Ogni acquisto nello shop ha il 50% di dare una briscola casuale.", "p": 7, "unlock": {"event": "four_shop_buys", "target": 1, "hint": "Compra 4 oggetti nello stesso negozio."}},
	{"id": "smoke_seller", "r": "non comune", "n": "Venditore di Fumo", "d": "Vendere un consumabile dà $2 extra.", "p": 6, "unlock": {"event": "consumables_sold", "target": 1, "hint": "Vendi un consumabile."}},
	{"id": "energy_saving", "r": "non comune", "n": "Risparmio Energetico", "d": "Se termini il round con almeno metà dei chip iniziali, ottieni $2.", "p": 7, "unlock": {"event": "half_chips_round", "target": 1, "hint": "Supera un round conservando almeno metà dei chip iniziali."}},
	{"id": "patience", "r": "non comune", "n": "Pazienza", "d": "Se servi almeno 6 giri per superare il round, ottieni $2.", "p": 7, "unlock": {"event": "six_spins_round", "target": 1, "hint": "Supera un round dopo almeno 6 giri."}},
	{"id": "miracle", "r": "non comune", "n": "Miracolo", "d": "Se superi il target di almeno il 50%, ottieni $3.", "p": 7, "unlock": {"event": "round_target_150", "target": 1, "hint": "Supera un round con almeno il 50% di punti oltre il target."}},

	{"id": "double_jackpot", "r": "raro", "n": "Doppio Jackpot", "d": "Una volta per round, il Top Slot si applica anche alla seconda puntata più alta.", "p": 10, "unlock": {"event": "top_slot_hits", "target": 50, "hint": "Prendi il Top Slot 50 volte."}},
	{"id": "carrot", "r": "raro", "n": "Carota", "d": "Raddoppia ogni moltiplicatore. Compare solo dopo aver deteriorato Carota Viola nella stessa partita.", "p": 14, "unlock": {"event": "violet_carrot_broke", "target": 1, "hint": "Fai deteriorare Carota Viola."}},
	{"id": "rising_fortune", "r": "raro", "n": "Fortuna Crescente", "d": "Aumenta il Top Slot di 5.", "p": 10, "unlock": {"event": "run_wins", "target": 1, "hint": "Vinci una partita."}},
	{"id": "jackpot_risk", "r": "raro", "n": "Rischio Jackpot", "d": "Top Slot fino a ×500; ×2 e ×3 diventano più probabili.", "p": 10, "unlock": {"event": "top50_win", "target": 1, "hint": "Vinci con un Top Slot di almeno ×50."}},
	{"id": "maintenance", "r": "raro", "n": "Manutentore", "d": "Dopo ogni round puoi cambiare uno spicchio; massimo 3 volte, poi si autodistrugge.", "p": 11, "unlock": {"event": "boss_rounds_won_24", "target": 24, "hint": "Supera 24 round boss."}},
	{"id": "wear", "r": "raro", "n": "Usura", "d": "+$5 a ogni round; ogni 3 round un jolly casuale resta inattivo per un round.", "p": 12, "unlock": {"event": "rounds_won_run_6", "target": 1, "hint": "Supera 6 round in una partita."}},
	{"id": "flash_loan", "r": "raro", "n": "Prestito Lampo", "d": "Una volta per partita, sotto 10 chip ricevi 20 chip; i round successivi hanno target +15%.", "p": 10, "unlock": {"event": "win_after_under10", "target": 1, "hint": "Completa un round dopo essere sceso sotto 10 chip."}},
	{"id": "vip_customer", "r": "raro", "n": "Cliente VIP", "d": "Ogni tre acquisti, il prossimo jolly costa $0.", "p": 11, "unlock": {"event": "shop_buys_all", "target": 150, "hint": "Acquista 150 cose."}},
	{"id": "deal_hunter", "r": "raro", "n": "Cacciatore di Offerte", "d": "Se esci dal negozio senza comprare, il prossimo reroll è gratis.", "p": 9, "unlock": {"event": "empty_shops", "target": 50, "hint": "Lascia 50 negozi senza acquistare."}},
	{"id": "unstoppable", "r": "raro", "n": "Inarrestabile", "d": "Dopo 3 vittorie consecutive da almeno 100 punti, +50% fino alla prima perdita.", "p": 12, "unlock": {"event": "four_100_wins", "target": 1, "hint": "Ottieni 4 vittorie consecutive da almeno 100 punti."}},
	{"id": "last_spin", "r": "raro", "n": "Ultimo Giro", "d": "Sotto 50 chip le vincite aumentano del 150%.", "p": 11, "unlock": {"event": "win_started_under25", "target": 1, "hint": "Vinci un giro iniziandolo con meno di 25 chip."}},
	{"id": "comeback", "r": "raro", "n": "Rimonta", "d": "Dopo 5 giri, sotto metà target e con meno di 250 chip: +30%.", "p": 10, "unlock": {"event": "comeback_round", "target": 1, "hint": "Supera un round dopo essere stato sotto metà target al quinto giro."}},
	{"id": "long_round", "r": "raro", "n": "Round Lungo", "d": "Nei round Grandi +50%; nei Piccoli -30%.", "p": 10, "unlock": {"event": "big_rounds", "target": 30, "hint": "Supera 30 round Grandi."}},
	{"id": "boss_tax", "r": "raro", "n": "Tassa del Boss", "d": "Nei boss +30%; nei round normali -10%.", "p": 11, "unlock": {"event": "boss_rounds_2", "target": 2, "hint": "Supera 2 round boss."}},
	{"id": "anti_boss_shield", "r": "raro", "n": "Scudo anti-Boss", "d": "Quando venduto, ignora l'effetto negativo del boss attuale.", "p": 10, "unlock": {"event": "boss_rounds_30", "target": 30, "hint": "Supera 30 boss."}},
	{"id": "countermeasure", "r": "raro", "n": "Contromisura", "d": "Quando appare un boss, scegli tra due effetti casuali.", "p": 12, "unlock": {"event": "boss_rounds_50", "target": 50, "hint": "Supera 50 boss."}},
	{"id": "boss_debt", "r": "raro", "n": "Debito Boss", "d": "Nei boss ricevi +100 chip, ma il target del boss aumenta del 15%.", "p": 11, "unlock": {"event": "boss_under50", "target": 1, "hint": "Supera un boss avendo meno di 50 chip."}},

	{"id": "silver_hack", "r": "leggendario", "n": "Hack argenteo", "d": "Il Top Slot si applica a tutte le caselle puntate; i suoi valori massimi sono meno probabili.", "p": 14, "unlock": {"event": "top100_win", "target": 1, "hint": "Vinci con un Top Slot ×100 o superiore."}},
	{"id": "cycles", "r": "leggendario", "n": "33,550,336 Cycles", "d": "Se vinci sulla casella del Top Slot, rigira gratis con la stessa puntata fino a 3 volte.", "p": 16, "unlock": {"event": "top_only_round", "target": 1, "hint": "Supera un round prendendo solo caselle con Top Slot."}},
	{"id": "nagito", "r": "leggendario", "n": "Nagito", "d": "Ogni vincita paga ×4 oppure non paga.", "p": 16, "unlock": {"event": "top200_win", "target": 1, "hint": "Prendi una casella con Top Slot ×200 o superiore."}},
	{"id": "inception", "r": "leggendario", "n": "Inception", "d": "Ogni Crazy Time vinto aumenta del 20% le vincite future della partita.", "p": 15, "unlock": {"event": "ct_wins_run15", "target": 1, "hint": "Vinci Crazy Time 15 volte nella stessa partita."}},
	{"id": "c_moon", "r": "leggendario", "n": "C-Moon", "d": "In Pachinko i moltiplicatori alti hanno più probabilità.", "p": 15, "unlock": {"event": "pa_max", "target": 1, "hint": "Ottieni il moltiplicatore massimo in Pachinko."}},
	{"id": "solo_leveling", "r": "leggendario", "n": "Solo Leveling", "d": "+15% a tutte le vincite per ogni boss superato.", "p": 16, "unlock": {"event": "round_32_finished", "target": 1, "hint": "Completa il round 32 nella stessa partita."}},
	{"id": "stonks", "r": "leggendario", "n": "Stonks", "d": "Un consumabile a caso che hai si duplica quando esci dal negozio.", "p": 14, "unlock": {"event": "consumables_used", "target": 200, "hint": "Usa 200 consumabili."}},
	{"id": "all_in_red", "r": "leggendario", "n": "Tutto sul rosso", "d": "Su una sola casella: vincita ×30; se perdi, perdi anche il 20% dei chip rimasti.", "p": 18, "unlock": {"event": "single_slot_ante_no_cons", "target": 1, "hint": "Vinci un'ante puntando sempre su una sola casella e senza consumabili."}},
]

static func all_jokers() -> Array:
	return JOKERS + NEW_JOKERS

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
		"id": "hunt", "n": "Ruota della caccia", "unlock": "normal_CH_6",
		"d": "54 spicchi: 24 × 1, 13 × 2, 7 × 5, 4 × 10 e 6 Cash Hunt. Nessun altro bonus.",
		"cnt": {"1": 24, "2": 13, "5": 7, "10": 4, "CF": 0, "PA": 0, "CH": 6, "CT": 0},
	},
	{
		"id": "flip", "n": "Ruota delle monete", "unlock": "normal_CF_10",
		"d": "54 spicchi: 15 × 1, 13 × 2, 7 × 5, 4 × 10 e 15 Coin Flip. Nessun altro bonus.",
		"cnt": {"1": 15, "2": 13, "5": 7, "10": 4, "CF": 15, "PA": 0, "CH": 0, "CT": 0},
	},
	{
		"id": "twentyone", "n": "Ruota Ventuno", "unlock": "win_any",
		"d": "Nessun bonus. 54 spicchi: 22 × 1, 14 × 2, 7 × 5, 4 × 10 e 7 × 21. I 21 restano esclusivi di questa ruota.",
		"cnt": {"1": 22, "2": 14, "5": 7, "10": 4, "21": 7, "CF": 0, "PA": 0, "CH": 0, "CT": 0},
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
	var r := _rarity(j)
	var emblem := joker_emblem(str(j["id"]))
	return {"emblem": emblem, "name": j["n"], "desc": j["d"], "tag": r["n"], "tag_col": r["col"], "tint": Emblem.tint(emblem)}


## Riusa gli emblemi base per i jolly correlati, senza introdurre asset esterni.
static func joker_emblem(id: String) -> String:
	var is_base := false
	for j in JOKERS:
		if j["id"] == id:
			is_base = true
			break
	if not is_base:
		return id
	var maps := {
		"two_faces": "seg_2", "five_fold": "seg_5", "perfect_ten": "seg_10",
		"number_hunter_c": "focus", "specialist": "focus", "rising_scale": "top5",
		"loaded_die": "rig", "even_time": "seg_2", "hot_number": "hot",
		"minimum_cover": "wide", "violet_carrot": "hot", "dry_bet": "focus",
		"prudent_double": "tip", "heavy_hand": "rich", "minimum_bet": "chips",
		"cf_fan": "coin", "coin_collector": "coin", "treasure_hunt": "seg_CH",
		"lucky_hand": "seg_CH", "gold_ball": "seg_PA", "extra_bounce": "seg_PA",
		"showtime": "seg_CT", "gold_ticket": "tip", "lucky_slice_plus": "top5",
		"chain_bonus": "fan", "bonus_fanatics": "fan", "bonus_return": "reroll",
		"house_wins": "tilt", "free_spin": "reroll", "historic_max": "top5",
		"safe_top": "top5", "tight_net": "focus", "full_wheel": "tilt",
		"compass": "lure", "number_hunter_u": "focus", "restructuring": "slot",
		"emergency_brake": "lure", "dealer_discount": "tip", "regular_customer": "tip",
		"smoke_seller": "reroll", "energy_saving": "tip", "patience": "slot",
		"miracle": "seg_CT", "double_jackpot": "top5", "carrot": "hot",
		"rising_fortune": "top5", "jackpot_risk": "top5", "maintenance": "slot",
		"wear": "tip", "flash_loan": "chips", "vip_customer": "tip",
		"deal_hunter": "reroll", "unstoppable": "hot", "last_spin": "lure",
		"comeback": "reroll", "long_round": "slot", "boss_tax": "rich",
		"anti_boss_shield": "lure", "countermeasure": "lure", "boss_debt": "rich",
		"silver_hack": "top5", "cycles": "reroll", "nagito": "focus",
		"inception": "seg_CT", "c_moon": "seg_PA", "solo_leveling": "hot",
		"stonks": "chips", "all_in_red": "focus",
	}
	return maps.get(id, id)


static func _rarity(j: Dictionary) -> Dictionary:
	match str(j.get("r", "")):
		"comune": return RARITY[0]
		"non comune": return RARITY[1]
		"raro": return {"n": "Raro", "col": Color("#fe5f55")}
		"leggendario": return {"n": "Leggendario", "col": Color("#eac058")}
		_: return rarity_of(int(j["p"]))


## La carta della collezione non rivela nome, effetto o rarità finché il jolly è bloccato.
static func locked_joker_card(j: Dictionary, progress: int) -> Dictionary:
	var req: Dictionary = j.get("unlock", {})
	var target := maxi(1, int(req.get("target", 1)))
	var hint := str(req.get("hint", "Completa l'obiettivo per sbloccarlo."))
	return {
		"emblem": "lock",
		"name": "???",
		"desc": "%s\nProgresso: %d/%d" % [hint, mini(progress, target), target],
		"tag": "Bloccato",
		"tag_col": Color("#9fb3b5"),
		"tint": Color("#3a4446"),
	}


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


# ---------------------------------------------------------------- consumabili

const MAX_CONS := 3
const BONUS_LEVEL := 0.15  # +15% al moltiplicatore finale del bonus per livello
const NUMBER_LEVEL := 0.5  # +0,5 al pagamento del numero per livello

const SUITS := {
	"d": {"n": "Denari", "col": Color("#e0a82e")},
	"c": {"n": "Coppe", "col": Color("#d9434f")},
	"s": {"n": "Spade", "col": Color("#3b6fc9")},
	"b": {"n": "Bastoni", "col": Color("#4a9a4e")},
}

# kind: ace / three = carte di briscola (potenziano un segmento), arcana = forza il prossimo giro
const CONSUMABLES := [
	{"id": "ace_d", "kind": "ace", "suit": "d", "n": "Asso di Denari", "target": "CF", "p": 6},
	{"id": "ace_c", "kind": "ace", "suit": "c", "n": "Asso di Coppe", "target": "CH", "p": 6},
	{"id": "ace_s", "kind": "ace", "suit": "s", "n": "Asso di Spade", "target": "PA", "p": 6},
	{"id": "ace_b", "kind": "ace", "suit": "b", "n": "Asso di Bastoni", "target": "CT", "p": 6},
	{"id": "three_d", "kind": "three", "suit": "d", "n": "Tre di Denari", "target": "1", "p": 4},
	{"id": "three_c", "kind": "three", "suit": "c", "n": "Tre di Coppe", "target": "2", "p": 4},
	{"id": "three_s", "kind": "three", "suit": "s", "n": "Tre di Spade", "target": "5", "p": 4},
	{"id": "three_b", "kind": "three", "suit": "b", "n": "Tre di Bastoni", "target": "10", "p": 4},
	{"id": "arc_1", "kind": "arcana", "n": "Il Bagatto", "num": "I", "target": "1", "p": 3},
	{"id": "arc_2", "kind": "arcana", "n": "La Papessa", "num": "II", "target": "2", "p": 3},
	{"id": "arc_5", "kind": "arcana", "n": "Il Papa", "num": "V", "target": "5", "p": 4},
	{"id": "arc_10", "kind": "arcana", "n": "La Ruota della Fortuna", "num": "X", "target": "10", "p": 5},
	{"id": "arc_CF", "kind": "arcana", "n": "La Giustizia", "num": "XI", "target": "CF", "p": 5},
	{"id": "arc_CH", "kind": "arcana", "n": "L'Eremita", "num": "IX", "target": "CH", "p": 6},
	{"id": "arc_PA", "kind": "arcana", "n": "La Torre", "num": "XVI", "target": "PA", "p": 6},
	{"id": "arc_CT", "kind": "arcana", "n": "Il Matto", "num": "0", "target": "CT", "p": 8},
	# Hanafuda: carte rare che applicano un sigillo a un singolo spicchio fisico.
	{"id": "hana_crane", "kind": "hanafuda", "n": "Crane", "seal": "red", "p": 10},
	{"id": "hana_curtain", "kind": "hanafuda", "n": "Curtain", "seal": "purple", "p": 10},
	{"id": "hana_moon", "kind": "hanafuda", "n": "Moon", "seal": "blue", "p": 10},
	{"id": "hana_rainman", "kind": "hanafuda", "n": "Rainman", "seal": "cyan", "p": 12},
	{"id": "hana_phoenix", "kind": "hanafuda", "n": "Phoenix", "seal": "gold", "p": 12},
]

const SEALS := {
	"red": {"name": "Sigillo Rosso", "short": "R", "color": Color("#e8334a"), "effect": "Rigira gratis la ruota con la stessa puntata."},
	"purple": {"name": "Sigillo Viola", "short": "V", "color": Color("#a98bff"), "effect": "Crea un Arcano casuale."},
	"blue": {"name": "Sigillo Blu", "short": "B", "color": Color("#2f6bff"), "effect": "Crea una carta di briscola casuale."},
	"cyan": {"name": "Sigillo Azzurro", "short": "A", "color": Color("#29d3ff"), "effect": "Crea una Hanafuda casuale."},
	"gold": {"name": "Sigillo Oro", "short": "$", "color": Color("#ffd23f"), "effect": "Guadagni $5."},
}

static func seal(id: String) -> Dictionary:
	return SEALS.get(id, {})


static func cons(id: String) -> Dictionary:
	for c in CONSUMABLES:
		if c["id"] == id:
			return c
	return {}


static func cons_card(id: String, levels: Dictionary = {}) -> Dictionary:
	var c := cons(id)
	if c.is_empty():
		return {}
	if c["kind"] == "hanafuda":
		var seal_data := seal(c["seal"])
		return {
			"emblem": "hana_" + str(c["seal"]),
			"name": c["n"],
			"desc": "Scegli un singolo spicchio della ruota e applica il %s. %s" % [seal_data["name"], seal_data["effect"]],
			"tag": "Hanafuda",
			"tag_col": Color("#d7f7ff"),
			"tint": seal_data["color"].darkened(0.35),
		}
	var k: String = c["target"]
	var tn := display_name(k)
	var lvl := int(levels.get(k, 0))
	var desc := ""
	var tag := ""
	var tag_col: Color = Color("#a98bff")
	var emblem := ""
	match c["kind"]:
		"ace":
			desc = "Alza di 1 il livello di %s: +15%% al moltiplicatore finale del bonus per livello. Livello attuale: %d." % [tn, lvl]
			tag = "Briscola"
			tag_col = SUITS[c["suit"]]["col"]
			emblem = "brisc_A_" + c["suit"]
		"three":
			var base: int = SEG[k]["m"]
			desc = "Alza di 1 il livello del %s: +0,5 al pagamento per livello (ora %s:1). Livello attuale: %d." % [tn, Style.fmt(base + NUMBER_LEVEL * lvl), lvl]
			tag = "Briscola"
			tag_col = SUITS[c["suit"]]["col"]
			emblem = "brisc_3_" + c["suit"]
		_:
			desc = "Il prossimo giro della ruota si ferma su %s. Il Top Slot e le puntate restano indipendenti. Ne vale uno alla volta." % tn
			tag = "Arcano"
			emblem = "arc_" + k
	return {"emblem": emblem, "name": c["n"], "desc": desc, "tag": tag, "tag_col": tag_col, "tint": Emblem.tint(emblem), "num": c.get("num", "")}


static func joker(id: String) -> Dictionary:
	for j in all_jokers():
		if j["id"] == id:
			return j
	return {}


static func is_bonus(key: String) -> bool:
	return SEG[key].has("bonus")


static func display_name(key: String) -> String:
	return SEG[key]["name"] if SEG[key].has("name") else SEG[key]["t"]
