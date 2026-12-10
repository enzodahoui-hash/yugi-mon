#!/usr/bin/env python3
"""Gera docs/arte/mapa-reinos-chatgpt.md: pedidos prontos para o ChatGPT desenhar
prédios, casas, objetos, fundos de batalha e artes de cada reino, no formato que
ferramentas/processar_cenario.py transforma em peças do jogo."""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "docs", "arte", "mapa-reinos-chatgpt.md")

ESTILO_MAPA = """ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração de jogo 2D de fantasia, traço de anime/cartoon limpo.
- CÂMERA: vista de cima em 3/4, como RPG 2D clássico visto do alto: aparecem o telhado
  e a fachada da frente; as paredes laterais quase não aparecem. Sem ponto de fuga,
  sem perspectiva dramática, sem vista isométrica em losango, sem vista lateral.
- Contorno escuro grosso (#2B1D1A), uniforme em toda a construção.
- Cel shading chapado: cada cor com no máximo 2 tons de sombra. Sem textura
  realista, sem ruído, sem gradiente suave, sem brilho difuso.
- Luz vindo do alto à esquerda; sombras do lado direito de cada volume.
- Formas GRANDES e simples: a imagem será reduzida para pixel art de cerca de
  200 px de largura. Janelas, portas e telhas grandes e legíveis; nada de
  detalhes finos (fios, grades finas, letras, ornamentos minúsculos).
- FUNDO: verde chapado puro #00FF00 em toda a volta, sem chão, sem grama, sem
  caminho, sem sombra projetada no chão, sem céu, sem cenário.
- PROIBIDO: texto, letras, números, placas escritas, pessoas, criaturas,
  árvores ou objetos soltos em volta, construção cortada pela borda da imagem."""

ESTILO_BATALHA = """ESTILO (obrigatório):
- Pintura de fundo de jogo 2D de fantasia, traço de anime/cartoon limpo,
  cores vivas, cel shading com no máximo 3 tons por cor, contornos suaves.
- Formato 16:9 (paisagem). Nada de personagens, criaturas, pessoas, texto,
  interface, molduras ou marca-d'água.
- COMPOSIÇÃO FIXA (o jogo põe as criaturas por cima):
  - Linha do horizonte a cerca de 45% da altura (de cima para baixo).
  - Metade de baixo: chão PLANO e aberto, sem pedras grandes nem obstáculos.
  - Duas clareiras vazias e planas: uma à DIREITA, um pouco abaixo do horizonte
    (lugar do inimigo), e uma à ESQUERDA, perto da parte de baixo (lugar do
    jogador). Nada em cima delas.
  - Elementos altos (árvores, torres, montanhas) só no fundo e nas bordas.
  - A faixa de baixo (os últimos 22% da altura) fica coberta pela interface do
    jogo: não ponha nada importante ali, só chão.
- Luz vindo do alto à esquerda. Profundidade com o fundo mais claro e azulado."""

LAYOUT_PREDIO = """LAYOUT (imagem quadrada 1:1):
+--------------------------------------+
|  verde #00FF00                       |
|     +--------------------------+     |
|     |   TELHADO (visto de cima) |     |
|     |                          |     |
|     |   FACHADA DA FRENTE      |     |
|     |        [ porta ]         |     |
|     +-----------+--+-----------+     |
|  verde        base reta, plana       |
+--------------------------------------+
- Uma única construção, centralizada, ocupando cerca de 80% da largura.
- A base da construção é uma linha reta horizontal (ela fica alinhada à grade
  do mapa). A porta principal fica no centro da fachada, tocando a base.
- Margem verde de pelo menos 8% em todos os lados."""

LAYOUT_CASAS = """LAYOUT (imagem 3:1, paisagem):
+------------+------------+------------+
|   casa 1   |   casa 2   |   casa 3   |
|  (pequena) |  (média)   | (sobrado)  |
+------------+------------+------------+
- 3 casas lado a lado, uma por terço da imagem, separadas por verde.
- Todas com a base reta na MESMA altura e a porta no centro da fachada.
- Mesma escala entre elas (a porta tem o mesmo tamanho nas três)."""

