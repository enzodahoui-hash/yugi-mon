# Fase L: mais variedade, tipo Metal e Mapa de Rastreio

Pedido do dono (14/12). Vem depois da Fase K ([exploracao-e-colecao.md](exploracao-e-colecao.md)).
Nomes e visuais originais. Ferramentas de conferência: `ferramentas/gerar_tabela_habitats.py` (quem aparece onde)
e `ferramentas/gerar_tabela_especies.py` (força de cada espécie): regerar as duas páginas no fim.

---

## L1. Classes especiais em todos os reinos

Hoje: dragão em 3% dos encontros de qualquer zona; lutador só nas zonas de pedra e terra (2,5%); insetos só nas
listas de algumas zonas. Passa a ser:
| Classe | Onde | Chance por encontro |
|---|---|---|
| Dragão (1ª forma) | toda zona de todos os reinos | 3% (como hoje) |
| Lutador (formas não finais) | toda zona de todos os reinos | 2,5% (tirar a limitação `lutador_mapas`/`lutador_zonas_com`) |
| Inseto (não evoluem) | toda zona de todos os reinos | 3% (novo `chance_inseto` em `progressao.json`) |
| Autômato (tipo Metal, L3) | toda zona de todos os reinos | 3% (novo `chance_automato`) |
Dentro de cada sorteio especial, preferir a espécie do elemento do reino (peso ×3), sem proibir as outras.

## L2. Mais espécies por zona

Hoje cada reino tem 15 a 21 espécies em 4 zonas (o Reino de Ozne, só 8). Meta:
- **8 a 12 espécies por zona** e **25+ por reino**; o Reino de Ozne com pelo menos 15 (mistura dos 7 elementos, só
  comuns e incomuns, por ser o começo).
- Usar todas as linhas que já têm arte e ainda não aparecem: cada 1ª forma deve aparecer em pelo menos 2 zonas do
  reino do seu elemento e em 1 zona de outro reino que combine (ex.: água no pântano, pedra no fogo).
- Formas do meio podem aparecer raras (peso da raridade) em zonas mais altas; formas finais raras não aparecem
  na natureza abaixo do nível 30 (`nivel_minimo_jogador`).
- Editar no gerador dos mapas (`ferramentas/gerar_mapa*.py`), nunca no JSON.

## L3. Tipo Metal (8º elemento)

Fichas prontas em `docs/arte/metal-novos.json` (10 linhas, 1 evolução cada, sexo único, classe `automato`).
**As 20 artes já chegaram** (14/12) em `jogo/arte/criaturas/<id>.png`: pode cadastrar as 20 espécies. No desenho final, algumas 1ªs formas viraram robozinhos com um companheiro (o Orbitom é um robô com a esfera de runas flutuando ao lado; o Ferrugim leva um caracol nas costas; o Escafim, um mini-submarino; o Caldeirim é um robozinho com fornalha na barriga): ajustar a `descricao` das fichas a isso.
- **Tabela de tipos (proposta, o dono aprova):** Metal é forte contra **Neve** e **Pedra**; **Fogo** e **Água**
  são fortes contra Metal (o fogo derrete, a água enferruja). Metal resiste a Vento e Floresta (×0,5 do golpe deles).
  Ajustar `elementos.json` (cor do Metal: `#9aa4b5`) e tudo que lista os 7 elementos fixos no código
  (`tema.gd`, `acoes_interior.gd` etc.) sem dar escola nem reino ao Metal.
- Golpes: 6 golpes de Metal (2 fracos, 2 médios, 1 forte, 1 de apoio que sobe DEF), nomes originais
  (ex.: Engrenagem Giratória, Rebite, Martelo de Vapor, Laser de Runa, Blindagem, Sobrecarga).
- Carta nova: "Óleo Arcano" (cura e +DEF para Metal).
- Atributos base: 1ª forma soma ~280; forma final rara ~410; épicas (Armadurão, Arcatron) ~425. DEF alta, VEL baixa.
- Onde aparecem: cada autômato com elemento aparece no reino desse elemento; os de Metal puro (Latinho, Elmito) e o
  Orbitom aparecem no Reino de Ozne (Ruínas Antigas) e na Mina profunda. Mais a regra de L1 (3% em toda zona).
