class_name ArteCriatura
extends Control
## Arte procedural de um Místico (substitui sprites até a arte final chegar).
## Cada espécie ganha forma e cor próprias; o elemento define os detalhes
## (chama, concha, galhada, chifre, asas, cristais, bolhas). Evoluções ficam maiores.

@export var especie_id := "brasalim":
	set(v):
		especie_id = v
		_preparar()
@export var costas := false  # vista de costas (seu Místico na batalha)
@export var animar := true

var _t := 0.0
var _cor := Color.WHITE
var _cor2 := Color.WHITE
var _els: Array = []
var _estagio := 0
var _semente := 0
var caido := false
var _sprite: Texture2D = null  # arte final (res://arte/criaturas/<id>.png), se existir
## Espécie cadastrada que ainda não tem arte: mostra a silhueta da forma anterior (ou a arte
## procedural) com um "?" até o desenho chegar.
var sem_arte := false
var _silhueta := false
## Indivíduo (H2): fêmea usa arte/criaturas/<id>_femea.png quando existir; Cintilante gira a cor
## do corpo (shaders/cintilante.gdshader) e ganha estrelinhas douradas.
var femea := false
var cintilante := false
var cor_giro := 0.0
var _estrelas: Control = null
var _brilho_t := -1.0  # estrelinhas girando na entrada (1 s)
static var _shader_viva: Shader = null
## Fase J1 (docs/briefings/animacao-batalha.md): estilo de animação da espécie ("anim" em especies.json:
## anda, voa, nada, pesado, inquieto), fase sorteada para não respirarem juntas e o contorno do
## elemento (brilho 0 a 1, posto pela batalha quando há buff, golpe carregando ou Medidor cheio).
var estilo := "anda"
var _fase := 0.0
var brilho := 0.0
var cor_brilho := Color(1, 0.8, 0.3)
var _brilho_vis := 0.0
## Deslocamento atual do voo (px, para cima); a batalha usa para a sombra e as barrinhas.
var altura_voo := 0.0
## Pose das ações (J2, ui/anim_acao.gd), no espaço da arte com o pivô no pé: x < 0 é para a frente
## (a arte olha para a esquerda; o espelhamento da batalha vem depois). Não briga com os tweens de
## position/scale das telas.
## Subida extra (px): no meio do Mergulho Celeste a criatura fica no alto, fora de alcance.
var elevar := 0.0
var pose_desloc := Vector2.ZERO:
	set(v):
		pose_desloc = v
		queue_redraw()
var pose_esmaga := Vector2.ONE:
	set(v):
		pose_esmaga = v
		queue_redraw()
var pose_giro := 0.0:
	set(v):
		pose_giro = v
		queue_redraw()


## Buffs que acendem o contorno do elemento (os estados ruins e as recargas não acendem).
const BUFFS_BRILHO := ["barreira", "buff_atk", "carga", "critico", "dreno", "embalo", "escudo", "esquiva", "foco",
	"fusao", "regen", "reflexo", "furia", "invisivel", "protegido"]


static func deve_brilhar(m: Mistico, medidor_cheio := false) -> bool:
	if m == null or m.caido():
		return false
	if medidor_cheio:
		return true
	for k in m.buffs:
		if k in BUFFS_BRILHO:
			return true
	return false


func _ready() -> void:
	_fase = randf() * TAU
	_preparar()


func _process(dt: float) -> void:
	if animar:
		_t += dt
		queue_redraw()
	if absf(_brilho_vis - brilho) > 0.001:
		_brilho_vis = move_toward(_brilho_vis, brilho, dt * 3.0)
		var sm := material as ShaderMaterial
		if sm:
			sm.set_shader_parameter("brilho", _brilho_vis)
			sm.set_shader_parameter("cor_brilho", cor_brilho)
	if _brilho_t >= 0.0:
		_brilho_t += dt
		if _brilho_t > 1.0:
			_brilho_t = -1.0
	if _estrelas and (animar or _brilho_t >= 0.0):
		_estrelas.queue_redraw()


