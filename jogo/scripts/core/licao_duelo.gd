class_name LicaoDuelo
extends RefCounted
## "Por que perdi": até 2 frases tiradas da luta que acabou, da causa mais forte para a mais fraca.
## Só lê o ResumoBatalha e a batalha; não muda regra nenhuma.


static func frases(b: BatalhaEstrategica, r: ResumoBatalha, quantas := 2) -> Array:
	var c: Array = []  # [peso, frase]
	_quem_apanhou(b, r, c)
	_golpes_fracos(b, r, c)
	_forca(b, c)
	_cartas(b, c)
	_tempo(b, c)
	_objetivo(b, c)
	c.sort_custom(func(x, y): return float(x[0]) > float(y[0]))
	var txt: Array = c.slice(0, quantas).map(func(x): return String(x[1]))
	if txt.is_empty():
		txt.append("Foi por pouco: os dois times causaram quase o mesmo dano. Outra formação pode virar a luta.")
	return txt


## Torre sem Fim: quanto faltou do objetivo.
static func _objetivo(b: BatalhaEstrategica, c: Array) -> void:
	var o := b.objetivo
	if o.is_empty():
		return
	if o.tipo == "portao":
		c.append([9.0, "Faltaram %d%% do portão. Todo dano nos rivais conta: golpes em área e quem bate forte neles racham mais rápido." % ceili(100.0 * int(o.vida) / int(o.vida_max))])
	elif not o.guarda.caido():
		c.append([9.0, "%s ficou com a relíquia e %d%% da vida. Leve quem bate forte em %s." % [o.guarda.nome, ceili(100.0 * o.guarda.hp / o.guarda.hp_max), Dados.nome_elemento(String(o.guarda.elementos[0]))]])
	else:
		c.append([9.0, "Quem carregava a relíquia caiu. Guarde cura ou escudo para a rodada em que ela muda de mãos."])


## A mesma lição para a luta contra selvagem (F16): uma criatura por vez, contra um só.
static func frases_selvagem(b: Batalha, r: ResumoBatalha, quantas := 2) -> Array:
	var c: Array = []
	var ini := b.inimigo
	var bate_em: Array = Dados.elementos.keys().filter(func(e): return Dados.multiplicador(String(e), ini.elementos) > 1.01)
	var nomes := " ou ".join(bate_em.slice(0, 2).map(func(e): return Dados.nome_elemento(String(e))))
	# quem lutou batia fraco nele, ou apanhava dobrado
	var golpes := 0
	var fracos := 0
	var pior: Mistico = null
	var pior_m := 1.01
	for m in b.time:
		if int(r.de(m).recebido) + int(r.de(m).golpes) == 0:
			continue
		golpes += int(r.de(m).golpes)
		fracos += int(r.de(m).get("fracos", 0))
		for e in ini.elementos:
			var mt := Dados.multiplicador(String(e), m.elementos)
			if mt > pior_m:
				pior_m = mt
				pior = m
	if golpes >= 2 and float(fracos) / golpes >= 0.4:
		c.append([1.0 + float(fracos) / golpes, "%d de %d golpes seus bateram em quem resiste a eles.%s" % [fracos, golpes, " Contra %s, leve %s." % [ini.nome, nomes] if nomes != "" else ""]])
	elif nomes != "" and not b.time.any(func(m): return m.elementos.any(func(e): return String(e) in bate_em)):
		c.append([0.8, "Ninguém do seu time bate forte em %s. Leve %s." % [ini.nome, nomes]])
	if pior:
		c.append([1.2, "%s é fraco contra %s: comece com outra criatura." % [pior.nome_exibido(), Dados.nome_elemento(String(ini.elementos[0]) if Dados.multiplicador(String(ini.elementos[0]), pior.elementos) > 1.01 else String(ini.elementos[-1]))]])
	var nivel := 0
	for m in b.time:
		nivel = maxi(nivel, m.nivel)
	if ini.nivel >= nivel + 3:
		c.append([0.5 + (ini.nivel - nivel) * 0.15, "%s está %d níveis acima da sua mais forte. Treine um pouco ou fuja e volte depois." % [ini.nome, ini.nivel - nivel]])
	if b.time.size() < 3:
		c.append([0.9, "Você lutou com %d criatura%s. Leve 3: a próxima entra quando uma cai." % [b.time.size(), "" if b.time.size() == 1 else "s"]])
	if b.alfa and b.alfa_soltos > b.alfa_defendidos:
		c.append([1.5, "O golpe carregado do Alfa acertou em cheio %d vez%s. Quando ele junta força, toque em Defender." % [b.alfa_soltos - b.alfa_defendidos, "" if b.alfa_soltos - b.alfa_defendidos == 1 else "es"]])
	c.sort_custom(func(x, y): return float(x[0]) > float(y[0]))
	var txt: Array = c.slice(0, quantas).map(func(x): return String(x[1]))
	if txt.is_empty():
		txt.append("Foi por pouco: %s também estava no fim. Uma carta ou uma Poção a mais vira a luta." % ini.nome if ini.hp * 3 < ini.hp_max else "Faltou dano: suba o nível do time ou use os golpes de recarga assim que voltarem.")
	return txt


