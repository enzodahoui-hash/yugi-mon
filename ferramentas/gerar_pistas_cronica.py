"""Objetos que o mago examina na Crônica (pista, garrafa, estaca, gelo, concha, nó de vento, runa, moeda, pedra).
Pixel art de 16x16 desenhada em texto. Sai em jogo/arte/mapa/cron_<nome>.png.

Uso: python3 ferramentas/gerar_pistas_cronica.py
"""
import os
from PIL import Image

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jogo", "arte", "mapa")
COR = {"k": "#2a1c33", "b": "#6b4a2b", "B": "#94683a", "p": "#e9d6a4", "P": "#fff3cf", "q": "#c4a469", "r": "#a3283c", "g": "#3f8f6a",
       "G": "#69c795", "H": "#c9f7da", "c": "#5fb4d8", "C": "#a5e3f5", "W": "#ffffff", "i": "#6d7384", "I": "#a4acbe", "J": "#dfe5ef",
       "o": "#d98a1f", "O": "#ffc83d", "Y": "#fff0a0", "n": "#d9778a", "N": "#f6b3b0", "M": "#ffe3d8", "s": "#6a6472", "S": "#8f8998",
       "T": "#b7b2be", "v": "#7a4fd0", "V": "#b892ff"}
ARTE = {
    "pista": ["................", "................", "....kkkkkk......", "...kPPPPPPkk....", "...kPqqqPPPpk...", "...kPPPPPPPpk...", "...kPqqqqqPpk...",
              "...kPPPPPPPpk...", "...kPqqqPrrpk...", "...kPPPPrkkrk...", "...kPqqPrkkrk...", "...kPPPPPrrpk...", "...kpppppppk....", "....kkkkkkk.....",
              "................", "................"],
    "garrafa": ["................", "..........kkk...", ".........kBbk...", "........kkBkk...", ".......kGHGk....", "......kGHGgk....", ".....kGHPGgk....",
                "....kGHPPqgk....", "...kGHPrPGgk....", "...kGHPPqGgk....", "...kGGqqGggk....", "....kggggkk.....", ".....kkkk.......", "................",
                "................", "................"],
    "estaca": ["................", "......kkkk......", ".....kJIIik.....", ".....kIIiik.....", "......kIik......", "......kIik......", ".....kOoIk......",
               "....kOk.kok.....", ".....kOoik......", "......kIik......", "......kIik......", "......kIik......", "....kkkIikkk....", "...kbBbkkbBbk...",
               "....kkkkkkkk....", "................"],
    "gelo": ["................", ".......kk.......", "......kWCk......", ".....kWCCck.....", "....kWCCCcck....", "...kWCCpqCcck...", "..kWCCpPqqCcck..",
             "..kCCCpPPqCcck..", "..kCWCqPpqCcck..", "..kCCCCqqCCcck..", "..kcCCCCCCccck..", "...kcCCCCcccck..", "....kkccccckk...", "......kkkkk.....",
             "................", "................"],
    "concha": ["................", "................", ".....kkkkkk.....", "....kNMNMNnk....", "...kNMNNMNNnk...", "..kNMNnNMNnNnk..", "..kMNNnMNNnNnk..",
               "..kNNnNMNnNNnk..", "..kNNnNNNnNnnk..", "...kNnNNNnNnk...", "....kNnNnNnk....", ".....kNnNnk.....", "....kkMMMnkk....", ".....kkkkkk.....",
               "................", "................"],
    "no": ["................", "...kk......kk...", "..kPpk....kPpk..", "...kpqk..kpqk...", "....kpqkkpqk....", ".....kPppqk.....", "....kPkPpkqk....",
           "...kPk.kk.kqk...", "...kpk.kk.kqk...", "....kpkPpkqk....", ".....kpqpqk.....", "....kpqkkpqk....", "...kpqk..kpqk...", "..kqqk....kqqk..",
           "...kk......kk...", "................"],
    "runa": ["................", "....kkkkkkkk....", "...kTTTSSSSsk...", "..kTTSSSSSSSsk..", "..kTSSSVSSSssk..", "..kTSSVvVSSssk..", "..kTSVvSvVSssk..",
             "..kTSSSVSSSssk..", "..kSSSSVSSSssk..", "..kSSSVVVSSssk..", "..kSSSSVSSssSk..", "..kSSSSSSSsssk..", "...kssssssssk...", "....kkkkkkkk....",
             "................", "................"],
    "moeda": ["................", "................", "................", ".....kkkkkk.....", "....kYOOOOok....", "...kYOoooOOok...", "...kOOoYOoOok...",
              "...kOOoYOoOok...", "...kOOoYOoOok...", "...kOOoYYoOok...", "...kOOOoooOok...", "....kOOOOook....", ".....kkkkkk.....", "................",
              "................", "................"],
    "pedra": ["................", "................", "................", "................", "......kkkk......", "....kkTTSSkk....", "...kTTWTSSSsk...",
              "..kTTTTSSSSssk..", "..kTTSkSSkSssk..", "..kSSSSSSSSssk..", "..kSSSSSSSsssk..", "...kssssssssk...", "....kkkkkkkk....", "................",
              "................", "................"],
}


def main():
    for nome, linhas in ARTE.items():
        im = Image.new("RGBA", (16, 16))
        for y, l in enumerate(linhas):
            assert len(l) == 16, (nome, y, len(l))
            for x, ch in enumerate(l):
                if ch != ".":
                    im.putpixel((x, y), tuple(int(COR[ch][i:i + 2], 16) for i in (1, 3, 5)) + (255,))
        im.save(os.path.join(SAIDA, "cron_%s.png" % nome), optimize=True)
    print("ok: %d objetos" % len(ARTE))


if __name__ == "__main__":
    main()
