class_name JanelaReanimar
extends RefCounted
## "N criaturas caídas. Levantar agora?" — gasta Pena de Retorno, Super Poção e Poção, nessa ordem.

## Abre a pergunta em cima de `pai`. Devolve null (sem abrir nada) se ninguém caiu ou não há item.
## `ao_levantar` roda depois do sim; `ao_recusar`, depois do não.
static func pedir(pai: Control, j: Jogador, lista: Array, ao_levantar: Callable, ao_recusar := Callable()) -> JanelaSim:
	var conta := j.conta_reanimar(lista)
	if conta.is_empty():
		return null
	var n := 0
	var gasto: Array = []
	for id in conta:
		n += int(conta[id])
		gasto.append("%s ×%d" % [Dados.itens[id].nome, int(conta[id])])
	var nomes := ", ".join(lista.slice(0, 4).map(func(m): return m.nome_exibido())) + (" e mais %d" % (lista.size() - 4) if lista.size() > 4 else "")
	var w := JanelaSim.pedir(pai, "1 criatura caída" if lista.size() == 1 else "%d criaturas caídas" % lista.size(),
		"%s.\nLevantar %s gasta %s." % [nomes, "todas" if n == lista.size() and n > 1 else ("ela" if lista.size() == 1 else "%d delas" % n), " e ".join(gasto)],
		"Levantar", func():
			j.reanimar(lista)
			Som.efeito("cura")
			ao_levantar.call())
	if ao_recusar.is_valid():
		w.btn_nao.pressed.connect(ao_recusar)
	return w
