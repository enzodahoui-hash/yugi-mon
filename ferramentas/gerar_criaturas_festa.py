"""Desenha as 3 criaturas da Festa do Inverno Estrelado (vetor próprio → PNG 512x512 transparente).

Pinguisino (pinguim cujo corpo é um sino), Urso-Biscoito (urso de massa assada com glacê) e Renacristal (rena com
chifres de gelo). Mesmo estilo das outras: contorno grosso azul-escuro, cor chapada com 1 ou 2 sombras, olhando
para a ESQUERDA. Precisa do Chromium do Playwright (node). Uso: python3 ferramentas/gerar_criaturas_festa.py
"""
import os
import subprocess
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "jogo", "arte", "criaturas")
K = "#1b2242"  # contorno


def p(d, fill="none", st=K, w=9, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{st}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'


def f(d, fill, extra=""):
    return f'<path d="{d}" fill="{fill}" {extra}/>'


def el(x, y, rx, ry, fill, w=0, rot=0, extra=""):
    s = f'stroke="{K}" stroke-width="{w}"' if w else ""
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" {s} transform="rotate({rot} {x} {y})" {extra}/>'


def corta(ident, forma, conteudo):
    """Sombras presas dentro de uma forma."""
    return f'<clipPath id="{ident}"><path d="{forma}"/></clipPath><g clip-path="url(#{ident})">{conteudo}</g>'


def estrela(x, y, r, fill, w=0, r2=0.46, rot=-90, pontas=5):
    import math
    pts = []
    for i in range(pontas * 2):
        a = math.radians(rot + i * 180 / pontas)
        q = r if i % 2 == 0 else r * r2
        pts.append(f"{x + math.cos(a) * q:.1f},{y + math.sin(a) * q:.1f}")
    s = f'stroke="{K}" stroke-width="{w}" stroke-linejoin="round"' if w else ""
    return f'<polygon points="{" ".join(pts)}" fill="{fill}" {s}/>'


def olho(x, y, rx, ry, iris, pisca=1):
    return (el(x, y, rx, ry, "#ffffff", 7) + el(x - rx * 0.16, y + 2, rx * 0.74, ry * 0.8, iris) + el(x - rx * 0.2, y + 3, rx * 0.46, ry * 0.56, "#141a33")
            + el(x - rx * 0.42, y - ry * 0.36, rx * 0.27, ry * 0.24, "#ffffff") + el(x + rx * 0.12, y + ry * 0.42, rx * 0.13, ry * 0.12, "#ffffff"))


def pinguisino():
    corpo = "M250 92 C330 92 372 146 374 214 C376 270 386 318 420 372 C432 392 424 408 404 412 C310 432 196 432 106 412 C86 408 80 392 92 372 C122 322 130 268 130 214 C132 146 172 92 250 92 Z"
    s = ""
    # badalo e pés
    s += el(250, 448, 26, 24, "#f2b632", 9) + el(242, 441, 8, 7, "#ffe79a")
    s += p("M150 420 C126 424 104 442 108 456 C126 466 178 466 198 456 C204 440 196 424 186 418 Z", "#f28a2e") + p("M136 448 L132 462 M164 446 L164 464", w=6)
    s += p("M318 420 C306 426 300 442 306 456 C324 466 380 466 398 456 C402 442 384 424 362 418 Z", "#f28a2e") + p("M336 446 L334 464 M364 448 L368 462", w=6)
    # nadadeira de trás
    s += p("M136 232 C104 246 66 282 52 330 C48 346 60 352 74 344 C98 330 120 318 134 302 Z", "#2f4f9e")
    s += p(corpo, "#3a62bd")
    s += corta("pc", corpo, f("M330 80 C420 160 410 330 440 440 L300 440 C352 380 352 260 330 200 C322 160 318 120 300 90 Z", "#2b4a96")
               + f("M206 124 C258 118 304 150 306 206 C308 270 326 330 330 420 L96 430 C120 350 116 300 124 236 C120 166 150 128 206 124 Z", "#f6fbff")
               + f("M306 206 C308 270 326 330 330 420 L262 424 C290 352 284 268 268 214 Z", "#cfe0f5")
               # aba dourada do sino
               + f("M60 352 C180 392 330 392 440 352 L440 440 L60 440 Z", "#f2b632") + f("M60 352 C180 392 330 392 440 352 L440 368 C330 408 180 408 60 368 Z", "#ffe08a")
               + f("M340 380 C380 374 410 366 440 352 L440 440 L320 440 Z", "#cf8d1e")
               + p("M60 352 C180 392 330 392 440 352", w=8) + estrela(150, 400, 15, "#fff3c0") + estrela(236, 406, 15, "#fff3c0") + estrela(322, 402, 15, "#ffe08a"))
    s += p(corpo, "none")
    # peito: floco
    s += "".join(f'<g transform="translate(206 300) rotate({a})"><path d="M0 -30 L0 30 M-8 -22 L0 -14 L8 -22 M-8 22 L0 14 L8 22" stroke="#7fb8ee" stroke-width="7" stroke-linecap="round" fill="none"/></g>' for a in (0, 60, 120))
    # rosto
    s += el(150, 214, 15, 9, "#ffb3b8") + el(274, 220, 19, 11, "#ffb3b8")
    s += olho(168, 178, 19, 26, "#3f7fd8") + olho(246, 180, 25, 31, "#3f7fd8")
    s += p("M196 206 C176 204 146 214 138 226 C150 238 180 242 200 234 C208 226 206 212 196 206 Z", "#f9a63a", w=8) + p("M142 226 C160 222 182 222 200 222", w=6)
    s += f("M190 210 C176 210 158 215 150 221 C166 217 182 216 196 216 Z", "#ffd08a")
    # gorro
    g = "M150 116 C158 58 226 30 290 48 C348 64 372 104 366 138 C300 108 214 104 150 132 Z"
    s += p("M300 56 C340 30 392 38 414 78 C420 92 410 98 400 92 C380 82 360 92 350 108 Z", "#a92f4b")
    s += p(g, "#c93d5c") + corta("pg", g, f("M300 30 C380 60 400 120 380 160 L310 130 C330 96 322 60 300 30 Z", "#a92f4b") + f("M176 92 C196 66 232 54 262 56 C230 66 204 82 192 104 Z", "#e8708a"))
    s += p("M134 122 C200 88 318 92 380 128 C392 138 388 158 374 156 C310 128 210 126 146 152 C128 154 122 134 134 122 Z", "#fff4e2") + f("M330 110 C352 116 372 124 381 131 C388 140 384 152 374 152 C356 144 340 138 324 134 Z", "#e6d3c0")
    s += estrela(414, 92, 32, "#ffd24a", 8) + estrela(408, 86, 13, "#fff3b8")
    # nadadeira da frente, acenando
    s += p("M366 236 C402 232 446 206 464 166 C470 152 484 156 486 172 C492 228 452 296 384 316 Z", "#3a62bd") + f("M392 300 C446 280 478 232 480 178 C486 232 450 288 388 310 Z", "#2b4a96")
    return s


def urso_biscoito():
    m, luz, som = "#d99a55", "#efbf82", "#b87636"
    s = ""
    pe_e = "M150 380 C122 392 108 440 128 460 C150 474 206 472 220 456 C230 430 224 398 210 384 Z"
    pe_d = "M296 384 C286 404 284 438 296 458 C316 472 372 472 390 456 C404 432 386 392 362 380 Z"
    braco_t = "M142 262 C108 250 72 262 54 296 C44 320 62 342 86 336 C110 328 128 322 144 318 Z"
    for d in (braco_t, pe_e, pe_d):
        s += p(d, m)
    s += p("M134 432 C156 444 192 444 218 430", "none", "#fff8ee", 10) + p("M296 430 C320 444 360 444 386 430", "none", "#fff8ee", 10)
    s += p("M70 280 C82 292 88 310 84 330", "none", "#fff8ee", 9)
    corpo = "M250 226 C330 226 384 280 384 340 C384 398 330 430 256 430 C180 430 130 398 130 340 C130 280 174 226 250 226 Z"
    s += p(corpo, m) + corta("uc", corpo, f("M340 210 C420 280 420 420 260 440 C340 410 372 330 320 230 Z", som) + f("M150 300 C156 274 176 254 200 244 C186 262 172 284 168 310 Z", luz))
    # barriga: espiral de glacê e botões de bala
    s += p("M226 356 C226 334 258 330 262 352 C266 380 218 388 206 356 C196 318 252 298 282 328 C300 350 292 384 268 396", "none", "#fff8ee", 11)
    s += el(184, 290, 13, 12, "#4fb6e8", 7) + el(180, 286, 4, 4, "#d8f3ff")
    # cachecol
    s += p("M150 222 C200 258 310 260 352 224 C366 238 366 256 352 266 C300 296 204 296 150 264 C138 252 138 234 150 222 Z", "#2f8f8a") + f("M320 246 C334 240 346 232 353 228 C364 240 364 254 352 262 C338 270 326 274 312 278 Z", "#226b6c")
    s += p("M306 264 C330 284 340 318 336 352 L300 346 C302 320 296 298 282 280 Z", "#2f8f8a") + p("M304 330 L334 336", "none", "#ffe08a", 8) + p("M200 248 L196 280 M252 256 L252 288", "none", "#ffe08a", 8)
    # orelhas (a de trás com uma mordida)
    s += p("M142 92 C120 74 122 38 152 30 C164 26 172 30 174 40 C184 34 196 38 198 48 C206 48 212 56 210 64 Z", m) + f("M154 74 C146 60 152 48 164 48 C172 54 178 60 184 64 Z", "#f39ab0")
    s += p("M300 70 C304 34 344 18 372 38 C396 58 392 96 362 112 Z", m) + f("M324 70 C330 50 352 46 364 60 C372 74 364 88 354 94 Z", "#f39ab0")
    cab = "M248 48 C330 48 388 100 388 160 C388 218 330 252 250 252 C168 252 108 220 108 162 C108 100 166 48 248 48 Z"
    s += p(cab, m) + corta("ub", cab, f("M330 40 C430 90 420 240 260 262 C350 226 384 130 310 60 Z", som) + f("M132 132 C142 96 176 70 214 62 C186 82 162 108 156 144 Z", luz))
    # glacê no topo da cabeça
    s += p("M196 58 C190 84 206 98 218 82 C224 108 250 112 256 84 C268 104 290 100 290 74 C304 84 318 78 314 62 C280 44 232 42 196 58 Z", "#fff8ee", w=8) + f("M288 60 C300 60 308 62 312 64 C314 74 306 78 296 72 Z M250 88 C254 92 258 88 259 78 C252 78 250 82 250 88 Z", "#e3d6cf")
    s += "".join(f'<rect x="{x}" y="{y}" width="15" height="6" rx="3" fill="{c}" transform="rotate({r} {x} {y})"/>' for x, y, c, r in ((214, 60, "#e0506e", 20), (240, 70, "#3fa8e0", -30), (266, 58, "#f2b632", 35), (286, 66, "#4bb06a", -15), (232, 52, "#f2b632", -10)))
    # rosto
    s += el(146, 194, 17, 10, "#f0897c") + el(306, 198, 22, 12, "#f0897c")
    s += olho(166, 150, 19, 25, "#6b3f22") + olho(262, 152, 25, 30, "#6b3f22")
    s += p("M196 170 C164 168 142 184 144 204 C148 224 176 232 204 228 C232 224 244 208 238 192 C232 176 216 170 196 170 Z", luz, w=7)
    s += p("M172 178 C180 172 200 172 206 178 C208 188 194 196 188 196 C182 196 170 188 172 178 Z", "#5a2f1c", w=6) + p("M188 198 L188 206 C182 216 168 214 166 206 M188 206 C194 216 210 214 212 206", w=6)
    # sobrancelhas de glacê
    s += p("M150 116 C158 108 170 106 180 110", "none", "#fff8ee", 8) + p("M246 108 C260 100 278 102 288 110", "none", "#fff8ee", 8)
    # braço da frente acenando, com punho de glacê e estrela de açúcar
    s += p("M362 268 C392 244 416 216 424 184 C430 158 470 158 474 186 C478 236 430 304 372 322 Z", m) + f("M384 306 C432 284 466 232 466 190 C478 238 432 300 376 316 Z", som)
    s += p("M416 206 C434 212 454 214 470 208", "none", "#fff8ee", 10)
    s += estrela(446, 136, 34, "#ffe08a", 8) + estrela(440, 131, 14, "#fffbe0")
    return s


def cristal(pts, claro, medio, escuro, w=8):
    """Cristal facetado: base-esq, base-dir, ponta."""
    (ax, ay), (bx, by), (cx, cy) = pts
    mx, my = (ax + bx) / 2, (ay + by) / 2
    return (f'<polygon points="{ax},{ay} {mx},{my} {cx},{cy}" fill="{claro}"/><polygon points="{mx},{my} {bx},{by} {cx},{cy}" fill="{medio}"/>'
            f'<polygon points="{ax},{ay} {bx},{by} {cx},{cy}" fill="none" stroke="{K}" stroke-width="{w}" stroke-linejoin="round"/>'
            f'<path d="M{mx} {my} L{cx} {cy}" stroke="{escuro}" stroke-width="4"/>')


def renacristal():
    b, s1, s2 = "#f3f8ff", "#c5d9f2", "#97b6de"
    c1, c2, c3 = "#c9f6ff", "#6fd3f2", "#3b9fd4"
    s = ""
    # pernas de trás (mais escuras)
    for d in ("M212 356 C208 398 206 430 204 462 L238 462 C242 430 250 396 256 362 Z", "M350 352 C362 390 362 428 356 462 L390 462 C398 424 402 384 394 344 Z"):
        s += p(d, s1)
    for x in (202, 354):
        s += p(f"M{x} 446 L{x + 38} 446 L{x + 42} 474 L{x - 6} 474 Z", "#3f6fb0")
    # rabo
    s += p("M418 262 C446 238 474 244 478 262 C470 268 474 280 462 286 C446 296 428 294 416 288 Z", b) + f("M430 288 C448 292 460 284 470 270 C470 282 462 290 446 294 Z", s1)
    corpo = "M196 246 C250 226 370 222 412 252 C440 276 440 332 412 358 C372 384 246 388 198 364 C164 342 160 270 196 246 Z"
    s += p(corpo, b) + corta("rc", corpo, f("M160 330 C240 372 380 372 440 300 L440 400 L160 400 Z", s1) + f("M380 230 C430 260 440 330 400 380 L440 390 L450 230 Z", s2 + "88"))
    # flocos no lombo
    for x, y, q in ((300, 268, 17), (352, 282, 14), (332, 316, 11), (392, 300, 10)):
        s += "".join(f'<path d="M0 -{q} L0 {q}" transform="translate({x} {y}) rotate({a})" stroke="#7fb8ee" stroke-width="6" stroke-linecap="round"/>' for a in (0, 60, 120))
    # pernas da frente
    for d in ("M176 330 C168 380 166 424 164 462 L202 462 C206 424 216 384 224 344 Z", "M306 350 C318 392 320 430 316 462 L354 462 C360 420 364 384 362 344 Z"):
        s += p(d, b)
    s += f("M200 350 C196 392 192 430 190 456 L200 456 C204 424 212 386 220 350 Z M346 352 C350 392 346 430 342 456 L352 456 C357 420 361 384 359 350 Z", s1)
    for x in (161, 313):
        s += p(f"M{x} 444 L{x + 43} 444 L{x + 48} 474 L{x - 6} 474 Z", "#4f86cc") + f(f"M{x + 4} 449 L{x + 16} 449 L{x + 12} 469 L{x - 1} 469 Z", "#9cc6f2")
    # orelha de trás e chifre de trás
    s += cristal(((250, 62), (274, 86), (350, 34)), c2, c3, c3) + cristal(((230, 98), (268, 110), (306, 2)), c2, c3, c3)
    # pescoço
    pes = "M146 196 C140 250 156 306 190 338 C226 350 262 322 270 280 C276 236 268 190 250 160 Z"
    s += p(pes, b) + corta("rp", pes, f("M250 150 C290 230 270 330 200 350 C236 310 246 230 226 170 Z", s1))
    # tufo do peito
    s += p("M146 268 C128 284 124 306 134 326 C142 320 148 320 152 324 C150 344 160 360 176 368 C180 356 186 352 194 354 C200 364 212 368 222 364 C222 330 214 296 196 276 Z", "#ffffff") + f("M176 362 C182 350 190 348 198 350 C204 358 212 362 219 360 C218 340 214 322 206 308 C204 330 190 344 172 348 Z", s1)
    # cachecol
    s += p("M138 236 C176 268 238 266 276 226 C290 238 290 262 276 274 C236 306 170 304 136 276 C126 264 126 246 138 236 Z", "#b8344f") + f("M240 262 C256 254 268 244 277 234 C287 244 286 260 274 270 C262 280 250 286 236 290 Z", "#8f2440")
    s += p("M222 276 C250 296 262 330 256 364 L220 356 C222 330 214 308 198 288 Z", "#b8344f") + estrela(238, 328, 13, "#ffe08a")
    s += p("M178 260 L174 292", "none", "#ffe08a", 7) + p("M206 262 L206 294", "none", "#ffe08a", 7)
    # orelhas
    s += p("M262 154 C290 128 330 128 346 146 C330 174 294 188 264 184 Z", b) + f("M278 160 C296 146 318 142 330 150 C316 166 296 174 276 174 Z", "#f3b6c6")
    # cabeça
    cab = "M196 92 C250 88 284 122 282 166 C280 208 244 232 202 230 C166 230 128 236 100 224 C76 212 74 184 94 172 C116 160 128 146 138 126 C148 104 170 94 196 92 Z"
    s += p(cab, b) + corta("rk", cab, f("M250 80 C300 120 300 220 200 244 L130 240 C210 226 262 190 240 100 Z", s1))
    s += p("M116 162 C92 166 72 186 80 206 C90 226 122 230 140 220 C152 206 146 176 116 162 Z", "#ffffff", w=0) + p("M94 172 C74 184 76 212 100 224 C112 230 126 231 138 231", w=9)
    s += p("M82 188 C78 178 88 168 102 168 C112 172 112 184 104 190 C96 196 86 196 82 188 Z", "#4d7fc4", w=7) + el(93, 176, 6, 4, "#cfe8ff")
    s += p("M96 206 C108 216 122 214 132 206", w=6) + el(214, 194, 18, 10, "#ffc0cc")
    s += olho(192, 158, 22, 29, "#3d8fd6") + p("M138 142 C132 150 130 160 134 168", w=8)
    s += p("M170 122 C182 114 200 114 210 120", "none", s2, 7)
    # topete
    s += p("M186 98 C176 78 190 62 206 62 C202 72 210 74 222 66 C228 80 238 84 248 82 C248 98 232 108 216 108 Z", "#ffffff") + f("M212 104 C226 104 240 98 244 88 C246 98 234 106 218 108 Z", s1)
    # chifre da frente: cristais
    s += cristal(((166, 92), (172, 62), (78, 36)), c1, c2, c3) + cristal(((160, 104), (200, 92), (146, -8)), c1, c2, c3)
    s += cristal(((214, 88), (250, 98), (240, -6)), c1, c2, c3)
    return s


def main():
    dest = {"pinguisino": pinguisino(), "urso_biscoito": urso_biscoito(), "renacristal": renacristal()}
    with tempfile.TemporaryDirectory() as t:
        js = ["const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:512,height:512},deviceScaleFactor:1});"]
        for n, s in dest.items():
            h = os.path.join(t, n + ".html")
            open(h, "w", encoding="utf-8").write(f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 -16 512 512">{s}</svg></body>')
            js.append(f"await p.goto('file://{h}');await p.screenshot({{path:'{os.path.join(SAIDA, n)}.png',omitBackground:true}});")
        js.append("await b.close()})()")
        arq = os.path.join(t, "r.js")
        open(arq, "w").write("".join(js))
        subprocess.run(["node", arq], check=True)
    print("ok", ", ".join(dest))


if __name__ == "__main__":
    main()
