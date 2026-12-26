class_name Casa
extends RefCounted
## Casa do jogador (Fase M, docs/briefings/reinos-vivos-e-casa.md): 5 níveis (M3), armazém dos baús (M4),
## móveis livres com o Modo Decorar e a Loja de Móveis (M6) e os cômodos da Mansão Arcana (M5).
## Dados: data/casa.json (níveis, gerado por ferramentas/gerar_casa.py) e data/moveis.json (catálogo).
## Save (Jogador.casa): {nivel, bau: {item: qtd}, moveis: [{id, comodo, x, y, giro}], inventario_moveis: {id: qtd},
## montado: {comodo: true}, colheita: {chave: unix}, bonus_dia: {...}, aviso_bau: bool}.

static var _casa: Dictionary = {}
static var _moveis: Dictionary = {}
static var _base: Dictionary = {}  # comodo -> Mapa sem móveis (colisão da casca)
## Células de chão que podem ficar sem saída (um canto atrás da cama) sem o Modo Decorar recusar.
const POCKET_MAX := 3

## Itens que contam como "materiais" no botão "Guardar materiais".
## Fragmentos de espécie, Pó Arcano e pedras ficam de fora: são gastos na ficha da criatura, que só olha a mochila.
const MATERIAIS_PREFIXOS := ["fragmento_minerio", "erva_cura", "flor_visao", "trevo_dourado"]
## Frutas que a horta dá (as frutas de captura da Fase K).
const FRUTAS_HORTA := ["jabuticaba_runica", "pitanga_dourada", "caja_gemeo"]


static func dados() -> Dictionary:
	if _casa.is_empty():
		_casa = JSON.parse_string(FileAccess.get_file_as_string("res://data/casa.json"))
	return _casa


static func catalogo() -> Dictionary:
	if _moveis.is_empty():
		_moveis = JSON.parse_string(FileAccess.get_file_as_string("res://data/moveis.json"))
	return _moveis


static func movel(id: String) -> Dictionary:
	return catalogo().moveis.get(id, {})


static func estado(j: Jogador) -> Dictionary:
	var c := j.casa
	if not c.has("nivel"):
		c["nivel"] = 1
	for k in ["bau", "inventario_moveis", "montado", "colheita", "bonus_dia"]:
		if not c.has(k):
			c[k] = {}
	if not c.has("moveis"):
		c["moveis"] = []
	return c


static func nivel(j: Jogador) -> int:
	return int(estado(j).nivel)


static func info_nivel(n: int) -> Dictionary:
	for d in dados().niveis:
		if int(d.nivel) == n:
			return d
	return {}


static func eh_casa(mapa_id: String) -> bool:
	return mapa_id.begins_with("casa_jogador") or mapa_id.begins_with("casa_mansao_")


## O mapa da casa do nível atual (o id antigo "casa_jogador" leva para ele).
static func mapa_do_nivel(j: Jogador) -> String:
	return "casa_jogador_%d" % nivel(j)


static func comodos(j: Jogador) -> Array:
	return info_nivel(nivel(j)).get("comodos", [mapa_do_nivel(j)])


static func base(comodo: String) -> Mapa:
	if not _base.has(comodo):
		_base[comodo] = Mapa.carregar(comodo)
	return _base[comodo]


static func padrao(comodo: String) -> Array:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas/%s.json" % comodo))
	return d.get("moveis_padrao", []) if d is Dictionary else []


# ---------------------------------------------------------------- ampliar (M3)

## "" se pode ampliar, senão o motivo.
static func pode_ampliar(j: Jogador) -> String:
	var prox := info_nivel(nivel(j) + 1)
	if prox.is_empty():
		return "A sua casa já é a Mansão Arcana."
	if j.nivel < int(prox.nivel_mago):
		return "%s: precisa do nível %d de mago." % [prox.nome, int(prox.nivel_mago)]
	var falta: Array = Oficina.provas(j, "casa_%d" % int(prox.nivel)).filter(func(p): return not p.ok)
	if not falta.is_empty():
		return "%s, provas que faltam: %s." % [prox.nome, ", ".join(falta.map(func(p): return "%s (%d de %d)" % [String(p.texto), p.tem, p.meta]))]
	if j.inventario.aco_negro < int(prox.custo):
		return "%s: custa %s Aço Negro (você tem %s)." % [prox.nome, Rotina.milhar(int(prox.custo)), Rotina.milhar(j.inventario.aco_negro)]
	return ""


