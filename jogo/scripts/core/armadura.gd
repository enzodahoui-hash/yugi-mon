class_name Armadura
extends RefCounted
## Armadura do mago (aprovada em 27/12): cinco peças, cada uma cuida de uma coisa. Dados em data/armaduras.json.
## Vale nas lutas do mapa e nas raids. No Circuito e em qualquer duelo contra mago ela não entra (P5): quem soma é
## `Espiritos.bonus_criatura`, que essas lutas não usam. O desenho do mago continua sendo o do traje (P4).
## Save: Jogador.mundo.armadura {seq, pecas: [{uid, peca, conj, rar, nv, falhas, linhas: [[efeito, valor]]}],
## salvos: [{peça: uid}, ×3], ativo}. Só guarda coisa que o mago achou; sem a chave, começa vazia.

const ORDEM := ["chapeu", "manto", "luvas", "botas", "cajado"]
const RARIDADES := ["comum", "rara", "epica", "lendaria"]
const NIVEL_MAX := 10


static func cfg() -> Dictionary:
	return Dados.armaduras


static func liberada(j: Jogador) -> bool:
	return j.nivel >= int(cfg().nivel)


static func estado(j: Jogador) -> Dictionary:
	if not j.mundo.get("armadura") is Dictionary:
		j.mundo["armadura"] = {"seq": 0, "pecas": [], "salvos": [{}, {}, {}], "ativo": 1}
	return j.mundo.armadura


static func pecas(j: Jogador) -> Array:
	return estado(j).pecas


static func buscar(j: Jogador, uid: int) -> Dictionary:
	for p in pecas(j):
		if int(p.uid) == uid:
			return p
	return {}


# ================================================================ nomes

static func tipo(p: Dictionary) -> Dictionary:
	return cfg().pecas[String(p.peca)]


static func conjunto(p: Dictionary) -> Dictionary:
	return cfg().conjuntos[String(p.conj)]


static func nome(p: Dictionary) -> String:
	var n := int(p.get("nv", 0))
	return "%s %s%s" % [tipo(p).nome, conjunto(p).de, " +%d" % n if n > 0 else ""]


static func nome_raridade(r: String) -> String:
	return {"comum": "comum", "rara": "rara", "epica": "épica", "lendaria": "lendária"}[r]


static func icone(peca: String, conj: String) -> String:
	return "arm_%s_%s" % [peca, conj]


## O reino que combina com um tipo de criatura ("dragao" → "fogo"); sem par, sorteia.
static func conj_do_tipo(t: String, rng: RandomNumberGenerator) -> String:
	for c in cfg().conjuntos:
		if t in cfg().conjuntos[c].tipos:
			return c
	var l: Array = cfg().conjuntos.keys()
	return String(l[rng.randi_range(0, l.size() - 1)])


# ================================================================ valores

static func _mult(p: Dictionary) -> float:
	return 1.0 + float(cfg().por_reforco) * int(p.nv)


## O que a peça dá sozinha: {efeito: valor}, sem as linhas extras.
static func efeitos(p: Dictionary, nv := -1) -> Dictionary:
	var r := {}
	var k := 1.0 + float(cfg().por_reforco) * (nv if nv >= 0 else int(p.nv))
	var i := RARIDADES.find(String(p.rar))
	for e in tipo(p).efeitos:
		var v := float(tipo(p).efeitos[e][i]) * k
		r[e] = roundf(v) if e == "percepcao" else v
	return r


static func texto_efeito(e: String, v: float) -> String:
	var n: String = cfg().efeitos[e]
	if e in ["percepcao", "mana"]:
		return "+%d %s" % [roundi(v), n]
	return "%s%s%% %s" % ["−" if e == "ovos" else "+", pct(v), n]


## 0,0704 → "7"; 0,012 → "1,2".
static func pct(v: float) -> String:
	var x := snappedf(v * 100.0, 0.1)
	return ("%d" % roundi(x)) if is_equal_approx(x, roundf(x)) else ("%.1f" % x).replace(".", ",")


# ================================================================ o que está vestido

static func vestidas(j: Jogador) -> Dictionary:
	return estado(j).salvos[ativo(j)]


