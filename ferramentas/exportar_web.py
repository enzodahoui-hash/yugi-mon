"""Exporta a versão do navegador (misticos web) para builds/web.

Trabalha numa cópia temporária do jogo: a pintura (criaturas, vistas, cartas, fundos) vai com compressão
WebP de qualidade 0,9 só nesta versão, e a versão do PC continua sem perda. Pixel art nunca perde qualidade.
"""
import glob
import os
import re
import shutil
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PINTURAS = ["criaturas", "reinos", "cartas", "batalha"]
LIMITE = 100 * 1000 * 1000  # o GitHub recusa arquivo com mais de 100 MB


def comprimir(jogo):
    n = 0
    for pasta in PINTURAS:
        for f in glob.glob(os.path.join(jogo, "arte", pasta, "*.import")):
            t = open(f, encoding="utf-8").read()
            novo = re.sub(r"^compress/mode=0", "compress/mode=1", t, flags=re.M)
            novo = re.sub(r"^compress/lossy_quality=[\d.]+", "compress/lossy_quality=0.9", novo, flags=re.M)
            if novo != t:
                open(f, "w", encoding="utf-8", newline="\n").write(novo)
                n += 1
    return n


def exportar(godot, destino, origem=None):
    """Exporta e devolve o tamanho do pacote (0 se falhou)."""
    with tempfile.TemporaryDirectory(prefix="misticos_web_") as tmp:
        jogo = os.path.join(tmp, "jogo")
        shutil.copytree(origem or os.path.join(RAIZ, "jogo"), jogo, ignore=shutil.ignore_patterns("prints", "tests"))
        base = [godot, "--headless", "--path", jogo]
        quieto = dict(stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace")
        subprocess.run(base + ["--import"], **quieto)
        print("pinturas comprimidas:", comprimir(jogo))
        subprocess.run(base + ["--import"], **quieto)
        os.makedirs(destino, exist_ok=True)
        pacote = os.path.join(destino, "index.pck")
        if os.path.exists(pacote):
            os.remove(pacote)
        r = subprocess.run(base + ["--export-release", "Web", os.path.join(destino, "index.html")], **quieto)
        for linha in r.stdout.splitlines():
            if "SCRIPT ERROR" in linha or "Parse Error" in linha or "export templates" in linha.lower():
                print(linha)
        if not os.path.exists(pacote):
            return 0
        for f in glob.glob(os.path.join(RAIZ, "ferramentas", "web", "icone-*.png")) + [os.path.join(RAIZ, "ferramentas", "web", "manifest.json")]:
            shutil.copy(f, destino)
        return os.path.getsize(pacote)


if __name__ == "__main__":
    destino = os.path.abspath(sys.argv[2]) if len(sys.argv) > 2 else os.path.join(RAIZ, "builds", "web")
    tam = exportar(sys.argv[1], destino)
    print("pacote: %.1f MB em %s" % (tam / 1e6, destino) if tam else "FALHOU: o pacote não saiu")
    if tam > LIMITE:
        print("ATENÇÃO: passou de 100 MB, o GitHub não aceita")
    sys.exit(0 if 0 < tam <= LIMITE else 1)
