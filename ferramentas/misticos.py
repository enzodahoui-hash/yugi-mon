#!/usr/bin/env python3
"""Linha de comando única do projeto Místicos (Windows cmd, PowerShell, Linux e macOS).

No Windows use o atalho da raiz:  misticos <comando>
Em qualquer sistema:             python ferramentas/misticos.py <comando>

Comandos do jogo (Godot)
  verificar              confere Python, Pillow e Godot
  jogar                  abre o jogo
  criador                abre o jogo no modo criador (F1): nível, XP, doces e frutas à vontade, num jogo separado
  editor                 abre o projeto no editor do Godot
  importar               reimporta as artes novas (rode depois de adicionar PNGs)
  testes [nome ...]      roda os testes sem janela (padrão: todos)
  prints [nome ...]      roda os testes com janela e salva os prints em jogo/prints/
  exportar               gera o executável do Windows em builds/ (precisa dos export templates)
  web                    exporta a versão do navegador em builds/web

Geradores (mapas, pixel art e documentos)
  mapas                  regera o Reino de Ozne, a casa e as 7 capitais, e reimporta
  pixelart               regera a pixel art original, o chão dos 7 reinos e as texturas de efeito, e reimporta
  docs                   regera os pedidos de arte (ChatGPT e Google Flow) e a página HTML
  sons                   gera os efeitos sonoros e o grito de cada espécie em jogo/audio/ (sons efeitos | sons vozes <ids>)
  musicas                compõe as músicas em jogo/audio/musica/ (musicas <nome> refaz só uma; precisa de numpy e ffmpeg)

Ferramentas de arte (os argumentos vão direto para a ferramenta; use -h para ver o uso)
  cenario ...            processar_cenario.py   (prédios, casas, objetos, fundos de batalha, artes)
  personagem ...         processar_personagem.py (folha de referência, retratos, sprites do mapa)
  sprite ...             preparar_sprite.py     (criatura com fundo branco)
  folha ...              separar_folha.py       (várias criaturas numa folha)
  itens ...              recortar_itens.py      (folha de ícones)
  moldura ...            preparar_moldura.py    (moldura da carta)

Onde ele procura o Godot (4.8): variável GODOT, depois o PATH (godot, godot4,
Godot_v4*), depois a pasta "godot" do projeto, a Área de Trabalho e Downloads.
"""
import glob
import os
import shutil
import signal
import subprocess
import sys
import threading
import time

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
JOGO = os.path.join(RAIZ, "jogo")
FERR = os.path.join(RAIZ, "ferramentas")
WINDOWS = os.name == "nt"

# ordem: rápidos primeiro
TESTES = ["teste_sistemas", "teste_save", "teste_batalha", "teste_alfa", "teste_invasao", "teste_baus_mundo", "teste_pocoes", "teste_menu_jogo", "teste_cerco", "teste_armadura", "teste_premio_raro", "teste_aura_mago", "teste_asas", "teste_proximo_passo", "teste_recordes", "teste_rivais", "teste_placar_ordens", "teste_enigma", "teste_torre_sem_fim", "teste_estrategica", "teste_reinos", "teste_mundo", "teste_tela",
          "teste_tela_criatura", "teste_economia", "teste_meta_semana", "teste_circuito", "teste_duelos", "teste_choque", "teste_choque_magos", "teste_duelo_pvp", "teste_bolsa", "teste_andarilhos", "teste_miticas", "teste_raids_lendarias", "teste_telas_cabem", "teste_desafio", "teste_menu", "teste_efeitos", "teste_especies", "teste_cintilantes", "teste_golpes_expansao", "teste_duplas", "teste_aprendizes", "teste_raids", "teste_captura", "teste_caidas", "teste_ermo", "teste_final", "teste_animacao", "teste_interiores", "teste_totens", "teste_expedicao", "teste_rastreio", "teste_casa", "teste_espiritos", "teste_criador", "teste_fusao", "teste_talentos", "teste_oficina", "teste_desbloqueios", "teste_vigilia", "teste_simbolos", "teste_fruta_captura", "teste_ovos", "teste_veterano", "teste_baus", "teste_lar", "teste_rotina", "teste_som", "teste_conquistas", "teste_tesouros", "teste_evolucao", "teste_festa", "teste_oficios", "teste_semana", "teste_moveis_vivos", "teste_decoracao", "teste_toque", "teste_cidade", "teste_creche", "teste_academia", "teste_salas", "teste_apresentacao", "teste_guilda", "teste_falas", "teste_cronica", "teste_sagas", "teste_combate", "teste_ataque_automatico", "teste_ginasios", "teste_mercado", "teste_treino_raid", "teste_desafio_mes", "teste_maestria", "teste_voltar", "teste_passos", "teste_montarias", "teste_mochila", "teste_primeiros_minutos"]
