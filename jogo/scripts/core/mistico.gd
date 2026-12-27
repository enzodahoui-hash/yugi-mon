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
## Teto de PM do duelo com runa (Runas). Só vale durante o duelo e não vai para o save.
var teto_pm := 0
var _hp_puro := 0  # a vida sem vida_duelo (a que conta no PM); 0 = sem bônus
var vida_duelo := 0.0  # vida a mais só nos duelos contra magos (Runas.aplicar): não entra no PM nem no save
var bonus_esp: Dictionary = {}  # bônus dos Espíritos nesta batalha {atk, def, hp}; não vai para o save
## Velocidade (decide a ordem na batalha estratégica). Calculada, não vai no save.
var vel := 50
## Golpes ensinados por Pergaminho (além dos que a espécie aprende por nível).
var golpes_ensinados: Array = []
## Golpes aprendidos acima deste nível são "novos": equipar é grátis. Depois, só com Cristal.
var golpes_vistos_nivel := 0
## Pergaminhos ainda não equipados nenhuma vez (equipar é grátis).
var ensinados_novos: Array = []
# dados persistentes (coleção)
var uid := ""
var apelido := ""
var xp := 0
var favorito := false
var plano := ""  # ataques automáticos: id do golpe que ela usa sempre; "" = um golpe em cada vez
var marcas_batalha := 0  # do nível 40 em diante: só vencendo batalhas com ela no time
var peso_kg := 0.0
var altura_m := 0.0
var estatisticas := {"batalhas": 0, "vitorias": 0, "derrotas": 0}
var capturado_em := {"data": "", "local": ""}
## Sexo: "macho" ou "femea" (sorteado 50% ao capturar ou nascer); "unico" para dragões, lendárias
## e o supremo (versão única). Não muda status. No save, o padrão é "macho".
var sexo := "macho"
## Místico Cintilante: só visual (outra cor no corpo e estrelinhas). cor_giro é o giro do tom (0,12 a 0,88).
var cintilante := false
var cor_giro := 0.0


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
	m.golpes_vistos_nivel = nv
	if iv_fixo is Dictionary:
		m.iv = iv_fixo.duplicate()
	else:
		m.iv = {"hp": rng.randi_range(0, 15), "atk": rng.randi_range(0, 15), "def": rng.randi_range(0, 15)}
	var f := fator(id, nv)
	m.hp_max = roundi(atributo(id, "hp", m.iv.hp) * f * mult_hp)
	m.atk = roundi(atributo(id, "atk", m.iv.atk) * f * mult_atk)
	m.def = roundi(atributo(id, "def", m.iv.def) * f)
	m.vel = roundi((float(e.get("vel", 50)) + (m.iv.atk + m.iv.def) * 0.25) * f)
	m.hp = m.hp_max
	m.uid = "%d-%d" % [Time.get_ticks_usec(), rng.randi()]
	# peso e altura variam por indivíduo (tamanhos PP a GG)
	var t := rng.randf_range(0.8, 1.25)
	m.peso_kg = snappedf(float(e.get("peso_kg", 20)) * t * t, 0.01)
	m.altura_m = snappedf(float(e.get("altura_m", 1.0)) * t, 0.01)
	m.ajustar_sexo()  # sem sorteio aqui (não mexe no rng das simulações): quem cria um indivíduo de verdade chama sortear_individuo/sortear_sexo
	return m


## Quanto o nível multiplica os atributos: +3% por nível. Quem vai até o 55 cresce menos do 40 em diante, para chegar
## ao teto de PM da espécie só no 55 (do 40 para baixo, igual a todo mundo).
static func fator(id: String, nv: float) -> float:
	var comum := float(Dados.progressao.mistico.nivel_max)
	var topo := float(Progressao.nivel_max_de(id))
	var ini := float(Progressao.nivel_veterano())
	if topo > comum and nv > ini:
		nv = lerpf(ini, comum, (nv - ini) / (topo - ini)) if nv < topo else comum + nv - topo
	return 1.0 + (nv - 10.0) * 0.03


## O contrário: em que nível a espécie tem este fator.
static func nivel_do_fator(id: String, f: float) -> float:
	var nv := 10.0 + (f - 1.0) / 0.03
	var comum := float(Dados.progressao.mistico.nivel_max)
	var topo := float(Progressao.nivel_max_de(id))
	var ini := float(Progressao.nivel_veterano())
	if topo > comum and nv > ini:
		return lerpf(ini, topo, (nv - ini) / (comum - ini)) if nv < comum else topo + nv - comum
	return nv


