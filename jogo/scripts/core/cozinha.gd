class_name Cozinha
extends RefCounted
## Cozinha Arcana (Fase O, briefing 5.1): receitas, improviso, qualidade do prato e o efeito de quem come.
## Um prato ativo por vez, em minutos de relógio (continua valendo na Vigília). ★ é o valor da tabela;
## ★★ e ★★★ são mais fortes e duram mais. ★★★ só com o Fogão de Pedra.


static func cfg() -> Dictionary:
	return Oficios.dados().cozinha


static func receita(id: String) -> Dictionary:
	if id == "sopa":
		return cfg().sopa
	return Oficios.dados().receitas.get(id, {})


## Desenho do prato (a torta e a sopa usam arte com outro nome).
static func icone(id: String) -> String:
	return String({"torta_bosque": "torta_frutas", "sopa": "sopa_misteriosa"}.get(id, id))


static func agora() -> int:
	return int(Time.get_unix_time_from_system())


# ================================================================ livro de receitas

static func conhece(j: Jogador, id: String) -> bool:
	return id in Oficios.estado(j).receitas


## Receitas de festa só aparecem na festa.
static func disponivel(id: String) -> bool:
	var f := String(receita(id).get("festa", ""))
	return f == "" or f == Festas.ativa()


## As receitas chegam com o nível da cozinha (as de festa, com a festa). Retorna as novas.
static func conferir_receitas(j: Jogador) -> Array:
	var novas: Array = []
	if not Oficios.aberto(j, "cozinha"):
		return novas
	for id in Oficios.dados().receitas:
		if not conhece(j, id) and disponivel(id) and Oficios.nivel(j, "cozinha") >= int(receita(id).nivel):
			Oficios.estado(j).receitas.append(id)
			novas.append(id)
	return novas


static func fogao_de_pedra(j: Jogador) -> bool:
	return Oficina.tem(j, "fogao_pedra")


static func max_estrelas(j: Jogador) -> int:
	return 3 if fogao_de_pedra(j) else 2


static func porcoes_max(j: Jogador) -> int:
	return 2 if fogao_de_pedra(j) else 1


## "" se dá para cozinhar, senão o que falta.
static func motivo(j: Jogador, id: String, porcoes := 1) -> String:
	var r := receita(id)
	if r.is_empty() or not conhece(j, id):
		return "Você ainda não conhece esta receita."
	if not disponivel(id):
		return "Esta receita só sai do forno durante a festa."
	var falta: Array = []
	for i in r.ingredientes:
		var f := int(r.ingredientes[i]) * porcoes - Oficios.quantidade(j, i)
		if f > 0:
			falta.append("%d %s" % [f, Oficios.nome(i)])
	return "Falta " + ", ".join(falta) + "." if not falta.is_empty() else ""


# ================================================================ mini-jogo

## Largura das faixas da panela (fração da barra): {bom, perfeito}. Cresce um pouco com o nível.
static func faixas(j: Jogador) -> Dictionary:
	var n := Oficios.nivel(j, "cozinha") - 1
	return {"bom": float(cfg().zona_bom) + n * float(cfg().zona_por_nivel), "perfeito": float(cfg().zona_perfeito) + n * float(cfg().zona_por_nivel) * 0.5}


## Estrelas de onde o ponteiro parou (0 a 1, com a faixa em `centro`).
static func estrelas(j: Jogador, ponteiro: float, centro: float) -> int:
	var f := faixas(j)
	var d := absf(ponteiro - centro)
	if d <= float(f.perfeito) / 2.0:
		return max_estrelas(j)
	return mini(2, max_estrelas(j)) if d <= float(f.bom) / 2.0 and max_estrelas(j) == 3 else 1


## Cozinha (gasta os ingredientes e guarda o prato). Retorna {ok, id, q, porcoes, xp, subiu, novas}.
static func cozinhar(j: Jogador, id: String, q: int, porcoes := 1) -> Dictionary:
	porcoes = clampi(porcoes, 1, porcoes_max(j))
	var m := motivo(j, id, porcoes)
	if m != "":
		return {"ok": false, "motivo": m}
	var r := receita(id)
	for i in r.ingredientes:
		Oficios.gastar(j, i, int(r.ingredientes[i]) * porcoes)
	return _servir(j, id, clampi(q, 1, max_estrelas(j)), porcoes, int(r.nivel))


