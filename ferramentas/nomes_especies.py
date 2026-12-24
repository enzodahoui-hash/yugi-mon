"""Nomes das espécies em estilo inglês (pedido do dono em 24/12: "acho que fica mais profissional").

Rode:  python ferramentas/nomes_especies.py   (sempre por último, depois de qualquer cadastrar_*.py ou gerador de textos)

O id de cada espécie NÃO muda: é ele que está no save, na arte, na voz e nos testes. Só muda o nome que aparece.
Espécie nova já nasce com o nome certo no cadastro dela. Nome novo: original, sem parecer o de outro jogo.
"""
import io
import json
import os
import re
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

TABELA = """
brasalim Emberlit, brasarion Emberion, brasoberano Embersire; marevoa Rippet, ondaris Tidaris, glaciomar Glaciomaw
ramagal Verdeer, bosquerval Grovehart, silvanteon Sylvantler; granitor Cragling, basaltor Basaltor, monturrak Monturrak
ventrilho Breezlet, zefireon Zephyrax, ciclonarca Cyclonarch; gelino Floeling, gelirao Rimeroar, nevascor Blizzarok
lodrako Boggit, lodrasco Mudrasco, mangrakor Mangrakor; fumarel Smoldrake
tatuzim Dillito, tatubrasa Cinderdillo, fornatatu Furnadillo; guarafagulha Sparkpaw, guarachama Flaremane, guarabraseiro Pyremane
lumefogo Glowember; fagulpe Foxember, asavulpe Wyverfox; rubrinho Rexlet, rubrossauro Scorchrex, rubroclavo Cragmarex
botinho Rosalet, botoral Rosafin, botareu Encantide; patinguejo Snipkin, garrolho Pinchor, carapacal Carapalace; medusar Lumedusa
preguilho Dozelet, preguical Mossloth, musgareu Slothgrove; bicolor Tukkit, tucafruto Fruitoucan, tucanopla Canopeak; mantifolha Mantileaf
corujito Owlflake, plumagelo Rimefeather, corujaurora Aurowl; lebrisco Hopflake, lebrevasta Blizzhare; morselido Tuskle, morsaglacio Glacitusk
cururinho Tadglim, cururao Croakmire, cururei Toadreign; sucurilo Sucurlet, sucurana Sucurana, sucuriao Sucurion; libelodo Mirefly
colibrisa Humbreeze, beijavento Whirlibri, colibrelio Heliobri; morceguim Cloakit, morcegal Duskflit, noctivento Noctgale
planarisco Glidrel, vendarisco Galeflier; jabutito Tortlet, jabutanha Cragshell, jabutita Titanshell
tamanduri Tamandee, tamandureza Tamanclaw, tamandurocha Tamandrock; escarabrilho Scarember
jaguaraz Solaguar; harpionte Harpyrie; abissalena Abyssong; heptarion Heptarion; invictor Invictor; axolunia Axolune
tempestauro Tempestaur; cervarvore Eldertine; brumorfo Gloamoth
socalim Punchar, socabrasa Brawlava, vulcassoco Volcanuckle; pedrunho Pebblow, rochamurro Bouldrawl, titamurro Summitfist
gingota Capodrop, maregolpe Tsunakick; galhito Acornock, carvalhaco Oakensei; pingelo Iciclet, gelochute Frostrike
capilume Capylet, capidraco Capydrake, capivarao Capyvern; moreiel Moraylet, bimoreia Duomoray, trimoreal Trimorath
arraibo Skaylet, arraivento Galeray, mantarau Mantyrant; martelim Tackfin, martelaco Hammerfin, martelorroc Sledgefin
jacarubro Caimber, jacarirrei Caimonarch; pangolito Pangolet, pangolaco Pangolord; urubraso Vultember, urubrasal Vultyre
teiuzim Tegulet, teiurax Tegurax; choquim Fizzeel, poravolt Eeldrake, trovaque Galvanwyrm; gemilho Gemlet, geodraco Geodrake
lanternim Lurelet, abissomante Abyssmancer; pipim Kitelet, pipaventa Windkyte, rabiolorde Kyteryx; ruinim Ruinling, templodraco Templedrake
umbralim Shadelet, penumbral Penumbral, eclipsar Eclipsar; cronocasco Chronoshell; constelobo Constellupus; boitarel Wispython
infinarco Infinarch; grimorix Grimorix
latinho Tinpup, mastiferio Mastiron; zumbolt Buzzbolt, besouraco Gearhorn; elmito Helmkin, armadurao Paladium
caldeirim Kettlekin, locomotouro Locomotaur; escafim Scubolt, escafandrao Nautiwhale; helicim Propellit, girocondor Gyrocondor
patinox Tinguin, glaciatanque Glaciatank; ferrugim Rustkin, caracolosso Colossnail; brocalim Augerkin, escavatoupa Quarrymole
orbitom Orbitick, arcatron Arcatron; forjarca Primaforge; espelhion Mirragon; grilhorn Shacklorn; teiarca Arachnyx
faiscui Zappole, poraquel Coilvolt, voltaguacu Voltanaga; faisquim Zapcub, faiscao Fulgrowl, trovascao Thunderuff
pirilume Glimbug, fulgurela Fulgurelle; cuandeco Quillow, cuandoltar Voltquill; tevim Kiskit, trovetevi Kiskavolt
saguim Marmozap, saguitrao Marmosurge; raiolim Fizzray, arraiovolt Amperay; calanfaisca Zizzard; grilovolt Chirpvolt; tigrovolt Tigravolt
solionte Solionar; nevoanter Panthaze
micofolha Tamarleaf, micorama Tamarbor, leoramado Tamarsage; cervinho Fawnsprig, galhadeiro Branchorn, cervarboreo Stagrove
quatifolha Coatwig, quatimato Coatimber; rinorrocha Rhinugget, rinomonte Rhinocrag, rinotita Rhinotitan
pangolinho Curlscale, pangolasca Pangoslate; caprito Bleatlet, caprocha Capricrag, capriforte Caprifort
lontrinha Ottlet, ariranho Reedotter, ariranhao Otterlance; matinha Matamini, matamatao Matamarsh; piranim Piranip, piranhal Piranmaw
urubinho Carrikin, urubruma Vulturmist; casquim Shellop, tartaroa Coralback, tartalmirante Admirashell; manatim Manatot, manatao Manatide
polvinho Octobub, polvarca Octoregal; ararinha Macawlet, araraul Azurmacaw, arazulao Macawarden; carcaraz Caracaw, carcarao Caracrown
flocolpe Flufflake, nevulpe Snowvix, glacivulpe Glacivixen; gelursinho Shivercub, ursoglacial Glaciursa; iaquito Yaklet, iaquemonte Yakalanche
pinguisino Jinguin; urso_biscoito Gingerbruin; renacristal Reinshard
araucarion Araucarion; monolux Monolux; cantaira Sylvaria; nortelume Borealume; luamar Lunamaris; neveter Nevether; cumulux Cumulux; zenitar Zenithar
"""
NOMES = {i: n for i, n in (p.split() for p in re.split(r"[,;\n]+", TABELA) if p.strip())}