## Amplia: paga, guarda os móveis colocados no inventário de móveis e a casa nova se monta na primeira visita
## (os móveis padrão do nível novo saem primeiro do inventário; o que faltar vem com a casa).
static func ampliar(j: Jogador) -> bool:
	if pode_ampliar(j) != "":
		return false
	var c := estado(j)
	var prox := info_nivel(nivel(j) + 1)
	j.inventario.aco_negro -= int(prox.custo)
	for m in c.moveis:
		_inv_mais(c, String(m.id), 1)
	c.moveis = []
	c.montado = {}
	c.nivel = int(prox.nivel)
	j.diario["casa_ampliada"] = int(j.diario.get("casa_ampliada", 0)) + 1
	return true


## Na primeira visita a um cômodo, coloca os móveis que o nível traz.
static func montar(j: Jogador, comodo: String) -> void:
	var c := estado(j)
	if c.montado.get(comodo, false):
		return
	c.montado[comodo] = true
	for mp in padrao(comodo):
		var id := String(mp.id)
		if int(c.inventario_moveis.get(id, 0)) > 0:
			_inv_mais(c, id, -1)
		c.moveis.append({"id": id, "comodo": comodo, "x": int(mp.x), "y": int(mp.y), "giro": 0})


static func moveis_em(j: Jogador, comodo: String) -> Array:
	var r: Array = []
	for i in estado(j).moveis.size():
		if String(estado(j).moveis[i].comodo) == comodo:
			r.append(i)
	return r


## Põe os móveis do save no mapa: sprites (mapa.moveis), colisão ("m") e ações.
static func aplicar_moveis(j: Jogador, m: Mapa) -> void:
	var b := base(m.id)
	m.grade.clear()
	for l in b.grade:
		m.grade.append(l)
	m.moveis = []
	m.acoes = b.acoes.duplicate()
	var c := estado(j)
	for i in moveis_em(j, m.id):
		var mv: Dictionary = c.moveis[i]
		var d := movel(String(mv.id))
		if d.is_empty():
			continue
		var w := int(d.w)
		var item := {"s": String(d.sprite), "x": int(mv.x), "y": int(mv.y), "w": w, "idx": i, "giro": int(mv.get("giro", 0))}
		if d.get("chao", false):
			item["chao"] = true
		if d.has("luz"):
			item["luz"] = d.luz
		if Decoracao.tinta_de(j, i) != "":
			item["tinta"] = Decoracao.tinta_de(j, i)
		m.moveis.append(item)
		for k in w:
			var cel := Vector2i(int(mv.x) + k, int(mv.y))
			if not d.get("chao", false):
				var linha: String = m.grade[cel.y]
				m.grade[cel.y] = linha.substr(0, cel.x) + "m" + linha.substr(cel.x + 1)
			if d.has("acao") or d.has("companheiro") or d.has("bonus"):
				m.acoes["%d,%d" % [cel.x, cel.y]] = {"tipo": "movel", "idx": i, "id": String(mv.id), "dica": dica_movel(d)}


const DICAS := {"cama": "[E] Dormir (cura e salva)", "bau": "[E] Abrir o armazém", "diario": "[E] Ler o diário",
	"estabulo": "[E] Ninho do Estábulo (trocar o time)", "livros": "[E] Ler", "alquimia": "[E] Bancada de alquimia",
	"horta": "[E] Colher", "trofeus": "[E] Ver troféus", "vitrine": "[E] Ver a vitrine", "guarda_roupa": "[E] Guarda-roupa",
	"cartas": "[E] Ver suas cartas", "cozinha": "[E] Cozinhar", "forja": "[E] Usar a bigorna",
	"lareira": "[E] Descansar perto do fogo (+5% XP por 1 h)", "banho": "[E] Banho de espuma para o time", "caixa_musica": "[E] Dar corda na caixinha",
	"piano": "[E] Tocar (trocar a música da casa)", "aquario": "[E] Olhar dentro do aquário", "poleiro": "[E] Chamar quem está no poleiro",
	"parede_trofeus": "[E] Ver medalhas e conquistas", "estante_espiritos": "[E] Ver seus espíritos", "telescopio": "[E] Ver a Semana dos Reinos",
	"tapete_voador": "[E] Voar para outro reino", "espelho": "[E] Mudar a aparência", "duelo_mesa": "[E] Desafio do dia", "agenda": "[E] Ver o que está pronto hoje"}