## Coleção em sombra (Fase M, acréscimo de 14/12): espécie que o jogador não tem aparece como silhueta.
## NADA = arte completa; SOMBRA = escura com a borda clara; LENDARIA = escura com brilho dourado (lendárias e o
## Grimorix nunca vistos); DOURADA = sombra dourada (o Cintilante que ainda não foi capturado).
enum Sombra { NADA, SOMBRA, LENDARIA, DOURADA }
var sombra := Sombra.NADA:
	set(v):
		sombra = v
		_aplicar_sombra()


func _aplicar_sombra() -> void:
	_aplicar_giro()
	var sm := material as ShaderMaterial
	if sm == null:
		return
	match sombra:
		Sombra.SOMBRA:
			sm.set_shader_parameter("silhueta", Color(0.03, 0.03, 0.08, 1.0))
			brilho = 0.35
			cor_brilho = Color(0.55, 0.55, 0.75)
		Sombra.LENDARIA:
			sm.set_shader_parameter("silhueta", Color(0.03, 0.02, 0.06, 1.0))
			brilho = 0.8
			cor_brilho = Color(1.0, 0.82, 0.35)
		Sombra.DOURADA:
			sm.set_shader_parameter("silhueta", Color(0.55, 0.42, 0.12, 1.0))
			brilho = 0.5
			cor_brilho = Color(1.0, 0.9, 0.5)
		_:
			sm.set_shader_parameter("silhueta", Color(0, 0, 0, 0))
			brilho = 0.0
	_brilho_vis = brilho
	sm.set_shader_parameter("brilho", brilho)
	sm.set_shader_parameter("cor_brilho", cor_brilho)
	queue_redraw()


## Clarão curto que revela a arte (primeira captura).
func revelar() -> void:
	var tw := create_tween()
	modulate = Color(3, 3, 3, 1)
	sombra = Sombra.NADA
	tw.tween_property(self, "modulate", Color.WHITE, 0.6)
	brilhar()


## Estado de uma espécie para o jogador: "capturada", "vista" ou "nunca" (jogador nulo = tudo revelado,
## como nas galerias de teste).
static func estado_especie(j: Jogador, id: String) -> String:
	if j == null:
		return "capturada"
	var base := Progressao.especie_base(id)
	if j.diario.especies_capturadas.has(id) or j.diario.get("evolucoes", {}).has(id):  # a forma que já evoluiu de novo continua sua
		return "capturada"
	for m in j.estabulo:
		if m.especie_id == id:
			return "capturada"
	if id == base and j.diario.especies_capturadas.has(base):
		return "capturada"
	if j.diario.especies_vistas.has(id) or j.diario.especies_vistas.has(base):
		return "vista"
	return "nunca"


## A sombra que cabe a cada estado.
static func sombra_de(j: Jogador, id: String) -> int:
	var est := estado_especie(j, id)
	if est == "capturada":
		return Sombra.NADA
	var e: Dictionary = Dados.especies.get(id, {})
	if est == "nunca" and (String(e.get("raridade", "")) in Dados.LENDARIAS):
		return Sombra.LENDARIA
	return Sombra.SOMBRA


## Mostra um indivíduo: espécie, arte fêmea e cor de Cintilante.
func de_mistico(m: Mistico) -> void:
	femea = m.sexo == "femea"
	cintilante = m.cintilante
	cor_giro = m.cor_giro if m.cintilante else 0.0
	if especie_id == m.especie_id:
		_preparar()
	else:
		especie_id = m.especie_id


## Só a espécie (Bestiário, linha evolutiva): sem fêmea nem Cintilante.
func de_especie(id: String) -> void:
	femea = false
	cintilante = false
	cor_giro = 0.0
	especie_id = id
	_preparar()


## Estrelinhas douradas girando em volta por 1 s (entrada de um Cintilante na batalha).
func brilhar() -> void:
	_brilho_t = 0.0


