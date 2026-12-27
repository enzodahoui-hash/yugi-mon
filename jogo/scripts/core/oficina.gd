class_name Oficina
extends RefCounted
## Mural da Oficina (Fase P, docs/briefings/oficina-desbloqueios.md): desbloqueios pagos com Aço Negro.
## A Seiva Arcana saiu daqui em 24/12 (pedido do dono): é só da Árvore Arcana.
## Dados em data/oficina.json (gerado por ferramentas/gerar_oficina.py). Save: Jogador.oficina (ids), Jogador.picareta_equipada.
## Os nós casa_N são o mesmo ampliar da casa (Casa.ampliar): comprado em qualquer lugar, vale nos dois.

const PICARETAS := ["picareta_comum", "picareta_verde", "picareta_azul", "picareta_vermelha", "picareta_amarela"]
const PISO_BATIDA := 3.5

static var _nos: Dictionary = {}


static func ramos() -> Array:
	return Dados.oficina.get("ramos", [])


static func no(id: String) -> Dictionary:
	if _nos.is_empty():
		for r in ramos():
			for n in r.nos:
				var c: Dictionary = n.duplicate()
				c["ramo"] = r.id
				_nos[String(n.id)] = c
	return _nos.get(id, {})


static func _nivel_casa(id: String) -> int:
	return int(id.substr(5)) if id.begins_with("casa_") else 0


static func tem(j: Jogador, id: String) -> bool:
	var nc := _nivel_casa(id)
	if nc > 0:
		return Casa.nivel(j) >= nc
	return id in j.oficina


static func valor(j: Jogador, chave: String) -> float:
	var t := 0.0
	for id in j.oficina:
		t += float(no(String(id)).get("valores", {}).get(chave, 0.0))
	return t


## O maior valor entre os nós comprados (botas e luvas substituem, não somam).
static func maior(j: Jogador, chave: String) -> float:
	var t := 0.0
	for id in j.oficina:
		t = maxf(t, float(no(String(id)).get("valores", {}).get(chave, 0.0)))
	return t


## Preço em Aço: a casa usa o preço do construtor (data/casa.json).
static func preco_aco(id: String) -> int:
	var nc := _nivel_casa(id)
	if nc > 0:
		return int(Casa.info_nivel(nc).get("custo", no(id).get("aco", 0)))
	return int(no(id).get("aco", 0))


## Só para testes que não são sobre as provas.
static var sem_provas := false


## Feitos que o nó pede além do preço: [{texto, tem, meta, ok}]. Contam desde sempre (os mesmos números das conquistas).
static func provas(j: Jogador, id: String) -> Array:
	var r: Array = []
	if sem_provas:
		return r
	var ret := {}
	for p in no(id).get("provas", []):
		if ret.is_empty() and String(p.tipo) in ["mistico", "bestiario", "raridade"]:
			ret = Conquistas.retrato(j)
		var v := Conquistas.valor(j, p, ret)
		r.append({"texto": String(p.texto), "tem": mini(v, int(p.meta)), "meta": int(p.meta), "ok": v >= int(p.meta)})
	return r


## "" = provas feitas; senão "Provas: 1 de 3 feitas."
static func falta_provas(j: Jogador, id: String) -> String:
	var l := provas(j, id)
	var ok := l.filter(func(p): return p.ok).size()
	return "" if ok == l.size() else "Provas: %d de %d feitas." % [ok, l.size()]


## "" se pode comprar, senão o que falta.
static func motivo(j: Jogador, id: String) -> String:
	var d := no(id)
	if d.is_empty():
		return "Desbloqueio desconhecido."
	if tem(j, id):
		return "Já é seu."
	if d.get("em_breve", false):
		return "Em breve."
	var falta: Array = []
	for p in d.pais:
		if not tem(j, String(p)):
			falta.append(String(no(String(p)).nome))
	var nv := int(d.nivel)
	var nc := _nivel_casa(id)
	if nc > 0:
		nv = int(Casa.info_nivel(nc).get("nivel_mago", nv))
	if j.nivel < nv:
		falta.append("nível %d" % nv)
	if not falta.is_empty():
		return "Precisa: " + ", ".join(falta) + "."
	var fp := falta_provas(j, id)
	if fp != "":
		return fp
	if j.inventario.aco_negro < preco_aco(id):
		return "Falta Aço Negro (%s de %s)." % [Rotina.milhar(j.inventario.aco_negro), Rotina.milhar(preco_aco(id))]
	return ""


## O que chegou junto com a última compra (móvel e kit dos Ofícios), para a tela mostrar.
static var recado := ""


static func comprar(j: Jogador, id: String) -> String:
	recado = ""
	var m := motivo(j, id)
	if m != "":
		return m
	if _nivel_casa(id) > 0:
		if not Casa.ampliar(j):
			return Casa.pode_ampliar(j)
	else:
		j.inventario.aco_negro -= preco_aco(id)
		j.oficina.append(id)
	if id in PICARETAS:
		j.picareta_equipada = id  # a melhor comprada entra sozinha
	recado = Oficios.ao_comprar(j, id)
	var kit := int(no(id).valores.get("kit_isca", 0))
	if kit > 0:
		j.inventario.adicionar("isca_aromatica", kit)
		recado = "%d iscas foram para a mochila. A receita está na Alquimia." % kit
	return ""