static func dica_movel(d: Dictionary) -> String:
	if d.has("bonus"):
		return "[E] %s" % String(d.nome)
	if d.has("companheiro"):
		return {"comer": "[E] Dar a fruta do dia", "brincar": "[E] Brincar com o companheiro"}.get(String(d.companheiro), "[E] %s" % String(d.nome))
	return String(DICAS.get(String(d.get("acao", "")), "[E] %s" % String(d.nome)))


# ---------------------------------------------------------------- Modo Decorar (M6)

static func total_colocados(j: Jogador) -> int:
	return estado(j).moveis.size()


static func baus_colocados(j: Jogador) -> int:
	var n := 0
	for mv in estado(j).moveis:
		if movel(String(mv.id)).has("bau"):
			n += 1
	return n


## "" se o móvel pode ficar em (x, y) do cômodo, senão o motivo. ignorar = índice do móvel que está sendo movido.
static func pode_colocar(j: Jogador, comodo: String, id: String, x: int, y: int, ignorar := -1) -> String:
	var d := movel(id)
	if d.is_empty():
		return "Móvel desconhecido."
	var b := base(comodo)
	var w := int(d.w)
	var info := info_nivel(nivel(j))
	if ignorar < 0:
		if total_colocados(j) >= int(info.get("moveis", 99)):
			return "A %s comporta %d móveis. Amplie a casa para pôr mais." % [String(info.get("nome", "casa")), int(info.get("moveis", 99))]
		if d.has("bau") and baus_colocados(j) >= int(info.get("baus", 1)):
			return "A %s comporta %d baús." % [String(info.get("nome", "casa")), int(info.get("baus", 1))]
	var ocupado := {}
	var c := estado(j)
	for i in moveis_em(j, comodo):
		if i == ignorar:
			continue
		var o: Dictionary = c.moveis[i]
		var od := movel(String(o.id))
		if bool(od.get("chao", false)) != bool(d.get("chao", false)):
			continue  # tapete fica por baixo dos outros
		for k in int(od.get("w", 1)):
			ocupado[Vector2i(int(o.x) + k, int(o.y))] = true
	for k in w:
		var cel := Vector2i(x + k, y)
		if not b.dentro(cel) or b.tile(cel) != ".":
			return "Aí não cabe (parede ou porta)."
		if ocupado.has(cel):
			return "Já tem um móvel aí."
		if d.get("parede", false) and b.tile(cel + Vector2i.UP) != "#":
			return "Este móvel vai na parede do fundo."
		for dd in [Vector2i.DOWN, Vector2i.UP]:
			if not b.porta_em(cel + dd).is_empty():
				return "Não pode ficar na frente da porta."
	if not d.get("chao", false) and not _caminho_livre(j, comodo, id, x, y, ignorar):
		return "Assim o móvel fecha a passagem até a porta."
	return ""