## Toda criatura usa o material de criatura viva (giro do Cintilante, contorno do elemento e o
## desmaio da batalha); a batalha pode trocar por outro, que só recebe o giro.
func _aplicar_giro() -> void:
	var sm := material as ShaderMaterial
	if sm == null:
		if _shader_viva == null:
			_shader_viva = load("res://shaders/criatura_viva.gdshader")
		sm = ShaderMaterial.new()
		sm.shader = _shader_viva
		material = sm
	sm.set_shader_parameter("giro", cor_giro)


func _atualizar_estrelas() -> void:
	if cintilante and _estrelas == null:
		_estrelas = Control.new()
		_estrelas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_estrelas.set_anchors_preset(Control.PRESET_FULL_RECT)
		_estrelas.draw.connect(_desenhar_estrelas)
		add_child(_estrelas)
	if _estrelas:
		_estrelas.visible = cintilante
		_estrelas.queue_redraw()


func _desenhar_estrelas() -> void:
	if not cintilante or caido:
		return
	var c := size / 2
	var r := minf(size.x, size.y) * 0.42
	var ouro := Color("#ffd86b") if cor_giro <= 1.0 else Color.from_hsv(fposmod(_t * 0.15, 1.0), 0.45, 1.0)
	# brilho contínuo: 4 estrelinhas que piscam
	for i in 4:
		var a := _semente % 100 * 0.1 + i * 1.7
		var p := c + Vector2(cos(a), sin(a) * 0.8) * r * (0.75 + 0.2 * sin(i * 2.3))
		var piscar := 0.5 + 0.5 * sin(_t * 3.0 + i * 1.9)
		_estrela(_estrelas, p, (4.0 + 5.0 * piscar) * r / 100.0, Color(ouro, 0.35 + 0.65 * piscar))
	# entrada: 10 estrelas girando e se abrindo
	if _brilho_t >= 0.0:
		var k := _brilho_t
		for i in 10:
			var a := TAU * i / 10.0 + k * TAU * 0.8
			var p := c + Vector2(cos(a), sin(a) * 0.85) * r * (0.55 + 0.45 * k)
			_estrela(_estrelas, p, 9.0 * r / 100.0 * (1.0 - k * 0.5), Color(ouro, 1.0 - k * 0.7))


static func _estrela(no: CanvasItem, p: Vector2, t: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var raio := t if i % 2 == 0 else t * 0.32
		var a := i * TAU / 8.0 - PI / 2
		pts.append(p + Vector2(cos(a), sin(a)) * raio)
	no.draw_colored_polygon(pts, cor)


func _preparar() -> void:
	Dados.garantir()
	if not Dados.especies.has(especie_id):
		return
	var e: Dictionary = Dados.especies[especie_id]
	_els = e.elementos
	estilo = String(e.get("anim", "anda"))
	cor_brilho = Color(Dados.elementos[_els[0]].cor).lightened(0.25)
	_semente = hash(especie_id)
	_cor = Color(Dados.elementos[_els[0]].cor)
	# variação de tom por espécie para não ficarem iguais
	_cor = _cor.from_hsv(fposmod(_cor.h + ((_semente % 7) - 3) * 0.012, 1.0), clampf(_cor.s * 0.95, 0.2, 1.0), clampf(_cor.v * 0.95, 0.3, 1.0))
	_cor2 = Color(Dados.elementos[_els[-1]].cor)
	_estagio = 0
	var caminho := "res://arte/criaturas/%s.png" % especie_id
	_sprite = load(caminho) if ResourceLoader.exists(caminho) else null
	var cam_f := "res://arte/criaturas/%s_femea.png" % especie_id
	if femea and ResourceLoader.exists(cam_f):
		_sprite = load(cam_f)
	sem_arte = _sprite == null
	_silhueta = false
	if sem_arte:
		var anterior := _forma_anterior(especie_id)
		var c2 := "res://arte/criaturas/%s.png" % anterior
		if anterior != "" and ResourceLoader.exists(c2):
			_sprite = load(c2)
			_silhueta = true
	_aplicar_giro()
	_atualizar_estrelas()
	var base := Progressao.especie_base(especie_id)
	var atual := base
	while atual != especie_id and Dados.especies[atual].has("evolucao"):
		atual = Dados.especies[atual].evolucao.para
		_estagio += 1
	queue_redraw()


## A espécie ainda não tem arte própria (usa o placeholder)?
static func falta_arte(id: String) -> bool:
	return not ResourceLoader.exists("res://arte/criaturas/%s.png" % id)


static func _forma_anterior(id: String) -> String:
	for k in Dados.especies:
		var ev = Dados.especies[k].get("evolucao")
		if ev is Dictionary and ev.para == id:
			return k
	return ""


func _draw() -> void:
	if _els.is_empty():
		return
	if cor_giro > 0.0:
		_aplicar_giro()  # o material da batalha pode ter sido posto depois
	if _sprite:
		_desenhar_sprite()
		if sem_arte:
			_interrogacao()
		return
	_desenhar_procedural()
	if sem_arte:
		_interrogacao()


## Placeholder: "?" grande no meio da criatura.
func _interrogacao() -> void:
	var fonte := ThemeDB.fallback_font
	var tam := int(minf(size.x, size.y) * 0.42)
	var txt := "?"
	var w := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos := Vector2((size.x - w) / 2, size.y * 0.62)
	draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, maxi(4, int(tam / 10)), Color(0, 0, 0, 0.85))
	draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("#ffd86b"))


