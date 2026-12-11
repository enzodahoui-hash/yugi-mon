class_name Mistico
extends RefCounted
## Um indivíduo de uma espécie: nível, IV e estado de batalha.

var especie_id: String
var nome: String
var elementos: Array
var raridade: String
var golpes: Array  # ids de golpe
var nivel: int
var iv := {"hp": 0, "atk": 0, "def": 0}  # 0..15 cada
var hp_max: int
var hp: int
var atk: int
var def: int
var buffs: Dictionary = {}  # nome -> {turnos, valor, ...}
# dados persistentes (coleção)
var uid := ""
var apelido := ""
var xp := 0
var favorito := false
var peso_kg := 0.0
var altura_m := 0.0
var estatisticas := {"batalhas": 0, "vitorias": 0, "derrotas": 0}
var capturado_em := {"data": "", "local": ""}


static func criar(id: String, nv: int, rng: RandomNumberGenerator, iv_fixo = null, mult_hp := 1.0, mult_atk := 1.0) -> Mistico:
	Dados.garantir()
	var m := Mistico.new()
	var e: Dictionary = Dados.especies[id]
	m.especie_id = id
	m.nome = e.nome
	m.elementos = e.elementos.duplicate()
	m.raridade = e.raridade
	m.golpes = e.golpes.duplicate()
	m.nivel = nv
	if iv_fixo is Dictionary:
		m.iv = iv_fixo.duplicate()
	else:
		m.iv = {"hp": rng.randi_range(0, 15), "atk": rng.randi_range(0, 15), "def": rng.randi_range(0, 15)}
	var f := 1.0 + (nv - 10) * 0.03
	m.hp_max = roundi((e.hp + m.iv.hp) * f * mult_hp)
	m.atk = roundi((e.atk + m.iv.atk) * f * mult_atk)
	m.def = roundi((e.def + m.iv.def) * f)
	m.hp = m.hp_max
	m.uid = "%d-%d" % [Time.get_ticks_usec(), rng.randi()]
	# peso e altura variam por indivíduo (tamanhos PP a GG)
	var t := rng.randf_range(0.8, 1.25)
	m.peso_kg = snappedf(float(e.get("peso_kg", 20)) * t * t, 0.01)
	m.altura_m = snappedf(float(e.get("altura_m", 1.0)) * t, 0.01)
	return m


## Recalcula atributos a partir de espécie, nível e IV (após subir de nível ou evoluir).
func recalcular(manter_proporcao_hp := true) -> void:
	var e: Dictionary = Dados.especies[especie_id]
	var prop := float(hp) / maxf(1.0, float(hp_max))
	var f := 1.0 + (nivel - 10) * 0.03
	hp_max = roundi((e.hp + iv.hp) * f)
	atk = roundi((e.atk + iv.atk) * f)
	def = roundi((e.def + iv.def) * f)
	hp = roundi(hp_max * prop) if manter_proporcao_hp else hp_max


func nome_exibido() -> String:
	return apelido if apelido != "" else nome


func to_dict() -> Dictionary:
	return {
		"uid": uid, "especie": especie_id, "nivel": nivel, "xp": xp, "iv": iv, "hp": hp,
		"apelido": apelido, "favorito": favorito, "peso_kg": peso_kg, "altura_m": altura_m,
		"golpes": golpes, "estatisticas": estatisticas, "capturado_em": capturado_em,
	}


static func from_dict(d: Dictionary) -> Mistico:
	Dados.garantir()
	var m := Mistico.new()
	var e: Dictionary = Dados.especies[d.especie]
	m.especie_id = d.especie
	m.nome = e.nome
	m.elementos = e.elementos.duplicate()
	m.raridade = e.raridade
	m.golpes = d.get("golpes", e.golpes).duplicate()
	m.nivel = int(d.nivel)
	m.xp = int(d.get("xp", 0))
	m.iv = {"hp": int(d.iv.hp), "atk": int(d.iv.atk), "def": int(d.iv.def)}
	m.uid = d.get("uid", "")
	m.apelido = d.get("apelido", "")
	m.favorito = d.get("favorito", false)
	m.peso_kg = d.get("peso_kg", 0.0)
	m.altura_m = d.get("altura_m", 0.0)
	m.estatisticas = d.get("estatisticas", m.estatisticas).duplicate()
	m.capturado_em = d.get("capturado_em", m.capturado_em).duplicate()
	m.recalcular(false)
	m.hp = clampi(int(d.get("hp", m.hp_max)), 0, m.hp_max)
	return m


## IV geral em porcentagem (0–100).
func iv_porcento() -> int:
	return roundi((iv.hp + iv.atk + iv.def) / 45.0 * 100.0)


## Poder Místico (PM): número que resume a força.
func pm() -> int:
	return maxi(10, roundi(atk * sqrt(float(def)) * sqrt(float(hp_max)) / 60.0))


func caido() -> bool:
	return hp <= 0


func atk_efetivo() -> float:
	var v := float(atk)
	if buffs.has("buff_atk"):
		v *= 1.0 + buffs.buff_atk.valor
	if buffs.has("debuff_atk"):
		v *= 1.0 - buffs.debuff_atk.valor
	return v


func def_efetiva() -> float:
	var v := float(def)
	if buffs.has("buff_def"):
		v *= 1.0 + buffs.buff_def.valor
	if buffs.has("debuff_def"):
		v *= 1.0 - buffs.debuff_def.valor
	return v


func passar_turno_buffs() -> void:
	for k in buffs.keys():
		buffs[k].turnos -= 1
		if buffs[k].turnos <= 0:
			buffs.erase(k)
