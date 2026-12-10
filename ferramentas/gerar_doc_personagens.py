#!/usr/bin/env python3
"""Gera docs/arte/personagens-chatgpt.md: pedidos de imagem para o ChatGPT, um bloco por personagem.

Cada pedido é autossuficiente (estilo + paleta + diagrama de layout com medidas + lista do que
é proibido), para o resultado sair no formato que ferramentas/processar_personagem.py espera.
Para mudar um personagem, edite os dados abaixo e rode:  python3 ferramentas/gerar_doc_personagens.py
"""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "docs", "arte", "personagens-chatgpt.md")

# ----------------------------------------------------------------- blocos comuns
ESTILO = """ESTILO (obrigatório, vale para a imagem inteira):
- Ilustração 2D de jogo, estilo anime limpo, cel shading chapado.
- Contorno escuro grosso e uniforme (cerca de 6 px numa imagem de 1024 px), na cor
  marrom-escuro #2B1D1A ou azul-escuro #1C1F3A, nunca preto puro.
- Cada cor tem no máximo 2 tons de sombra e 1 brilho, com bordas duras. Sem degradê,
  sem textura, sem pinceladas, sem brilho difuso, sem 3D, sem aparência de foto.
- Luz vindo do alto à esquerda, igual em todas as figuras.
- Câmera na altura do peito, vista reta (ortográfica): sem perspectiva, sem ângulo
  de cima ou de baixo, sem encurtamento.
- Olhos de anime simples: íris de 1 cor, pupila escura e 1 ponto de brilho branco.
- Mãos simples com 4 dedos e o polegar, sem detalhe de unhas.
- Use EXATAMENTE as cores hex da paleta; não invente cores novas para roupas e cabelo.
FUNDO: verde chapado puro #00FF00 na imagem inteira, sem chão, sem sombra no chão,
sem cenário, sem moldura. Nenhuma parte do personagem pode ser verde #00FF00."""

PROIBIDO = """PROIBIDO (se aparecer, a imagem não serve):
texto, letras, números, nomes, setas, legendas, assinatura ou marca d'água;
mais de um personagem diferente na imagem; armas, objetos, bichos ou acessórios que
não estejam na descrição; partículas, fumaça, magia solta, raios ou brilhos no ar;
pose dinâmica, pulo, corrida ou ação; cabelo ou roupa mudando entre as vistas;
partes cortadas pela borda (chapéu, mãos e pés sempre inteiros); dedos a mais;
realismo, rugas detalhadas, poros ou textura de tecido."""

CORRECOES = """| O que saiu errado | Responda no mesmo chat |
|---|---|
| Cenário, chão ou sombra | `Refaça idêntico, mas com fundo verde chapado #00FF00 em toda a imagem: sem chão, sem sombra e sem cenário.` |
| Texto ou legendas | `Refaça idêntico, sem nenhum texto, letra, número ou legenda.` |
| Cores diferentes da paleta | `Refaça usando exatamente as cores hex da paleta, sem trocar nenhuma.` |
| Vistas com roupa ou cabelo diferente | `As 3 vistas precisam ser a mesma pessoa com a mesma roupa: copie as roupas e o cabelo da vista de frente nas outras duas.` |
| Pés ou chapéu cortados | `Refaça diminuindo as figuras para que o chapéu e os pés fiquem inteiros, com margem verde em volta.` |
| Realista demais, com textura | `Refaça mais simples: cel shading chapado, contorno grosso, no máximo 2 tons de sombra por cor, sem textura.` |
| Pose de ação | `Refaça com postura neutra, em pé, braços relaxados ao lado do corpo.` |
| Grade torta no mapa | `Refaça com uma grade exata de 3x3 quadros iguais, uma figura centralizada por quadro, pés na mesma altura.` |
| Perfil virado para a direita | `Na linha 2 o personagem precisa olhar e andar para a ESQUERDA.` |"""

# altura da figura por idade (na folha de referência, em px de 1024) e no mapa (em px de um quadro de 341)
ALTURA = {"crianca": (620, 220), "adolescente": (760, 245), "adulto": (870, 270)}