GALERIAS = ["galeria", "galeria_cartas", "galeria_evolucoes"]
FERRAMENTAS = {
    "cenario": "processar_cenario.py", "personagem": "processar_personagem.py", "sprite": "preparar_sprite.py",
    "folha": "separar_folha.py", "itens": "recortar_itens.py", "moldura": "preparar_moldura.py",
    "ui": "preparar_ui.py",
}

try:
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
except (AttributeError, ValueError):
    pass


def cor(txt, c):
    if not sys.stdout.isatty():
        return txt
    if WINDOWS:
        os.system("")  # liga as cores ANSI no cmd
    return "\033[%sm%s\033[0m" % ({"ok": "92", "erro": "91", "aviso": "93", "info": "96"}[c], txt)


def achar_godot():
    candidatos = []
    if os.environ.get("GODOT"):
        candidatos.append(os.environ["GODOT"])
    nomes = ["godot", "godot4", "Godot", "godot.exe", "Godot_v4.8-stable_win64_console.exe",
             "Godot_v4.8-stable_win64.exe"]
    for n in nomes:
        p = shutil.which(n)
        if p:
            candidatos.append(p)
    # pasta "godot" do projeto (em qualquer nível) e, por conveniência, Área de Trabalho e Downloads
    casa = os.path.expanduser("~")
    lugares = [os.path.join(RAIZ, "godot")]
    for p in ("Desktop", "Área de Trabalho", "OneDrive/Desktop", "OneDrive/Área de Trabalho", "Downloads"):
        lugares.append(os.path.join(casa, p))
    for i, pasta in enumerate(lugares):
        fundo = ["", "*", "*/*"] if i == 0 else ["", "*"]
        for nivel in fundo:
            base = os.path.join(pasta, nivel) if nivel else pasta
            # no Windows o "_console.exe" mostra a saída no cmd; preferimos ele
            candidatos += sorted(glob.glob(os.path.join(base, "Godot_v4*console*.exe")))
            candidatos += sorted(glob.glob(os.path.join(base, "Godot_v4*.exe")))
            if i == 0:
                candidatos += sorted(glob.glob(os.path.join(base, "*.exe")))
                candidatos += sorted(glob.glob(os.path.join(base, "Godot*"))) + sorted(glob.glob(os.path.join(base, "godot*")))
    for c in candidatos:
        if c and os.path.isfile(c):
            return c
    return None


def godot_ou_sair():
    g = achar_godot()
    if not g:
        print(cor("Godot não encontrado.", "erro"))
        print("Baixe o Godot 4.8 (versão padrão, não a .NET) em https://godotengine.org/download")
        print("e faça UMA destas coisas:")
        print("  1) descompacte na pasta \"godot\" do projeto, na Área de Trabalho ou em Downloads, ou")
        print("  2) defina a variável:  setx GODOT \"C:\\caminho\\Godot_v4.8-stable_win64_console.exe\"")
        sys.exit(1)
    return g


def rodar(cmd, cwd=RAIZ, tempo=None, capturar=False):
    try:
        r = subprocess.run(cmd, cwd=cwd, timeout=tempo, capture_output=capturar,
                           text=True, encoding="utf-8", errors="replace")
        return r
    except subprocess.TimeoutExpired as e:
        return subprocess.CompletedProcess(cmd, 124, e.stdout or "", e.stderr or "")


def python_ferramenta(nome, args):
    return rodar([sys.executable, os.path.join(FERR, nome)] + list(args)).returncode


# ---------------------------------------------------------------- comandos
def cmd_verificar(_):
    ok = True
    print("Python %s" % sys.version.split()[0], cor("ok", "ok") if sys.version_info >= (3, 9) else cor("precisa 3.9+", "erro"))
    try:
        import PIL
        print("Pillow %s %s" % (PIL.__version__, cor("ok", "ok")))
    except ImportError:
        ok = False
        print(cor("Pillow não instalado:", "erro"), "rode  python -m pip install -r ferramentas/requirements.txt")
    g = achar_godot()
    if g:
        v = rodar([g, "--version"], capturar=True, tempo=60)
        versao = (v.stdout or "").strip().splitlines()[-1] if v.stdout else "?"
        bom = versao.startswith("4.") and versao.split(".")[1].isdigit() and int(versao.split(".")[1]) >= 8
        print("Godot %s em %s %s" % (versao, g, cor("ok", "ok") if bom else cor("(o projeto usa 4.8 ou mais novo)", "aviso")))
    else:
        ok = False
        print(cor("Godot não encontrado", "erro"), "(veja: misticos jogar)")
    return 0 if ok else 1