- Evolução por nível (20 a 28) e pedra: nova **Pedra de Engrenagem**.

## L4. Mapa de Rastreio (nível 30)

Desbloqueia no **nível 30** do mago (aviso e entrega pela Diretora Ilvara). Ferramenta para completar missões:
- Botão no menu: **Rastreio**. Abre um mapa-múndi com os 8 reinos e as zonas.
- Lista de espécies **já vistas** no Bestiário (as nunca vistas aparecem como "???"), com busca e filtros por
  elemento, raridade, classe e "pedidas por missão" (destaca as espécies que alguma missão ativa pede).
- Ao escolher uma espécie: as zonas onde ela aparece **acendem** no mapa com a chance de cada uma
  (usar a mesma conta de `campanha.gd`), a melhor zona primeiro. Classes especiais (L1) dizem "qualquer zona, X%".
- Botão **Ir para lá**: usa a viagem que já existe até o reino e coloca o mago na entrada da zona, com uma seta
  no HUD apontando para ela. Custa 1 **Bússola de Rastreio** (item novo: missões, loja, totens raros) ou é grátis
  se o reino já foi visitado nas últimas 24 h (decidir e anotar no ROADMAP).
- **Isca de espécie** (opcional, se der tempo): depois de chegar, por 10 min a espécie rastreada tem peso ×5 nos
  encontros daquela zona. Lendárias e cintilantes não são afetadas.
- Teste novo `teste_rastreio` (desbloqueio no 30, zonas certas para 3 espécies, viagem até a zona).

## Ordem sugerida
L1 → L2 → L4 → L3 (L3 depende das artes do Metal).
Rodar a simulação de encontros antes e depois (quantas espécies diferentes em 100 encontros por reino) e anotar.
Relatório no fim deste arquivo.

## L5. Lendárias novas (arte pronta em 14/12)

Fichas em `docs/arte/metal-novos.json`; artes em `jogo/arte/criaturas/`. Todas lendárias (soma base ~530), só nível 50+,
sexo único, com golpe exclusivo no mesmo formato dos outros golpes lendários (`exclusivo`, `dono`, `lendario`, `recarga`).
| Lendária | Elementos | Classe | Golpe exclusivo |
|---|---|---|---|
| Forjarca | Metal/Fogo | autômato | Martelo Primordial |
| Espelhion | Metal/Vento | autômato | Reflexo Absoluto |
| Grilhorn | Metal/Pântano | autômato | Prisão de Ferro |
| **Teiarca** | Pântano/Vento | **inseto** (a única lendária inseto) | Teia Peçonhenta dos Sete Reinos |

Golpe da Teiarca, pronto para `golpes.json` (o dono pediu: teia + veneno por rodada):
```json
"teia_peconhenta": {
  "nome": "Teia Peçonhenta dos Sete Reinos", "elemento": "pantano", "poder": 85, "faixa": "lendario", "tipo": "distancia",
  "exclusivo": true, "dono": "teiarca", "recarga": 3, "anim": "varre", "lendario": true, "area": true,
  "texto": "Atinge todos os inimigos: presos na teia por 3 turnos (não trocam nem fogem, velocidade −50%) e envenenados por 4 turnos (8% do HP máximo por rodada).",
  "animacao": "Os seis olhos acendem; a Teiarca ergue as patas e tece no ar uma teia dourada gigante que cai sobre todo o lado inimigo; os fios ficam roxos e pingam veneno.",
  "estados": [
    {"id": "enraizado", "chance": 1.0, "turnos": 3},
    {"id": "lento", "chance": 1.0, "turnos": 3, "valor": 0.5},
    {"id": "veneno", "chance": 1.0, "turnos": 4, "valor": 0.08}
  ]
}
```
Se "enraizado" não bastar para "não foge", criar o estado `teia` (ícone 🕸, "Preso na teia: não troca, não foge, −50% de velocidade").

