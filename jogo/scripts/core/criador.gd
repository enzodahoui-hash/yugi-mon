class_name Criador
extends RefCounted
## Modo criador (pedido do dono em 24/12: "liberado apenas para mim, podendo aumentar de nível e assim sentir").
## Só liga com `misticos criador`, no Godot do projeto: a versão do navegador e o jogo exportado nunca têm.
## Joga num save à parte (cópia do de verdade), para testar à vontade sem estragar o progresso.

const SAVE := "user://save_criador.json"

static var forcado := false  # testes
static var xp_vezes := 1  # XP ganho nas lutas e em tudo mais, enquanto o jogo estiver aberto


static func ligado() -> bool:
	return forcado or (OS.has_feature("editor") and not OS.has_feature("web") and "--criador" in OS.get_cmdline_user_args())


static func mult_xp() -> int:
	return xp_vezes if ligado() else 1


## Chamado pelo menu: troca para o save do criador e, na primeira vez, copia o jogo de verdade.
static func preparar() -> void:
	if not ligado() or forcado:
		return
	Jogador.caminho_save = SAVE
	if not FileAccess.file_exists(SAVE):
		copiar_de_verdade()


static func tem_de_verdade() -> bool:
	return FileAccess.file_exists(Jogador.CAMINHO_SAVE)


static func copiar_de_verdade() -> bool:
	return tem_de_verdade() and DirAccess.copy_absolute(ProjectSettings.globalize_path(Jogador.CAMINHO_SAVE), ProjectSettings.globalize_path(SAVE)) == OK


## Sobe pelo XP, como no jogo, para os baús, pontos e presentes de cada nível virem junto. Descer só muda o número.
static func nivel_do_mago(j: Jogador, alvo: int) -> void:
	alvo = clampi(alvo, 1, int(Dados.progressao.mago.nivel_max))
	if alvo < j.nivel:
		j.nivel = alvo
		j.xp = 0
	while j.nivel < alvo:
		j.dar_xp(Progressao.xp_para_nivel_mago(j.nivel) - j.xp)


static func nivel_do_time(j: Jogador, soma: int) -> void:
	for m in j.time():
		m.nivel = clampi(m.nivel + soma, 1, Progressao.nivel_max_de(m.especie_id))
		m.recalcular()
		m.hp = m.hp_max


static func curar(j: Jogador) -> void:
	for m in j.estabulo:
		m.hp = m.hp_max


static func fragmentos_do_time(j: Jogador, n: int) -> void:
	var ja := {}
	for m in j.time():
		var k := Progressao.chave_fragmento(m.especie_id)
		if not ja.has(k):
			ja[k] = true
			j.inventario.adicionar(k, n)


static func moeda(j: Jogador, id: String, n: int) -> void:
	match id:
		"aco": j.inventario.aco_negro += n
		"essencia_arcana": j.inventario.essencia_arcana += n
		"essencia_mistica": j.inventario.essencia_mistica += n
		"lumes": Ginasios.estado(j).lumes = int(Ginasios.estado(j).lumes) + n
		_: j.inventario.adicionar(id, n)