LAYOUT_OBJETOS = """LAYOUT (imagem quadrada 1:1, grade 3x3):
+--------+--------+--------+
|   1    |   2    |   3    |
+--------+--------+--------+
|   4    |   5    |   6    |
+--------+--------+--------+
|   7    |   8    |   9    |
+--------+--------+--------+
- 9 objetos, um por quadro, centralizados, com verde entre eles.
- Todos na mesma escala (como se estivessem lado a lado no mesmo mapa).
- Cada objeto inteiro dentro do seu quadro, sem encostar nas bordas."""

# (id, nome, cidade, escola, clima e materiais, paleta, casas, objetos, batalha, conceito)
REINOS = [
    ("fogo", "Reino de Brasária", "Pira-Alta", "Escola da Chama Eterna",
     "cidade vulcânica em terraços de basalto escuro; telhados de telha vermelha e "
     "laranja; lanternas de brasa; rios de lava ao longe; detalhes em bronze",
     ["#2E2A2F basalto", "#5A3A32 pedra quente", "#B8452E telha", "#E87A2C laranja",
      "#F4C45A ouro de brasa", "#8C5A3C madeira", "#FFE3A3 luz"],
     ["casa pequena de basalto com telhado vermelho e chaminé fumegante",
      "casa média de pedra quente com varanda de bronze e lanterna de brasa",
      "sobrado de dois andares com telhado laranja em degraus"],
     ["braseiro de bronze aceso", "lanterna de brasa num poste", "pedra vulcânica",
      "fenda de lava pequena no chão (vista de cima)", "barril de carvão",
      "estátua pequena de salamandra", "bigorna", "arbusto seco avermelhado",
      "cristal de fogo laranja"],
     "planalto vulcânico ao entardecer, vulcão fumegante no fundo, rios de lava "
     "distantes, chão de rocha escura com rachaduras brilhantes nas bordas",
     "a cidade em terraços subindo a encosta do vulcão, com a escola no topo"),
    ("agua", "Reino de Maréolis", "Porto Celeste", "Academia das Marés",
     "cidade de canais e pontes, mármore branco, telhados turquesa em cúpula, "
     "detalhes de coral e conchas, velas de barco",
     ["#F2EEE6 mármore", "#2FA7B8 turquesa", "#1C5D8C azul fundo", "#7FD6E0 água clara",
      "#F08C7A coral", "#D9B26A areia dourada", "#3B3F5A sombra"],
     ["casa pequena de mármore com cúpula turquesa", "casa média sobre a água com píer",
      "sobrado com varanda de coral e telhado em cúpula"],
     ["poste com lanterna de concha", "barco a remo (visto de cima)", "pilha de redes e boias",
      "chafariz de concha", "coral rosa", "baú de tesouro molhado", "pilar de mármore",
      "vaso com alga", "âncora"],
     "praia de areia clara com mar turquesa calmo, arcos de mármore em ruínas no "
     "fundo, céu limpo, chão de areia plano",
     "a cidade de canais vista do alto do porto, com a academia numa ilha central"),
    ("floresta", "Reino de Silvânia", "Raizal", "Colégio do Carvalho Ancião",
     "vila entre árvores gigantes; casas de madeira com telhado de folhas e musgo, "
     "pontes de corda, cogumelos grandes, lanternas de vaga-lume",
     ["#3E6B3A folha escura", "#6FAE5F folha", "#A7D46F broto", "#7A5234 madeira",
      "#4A3426 tronco", "#E8D48A luz de vaga-lume", "#C9645A cogumelo"],
     ["casa pequena dentro de um tronco oco", "casa média de madeira com telhado de folhas",
      "sobrado na raiz de uma árvore gigante, com escada"],
     ["cogumelo gigante vermelho", "tronco caído com musgo", "toco de árvore",
      "lanterna de vaga-lume", "arbusto de frutas", "pedra com musgo", "flor gigante",
      "cerca de galhos", "colmeia"],
     "clareira de floresta mágica com árvores gigantes ao fundo, raios de luz, "
     "chão de grama baixa plano, flores pequenas nas bordas",
     "árvores colossais com casas e pontes, e o colégio dentro do maior carvalho"),
    ("neve", "Reino de Nevália", "Geada Alta", "Instituto da Aurora Gélida",
     "cidade de pedra cinza-azulada, telhados íngremes cobertos de neve, cristais "
     "de gelo azul, chaminés com fumaça, aurora no céu",
     ["#EEF4FA neve", "#C9D6E6 sombra de neve", "#7E93B0 pedra fria", "#4A5A78 pedra escura",
      "#6FD0F0 cristal", "#9E5A3A madeira", "#F2C66B janela acesa"],
     ["casa pequena de pedra com telhado nevado", "casa média com cristais de gelo no telhado",
      "sobrado com torre pontuda nevada"],
     ["boneco de neve", "pinheiro nevado", "cristal de gelo grande", "trenó",
      "lanterna de gelo", "pilha de lenha", "pedra coberta de neve", "poste com bandeira de pano azul",
      "fogueira"],
     "campo nevado aberto, montanhas geladas ao fundo, aurora verde e roxa no céu, "
     "chão de neve plano e liso",
     "cidade nevada no vale entre montanhas, com o instituto de torres de cristal"),
    ("pantano", "Reino de Brumávia", "Lodo-Fundo", "Escola das Brumas",
     "vila sobre palafitas, madeira escura, telhados de palha e junco, névoa baixa, "
     "lanternas verdes de vaga-lume, raízes de mangue",
     ["#2C3A2F sombra", "#4F5F35 musgo", "#6B7A45 lama", "#8A9A5A junco",
      "#5A4430 madeira escura", "#B6E36A brilho verde", "#7A6A9A flor roxa"],
     ["cabana pequena sobre palafitas", "casa média de madeira com telhado de junco",
      "sobrado sobre raízes de mangue com escada"],
     ["lanterna verde num poste torto", "barco de tronco", "vitória-régia grande",
      "toco com cogumelos", "caldeirão borbulhante", "touceira de junco",
      "ponte curta de tábuas (vista de cima)", "pedra com musgo", "flor roxa grande"],
     "pântano enevoado ao entardecer, árvores de mangue retorcidas ao fundo, "
     "chão plano de lama seca e musgo, poças pequenas só nas bordas",
     "vila de palafitas no meio do pântano, com a escola sobre uma raiz gigante"),
    ("vento", "Reino de Aerília", "Alto-Céu", "Academia dos Ventos Altos",
     "cidade em planaltos altos acima das nuvens; moinhos, velas de pano, pontes "
     "de corda, pedra clara, bandeirolas",
     ["#F3F0E6 pedra clara", "#BFD9F0 céu", "#5E8FC8 azul", "#8CC07A grama alta",
      "#E8E2C8 pano de vela", "#A07A50 madeira", "#F2B84B bandeira"],
     ["casa pequena de pedra clara com cata-vento", "casa média com moinho no telhado",
      "sobrado com velas de pano e torre de vigia"],
     ["moinho pequeno", "cata-vento", "pipa presa num poste", "bandeirola colorida",
      "balão pequeno amarrado", "pedra clara", "arbusto inclinado pelo vento",
      "sino de vento", "caixote com cordas"],
     "topo de planalto acima das nuvens, céu aberto, ilhas flutuantes ao fundo, "
     "chão de grama baixa plano",
     "planaltos ligados por pontes, com a academia de torres e velas no mais alto"),
    ("pedra", "Reino de Durmont", "Forja-Mãe", "Forja das Runas",
     "cidade escavada na montanha; pilares de pedra, portas maciças, runas "
     "douradas entalhadas, forjas e trilhos de minério",
     ["#6A5F58 pedra", "#8A7A68 pedra clara", "#3E3634 sombra", "#C9A24A ouro de runa",
      "#B86A3A forja", "#4F6A7A minério azul", "#E8D8B8 poeira"],
     ["casa pequena de pedra com porta redonda", "casa média escavada na rocha com runas",
      "sobrado de pedra com chaminé de forja"],
     ["carrinho de mina com minério", "pilar com runa dourada", "bigorna", "pilha de pedras",
      "cristal azul", "barril", "estátua de guardião de pedra pequena", "tocha de parede",
      "picareta fincada numa pedra"],
     "desfiladeiro de pedra com pilares e runas douradas ao fundo, chão de pedra "
     "plano e liso, poeira no ar",
     "a cidade esculpida na montanha, com a forja das runas no coração da rocha"),
]