# ================================================================ picaretas

static func picareta(j: Jogador) -> String:
	return j.picareta_equipada if tem(j, j.picareta_equipada) else "picareta_comum"


static func equipar_picareta(j: Jogador, id: String) -> String:
	if not id in PICARETAS or not tem(j, id):
		return "Você não tem essa picareta."
	j.picareta_equipada = id
	return ""


## Tempo de uma batida: base da picareta, menos as peças (Cabo, Empunhadura), menos os talentos e o Vigor. Piso 3,5 s.
static func duracao_batida(j: Jogador) -> float:
	var base := float(no(picareta(j)).valores.get("batida", 7.0)) - valor(j, "menos_batida")
	var desconto := minf(0.6, Talentos.bonus(j, "batida"))
	return maxf(PISO_BATIDA, base * (1.0 - int(j.atributos.get("vigor", 0)) * 0.01) * (1.0 - desconto))


## +% de Aço da picareta equipada e da Lâmina (soma com espíritos e talentos).
static func bonus_aco(j: Jogador) -> float:
	return float(no(picareta(j)).valores.get("aco", 0.0)) + valor(j, "aco") - float(_so_picaretas_aco(j))


static func _so_picaretas_aco(j: Jogador) -> float:  # as picaretas compradas e não equipadas não contam
	var t := 0.0
	for id in PICARETAS:
		if tem(j, id):
			t += float(no(id).valores.get("aco", 0.0))
	return t


## A cada N batidas com a Picareta Amarela, uma vale ×5 (0 = sem Golpe Lendário).
static func golpe_lendario(j: Jogador) -> int:
	return int(no(picareta(j)).valores.get("golpe_lendario", 0))


# ================================================================ outros ramos

static func mult_velocidade(j: Jogador) -> float:
	return (1.0 + maior(j, "velocidade")) * Atributos.mult_velocidade(j) * (1.0 + Cozinha.bonus(j, "velocidade") + Armadura.bonus(j, "velocidade"))


static func bonus_excelente(j: Jogador) -> float:
	return maior(j, "excelente")


static func mult_cintilante(j: Jogador) -> float:
	return maxf(1.0, maior(j, "cintilante")) * (1.0 + Cozinha.bonus(j, "cintilante"))


## Alcance da luz do mago nos lugares escuros (a Lanterna de Cristal substitui a de Mineiro).
static func mult_luz(j: Jogador) -> float:
	return 1.0 + maior(j, "luz")


## Bússola de Veios: o minimapa mostra as pedras e aparece também na mina.
static func ve_veios(j: Jogador) -> bool:
	return maior(j, "ver_veios") > 0.0


## Lanterna de Cristal: raridade e batidas em cima de cada pedra.
static func ve_pedras(j: Jogador) -> bool:
	return maior(j, "ver_pedras") > 0.0


static func foto_extra(j: Jogador) -> bool:
	return maior(j, "foto_extra") > 0.0


static func preco_decoracao(j: Jogador, preco: int) -> int:
	return roundi(preco * (1.0 - maior(j, "desconto_decoracao")))


static func preco_loja(j: Jogador, item: String, preco: int) -> int:
	var d := 0.0
	if item == "selo_cobre":
		d = valor(j, "desconto_cobre")
	elif item in ["selo_prata", "selo_ouro", "selo_diamante"]:
		d = valor(j, "desconto_nobre")
	return Cerco.preco(j, roundi(preco * (1.0 - d)))


## Até quanto custa um móvel que a Loja de Móveis vende para este mago.
static func moveis_ate(j: Jogador) -> int:
	return int(maior(j, "moveis_ate"))


static func movel_liberado(j: Jogador, preco: int) -> bool:
	return preco <= moveis_ate(j)


## Ao carregar um save antigo: os móveis que o mago já tinha continuam à venda (libera a faixa de preço deles).
static func migrar(j: Jogador) -> void:
	if not bool(j.diario.get("mistica_devolvida", false)):  # uma vez por save: a Seiva Arcana que o Mural já cobrou volta
		j.diario["mistica_devolvida"] = true
		var q := 0
		for id in j.oficina:
			q += int(no(String(id)).get("devolve", 0))
		if q > 0:
			j.inventario.essencia_mistica += q
			j.avisos.append("A Oficina agora cobra só Aço Negro: %s de Seiva Arcana voltaram para você. Use na Árvore Arcana." % Rotina.milhar(q))
	for id in ["picareta_comum", "moveis_comuns"]:
		if not id in j.oficina:
			j.oficina.append(id)
	var mais_caro := 0
	var c := Casa.estado(j)
	for id in c.inventario_moveis:
		mais_caro = maxi(mais_caro, int(Casa.movel(String(id)).get("preco", 0)))
	for mv in c.moveis:
		mais_caro = maxi(mais_caro, int(Casa.movel(String(mv.id)).get("preco", 0)))
	for id in ["moveis_verdes", "moveis_azuis", "moveis_vermelhos", "moveis_amarelos"]:
		if mais_caro > moveis_ate(j) and not id in j.oficina:
			j.oficina.append(id)
