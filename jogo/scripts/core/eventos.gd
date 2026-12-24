class_name Eventos
extends RefCounted
## Semana temática (Fase O 1.2 e 1.3): o tipo do dia de segunda a quinta e o evento do fim de semana, de sexta às
## 18h a domingo 23h59. Tudo sai da data do computador; os textos e números ficam em data/semana.json.
## Os testes rodam sem o calendário (o resultado não pode mudar conforme o dia); teste_semana liga com `desligado = false`.

const DIAS := ["Segunda", "Terça", "Quarta", "Quinta", "Sexta", "Sábado", "Domingo"]

static var t_teste := -1
static var desligado := "--script" in OS.get_cmdline_args() or OS.get_environment("MISTICOS_SEMANA") == "0"
static var _cfg: Dictionary = {}
static var _ordem: Dictionary = {}  # semana -> tipos embaralhados


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/semana.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


# ================================================================ calendário

static func agora() -> int:
	return t_teste if t_teste >= 0 else Festas.agora()


## Segundos na hora local desde 1970.
static func _local(t: int) -> int:
	var f := Rotina._fuso()
	return t + (f - 86400 * 2 if f >= 86400 else f)  # o fuso da Rotina vem somado de 2 dias


static func dia(t: int) -> int:
	return int(_local(t) / 86400)


## 0 = segunda … 6 = domingo.
static func dia_da_semana(t: int) -> int:
	return (dia(t) + 3) % 7


## Número da semana (vira na segunda-feira à meia-noite).
static func semana(t: int) -> int:
	return int((dia(t) + 3) / 7)


## Instante em que começa a segunda-feira desta semana.
static func _segunda(t: int) -> int:
	return t - (_local(t) - (dia(t) - dia_da_semana(t)) * 86400)


static func inicio_evento(t: int) -> int:
	return _segunda(t) + 4 * 86400 + int(cfg().inicio_h) * 3600


static func fim_evento(t: int) -> int:
	return _segunda(t) + 7 * 86400


## O evento marcado para o fim de semana da semana de `t` (mais `daqui` semanas).
static func evento_da_semana(t: int, daqui := 0) -> String:
	var r: Array = cfg().rodizio
	return String(r[(semana(t) + daqui + int(cfg().deslocamento)) % r.size()])


## O evento valendo agora, ou "".
static func ativo(t := -1) -> String:
	if desligado:
		return ""
	if t < 0:
		t = agora()
	return evento_da_semana(t) if t >= inicio_evento(t) else ""


static func info(id: String) -> Dictionary:
	return cfg().eventos.get(id, {})


## Os tipos desta semana, embaralhados pela data: os 4 primeiros são de segunda a quinta e o 5º é o da Caçada.
static func ordem(sem: int) -> Array:
	if not _ordem.has(sem):
		var l: Array = (cfg().tipos as Array).duplicate()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("misticos:semana:%d" % sem)
		for i in range(l.size() - 1, 0, -1):
			var k := rng.randi_range(0, i)
			var x = l[i]
			l[i] = l[k]
			l[k] = x
		_ordem[sem] = l
	return _ordem[sem]


## O tipo do dia (só de segunda a quinta), ou "".
static func tipo_do_dia(t := -1) -> String:
	if desligado:
		return ""
	if t < 0:
		t = agora()
	var d := dia_da_semana(t)
	return String(ordem(semana(t))[d]) if d <= 3 else ""


## O tipo da Caçada Elemental da semana.
static func tipo_da_cacada(t := -1, daqui := 0) -> String:
	return String(ordem(semana(agora() if t < 0 else t) + daqui)[4])


## "2 d 4 h", "3 h 20 min" ou "12 min".
static func duracao(s: int) -> String:
	s = maxi(0, s)
	if s >= 86400:
		return "%d d %d h" % [s / 86400, s % 86400 / 3600]
	if s >= 3600:
		return "%d h %d min" % [s / 3600, s % 3600 / 60]
	return "%d min" % maxi(1, ceili(s / 60.0))


## O que está valendo, em uma palavra (muda quando vira o dia ou o evento começa): "tipo:agua", "ev:aco" ou "".
static func chave() -> String:
	var he := HoraEspecie.agora()
	if not he.is_empty():
		return "he:" + String(he.especie)
	var e := ativo()
	if e != "":
		return "ev:" + e
	var tp := tipo_do_dia()
	return "tipo:" + tp if tp != "" else ""