static func _pct(v: float) -> int:
	return roundi(v * 100.0)


## Um Místico levou boa parte do dano: quem, de qual elemento e se era fraqueza.
static func _quem_apanhou(b: BatalhaEstrategica, r: ResumoBatalha, c: Array) -> void:
	var total := 0
	var pior: Mistico = null
	for m in b.time:
		var rec := int(r.de(m).recebido)
		total += rec
		if pior == null or rec > int(r.de(pior).recebido):
			pior = m
	if total <= 0 or pior == null:
		return
	var parte := float(r.de(pior).recebido) / total
	var els: Dictionary = r.de(pior).get("por_el", {})
	var el := ""
	for e in els:
		if el == "" or int(els[e]) > int(els[el]):
			el = String(e)
	if el == "":
		return
	var fraco := Dados.multiplicador(el, pior.elementos) > 1.01
	if parte < 0.45 and not (fraco and parte >= 0.36):
		return
	var f := "%s levou %d%% do dano do time, a maior parte de %s." % [pior.nome_exibido(), _pct(parte), Dados.nome_elemento(el)]
	f += " É a fraqueza dele: troque ou ponha atrás." if fraco else " Ponha na linha de trás para apanhar menos."
	c.append([parte * (1.8 if fraco else 1.0), f])


## Boa parte dos golpes bateu em quem resiste: qual elemento levar.
static func _golpes_fracos(b: BatalhaEstrategica, r: ResumoBatalha, c: Array) -> void:
	var golpes := 0
	var fracos := 0
	for m in b.time:
		golpes += int(r.de(m).golpes)
		fracos += int(r.de(m).get("fracos", 0))
	if golpes < 3 or float(fracos) / golpes < 0.4:
		return
	var melhor := ""
	var nota := 1.15
	for e in Dados.ELEMENTOS_REINO:
		if String(e) == "neutro":
			continue
		var s := 0.0
		for i in b.inimigos:
			s += Dados.multiplicador(String(e), i.elementos)
		s /= b.inimigos.size()
		if s > nota:
			nota = s
			melhor = String(e)
	var f := "%d de %d golpes seus bateram em quem resiste a eles." % [fracos, golpes]
	if melhor != "":
		f += " Contra este time, %s rende mais." % Dados.nome_elemento(melhor)
	c.append([1.1 * fracos / golpes, f])


static func _forca(b: BatalhaEstrategica, c: Array) -> void:
	var nos := 0.0
	var eles := 0.0
	for m in b.time:
		nos += m.pm()
	for m in b.inimigos:
		eles += m.pm()
	nos /= maxi(1, b.time.size())
	eles /= maxi(1, b.inimigos.size())
	if nos <= 0.0 or eles / nos < 1.12:
		return
	var quanto := "mais que o dobro do seu PM" if eles / nos >= 2.0 else "%d%% mais PM que o seu" % _pct(eles / nos - 1.0)
	c.append([minf(1.0, 3.0 * (eles / nos - 1.0)), "O time rival tinha %s. Suba de nível ou escolha uma liga com limite." % quanto])


static func _cartas(b: BatalhaEstrategica, c: Array) -> void:
	if not b.modo.get("cartas", true) or b.rodada < 4:
		return
	var suas := int(b.cartas_usadas[false])
	var dele := int(b.cartas_usadas[true])
	if suas * 2 > dele:
		return
	c.append([0.55, "Você usou %s e o rival, %d. Cartas baratas no deck saem quase toda rodada." % ["nenhuma carta" if suas == 0 else ("1 carta" if suas == 1 else "%d cartas" % suas), dele]])


static func _tempo(b: BatalhaEstrategica, c: Array) -> void:
	if b.max_rodadas > 0 and b.rodada >= b.max_rodadas and not b.vivos(b.time).is_empty():
		c.append([0.9, "As %d rodadas acabaram e o rival tinha mais vida. Faltou dano: leve quem bate mais forte." % b.max_rodadas])