static func ativo(j: Jogador) -> int:
	return clampi(int(estado(j).ativo), 0, estado(j).salvos.size() - 1)


## As peças que o mago veste agora, na ordem do corpo.
static func no_corpo(j: Jogador) -> Array:
	if not j.mundo.get("armadura") is Dictionary:
		return []
	var v := vestidas(j)
	var r: Array = []
	for s in ORDEM:
		if v.has(s):
			var p := buscar(j, int(v[s]))
			if not p.is_empty():
				r.append(p)
	return r


## Está em algum dos três conjuntos salvos?
static func em_uso(j: Jogador, uid: int) -> bool:
	for s in estado(j).salvos:
		for k in s:
			if int(s[k]) == uid:
				return true
	return false


static func vestir(j: Jogador, uid: int) -> void:
	var p := buscar(j, uid)
	if not p.is_empty():
		vestidas(j)[String(p.peca)] = uid


static func tirar(j: Jogador, peca: String) -> void:
	vestidas(j).erase(peca)


## Quantas peças de cada reino estão no corpo.
static func contagem(j: Jogador) -> Dictionary:
	var r := {}
	for p in no_corpo(j):
		r[p.conj] = int(r.get(p.conj, 0)) + 1
	return r


## Soma de um efeito (peças e linhas), com o teto dele. Os de luta passam por `bonus_luta`.
static func bonus(j: Jogador, e: String) -> float:
	if not j:
		return 0.0
	var t := 0.0
	for p in no_corpo(j):
		t += float(efeitos(p).get(e, 0.0))
		for l in p.linhas:
			if l[0] == e:
				t += float(l[1])
	return minf(t, float(cfg().tetos.get(e, 1000.0)))


## O que a armadura soma na luta para uma criatura destes tipos: {atk, def, hp}, cada um até +10% (P2).
static func bonus_luta(j: Jogador, tipos: Array) -> Dictionary:
	var r := {"atk": bonus(j, "atk"), "def": bonus(j, "def"), "hp": bonus(j, "hp")}
	var c := contagem(j)
	for id in c:
		if not cfg().conjuntos[id].tipos.any(func(t): return t in tipos):
			continue
		for n in cfg().bonus_conjunto:
			if int(c[id]) >= int(n):
				for k in cfg().bonus_conjunto[n]:
					r[k] += float(cfg().bonus_conjunto[n][k])
	for k in r:
		r[k] = minf(float(r[k]), float(cfg().teto_luta))
	return r


## Percepção do mago com o chapéu: só nos encontros (a criatura rara aparece mais).
static func percepcao(j: Jogador) -> int:
	return int(j.atributos.percepcao) + roundi(bonus(j, "percepcao"))


## A peça com o reforço mais alto entre as vestidas ({} = nenhuma): acende a aura do mago.
static func mais_reforcada(j: Jogador) -> Dictionary:
	var m := {}
	for p in no_corpo(j):
		if int(p.nv) > int(m.get("nv", 0)):
			m = p
	return m


## A carta do cajado épico ou lendário ("" = não tem), usada uma vez por luta.
static func carta(j: Jogador) -> String:
	for p in no_corpo(j):
		if p.peca == "cajado":
			return carta_de(p)
	return ""


static func carta_de(p: Dictionary) -> String:
	var id := "cajado_%s_%s" % [p.conj, p.rar]
	return id if String(p.peca) == "cajado" and cfg().cartas.has(id) else ""


## Lutas do mapa e raids: a carta do cajado vem primeiro e a mana das linhas entra.
static func aplicar_batalha(j: Jogador, b: Batalha) -> void:
	b.mana = mini(b.mana_max, b.mana + int(bonus(j, "mana")))
	var c := carta(j)
	if c != "":
		b.deck.push_front(c)


# ================================================================ ganhar

static func _sortear_linha(rng: RandomNumberGenerator, ja: Array) -> Array:
	var ops: Array = cfg().faixas.keys().filter(func(e): return not e in ja)
	var e := String(ops[rng.randi_range(0, ops.size() - 1)])
	var f: Array = cfg().faixas[e]
	return [e, float(f[0]) if f[0] == f[1] else snappedf(rng.randf_range(f[0], f[1]), 0.001)]