# ================================================================ o que muda no jogo

static func mult_cintilante() -> float:
	return float(info("cintilantes").mult) if ativo() == "cintilantes" else 1.0


## O multiplicador de Aço da batida, já com a Febre do Aço (dobra, até o teto).
static func mult_aco(base: float) -> float:
	if ativo() != "aco":
		return base
	var e := info("aco")
	return maxf(base, minf(float(e.teto_aco), base * float(e.mult)))


static func max_fendas(base: int) -> int:
	return base * 2 if ativo() == "fendas" else base


static func intervalo_fendas(base: int) -> int:
	return base / 2 if ativo() == "fendas" else base


## O baú a mais de uma raid vencida nas Fendas em Fúria, ou "".
static func bau_da_fenda(estrelas: int) -> String:
	return String(info("fendas").baus.get(str(clampi(estrelas, 1, 5)), "")) if ativo() == "fendas" else ""


static func recarga_totem(base: float) -> float:
	return minf(base, float(info("totens").recarga_s)) if ativo() == "totens" else base


static func mult_do_totem(item: String) -> int:
	return int(info("totens").mult_fruta) if ativo() == "totens" and Captura.dados().frutas.has(item) else 1


## Seiva a mais por capturar esta espécie agora (0.25 = +25%).
static func bonus_essencia(especie: String) -> float:
	var els: Array = Dados.especies.get(especie, {}).get("elementos", [])
	if ativo() == "cacada" and tipo_da_cacada() in els:
		return float(info("cacada").essencia)
	var tp := tipo_do_dia()
	return float(cfg().tipo_do_dia.essencia) if tp != "" and tp in els else 0.0


## Quanto uma espécie pesa a mais no sorteio por ser do tipo do dia.
static func peso(especie: String) -> float:
	var tp := tipo_do_dia()
	return float(cfg().tipo_do_dia.peso) if tp != "" and tp in Dados.especies[especie].elementos else 1.0


## Filhotes comuns e incomuns de um tipo, de qualquer reino: os que podem aparecer longe de casa.
static func visitantes(tipo: String) -> Array:
	return Dados.especies.keys().filter(func(id):
		var e: Dictionary = Dados.especies[id]
		return tipo in e.elementos and String(e.raridade) in ["comum", "incomum"] and e.get("na_natureza", true) != false \
			and not e.has("festa") and String(e.get("classe", "")) != "lutador" and Progressao.especie_base(id) == id)


## As espécies que saem da grama aqui agora. Na Caçada, só as do tipo da vez (se não mora nenhuma, vêm visitantes).
static func especies_da_area(area: Array, nivel: int) -> Array:
	if ativo() != "cacada":
		return area
	var tp := tipo_da_cacada()
	var r := area.filter(func(id): return tp in Dados.especies[id].elementos and _aparece(id, nivel))
	return r if not r.is_empty() else visitantes(tp).filter(func(id): return _aparece(id, nivel))


static func _aparece(id: String, nivel: int) -> bool:
	return Campanha._peso(id, {"comum": 1.0, "incomum": 1.0, "rara": 1.0, "epica": 1.0, "lendaria": 0.0, "mitica": 0.0, "suprema": 0.0}, nivel) > 0.0


## O encontro da grama alta com o calendário por cima de Campanha.sortear_encontro. Com isca acesa (`com_isca`), a isca manda.
static func sortear_encontro(area: Array, nivel: int, percepcao: int, rng: RandomNumberGenerator, lutadores: bool, elemento: String, com_isca := false) -> String:
	if not com_isca:
		var he := HoraEspecie.agora()
		if not he.is_empty() and rng.randf() < float(cfg().hora_especie.parte):
			return String(he.especie)
		if ativo() == "cacada":
			var l := especies_da_area(area, nivel)
			if not l.is_empty():
				return Campanha.sortear_especie(l, nivel, percepcao, rng)
		var tp := tipo_do_dia()
		if tp != "" and rng.randf() < float(cfg().tipo_do_dia.visitante) and not area.any(func(id): return tp in Dados.especies[id].elementos):
			var v := visitantes(tp).filter(func(id): return _aparece(id, nivel))
			if not v.is_empty():
				return Campanha.sortear_especie(v, nivel, percepcao, rng)
	return Campanha.sortear_encontro(area, nivel, percepcao, rng, lutadores, elemento)


