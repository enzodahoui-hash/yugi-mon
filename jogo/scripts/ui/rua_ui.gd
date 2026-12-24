class_name RuaUI
extends RefCounted
## Magos que esperam você na rua (24/12): a Treinadora Vela ao lado da porta da Arena e o Darian perto da praça de
## cada reino, com um duelo por dia. O time, o estilo e o placar dele são os de `data/rivais.json` (aluno_<tema>_darian).
## Moram em mapa.extras com a chave "rua|vela" ou "rua|darian". Save: Jogador.diario.darian_dia.

const NIVEL_DARIAN := 6  ## antes disso o jogador ainda está aprendendo a duelar

var m  # o mundo (scripts/ui/mundo.gd)


func _init(mundo) -> void:
	m = mundo


## Tema do Darian no reino: o do próprio reino; no Reino de Ozne ele treina um elemento por dia.
static func tema_do_darian(mapa_id: String, dia: int) -> String:
	var t := mapa_id.trim_prefix("reino_")
	var temas: Array = Interiores.dados().escolas.keys()
	return t if t in temas else String(temas[posmod(dia, temas.size())])


static func duelou_hoje(j: Jogador) -> bool:
	return int(j.diario.get("darian_dia", -1)) == Rotina.dia(Rotina.agora())


## Depois da festa, da semana e das torres: só ocupa célula livre e com espaço em volta.
func ao_entrar() -> void:
	var mapa: Mapa = m.mapa
	if not mapa.exterior:
		return
	var porta := mapa.encontrar("a")
	if not porta.is_empty():
		var c: Vector2i = porta[0] + Vector2i(-1, 1)
		if mapa.passavel(c):
			mapa.extras[c] = "rua|vela"
	if m.jogador.nivel < NIVEL_DARIAN or m.novato():
		return
	var praca := Eventos.celula_pregoeiro(mapa.id)
	if praca.x < 0:
		return
	var d := lugar_perto(mapa, praca)
	if d.x >= 0 and d != m.pos:
		mapa.extras[d] = "rua|darian"


## Célula de rua entre 4 e 9 passos da praça com as oito vizinhas livres: ninguém fica preso atrás dele.
static func lugar_perto(mapa: Mapa, de: Vector2i) -> Vector2i:
	for raio in range(4, 10):
		for y in range(-raio, raio + 1):
			for x in range(-raio, raio + 1):
				if maxi(absi(x), absi(y)) != raio:
					continue
				var c := de + Vector2i(x, y)
				if not mapa.tile(c) in "=:" or mapa.npcs.has("%d,%d" % [c.x, c.y]):
					continue
				var livre := true
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var v := c + Vector2i(dx, dy)
						livre = livre and mapa.passavel(v) and mapa.porta_em(v).is_empty()
				if livre:
					return c
	return Vector2i(-1, -1)


func eh(k: String) -> bool:
	return k.begins_with("rua|")


func lista() -> Array:
	var r: Array = []
	for c in m.mapa.extras:
		if eh(String(m.mapa.extras[c])):
			r.append({"y": (c.y + 1) * m.T - 1.0, "tipo": "rua", "k": m.mapa.extras[c], "cel": c})
	return r


func desenhar(c: CanvasItem, o: Dictionary) -> void:
	var darian := String(o.k) == "rua|darian"
	m._desenhar_pessoa(c, "darian" if darian else "guarda_branco", Vector2(o.cel), m._olhar_npc(o.cel, 0), 0, false, Vector2.ZERO, m._respiro(o.cel))
	if darian and not duelou_hoje(m.jogador):
		m._balao(c, Vector2(o.cel) * m.T - m.camera + Vector2(m.T / 2.0, -m.T * 0.55 + sin(m._t * 3) * 3), "!")


func dica(k: String) -> String:
	if k == "rua|vela":
		return "[E] Duelar na Arena (Treinadora Vela)"
	return "[E] Conversar com Darian" if duelou_hoje(m.jogador) else "[E] Darian quer um duelo"


func interagir(k: String) -> void:
	if k == "rua|vela":
		m._desafio_arena()
		return
	var j: Jogador = m.jogador
	if duelou_hoje(j):
		var placar := Rivais.texto_placar(j, "aluno_%s_darian" % tema_do_darian(m.mapa.id, Rotina.dia(Rotina.agora())))
		await m._dialogo(["{arrogante}Darian: \"Um duelo por dia basta. Amanhã eu volto com o time descansado.\""] + ([placar + "."] if placar != "" else []))
		return
	await m._dialogo(["{arrogante}Darian: \"Olha só quem apareceu. Vamos ver se você melhorou?\""])
	var lutou := [false]
	await m._acoes._duelo_aluno(tema_do_darian(m.mapa.id, Rotina.dia(Rotina.agora())), "darian", "Duelo de rua", lutou)
	if lutou[0]:
		j.diario["darian_dia"] = Rotina.dia(Rotina.agora())
		m._autosalvar()
