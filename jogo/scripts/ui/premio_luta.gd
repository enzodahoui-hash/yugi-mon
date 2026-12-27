class_name PremioLuta
extends VBoxContainer
## Prêmios de uma luta ou captura no próprio painel do fim: ícone e número para o que é item, e poucas linhas
## para o resto (R4, 25/12). Antes uma captura soltava até 14 linhas no canto do mapa.

const COLUNAS := 4
const MAX_ITENS := 8
const MAX_LINHAS := 7
## Começos de linha que o ícone já conta, ou que a tela mostra de outro jeito (festa de nível, título do painel).
const JA_CONTADO := ["Frutas:", "+1 Doce Universal!", "Você subiu para o nível de mago", "Você saiu da batalha"]


## Os textos do fim da luta sem o que já está nos ícones, com o XP de mago somado numa linha só.
static func resumir(textos: Array) -> Array:
	var r: Array = []
	var xp_mago := 0
	var frutas: Array = Captura.dados().frutas.keys().map(func(id): return String(Dados.itens[id].nome))
	for x in textos:
		var t := PremioRaid.sem_raros(String(x))
		if t == "" or JA_CONTADO.any(func(c): return t.begins_with(c)) or t.ends_with("Pó Espiritual") \
				or (t.begins_with("+") and frutas.any(func(f): return t.contains(f))):
			continue
		if t.contains(" XP de mago pel"):
			xp_mago += t.to_int()
			continue
		if t.contains(" XP para o time, "):
			t = t.get_slice(",", 0)
		elif t.begins_with("Primeira vitória do dia"):
			t = t.get_slice(" e +", 0) + "!"
		elif t.contains("Seiva Arcana"):
			if not t.contains("("):
				continue
			t = "Seiva Arcana: " + t.get_slice("(", 1).trim_suffix(")")
		elif t.contains("(+3 fragmentos, +100 Pó Arcano)"):
			continue  # o painel já diz para onde a criatura foi
		elif t.begins_with("⚔ Vitória com ") and not t.contains("já pode subir"):
			continue  # o andamento das vitórias está na ficha da criatura
		r.append(t)
	if xp_mago > 0:
		r.append("+%s XP de mago" % Rotina.milhar(xp_mago))
	return r


static func criar(ganhos: Array, linhas: Array) -> PremioLuta:
	var p := PremioLuta.new()
	p.add_theme_constant_override("separation", 8)
	var t := Tema.label("Prêmios" if not ganhos.is_empty() else "Depois da luta", 20, Tema.OURO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(t)
	var lista := ganhos.slice(0, MAX_ITENS)
	if not lista.is_empty():
		var g := Control.new()
		g.custom_minimum_size = Vector2(PremioRaid.LARG_ITEM * COLUNAS, ceili(lista.size() / float(COLUNAS)) * 98)
		for i in lista.size():
			var na_linha := mini(COLUNAS, lista.size() - i / COLUNAS * COLUNAS)
			var x := (COLUNAS - na_linha) * PremioRaid.LARG_ITEM / 2.0 + i % COLUNAS * PremioRaid.LARG_ITEM
			PremioRaid.item(g, String(lista[i][0]), int(lista[i][1]), Vector2(x, i / COLUNAS * 98), 0.3 + i * 0.35)
		p.add_child(g)
	for x in linhas.slice(0, MAX_LINHAS):
		var l := Tema.label(String(x), 15, Tema.OURO if String(x).begins_with("Missão pronta") or String(x).contains("seguidas!") or String(x).begins_with("Primeira vitória") else Tema.TEXTO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(PremioRaid.LARG_ITEM * COLUNAS, 0)
		p.add_child(l)
	return p
