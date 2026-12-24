extends Node
func _ready() -> void:
	Dados.garantir()
	var t0 := Time.get_ticks_msec()
	var marcas := PackedStringArray()
	for n in 500:
		var d := DueloPvp.luta_sorteada(n)
		if not DueloPvp.conferir(JSON.parse_string(JSON.stringify(d.gravacao(), "", true, true))):
			print("NAO REPETE ", n)
		marcas.append(d.marca())
	print("MARCA GERAL ", "".join(marcas).md5_text(), " ", OS.get_name(), " ", Time.get_ticks_msec() - t0, " ms")
	if OS.get_name() != "Web":
		get_tree().quit()