def diagrama_ref(alt):
    topo = 950 - alt
    return f"""LAYOUT EXATO (imagem horizontal 1536x1024, 3 colunas invisíveis de 512 px):
 ┌───────────────┬───────────────┬───────────────┐
 │    DE FRENTE  │   PERFIL ←    │   DE COSTAS   │
 │   centro x=256│  centro x=768 │ centro x=1280 │
 └───────────────┴───────────────┴───────────────┘
(O desenho acima só mostra as posições: NÃO desenhe linhas, caixas, grade visível nem legendas na imagem.)
- O MESMO personagem 3 vezes, uma figura por coluna, sem se encostar.
- Topo do chapéu/cabeça em y≈{topo}; sola dos pés em y=950 nas 3 figuras
  (todas com a mesma altura de {alt} px). Margem verde de pelo menos 40 px em volta.
- Vista 2: perfil exato, nariz e pés apontando para a ESQUERDA da imagem.
- Vista 3: de costas, mostrando a parte de trás da roupa e do cabelo.
- Postura neutra, em pé, braços relaxados ao lado do corpo, pernas levemente afastadas."""


DIAGRAMA_RETRATOS = """LAYOUT EXATO (imagem quadrada 1024x1024, grade 2x2 de quadros de 512x512):
 ┌──────────────┬──────────────┐
 │ 1 (sup. esq.)│ 2 (sup. dir.)│
 ├──────────────┼──────────────┤
 │ 3 (inf. esq.)│ 4 (inf. dir.)│
 └──────────────┴──────────────┘
(O desenho acima só mostra as posições: NÃO desenhe linhas, caixas, grade visível nem legendas na imagem.)
- Em cada quadro: busto do peito para cima, rosto em 3/4 virado para a DIREITA.
- Centro do rosto no meio do quadro (x=256) e na altura y≈220 do quadro; o busto
  termina reto na base do quadro. Mesmo tamanho de cabeça nos 4 quadros.
- Entre os quadros, uma faixa verde #00FF00 de 24 px (as figuras não se encostam).
- Só a expressão muda; roupa, cabelo, chapéu e enquadramento são idênticos."""


def diagrama_mapa(alt):
    return f"""LAYOUT EXATO (imagem quadrada 1024x1024, grade 3x3 de quadros iguais de 341x341):
            COLUNA 1      COLUNA 2           COLUNA 3
 LINHA 1 │ frente parado│ frente passo pé E│ frente passo pé D │
 LINHA 2 │ perfil ← par.│ perfil ← passo   │ perfil ← passo    │
 LINHA 3 │ costas parado│ costas passo pé E│ costas passo pé D │
(O desenho acima só mostra as posições: NÃO desenhe linhas, caixas, grade visível nem legendas na imagem.)
- Versão CHIBI: cabeça grande, corpo pequeno, 2,5 cabeças de altura no total.
- Uma figura por quadro, centralizada na horizontal, com {alt} px de altura e a sola
  dos pés a 30 px da borda de baixo do quadro (mesma linha em todos os quadros).
- Linha 2: perfil olhando e andando para a ESQUERDA.
- Passo: uma perna à frente e o braço do lado oposto à frente, movimento curto.
  Parado: pés juntos, braços ao lado do corpo.
- As 9 figuras com o mesmo tamanho, a mesma roupa e as mesmas cores."""


def pedido(titulo_img, nome, dna, paleta, layout, extra=""):
    return f"""{titulo_img}
PERSONAGEM: {nome}.
APARÊNCIA: {dna}
PALETA (use só estas cores, mais tons de sombra delas): {paleta}.
{layout}{extra}
{ESTILO}
{PROIBIDO}"""


P = []


