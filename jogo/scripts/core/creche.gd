class_name Creche
extends RefCounted
## Creche dos Místicos (data/creche.json, GDD 4.3.1 e 10): deixe um macho e uma fêmea da mesma linha e eles botam
## um ovo de tantos em tantos passos. O filhote nasce na forma inicial e herda 2 dos 3 IVs, cada um do pai ou da
## mãe; o terceiro é sorteado. Com pai ou mãe Cintilante, 1 em 100 filhotes nasce Cintilante.
## Quem entra no time, vai treinar ou sai em expedição deixa a creche sozinho.
## Save: jogador.mundo.creche = {pais: [uid, uid], anda: passos, aberta: já falou com a Cuidadora}.
## O ovo é um ovo comum da lista de Ovos com campos a mais: {linha, iv, cint}.

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var f := FileAccess.open("res://data/creche.json", FileAccess.READ)
		_cfg = JSON.parse_string(f.get_as_text()) if f else {}
	return _cfg


static func estado(j: Jogador) -> Dictionary:
	if not (j.mundo.get("creche", null) is Dictionary):
		j.mundo["creche"] = {}
	var e: Dictionary = j.mundo.creche
	if not (e.get("pais", null) is Array):
		e["pais"] = []
	e["anda"] = float(e.get("anda", 0.0))
	e["aberta"] = bool(e.get("aberta", false))
	return e


## Por que este Místico não pode ficar na creche ("" = pode).
static func motivo(j: Jogador, m: Mistico) -> String:
	if m == null:
		return "Escolha uma criatura."
	var base := Progressao.especie_base(m.especie_id)
	var e: Dictionary = Dados.especies[base]
	if not cfg().passos.has(String(e.get("raridade", ""))) or String(Dados.especies[m.especie_id].get("raridade", "")) in Dados.LENDARIAS or e.has("festa"):
		return "%s não gera filhotes." % m.nome
	if not m.sexo in ["macho", "femea"] or Mistico.regra_sexo(m.especie_id) != "" or Mistico.regra_sexo(base) != "":
		return "Só existe um sexo de %s." % m.nome
	if m.uid in j.time_ids:
		return "%s está no time." % m.nome_exibido()
	if Aprendizes.com_quem(j, m.uid) != "":
		return "%s está treinando com um aprendiz." % m.nome_exibido()
	if String(j.expedicao.get("batedor", "")) == m.uid:
		return "%s está em expedição." % m.nome_exibido()
	if Guilda.em_servico(j, m.uid):
		return "%s está num serviço da Guilda." % m.nome_exibido()
	if Ginasios.defendendo(j, m.uid):
		return "%s está defendendo um ginásio." % m.nome_exibido()
	return ""


## Os que estão na creche agora. Quem não pode mais ficar sai, e o ovo que vinha recomeça.
static func pais(j: Jogador) -> Array[Mistico]:
	var r: Array[Mistico] = []
	var e := estado(j)
	if e.pais.is_empty():
		return r
	for uid in e.pais:
		var m := j.buscar(String(uid))
		if m and motivo(j, m) == "":
			r.append(m)
	if r.size() != e.pais.size():
		e.pais = r.map(func(m): return m.uid)
		e.anda = 0.0
	return r


static func combinam(a: Mistico, b: Mistico) -> bool:
	return a != null and b != null and a.uid != b.uid and a.sexo != b.sexo \
		and Progressao.especie_base(a.especie_id) == Progressao.especie_base(b.especie_id)


static func casal(j: Jogador) -> bool:
	var p := pais(j)
	return p.size() == 2 and combinam(p[0], p[1])


## Deixa uma criatura na creche. Se não combina com quem está lá, começa um casal novo; se já há uma do mesmo
## sexo, troca de lugar com ela. Retorna "" ou o motivo.
static func deixar(j: Jogador, m: Mistico) -> String:
	var erro := motivo(j, m)
	if erro != "":
		return erro
	var p := pais(j)
	var e := estado(j)
	if m.uid in e.pais:
		return ""
	var ficam := p.filter(func(o): return combinam(o, m))
	e.pais = ficam.map(func(o): return o.uid) + [m.uid]
	e.anda = 0.0
	return ""


static func tirar(j: Jogador, uid: String) -> void:
	var e := estado(j)
	if uid in e.pais:
		e.pais.erase(uid)
		e.anda = 0.0


# ---------------------------------------------------------------- as linhas que podem ter filhotes