static func _servir(j: Jogador, id: String, q: int, porcoes: int, nivel_receita: int, xp_extra := 0) -> Dictionary:
	var e := Oficios.estado(j)
	var chave := "%s:%d" % [id, q]
	e.pratos[chave] = int(e.pratos.get(chave, 0)) + porcoes
	var xp := roundi((int(cfg().xp[0]) + int(cfg().xp[1]) * nivel_receita) * float(cfg().xp_estrela[q - 1])) * porcoes + xp_extra
	var subiu := Oficios.ganhar_xp(j, "cozinha", xp)
	j.diario["pratos_cozidos"] = int(j.diario.get("pratos_cozidos", 0)) + porcoes
	if q == max_estrelas(j):
		j.diario["pratos_perfeitos"] = int(j.diario.get("pratos_perfeitos", 0)) + porcoes
	return {"ok": true, "id": id, "q": q, "porcoes": porcoes, "xp": xp, "subiu": subiu, "novas": conferir_receitas(j)}


## Improviso com 3 ingredientes: acertar a mistura de uma receita descobre ela antes da hora; senão, sopa.
## Retorna o mesmo que cozinhar(), com `descobriu`.
static func improvisar(j: Jogador, tres: Array, q: int) -> Dictionary:
	if tres.size() != 3:
		return {"ok": false, "motivo": "Escolha 3 ingredientes."}
	var mistura := {}
	for i in tres:
		mistura[i] = int(mistura.get(i, 0)) + 1
	for i in mistura:
		if Oficios.quantidade(j, i) < int(mistura[i]):
			return {"ok": false, "motivo": "Falta %s." % Oficios.nome(i)}
	for i in mistura:
		Oficios.gastar(j, i, int(mistura[i]))
	q = clampi(q, 1, max_estrelas(j))
	var id := receita_da_mistura(mistura)
	if id == "":
		var s := _servir(j, "sopa", q, 1, 0)
		s["descobriu"] = false
		return s
	var nova := not conhece(j, id)
	if nova:
		Oficios.estado(j).receitas.append(id)
	var r := _servir(j, id, q, 1, int(receita(id).nivel), int(cfg().xp_descoberta) if nova else 0)
	r["descobriu"] = nova
	return r


static func receita_da_mistura(mistura: Dictionary) -> String:
	for id in Oficios.dados().receitas:
		var ing: Dictionary = receita(id).ingredientes
		if not disponivel(id) or ing.size() != mistura.size():
			continue
		if ing.keys().all(func(i): return int(mistura.get(i, 0)) == int(ing[i])):
			return id
	return ""


# ================================================================ comer

static func pratos(j: Jogador) -> Array:
	var l: Array = []
	var e := Oficios.estado(j)
	for k in e.pratos:
		var p: PackedStringArray = String(k).split(":")
		l.append({"chave": String(k), "id": p[0], "q": int(p[1]), "qtd": int(e.pratos[k])})
	l.sort_custom(func(a, b): return a.chave < b.chave)
	return l


static func duracao_s(id: String, q: int) -> int:
	return roundi(float(receita(id).min) * 60.0 * float(cfg().estrela[q - 1]))


## Come um prato. O efeito do anterior é trocado (a tela avisa antes); o mesmo prato soma o tempo, até 2 horas.
static func comer(j: Jogador, chave: String, t := -1) -> String:
	var e := Oficios.estado(j)
	if int(e.pratos.get(chave, 0)) <= 0:
		return "Você não tem este prato."
	if t < 0:
		t = agora()
	var p := chave.split(":")
	var q := int(p[1])
	var fim := t + duracao_s(p[0], q)
	var a := ativo(j, t)
	if not a.is_empty() and String(a.id) == p[0] and int(a.q) == q:
		if int(a.fim) - t >= 7200 - 60:
			return "Você já está satisfeito: o efeito está no máximo (2 horas)."
		fim = mini(t + 7200, int(a.fim) + duracao_s(p[0], q))
	Oficios._somar(e.pratos, chave, -1)
	e.prato = {"id": p[0], "q": q, "fim": fim}
	return ""