## Depois de pôr o móvel, todo chão livre continua ligado às portas (ninguém fica preso nem tranca um canto).
static func _caminho_livre(j: Jogador, comodo: String, id: String, x: int, y: int, ignorar: int) -> bool:
	var b := base(comodo)
	var bloq := {}
	var c := estado(j)
	for i in moveis_em(j, comodo):
		if i == ignorar:
			continue
		var o: Dictionary = c.moveis[i]
		var od := movel(String(o.id))
		if od.get("chao", false):
			continue
		for k in int(od.get("w", 1)):
			bloq[Vector2i(int(o.x) + k, int(o.y))] = true
	for k in int(movel(id).w):
		bloq[Vector2i(x + k, y)] = true
	var livres: Array[Vector2i] = []
	var portas: Array[Vector2i] = []
	for yy in b.altura:
		for xx in b.largura:
			var cel := Vector2i(xx, yy)
			if b.tile(cel) == "E":
				portas.append(cel)
			elif b.tile(cel) == "." and not bloq.has(cel):
				livres.append(cel)
	if portas.is_empty() or livres.is_empty():
		return true
	var visto := {portas[0]: true}
	var fila: Array[Vector2i] = [portas[0]]
	var i := 0
	while i < fila.size():
		var cel: Vector2i = fila[i]
		i += 1
		for dd in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = cel + dd
			if visto.has(n) or bloq.has(n) or not b.dentro(n):
				continue
			var t := b.tile(n)
			if t == "." or t == "E":
				visto[n] = true
				fila.append(n)
	for p in portas:
		if not visto.has(p):
			return false
	# um cantinho sem saída de até POCKET_MAX células é aceito (atrás da cama, num canto da parede)
	var presos := 0
	for cel in livres:
		if not visto.has(cel):
			presos += 1
	if presos > POCKET_MAX:
		return false
	# todo móvel fica alcançável por um lado (para usar e para guardar)
	var todos: Array = []
	for ii in moveis_em(j, comodo):
		if ii == ignorar:
			continue
		var o: Dictionary = c.moveis[ii]
		if not movel(String(o.id)).get("chao", false):
			todos.append([int(o.x), int(o.y), int(movel(String(o.id)).get("w", 1))])
	todos.append([x, y, int(movel(id).w)])
	for t in todos:
		var alcanca := false
		for k in int(t[2]):
			for dd in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if visto.has(Vector2i(int(t[0]) + k, int(t[1])) + dd):
					alcanca = true
		if not alcanca:
			return false
	return true


static func colocar(j: Jogador, comodo: String, id: String, x: int, y: int) -> String:
	var c := estado(j)
	if int(c.inventario_moveis.get(id, 0)) <= 0:
		return "Você não tem esse móvel guardado."
	var motivo := pode_colocar(j, comodo, id, x, y)
	if motivo != "":
		return motivo
	_inv_mais(c, id, -1)
	var novo := {"id": id, "comodo": comodo, "x": x, "y": y, "giro": 0}
	var latas: Array = c.get("tintas_guardadas", {}).get(id, [])  # móvel guardado pintado volta pintado
	if not latas.is_empty():
		novo["tinta"] = String(latas.pop_back())
	c.moveis.append(novo)
	return ""


## Põe um móvel novo (que não estava guardado) no primeiro lugar livre da casa, de preferência na parede do fundo.
## Retorna se coube.
static func colocar_sozinho(j: Jogador, id: String) -> bool:
	for comodo in comodos(j):
		montar(j, comodo)
		var b := base(comodo)
		for y in b.altura:
			for x in b.largura:
				if b.tile(Vector2i(x, y)) == "." and pode_colocar(j, comodo, id, x, y) == "":
					estado(j).moveis.append({"id": id, "comodo": comodo, "x": x, "y": y, "giro": 0})
					return true
	return false


static func mover(j: Jogador, idx: int, x: int, y: int) -> String:
	var c := estado(j)
	if idx < 0 or idx >= c.moveis.size():
		return "Móvel não encontrado."
	var mv: Dictionary = c.moveis[idx]
	var motivo := pode_colocar(j, String(mv.comodo), String(mv.id), x, y, idx)
	if motivo != "":
		return motivo
	mv.x = x
	mv.y = y
	return ""


## R gira: os móveis têm uma vista só, então girar espelha.
static func girar(j: Jogador, idx: int) -> void:
	var c := estado(j)
	if idx >= 0 and idx < c.moveis.size():
		c.moveis[idx].giro = (int(c.moveis[idx].get("giro", 0)) + 1) % 2