REINO_INICIAL_EXTRA = [
    ("academia_arcana", "Academia Arcana (escola do reino inicial)", 14, 11,
     "um grande campus de magia: prédio principal de pedra clara com telhados azul "
     "e dourado, torre central alta com uma estrela dourada no topo, duas alas "
     "laterais mais baixas, vitrais azuis, escadaria larga na frente levando à porta "
     "principal dupla. Paleta: #E9E2D2 pedra, #3E5BA8 telhado azul, #F2C14E dourado, "
     "#7FB3E6 vitral, #8C6A4A madeira."),
    ("mina_entrada", "Entrada das Minas de Aço Negro", 8, 6,
     "entrada de mina escavada na rocha: boca escura com vigas de madeira, trilhos "
     "saindo pela frente, lanternas penduradas, rocha cinza com veios negros "
     "brilhantes (Aço Negro). Paleta: #5F5A62 rocha, #2A2730 aço negro, #9B7A50 madeira, "
     "#F2C66B lanterna."),
    ("templo_ruina", "Templo em ruínas (área de ruínas)", 8, 7,
     "templo antigo de pedra coberto de musgo, colunas quebradas, escadaria central, "
     "um altar com um cristal roxo apagado (pista do Ozne). Paleta: #A8A094 pedra "
     "gasta, #5E8A4A musgo, #7A5AA8 cristal, #4A4450 sombra."),
    ("torre_ozne", "Torre do Ozne (isolada, fora da cidade)", 5, 10,
     "torre estreita e alta de pedra escura com telhado pontudo violeta, janelas "
     "com luz roxa, uma lua crescente dourada no topo. Paleta: #3A3550 pedra, "
     "#5B3F8C telhado, #C9A6F2 luz, #F2C14E dourado."),
]