## O prato que está valendo: {id, q, fim} ou {}.
static func ativo(j: Jogador, t := -1) -> Dictionary:
	if j == null or j.oficios.is_empty():
		return {}
	var p: Dictionary = j.oficios.get("prato", {})
	if p.is_empty() or int(p.fim) <= (agora() if t < 0 else t):
		return {}
	return p


static func restante_s(j: Jogador, t := -1) -> int:
	var p := ativo(j, t)
	return int(p.fim) - (agora() if t < 0 else t) if not p.is_empty() else 0


## Nome do prato cujo efeito acabou agora (uma vez só), ou "".
static func conferir_fim(j: Jogador, t := -1) -> String:
	var p: Dictionary = j.oficios.get("prato", {})
	if p.is_empty() or int(p.fim) > (agora() if t < 0 else t):
		return ""
	j.oficios.prato = {}
	return String(receita(String(p.id)).get("nome", ""))


## Bônus do prato ativo para uma chave (xp, xp_mago, aco, captura, essencia, velocidade, cintilante, atk, def, hp).
static func bonus(j: Jogador, chave: String, t := -1) -> float:
	var p := ativo(j, t)
	if p.is_empty():
		return 0.0
	return float(receita(String(p.id)).get("efeito", {}).get(chave, 0.0)) * float(cfg().estrela[int(p.q) - 1])


## Ataque do prato para uma criatura destes tipos.
static func bonus_ataque(j: Jogador, tipos: Array) -> float:
	var r := bonus(j, "atk")
	for tp in tipos:
		r += bonus(j, "tipo:" + String(tp))
	return r


static func texto_efeito(id: String, q: int) -> String:
	var nomes := {"xp": "XP das criaturas", "xp_mago": "XP de mago", "aco": "Aço Negro na mina", "captura": "chance de captura",
		"essencia": "Essência Mística", "velocidade": "velocidade ao andar", "cintilante": "chance de cintilante"}
	var ef: Dictionary = receita(id).get("efeito", {})
	var me := float(cfg().estrela[q - 1])
	var l: Array = []
	if ef.has("atk") and ef.has("def") and ef.has("hp"):
		l.append("+%s%% de ataque, defesa e vida" % _pct(float(ef.atk) * me))
	for k in ef:
		if String(k).begins_with("tipo:"):
			l.append("+%s%% de ataque nas criaturas de %s" % [_pct(float(ef[k]) * me), Dados.nome_elemento(String(k).substr(5))])
		elif nomes.has(k):
			l.append("+%s%% de %s" % [_pct(float(ef[k]) * me), nomes[k]])
	return ", ".join(l)


static func _pct(v: float) -> String:
	return ("%.1f" % (v * 100.0)).trim_suffix(".0").replace(".", ",")


static func texto_duracao(id: String, q: int) -> String:
	return "%d min" % roundi(duracao_s(id, q) / 60.0)


## Dá um prato ao companheiro (1 por dia): sobe a amizade. Retorna o que aconteceu.
static func dar_ao_companheiro(j: Jogador, chave: String, t := -1) -> Dictionary:
	var m := Companheiro.atual(j)
	if m == null:
		return {"ok": false, "texto": "Escolha um companheiro primeiro (botão Companheiro, em casa)."}
	if t < 0:
		t = agora()
	var c := Companheiro.estado(j)
	var dias: Dictionary = c.get("prato_dia", {})
	if int(dias.get(m.uid, -1)) == Companheiro.dia(t):
		return {"ok": false, "texto": "%s já comeu um prato seu hoje." % m.nome_exibido()}
	var e := Oficios.estado(j)
	if int(e.pratos.get(chave, 0)) <= 0:
		return {"ok": false, "texto": "Você não tem este prato."}
	Oficios._somar(e.pratos, chave, -1)
	dias[m.uid] = Companheiro.dia(t)
	c["prato_dia"] = dias
	var pts := int(cfg().amizade[int(chave.split(":")[1]) - 1])
	var sub := Companheiro.ganhar(j, m.uid, pts)
	return {"ok": true, "texto": "%s raspou o prato! Amizade +%d.%s" % [m.nome_exibido(), pts, " " + sub if sub != "" else ""]}