## Del guarda no inventário de móveis. Um baú só sai se o que está guardado couber nos outros.
static func guardar(j: Jogador, idx: int) -> String:
	var c := estado(j)
	if idx < 0 or idx >= c.moveis.size():
		return "Móvel não encontrado."
	var d := movel(String(c.moveis[idx].id))
	if d.has("bau") and itens_no_bau(j) > capacidade(j) - int(d.bau):
		return "Esvazie um pouco o armazém antes: sem este baú as coisas não cabem."
	_inv_mais(c, String(c.moveis[idx].id), 1)
	var tinta := Decoracao.tinta_de(j, idx)
	if tinta != "":
		if not c.has("tintas_guardadas"):
			c["tintas_guardadas"] = {}
		if not c.tintas_guardadas.has(String(c.moveis[idx].id)):
			c.tintas_guardadas[String(c.moveis[idx].id)] = []
		c.tintas_guardadas[String(c.moveis[idx].id)].append(tinta)
	c.moveis.remove_at(idx)
	return ""


## Quantos deste móvel estão guardados (sem contar os que já estão na casa).
static func guardados(j: Jogador, id: String) -> int:
	return int((estado(j).inventario_moveis as Dictionary).get(id, 0))


static func _inv_mais(c: Dictionary, id: String, q: int) -> void:
	var n := int(c.inventario_moveis.get(id, 0)) + q
	if n <= 0:
		c.inventario_moveis.erase(id)
	else:
		c.inventario_moveis[id] = n


# ---------------------------------------------------------------- loja de móveis

## Móvel que não se compra com Aço: [texto do botão, de onde ele vem].
static func origem_festa(d: Dictionary) -> Array:
	match String(d.festa):
		"torneio":
			return ["Do Torneio", "Só se troca por Medalhas do Torneio, na Semana dos Reinos [Q]."]
		"circuito":
			return ["Do Circuito", "Vem ao chegar a esta divisão no Circuito dos Magos."]
		"marco":
			return ["Do nível 45", "Vem ao chegar ao nível 45 de mago."]
		"guilda":
			return ["Da Guilda", "Só se troca por Brasões, no Balcão do Salão da Guilda."]
	return ["Da festa", "Só se troca por Fichas, na %s." % Festas.quando(String(d.festa))]


static func comprar(j: Jogador, id: String) -> String:
	var d := movel(id)
	if d.is_empty():
		return "Móvel desconhecido."
	if d.has("festa"):
		return origem_festa(d)[1]
	if d.has("oficio") and not Oficios.aberto(j, String(d.oficio)):
		return "Este móvel vem com a %s, no Mural da Oficina." % String(Oficios.info(String(d.oficio)).nome)
	if not d.has("oficio") and not Oficina.movel_liberado(j, int(d.preco)):
		return "Desbloqueie no Mural da Oficina (móveis até %s Aço liberados)." % Rotina.milhar(Oficina.moveis_ate(j))
	if j.inventario.aco_negro < int(d.preco):
		return "Falta Aço Negro (custa %s)." % Rotina.milhar(int(d.preco))
	j.inventario.aco_negro -= int(d.preco)
	_inv_mais(estado(j), id, 1)
	j.diario["moveis_comprados"] = int(j.diario.get("moveis_comprados", 0)) + 1
	return ""


static func preco_venda(id: String) -> int:
	return int(movel(id).get("venda", 0))  # valor próprio: não sobe junto com o preço da loja


static func vender(j: Jogador, id: String) -> String:
	var c := estado(j)
	if int(c.inventario_moveis.get(id, 0)) <= 0:
		return "Guarde o móvel antes de vender (Modo Decorar → Del)."
	_inv_mais(c, id, -1)
	j.inventario.aco_negro += preco_venda(id)
	return ""


## Já teve (colocado ou guardado)? A loja mostra os que nunca teve em sombra.
static func conhece(j: Jogador, id: String) -> bool:
	var c := estado(j)
	if c.inventario_moveis.has(id):
		return true
	for mv in c.moveis:
		if String(mv.id) == id:
			return true
	return false