func _desenhar_procedural() -> void:
	var s := minf(size.x, size.y) / 200.0 * escala_estagio()
	var bob := sin(_t * 2.2) * 4.0 if not caido else 0.0
	var respira := 1.0 + sin(_t * 2.2 + 0.6) * 0.02
	var c := Vector2(size.x / 2, size.y * 0.58 + bob)
	var corpo := _cor if not caido else Color(0.35, 0.35, 0.4)
	var claro := corpo.lightened(0.35)
	var escuro := corpo.darkened(0.35)
	var contorno := corpo.darkened(0.6)

	# sombra no chão
	_elipse(Vector2(size.x / 2, size.y * 0.9), Vector2(70, 14) * s * (1.0 - bob * 0.01), Color(0, 0, 0, 0.28))
	if _estagio > 0 and not caido:
		for i in 3:
			var pulso := 1.0 + sin(_t * 2.0 + i) * 0.04
			_elipse(c, Vector2(80 + i * 10, 74 + i * 10) * s * pulso, Color(_cor2.lightened(0.3), 0.07))

	var r := Vector2(62 + (_semente % 5 - 2) * 5, 54 + (int(_semente / 5) % 5 - 2) * 4) * s * respira
	# detalhes atrás do corpo
	for el in _els:
		_detalhe_atras(el, c, r, s, _cor2 if el == _els[-1] and _els.size() > 1 else corpo)

	# pés
	for lado in [-1, 1]:
		_elipse(c + Vector2(lado * 30, 44) * s, Vector2(17, 11) * s, escuro)
	# corpo
	_elipse(c, r, corpo)
	_elipse(c, r, contorno, 3.5 * s)
	if not costas:
		_elipse(c + Vector2(0, 14) * s, Vector2(38, 30) * s, claro)  # barriga
	else:
		_elipse(c + Vector2(0, -6) * s, Vector2(46, 34) * s, corpo.darkened(0.1))
	# cabeça (mesmo blob, orelhas por espécie)
	var orelha := 12 + (_semente % 3) * 5
	for lado in [-1, 1]:
		var base := c + Vector2(lado * 34, -36) * s
		var pts := PackedVector2Array([base + Vector2(-12 * lado, 6) * s, base + Vector2(lado * 6, -orelha * 1.6) * s, base + Vector2(14 * lado, 10) * s])
		draw_colored_polygon(pts, corpo)
		draw_polyline(pts, contorno, 2.5 * s, true)
	# detalhes na frente
	for el in _els:
		_detalhe_frente(el, c, r, s, _cor2 if el == _els[-1] and _els.size() > 1 else corpo)
	if _estagio >= 1:
		# marcas do elemento no corpo (listras)
		for lado in [-1, 1]:
			for i in _estagio + 1:
				var p0 := c + Vector2(lado * (r.x / s - 10 - i * 9), -4 + i * 10) * s
				draw_line(p0, p0 + Vector2(lado * 10, 6) * s, escuro, 4 * s)
	if _estagio >= 2:
		# coroa de chifres
		var cor_chifre := _cor2.lightened(0.45)
		for i in [-2, -1, 0, 1, 2]:
			var base := c + Vector2(i * 13, -r.y / s - 4 + absi(i) * 6) * s
			var alt := (30 - absi(i) * 7) * s
			var pts := PackedVector2Array([base + Vector2(-6, 6) * s, base + Vector2(0, -alt / s) * s, base + Vector2(6, 6) * s])
			draw_colored_polygon(pts, cor_chifre)
			draw_polyline(pts, contorno, 2.2 * s, true)
	if not costas:
		_rosto(c + Vector2(0, -12) * s, s)


