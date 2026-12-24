class_name ResumoBatalha
extends RefCounted
## Conta a luta enquanto ela acontece (só escuta os sinais; não muda regra nenhuma): dano causado e
## recebido, críticos e quedas de cada Místico, o maior golpe e quem foi o destaque do time.

var por := {}  # Mistico -> {causado, recebido, criticos, derrubou, golpes}
var maior := {}  # {valor, nome, quem, critico, mult}
var _b: Batalha
var _caidos := {}


func _init(b: Batalha) -> void:
	_b = b
	b.golpe_acertou.connect(_acertou)


func de(m: Mistico) -> Dictionary:
	if not por.has(m):
		por[m] = {"causado": 0, "recebido": 0, "criticos": 0, "derrubou": 0, "golpes": 0, "fracos": 0, "por_el": {}}
	return por[m]


func _acertou(_ini: bool, valor: int, mult: float, hp: int, _mx: int) -> void:
	var alvo := _b.ultimo_alvo
	if alvo == null:
		return
	de(alvo).recebido += valor
	var g := _b.ultimo_golpe
	var el := String(g.get("elemento", "neutro"))
	de(alvo).por_el[el] = int(de(alvo).por_el.get(el, 0)) + valor
	if g.get("tique", false):  # veneno, queimadura, recuo: ninguém leva o crédito
		return
	var a := _b.ultimo_atac
	if a == null or _b._eh_ini(a) == _b._eh_ini(alvo):
		return
	var d := de(a)
	d.causado += valor
	if int(g.get("_i", 0)) == 0:
		d.golpes += 1
		if mult < 0.99:
			d.fracos += 1
	if g.get("_critico", false):
		d.criticos += 1
	if hp <= 0 and not _caidos.has(alvo):
		_caidos[alvo] = true
		d.derrubou += 1
	if not _b._eh_ini(a) and valor > int(maior.get("valor", 0)):
		maior = {"valor": valor, "nome": String(g.get("nome", "")), "quem": a, "critico": bool(g.get("_critico", false)), "mult": mult}


## Quem mais ajudou: dano causado mais um bônus por derrubar alguém. null se ninguém bateu.
func destaque(time: Array) -> Mistico:
	var melhor: Mistico = null
	var nota := 0.0
	for m in time:
		var d := de(m)
		var n := float(d.causado) * (1.0 + 0.15 * int(d.derrubou))
		if n > nota:
			nota = n
			melhor = m
	return melhor


func texto_maior() -> String:
	if maior.is_empty():
		return ""
	return "Maior golpe: %s de %s, %d de dano%s" % [maior.nome, (maior.quem as Mistico).nome_exibido(), maior.valor, " (crítico)" if maior.critico else ""]
