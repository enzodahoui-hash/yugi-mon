class_name BatalhaFinal
extends BatalhaEstrategica
## Batalha final com Ozne (Fase H8): duelo 3 contra 3 contra o Heptárion e 2 lendárias. Quando os 3 caem,
## Ozne abre o grimório e o Grimórix entra sozinho, mais resistente, para a última fase. Vence quem
## derrubar o Grimórix. Números em data/final.json; montagem do time em core/final.gd.

signal grimorio_aberto(supremo: Mistico)

var supremo: Mistico
var fase := 1


func _init(p_time: Array[Mistico], p_inimigos: Array[Mistico], p_supremo: Mistico, p_modo: Dictionary, semente := -1, p_deck: Array = [], p_deck_ini: Array = []) -> void:
	var m := p_modo.duplicate()
	m["final"] = true
	super(p_time, p_inimigos, m, semente, p_deck, p_deck_ini)
	supremo = p_supremo
	nome_adversario = "Ozne"


func _verificar() -> bool:
	if estado in [Estado.VITORIA, Estado.DERROTA]:
		return true
	if fase == 1 and vivos(inimigos).is_empty() and not vivos(proprios()).is_empty():
		_abrir_grimorio()
		return false
	return super()


func _abrir_grimorio() -> void:
	fase = 2
	supremo.hp = supremo.hp_max
	supremo.buffs.clear()
	inimigos.append(supremo)
	casa[supremo] = Vector2i(1, 1)  # no meio do lado de Ozne
	_emitir("Ozne abre o grimório. Da última página, o Grimórix desperta!", "ruim")
	grimorio_aberto.emit(supremo)
	reforco_entrou.emit(supremo, null)


## Acabaram as rodadas antes de vencer o Grimórix: Ozne vence (a última fase é para derrubá-lo).
func _fim_por_tempo() -> void:
	_emitir("Fim das %d rodadas! Ozne fecha o grimório: \"Ainda não é a sua hora.\"" % max_rodadas, "ruim")
	_mudar_estado(Estado.DERROTA)


## Jogo automático até o fim (testes e simulações).
func jogar_ate_o_fim() -> void:
	comecar()
	var passos := 0
	while pode_agir() and passos < 2000:
		acao_automatica()
		passos += 1