func _rosto(c: Vector2, s: float) -> void:
	if caido:
		for lado in [-1, 1]:
			var o := c + Vector2(lado * 20, 0) * s
			draw_line(o + Vector2(-6, -6) * s, o + Vector2(6, 6) * s, Color("#2a2140"), 3 * s)
			draw_line(o + Vector2(-6, 6) * s, o + Vector2(6, -6) * s, Color("#2a2140"), 3 * s)
		return
	var piscar := fmod(_t + (_semente % 10) * 0.3, 4.0) < 0.12
	for lado in [-1, 1]:
		var o := c + Vector2(lado * 20, 0) * s
		if piscar:
			draw_line(o + Vector2(-8, 0) * s, o + Vector2(8, 0) * s, Color("#2a2140"), 3 * s)
		else:
			_elipse(o, Vector2(10, 12) * s, Color.WHITE)
			_elipse(o + Vector2(lado * 1.5, 2) * s, Vector2(6, 8) * s, Color("#2a2140"))
			_elipse(o + Vector2(lado * -1 + 2, -3) * s, Vector2(2.5, 2.5) * s, Color.WHITE)
			if _estagio >= 1:
				# sobrancelha: olhar determinado
				draw_line(o + Vector2(-10 * lado, -16 + _estagio) * s, o + Vector2(9 * lado, -10 - _estagio * 2) * s, Color("#2a2140"), (3 + _estagio) * s)
	# bochechas e boca
	for lado in [-1, 1]:
		_elipse(c + Vector2(lado * 34, 12) * s, Vector2(7, 4) * s, Color(1, 0.5, 0.5, 0.35))
	var boca := PackedVector2Array()
	for i in 9:
		var a := lerpf(0.2, PI - 0.2, i / 8.0)
		boca.append(c + Vector2(cos(a) * 7, 10 + sin(a) * 4) * s)
	draw_polyline(boca, Color("#2a2140"), 2.2 * s, true)


func _detalhe_atras(el: String, c: Vector2, r: Vector2, s: float, cor: Color) -> void:
	var t := _t
	match el:
		"fogo":  # cauda de chamas
			for i in 3:
				var p := c + Vector2(58 + i * 14, 10 - i * 18) * s
				var h := (26 + i * 6 + sin(t * 8 + i) * 4) * s
				_chama(p, h, Color("#ffcf4a"), Color("#ff6b35"))
		"agua":  # concha nas costas
			_elipse(c + Vector2(0, -18) * s, Vector2(58, 40) * s, Color("#2f7fd6"))
			for i in 4:
				draw_arc(c + Vector2(0, -18) * s, (14 + i * 11) * s, PI * 1.05, PI * 1.95, 16, Color("#bfe3ff", 0.6), 2 * s, true)
		"vento":  # asas
			for lado in [-1, 1]:
				var bat := sin(t * 6) * 10
				var raiz := c + Vector2(lado * 40, -10) * s
				var pts := PackedVector2Array([raiz, raiz + Vector2(lado * 80, -50 - bat) * s, raiz + Vector2(lado * 62, -8) * s, raiz + Vector2(lado * 70, 18 - bat * 0.5) * s, raiz + Vector2(lado * 20, 22) * s])
				draw_colored_polygon(pts, Color("#c9fff6", 0.9))
				draw_polyline(pts, Color("#3aa99a"), 2 * s, true)
		"neve":  # cristais nas costas
			for i in 5:
				var a := lerpf(-2.5, -0.65, i / 4.0)
				var base := c + Vector2(cos(a) * r.x * 0.8, sin(a) * r.y * 0.8)
				var ponta := base + Vector2(cos(a), sin(a)) * (26 + (i % 2) * 14) * s
				var lado := Vector2(-sin(a), cos(a)) * 7 * s
				var pts := PackedVector2Array([base - lado, ponta, base + lado])
				draw_colored_polygon(pts, Color("#e8f6ff"))
				draw_polyline(pts, Color("#7fb6e0"), 2 * s, true)


