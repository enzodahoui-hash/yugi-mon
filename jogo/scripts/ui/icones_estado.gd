class_name IconesEstado
extends RefCounted
## Estados e efeitos de um Místico em batalha, com ícone e cor (painel da batalha selvagem e
## barrinha sobre a criatura na estratégica). Os estados vêm de golpes.json → estados.

## Efeitos que não são "estados" do catálogo: nome curto, cor e ícone.
const EXTRAS := {
	"buff_atk": ["ATK ↑", "#ff9a3d", "▲"], "buff_def": ["DEF ↑", "#6fb3ff", "▲"], "buff_vel": ["VEL ↑", "#7fffd4", "▲"],
	"debuff_atk": ["ATK ↓", "#ff9a3d", "▼"], "debuff_def": ["DEF ↓", "#6fb3ff", "▼"], "fusao": ["Fusão", "#ffffff", "✧"],
	"critico": ["Crítico", "#ffd84d", "✶"], "regen": ["Maré", "#5fe08a", "✚"], "escudo": ["Escudo", "#9fd8ff", "⬢"],
	"primeiro": ["Veloz", "#c9f7ff", "»"], "esquiva": ["Esquiva", "#c9f7ff", "≈"], "dreno": ["Dreno", "#7ad36b", "♥"],
	"carga": ["Concentrando", "#ffe28a", "…"], "protegido": ["Protegido", "#ffffff", "⬡"], "revide": ["Revide", "#ff8a5c", "↺"],
	"embalo": ["Embalo", "#ffb24a", "»"], "laco": ["Laço de Família", "#ff9ad5", "♥"],
}
## Estes não mostram turnos (acabam por evento, não por tempo).
const SEM_TURNOS := ["congelado", "atordoado", "carga", "foco", "barreira", "protegido", "laco"]


## [{id, nome, cor, icone, turnos, ruim}] na ordem dos buffs.
static func lista(m: Mistico) -> Array:
	Dados.garantir()
	var r: Array = []
	for k in m.buffs:
		var id := String(k)
		if id == "apanhou" or id.begins_with("recarga_"):
			continue
		var b: Dictionary = m.buffs[k]
		var e := {"id": id, "turnos": int(b.get("turnos", 0)), "ruim": Dados.estado_ruim(id)}
		if Dados.estados.has(id):
			var d: Dictionary = Dados.estados[id]
			e.merge({"nome": String(d.nome), "cor": Color(String(d.cor)), "icone": String(d.icone)})
		elif EXTRAS.has(id):
			e.merge({"nome": EXTRAS[id][0], "cor": Color(EXTRAS[id][1]), "icone": EXTRAS[id][2]})
		else:
			e.merge({"nome": id, "cor": Color.WHITE, "icone": "•"})
		if id == "escudo":
			e.nome = "Escudo %d" % int(b.get("valor", 0))
		elif id == "fusao":
			e.nome = "Fusão " + Dados.nome_elemento(String(b.get("elemento", "")))
		elif id == "barreira" and not b.get("elementos", []).is_empty():
			e.nome = "Barreira (%s)" % ", ".join(b.elementos.map(func(x): return Dados.nome_elemento(String(x))))
		if id in SEM_TURNOS:
			e.turnos = 0
		r.append(e)
	return r


## Texto com cor para RichTextLabel: "♨ Queimando 2   ϟ Paralisia 1".
static func bbcode(m: Mistico) -> String:
	var t: Array = []
	for e in lista(m):
		var n := "%s %s" % [e.icone, e.nome]
		if int(e.turnos) > 0:
			n += " %d" % int(e.turnos)
		t.append("[color=#%s]%s[/color]" % [(e.cor as Color).to_html(false), n])
	return "   ".join(t)


## Bolinhas coloridas com o ícone (barrinha sobre a criatura). Devolve quantas desenhou.
static func desenhar(ci: CanvasItem, origem: Vector2, m: Mistico, fonte: Font, maximo := 6) -> int:
	var i := 0
	for e in lista(m):
		if i >= maximo:
			break
		var c := origem + Vector2(8 + i * 17, 8)
		ci.draw_circle(c, 8, Color(0, 0, 0, 0.75))
		ci.draw_circle(c, 6.5, (e.cor as Color).darkened(0.35))
		ci.draw_arc(c, 7, 0, TAU, 18, e.cor, 1.5)
		ci.draw_string(fonte, c + Vector2(-6, 4), String(e.icone), HORIZONTAL_ALIGNMENT_CENTER, 12, 11, Color.WHITE)
		i += 1
	return i