def bloco(titulo, id_, nome, dna, paleta, exps, idade="adulto", extra_ref=""):
    alt_ref, alt_mapa = ALTURA[idade]
    P.append(f"### {titulo}\nArquivos: `{id_}_referencia.png`, `{id_}_retratos.png`, `{id_}_mapa.png`\n")
    P.append("**1. Folha de referência** (faça primeiro, num chat novo):\n```\n"
             + pedido("FOLHA DE REFERÊNCIA DE PERSONAGEM (frente, perfil e costas).", nome, dna, paleta,
                      diagrama_ref(alt_ref), extra_ref) + "\n```\n")
    e = "\n".join(f"{i + 1}) {x}" for i, x in enumerate(exps))
    P.append("**2. Retratos** (no mesmo chat, ou num novo anexando a folha de referência):\n```\n"
             + pedido("RETRATOS DE EXPRESSÃO do mesmo personagem da folha de referência anexada.", nome, dna,
                      paleta, DIAGRAMA_RETRATOS, "\nEXPRESSÕES:\n" + e) + "\n```\n")
    P.append("**3. Sprites do mapa** (anexe a folha de referência):\n```\n"
             + pedido("SPRITES DE ANDAR NO MAPA do mesmo personagem da folha de referência anexada.", nome, dna,
                      paleta, diagrama_mapa(alt_mapa)) + "\n```\n")


# ----------------------------------------------------------------- dados
UNI = ("uniforme da Academia Arcana: túnica azul-marinho #23305E, camisa e gola brancas #F4F1E8, "
       "detalhes dourados #E8B84A, capa azul #3E5BB8 e emblema de estrela dourada de 7 pontas no peito")
PELE_CAB = "pele #F2C9A0, cabelo castanho-escuro #4A2E22, olhos âmbar #E09A2A"

FASES = [
    ("crianca", "Criança (10 anos, níveis 1 a 14)", "crianca",
     "proporção de criança (4 cabeças de altura), rosto redondo, olhos grandes. Veste o {uni}: túnica até o "
     "joelho, capa curta até a cintura, chapéu pontudo pequeno azul #3E5BB8 com faixa branca #F4F1E8, botas "
     "marrons #6B4A32, bolsinha de cartas de couro #8A5A3A na cintura e o CACHECOL VINHO #9E2B3A (marca "
     "registrada, aparece em todas as idades).",
     "pele #F2C9A0, cabelo #4A2E22, olhos #E09A2A, cachecol #9E2B3A, azul-marinho #23305E, branco #F4F1E8, "
     "dourado #E8B84A, azul #3E5BB8, botas #6B4A32, couro #8A5A3A"),
    ("adolescente", "Adolescente (15 anos, níveis 15 a 29)", "adolescente",
     "mais alto e esguio (5,5 cabeças de altura), rosto menos redondo. Mesmo {uni}, agora com faixa dourada "
     "#E8B84A no chapéu e na barra da capa, broche de estrela dourada, luvas sem dedos marrons #6B4A32, bolsa "
     "de cartas maior #8A5A3A e o CACHECOL VINHO #9E2B3A mais longo, com as pontas caindo nas costas.",
     "pele #F2C9A0, cabelo #4A2E22, olhos #E09A2A, cachecol #9E2B3A, azul-marinho #23305E, branco #F4F1E8, "
     "dourado #E8B84A, azul #3E5BB8, couro #6B4A32, bolsa #8A5A3A"),
    ("formado", "Jovem formado (20 anos, níveis 30 a 49)", "adulto",
     "altura adulta (7 cabeças), postura confiante. Manto longo azul-noite #1B2550, capa azul #3E5BB8 com "
     "forro dourado #E8B84A, chapéu pontudo largo azul-noite com faixa dourada, cinto com porta-cartas de "
     "couro #8A5A3A, botas altas marrons #6B4A32 e o CACHECOL VINHO #9E2B3A.",
     "pele #F2C9A0, cabelo #4A2E22, olhos #E09A2A, cachecol #9E2B3A, azul-noite #1B2550, azul #3E5BB8, "
     "dourado #E8B84A, botas #6B4A32, couro #8A5A3A"),
    ("mestre", "Adulto mestre (30 anos, nível 50+)", "adulto",
     "adulto (7,5 cabeças), postura de mestre, ombros largos. Manto roxo profundo #3F2468 com bordados de "
     "runas dourados #E8B84A, capa longa, ombreiras pequenas douradas, cajado de madeira #7A4E2E com um "
     "cristal laranja #FF7A3D na ponta (segurado na mão direita), chapéu pontudo largo roxo #3F2468 e o "
     "CACHECOL VINHO #9E2B3A já gasto nas pontas.",
     "pele #F2C9A0, cabelo #4A2E22, olhos #E09A2A, cachecol #9E2B3A, roxo #3F2468, dourado #E8B84A, "
     "madeira #7A4E2E, cristal #FF7A3D"),
]
GENEROS = [
    ("menino", "Protagonista menino",
     "menino, cabelo curto e bagunçado com UM TUFO ESPETADO no topo da cabeça (marca registrada)"),
    ("menina", "Protagonista menina",
     "menina, cabelo na altura dos ombros com uma TRANÇA FINA do lado esquerdo e UM TUFO ESPETADO no topo "
     "da cabeça (marca registrada)"),
]
EXP_PROT = ["neutro, olhar curioso", "feliz, sorriso aberto", "determinado, sobrancelhas firmes",
            "surpreso, olhos arregalados"]