## Uma peça nova na mochila de armaduras. Cheia, a comum solta mais fraca vira pó sozinha.
static func ganhar(j: Jogador, peca: String, rar: String, conj: String, rng: RandomNumberGenerator) -> Dictionary:
	var e := estado(j)
	e.seq = int(e.seq) + 1
	var p := {"uid": e.seq, "peca": peca, "conj": conj, "rar": rar, "nv": 0, "falhas": 0, "linhas": []}
	for i in int(cfg().linhas[rar]):
		p.linhas.append(_sortear_linha(rng, p.linhas.map(func(l): return l[0])))
	e.pecas.append(p)
	AlbumArmadura.registrar(j, p)
	if e.pecas.size() > int(cfg().mochila):
		var fraca := {}
		for q in e.pecas:
			if q != p and not em_uso(j, int(q.uid)) and int(q.nv) == 0 and (fraca.is_empty() or poder(q) < poder(fraca)):
				fraca = q
		if not fraca.is_empty():
			desmontar(j, int(fraca.uid))
	return p


static func sortear_raridade(tabela: String, rng: RandomNumberGenerator) -> String:
	var d := rng.randf()
	var t: Dictionary = cfg().sorteios[tabela]
	for r in t:
		d -= float(t[r])
		if d < 0.0:
			return r
	return String(t.keys()[0])


## Item de prêmio de uma peça: "armadura_<peça>_<raridade>_<reino>". `Rotina.dar` entrega.
static func item(peca: String, rar: String, conj: String) -> String:
	return "armadura_%s_%s_%s" % [peca, rar, conj]


## "armadura_botas_rara_fogo" → {peca, rar, conj, nv}.
static func do_item(id: String) -> Dictionary:
	var s := id.split("_")
	return {"peca": s[1], "rar": s[2], "conj": s[3] if s.size() > 3 else "fogo", "nv": 0}


## E6: cada atividade solta uma peça. `el`: tipo do lugar; `i`: estrela da raid menos 1; `especial`: chefe da Torre,
## castelo tomado ou invasão completa (peça garantida). Devolve o id do item ("" = não caiu nada).
static func sortear_queda(j: Jogador, onde: String, el: String, rng: RandomNumberGenerator, i := 0, especial := false, mult := 1.0) -> String:
	if not liberada(j):
		return ""
	var a: Dictionary = cfg().achar[onde]
	var ch := float(a.chance[clampi(i, 0, 4)]) if a.chance is Array else float(a.chance)
	if not especial and rng.randf() >= ch * mult:
		return ""
	var tab := String(a.sorteio[clampi(i, 0, 4)]) if a.sorteio is Array else String(a.sorteio)
	if especial:
		tab = String(a.get("chefe", a.get("tomou", a.get("todos", tab))))
	return item(String(a.peca), sortear_raridade(tab, rng), conj_do_tipo(el, rng))


## Sorteia e já entrega. Devolve o texto do aviso ("" = nada).
static func achar(j: Jogador, onde: String, el: String, rng: RandomNumberGenerator, i := 0, mult := 1.0) -> String:
	var id := sortear_queda(j, onde, el, rng, i, false, mult)
	if id == "":
		return ""
	receber(j, id, rng)
	return texto_item(id)


static func receber(j: Jogador, id: String, rng: RandomNumberGenerator) -> void:
	var d := do_item(id)
	ganhar(j, d.peca, d.rar, d.conj, rng)


static func texto_item(id: String) -> String:
	var d := do_item(id)
	return "%s (armadura %s)" % [nome(d), nome_raridade(d.rar)]


# ================================================================ reforço (E2)

static func _aco_do(p: Dictionary, n: int) -> int:
	return roundi(float(cfg().reforco.aco[n]) * float(cfg().reforco.mult[p.rar]) / 50.0) * 50


## {aco, minerio, chance} do próximo reforço; {} no +10. A Forja da casa em nível alto dá desconto no Aço.
static func custo_reforco(j: Jogador, p: Dictionary) -> Dictionary:
	var n := int(p.nv)
	if n >= NIVEL_MAX:
		return {}
	return {"aco": roundi(_aco_do(p, n) * (1.0 - Forja.desconto(j))), "minerio": int(cfg().reforco.minerio[n]),
		"chance": minf(1.0, float(cfg().reforco.chance[n]) + float(cfg().reforco.por_falha) * int(p.falhas))}