def _falta_importar():
    """Há arte, fonte ou som novo (ou trocado) desde a última importação? Então o jogo abriria sem ele."""
    marca = os.path.join(JOGO, ".godot", "uid_cache.bin")
    if not os.path.exists(marca):
        return True
    ultima = os.path.getmtime(marca)
    for pasta in ("arte", "fontes", "audio", "scripts"):
        for d, _, fs in os.walk(os.path.join(JOGO, pasta)):
            for f in fs:
                c = os.path.join(d, f)
                if f.lower().endswith((".png", ".ttf", ".ogg", ".wav", ".mp3")):
                    if not os.path.exists(c + ".import") or os.path.getmtime(c) > ultima:
                        return True
                elif f.endswith(".gd") and os.path.getmtime(c) > ultima:
                    return True
    return False


def cmd_criador(_):
    return cmd_jogar(_, ["--", "--criador"])


def cmd_jogar(_, extras=()):
    if _falta_importar():
        print("Há novidades desde a última vez: preparando o jogo…")
        cmd_importar([])
        marca = os.path.join(JOGO, ".godot", "uid_cache.bin")
        if os.path.exists(marca):
            os.utime(marca)
    return rodar([godot_ou_sair(), "--path", JOGO, *extras]).returncode


def cmd_editor(_):
    return rodar([godot_ou_sair(), "-e", "--path", JOGO]).returncode


def cmd_importar(_):
    g = godot_ou_sair()
    print("Importando artes no Godot…")
    r = rodar([g, "--headless", "--path", JOGO, "--import"], capturar=True, tempo=900)
    erros = [l for l in (r.stdout + r.stderr).splitlines() if "ERROR" in l and "import" in l.lower()]
    for l in erros[:10]:
        print(cor(l, "erro"))
    print(cor("Importação concluída.", "ok") if not erros else cor("Importação com erros.", "erro"))
    return 1 if erros else 0


