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
	c.sort_custom(func(x, y): return float(x[0]) > float(y[0]))
	var txt: Array = c.slice(0, quantas).map(func(x): return String(x[1]))
	if txt.is_empty():
		txt.append("Foi por pouco: os dois times causaram quase o mesmo dano. Outra formação pode virar a luta.")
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
