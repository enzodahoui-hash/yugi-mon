class_name EnigmaUI
extends RefCounted
## O Enigma de Duelo no mundo: abre a tela do dia, põe a luta montada e volta com o resultado.

var m  # o mundo (scripts/ui/mundo.gd)
var tela: TelaEnigmaDuelo  # testes


func _init(mundo) -> void:
	m = mundo


func abrir(resultado := {}) -> void:
	if m.bloqueado:
		return
	if not EnigmaDuelo.liberado(m.jogador):
		m._dialogo(["O Enigma de Duelo abre no nível %d de mago." % int(Passos.passo("enigma").nivel)])
		return
	tela = TelaEnigmaDuelo.new()
	tela.jogador = m.jogador
	tela.resultado = resultado
	var t := tela
	t.tentar.connect(func():
		m._fechar_modal(t)
		lutar.call_deferred())
	m._abrir_modal(t)


static func cena_de(p: Dictionary, j: Jogador) -> TelaEstrategica:
	var cena := TelaEstrategica.new()
	cena.enigma = p
	cena.jogador = j
	cena.time_jogador = EnigmaDuelo.lado(p.time)
	cena.time_inimigo = EnigmaDuelo.lado(p.rival)
	cena.modo = EnigmaDuelo.modo(p)
	cena.nome_adversario = "Enigma"
	cena.automatico = false
	cena.premio = {"aco": 0, "xp": 0}
	cena.fundo_caminho = "res://arte/batalha/%s.png" % Dados.especies[p.rival[0][0]].elementos[0]
	return cena


func lutar() -> void:
	var t := Rotina.agora()
	m.bloqueado = true
	m.minerando = Vector2i(-1, -1)
	var cena := cena_de(EnigmaDuelo.de_hoje(t), m.jogador)
	m.camada_modal.add_child(cena)
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var b: BatalhaEstrategica = await cena.terminou
	cena.queue_free()
	m.camada_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.bloqueado = false
	var r := EnigmaDuelo.registrar(m.jogador, b.estado == Batalha.Estado.VITORIA, t)
	if not (r.itens as Array).is_empty():
		Som.efeito("conquista")
	m._atualizar_hud()
	m._autosalvar()
	abrir(r)