static func motivo_reforco(j: Jogador, p: Dictionary) -> String:
	if int(p.nv) >= NIVEL_MAX:
		return "Esta peça já está no +10."
	if not Forja.aberta(j, 0):
		return "Falta a Forja da casa: compre a %s no Mural da Oficina." % String(Forja.fornalha(0).nome)
	var c := custo_reforco(j, p)
	if j.inventario.aco_negro < int(c.aco):
		return "Falta Aço Negro (%s de %s)." % [Rotina.milhar(j.inventario.aco_negro), Rotina.milhar(int(c.aco))]
	if Casa.quanto_tem(j, "fragmento_minerio") < int(c.minerio):
		return "Faltam Lascas de Minério (%d de %d): caem na mina e a Joalheria vende." % [Casa.quanto_tem(j, "fragmento_minerio"), int(c.minerio)]
	return ""


## Tenta. A falha gasta o material, não tira nada da peça e aumenta a próxima chance. {ok, subiu, motivo}
static func reforcar(j: Jogador, uid: int, rng: RandomNumberGenerator) -> Dictionary:
	var p := buscar(j, uid)
	var m := motivo_reforco(j, p) if not p.is_empty() else "Peça não encontrada."
	if m != "":
		return {"ok": false, "subiu": false, "motivo": m}
	var c := custo_reforco(j, p)
	j.inventario.gastar_aco(int(c.aco))
	Casa.gastar(j, "fragmento_minerio", int(c.minerio))
	var subiu := rng.randf() < float(c.chance)
	if subiu:
		p.nv = int(p.nv) + 1
		p.falhas = 0
		j.diario["armadura_reforco"] = maxi(int(j.diario.get("armadura_reforco", 0)), int(p.nv))
	else:
		p.falhas = int(p.falhas) + 1
	return {"ok": true, "subiu": subiu, "motivo": ""}


# ================================================================ passar o reforço (E3)

## A diferença de preço entre as raridades (senão reforçar uma comum e passar sairia barato), com um mínimo por nível.
static func custo_passar(de: Dictionary, para: Dictionary) -> int:
	var dif := 0
	for n in range(int(para.nv), int(de.nv)):
		dif += _aco_do(para, n) - _aco_do(de, n)
	return maxi(dif, int(cfg().passar_aco_por_nivel) * int(de.nv))


## O reforço de `de` vai inteiro para `para` (mesma peça do corpo). "" ou o motivo de não dar.
static func motivo_passar(j: Jogador, de: Dictionary, para: Dictionary) -> String:
	if de.is_empty() or para.is_empty() or de.peca != para.peca or int(de.uid) == int(para.uid):
		return "Escolha outra peça do mesmo tipo."
	if int(de.nv) <= int(para.nv):
		return "A outra peça precisa ter mais reforço."
	if j.inventario.aco_negro < custo_passar(de, para):
		return "Falta Aço Negro (%s de %s)." % [Rotina.milhar(j.inventario.aco_negro), Rotina.milhar(custo_passar(de, para))]
	return ""


static func passar(j: Jogador, uid_de: int, uid_para: int) -> String:
	var de := buscar(j, uid_de)
	var para := buscar(j, uid_para)
	var m := motivo_passar(j, de, para)
	if m != "":
		return m
	j.inventario.gastar_aco(custo_passar(de, para))
	para.nv = int(de.nv)
	para.falhas = int(de.falhas)
	de.nv = 0
	de.falhas = 0
	return ""


## A peça mais reforçada do mesmo tipo que pode passar o reforço para esta ({} = nenhuma).
static func doadora(j: Jogador, p: Dictionary) -> Dictionary:
	var m := {}
	for q in pecas(j):
		if q.peca == p.peca and int(q.nv) > int(p.nv) and int(q.nv) > int(m.get("nv", 0)):
			m = q
	return m


# ================================================================ linhas extras (E5) e desmontar

static func custo_linha(p: Dictionary) -> int:
	return int(cfg().sortear_po.get(p.rar, 0))


