# Prompt completo: criaturas, golpes, lendárias, raids e aprendizes

Este é o pacote de tudo o que foi decidido e desenhado nas sessões de arte (Google Flow) e de design.
Cole o bloco do fim no Claude do PC. Ele aponta para os arquivos com os detalhes; nada aqui
contradiz o `CLAUDE.md` nem o plano mestre: entra como **Fase H** depois das fases que estiverem em andamento.

## O que já está pronto no repositório

### Artes (todas convertidas para 512x512, fundo transparente, em `jogo/arte/criaturas/`)
- **135 sprites novos** de criaturas que ainda **não estão** em `jogo/data/especies.json`:
  todas as linhas de fauna, 14 linhas de dragão, 5 de lutador, 16 lendárias e o supremo.
- **Versões fêmea** salvas como `<id>_femea.png` (42 até agora). Quando não houver `_femea`, a fêmea usa a arte do macho.
- **Ainda sem arte** (o dono vai gerar): `galhito` (novo desenho de bolota), `rubrossauro`, `pingelo`,
  `gelochute`, `colibrelio` (macho; a fêmea já existe) e `lumefogo` (vagalume).
  Até chegar, use um placeholder com o contorno da forma anterior ou um "?" e deixe a espécie cadastrada.
- **Personagens e NPCs** em `jogo/arte/personagens/` (retratos) e `jogo/arte/mapa/` (folhas de caminhada):
  protagonista menino e menina em 4 fases, Ozne, diretora Ilvara, Darian, Lina, Tobi, professores das 7 escolas,
  Ordem do Eclipse (soldado, Vesper, elite), guardas de 4 cores, crianças, idosa, agricultor, alquimista, lojista,
  ferreira, curandeira, explorador, alunos.

### Fichas das espécies (prontas para cadastrar)
- `docs/arte/novas-especies.json`: fauna (fogo, água, floresta, neve, pântano, vento, pedra), insetos, lutadores,
  8 primeiras linhas de dragão, lendárias. Campos: nome, elementos, raridade, inspiração, descrição, estágio,
  linha, `evolui_para`, `classe` (dragao, lutador, inseto), `sexo` (`so_macho`, `unico`) e `_regra` de poder.
- `docs/arte/dragoes-novos.json`: 2ª leva de dragões (6 linhas), lendárias Cronocasco, Constelobo, Boitarel,
  Infinarco e o **supremo Grimórix**.
- Os pedidos de arte que geraram tudo isso estão em `docs/arte/novas-especies-e-npcs-gemini.md` e
  `docs/arte/dragoes-novos.md` (geradores em `ferramentas/gerar_pedidos_gemini.py` e `ferramentas/gerar_dragoes_novos.py`).

### Briefings de sistema (cada um termina com um pedido próprio)
| Arquivo | Assunto |
|---|---|
| `batalha-estrategica.md` | batalha 3x3 com sinergias, combos e clima (encontro selvagem continua como está) |
| `golpes-expansao.md` + `.json` | 18 estados novos, 46 golpes gerais, golpes de classe, 49 assinaturas, combos de espécie e de classe |
| `golpes-lendarios.md` + `.json` | golpe exclusivo de cada uma das 13 lendárias |
| `cintilantes.md` + `cintilantes-previa.png` | Místicos Cintilantes (cor rara sorteada por shader) |
| `raids-aprendizes-captura.md` | aprendizes a partir do nível 30, raids com desvio por deslize, captura com arremesso e frutas |

## Decisões do dono (valem para tudo)
1. **Sexo:** macho ou fêmea sorteado 50% ao capturar ou nascer (campo `sexo` no save, padrão `"macho"`).
   Mostrar ♂/♀ na ficha e na batalha e usar a arte `_femea` quando existir. Não muda status.
   Exceções: linha do **morcego** é só macho; **dragões, lendárias e o supremo** têm versão única.
2. **Formas e poder:** linhas de 2 formas têm forma final com o mesmo poder das linhas de 3 formas.
3. **Insetos sem evolução:** status base acima de uma 1ª forma comum para compensar, mas longe dos mais fortes.
4. **Dragões:** raros, aparecem em **todos os reinos** e aprendem golpes de qualquer elemento (os Sopros).
5. **Lutadores:** criaturas imaginárias com luvas e faixas; golpes físicos fortes; aparecem nas arenas e escolas.
6. **Lendárias:** cada uma tem golpe exclusivo. Aparecem em **raids a partir do nível 30** e, na natureza,
   depois do nível 50. Podem existir várias da mesma espécie.
7. **Supremo Grimórix:** o leão alado de grimório que Ozne criou primeiro. **Único** (1 por save), só ganho
   ao vencer Ozne na batalha final, ~10% acima das lendárias, não troca, não gera filhote.
   Golpe exclusivo: **Página Final** (feitiço no elemento mais forte contra o alvo; as cartas do time
   não gastam mana naquele turno).
8. **Nada de propriedade intelectual de terceiros:** as referências serviram só para o papel das criaturas,
   nunca para o visual. Uma arte que lembrava personagem conhecido (Galhito) foi descartada e redesenhada.

## Ordem sugerida (Fase H)
1. **H1 Cadastro:** todas as espécies das duas fichas em `especies.json`, com arte, evolução, classe, sexo e
   `aprende` coerente com o elemento (use os golpes que já existem até a H3). Bestiário mostra todas.
2. **H2 Sexo e Cintilantes:** sorteio de sexo, arte fêmea, ♂/♀; Cintilantes com shader, chance e marca.
3. **H3 Golpes:** expansão de golpes e estados, golpes de classe, assinaturas, golpes das lendárias e do supremo.
   Rodar as 300 batalhas simuladas antes e depois (diferença máxima de 5 pontos na taxa de vitória).
4. **H4 Combos de espécie e de classe** junto das sinergias e convergências que já existem.
5. **H5 Aprendizes** (níveis 30/38/45).
6. **H6 Raids** com desvio por deslize.
7. **H7 Captura com arremesso** e frutas.
8. **H8 Batalha final com Ozne** entregando o Grimórix.

Cada etapa: testes, prints conferidos, `docs/ROADMAP.md` atualizado, commit e push.

---

## Bloco para colar no Claude do PC

```
Leia docs/briefings/PROMPT_COMPLETO_CRIATURAS.md e execute a Fase H na ordem H1 a H8.
Para cada etapa, leia o briefing indicado (batalha-estrategica, golpes-expansao, golpes-lendarios, cintilantes,
raids-aprendizes-captura) e as fichas docs/arte/novas-especies.json e docs/arte/dragoes-novos.json.
Regras: tudo em português; nada de propriedade intelectual de terceiros; save com campos novos sempre com valor
padrão; não mude o balanceamento além do que os briefings pedem e mostre a taxa de vitória das 300 batalhas
antes e depois de mexer em golpes; espécies sem arte ficam com placeholder.
Ao fim de cada etapa: misticos testes, misticos prints, confira os prints, atualize docs/ROADMAP.md, commit e push,
e me diga o que fez e o que falta antes de seguir para a próxima.
```