## Atributo base da espécie (sem o nível) para um IV de 0 a 15: o IV perfeito dá 100%, o IV 0 dá (1 − iv_peso).
static func atributo(id: String, chave: String, valor_iv: int) -> float:
	var e: Dictionary = Dados.especies[id]
	var p: Dictionary = e.get("poder", {})
	if p.is_empty():
		return float(e[chave]) + valor_iv
	var w := float(Dados.progressao.mistico.get("poder", {}).get("iv_peso", 0.2))
	return float(p[chave]) * (1.0 - w + w * clampf(valor_iv / 15.0, 0.0, 1.0))


## Recalcula atributos a partir de espécie, nível e IV (após subir de nível ou evoluir).
func recalcular(manter_proporcao_hp := true) -> void:
	var e: Dictionary = Dados.especies[especie_id]
	var prop := float(hp) / maxf(1.0, float(hp_max))
	var f := fator(especie_id, nivel)
	_hp_puro = 0
	hp_max = roundi(atributo(especie_id, "hp", iv.hp) * f)
	atk = roundi(atributo(especie_id, "atk", iv.atk) * f)
	def = roundi(atributo(especie_id, "def", iv.def) * f)
	vel = roundi((float(e.get("vel", 50)) + (iv.atk + iv.def) * 0.25) * f)
	if teto_pm > 0 and pm() > teto_pm:  # duelo com runa: encolhe até caber no teto
		var div := float(Dados.progressao.mistico.get("poder", {}).get("divisor_pm", 60.0))
		var a := atributo(especie_id, "atk", iv.atk)
		var d := atributo(especie_id, "def", iv.def)
		var h := atributo(especie_id, "hp", iv.hp)
		f = sqrt(teto_pm * div / (a * sqrt(d * h)))
		while true:
			hp_max = roundi(h * f)
			atk = roundi(a * f)
			def = roundi(d * f)
			if pm() <= teto_pm or f < 0.05:
				break
			f -= 0.002  # o arredondamento não pode passar do teto
		vel = roundi((float(e.get("vel", 50)) + (iv.atk + iv.def) * 0.25) * f)
	if vida_duelo > 0.0:
		_hp_puro = hp_max
		hp_max = roundi(hp_max * (1.0 + vida_duelo))
	hp = roundi(hp_max * prop) if manter_proporcao_hp else hp_max


## Põe (ou tira, com 0) o teto de PM e a vida a mais do duelo. Mantém a proporção de HP.
func por_teto(pm_max: int, vida := 0.0) -> void:
	teto_pm = pm_max
	vida_duelo = vida
	recalcular()


## Elemento que manda nas Convergências: o primeiro que não é neutro (Heptarion, só neutro, fica "neutro").
func elemento_principal() -> String:
	for el in elementos:
		if String(el) != "neutro":
			return String(el)
	return "neutro"


func nome_exibido() -> String:
	return apelido if apelido != "" else nome


func to_dict() -> Dictionary:
	return {
		"uid": uid, "especie": especie_id, "nivel": nivel, "xp": xp, "iv": iv, "hp": hp,
		"apelido": apelido, "favorito": favorito, "plano": plano, "marcas_batalha": marcas_batalha, "peso_kg": peso_kg, "altura_m": altura_m,
		"golpes": golpes, "estatisticas": estatisticas, "capturado_em": capturado_em,
		"golpes_ensinados": golpes_ensinados, "golpes_vistos_nivel": golpes_vistos_nivel,
		"ensinados_novos": ensinados_novos,
		"sexo": sexo, "cintilante": cintilante, "cor_giro": cor_giro,
	}


## Nível em que a espécie aprende o golpe (0 se não aprende por nível).
func nivel_do_golpe(gid: String) -> int:
	for par in Dados.aprende.get(especie_id, []):
		if String(par[1]) == gid:
			return int(par[0])
	return 0


## Equipar este golpe é grátis? (aprendido desde a última visita à tela Golpes, ou Pergaminho novo)
func golpe_novo(gid: String) -> bool:
	return gid in ensinados_novos or (nivel_do_golpe(gid) > golpes_vistos_nivel and nivel_do_golpe(gid) <= nivel)


## Golpes que este Místico já sabe: os da espécie até o nível atual, os equipados e os ensinados.
func golpes_aprendidos() -> Array:
	var r: Array = golpes.duplicate()
	for par in Dados.aprende.get(especie_id, []):
		if int(par[0]) <= nivel and not String(par[1]) in r:
			r.append(String(par[1]))
	for gid in golpes_ensinados:
		if not gid in r:
			r.append(gid)
	return r


## Selvagens e NPCs: equipa 2 golpes variados entre os que já sabem (um do próprio elemento,
## de preferência um dos mais recentes, e outro sorteado).
func sortear_golpes(rng: RandomNumberGenerator) -> void:
	var sabe := golpes_aprendidos()
	var proprios: Array = []
	for gid in sabe:
		if String(Dados.golpes[gid].elemento) in elementos and int(Dados.golpes[gid].poder) > 0:
			proprios.append(gid)
	if proprios.is_empty():
		return
	var recentes := proprios.slice(maxi(0, proprios.size() - 4))
	var a: String = recentes[rng.randi_range(0, recentes.size() - 1)]
	var resto: Array = sabe.filter(func(x): return x != a)
	golpes = [a] if resto.is_empty() else [a, resto[rng.randi_range(0, resto.size() - 1)]]


