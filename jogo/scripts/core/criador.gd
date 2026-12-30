class_name Criador
extends RefCounted
## Modo criador (pedido do dono em 24/12: "liberado apenas para mim, podendo aumentar de nível e assim sentir").
## Liga com `misticos criador` ou pelo botão do Menu (30/12: "onde fica o modo criador"), no Godot do projeto. No
## navegador (30/12: "estou sem o pc") só com o link do dono, que leva a chave; aqui fica apenas o SHA-256 dela, porque o
## repositório é público. O jogo exportado para outros lugares nunca tem.
## Joga num save à parte (cópia do de verdade), para testar à vontade sem estragar o progresso.

const SAVE := "user://save_criador.json"
const CHAVE_SHA := "5c766b317feee9af1ce619b6ace7229c65635b1352d5ba85e5db3ff6d48b7c1d"
const CHAVE_GUARDADA := "user://criador_web.txt"  # quem abriu pelo link uma vez não precisa dele de novo neste navegador

static var forcado := false  # testes
static var escolha := -1  # -1: vale o comando com que o jogo abriu; 0: voltou ao jogo de verdade; 1: entrou pelo botão
static var _web := -1  # -1: ainda não olhou o endereço da página
static var xp_vezes := 1  # XP ganho nas lutas e em tudo mais, enquanto o jogo estiver aberto


static func ligado() -> bool:
	return forcado or (disponivel() and (escolha == 1 or escolha < 0 and "--criador" in OS.get_cmdline_user_args()))


## O botão só existe para o dono: no computador, com o Godot do projeto; no navegador, com a chave.
static func disponivel() -> bool:
	return _aberto_no_navegador() if OS.has_feature("web") else OS.has_feature("editor")


static func chave_serve(chave: String) -> bool:
	return chave != "" and chave.sha256_text() == CHAVE_SHA


## Endereço com `#criador=CHAVE`: abre direto no modo criador, guarda a chave e a tira da barra de endereço.
static func _aberto_no_navegador() -> bool:
	if _web < 0:
		_web = 0
		var link := str(JavaScriptBridge.eval("(location.hash.match(/criador=([a-z0-9]+)/)||['',''])[1]"))
		if chave_serve(link):
			_web = 1
			escolha = 1
			var f := FileAccess.open(CHAVE_GUARDADA, FileAccess.WRITE)
			if f != null:
				f.store_string(link)
				f.close()
			JavaScriptBridge.eval("history.replaceState(null, '', location.pathname + location.search)")
		elif FileAccess.file_exists(CHAVE_GUARDADA) and chave_serve(FileAccess.get_file_as_string(CHAVE_GUARDADA)):
			_web = 1
	return _web == 1


## Entra ou sai. O save só troca em `preparar`, já no menu inicial: enquanto o mundo antigo está aberto, tudo o que ele
## salvar ainda vai para o jogo dele. Quem chama salva antes e abre a cena do menu depois.
static func escolher(entrar: bool) -> void:
	escolha = 1 if entrar else 0
	xp_vezes = 1


static func mult_xp() -> int:
	return xp_vezes if ligado() else 1


## Chamado pelo menu: troca para o save do criador e, na primeira vez, copia o jogo de verdade.
static func preparar() -> void:
	if forcado:
		return
	if not ligado():
		if Jogador.caminho_save == SAVE:
			Jogador.caminho_save = Jogador.CAMINHO_SAVE
		return
	Jogador.caminho_save = SAVE
	if not FileAccess.file_exists(SAVE):
		copiar_de_verdade()


static func tem_de_verdade() -> bool:
	return FileAccess.file_exists(Jogador.CAMINHO_SAVE)


static func copiar_de_verdade() -> bool:
	return tem_de_verdade() and DirAccess.copy_absolute(ProjectSettings.globalize_path(Jogador.CAMINHO_SAVE), ProjectSettings.globalize_path(SAVE)) == OK


## Sobe pelo XP, como no jogo, para os baús, pontos e presentes de cada nível virem junto. Descer só muda o número.
static func nivel_do_mago(j: Jogador, alvo: int) -> void:
	alvo = clampi(alvo, 1, int(Dados.progressao.mago.nivel_max))
	if alvo < j.nivel:
		j.nivel = alvo
		j.xp = 0
	while j.nivel < alvo:
		j.dar_xp(Progressao.xp_para_nivel_mago(j.nivel) - j.xp)


