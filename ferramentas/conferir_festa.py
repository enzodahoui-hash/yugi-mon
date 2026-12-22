"""Confere se a árvore, a Nívea e o Téo (data/eventos.json) e o Pregoeiro com o quadro (data/semana.json) cabem na
praça de cada reino sem fechar nenhum caminho, sem cobrir morador e com festa e semana ao mesmo tempo."""
import json
import os
from collections import deque

DADOS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jogo", "data")
BLOQUEIA = set("@#~^TPYrfslRQbwvHCMFXONGuZzJjVaKUnqkhIidmWBtcApLEx1234567890")


def alcance(m, portas, tirar):
    g, w, h = m["grade"], m["largura"], m["altura"]
    bl = BLOQUEIA | set(m.get("bloqueia", ""))
    ini = m.get("chegada") or next([linha.index("S"), y] for y, linha in enumerate(g) if "S" in linha)
    visto, fila = {tuple(ini)}, deque([tuple(ini)])
    while fila:
        x, y = fila.popleft()
        for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if n in visto or n in tirar or not (0 <= n[0] < w and 0 <= n[1] < h):
                continue
            if g[n[1]][n[0]] in bl and "%d,%d" % n not in portas:
                continue
            visto.add(n)
            fila.append(n)
    return visto


def main():
    ev = json.load(open(os.path.join(DADOS, "eventos.json"), encoding="utf-8"))["festas"]
    ent = json.load(open(os.path.join(DADOS, "interiores.json"), encoding="utf-8"))
    ent = ent.get("entradas", ent)
    preg = json.load(open(os.path.join(DADOS, "semana.json"), encoding="utf-8"))["pregoeiro"]
    erros = 0
    for fid, f in ev.items():
        for mid, (x, y, w, h) in f["praca"].items():
            m = json.load(open(os.path.join(DADOS, "mapas", mid + ".json"), encoding="utf-8"))
            portas = set(m.get("portas", {})) | set(ent.get(mid, {}))
            tirar = {(xx, yy) for xx in range(x, x + w) for yy in range(y, y + h)} | {(x - 1, y + h - 1), (x + w, y + h - 1)}
            px, py = preg[mid]
            gente = {tuple(int(v) for v in k.split(",")) for k in m.get("npcs", {})}
            duplo = tirar & {(px, py), (px + 1, py)}
            tirar |= {(px, py), (px + 1, py)}
            antes, depois = alcance(m, portas, set()), alcance(m, portas, tirar)
            passos = set()
            for p in m.get("passeios", []):
                pts = p.get("pontos") or p.get("paradas") or []
                for a, b in zip(pts, pts[1:] + pts[:1]):
                    passos |= {(int(xx), int(yy)) for xx in range(int(min(a[0], b[0])), int(max(a[0], b[0])) + 1)
                               for yy in range(int(min(a[1], b[1])), int(max(a[1], b[1])) + 1)}
            livres = tirar <= antes
            presos = antes - tirar - depois
            cruza = tirar & passos
            ok = livres and not presos and not cruza and not duplo and not (tirar & gente)
            erros += not ok
            print("%-8s %-15s %s" % (fid, mid, "ok" if ok else "ERRO ocupado=%s presos=%d passeio=%s" % (sorted(tirar - antes), len(presos), sorted(cruza))))
    raise SystemExit(1 if erros else 0)


if __name__ == "__main__":
    main()
