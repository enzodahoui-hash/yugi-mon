extends SceneTree
## Economia do Aço Negro (pedido do dono, 23/12): o ganho não muda, o preço acompanha. Confere que nada que se compra
## rende lucro na revenda, que os preços sobem com o nível e que os objetivos cabem no tempo de mina combinado.
## Rodar: godot --headless --path . --script res://tests/teste_economia.gd

const HORA := 20000.0  # Aço por hora na pedra amarela, medido no jogo do dono (2.695 em 8 minutos)

var falhas := 0


func _checar(ok: bool, texto: String) -> void:
	if not ok:
		falhas += 1
		print("  FALHOU: ", texto)


func _initialize() -> void:
	Jogador.caminho_save = "user://teste_save_teste_economia.json"  # nunca toca no save real
	Dados.garantir()
	# revenda: sempre menos do que se paga
	var moveis := 0
	for id in Casa.catalogo().moveis:
		var d: Dictionary = Casa.movel(id)
		_checar(Casa.preco_venda(id) * 2 <= int(d.preco) + 1, "%s não dá lucro na revenda" % id)
		if not d.has("festa"):
			moveis += int(d.preco)
	for lugar in [Mapa.carregar("reino_inicial").loja, Interiores.dados().lojas]:
		_revenda(lugar)
	# cada nó custa mais que os pais, e o tempo de mina cabe no nível pedido
	var total := 0
	for r in Oficina.ramos():
		for n in r.nos:
			total += Oficina.preco_aco(n.id)
			var horas := Oficina.preco_aco(n.id) / HORA
			for p in n.pais:
				if String(n.id) != "bau_extra_2":  # o Baú Extra II é um extra do Sobrado, mais barato que a casa
					_checar(Oficina.preco_aco(n.id) > Oficina.preco_aco(String(p)) or String(n.id) in ["bau_extra_1", "cama_pet"], "%s custa mais que %s" % [n.id, p])
			var teto: float = 1.0 if int(n.nivel) <= 10 else (2.0 if int(n.nivel) <= 15 else (5.0 if int(n.nivel) <= 25 else 50.0))
			_checar(horas <= teto, "%s (nível %d) pede %.1f h de mina" % [n.id, int(n.nivel), horas])
	for id in ["casa_2", "casa_3", "casa_4", "casa_5"]:
		_checar(Oficina.preco_aco(id) == int(Oficina.no(id).aco), "o Mural e a casa dizem o mesmo preço: " + id)
	print("  Mural %s · móveis %s de Aço (%d noites de Vigília só no Mural)" % [Rotina.milhar(total), Rotina.milhar(moveis), roundi(total / HORA / 8.0)])
	print("ECONOMIA %s" % ("OK" if falhas == 0 else "%d FALHAS" % falhas))
	quit(1 if falhas > 0 else 0)


func _revenda(x) -> void:
	for k in x:
		var v = x[k]
		if v is Dictionary:
			if not v.has("essencia"):
				_revenda(v)
		elif v is float or v is int:
			_checar(Colecao.preco_venda(String(k)) < int(v), "%s: compra %d, revende %d" % [k, int(v), Colecao.preco_venda(String(k))])