NPCS = [
    ("Ozne (mentor e vilão secreto)", "ozne", "Ozne, mago idoso e alto, mentor misterioso", "adulto",
     "mago idoso e alto, barba branca longa até o peito, sobrancelhas grossas brancas, olhos azul-claros "
     "gentis com um brilho enigmático, manto violeta-escuro #4A2A7A com bordados de runas dourados #E8B84A, "
     "chapéu pontudo largo violeta com a ponta caída para trás, cajado de madeira #7A4E2E com cristal azul "
     "#7FD4FF na mão direita. DETALHE SECRETO: um pequeno broche dourado em forma de OLHO no peito do manto. "
     "Parece um avô sábio, mas o sorriso tem algo levemente inquietante.",
     "manto #4A2A7A, dourado #E8B84A, barba e cabelo #EDEDF2, pele #EAC3A0, cristal #7FD4FF, "
     "madeira #7A4E2E, olhos #8FCBEA",
     ["neutro, sorriso gentil", "explicando, mão erguida com o indicador para cima",
      "sério e misterioso, olhar de canto", "sorriso sombrio, olhos na sombra do chapéu"]),
    ("Diretora Ilvara (Academia Arcana)", "diretora_ilvara", "Diretora Ilvara, diretora da Academia Arcana",
     "adulto",
     "mulher idosa, alta e severa, cabelo branco preso num coque alto com dois grampos de cristal azul "
     "#7FD4FF, óculos de meia-lua dourados, manto azul-noite #1B2550 com gola alta dourada #E8B84A, estola "
     "longa listrada com as 7 cores dos elementos (laranja #FF7A3D, azul #4FB3FF, verde #5FBF5A, branco-gelo "
     "#D8EEF8, verde-musgo #6B7A45, turquesa #4FD8D0, marrom #8A6A4A), segura um livro grande de capa dourada.",
     "manto #1B2550, dourado #E8B84A, cabelo #F2F2F5, pele #E8C0A0, cristal #7FD4FF, olhos #4A5A7A e as 7 "
     "cores da estola",
     ["neutra, séria", "aprovação, leve sorriso", "brava, sobrancelhas franzidas", "preocupada"]),
    ("Darian (rival da turma)", "darian", "Darian, aluno rival do protagonista, 10 anos", "crianca",
     "menino de 10 anos (4 cabeças de altura), cabelo prateado liso #C9CED8 penteado para trás, olhos "
     "vermelhos #C8323C, queixo erguido, sorriso arrogante. Uniforme da Academia Arcana impecável: túnica "
     "azul-marinho #23305E, gola branca #F4F1E8, detalhes dourados #E8B84A, capa azul #3E5BB8 com FORRO "
     "VERMELHO #A3172C, luvas brancas, chapéu pontudo pequeno azul, botas pretas #2A2430.",
     "cabelo #C9CED8, olhos #C8323C, pele #F5D6BC, azul-marinho #23305E, branco #F4F1E8, dourado #E8B84A, "
     "azul #3E5BB8, vermelho #A3172C, botas #2A2430",
     ["neutro, braços cruzados", "sorriso arrogante", "irritado", "surpreso e contrariado"]),
    ("Lina (amiga)", "lina", "Lina, melhor amiga do protagonista, 10 anos", "crianca",
     "menina de 10 anos (4 cabeças de altura), cabelo laranja #E8763A preso em dois coques no alto da cabeça, "
     "sardas #D98A5A, olhos verdes #3F9A5A, muito animada. Uniforme da Academia Arcana (túnica azul-marinho "
     "#23305E, gola branca #F4F1E8, dourado #E8B84A, capa azul #3E5BB8) com as mangas dobradas, uma fita "
     "verde #3F9A5A no pulso, curativo bege no joelho e botas marrons #6B4A32. Sem chapéu.",
     "cabelo #E8763A, olhos #3F9A5A, pele #F6D2B0, sardas #D98A5A, azul-marinho #23305E, branco #F4F1E8, "
     "dourado #E8B84A, azul #3E5BB8, botas #6B4A32",
     ["neutra, sorriso", "muito feliz, olhos fechados de alegria", "corajosa, punho erguido", "assustada"]),
    ("Tobi (amigo)", "tobi", "Tobi, amigo do protagonista, 10 anos", "crianca",
     "menino de 10 anos (4 cabeças de altura), robusto e gentil, pele morena #A8724E, cabelo preto crespo "
     "curto #2A1E1A, olhos castanhos #5A3A22, óculos redondos grandes de aro dourado #E8B84A, bochechas "
     "cheias. Uniforme da Academia Arcana (túnica azul-marinho #23305E, gola branca #F4F1E8, capa azul "
     "#3E5BB8) um pouco apertado, abraçando um livro grande de capa verde #4F8A4A, botas marrons #6B4A32.",
     "pele #A8724E, cabelo #2A1E1A, olhos #5A3A22, óculos #E8B84A, azul-marinho #23305E, branco #F4F1E8, "
     "azul #3E5BB8, livro #4F8A4A, botas #6B4A32",
     ["neutro, tímido", "feliz, sorriso largo", "pensativo, empurrando os óculos", "com medo, abraçando o livro"]),
    ("Ordem do Eclipse: soldado", "eclipse_soldado", "soldado da Ordem do Eclipse, mago renegado", "adulto",
     "mago renegado de manto negro #1A1420 com capuz, faixa e detalhes vermelho-sangue #A3172C, máscara de "
     "metal escuro #4A4A55 cobrindo o rosto inteiro com um ECLIPSE gravado na testa (círculo negro sobre "
     "círculo dourado #E8B84A), luvas negras e runas vermelhas #FF3B4E desenhadas nas costas das mãos.",
     "manto #1A1420, vermelho #A3172C, metal #4A4A55, runas #FF3B4E, dourado #E8B84A",
     ["neutro ameaçador", "atacando, mão para a frente com runa vermelha acesa", "rindo por trás da máscara",
      "derrotado, máscara rachada"]),
    ("Ordem do Eclipse: Comandante Vesper", "comandante_vesper",
     "Comandante Vesper, comandante da Ordem do Eclipse", "adulto",
     "comandante alto, armadura leve negra #1A1420 e vermelha #A3172C sob um manto longo com a barra "
     "rasgada, ombreiras com o símbolo do eclipse dourado #E8B84A, máscara de metal #4A4A55 cobrindo só a "
     "metade de cima do rosto, olhos vermelhos #FF3B4E, cabelo negro longo e liso #15101A, cajado negro com "
     "uma lua negra na ponta na mão direita.",
     "armadura #1A1420, vermelho #A3172C, metal #4A4A55, olhos #FF3B4E, cabelo #15101A, dourado #E8B84A, "
     "pele #D9B49A",
     ["neutro ameaçador", "rindo", "furioso", "ferido, ajoelhado"]),
]