def bloco(t):
    return "```\n" + t.strip() + "\n```\n"


def pedido_predio(titulo, desc, w, h, id_, extra_estilo=""):
    px = f"{w * 16}x{h * 16} px no jogo ({w}x{h} tiles)"
    corpo = (f"Crie a arte de uma construção para um jogo 2D de fantasia: {titulo}.\n\n"
             f"DESCRIÇÃO: {desc}\n\n"
             f"TAMANHO NO MAPA: {px}. Proporção da construção (largura x altura vista): "
             f"aproximadamente {w}:{h}.\n\n{ESTILO_MAPA}\n\n{LAYOUT_PREDIO}\n{extra_estilo}")
    return (bloco(corpo) +
            f"\nArquivo: `{id_}.png` → `processar_cenario.py predio {id_}.png {id_} {w} {h}`\n")


def secao_reino(r):
    (id_, nome, cidade, escola, clima, paleta, casas, objetos, batalha, conceito) = r
    pal = ", ".join(paleta)
    out = [f"## {nome}  (elemento: {id_})\n",
           f"- **Capital:** {cidade} · **Escola:** {escola} (nomes provisórios)",
           f"- **Visual:** {clima}",
           f"- **Paleta:** {pal}\n"]
    out.append("### 1. Arte conceitual do reino (fazer primeiro)\n")
    out.append("Serve para fixar o visual. Vira a tela de chegada ao reino. Anexe esta imagem "
               "nos pedidos seguintes do mesmo reino.\n")
    out.append(bloco(
        f"Ilustração panorâmica 16:9 de um reino de fantasia para um jogo 2D: {nome}, "
        f"{conceito}.\nVisual: {clima}.\nPaleta principal: {pal}.\n"
        "Estilo: anime/cartoon limpo, cel shading com no máximo 3 tons por cor, "
        "contornos visíveis, cores vivas, sem realismo fotográfico.\n"
        "Sem texto, sem letras, sem logotipo, sem interface, sem personagens em destaque."))
    out.append(f"Arquivo: `{id_}_conceito.png` → `processar_cenario.py arte {id_}_conceito.png {id_}`\n")
    out.append("### 2. Escola do reino (prédio grande)\n")
    out.append(pedido_predio(
        escola,
        f"a escola de magia do reino, a maior construção da cidade, com torre central, "
        f"alas laterais e escadaria na frente. Materiais e clima: {clima}. Paleta: {pal}.",
        14, 11, f"escola_{id_}"))
    out.append("### 3. Folha de casas (3 casas)\n")
    out.append(bloco(
        "Crie 3 casas para um jogo 2D de fantasia, do mesmo bairro:\n"
        + "\n".join(f"{i + 1}) {c}" for i, c in enumerate(casas)) +
        f"\nMateriais e clima: {clima}. Paleta: {pal}.\n"
        "TAMANHO NO MAPA: cada casa ocupa 4x4 tiles (64x64 px).\n\n"
        f"{ESTILO_MAPA}\n\n{LAYOUT_CASAS}"))
    out.append(f"Arquivo: `casas_{id_}.png` → `processar_cenario.py casas casas_{id_}.png {id_}`\n")
    out.append("### 4. Folha de objetos (9 objetos)\n")
    out.append(bloco(
        "Crie 9 objetos de cenário para um jogo 2D de fantasia, na ordem:\n"
        + "\n".join(f"{i + 1}) {o}" for i, o in enumerate(objetos)) +
        f"\nMateriais e clima: {clima}. Paleta: {pal}.\n"
        "TAMANHO NO MAPA: cada objeto ocupa 1 tile (16x16 px); os altos (postes, "
        "estátuas, árvores) ocupam 1x2 tiles.\n\n"
        f"{ESTILO_MAPA}\n\n{LAYOUT_OBJETOS}"))
    out.append(f"Arquivo: `objetos_{id_}.png` → `processar_cenario.py objetos objetos_{id_}.png {id_}`\n")
    out.append("### 5. Fundo de batalha\n")
    out.append(bloco(
        f"Fundo de batalha para um jogo 2D de criaturas, reino de {id_}: {batalha}.\n"
        f"Paleta: {pal}.\n\n{ESTILO_BATALHA}"))
    out.append(f"Arquivo: `batalha_{id_}.png` → `processar_cenario.py batalha batalha_{id_}.png {id_}`\n")
    return "\n".join(out)