func _detalhe_frente(el: String, c: Vector2, r: Vector2, s: float, cor: Color) -> void:
	var t := _t
	match el:
		"fogo":
			_chama(c + Vector2(0, -r.y + 4 * s), (22 + sin(t * 9) * 3) * s, Color("#fff07a"), Color("#ff8a3d"))
		"floresta":  # galhada com folhas
			for lado in [-1, 1]:
				var b := c + Vector2(lado * 22, -r.y + 6 * s)
				var p1 := b + Vector2(lado * 10, -34) * s
				var p2 := p1 + Vector2(lado * 18, -16) * s
				var p3 := p1 + Vector2(-lado * 6, -22) * s
				for seg in [[b, p1], [p1, p2], [p1, p3]]:
					draw_line(seg[0], seg[1], Color("#7a5232"), 5 * s, true)
				for p in [p2, p3]:
					_elipse(p, Vector2(9, 6) * s, Color("#6bdc6b"))
		"pedra":  # chifre e placas
			var base := c + Vector2(0, -r.y + 2 * s)
			var pts := PackedVector2Array([base + Vector2(-12, 4) * s, base + Vector2(0, -36) * s, base + Vector2(12, 4) * s])
			draw_colored_polygon(pts, Color("#e7dccb"))
			draw_polyline(pts, Color("#6b5a48"), 2.5 * s, true)
			for i in 3:
				var p := c + Vector2((-30 + i * 30) * s, -r.y * 0.55)
				var q := PackedVector2Array([p + Vector2(-10, 6) * s, p + Vector2(-4, -8) * s, p + Vector2(8, -6) * s, p + Vector2(11, 6) * s])
				draw_colored_polygon(q, Color("#8c7462"))
		"pantano":  # bolhas e manchas
			for i in 3:
				var fase := fmod(t * 0.6 + i * 0.33, 1.0)
				var p := c + Vector2(-40 + i * 40, -r.y - fase * 60) * s
				draw_arc(p, (5 + i * 2) * s, 0, TAU, 16, Color("#d7f28a", 1.0 - fase), 2 * s, true)
			for i in 4:
				_elipse(c + Vector2(-30 + i * 20, 20 + (i % 2) * 10) * s, Vector2(6, 4) * s, Color("#5f6f22", 0.6))
		"agua":  # barbatana na cabeça
			var b := c + Vector2(0, -r.y + 4 * s)
			var pts := PackedVector2Array([b + Vector2(-14, 4) * s, b + Vector2(4, -26) * s, b + Vector2(16, 4) * s])
			draw_colored_polygon(pts, Color("#7cc6ff"))
		"vento":  # topete de penas
			for i in 3:
				var b := c + Vector2(-8 + i * 8, -r.y + 4 * s)
				draw_line(b, b + Vector2(-6 + i * 6, -24 - (i % 2) * 8) * s, Color("#e8fffb"), 5 * s, true)
		"neve":
			for lado in [-1, 1]:
				_elipse(c + Vector2(lado * 48, 4) * s, Vector2(14, 12) * s, Color("#f4fbff"))