def _rodar_teste(cmd, limite=600, graca=10):
    """Roda um teste e devolve (código, saída). Um assert que falha dentro de uma função com await deixa o
    Godot aberto para sempre: depois do primeiro erro de script, o teste tem `graca` segundos para terminar."""
    p = subprocess.Popen(cmd, cwd=RAIZ, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                         text=True, encoding="utf-8", errors="replace", start_new_session=not WINDOWS)
    linhas, erro = [], []

    def ler():
        for l in p.stdout:
            linhas.append(l)
            if "SCRIPT ERROR" in l and not erro:
                erro.append(time.time())

    leitor = threading.Thread(target=ler, daemon=True)
    leitor.start()
    t0, parado = time.time(), False
    while p.poll() is None:
        time.sleep(0.1)
        if time.time() - t0 > limite or (erro and time.time() - erro[0] > graca):
            parado = True
            if WINDOWS:  # o _console.exe abre outro processo: encerra os dois
                subprocess.run(["taskkill", "/F", "/T", "/PID", str(p.pid)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            else:
                os.killpg(p.pid, signal.SIGKILL)
            p.wait()
    leitor.join(5)
    return (124 if parado and not erro else p.returncode), "".join(linhas)


def _rodar_testes(nomes, com_janela):
    g = godot_ou_sair()
    falhas = 0
    for n in nomes:
        n = n.replace(".gd", "")
        if not os.path.exists(os.path.join(JOGO, "tests", n + ".gd")):
            print(cor("não existe: tests/%s.gd" % n, "erro"))
            falhas += 1
            continue
        cmd = [g, "--path", JOGO, "--script", "res://tests/%s.gd" % n]
        if not com_janela:
            cmd.insert(1, "--headless")
        elif not WINDOWS and not os.environ.get("DISPLAY") and shutil.which("xvfb-run"):
            cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24"] + cmd + ["--rendering-driver", "opengl3"]
        t0 = time.time()
        codigo, saida = _rodar_teste(cmd)
        passou = codigo == 0 and any(l.strip().endswith("OK") for l in saida.splitlines()) \
            and "SCRIPT ERROR" not in saida and "Parse Error" not in saida
        print("%-22s %s  (%.0fs)" % (n, cor("OK", "ok") if passou else cor("FALHOU", "erro"), time.time() - t0))
        if not passou:
            falhas += 1
            linhas = [l for l in saida.splitlines() if l.strip()]
            importantes = [l for l in linhas if any(k in l for k in ("ERROR", "Assert", "at:", "FALHA", "TRAVOU"))]
            nossas = [l for l in linhas if "FALH" in l]  # o que o próprio teste disse vem primeiro
            for l in nossas[:14] or (importantes or linhas)[-14:]:
                print("    " + l)
            if codigo == 124:
                print(cor("    (passou do tempo limite de 10 minutos)", "aviso"))
    print(cor("Tudo certo." if not falhas else "%d com problema." % falhas, "ok" if not falhas else "erro"))
    return 1 if falhas else 0


def cmd_testes(args):
    return _rodar_testes(args or TESTES, False)


def cmd_prints(args):
    r = _rodar_testes(args or TESTES + GALERIAS, True)
    print("Prints em", os.path.join(JOGO, "prints"))
    return r


def cmd_exportar(_):
    g = godot_ou_sair()
    if not os.path.exists(os.path.join(JOGO, "export_presets.cfg")):
        print(cor("Falta o preset de exportação.", "aviso"),
              "No editor: Projeto > Exportar > Adicionar > Windows Desktop, e instale os Export Templates quando ele pedir.")
        return 1
    os.makedirs(os.path.join(RAIZ, "builds"), exist_ok=True)
    destino = os.path.join(RAIZ, "builds", "Misticos.exe" if WINDOWS else "misticos.x86_64")
    preset = "Windows Desktop" if WINDOWS else "Linux"
    return rodar([g, "--headless", "--path", JOGO, "--export-release", preset, destino]).returncode


def cmd_web(args):
    """Exporta a versão do navegador para builds/web (precisa dos Export Templates)."""
    return python_ferramenta("exportar_web.py", [godot_ou_sair()] + list(args))


def cmd_mapas(_):
    # o chão pintado sai da grade dos mapas: tem de vir depois deles (precisa de numpy e scipy)
    for f in ["gerar_mapa_reino.py", "gerar_mapas_reinos.py", "gerar_mapa_ermo.py", "gerar_moveis.py", "gerar_casa.py", "gerar_chao_pintado.py"]:
        print(cor("→ " + f, "info"))
        if python_ferramenta(f, []) != 0:
            return 1
    return cmd_importar([]) if achar_godot() else 0


def cmd_sala(_):
    """Regera os interiores (salas das escolas, ginásios, lojas, especiais, mina e covil)."""
    print(cor("→ gerar_interiores.py", "info"))
    return python_ferramenta("gerar_interiores.py", [])


def cmd_pixelart(_):
    for f in ["gerar_pixelart.py", "gerar_chao_reinos.py", "gerar_efeitos.py", "gerar_letreiros.py", "gerar_quintais.py", "gerar_escola_brasaria.py", "gerar_predios_ozne.py", "gerar_praca_ozne.py", "gerar_natureza.py", "gerar_casas_ozne.py"]:
        print(cor("→ " + f, "info"))
        if python_ferramenta(f, []) != 0:
            return 1
    return cmd_importar([]) if achar_godot() else 0


def cmd_golpes(_):
    return python_ferramenta("gerar_golpes.py", [])


def cmd_docs(_):
    for f in ["gerar_doc_personagens.py", "gerar_doc_mapa.py", "gerar_doc_flow.py", "gerar_pagina_flow.py"]:
        print(cor("→ " + f, "info"))
        if python_ferramenta(f, []) != 0:
            return 1
    return 0


def cmd_sons(args):
    """Gera os efeitos sonoros e o grito de cada espécie em jogo/audio/."""
    return python_ferramenta("gerar_sons.py", list(args))


def cmd_musicas(args):
    """Compõe as músicas do jogo em jogo/audio/musica/ (musicas | musicas menu reino_fogo). Precisa de numpy e ffmpeg."""
    return python_ferramenta("gerar_musicas.py", list(args))


COMANDOS = {
    "verificar": cmd_verificar, "jogar": cmd_jogar, "criador": cmd_criador, "editor": cmd_editor, "importar": cmd_importar,
    "testes": cmd_testes, "prints": cmd_prints, "exportar": cmd_exportar, "web": cmd_web, "mapas": cmd_mapas, "sala": cmd_sala,
    "pixelart": cmd_pixelart, "docs": cmd_docs, "golpes": cmd_golpes, "sons": cmd_sons, "musicas": cmd_musicas,
}


def main():
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help", "ajuda"):
        print(__doc__)
        return 0
    c, args = sys.argv[1], sys.argv[2:]
    if c in FERRAMENTAS:
        return python_ferramenta(FERRAMENTAS[c], args)
    if c not in COMANDOS:
        print(cor("Comando desconhecido: %s" % c, "erro"))
        print(__doc__)
        return 2
    return COMANDOS[c](args)


if __name__ == "__main__":
    sys.exit(main())