def main():
    p = []
    p.append("# Mapa e reinos: pedidos prontos para o ChatGPT\n")
    p.append("Mesma lógica dos personagens: cada bloco **funciona sozinho**. Copie e cole "
             "num chat novo. Todos trazem estilo, câmera, tamanho no mapa, layout e a lista "
             "do que é proibido.\n")
    p.append("## Como usar\n")
    p.append("1. **Um chat por reino.** Comece pela **arte conceitual** (item 1). Ela fixa as "
             "cores e os materiais.\n"
             "2. Nos itens 2 a 5 do mesmo reino, **anexe a arte conceitual** e diga: "
             "`Use esta imagem como referência de cores e materiais.`\n"
             "3. **Baixe a imagem** (passe o mouse e use o ícone de download, ou botão direito → "
             "Salvar imagem). Não tire print: a seleção e o aviso do ChatGPT estragam o recorte.\n"
             "4. Me mande com o **nome do arquivo** indicado. Eu rodo a ferramenta e coloco no jogo.\n")
    p.append("## Ordem recomendada\n")
    p.append("1. **Reino inicial:** Academia Arcana, Entrada das Minas, Templo em ruínas e "
             "Torre do Ozne (seção logo abaixo). Os professores já estão prontos e só falta a escola.\n"
             "2. **Fundos de batalha dos 7 reinos.** É a maior melhora visual por imagem: "
             "a batalha troca o cenário desenhado pelo código pela pintura.\n"
             "3. Depois, reino por reino, na ordem da campanha: conceito → escola → casas → objetos.\n")
    p.append("## O que vira no jogo\n")
    p.append("| Imagem | Vira no jogo |\n|---|---|\n"
             "| Arte conceitual | tela de chegada ao reino e referência de cor |\n"
             "| Escola e prédios | pixel art no mapa, no tamanho em tiles indicado (1 tile = 16 px) |\n"
             "| Casas | 3 casas de 4x4 tiles |\n"
             "| Objetos | 9 peças de 1x1 ou 1x2 tiles |\n"
             "| Fundo de batalha | pintura inteira atrás das criaturas, em 1280x720 |\n")
    p.append("**Chão (grama, areia, neve, pedra):** não peça ao ChatGPT. Ele não consegue "
             "fazer textura que se repete sem emenda. O chão continua gerado pelo código, "
             "com a paleta de cada reino.\n")
    p.append("## Correções prontas\n")
    p.append("| O que saiu errado | Responda no mesmo chat |\n|---|---|\n"
             "| Chão, grama ou caminho em volta | `Refaça idêntico, só a construção, com fundo verde chapado #00FF00 em volta: sem chão, sem grama, sem sombra.` |\n"
             "| Vista isométrica (losango) | `Refaça com a câmera de RPG 2D clássico: vista de cima em 3/4, base da construção reta e horizontal, fachada de frente.` |\n"
             "| Perspectiva dramática | `Refaça sem ponto de fuga: paredes verticais retas e paralelas, câmera alta olhando de frente.` |\n"
             "| Detalhes demais | `Refaça mais simples: formas grandes, janelas grandes, no máximo 2 tons de sombra, sem textura.` |\n"
             "| Texto ou placas escritas | `Refaça idêntico, sem nenhuma letra, número ou placa escrita.` |\n"
             "| Construção cortada | `Refaça menor, inteira, com margem verde em todos os lados.` |\n"
             "| Personagens no fundo de batalha | `Refaça o mesmo cenário vazio, sem nenhuma pessoa ou criatura.` |\n"
             "| Clareiras ocupadas na batalha | `Deixe vazias e planas a área da direita perto do horizonte e a área da esquerda embaixo.` |\n")
    p.append("## Checklist antes de me mandar\n")
    p.append("- [ ] Fundo verde chapado (prédios, casas e objetos)\n"
             "- [ ] Base reta e porta no centro da fachada\n"
             "- [ ] Nada cortado pela borda\n"
             "- [ ] Sem texto, pessoas ou criaturas\n"
             "- [ ] Cores parecidas com a paleta do reino\n"
             "- [ ] Baixada pelo botão de download, não print\n")
    p.append("---\n")
    p.append("## Reino inicial: peças que faltam\n")
    p.append("Estilo neutro de fantasia clássica (pedra clara, telhados azuis e dourado), "
             "igual à cidade que já existe.\n")
    for id_, titulo, w, h, desc in REINO_INICIAL_EXTRA:
        p.append(f"### {titulo}\n")
        p.append(pedido_predio(titulo, desc, w, h, id_))
    p.append("### Fundo de batalha do reino inicial\n")
    p.append(bloco(
        "Fundo de batalha para um jogo 2D de criaturas: campina verde nos arredores "
        "de uma cidade de magos, com as torres da academia bem pequenas ao fundo, "
        "colinas suaves, céu azul com nuvens.\n"
        "Paleta: #6FAE5F grama, #8CCF78 grama clara, #3E5BA8 telhados, #E9E2D2 pedra, #A8D4EE céu.\n\n"
        + ESTILO_BATALHA))
    p.append("Arquivo: `batalha_inicial.png` → `processar_cenario.py batalha batalha_inicial.png inicial`\n")
    p.append("### Mapa-múndi (os 7 reinos)\n")
    p.append(bloco(
        "Mapa ilustrado de um continente de fantasia visto de cima, estilo mapa de "
        "jogo pintado à mão (pergaminho colorido), com 7 reinos bem distintos ao redor "
        "de um vale central verde (o reino inicial, com uma academia de torres azuis):\n"
        "- norte: reino da neve (montanhas brancas e cristais)\n"
        "- nordeste: reino do vento (planaltos altos sobre nuvens)\n"
        "- leste: reino da água (litoral, ilhas e canais)\n"
        "- sudeste: reino do pântano (mangues e névoa)\n"
        "- sul: reino do fogo (vulcão e lava)\n"
        "- sudoeste: reino da pedra (cordilheira e minas)\n"
        "- oeste: reino da floresta (árvores gigantes)\n"
        "Formato 16:9. Estilo cartoon limpo, contornos visíveis, cores vivas.\n"
        "SEM texto, sem nomes escritos, sem rosa dos ventos com letras, sem legenda: "
        "os nomes serão colocados pelo jogo."))
    p.append("Arquivo: `mapa_mundi.png` → `processar_cenario.py arte mapa_mundi.png mundi`\n")
    p.append("---\n")
    for r in REINOS:
        p.append(secao_reino(r))
        p.append("---\n")
    with open(SAIDA, "w", encoding="utf-8") as f:
        f.write("\n".join(p))
    print("ok", SAIDA)


if __name__ == "__main__":
    main()