## Conjuntos com 5+ móveis colocados: títulos só cosméticos.
static func titulos(j: Jogador) -> Array:
	var cont := {}
	for mv in estado(j).moveis:
		var cj := String(movel(String(mv.id)).get("conjunto", ""))
		if cj != "":
			cont[cj] = int(cont.get(cj, 0)) + 1
	var r: Array = []
	for cj in cont:
		if int(cont[cj]) >= int(catalogo().get("conjunto_minimo", 5)):
			r.append("Colecionador: %s" % String(catalogo().conjuntos.get(cj, cj)))
	return r


static func tem_bonus(j: Jogador, bonus: String) -> bool:
	for mv in estado(j).moveis:
		if String(movel(String(mv.id)).get("bonus", "")) == bonus:
			return true
	return false


# ---------------------------------------------------------------- armazém (M4)

static func capacidade(j: Jogador) -> int:
	var n := int(Oficina.valor(j, "armazem"))  # Baú Extra do Mural da Oficina
	for mv in estado(j).moveis:
		n += int(movel(String(mv.id)).get("bau", 0))
	return n


## Lugares ocupados: cada item diferente usa 1, com a pilha inteira dentro.
static func itens_no_bau(j: Jogador) -> int:
	return estado(j).bau.size()


## O melhor baú montado na casa dá o desenho da tela: madeira, reforcado, arcano ou lendario.
static func tipo_do_bau(j: Jogador) -> String:
	var melhor := 0
	for mv in estado(j).moveis:
		melhor = maxi(melhor, int(movel(String(mv.id)).get("bau", 0)))
	return "lendario" if melhor >= 100 else ("arcano" if melhor >= 40 else ("reforcado" if melhor >= 20 else "madeira"))


## Baú cheio deixa a casa mais acolhedora: 2 pontos por lugar usado, até 60.
static func aconchego_do_bau(j: Jogador) -> int:
	return mini(60, estado(j).bau.size() * 2)


## Mochila e baú juntos: a Forja e a Cozinha usam isto.
static func quanto_tem(j: Jogador, item: String) -> int:
	return j.inventario.quantidade(item) + int(estado(j).bau.get(item, 0))


## Gasta primeiro da mochila, depois do baú. Devolve false (sem gastar nada) se não houver.
static func gastar(j: Jogador, item: String, qtd: int) -> bool:
	if quanto_tem(j, item) < qtd:
		return false
	var da_mochila := mini(qtd, j.inventario.quantidade(item))
	if da_mochila > 0:
		j.inventario.remover(item, da_mochila)
	var resto := qtd - da_mochila
	if resto > 0:
		var b: Dictionary = estado(j).bau
		b[item] = int(b[item]) - resto
		if int(b[item]) <= 0:
			b.erase(item)
	return true


static func espaco(j: Jogador) -> int:
	return maxi(0, capacidade(j) - itens_no_bau(j))


## Mochila → baú. Devolve quantos foram.
static func guardar_item(j: Jogador, item: String, qtd: int) -> int:
	var q := mini(qtd, j.inventario.quantidade(item))
	if q <= 0 or (not estado(j).bau.has(item) and espaco(j) <= 0):
		return 0
	j.inventario.remover(item, q)
	var c := estado(j)
	c.bau[item] = int(c.bau.get(item, 0)) + q
	return q


## Baú → mochila (respeita o limite de consumíveis da mochila).
static func retirar_item(j: Jogador, item: String, qtd: int) -> int:
	var c := estado(j)
	var q := mini(qtd, int(c.bau.get(item, 0)))
	if Colecao.limite_mochila() > 0 and Colecao.categoria(item) != "" and Colecao.categoria(item) in Colecao.dados().mochila.conta_no_limite:
		q = mini(q, maxi(0, Colecao.limite_mochila() - Colecao.itens_na_mochila(j)))
	if q <= 0:
		return 0
	c.bau[item] = int(c.bau[item]) - q
	if int(c.bau[item]) <= 0:
		c.bau.erase(item)
	j.inventario.adicionar(item, q)
	return q


static func eh_material(item: String) -> bool:
	for p in MATERIAIS_PREFIXOS:
		if item.begins_with(p):
			return true
	return false


