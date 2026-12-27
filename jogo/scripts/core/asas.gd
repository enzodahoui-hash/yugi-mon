class_name Asas
extends RefCounted
## Asas do mago (M5, aprovado em 26/12): enfeite dos marcos 45, 55, 65, 70 e 75, sem força nenhuma.
## Nomes em data/torre_sem_fim.json → asas. Uma asa só existe no jogo quando o desenho aprovado pelo dono está em
## arte/mapa/<id>.png (`ferramentas/preparar_asas.py`); antes disso nada aparece em tela nenhuma.
## Save: Jogador.mundo.asas = id da que está em uso ("" = nenhuma).

static var pasta := "res://arte/mapa/"  # testes


static func caminho(id: String) -> String:
	return pasta + id + ".png"


static func pronta(id: String) -> bool:
	return id != "" and ResourceLoader.exists(caminho(id))


## As que este mago já ganhou e têm desenho.
static func minhas(j: Jogador) -> Array:
	return (TorreSemFim.cfg().asas as Array).filter(func(a): return j.nivel >= int(a.nivel) and pronta(String(a.id)))


static func em_uso(j: Jogador) -> String:
	var id := String(j.mundo.get("asas", ""))
	return id if minhas(j).any(func(a): return String(a.id) == id) else ""


## Passa para a próxima asa ganha; depois da última, tira.
static func trocar(j: Jogador) -> String:
	var ids: Array = [""] + minhas(j).map(func(a): return String(a.id))
	j.mundo["asas"] = ids[(ids.find(em_uso(j)) + 1) % ids.size()]
	return String(j.mundo.asas)


static func nome(id: String) -> String:
	for a in TorreSemFim.cfg().asas:
		if String(a.id) == id:
			return String(a.nome)
	return "nenhuma"