## Golpes que a espécie aprende em níveis futuros: [[nível, golpe], ...].
func golpes_bloqueados() -> Array:
	var r: Array = []
	for par in Dados.aprende.get(especie_id, []):
		if int(par[0]) > nivel and not String(par[1]) in golpes_ensinados:
			r.append(par)
	return r


## O Pergaminho deste golpe serve para este Místico? (elemento próprio, neutro ou afim)
func aceita_golpe(gid: String) -> bool:
	if not Dados.golpes.has(gid):
		return false
	var g: Dictionary = Dados.golpes[gid]
	if g.get("exclusivo", false):  # assinaturas e golpes de lendária: só a espécie dona
		return String(g.get("dono", "")) == especie_id
	if g.has("classe") and String(Dados.especies[especie_id].get("classe", "")) != String(g.classe):
		return false
	var ac: Array = Dados.aceita.get(especie_id, elementos + ["neutro"])
	return String(g.elemento) in ac


func ensinar(gid: String) -> bool:
	if not aceita_golpe(gid) or gid in golpes_aprendidos():
		return false
	golpes_ensinados.append(gid)
	ensinados_novos.append(gid)
	return true


## Troca o golpe equipado na posição `pos` por outro já aprendido (Cristal de Reaprendizado).
func trocar_golpe(pos: int, gid: String) -> bool:
	if pos < 0 or pos >= maxi(golpes.size(), 1) + (1 if golpes.size() < 2 else 0):
		return false
	if not gid in golpes_aprendidos() or gid in golpes:
		return false
	if pos >= golpes.size():
		golpes.append(gid)
	else:
		golpes[pos] = gid
	return true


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
	m.plano = String(d.get("plano", ""))
	m.marcas_batalha = int(d.get("marcas_batalha", 0))
	m.peso_kg = d.get("peso_kg", 0.0)
	m.altura_m = d.get("altura_m", 0.0)
	m.estatisticas = d.get("estatisticas", m.estatisticas).duplicate()
	m.capturado_em = d.get("capturado_em", m.capturado_em).duplicate()
	m.golpes_ensinados = d.get("golpes_ensinados", []).duplicate()
	m.ensinados_novos = d.get("ensinados_novos", []).duplicate()
	m.recalcular(false)
	m.hp = clampi(int(d.get("hp", m.hp_max)), 0, m.hp_max)
	m.golpes_vistos_nivel = int(d.get("golpes_vistos_nivel", m.nivel))
	m.sexo = String(d.get("sexo", "macho"))
	m.cintilante = bool(d.get("cintilante", false))
	m.cor_giro = float(d.get("cor_giro", 0.0)) if m.cintilante else 0.0
	m.ajustar_sexo()
	return m


## Regra de sexo da espécie: "so_macho", "unico" ou "" (sorteado).
static func regra_sexo(id: String) -> String:
	return String(Dados.especies[id].get("sexo", ""))


## Mantém o sexo coerente com a espécie (versão única, só macho).
func ajustar_sexo() -> void:
	match Mistico.regra_sexo(especie_id):
		"unico":
			sexo = "unico"
		"so_macho":
			sexo = "macho"
		_:
			if not sexo in ["macho", "femea"]:
				sexo = "macho"


## Sorteia o sexo pela regra da espécie (50% macho, 50% fêmea).
func sortear_sexo(rng: RandomNumberGenerator) -> void:
	sexo = "femea" if rng.randf() < 0.5 else "macho"
	ajustar_sexo()


## Chance de um encontro vir Cintilante: 1 em 100, até 1 em 50 com Percepção; lendária, 1 em 40 (progressao.json).
## Multiplicador da chance de cintilante dos encontros (Espíritos: Cintila, Vigia Estelar). O mundo atualiza.
static var mult_cintilante := 1.0
## Poção Cintilante e Poção do Talento (Pocoes.aplicar): a chance nunca fica abaixo disto.
static var piso_cintilante := 0.0
static var piso_talento := 0.0


static func chance_cintilante(percepcao: int) -> float:
	var c: Dictionary = Dados.progressao.get("cintilante", {})
	return minf(float(c.get("chance_max", 0.02)), float(c.get("chance_base", 0.01)) + percepcao * float(c.get("por_ponto_percepcao", 0.0002)))


