class_name Rivais
extends RefCounted
## Magos rivais (data/rivais.json, gerado por ferramentas/gerar_rivais.py): cada um tem time fixo, estilo e
## deck próprios, e lembra o placar contra você. A cada 3 duelos entre os dois ele troca 1 criatura.
## Save: Jogador.diario.rivais {pessoa: {v, d}} (vitórias e derrotas suas). A pessoa é uma só em todos os
## reinos: o Darian de Brasária e o de Nevália somam no mesmo placar.

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/rivais.json"))
	return _dados


static func info(id: String) -> Dictionary:
	return dados().magos.get(id, {})


static func pessoa(id: String) -> String:
	return Retratos.id_de(String(info(id).get("nome", id)))


static func placar(j: Jogador, id: String) -> Vector2i:
	var p: Dictionary = (j.diario.get("rivais", {}) as Dictionary).get(pessoa(id), {})
	return Vector2i(int(p.get("v", 0)), int(p.get("d", 0)))


static func registrar(j: Jogador, id: String, venceu: bool) -> void:
	if info(id).is_empty():
		return
	var todos: Dictionary = j.diario.get_or_add("rivais", {})
	var p: Dictionary = todos.get_or_add(pessoa(id), {"v": 0, "d": 0})
	var k := "v" if venceu else "d"
	p[k] = int(p.get(k, 0)) + 1


## "3 a 2 para você" · "empatados em 2" · "" se nunca lutaram.
static func texto_placar(j: Jogador, id: String) -> String:
	var p := placar(j, id)
	if p == Vector2i.ZERO:
		return ""
	if p.x == p.y:
		return "Placar: empate em %d" % p.x
	return "Placar: %d a %d para %s" % [maxi(p.x, p.y), mini(p.x, p.y), "você" if p.x > p.y else "o rival"]


static func estilo(id: String) -> Dictionary:
	return dados().estilos.get(String(info(id).get("estilo", "")), {"nome": "", "texto": ""})


## As linhas do time de agora (1ª forma de cada uma): o time fixo com as trocas já feitas.
static func linhas(j: Jogador, id: String) -> Array:
	var r: Array = (info(id).get("time", []) as Array).duplicate()
	var fora: Array = (info(id).get("reserva", []) as Array).duplicate()
	if r.is_empty() or fora.is_empty():
		return r
	var p := placar(j, id)
	for k in int((p.x + p.y) / int(dados().troca_a_cada)):
		var sai = r[k % r.size()]
		r[k % r.size()] = fora.pop_front()
		fora.append(sai)
	return r


## A forma da linha que cabe na força pedida: evolui enquanto o nível já passou do nível de evolução.
static func forma(linha: String, nivel: int) -> String:
	var id := linha
	while Dados.especies[id].get("evolucao") is Dictionary and nivel >= int(Dados.especies[id].evolucao.nivel):
		id = String(Dados.especies[id].evolucao.para)
	return id


## O time do rival. alvo > 0: PM que cada um deve ter (liga com limite); senão vale o nível.
## time: linhas próprias deste duelo (TresRivais).
## Sempre as mesmas criaturas, com o mesmo IV e os mesmos golpes: dá para estudar e voltar com a resposta.
static func montar(j: Jogador, id: String, n: int, nivel: int, alvo := 0, time := []) -> Array[Mistico]:
	var t: Array[Mistico] = []
	for linha in (time if not time.is_empty() else linhas(j, id)).slice(0, n):
		if not Dados.especies.has(linha):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s|%s" % [id, linha])
		var m := _no_alvo(String(linha), alvo, rng) if alvo > 0 else Mistico.criar(forma(String(linha), nivel), maxi(2, nivel), rng)
		m.sortear_sexo(rng)
		m.sortear_golpes(rng)
		t.append(m)
	return t


static func _no_alvo(linha: String, alvo: int, rng: RandomNumberGenerator) -> Mistico:
	var semente := rng.seed
	var m: Mistico
	for nivel in range(2, 56):
		var esp := forma(linha, nivel)
		if nivel > Avaliacao.nivel_max(esp):
			break
		rng.seed = semente
		m = Mistico.criar(esp, nivel, rng)
		if m.pm() >= alvo:
			break
	m.por_teto(alvo)
	return m


## Nível fixo do mago (Batalha.NIVEIS_RIVAL): o quanto ele pensa antes de jogar. Não muda com o seu Auto.
static func nivel(id: String) -> String:
	if id.begins_with("prof_") or id.ends_with("_4"):
		return "mestre"
	return "aluno" if id.begins_with("aluno") else "mago"


static func deck(id: String) -> Array:
	return info(id).get("deck", [])


## Texto de antes do duelo: estilo, time e placar.
static func apresentar(j: Jogador, id: String, n: int, nivel: int) -> String:
	if info(id).is_empty():
		return ""
	var nomes: Array = linhas(j, id).slice(0, n).map(func(l): return String(Dados.especies[forma(String(l), nivel)].nome))
	var e := estilo(id)
	var txt := "Nível %s. Estilo %s: %s.\nTime: %s." % [{"aluno": "Aluno", "mago": "Mago", "mestre": "Mestre"}[Rivais.nivel(id)], e.nome, e.texto, ", ".join(nomes)]
	var p := texto_placar(j, id)
	return txt + ("\n%s." % p if p != "" else "\nVocês nunca duelaram.")