PROFS = [  # elemento, nome, aparência completa, paleta completa
    ("fogo", "Prof. Brann",
     "homem forte de meia-idade, pele #D9A27A, barba ruiva curta e cabelo ruivo #B5462A, olhos castanhos "
     "#6A3A1E, avental de couro de ferreiro #6B4A32 sobre o manto laranja #FF7A3D, braçadeiras de couro",
     "manto #FF7A3D, cabelo #B5462A, pele #D9A27A, couro #6B4A32, olhos #6A3A1E, dourado #E8B84A"),
    ("agua", "Profa. Maré",
     "mulher calma, pele #E9C6A6, cabelo azul longo e ondulado #2F6FB8 com duas conchas brancas presas, "
     "olhos azul-claros #7FD4FF, manto azul #4FB3FF com barra branca #F4F1E8 em ondas",
     "manto #4FB3FF, cabelo #2F6FB8, pele #E9C6A6, olhos #7FD4FF, branco #F4F1E8, dourado #E8B84A"),
    ("floresta", "Prof. Silvo",
     "homem idoso e magro, pele #C99A72, barba grisalha #B8B8A8 com duas folhas verdes presas, olhos verdes "
     "#3F7A3A, manto verde #5FBF5A, chapéu de palha #D9B86A de aba larga",
     "manto #5FBF5A, barba #B8B8A8, pele #C99A72, palha #D9B86A, olhos #3F7A3A, dourado #E8B84A"),
    ("neve", "Profa. Hela",
     "mulher jovem e séria, pele #F1D8C8, cabelo branco curto e reto #F2F6FA, olhos azul-gelo #8FCBEA, "
     "manto branco-gelo #D8EEF8 com gola de pele cinza-clara #C2CCD6",
     "manto #D8EEF8, cabelo #F2F6FA, pele #F1D8C8, olhos #8FCBEA, gola #C2CCD6, dourado #E8B84A"),
    ("pantano", "Prof. Lodo",
     "homem baixinho e engraçado, barriga redonda, pele #B98A62, bigode castanho #5A3E28, olhos castanhos "
     "#4A3220, chapéu largo em forma de folha de vitória-régia verde #4F8A3A, manto verde-musgo #6B7A45, "
     "botas de borracha #3E4A2A",
     "manto #6B7A45, chapéu #4F8A3A, pele #B98A62, bigode #5A3E28, botas #3E4A2A, dourado #E8B84A"),
    ("vento", "Profa. Brisa",
     "mulher ágil, pele #E0B892, cabelo turquesa #2FB8B0 preso num rabo de cavalo alto, olhos turquesa "
     "#4FD8D0, manto curto turquesa #4FD8D0 até o joelho, óculos de aviadora de aro marrom #6B4A32 na testa",
     "manto #4FD8D0, cabelo #2FB8B0, pele #E0B892, óculos #6B4A32, olhos #4FD8D0, dourado #E8B84A"),
    ("pedra", "Prof. Dorn",
     "homem enorme e calado, careca, pele #A87A58, barba curta preta #2A1E1A, olhos castanhos #4A3220, manto "
     "marrom #8A6A4A sem mangas, braços musculosos cobertos de tatuagens de runas cinza #5A5A62",
     "manto #8A6A4A, pele #A87A58, barba #2A1E1A, runas #5A5A62, olhos #4A3220, dourado #E8B84A"),
]