ESPECIES = os.path.join(RAIZ, "jogo", "data", "especies.json")
# nomes que já valeram antes: quem está nos textos escritos à mão ou nos geradores ainda pode usar o antigo
ANTIGOS = os.path.join(RAIZ, "ferramentas", "nomes_antigos.json")


def antigos():
    if os.path.exists(ANTIGOS):
        return json.load(io.open(ANTIGOS, encoding="utf-8"))
    e = json.load(io.open(ESPECIES, encoding="utf-8"))["especies"]
    return {i: e[i]["nome"] for i in NOMES if e[i]["nome"] != NOMES[i]}


def trocar(texto, velhos):
    """Troca o nome antigo pelo novo, palavra inteira e com a inicial maiúscula (nunca mexe em id nem em palavra comum)."""
    por_nome = {v: NOMES[i] for i, v in velhos.items()}
    exp = re.compile(r"(?<![\w-])(%s)(?![\w-])" % "|".join(sorted(map(re.escape, por_nome), key=len, reverse=True)))
    achados = {}

    def f(m):
        achados[m.group(1)] = achados.get(m.group(1), 0) + 1
        return por_nome[m.group(1)]
    return exp.sub(f, texto), achados


def arquivos():
    """Onde o jogador lê: dados e telas. Os geradores ficam como estão, porque este script roda depois deles."""
    for pasta in ("jogo/data", "jogo/scripts/core", "jogo/scripts/ui", "jogo/tests"):
        for raiz, _, nomes in os.walk(os.path.join(RAIZ, pasta)):
            for n in sorted(nomes):
                if n.endswith((".json", ".gd")):
                    yield os.path.join(raiz, n)


def main():
    velhos = antigos()
    mostrar = "--ver" in sys.argv
    if not mostrar:
        json.dump(velhos, io.open(ANTIGOS, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
    for arq in arquivos():
        s = io.open(arq, encoding="utf-8", newline="").read()
        novo, achados = trocar(s, velhos)
        if achados:
            print(os.path.relpath(arq, RAIZ), sum(achados.values()))
            if mostrar and not arq.endswith("especies.json"):
                for l in s.split("\n"):
                    if trocar(l, velhos)[1]:
                        print("    ", trocar(l, velhos)[0].strip()[:200])
            elif not mostrar:
                io.open(arq, "w", encoding="utf-8", newline="").write(novo)
    e = json.load(io.open(ESPECIES, encoding="utf-8"))["especies"]
    if not mostrar:
        errados = [i for i, n in NOMES.items() if e[i]["nome"] != n]
        assert not errados, errados
        nomes = [x["nome"].lower() for x in e.values()]
        assert len(nomes) == len(set(nomes)), "nome repetido"
        print("ok", len(NOMES), "nomes")


if __name__ == "__main__":
    main()
