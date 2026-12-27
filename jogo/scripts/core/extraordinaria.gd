class_name Extraordinaria
extends RefCounted
## O que faz uma criatura ser fora do comum (27/12, pedido do dono: "para o cara ter uma criatura extraordinária").
## Cada marca tem a chance de verdade dela na natureza; duas marcas juntas = Extraordinária, três ou mais = Única.
## Só para mostrar e colecionar: nenhuma marca dá força.

const NOMES := ["", "", "Extraordinária", "Única"]
const CORES := {"prismatica": "#ff8df0", "cintilante": "#ffd34d", "iv": "#ffb347", "raridade": "#ff9a3d", "tamanho": "#7fd8ff"}


## [{id, nome, cor, em}] com em = "1 em quantos" (0 = não se mede por sorte).
static func marcas(m: Mistico) -> Array:
	var r: Array = []
	var cint: Dictionary = Dados.progressao.cintilante
	if m.prismatica():
		r.append({"id": "prismatica", "nome": "Prismática", "cor": CORES.prismatica, "em": roundi(1.0 / (float(cint.chance_base) * float(cint.chance_prismatica)))})
	elif m.cintilante:
		r.append({"id": "cintilante", "nome": "Cintilante", "cor": CORES.cintilante, "em": roundi(1.0 / float(cint.chance_base))})
	var iv := Avaliacao.selo(m)
	if not iv.is_empty():
		r.append({"id": "iv", "nome": String(iv.nome), "cor": String(iv.cor), "em": roundi(1.0 / _chance_iv(String(iv.nome)))})
	if m.raridade in Dados.LENDARIAS:
		r.append({"id": "raridade", "nome": SeloRaridade.nome(m.raridade), "cor": "#" + SeloRaridade.cor(m.raridade).to_html(false),
			"em": roundi(1.0 / float(Dados.progressao.encontros.lendaria_chance)) if m.raridade == "lendaria" else 0})
	var t := tamanho(m)
	if t != "":
		r.append({"id": "tamanho", "nome": t, "cor": CORES.tamanho, "em": 45})
	return r


## "Gigante", "Miúda" ou "": as 2% maiores e as 2% menores da espécie (o tamanho sai de 0,80 a 1,25).
static func tamanho(m: Mistico) -> String:
	var base := float(Dados.especies.get(m.especie_id, {}).get("peso_kg", 0.0))
	if base <= 0.0 or m.peso_kg <= 0.0:
		return ""
	var t := sqrt(m.peso_kg / base)
	return "Gigante" if t >= 1.24 else ("Miúda" if t <= 0.81 else "")


static func grau(m: Mistico) -> int:
	return mini(3, marcas(m).size())


## "Extraordinária", "Única" ou "" (menos de duas marcas).
static func nome(m: Mistico) -> String:
	return NOMES[grau(m)]


## Uma em quantas criaturas selvagens nasce assim (1 = comum).
static func um_em(m: Mistico) -> int:
	var n := 1.0
	for x in marcas(m):
		n *= maxf(1.0, float(x.em))
	return int(minf(n, 9.0e15))


## A parte dos IVs possíveis que ganha cada selo (contada uma vez, nos 4.096 IVs).
static var _iv: Dictionary = {}
static func _chance_iv(selo: String) -> float:
	if _iv.is_empty():
		var m := Mistico.new()
		for a in 16:
			for d in 16:
				for h in 16:
					m.iv = {"atk": a, "def": d, "hp": h}
					var n := String(Avaliacao.selo(m).get("nome", ""))
					_iv[n] = float(_iv.get(n, 0.0)) + 1.0 / 4096.0
	return float(_iv.get(selo, 1.0))


## "1 em 45 mil" para números grandes.
static func texto_um_em(n: int) -> String:
	if n < 10000:
		return "1 em %s" % Rotina.milhar(n)
	if n < 1000000:
		return "1 em %d mil" % roundi(n / 1000.0)
	if n < 1000000000:
		var mi := n / 1000000.0
		return "1 em %s %s" % [str(snappedf(mi, 0.1)).trim_suffix(".0").replace(".", ","), "milhão" if mi < 1.95 else "milhões"]
	return "1 em %s bilhões" % Rotina.milhar(roundi(n / 1000000000.0)) if n >= 1950000000 else "1 em 1 bilhão"


## O letreiro de quando ela chega: [ícone, título, texto, cor] ou [] se for comum.
static func aviso(m: Mistico) -> Array:
	if grau(m) < 2:
		return []
	return ["res://arte/criaturas/%s.png" % m.especie_id, "%s!" % nome(m).to_upper(),
		"%s: %s. %s nasce assim." % [m.nome_exibido(), " + ".join(marcas(m).map(func(x): return x.nome)), texto_um_em(um_em(m))],
		"#ff8df0" if grau(m) == 3 else "#ffd34d"]