# ----------------------------------------------------------------- documento
doc = [f"""# Personagens: pedidos prontos para o ChatGPT

Cada pedido abaixo **funciona sozinho**: copie o bloco inteiro e cole num chat novo.
Ele já traz o estilo, a paleta em hex, um **desenho do layout com as medidas** e a
**lista do que é proibido**, para o ChatGPT não inventar coisas.

## Como usar (passo a passo)
1. Abra um **chat novo** no ChatGPT para cada personagem.
2. Cole o pedido **1. Folha de referência**. Confira com a checklist do fim da página.
   Se errou algo, use as **correções prontas** abaixo (no mesmo chat).
3. Quando a folha estiver boa, peça no mesmo chat o **2. Retratos** e o **3. Sprites
   do mapa**. Se abrir outro chat, **anexe a folha de referência**.
4. Baixe as imagens e me mande com o nome do arquivo indicado em cada personagem.

**Protagonista:** gere primeiro a fase **Criança** do menino e da menina e escolha um.
Depois faça as outras fases **anexando a folha da fase anterior** (o pedido já diz
"mesma pessoa, mais velha").

## Por que o fundo é verde #00FF00?
Os personagens têm partes brancas (barba, gola, olhos). Com fundo branco, a remoção
apaga essas partes. O verde puro não existe em ninguém, então o recorte sai perfeito,
inclusive entre braços e pernas.

## Correções prontas
{CORRECOES}

## O que vira no jogo
| Imagem | Vira no jogo |
|---|---|
| Folha de referência | frente, perfil e costas recortados, para menus, ficha e cenas |
| Retratos 2x2 | 4 retratos separados para as caixas de diálogo |
| Sprites 3x3 | pixel art de andar no mapa (quadros de 24x36, 4 direções; a direita é o espelho da esquerda) |

O protagonista **troca de arte sozinho** quando chega aos níveis 15, 30 e 50.
No mapa, a criança aparece menor e o adulto maior, como no anime.

---

# Protagonista
Ele é órfão e usa um **cachecol vinho** em todas as idades (presente do orfanato),
e tem um **tufo espetado** no cabelo. Esses dois detalhes mantêm a mesma pessoa
reconhecível dos 10 aos 30 anos.
"""]