## Manda os materiais de ofício (minérios, ervas, flores) da mochila para o baú (até encher).
static func guardar_materiais(j: Jogador) -> int:
	var n := 0
	for item in j.inventario.itens.keys():
		if eh_material(String(item)):
			n += guardar_item(j, String(item), j.inventario.quantidade(String(item)))
	return n


# ---------------------------------------------------------------- horta e bônus diários

static func dia(agora: int) -> int:
	return int(agora / 86400)


## Canteiro: 1 fruta de captura a cada 24 h reais. Retorna o item colhido ou "" (com o tempo que falta).
static func colher(j: Jogador, chave: String, agora: int, rng: RandomNumberGenerator) -> Dictionary:
	var c := estado(j)
	var antes := int(c.colheita.get(chave, -1))
	if antes >= 0 and agora - antes < 86400 and agora >= antes:
		return {"item": "", "falta_s": 86400 - (agora - antes)}
	c.colheita[chave] = agora
	var pesos := [70, 22, 8]
	var r := rng.randi_range(1, 100)
	var i := 0 if r <= pesos[0] else (1 if r <= pesos[0] + pesos[1] else 2)
	var item: String = FRUTAS_HORTA[i]
	j.inventario.adicionar(item, 1)
	return {"item": item, "falta_s": 0}


## Bônus de um móvel de luxo uma vez por dia (Árvore de Cristal). Retorna true se ainda não usou hoje.
static func usar_bonus_do_dia(j: Jogador, bonus: String, agora: int) -> bool:
	var c := estado(j)
	if int(c.bonus_dia.get(bonus, -1)) == dia(agora):
		return false
	c.bonus_dia[bonus] = dia(agora)
	return true


## Altar Elemental: o elemento do dia (o mesmo para todos, muda à meia-noite).
static func elemento_do_dia(agora: int) -> String:
	return Dados.ELEMENTOS_REINO[dia(agora) % Dados.ELEMENTOS_REINO.size()]


## Multiplicador de XP do Altar Elemental para um Místico.
static func mult_xp_altar(j: Jogador, m: Mistico) -> float:
	if not tem_bonus(j, "altar_elemental"):
		return 1.0
	return 1.1 if elemento_do_dia(int(Time.get_unix_time_from_system())) in m.elementos else 1.0


# ---------------------------------------------------------------- por fora (Reino de Ozne)

## A casa no mapa troca de sprite e de tamanho a cada nível: limpa o terreno reservado e marca a região e a porta.
static func aplicar_exterior(j: Jogador, m: Mapa) -> void:
	if m.id != "reino_inicial":
		return
	var t: Array = dados().get("terreno", [])
	var info := info_nivel(nivel(j))
	if t.size() != 4 or info.is_empty():
		return
	for y in range(int(t[1]), int(t[3]) + 1):
		var linha: String = m.grade[y]
		for x in range(int(t[0]), int(t[2]) + 1):
			if linha[x] in "HD":
				linha = linha.substr(0, x) + "." + linha.substr(x + 1)
		m.grade[y] = linha
	for k in m.portas.keys():
		if String(m.portas[k].get("mapa", "")).begins_with("casa_jogador"):
			m.portas.erase(k)
	var r: Array = info.regiao
	for y in range(int(r[1]), int(r[1]) + int(r[3])):
		var linha: String = m.grade[y]
		for x in range(int(r[0]), int(r[0]) + int(r[2])):
			linha = linha.substr(0, x) + "H" + linha.substr(x + 1)
		m.grade[y] = linha
	var p: Array = info.porta
	var lp: String = m.grade[int(p[1])]
	m.grade[int(p[1])] = lp.substr(0, int(p[0])) + "D" + lp.substr(int(p[0]) + 1)
	var dentro := base(String(info.mapa))
	var ch: Vector2i = dentro.chegada if dentro.chegada != Vector2i(-1, -1) else Vector2i(dentro.largura / 2, dentro.altura - 2)
	m.portas["%d,%d" % [int(p[0]), int(p[1])]] = {"mapa": String(info.mapa), "x": ch.x, "y": ch.y}
	m.predios["H"] = String(info.sprite)