## L6. Forma evoluída é mais rara e mais difícil de capturar (pedido do dono, 14/12)
"Pegar uma 2ª evolução tem que ser mais difícil que pegar a primeira; a 3ª, se existir, ainda mais."

Hoje a dificuldade vem só da raridade (`cartas.json → captura_base`: comum 0,55, incomum 0,42, rara 0,30,
épica 0,18). Na maioria das linhas normais isso já acompanha o estágio, mas há furos: dragões do estágio 1 e 2
são todos "rara", lutadores do estágio 2 são "rara" ou "épica", e 5 formas do estágio 2 são "rara" como as do 3.

Regra nova, **por estágio da linha** (independente da raridade, que continua valendo):

| Estágio | Chance de captura | Peso no sorteio do encontro | Nível mínimo do jogador para aparecer na natureza |
|---|---|---|---|
| 1ª forma (ou espécie sem evolução) | × 1,0 | × 1,0 | — |
| 2ª forma | × 0,70 | × 0,45 | 15 |
| 3ª forma | × 0,45 | × 0,15 | 30 |

- O estágio é calculado pela cadeia `evolucao.para` (quem evolui para quem); guarde em cache em `Dados`.
- Valores em `data/captura.json` (`mult_estagio`) e `data/progressao.json → encontros` (`peso_estagio`,
  `nivel_min_estagio`), para o dono ajustar.
- Lendárias, raids, a Vela do Laço (K4) e o Selo de Aprisionamento não mudam (a Vela usa a mesma chance do
  encontro normal, já com o multiplicador do estágio).
- A forma evoluída selvagem continua dando mais XP e o bônus de "primeira captura da espécie" (K6).
- Teste: 1.000 sorteios numa zona com as 3 formas de uma linha → a 1ª aparece bem mais que a 2ª, que aparece
  bem mais que a 3ª; chance de captura com o mesmo selo cai nos três estágios. Mostre os números ao dono.


## L7. Tipo Elétrico (9º elemento) e o trio dos felinos (pedido do dono, 14/12)
Artes: `docs/arte/especies-lote2.html` e fichas prontas em `docs/arte/especies-lote2.json`
(gerados por `ferramentas/gerar_especies_lote2.py`).
- **Tabela:** Elétrico causa ×2 em **Água, Pântano e Floresta**; recebe ×2 de **Fogo e Neve** (regra do dono).
  Sugestão para o dono aprovar: Pedra resiste a Elétrico (×0,5) e Metal conduz (Elétrico causa ×1 em Metal).
- **9 linhas:** Faiscuí → Poraquel → Voltaguaçu (enguia, inicial-forte que vira guerreiro de pé);
  Faisquim → Faiscão → Trovascão (cachorro-vinagre); Pirilume → Fulgurela (vaga-lume); Cuandeco → Cuandoltar
  (ouriço); Tevim → Trovetevi (bem-te-vi); Saguim → Saguitrão (sagui); Raiolim → Arraiovolt (raia);
  Calanfaísca (calango, sem evolução); Grilovolt (grilo, classe inseto).
  Aparecem em todos os reinos com peso baixo, e mais em Aerília (Vento) e nas tempestades.
- **Trio dos Felinos Errantes** (mesma família, um tipo cada, nível 40+): Tigrovolt (tigre, Elétrico),
  Solionte (leão, Fogo) e Névoanter (pantera negra, Pântano). Não ficam num lugar: a cada dia real aparecem em
  um reino diferente, mostrados no Mapa de Rastreio como "rastro" (não a posição exata). Cada um tem golpe
  exclusivo (no JSON). Contam como lendários para a captura e a Vela do Laço.
- **18 linhas comuns novas** para os elementos com pouca variedade (Floresta 3, Pedra 3, Pântano 4, Água 3,
  Vento 2, Neve 3), várias de 3 formas que terminam num guerreiro de pé. Com elas, cada elemento passa a ter
  pelo menos 7 linhas comuns.
- Cadastro: copiar as fichas do JSON para `especies.json` quando as artes chegarem (sem arte, a espécie não entra
  na natureza). Golpes do Elétrico: criar 6 a 8 golpes novos seguindo `golpes-expansao.md`.