## Linhas em que o mago tem macho e fêmea livres: [{base, machos: [Mistico], femeas: [Mistico]}], as mais raras antes.
## Uma passada só no estábulo, para continuar rápido com milhares de criaturas.
static func linhas(j: Jogador) -> Array:
	var por := {}
	for m in j.estabulo:
		if motivo(j, m) != "":
			continue
		var b := Progressao.especie_base(m.especie_id)
		if not por.has(b):
			por[b] = {"base": b, "machos": [], "femeas": []}
		por[b]["machos" if m.sexo == "macho" else "femeas"].append(m)
	var r: Array = por.values().filter(func(l): return not l.machos.is_empty() and not l.femeas.is_empty())
	var ordem: Array = cfg().passos.keys()
	for l in r:
		for k in ["machos", "femeas"]:
			l[k].sort_custom(func(a, b): return soma_iv(a) > soma_iv(b))
	r.sort_custom(func(a, b):
		var ra := ordem.find(String(Dados.especies[a.base].raridade))
		var rb := ordem.find(String(Dados.especies[b.base].raridade))
		return String(Dados.especies[a.base].nome) < String(Dados.especies[b.base].nome) if ra == rb else ra > rb)
	return r


static func soma_iv(m: Mistico) -> int:
	return int(m.iv.hp) + int(m.iv.atk) + int(m.iv.def)


## Põe o melhor casal da linha: o de maior IV ou, para as ligas com teto, o de ATK baixo com HP e DEF altos.
static func melhor_casal(j: Jogador, linha: Dictionary, para_ligas := false) -> void:
	var nota := func(m: Mistico) -> int: return int(m.iv.hp) + int(m.iv.def) - int(m.iv.atk) if para_ligas else soma_iv(m)
	var par: Array = []
	for k in ["machos", "femeas"]:
		var melhor: Mistico = linha[k][0]
		for m in linha[k]:
			if nota.call(m) > nota.call(melhor):
				melhor = m
		par.append(melhor)
	if estado(j).pais == par.map(func(m): return m.uid):  # já são eles: o ovo que vinha continua
		return
	estado(j).pais = []
	for m in par:
		deixar(j, m)


# ---------------------------------------------------------------- o ovo

static func raridade(base: String) -> String:
	return String(Dados.especies[base].get("raridade", "comum"))


static func passos_do_ovo(base: String) -> float:
	return float(cfg().passos.get(raridade(base), 400))


## Quantos passos faltam para o casal botar o próximo ovo (-1 = não há casal).
static func faltam(j: Jogador) -> int:
	if not casal(j):
		return -1
	return maxi(0, ceili(passos_do_ovo(Progressao.especie_base(pais(j)[0].especie_id)) - float(estado(j).anda) - 0.001))


## IV do filhote: 2 dos 3 vêm do pai ou da mãe, o outro é sorteado.
static func herdar(a: Mistico, b: Mistico, rng: RandomNumberGenerator) -> Dictionary:
	var ordem := ["hp", "atk", "def"]
	for i in range(2, 0, -1):  # embaralha com o rng do jogo (os testes repetem)
		var k := rng.randi_range(0, i)
		var t: String = ordem[i]
		ordem[i] = ordem[k]
		ordem[k] = t
	var iv := {}
	for i in 3:
		iv[ordem[i]] = int((a if rng.randf() < 0.5 else b).iv[ordem[i]]) if i < int(cfg().get("herda", 2)) else rng.randi_range(0, 15)
	return iv


## O mago andou: conta para o casal. Quando completa e há lugar, bota o ovo na lista de Ovos e recomeça.
## Devolve o ovo novo ou {}. Sem lugar, o ovo espera pronto na creche.
static func andar(j: Jogador, casas: float, rng: RandomNumberGenerator) -> Dictionary:
	if not (j.mundo.get("creche", null) is Dictionary) or (j.mundo.creche.get("pais", []) as Array).size() < 2 or not casal(j):
		return {}
	var e := estado(j)
	var p := pais(j)
	var base := Progressao.especie_base(p[0].especie_id)
	var total := passos_do_ovo(base)
	e.anda = minf(total, float(e.anda) + casas)
	if float(e.anda) < total - 0.001 or Ovos.cheio(j):
		return {}
	e.anda = 0.0
	var rar := raridade(base)
	var d := roundf(float(Ovos.info(rar).distancia) * float(cfg().choca))
	var ovo := {"r": rar, "falta": d, "total": d, "linha": base, "iv": herdar(p[0], p[1], rng),
		"cint": Mistico.chance_cintilante_filhote(p[0], p[1])}
	Ovos.lista(j).append(ovo)
	Ovos.preencher(j)
	j.diario["ovos_creche"] = int(j.diario.get("ovos_creche", 0)) + 1
	return ovo
