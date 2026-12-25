"""Cadastra as lendárias, míticas e fantasmas novas com arte do Flow aprovada pelo dono (24/12 em diante). Só acrescenta ou atualiza estes ids.

Rode:  python ferramentas/cadastrar_lendarias_flow.py
       python ferramentas/gerar_golpes.py            (golpe exclusivo em golpes_expansao.py -> LENDARIOS_L5)
       python ferramentas/gerar_sons.py vozes <id>
Regra do projeto: a criatura só entra aqui DEPOIS de o dono aprovar o desenho.
Mítica nova: id também em marcar_miticas.py e em raids.json -> mitica.rodizio.
Soma dos atributos: 530, como as outras lendárias (o PM máximo sai da calibração de progressao.json).
"""
import io
import json
import os

DADOS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jogo", "data")

ESPECIES = {
    "araucarion": {
        "nome": "Araucarion", "elementos": ["neve", "floresta"], "raridade": "lendaria",
        "hp": 220, "atk": 104, "def": 121, "vel": 85,
        "golpes": ["sopro_gelido", "inverno_milenar"], "peso_kg": 390.0, "altura_m": 3.1, "sexo": "unico",
        "descricao": "Lendário: dormiu uma era do gelo inteira. As araucárias das costas nasceram enquanto isso.",
        "inspiracao": "preguiça-gigante", "nivel_minimo_jogador": 30, "anim": "pesado"},
    "monolux": {
        "nome": "Monolux", "elementos": ["pedra", "eletrico"], "raridade": "lendaria",
        "hp": 204, "atk": 110, "def": 130, "vel": 86,
        "golpes": ["feixe_quartzo", "codigo_primordial"], "peso_kg": 620.0, "altura_m": 2.8, "sexo": "unico",
        "descricao": "Lendário: três pedras negras que pensam juntas. As runas mudam quando ninguém está olhando.",
        "inspiracao": "monólito", "nivel_minimo_jogador": 30, "anim": "pesado"},
    "cantaira": {
        "nome": "Cantaíra", "elementos": ["floresta", "vento"], "raridade": "lendaria",
        "hp": 186, "atk": 108, "def": 98, "vel": 138,
        "golpes": ["feixe_esporos", "cancao_do_bosque"], "peso_kg": 12.0, "altura_m": 1.4, "sexo": "unico",
        "descricao": "Lendária: tem o corpo oco como uma flauta. O vento entra nela e sai música.",
        "inspiracao": "flauta de bambu", "nivel_minimo_jogador": 30, "anim": "voa"},
    "nortelume": {
        "nome": "Nortelume", "elementos": ["neve", "eletrico"], "raridade": "lendaria",
        "hp": 190, "atk": 118, "def": 96, "vel": 126,
        "golpes": ["sopro_gelido", "veu_da_aurora"], "peso_kg": 180.0, "altura_m": 2.6, "sexo": "unico",
        "descricao": "Lendário: onde ele corre, o céu fica colorido na noite seguinte.",
        "inspiracao": "aurora boreal", "nivel_minimo_jogador": 30, "anim": "anda"},
    "luamar": {
        "nome": "Luamar", "elementos": ["agua", "neutro"], "raridade": "mitica",
        "hp": 212, "atk": 112, "def": 112, "vel": 94,
        "golpes": ["jato_marinho", "mare_suspensa"], "peso_kg": 6.0, "altura_m": 0.9, "sexo": "unico",
        "descricao": "Mítica: a menor de todas. Ela segura a lua, e o mar inteiro obedece.",
        "inspiracao": "lua e maré", "nivel_minimo_jogador": 40, "na_natureza": False, "filhote": False, "anim": "voa"},
    "neveter": {
        "nome": "Nevéter", "elementos": ["neve"], "raridade": "mitica",
        "hp": 205, "atk": 112, "def": 128, "vel": 85,
        "golpes": ["sopro_gelido", "silencio_branco"], "peso_kg": 95.0, "altura_m": 3.0, "sexo": "unico",
        "descricao": "Mítica: quando ele abre os quatro braços, até o vento para de soprar.",
        "inspiracao": "floco de neve", "nivel_minimo_jogador": 40, "na_natureza": False, "filhote": False, "anim": "voa"},
    "cumulux": {
        "nome": "Cumulux", "elementos": ["eletrico", "vento"], "raridade": "mitica",
        "hp": 182, "atk": 126, "def": 92, "vel": 130,
        "golpes": ["arco_voltaico", "galope_da_tempestade"], "peso_kg": 40.0, "altura_m": 2.9, "sexo": "unico",
        "descricao": "Mítica: é a tempestade antes de virar chuva. Ele chega; só depois o trovão alcança.",
        "inspiracao": "nuvem de tempestade", "nivel_minimo_jogador": 40, "na_natureza": False, "filhote": False, "anim": "voa"},
    "zenitar": {
        "nome": "Zenitar", "elementos": ["fogo", "eletrico"], "raridade": "mitica",
        "hp": 186, "atk": 142, "def": 100, "vel": 102,
        "golpes": ["chama_viva", "meio_dia_eterno"], "peso_kg": 210.0, "altura_m": 2.2, "sexo": "unico",
        "descricao": "Mítica: segura uma estrela entre as mãos de rocha para ela não cair no mundo.",
        "inspiracao": "sol do meio-dia", "nivel_minimo_jogador": 40, "na_natureza": False, "filhote": False, "anim": "voa"},
    # --- 24/12, segunda leva: 4 lendárias e 3 famílias fantasma. Só se ganham nas sagas (data/sagas.json), por isso na_natureza = False
    "maelvolt": {
        "nome": "Maelvolt", "elementos": ["agua", "eletrico"], "raridade": "lendaria",
        "hp": 208, "atk": 116, "def": 104, "vel": 102,
        "golpes": ["jato_marinho", "tempestade_engolida"], "peso_kg": 860.0, "altura_m": 4.2, "sexo": "unico",
        "descricao": "Lendário: engoliu uma tempestade há mil anos. Ela ainda está chovendo lá dentro.",
        "inspiracao": "tempestade no mar", "nivel_minimo_jogador": 30, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "nada"},
    "lodestorm": {
        "nome": "Lodestorm", "elementos": ["metal", "eletrico"], "raridade": "lendaria",
        "hp": 206, "atk": 118, "def": 132, "vel": 74,
        "golpes": ["laser_runa", "polo_invertido"], "peso_kg": 940.0, "altura_m": 2.9, "sexo": "unico",
        "descricao": "Lendário: as placas dele nunca se encostam. É o ímã do peito que segura tudo junto.",
        "inspiracao": "ímã", "nivel_minimo_jogador": 30, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "pesado"},
    "cryember": {
        "nome": "Cryember", "elementos": ["fogo", "neve"], "raridade": "lendaria", "classe": "dragao",
        "hp": 184, "atk": 128, "def": 92, "vel": 126,
        "golpes": ["chama_viva", "duas_verdades"], "peso_kg": 240.0, "altura_m": 2.7, "sexo": "unico",
        "descricao": "Lendária: metade dela apaga o que a outra metade acende. Ninguém sabe qual vai ganhar.",
        "inspiracao": "gelo e lava", "nivel_minimo_jogador": 30, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "anda"},
    "quickmire": {
        "nome": "Quickmire", "elementos": ["pantano", "metal"], "raridade": "lendaria",
        "hp": 222, "atk": 112, "def": 112, "vel": 84,
        "golpes": ["lama_toxica", "mil_formas"], "peso_kg": 510.0, "altura_m": 2.4, "sexo": "unico",
        "descricao": "Lendário: já foi todas as criaturas do pântano. Ainda está escolhendo a próxima.",
        "inspiracao": "mercúrio", "nivel_minimo_jogador": 30, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "pesado"},
    "marrowpup": {
        "nome": "Marrowpup", "elementos": ["fantasma", "pedra"], "raridade": "rara", "classe": "dragao",
        "hp": 118, "atk": 88, "def": 92, "vel": 72,
        "golpes": ["toque_frio", "fogo_fatuo"], "evolucao": {"para": "marrowyrm", "nivel": 32, "pedra": "pedra", "fragmentos": 120},
        "peso_kg": 14.0, "altura_m": 0.6, "sexo": "unico",
        "descricao": "Filhote de dragão que não percebeu que já é só osso. Continua abanando o rabo.",
        "inspiracao": "fóssil", "nivel_minimo_jogador": 20, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "anda"},
    "marrowyrm": {
        "nome": "Marrowyrm", "elementos": ["fantasma", "pedra"], "raridade": "epica", "classe": "dragao",
        "hp": 156, "atk": 116, "def": 108, "vel": 85,
        "golpes": ["assombro", "cova_aberta"], "peso_kg": 380.0, "altura_m": 2.8, "sexo": "unico",
        "descricao": "Os ossos cresceram; a vontade de brincar também. Ele só esqueceu o próprio tamanho.",
        "inspiracao": "fóssil", "nivel_minimo_jogador": 20, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "pesado"},
    "tarling": {
        "nome": "Tarling", "elementos": ["fantasma", "pantano"], "raridade": "rara",
        "hp": 140, "atk": 84, "def": 90, "vel": 52,
        "golpes": ["toque_frio", "fogo_fatuo"], "evolucao": {"para": "tarror", "nivel": 32, "pedra": "pantano", "fragmentos": 120},
        "peso_kg": 22.0, "altura_m": 0.7, "sexo": "unico",
        "descricao": "Mora na poça mais funda. Quando some, a poça some junto.",
        "inspiracao": "piche", "nivel_minimo_jogador": 20, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "pesado"},
    "tarror": {
        "nome": "Tarror", "elementos": ["fantasma", "pantano"], "raridade": "epica",
        "hp": 184, "atk": 112, "def": 104, "vel": 65,
        "golpes": ["assombro", "abraco_do_fundo"], "peso_kg": 720.0, "altura_m": 3.2, "sexo": "unico",
        "descricao": "O pântano inteiro prende a respiração quando ele levanta.",
        "inspiracao": "piche", "nivel_minimo_jogador": 20, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "pesado"},
    "flickit": {
        "nome": "Flickit", "elementos": ["fantasma", "fogo"], "raridade": "rara",
        "hp": 104, "atk": 98, "def": 72, "vel": 96,
        "golpes": ["toque_frio", "fogo_fatuo"], "evolucao": {"para": "candlemourn", "nivel": 32, "pedra": "fogo", "fragmentos": 120},
        "peso_kg": 5.0, "altura_m": 0.5, "sexo": "unico",
        "descricao": "Uma vela esquecida que aprendeu a andar para não apagar sozinha.",
        "inspiracao": "vela", "nivel_minimo_jogador": 20, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "anda"},
    "candlemourn": {
        "nome": "Candlemourn", "elementos": ["fantasma", "fogo"], "raridade": "epica",
        "hp": 140, "atk": 126, "def": 90, "vel": 109,
        "golpes": ["assombro", "vigilia_das_velas"], "peso_kg": 160.0, "altura_m": 2.3, "sexo": "unico",
        "descricao": "Cada chama das costas é uma promessa que ele ainda guarda.",
        "inspiracao": "vela", "nivel_minimo_jogador": 20, "na_natureza": False, "so_saga": True, "filhote": False, "anim": "anda"},
    # --- 25/12: o dono mandou cadastrar quem tem aparência de dragão. Soltas: grama do nível 30, raids e (mais) no Ermo de Umbra
    "slumbrax": {
        "nome": "Slumbrax", "elementos": ["vento", "dragao"], "raridade": "lendaria", "classe": "dragao",
        "hp": 236, "atk": 108, "def": 116, "vel": 70,
        "golpes": ["corrente_ofuscante", "sono_dos_reinos"], "peso_kg": 740.0, "altura_m": 3.4, "sexo": "unico",
        "descricao": "Lendário: dorme desde antes dos reinos. O vento da tarde é ele virando de lado.",
        "inspiracao": "sono e céu noturno", "nivel_minimo_jogador": 30, "anim": "voa"},
    "lanthrall": {
        "nome": "Lanthrall", "elementos": ["fantasma", "fogo"], "raridade": "lendaria", "classe": "dragao",
        "hp": 188, "atk": 130, "def": 88, "vel": 124,
        "golpes": ["assombro", "chama_que_guia"], "peso_kg": 90.0, "altura_m": 2.6, "sexo": "unico",
        "descricao": "Lendário: a chama dele não esquenta. Ela mostra o caminho para quem já se foi.",
        "inspiracao": "lanterna", "nivel_minimo_jogador": 30, "anim": "anda"},
    "whisperveil": {
        "nome": "Whisperveil", "elementos": ["fantasma", "vento"], "raridade": "lendaria", "classe": "dragao",
        "hp": 180, "atk": 118, "def": 94, "vel": 138,
        "golpes": ["assombro", "eco_do_silencio"], "peso_kg": 8.0, "altura_m": 4.6, "sexo": "unico",
        "descricao": "Lendária: quem escuta o nome dela no escuro responde. É assim que ela aprende as vozes.",
        "inspiracao": "véu e sussurro", "nivel_minimo_jogador": 30, "anim": "voa"},
}
DIARIO = {
    "slumbrax": [
        "Ronca uma vez por estação. As pipas dos reinos sobem todas juntas.",
        "Por dentro das asas é sempre noite. Os pássaros perdidos dormem ali.",
        "Abriu um olho só, uma vez. Achou o mundo bonito e voltou a dormir."],
    "lanthrall": [
        "Anda na frente e para nas curvas, esperando quem vem atrás.",
        "A chama fica mais alta quando alguém está perdido por perto.",
        "Ele também não sabe onde a estrada acaba. Nunca contou isso a ninguém."],
    "whisperveil": [
        "Passa pela janela e a cortina leva um minuto para perceber.",
        "Guarda uma voz em cada fita da cauda. A sua já está lá.",
        "Só uma vez falou com a própria voz. Disse obrigada."],
    "maelvolt": [
        "Encoste o ouvido no peito dele: chove, troveja e, às vezes, para.",
        "Os marinheiros seguem a crista dele. Onde ela aponta, o temporal já passou.",
        "Ele só abriu a boca uma vez. O deserto ao norte era um mar."],
    "lodestorm": [
        "Bússola perto dele gira até desistir.",
        "O martelo da cauda não é arma. É a âncora que impede as placas de fugirem.",
        "Quando o ímã do peito dorme, ele vira um monte de sucata muito bem comportado."],
    "cryember": [
        "Dorme virando de lado a noite toda. Nenhum dos dois lados fica confortável.",
        "A pegada esquerda congela a poça. A direita ferve a mesma água.",
        "Dizem que as metades um dia fizeram um acordo. Ela não conta qual."],
    "quickmire": [
        "Toda manhã acorda com um número diferente de dedos. Conta antes de levantar.",
        "Copia o jeito de andar de quem gosta. O seu ele já aprendeu.",
        "Ninguém viu a primeira forma dele. Ele também não lembra."],
    "marrowpup": [
        "Enterra os próprios ossos e depois não acha.",
        "A chama da cauda apaga quando ele dorme. Por isso ele evita dormir.",
        "Ainda espera a mãe na mesma caverna. Agora espera com você."],
    "marrowyrm": [
        "Tenta sentar no colo, como antes. Quebrou três bancos.",
        "As asas não têm como voar. Ele voa assim mesmo, quando ninguém discute.",
        "Achou a mãe, enfim: um esqueleto enorme no fundo do vale. Deitou do lado e deixou a chama acesa."],
    "tarling": [
        "A bolinha na ponta da cabeça cai todo dia. Ele pega e põe de volta.",
        "Os cogumelos são amigos. Ele apresenta um por um.",
        "Engoliu uma lanterna para ter luz por dentro. Por isso os olhos."],
    "tarror": [
        "Anda devagar para não derrubar os cogumelos.",
        "Abre a boca e sai silêncio. É o silêncio que assusta.",
        "Tudo o que o pântano perdeu está guardado nele. Ele devolve, se pedirem com jeito."],
    "flickit": [
        "Não sopre perto. Ele leva para o lado pessoal.",
        "Deixa pingos de cera pelo caminho para achar a volta.",
        "Foi acesa para esperar alguém. Cansou de esperar e foi procurar."],
    "candlemourn": [
        "Quando uma vela das costas apaga, ele para tudo e acende de novo.",
        "Sabe o nome de cada chama. Se você perguntar, ele conta uma história por noite.",
        "Achou quem a acendeu. Tinha ficado velhinha, e ainda deixava a janela aberta."],
    "araucarion": [
        "Dá um passo por hora. Ninguém nunca conseguiu fazer ele se atrasar.",
        "As gralhas enterram pinhão nas costas dele. Ele finge que não percebe.",
        "Quando ele acorda de verdade, a neve de Nevália inteira escorrega dos telhados."],
    "monolux": [
        "Acende uma linha por noite. Ninguém sabe o que acontece quando a frase acabar.",
        "Fica parado cem anos e anda um passo. O mapa é que está errado, ele diz.",
        "Quem encosta a mão na pedra escuta um número. É sempre o mesmo, e sempre baixinho."],
    "cantaira": [
        "Cada furo do corpo é uma nota. Falta uma, e ela procura até hoje.",
        "Dança na ponta dos pés para não acordar as raízes.",
        "Se o bosque ficou em silêncio de repente, é porque ela parou para ouvir você."],
    "nortelume": [
        "O véu das costas esfria quando ele está triste. A aurora fica só azul.",
        "Não deixa pegadas na neve. Deixa um brilho verde que some de manhã.",
        "Correu uma vez de um polo ao outro. Chegou antes da noite."],
    "luamar": [
        "Abraça a lua mais forte quando tem gente com medo do escuro.",
        "Se ela boceja, a maré baixa uma hora mais cedo.",
        "Uma noite ela soltou. Os pescadores chamam aquela noite de a Longa."],
    "neveter": [
        "Duas mãos guardam o frio. As outras duas oferecem.",
        "Nunca nevou igual duas vezes. Ele confere floco por floco.",
        "Não fala. O silêncio dele é que tem peso."],
    "cumulux": [
        "Dorme de pé, no alto, e pinga.",
        "O redemoinho do peito gira para o outro lado quando ele gosta de alguém.",
        "Apostou corrida com um raio. O raio ainda reclama do resultado."],
    "zenitar": [
        "As mãos de rocha são enormes porque a estrela já foi maior.",
        "Medita de olhos fechados. Se abrir, é meio-dia no mundo inteiro.",
        "Nunca largou a estrela. Nem para se defender."],
}