for gid, gtit, gdesc in GENEROS:
    for fid, ftit, idade, fdesc, pal in FASES:
        P.clear()
        dna = f"{gdesc}; {PELE_CAB}. {fdesc.format(uni=UNI)}"
        extra = "" if fid == "crianca" else (
            "\nCONTINUIDADE: é A MESMA PESSOA da folha anexada (fase anterior), só que mais velha: mesmo rosto, "
            "mesmos olhos âmbar, mesmo tufo no cabelo e mesmo cachecol vinho.")
        bloco(f"{gtit}: {ftit}", f"protagonista_{gid}_{fid}", f"{gtit.lower()}, {ftit.lower()}", dna, pal,
              EXP_PROT, idade, extra)
        doc.extend(P)

doc.append("\n---\n\n# Personagens principais\n")
for tit, id_, nome, idade, dna, pal, exps in NPCS:
    P.clear()
    bloco(tit, id_, nome, dna, pal, exps, idade)
    doc.extend(P)

doc.append("\n---\n\n# Professores da Academia Arcana (um por elemento)\n")
for el, nome, desc, pal in PROFS:
    P.clear()
    bloco(f"{nome} ({el})", f"prof_{el}", f"{nome}, professor(a) do elemento {el} da Academia Arcana",
          f"{desc}; emblema de estrela dourada de 7 pontas da Academia Arcana no peito. Adulto, 7 cabeças de altura.",
          pal, ["neutro", "explicando, apontando para cima", "orgulhoso, sorriso", "bravo"], "adulto")
    doc.extend(P)

doc.append("""
---

## Checklist antes de me mandar
- [ ] Fundo **verde puro** na imagem inteira, sem chão, sombra, cenário ou texto
- [ ] Tamanho certo: 1536x1024 na referência, 1024x1024 nos retratos e no mapa
- [ ] Referência: 3 figuras do mesmo tamanho (frente, perfil olhando para a esquerda, costas), pés na mesma linha
- [ ] Nada cortado pela borda (chapéu, mãos e pés inteiros)
- [ ] Mesmas cores da paleta em todas as imagens do personagem
- [ ] Retratos: 4 quadros com o mesmo enquadramento, só a expressão muda
- [ ] Mapa: 3 linhas (frente, perfil esquerdo, costas) x 3 colunas (parado, passo, passo)
- [ ] Protagonista: tufo no cabelo e cachecol vinho em todas as fases
""")

with open(SAIDA, "w", encoding="utf-8") as f:
    f.write("\n".join(doc))
print("personagens:", sum(1 for d in doc if d.startswith("### ")), "->", os.path.relpath(SAIDA, RAIZ))
