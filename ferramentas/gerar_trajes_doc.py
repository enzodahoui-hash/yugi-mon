#!/usr/bin/env python3
"""Pedidos de arte dos TRAJES do protagonista (14/12): 5 básicos do menu de criação e 22 da loja
Ateliê Arcano (mago, armaduras e fantasias de bicho). Cada traje tem 1 folha de sprites do mapa por
gênero, no mesmo formato da folha do protagonista (3x3 quadros), para trocar só a roupa.

Gera docs/arte/trajes.html. Rodar: python ferramentas/gerar_trajes_doc.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_pedidos_gemini as g  # noqa: E402
import gerar_doc_personagens as dp  # noqa: E402

BASE = {"menino": "menino de 15 anos, cabelo castanho-escuro #4A2E22 curto e bagunçado com UM TUFO ESPETADO no "
                  "topo da cabeça, olhos âmbar #E09A2A, pele #F2C9A0",
        "menina": "menina de 15 anos, cabelo castanho-escuro #4A2E22 na altura dos ombros com uma TRANÇA FINA do lado "
                  "esquerdo e UM TUFO ESPETADO no topo da cabeça, olhos âmbar #E09A2A, pele #F2C9A0"}

# id, nome, preço (Aço Negro; 0 = do menu de criação), roupa, paleta
TRAJES = {
    "basicos": ("Básicos (menu de criação, grátis)", "#8FA3B8", [
        ("aprendiz", "Uniforme de Aprendiz", 0, "o uniforme padrão da Academia (o mesmo de hoje), com o cachecol vinho #9E2B3A",
         "azul-marinho #23305E, branco #F4F1E8, dourado #E8B84A, azul #3E5BB8, vinho #9E2B3A"),
        ("viajante", "Roupa de Viajante", 0, "túnica de linho bege, colete de couro marrom, calça escura, botas de cano curto, "
         "bolsa a tiracolo e o cachecol vinho", "bege #D9C39A, couro #7A4E2E, calça #3A3A4A, vinho #9E2B3A"),
        ("capuz", "Capuz de Estudante", 0, "capa curta com capuz verde-musgo, camisa branca, calça marrom, botinhas, "
         "um livro preso no cinto", "verde-musgo #4E6B3A, branco #F4F1E8, marrom #6B4A32"),
        ("explorador", "Explorador", 0, "camisa de manga dobrada cor areia, bermuda cargo com bolsos, chapéu de abas "
         "largas, mochila pequena, botas de trilha", "areia #CDB07A, oliva #6E7A3A, marrom #6B4A32, chapéu #A0784A"),
        ("campones", "Roupa do Vilarejo", 0, "camisa simples azul-clara, suspensórios, calça marrom com remendo no joelho, "
         "lenço vermelho no pescoço", "azul-claro #8FB3D9, marrom #7A5A3A, vermelho #B8323A"),
    ]),
    "mago": ("Trajes de mago (loja)", "#7B4FD1", [
        ("manto_estelar", "Manto Estelar", 15000, "manto azul-noite longo coberto de pequenas estrelas douradas, chapéu "
         "pontudo com uma lua crescente, capa até o chão", "azul-noite #1B2550, dourado #E8B84A, branco #F4F1E8"),
        ("manto_runas", "Manto das Runas Vivas", 60000, "manto preto com runas que brilham em azul-ciano nas mangas e na "
         "barra, ombreiras de prata, capuz pontudo", "preto #1E1E2A, ciano #3FD6E8, prata #C8CCD8"),
        ("arquimago", "Traje do Arquimago", 150000, "robe branco e dourado em camadas, gola alta, faixa larga com um "
         "grande cristal no peito, chapéu enorme com aba dobrada", "branco #F4F1E8, dourado #E8B84A, cristal #7FB3FF"),
        ("sete_elementos", "Robe dos Sete Elementos", 400000, "robe dividido em faixas com as cores dos 7 elementos, sete "
         "pequenos cristais flutuando ao redor dos ombros desenhados como losangos simples, capa de arco-íris suave",
         "vermelho #E0533A, azul #3A8FE0, verde #4CAF50, marrom #A0522D, céu #9FD3F0, branco-gelo #DDEFFF, oliva #6B8E23"),
        ("eclipse", "Manto do Eclipse (recompensa de raid)", -1, "manto preto e roxo com um sol negro bordado nas costas, "
         "ombreiras pontudas, máscara de meia-lua prateada, capa rasgada nas pontas", "preto #14121C, roxo #5B2C83, prata #C8CCD8"),
        ("druida", "Traje do Druida", 45000, "manto de folhas e casca de árvore, chifres de galho no capuz, faixa de flores, "
         "pés descalços com tornozeleiras de cipó", "verde #3E7A3A, casca #6B4A32, flores #E58FB0"),
    ]),
    "armaduras": ("Armaduras (loja)", "#9AA4B0", [
        ("couro_patrulha", "Armadura de Couro do Patrulheiro", 12000, "peitoral de couro com rebites, ombreira de um lado "
         "só, braçadeiras, capa curta verde, cinto com bolsinhas", "couro #7A4E2E, verde #3E6B3A, rebites #C8CCD8"),
        ("cota_malha", "Cota de Malha", 30000, "cota de malha prateada sobre túnica azul, cinturão largo, elmo aberto "
         "redondo, botas de ferro", "prata #B8BEC8, azul #3E5BB8, couro #6B4A32"),
        ("aco_negro", "Armadura de Aço Negro", 120000, "armadura completa preta-azulada feita do minério do jogo, placas "
         "com bordas douradas, elmo com crista, capa vermelha", "aço negro #22283A, dourado #E8B84A, vermelho #B8323A"),
        ("dragao", "Armadura do Dragão", 300000, "armadura vermelha com escamas, elmo em forma de cabeça de dragão, "
         "ombreiras como asas dobradas, cauda de placas atrás", "vermelho #B8323A, ouro #E8B84A, escuro #3A1E22"),
        ("automato", "Armadura do Autômato", 200000, "armadura de latão com engrenagens à mostra, um núcleo de runa azul "
         "no peito, óculos de proteção no elmo, mochila com chaminé pequena", "latão #C89B4A, cobre #B8743A, azul #3FA9E8"),
        ("celeste", "Armadura Celeste (lendária)", 500000, "armadura branca e azul-clara com asas de luz nas costas "
         "desenhadas como 2 formas simples, auréola fina dourada, capa branca longa",
         "branco #F4F1E8, azul-claro #9FD3F0, dourado #E8B84A"),
    ]),
    "bichos": ("Fantasias de bicho (loja)", "#E89A3A", [
        ("fantasia_capivara", "Fantasia de Capivara", 4000, "macacão de pelúcia de capivara marrom com capuz de cabeça de "
         "capivara (orelhinhas e focinho), barriga clara, uma laranja de pelúcia em cima do capuz",
         "marrom #8A6A4A, bege #D9C39A, laranja #F08A2A"),
        ("fantasia_onca", "Fantasia de Onça", 7500, "macacão de pelúcia amarelo com pintas pretas, capuz com orelhas "
         "redondas, rabo comprido", "amarelo #E8B84A, pintas #2B1D1A, branco #F4F1E8"),
        ("fantasia_tucano", "Fantasia de Tucano", 6000, "macacão preto de pelúcia com peito branco, capuz com um bico "
         "enorme laranja e amarelo, asinhas nas mangas", "preto #22222A, branco #F4F1E8, laranja #F08A2A, amarelo #F2D03A"),
        ("fantasia_pinguim", "Fantasia de Pinguim", 5000, "macacão de pinguim preto e branco, capuz com bico amarelo, "
         "pés de pato amarelos, gravata-borboleta", "preto #22222A, branco #F4F1E8, amarelo #F2D03A"),
        ("fantasia_sapo", "Fantasia de Sapo", 4500, "macacão verde de sapo com olhos grandes no capuz, barriga amarela, "
         "luvas de dedos redondos", "verde #5FAF4A, amarelo #E8D07A, olhos #F4F1E8"),
        ("fantasia_preguica", "Fantasia de Preguiça", 5000, "macacão cinza-bege de preguiça com máscara de olhos no "
         "capuz, garras compridas de pano nas luvas, cara sonolenta no capuz", "bege #B8A88A, marrom #6B4A32, creme #E8DCC0"),
        ("fantasia_tubarao", "Fantasia de Tubarão", 10000, "macacão azul-acinzentado de tubarão, o capuz é a boca aberta "
         "com dentes de pano e o rosto aparece no meio, barbatana nas costas", "azul #6A8AA8, branco #F4F1E8, vermelho #C04A4A"),
        ("fantasia_brasalim", "Fantasia de Brasalim (o inicial de Fogo)", 18000, "macacão de raposinha laranja com "
         "peito creme, capuz com orelhas e uma chama de pano na ponta do rabo", "laranja #F08A2A, creme #F4E2C0, chama #FFC23A"),
        ("fantasia_dragao", "Fantasia de Dragãozinho", 25000, "macacão de dragão roxo com asinhas nas costas, chifres "
         "macios no capuz e rabo de pontas", "roxo #6A4AB8, lilás #B89AE8, amarelo #F2D03A"),
    ]),
    "festa": ("Trajes de festa (prêmios)", "#8FD8FF", [
        ("inverno_estrelado", "Inverno Estrelado", -1, "casaco azul-noite com barra de pele branca, gorro de lã azul com "
         "uma estrela dourada no lugar do pompom, cachecol vermelho", "azul #324CAB, branco #FBFEFF, dourado #FFD24A"),
        ("ventania", "Ventania", -1, "capa curta com capuz amarelo de ipê, camisa clara e calça azul de céu", "amarelo #F2B632, azul #3577B5, creme #F4F1E8"),
        ("campeao_torneio", "Campeão do Torneio", -1, "armadura dourada polida com saiote e pano cor de vinho, elmo dourado aberto "
         "no rosto, cinto de couro", "dourado #DC9F34, dourado claro #FFD35C, vinho #A42C4A"),
    ]),
}

# trajes que não se compram: de onde vêm (sem isto, preço -1 = recompensa de raid)
ORIGEM = {"inverno_estrelado": "Prêmio da Festa do Inverno Estrelado: 10 estrelas acesas na árvore.",
          "ventania": "Prêmio da Festa das Pipas: 8 pipas no mastro.",
          "campeao_torneio": "Troca-se por 60 Medalhas do Torneio da Escola, na Semana dos Reinos [Q]."}

COMO_USAR = [
    "Use o ChatGPT (ou o Gemini) e ANEXE a folha de referência do protagonista adolescente do mesmo gênero, para manter o rosto e o cabelo.",
    "Cada traje tem 2 pedidos: menino e menina. Formato quadrado 1024x1024, fundo verde #00FF00.",
    "A folha é a do mapa (3x3 quadros: frente, perfil para a esquerda e costas). O jogo aplica o tom de pele escolhido por cima.",
    "Mande as imagens aqui no chat: eu converto com o mesmo comando dos sprites do protagonista.",
    "Se sair errado, use as respostas de correção do guia de personagens (docs/arte/personagens-chatgpt.md).",
]


def montar():
    secoes = []
    for cat, (titulo, cor, lista) in TRAJES.items():
        itens = []
        for id_, nome, preco, roupa, paleta in lista:
            p = ("grátis, no menu de criação" if preco == 0 else "só como recompensa de raid" if preco < 0
                 else f"{preco:,} Aço Negro na loja Ateliê Arcano".replace(",", "."))
            for gen in ("menino", "menina"):
                dna = BASE[gen] + ". VESTE: " + roupa + ". Mesmo rosto e cabelo da folha anexada; só a roupa muda."
                itens.append({"id": f"traje_{id_}_{gen}", "titulo": f"{nome} ({gen})", "nota": f"Preço: {p}.",
                              "arquivo": f"traje_{id_}_{gen}.png",
                              "comando": f"misticos personagem mapa-auto imagem.png traje_{id_}_{gen}",
                              "prompt": dp.pedido("SPRITES DE ANDAR NO MAPA do personagem da folha de referência "
                                                  "anexada, com uma ROUPA NOVA.", f"protagonista {gen}", dna,
                                                  "pele #F2C9A0, cabelo #4A2E22, olhos #E09A2A, " + paleta,
                                                  dp.diagrama_mapa(dp.ALTURA["adolescente"][1]))})
        secoes.append((cat, titulo, f"{len(lista)} trajes, {len(itens)} pedidos", cor, itens))
    return secoes


def main():
    g.COMO_USAR[:] = COMO_USAR
    secoes = montar()
    html = g.gerar_html(secoes)
    html = (html.replace("Novas espécies e personagens: pedidos para o Flow e o Gemini", "Trajes do protagonista: pedidos")
                .replace("Novas espécies e personagens para o Flow e o Gemini", "Trajes do protagonista: básicos e loja")
                .replace("pedidos-gemini-feitos", "pedidos-trajes-feitos"))
    open(os.path.join(g.SAIDA, "trajes.html"), "w", encoding="utf-8").write(html)
    # catálogo para o jogo (jogo/data/trajes.json): nome, categoria e preço em Aço Negro
    # (0 = grátis no menu de criação; -1 = só recompensa de raid)
    cat = {"_comentario": "GERADO por ferramentas/gerar_trajes_doc.py. preco em Aço Negro: 0 = grátis na criação, "
           "-1 = recompensa de raid. A arte fica em arte/mapa/traje_<id>_<menino|menina>.png; sem arte: 'Em breve'.",
           "categorias": {k: v[0] for k, v in TRAJES.items()}, "trajes": {}}
    for cat_id, (_nome, _cor, lista) in TRAJES.items():
        for id_, nome, preco, _roupa, _paleta in lista:
            cat["trajes"][id_] = {"nome": nome, "categoria": cat_id, "preco": preco}
            if id_ in ORIGEM:
                cat["trajes"][id_]["origem"] = ORIGEM[id_]
    # trajes do Circuito dos Magos: tingidos do Campeão do Torneio por gerar_circuito.py (sem pedido de arte)
    for id_, nome in (("cristal", "Armadura de Cristal"), ("estrela", "Armadura da Estrela"), ("eclipse", "Armadura do Eclipse")):
        cat["trajes"]["circuito_" + id_] = {"nome": nome, "categoria": "festa", "preco": -1,
                                            "origem": "Vem ao chegar à divisão %s no Circuito dos Magos." % id_.capitalize()}
    # marcos do mago: tingidos do Dragão e da Celeste por gerar_torre_sem_fim.py (níveis em torre_sem_fim.json)
    for id_, nome, nivel in (("marco_abissal", "Armadura do Dragão Abissal", 65), ("marco_noite", "Armadura da Noite Celeste", 75)):
        cat["trajes"][id_] = {"nome": nome, "categoria": "festa", "preco": -1, "origem": "Vem ao chegar ao nível %d de mago." % nivel}
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    open(os.path.join(raiz, "jogo", "data", "trajes.json"), "w", encoding="utf-8", newline="\n").write(
        json.dumps(cat, ensure_ascii=False, indent=1) + "\n")
    print(sum(len(s[4]) for s in secoes), "pedidos")


if __name__ == "__main__":
    main()