## Sorteia de novo uma linha, pagando Pó Espiritual. "" ou o motivo.
static func sortear_de_novo(j: Jogador, uid: int, i: int, rng: RandomNumberGenerator) -> String:
	var p := buscar(j, uid)
	if p.is_empty() or i < 0 or i >= p.linhas.size():
		return "Linha não encontrada."
	if j.inventario.quantidade("po_espiritual") < custo_linha(p):
		return "Falta Pó Espiritual (%d de %d)." % [j.inventario.quantidade("po_espiritual"), custo_linha(p)]
	j.inventario.remover("po_espiritual", custo_linha(p))
	var ja: Array = []
	for k in p.linhas.size():
		if k != i:
			ja.append(p.linhas[k][0])
	p.linhas[i] = _sortear_linha(rng, ja)
	return ""


## O que volta ao desmontar: Pó pela raridade e metade do Aço do reforço que a peça tem.
static func devolve(p: Dictionary) -> Dictionary:
	var aco := 0
	for n in int(p.nv):
		aco += _aco_do(p, n)
	return {"po": int(cfg().desmontar.po[p.rar]), "aco": roundi(aco * float(cfg().desmontar.aco_devolve))}


static func desmontar(j: Jogador, uid: int) -> bool:
	var p := buscar(j, uid)
	if p.is_empty() or em_uso(j, uid):
		return false
	var d := devolve(p)
	j.inventario.adicionar("po_espiritual", int(d.po))
	j.inventario.aco_negro += int(d.aco)
	estado(j).pecas.erase(p)
	return true


## As que "Desmontar fracas" leva: soltas, comuns ou raras, sem reforço, e piores que a melhor do mesmo tipo.
static func fracas(j: Jogador) -> Array:
	return pecas(j).filter(func(p):
		return int(p.nv) == 0 and p.rar in ["comum", "rara"] and not em_uso(j, int(p.uid)) \
			and pecas(j).any(func(q): return q != p and q.peca == p.peca and poder(q) > poder(p)))


# ================================================================ três conjuntos salvos (E8)

## Veste o conjunto i e troca os espíritos junto. Vazio, começa com as melhores peças para ele.
static func usar_salvo(j: Jogador, i: int) -> bool:
	if i == ativo(j) or i < 0 or i >= cfg().salvos.size():
		return false
	estado(j).ativo = i
	Espiritos.usar_deck(j, int(cfg().salvos[i].deck))
	if j.espiritos_equipados.is_empty() and not j.espiritos.is_empty():
		Espiritos.montar_deck(j)
	if vestidas(j).is_empty():
		montar(j)
	return true


## Quanto a peça serve ao conjunto salvo i: primeiro o que ele procura, depois a força dela.
static func nota(p: Dictionary, i: int) -> float:
	var n := 0.0
	var ef := efeitos(p)
	for e in cfg().salvos[i].procura:
		var peso := 0.02 if e in ["percepcao", "mana"] else 1.0
		n += float(ef.get(e, 0.0)) * peso
		for l in p.linhas:
			if l[0] == e:
				n += float(l[1]) * peso
	return n * 100000.0 + poder(p)


static func montar(j: Jogador) -> void:
	var i := ativo(j)
	for s in ORDEM:
		var m := {}
		for p in pecas(j):
			if p.peca == s and (m.is_empty() or nota(p, i) > nota(m, i)):
				m = p
		if not m.is_empty():
			vestidas(j)[s] = int(m.uid)


## A peça solta que é melhor que a vestida neste lugar ({} = não há).
static func melhor_solta(j: Jogador, s: String) -> Dictionary:
	var i := ativo(j)
	var agora := buscar(j, int(vestidas(j).get(s, -1)))
	var m := agora
	for p in pecas(j):
		if p.peca == s and (m.is_empty() or nota(p, i) > nota(m, i)):
			m = p
	return m if m != agora else {}


# ================================================================ força da peça

static func poder(p: Dictionary) -> int:
	var c: Dictionary = cfg().poder
	return roundi(float(c.peca[p.rar]) * (1.0 + float(c.por_reforco) * int(p.nv))) + int(c.linha) * p.linhas.size()