func _chama(base: Vector2, altura: float, miolo: Color, borda: Color) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := lerpf(0, TAU, i / 16.0)
		var raio := altura * 0.42
		var y := sin(a) * raio
		var x := cos(a) * raio * 0.75
		if y < 0:
			y *= 2.1  # ponta da chama para cima
		pts.append(base + Vector2(x, y))
	draw_colored_polygon(pts, borda)
	var miolo_pts := PackedVector2Array()
	for p in pts:
		miolo_pts.append(base + (p - base) * 0.55 + Vector2(0, altura * 0.08))
	draw_colored_polygon(miolo_pts, miolo)


func _elipse(c: Vector2, r: Vector2, cor: Color, contorno := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	if contorno > 0.0:
		draw_polyline(pts, cor, contorno, true)
	else:
		draw_colored_polygon(pts, cor)


## Escala visual pelo estágio evolutivo: a forma final fica bem maior que a inicial.
func escala_estagio() -> float:
	return [0.68, 0.86, 1.04][clampi(_estagio, 0, 2)]


func tem_sprite() -> bool:
	return _sprite != null


func _desenhar_sprite() -> void:
	## Arte final viva (J1): o pé fica parado e o corpo respira esticando a partir da base; a parte de
	## cima balança mais que a de baixo (inclinação), como pelo e folhas ao vento. Por estilo:
	## voa sobe e desce e a sombra encolhe; nada ondula de lado; pesado respira lento e fundo;
	## inquieto treme de leve. Caído fica parado. Animações reduzidas: sem balanço.
	var lado := minf(size.x, size.y) * (0.62 + escala_estagio() * 0.36)
	var t := _t + _fase
	var vivo := not caido and animar
	var completas := Config.animacoes_completas()
	var resp_amp := 0.015
	var resp_vel := 2.4
	var balanco := 0.02
	var bal_vel := 1.3
	var dx := 0.0
	altura_voo = 0.0
	match estilo:
		"voa":
			resp_amp = 0.01
			balanco = 0.015
			altura_voo = (7.0 + 3.0 * sin(t * 0.7)) * (0.5 + 0.5 * sin(t * 2.0)) if vivo else 0.0
		"nada":
			bal_vel = 1.9
			balanco = 0.035
			dx = sin(t * 1.1) * 3.0
		"pesado":
			resp_amp = 0.025
			resp_vel = 1.7
			balanco = 0.01
		"inquieto":
			resp_vel = 3.6
			dx = (sin(t * 23.0) * 0.6 + sin(t * 37.0) * 0.4) * (1.0 if fmod(t, 2.3) < 0.5 else 0.25)
	altura_voo += elevar
	var respira := 1.0 + (sin(t * resp_vel) * resp_amp if vivo else 0.0)
	var inclina := (sin(t * bal_vel) * balanco if vivo and completas else 0.0)
	if not completas:
		dx = 0.0
	var w := lado * (2.0 - respira) * 0.5 + lado * 0.5  # quase não alarga: o volume vai para a altura
	var h := lado * respira
	var base := Vector2(size.x / 2 + dx, size.y * 0.94)
	# sombra de contato: encolhe e clareia quando a criatura sobe
	var k_sombra := 1.0 - clampf(altura_voo / 30.0, 0.0, 0.45)
	_elipse(Vector2(size.x / 2, size.y * 0.92), Vector2(lado * 0.32 * k_sombra, lado * 0.06 * k_sombra), Color(0, 0, 0, 0.3 * k_sombra))
	var mod := Color.WHITE if not caido else Color(0.45, 0.45, 0.5, 0.85)
	if _silhueta:
		mod = Color(0.1, 0.08, 0.16, 0.92)
	# pé na origem; x' = x + inclina * y (y negativo para cima: o topo se move mais)
	var eixo_x := Vector2(-1, 0) if costas else Vector2(1, 0)
	var t_base := Transform2D(eixo_x, Vector2(inclina, 1.0), base - Vector2(0, altura_voo))
	draw_set_transform_matrix(t_base * Transform2D(pose_giro, pose_esmaga, 0.0, pose_desloc))
	draw_texture_rect(_sprite, Rect2(Vector2(-w / 2, -h), Vector2(w, h)), false, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