static func nivel_do_time(j: Jogador, soma: int) -> void:
	for m in j.time():
		m.nivel = clampi(m.nivel + soma, 1, Progressao.nivel_max_de(m.especie_id))
		m.recalcular()
		m.hp = m.hp_max


static func curar(j: Jogador) -> void:
	for m in j.estabulo:
		m.hp = m.hp_max


static func fragmentos_do_time(j: Jogador, n: int) -> void:
	var ja := {}
	for m in j.time():
		var k := Progressao.chave_fragmento(m.especie_id)
		if not ja.has(k):
			ja[k] = true
			j.inventario.adicionar(k, n)


static func moeda(j: Jogador, id: String, n: int) -> void:
	match id:
		"aco": j.inventario.aco_negro += n
		"essencia_arcana": j.inventario.essencia_arcana += n
		"essencia_mistica": j.inventario.essencia_mistica += n
		"lumes": Ginasios.estado(j).lumes = int(Ginasios.estado(j).lumes) + n
		_: j.inventario.adicionar(id, n)


# ================================================================ tudo do jogo (30/12)
## Pedido do dono: "adiciono qualquer coisa no jogo, menos criaturas". O painel lista o catálogo de cada aba e dá o que
## ele tocar; `no_maximo` deixa o mago como seria no fim do jogo. Criatura nenhuma entra por aqui.

const ABAS := [["itens", "Itens"], ["espiritos", "Espíritos"], ["reliquias", "Relíquias"], ["armaduras", "Armaduras"], ["cartas", "Cartas"],
	["oficina", "Oficina"], ["visual", "Trajes e montarias"], ["moveis", "Móveis"]]


## [{id, nome, icone, tem, unico}]. `unico`: só dá para ter um.
static func catalogo(j: Jogador, aba: String) -> Array:
	var r: Array = []
	match aba:
		"itens":
			for id in Dados.itens:
				r.append(_x(id, Dados.itens[id].nome, id, j.inventario.quantidade(id)))
		"espiritos":
			for e in Espiritos.lista():
				r.append(_x(e.id, e.nome, "res://arte/criaturas/espirito_%s.png" % e.id, Espiritos.copias(j, String(e.id)) + int(j.espiritos.has(String(e.id)))))
		"reliquias":
			for id in Reliquias.cfg().pecas:
				r.append(_x(id, Reliquias.peca(id).nome, Reliquias.icone(id), j.reliquias.filter(func(x): return x.id == id).size()))
		"armaduras":
			for c in Armadura.cfg().conjuntos:
				for p in Armadura.cfg().pecas:
					r.append(_x("%s_%s" % [p, c], Armadura.nome({"peca": p, "conj": c, "rar": "lendaria", "nv": 0}), "arm_%s_%s" % [p, c],
						Armadura.pecas(j).filter(func(x): return x.peca == p and x.conj == c).size()))
		"cartas":
			for id in Dados.cartas:
				r.append(_x(id, Dados.cartas[id].nome, "res://arte/cartas/%s.png" % (String(Dados.cartas[id].get("arte", id)) if ResourceLoader.exists("res://arte/cartas/%s.png" % Dados.cartas[id].get("arte", id)) else "bencao"), int(j.inventario.cartas.get(id, 0))))
		"oficina":
			for ramo in Oficina.ramos():
				for n in ramo.nos:
					r.append(_x(n.id, n.nome, String(n.get("icone", n.id)), int(Oficina.tem(j, String(n.id))), true))
		"visual":
			for id in Montarias.cfg().ordem:
				r.append(_x(id, Montarias.info(id).nome, "montaria_" + String(id), int(Montarias.tem(j, id)), true))
			for id in Dados.trajes:
				if Jogador.traje_tem_arte(id, j.genero):
					r.append(_x(id, Dados.trajes[id].nome, "traje:" + (("traje_%s_%s" % [id, j.genero]) if id != "aprendiz" else "protagonista_%s_crianca" % j.genero), int(j.possui_traje(id)), true))
		"moveis":
			for id in Casa.catalogo().moveis:
				r.append(_x(id, Casa.catalogo().moveis[id].nome, "res://arte/mapa/%s.png" % Casa.catalogo().moveis[id].sprite, int(Casa.estado(j).inventario_moveis.get(id, 0))))
	return r


