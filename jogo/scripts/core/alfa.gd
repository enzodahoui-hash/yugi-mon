class_name Alfa
extends RefCounted
## Selvagem Alfa (F1, aprovado em 26/12): do nível 15 em diante, 1 encontro em 12 é mais forte que o time.
## Avisa antes, solta golpe carregado que pede defesa e paga 3 vezes. Números em progressao.json → alfa.

static func cfg() -> Dictionary:
	Dados.garantir()
	return Dados.progressao.alfa


static func sortear(j: Jogador, rng: RandomNumberGenerator) -> bool:
	return j.nivel >= int(cfg().nivel_min) and rng.randf() < float(cfg().chance)


## O Alfa de uma espécie: a forma que ela tem naquele nível, acima do time e com mais vida.
## `engordar` falso: quem ainda vai sortear o indivíduo chama engrossar() depois.
static func criar(id: String, nivel_time: int, tamanho_time: int, rng: RandomNumberGenerator, engordar := true) -> Mistico:
	var nivel := mini(nivel_time + int(cfg().niveis_a_mais), int(Dados.progressao.mistico.nivel_max_super))
	var m := Campanha.criar_selvagem(_forma(id, nivel), nivel, tamanho_time, rng)
	if engordar:
		engrossar(m)
	return m


## A vida extra do Alfa. Some sozinha se for capturado (Mistico.recalcular volta ao normal da espécie).
static func engrossar(m: Mistico) -> void:
	m.hp_max = roundi(m.hp_max * float(cfg().mult_hp))
	m.hp = m.hp_max


## A forma que a espécie teria nesse nível, sem passar das que vivem soltas.
static func _forma(id: String, nivel: int) -> String:
	var r := id
	while Dados.especies[r].get("evolucao") is Dictionary and nivel >= int(Dados.especies[r].evolucao.nivel):
		var para := String(Dados.especies[r].evolucao.para)
		if Dados.especies[para].get("na_natureza", true) == false or Dados.especies[para].get("arte_pendente", false):
			break
		r = para
	return r


## Selvagem tão fraco que a luta já está ganha: a tela oferece "Vencer já". Lendária e Alfa nunca.
static func fraco(ini: Mistico, nivel_time: int) -> bool:
	return nivel_time >= int(cfg().vencer_ja_desde) and ini.nivel < nivel_time * float(cfg().vencer_ja_ate) and not Captura.lendaria(ini)


## Quem do time leva vantagem contra ele (para o aviso antes da luta).
static func bons_contra(time: Array, ini: Mistico) -> Array:
	return time.filter(func(m): return m.elementos.any(func(e): return Dados.multiplicador(String(e), ini.elementos) > 1.0))
