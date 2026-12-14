class_name AnimAcao
extends RefCounted
## Ações com peso (Fase J2, docs/briefings/animacao-batalha.md): antecipação e recuperação nas ações das
## criaturas. Tudo mexe só na pose da ArteCriatura (pose_desloc, pose_esmaga, pose_giro: pivô no pé,
## x < 0 = para a frente), então combina com os tweens de posição das telas de batalha.
## Cada função devolve a duração (s) do trecho que a tela deve esperar; o resto termina sozinho.


static func _tw(a: ArteCriatura) -> Tween:
	return a.create_tween()


## Entrada: cai do alto, achata ao tocar o chão e se ajeita num pulinho.
static func entrada(a: ArteCriatura, atraso := 0.0) -> float:
	a.pose_desloc = Vector2(0, -260)
	a.modulate.a = 0.0
	var tw := _tw(a)
	tw.tween_interval(atraso)
	tw.tween_property(a, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(a, "pose_desloc", Vector2.ZERO, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(a, "pose_esmaga", Vector2(1.18, 0.82), 0.06)
	tw.tween_property(a, "pose_esmaga", Vector2(0.94, 1.08), 0.08)
	tw.parallel().tween_property(a, "pose_desloc", Vector2(0, -14), 0.08)
	tw.tween_property(a, "pose_esmaga", Vector2.ONE, 0.08)
	tw.parallel().tween_property(a, "pose_desloc", Vector2.ZERO, 0.08)
	return atraso + 0.5


## Antecipação do golpe: encolhe para trás. Por classe, um gesto a mais (lutador: dois socos rápidos;
## dragão: empina; inseto: treme as asas). Devolve quanto esperar antes de disparar.
static func antecipar(a: ArteCriatura, m: Mistico, corpo: bool) -> float:
	var classe := String(Dados.especies.get(m.especie_id, {}).get("classe", ""))
	var tw := _tw(a)
	var dur := 0.1
	match classe:
		"lutador":
			if corpo:
				for i in 2:
					tw.tween_property(a, "pose_desloc", Vector2(-16, 0), 0.05)
					tw.tween_property(a, "pose_desloc", Vector2.ZERO, 0.05)
				dur += 0.2
		"dragao":
			if not corpo:
				tw.tween_property(a, "pose_giro", 0.22, 0.12).set_trans(Tween.TRANS_BACK)
				tw.parallel().tween_property(a, "pose_desloc", Vector2(8, -6), 0.12)
				dur += 0.12
		"inseto":
			for i in 3:
				tw.tween_property(a, "pose_esmaga", Vector2(1.06, 0.97), 0.025)
				tw.tween_property(a, "pose_esmaga", Vector2(0.96, 1.03), 0.025)
			dur += 0.15
	tw.tween_property(a, "pose_esmaga", Vector2(1.1, 0.88), 0.1)
	tw.parallel().tween_property(a, "pose_desloc", Vector2(12, 0), 0.1)
	return dur


## Disparo: estica na direção do movimento (corpo a corpo) ou recua um pouco (à distância).
static func disparar(a: ArteCriatura, corpo: bool) -> void:
	var tw := _tw(a)
	if corpo:
		tw.tween_property(a, "pose_esmaga", Vector2(1.22, 0.86), 0.12)
		tw.parallel().tween_property(a, "pose_desloc", Vector2.ZERO, 0.12)
		tw.parallel().tween_property(a, "pose_giro", 0.0, 0.12)
	else:
		tw.tween_property(a, "pose_esmaga", Vector2(0.95, 1.06), 0.08)
		tw.parallel().tween_property(a, "pose_giro", 0.0, 0.08)
		tw.tween_property(a, "pose_desloc", Vector2(10, 0), 0.12)


## Chegou no alvo: achata no impacto.
static func bater(a: ArteCriatura) -> void:
	var tw := _tw(a)
	tw.tween_property(a, "pose_esmaga", Vector2(0.86, 1.12), 0.06)
	tw.tween_property(a, "pose_esmaga", Vector2.ONE, 0.12)


## Volta para o lugar saltando (ou se ajeitando depois de um golpe à distância).
static func voltar(a: ArteCriatura) -> void:
	var tw := _tw(a)
	tw.tween_property(a, "pose_desloc", Vector2(0, -18), 0.12).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(a, "pose_esmaga", Vector2(0.95, 1.06), 0.12)
	tw.tween_property(a, "pose_desloc", Vector2.ZERO, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_property(a, "pose_esmaga", Vector2(1.08, 0.93), 0.05)
	tw.tween_property(a, "pose_esmaga", Vector2.ONE, 0.07)
	tw.parallel().tween_property(a, "pose_giro", 0.0, 0.07)


## Levando dano: empurrada para trás e balança; crítico sacode mais (o congelamento de 0,1 s é da tela).
static func levar_dano(a: ArteCriatura, critico: bool, forte: bool) -> void:
	var recuo := 24.0 if critico else (18.0 if forte else 12.0)
	var tw := _tw(a)
	tw.tween_property(a, "pose_desloc", Vector2(recuo, 0), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(a, "pose_esmaga", Vector2(0.9, 1.08), 0.06)
	tw.parallel().tween_property(a, "pose_giro", 0.12 if critico else 0.07, 0.06)
	tw.tween_property(a, "pose_giro", -0.06, 0.1)
	tw.parallel().tween_property(a, "pose_esmaga", Vector2(1.04, 0.97), 0.1)
	tw.tween_property(a, "pose_desloc", Vector2.ZERO, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(a, "pose_giro", 0.0, 0.22)
	tw.parallel().tween_property(a, "pose_esmaga", Vector2.ONE, 0.18)


## Desmaio: tomba de lado, perde a cor e afunda (a dissolução e a poeira são da tela).
static func desmaiar(a: ArteCriatura) -> void:
	var tw := _tw(a)
	tw.tween_property(a, "pose_giro", 0.8, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(a, "pose_desloc", Vector2(18, 12), 0.32)
	tw.parallel().tween_property(a, "self_modulate", Color(0.55, 0.55, 0.6), 0.32)
	tw.tween_property(a, "pose_esmaga", Vector2(1.04, 0.9), 0.1)


## Volta ao normal (revive, nova batalha).
static func zerar(a: ArteCriatura) -> void:
	a.pose_desloc = Vector2.ZERO
	a.pose_esmaga = Vector2.ONE
	a.pose_giro = 0.0
	a.self_modulate = Color.WHITE


## Vitória: dois pulos de comemoração.
static func vitoria(a: ArteCriatura, atraso := 0.0) -> void:
	var tw := _tw(a)
	tw.tween_interval(atraso)
	for i in 2:
		tw.tween_property(a, "pose_esmaga", Vector2(1.12, 0.88), 0.07)
		tw.tween_property(a, "pose_desloc", Vector2(0, -40), 0.16).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(a, "pose_esmaga", Vector2(0.92, 1.1), 0.16)
		tw.tween_property(a, "pose_desloc", Vector2.ZERO, 0.14).set_ease(Tween.EASE_IN)
		tw.tween_property(a, "pose_esmaga", Vector2.ONE, 0.08)


## Evolução: gira, vira silhueta de luz e cresce; no pico (metade) a tela troca a espécie.
## Devolve [tempo do pico, duração total].
static func evoluir(a: ArteCriatura) -> Array:
	var tw := _tw(a)
	tw.tween_property(a, "self_modulate", Color(4, 4, 4), 0.4)
	tw.parallel().tween_property(a, "pose_esmaga", Vector2(0.15, 1.1), 0.25)
	tw.tween_property(a, "pose_esmaga", Vector2(1.0, 1.0), 0.25)
	tw.tween_property(a, "pose_esmaga", Vector2(0.15, 1.15), 0.2)
	tw.tween_property(a, "pose_esmaga", Vector2(1.15, 1.15), 0.3).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(a, "self_modulate", Color.WHITE, 0.4)
	tw.tween_property(a, "pose_esmaga", Vector2.ONE, 0.2)
	return [0.9, 1.4]
