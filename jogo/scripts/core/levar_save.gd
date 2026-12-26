class_name LevarSave
extends RefCounted
## Levar o jogo para outro aparelho (F18): o save sai num arquivo e entra por ele, no PC e no navegador.
## O arquivo é o próprio save em JSON. O jogo que estava aqui fica guardado em `.antes_de_trocar`.

static var _js: JavaScriptObject  # o navegador perde o retorno se ninguém segurar


## Nome sugerido: misticos-lia-nv46-2026-12-26.json
static func nome_do_arquivo(j: Jogador) -> String:
	var limpo := ""
	for c in j.nome.to_lower():
		limpo += c if c in "abcdefghijklmnopqrstuvwxyz0123456789" else ""
	return "misticos-%s-nv%d-%s.json" % [limpo if limpo != "" else "mago", j.nivel, Time.get_date_string_from_system()]


static func texto(j: Jogador) -> String:
	return JSON.stringify(j.to_dict(), "\t")


## Confere o arquivo sem tocar em nada: {erro} ou {erro: "", nome, nivel, criaturas, horas, texto}.
static func ler(t: String) -> Dictionary:
	var ruim := {"erro": "Este arquivo não é um jogo salvo de Místicos."}
	if t.length() > 40000000 or not t.strip_edges().ends_with("}"):
		return ruim
	var json := JSON.new()  # parse_string escreveria erro no console com arquivo qualquer
	if json.parse(t) != OK or not json.data is Dictionary:
		return ruim
	var d: Dictionary = json.data
	for k in ["versao", "nome", "nivel", "estabulo", "inventario", "diario"]:
		if not d.has(k):
			return ruim
	if not d.estabulo is Array or not d.inventario is Dictionary or not d.diario is Dictionary or not d.versao is float:
		return ruim
	if int(d.versao) > Jogador.VERSAO_SAVE:
		return {"erro": "Este jogo foi salvo numa versão mais nova. Atualize o jogo aqui e tente de novo."}
	return {"erro": "", "nome": String(d.nome), "nivel": int(d.nivel), "criaturas": (d.estabulo as Array).size(),
		"horas": float(d.diario.get("tempo_jogo_s", 0.0)) / 3600.0, "texto": t.strip_edges()}


## Troca o jogo deste aparelho pelo do arquivo. Daqui até o próximo carregar, ninguém grava por cima.
static func aplicar(lido: Dictionary) -> bool:
	var alvo := Jogador.caminho_save
	var novo := alvo + ".chegando"
	var f := FileAccess.open(novo, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_string(String(lido.texto))
	f.close()
	if not ok or Jogador._ler(novo) == null:
		return false
	if FileAccess.file_exists(alvo):
		Jogador._copiar(alvo, alvo + ".antes_de_trocar")
	Jogador._copiar(novo, alvo)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(novo))
	if Jogador._ler(alvo) == null:
		return false
	Jogador.travado = true
	return true


# ================================================================ janelas de arquivo

## Grava o arquivo onde o jogador escolher (no navegador ele vai para os downloads). `fim` recebe uma frase e se deu certo.
static func exportar(pai: Node, j: Jogador, fim: Callable) -> void:
	var nome := nome_do_arquivo(j)
	var t := texto(j)
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(t.to_utf8_buffer(), nome, "application/json")
		fim.call("O arquivo %s foi para os seus downloads." % nome, true)
		return
	var fd := _janela(pai, FileDialog.FILE_MODE_SAVE_FILE)
	fd.current_file = nome
	fd.file_selected.connect(func(caminho: String):
		var c := caminho if caminho.get_extension().to_lower() == "json" else caminho + ".json"
		var ok := gravar(c, t)
		fim.call("Jogo salvo em %s." % c.get_file() if ok else "Não deu para gravar aí. Escolha outra pasta.", ok))
	fd.popup_centered(Vector2i(900, 560))


static func gravar(caminho: String, t: String) -> bool:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_string(t)
	f.close()
	return ok


## Pede um arquivo. `chegou` recebe o texto dele ("" se não deu para ler).
static func importar(pai: Node, chegou: Callable) -> void:
	if OS.has_feature("web"):
		_js = JavaScriptBridge.create_callback(func(args: Array): chegou.call(String(args[0]) if not args.is_empty() else ""))
		JavaScriptBridge.get_interface("window").misticosArquivo = _js
		JavaScriptBridge.eval("""(function() {
			var e = document.createElement('input');
			e.type = 'file';
			e.accept = '.json,application/json';
			e.style.display = 'none';
			document.body.appendChild(e);
			e.onchange = function() {
				var a = e.files[0];
				e.remove();
				if (a) a.text().then(function(t) { window.misticosArquivo(t); }, function() { window.misticosArquivo(''); });
			};
			e.oncancel = function() { e.remove(); };
			e.click();
		})()""", true)
		return
	var fd := _janela(pai, FileDialog.FILE_MODE_OPEN_FILE)
	fd.file_selected.connect(func(c: String): chegou.call(FileAccess.get_file_as_string(c)))
	fd.popup_centered(Vector2i(900, 560))


static func _janela(pai: Node, modo: int) -> FileDialog:
	var fd := FileDialog.new()
	fd.name = "Arquivo"
	fd.file_mode = modo
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true  # a janela do próprio Windows, quando existe
	fd.title = "Salvar o jogo em arquivo" if modo == FileDialog.FILE_MODE_SAVE_FILE else "Carregar um jogo salvo"
	fd.filters = PackedStringArray(["*.json;Jogo salvo de Místicos"])
	var pasta := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	if pasta != "" and DirAccess.dir_exists_absolute(pasta):
		fd.current_dir = pasta
	pai.add_child(fd)
	fd.file_selected.connect(func(_c): fd.queue_free())
	fd.canceled.connect(fd.queue_free)
	return fd