# ================================================================ save: carta da semana e Medalhas do Torneio

static func estado(j: Jogador) -> Dictionary:
	var e := j.semana
	for par in [["carta", -1], ["medalhas", 0], ["medalhas_total", 0], ["capturas_tipo", 0], ["torneio_dia", -1], ["torneio_alunos", []], ["compras", {}], ["avisado", ""]]:
		if not e.has(par[0]):
			e[par[0]] = par[1].duplicate() if par[1] is Array or par[1] is Dictionary else par[1]
	return e


## O Pregoeiro ainda tem a carta desta semana? (só anda para a frente: voltar a data não dá outra)
static func carta_disponivel(j: Jogador) -> bool:
	return not desligado and semana(agora()) > int(estado(j).carta)


## Entrega a carta da semana. Devolve os itens (já dados), ou [].
static func pegar_carta(j: Jogador) -> Array:
	if not carta_disponivel(j):
		return []
	estado(j).carta = semana(agora())
	Festas.dar_lista(j, cfg().carta.itens)
	return cfg().carta.itens


static func medalhas(j: Jogador) -> int:
	return int(estado(j).medalhas)


## Vitória contra um aluno durante o Torneio. Devolve as medalhas ganhas (0 fora do evento).
## Ligas com limite pagam mais, como no Aço; a 1ª vitória do dia contra cada aluno tem bônus.
static func vitoria_aluno(j: Jogador, tema: String, aluno: String, mult := 1.0) -> int:
	if ativo() != "torneio":
		return 0
	var e := estado(j)
	var ev := info("torneio")
	var hoje := dia(agora())
	var n := roundi(int(ev.por_vitoria) * mult)
	if hoje > int(e.torneio_dia):
		e.torneio_dia = hoje
		e.torneio_alunos = []
	var ch := "%s|%s" % [tema, aluno]
	if hoje == int(e.torneio_dia) and not ch in e.torneio_alunos:
		e.torneio_alunos.append(ch)
		n += int(ev.primeira_do_dia)
	e.medalhas = int(e.medalhas) + n
	e.medalhas_total = int(e.medalhas_total) + n
	return n


static func id_oferta(o: Dictionary) -> String:
	return String(o.get("traje", o.get("movel", o.get("item", ""))))


## Já não dá para trocar? (traje que o mago já tem ou limite batido)
static func esgotada(j: Jogador, o: Dictionary) -> bool:
	if o.has("traje") and String(o.traje) in j.trajes:
		return true
	return int(o.limite) > 0 and int(estado(j).compras.get(id_oferta(o), 0)) >= int(o.limite)


## Troca medalhas por uma oferta. Devolve "" ou o motivo.
static func comprar(j: Jogador, o: Dictionary) -> String:
	var e := estado(j)
	if esgotada(j, o):
		return "Você já tem este prêmio."
	if int(e.medalhas) < int(o.preco):
		return "Faltam %d Medalhas do Torneio." % (int(o.preco) - int(e.medalhas))
	e.medalhas = int(e.medalhas) - int(o.preco)
	e.compras[id_oferta(o)] = int(e.compras.get(id_oferta(o), 0)) + 1
	if o.has("traje"):
		j.trajes.append(String(o.traje))
	elif o.has("movel"):
		Casa._inv_mais(Casa.estado(j), String(o.movel), 1)
	else:
		Festas.dar(j, String(o.item), 1)
	return ""


# ================================================================ no mapa

## Onde o Pregoeiro fica neste mapa ((-1, -1) = não tem).
static func celula_pregoeiro(mapa_id: String) -> Vector2i:
	var p: Array = cfg().pregoeiro.get(mapa_id, [])
	return Vector2i(int(p[0]), int(p[1])) if p.size() == 2 else Vector2i(-1, -1)


## Põe o Pregoeiro e o quadro de avisos na praça (chamar depois de Festas.aplicar, que limpa `extras`).
static func aplicar(m: Mapa) -> void:
	var c := celula_pregoeiro(m.id)
	if desligado or not m.exterior or c.x < 0:
		return
	m.extras[c] = "pregoeiro"
	m.extras[c + Vector2i.RIGHT] = "quadro"