## Torna este Místico Cintilante, com um giro de cor só dele.
func virar_cintilante(rng: RandomNumberGenerator) -> void:
	var c: Dictionary = Dados.progressao.get("cintilante", {})
	cintilante = true
	cor_giro = snappedf(rng.randf_range(float(c.get("giro_min", 0.12)), float(c.get("giro_max", 0.88))), 0.001)
	if rng.randf() < float(c.get("chance_prismatica", 0.1)):
		cor_giro += 1.0  # Prismática: a cor muda sem parar (shaders/cintilante.gdshaderinc)


## Cintilante de um grau acima: o corpo passa por todas as cores.
func prismatica() -> bool:
	return cintilante and cor_giro > 1.0


## Encontro na natureza: sorteia o sexo e a chance de Cintilante.
func sortear_individuo(rng: RandomNumberGenerator, percepcao := 0, pode_cintilar := true, filhote := false) -> void:
	sortear_sexo(rng)
	# Talentoso: às vezes vem um indivíduo com IV alto em tudo (mais variedade de PM nos encontros)
	var cfg: Dictionary = Dados.progressao.mistico.get("poder", {})
	var enc: Dictionary = Dados.progressao.encontros
	var lend := raridade in Dados.LENDARIAS
	if lend:  # lendária não vem com IV ruim (pedido do dono)
		var mn := int(enc.lendaria_iv_min)
		iv = {"hp": rng.randi_range(mn, 15), "atk": rng.randi_range(mn, 15), "def": rng.randi_range(mn, 15)}
		recalcular(false)
	if rng.randf() < maxf(piso_talento, float(enc.lendaria_talentoso_chance if lend else enc.filhote_talentoso_chance if filhote else cfg.get("talentoso_chance", 0.0))):
		var lo := int(cfg.get("talentoso_iv_min", 12))
		iv = {"hp": rng.randi_range(lo, 15), "atk": rng.randi_range(lo, 15), "def": rng.randi_range(lo, 15)}
		recalcular(false)
	if pode_cintilar and rng.randf() < maxf(piso_cintilante, maxf(Mistico.chance_cintilante(percepcao), float(Dados.progressao.cintilante.chance_lendaria) if lend else 0.0) * mult_cintilante * Eventos.mult_cintilante() * HoraEspecie.mult_cintilante(especie_id)):
		virar_cintilante(rng)


## Filhote do estábulo (quando existir): 3 em 100 se um dos pais for Cintilante; senão a regra normal.
static func chance_cintilante_filhote(pai: Mistico, mae: Mistico) -> float:
	var c: Dictionary = Dados.progressao.get("cintilante", {})
	if (pai and pai.cintilante) or (mae and mae.cintilante):
		return float(c.get("filhote_com_pai_cintilante", 0.03))
	return float(c.get("chance_base", 0.01))


## Marcas que vão ao lado do nome: ♂/♀ (nada para versão única) e ★ dourada dos Cintilantes.
## com_estrela = false: só o sexo (a tela põe a ★ num rótulo dourado à parte).
func marcas(com_estrela := true) -> String:
	var r := ""
	match sexo:
		"macho":
			r += " ♂"
		"femea":
			r += " ♀"
	if cintilante and com_estrela:
		r += " ★"
	return r


## IV geral em porcentagem (0–100).
func iv_porcento() -> int:
	return roundi((iv.hp + iv.atk + iv.def) / 45.0 * 100.0)


## Poder Místico (PM): número que resume a força.
func pm() -> int:
	var div := float(Dados.progressao.mistico.get("poder", {}).get("divisor_pm", 60.0))
	return maxi(10, roundi(atk * sqrt(float(def)) * sqrt(float(_hp_puro if _hp_puro > 0 else hp_max)) / div))


func caido() -> bool:
	return hp <= 0


func atk_efetivo() -> float:
	var v := float(atk) * (1.0 + float(bonus_esp.get("atk", 0.0)))
	if buffs.has("buff_atk"):
		v *= 1.0 + buffs.buff_atk.valor
	if buffs.has("debuff_atk"):
		v *= 1.0 - buffs.debuff_atk.valor
	if buffs.has("furia"):
		v *= 1.4
	if buffs.has("medo"):
		v *= 0.75
	return v


func def_efetiva() -> float:
	var v := float(def) * (1.0 + float(bonus_esp.get("def", 0.0)))
	if buffs.has("buff_def"):
		v *= 1.0 + buffs.buff_def.valor
	if buffs.has("debuff_def"):
		v *= 1.0 - buffs.debuff_def.valor
	if buffs.has("furia"):
		v *= 0.75
	if buffs.has("petrificado"):
		v *= 1.0 + float(buffs.petrificado.valor)
	return v


func passar_turno_buffs() -> void:
	for k in buffs.keys():
		buffs[k].turnos -= 1
		if buffs[k].turnos <= 0:
			buffs.erase(k)