def ler(n):
    return json.load(io.open(os.path.join(DADOS, n), encoding="utf-8"))


def gravar(n, d):
    p = os.path.join(DADOS, n)
    linha = io.open(p, encoding="utf-8").read().split("\n")[1]
    recuo = len(linha) - len(linha.lstrip(" \t"))
    with io.open(p, "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, ensure_ascii=False, indent="\t" if linha.startswith("\t") else recuo)
        f.write("\n")


def main():
    e = ler("especies.json")
    e["especies"].update(ESPECIES)
    gravar("especies.json", e)
    # o diário tem uma criatura por linha: troca ou acrescenta só a linha dela, sem reformatar o arquivo
    p = os.path.join(DADOS, "maestria.json")
    linhas = io.open(p, encoding="utf-8").read().split("\n")
    for k, v in DIARIO.items():
        i = next(n for n, x in enumerate(linhas) if x.strip().startswith('"nevoanter":'))
        margem = linhas[i][:len(linhas[i]) - len(linhas[i].lstrip())]
        linhas = [x for x in linhas if not x.strip().startswith('"%s":' % k)]
        i = next(n for n, x in enumerate(linhas) if x.strip().startswith('"nevoanter":'))
        linhas.insert(i, margem + '"%s": %s,' % (k, json.dumps(v, ensure_ascii=False)))
    io.open(p, "w", encoding="utf-8", newline="\n").write("\n".join(linhas))
    json.loads("\n".join(linhas))
    for k, v in ESPECIES.items():
        print("ok: %s, soma %d" % (v["nome"], v["hp"] + v["atk"] + v["def"] + v["vel"]))


if __name__ == "__main__":
    main()
