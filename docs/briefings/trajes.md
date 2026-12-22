# Trajes do protagonista: menu de criação e loja Ateliê Arcano

Pedido do dono (14/12): mais roupas para escolher na criação, todas **básicas e tranquilas** no começo, e uma
**loja** com visuais irados que não estão no começo: **trajes de mago**, **armaduras** e **fantasias de
bicho** (para deixar divertido). Alguns **bem caros**, que exigem juntar muito Aço Negro.
Artes: `docs/arte/trajes.html` (gerada por `ferramentas/gerar_trajes_doc.py`).

## Como funciona
- **Menu de criação:** além de gênero e tom de pele, o jogador escolhe 1 de **5 trajes básicos**
  (Uniforme de Aprendiz, Viajante, Capuz de Estudante, Explorador, Roupa do Vilarejo) e **1 de 6 cores** para ele.
  A cor é troca de paleta no próprio sprite (como o tom de pele em `pele.gd`), sem arte nova.
- **Loja Ateliê Arcano** (Cidade de Ozne; hoje não existe, então nada de botão falso até ela existir).
  4 abas: Básicos (já tem), Trajes de Mago, Armaduras, Fantasias de bicho. Prévia do boneco girando
  (frente, perfil, costas) antes de comprar.
- **Guarda-roupa:** em casa (móvel "guarda-roupa") ou pelo menu, troca de traje a qualquer hora.
  Os trajes comprados ficam para sempre.
- **O traje troca a roupa no mapa** (folha de sprites do mapa por gênero). Os retratos dos diálogos e as
  fases de idade (criança → mestre) continuam como estão; o traje é desenhado na proporção chibi do
  adolescente e o jogo só ajusta a altura conforme a fase. Se o dono quiser, depois dá para pedir retratos.
- **Uniforme de Aprendiz** = a arte que já existe e continua mudando com as fases (é o "traje padrão").

## Preços (sugestão, em Aço Negro; ajuste com a economia antes de fechar)

| Categoria | Traje | Preço |
|---|---|---|
| Mago | Manto Estelar | 3.000 |
| Mago | Traje do Druida | 8.000 |
| Mago | Manto das Runas Vivas | 12.000 |
| Mago | Traje do Arquimago | 25.000 |
| Mago | Robe dos Sete Elementos | 60.000 |
| Mago | Manto do Eclipse | só recompensa de raid 5★ |
| Armadura | Couro do Patrulheiro | 2.500 |
| Armadura | Cota de Malha | 6.000 |
| Armadura | Aço Negro | 20.000 |
| Armadura | Autômato | 30.000 |
| Armadura | Dragão | 45.000 |
| Armadura | Celeste (lendária) | 80.000 |
| Bicho | Capivara / Sapo / Pinguim / Preguiça / Tucano | 800 a 1.200 |
| Bicho | Onça / Tubarão | 1.500 / 2.000 |
| Bicho | Brasalim (o inicial de Fogo) / Dragãozinho | 3.500 / 5.000 |

- **Só visual:** trajes não dão atributo (para não mexer no balanceamento). Exceção possível, se o dono pedir:
  o conjunto completo de uma categoria dá um título no Registro.
- Save: `visual = {traje: "aprendiz", cor: 0, trajes: ["aprendiz", ...os 5 básicos]}`, com padrão para saves
  antigos (todo mundo começa com os 5 básicos e o Aprendiz vestido).
- Arquivos: `jogo/arte/mapa/traje_<id>_<menino|menina>.png` (mesmo formato 192x384 da folha do protagonista).
  O tom de pele escolhido é aplicado por cima com as mesmas máscaras do protagonista.
- Testes: comprar com e sem Aço suficiente; vestir e salvar/carregar; save antigo abre com o Aprendiz;
  prints do menu de criação, da loja e do mapa com 3 trajes diferentes.

**Ordem:** entra junto com a Fase M (casa), porque o guarda-roupa fica dentro de casa.