static func _x(id: String, nome: String, icone: String, tem: int, unico := false) -> Dictionary:
	return {"id": id, "nome": nome, "icone": icone, "tem": tem, "unico": unico}


static func dar(j: Jogador, aba: String, id: String, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	match aba:
		"itens":
			j.inventario.adicionar(id, n)
		"espiritos":
			for i in n:
				Espiritos.ganhar(j, id)
		"reliquias":
			for i in n:
				Reliquias.ganhar(j, id, "lendaria")
		"armaduras":
			var p := id.split("_")
			for i in n:
				Armadura.ganhar(j, p[0], "lendaria", p[1], rng)
		"cartas":
			for i in n:
				j.ganhar_carta(id)
		"oficina":
			if Oficina._nivel_casa(id) > 0:
				var c := Casa.estado(j)
				if Casa.nivel(j) < Oficina._nivel_casa(id):  # como Casa.ampliar, sem preço nem provas
					for m in c.moveis:
						Casa._inv_mais(c, String(m.id), 1)
					c.moveis = []
					c.montado = {}
					c.nivel = Oficina._nivel_casa(id)
			elif not id in j.oficina:
				j.oficina.append(id)
				if id in Oficina.PICARETAS:
					j.picareta_equipada = id
		"visual":
			if id in Montarias.cfg().ordem:
				if not Montarias.tem(j, id):
					Montarias.estado(j).tem.append(id)
			elif not j.possui_traje(id):
				j.trajes.append(id)
		"moveis":
			Casa._inv_mais(Casa.estado(j), id, n)


## Um (ou `n`) de cada coisa da aba.
static func dar_aba(j: Jogador, aba: String, n: int) -> void:
	for x in catalogo(j, aba):
		if not (x.unico and x.tem > 0):
			dar(j, aba, String(x.id), 1 if x.unico else n)


## O mago como no fim do jogo: nível 50, tudo comprado, espíritos com 5 estrelas, relíquias e armadura no máximo, vestidas.
static func no_maximo(j: Jogador) -> void:
	nivel_do_mago(j, 99)
	for a in ["oficina", "visual"]:
		dar_aba(j, a, 1)
	dar_aba(j, "itens", 100)
	for c in Dados.cartas:
		while int(j.inventario.cartas.get(c, 0)) < Jogador.MAX_COPIAS:
			j.ganhar_carta(c)
	for e in Espiritos.lista():
		if not j.espiritos.has(String(e.id)):
			Espiritos.ganhar(j, String(e.id))
		j.espiritos[String(e.id)].estrelas = 5
	Espiritos.montar_deck(j)
	for id in Reliquias.cfg().pecas:
		if not j.reliquias.any(func(x): return x.id == id and x.raridade == "lendaria"):
			Reliquias.ganhar(j, id, "lendaria")
	for x in j.reliquias:
		if x.raridade == "lendaria":
			x.nivel = int(Reliquias.cfg().nivel_max)
	var o := Ginasios.ordem(j)
	var conj := o if Armadura.cfg().conjuntos.has(o) else "fogo"
	for p in Armadura.cfg().pecas:
		var tem: Array = Armadura.pecas(j).filter(func(x): return x.peca == p and x.conj == conj and x.rar == "lendaria")
		var q: Dictionary = tem[0] if not tem.is_empty() else {}
		if q.is_empty():
			dar(j, "armaduras", "%s_%s" % [p, conj], 1)
			q = Armadura.pecas(j)[-1]
		q.nv = Armadura.NIVEL_MAX
		Armadura.vestir(j, int(q.uid))
	for m in [["aco", 1000000], ["essencia_arcana", 5000], ["essencia_mistica", 50000], ["lumes", 10000], ["po_arcano", 50000], ["po_espiritual", 5000]]:
		moeda(j, m[0], m[1])
