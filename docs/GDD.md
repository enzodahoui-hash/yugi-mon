# Documento de Design do Jogo — v0.2
*(nome do jogo: a definir)*

Este documento consolida as respostas do Questionário 1 e as revisões da v0.2. Itens marcados com são sugestões minhas que precisam da sua aprovação. Itens marcados com **[EM ABERTO]** ainda precisam de decisão.

---

## 0. Origem: o anime
O jogo é a adaptação de um **anime original** (a ser criado). O jogo e o anime
compartilham o mesmo universo, os mesmos personagens e a mesma linha do tempo.
- **Premissa:** o protagonista é uma **criança órfã** que entra numa **escola de
  magia**. A magia do universo existe de duas formas: **cartas** (feitiços) e
  **criaturas invocadas** (Místicos).
- **Arco do protagonista:** ele cresce de verdade ao longo do jogo. A cada faixa
  de nível muda a idade, a aparência e o papel na escola, até a formatura e a
  vida adulta de mago (veja 2.2).
- **Todos os magos são órfãos.** As escolas acolhem crianças sem família; isso é
  parte do mistério do mundo (pista ligada a Ozne: veja Q5).

## 1. Visão geral
- **Gênero:** RPG 2D de mundo aberto, com coleção de criaturas, batalha por turnos e cartas mágicas.
- **Fantasia central:** você é um aprendiz de mago que explora reinos, minera, captura criaturas místicas, monta um deck de cartas e sobe de classe até se tornar um mago experiente.
- **Visual:** RPG clássico visto de cima, com uma leve perspectiva. É simples, para o movimento ficar leve.
- **Plataforma:** primeiro PC (navegador), com a arquitetura preparada para celular e multiplayer no futuro.
- **Modo:** single player por enquanto.

## 2. Universo e história
- **Mundo:** totalmente inventado e dividido em **reinos**.
- **Tom:** mistura de aventura e fantasia épica, com uma reviravolta sombria.
- **Ozne:** o mago mentor que recebe o jogador, explica o jogo (tutorial) e conduz a missão principal.
  - **Como age:** é um mentor misterioso. Aparece do nada, ajuda com conselhos e enigmas e some. **Nunca luta** contra os inimigos: só orienta.
  - **Segredo:** Ozne criou as criaturas místicas e é o líder oculto do lado malvado do mundo. Ele finge ser amigo do jogador o jogo inteiro.
  - **Final:** o jogador enfrenta Ozne para testar a própria força.
- **Ameaça recorrente:** uma organização de magos renegados que ataca o mundo, com membros poderosos e marcantes. O nome sugerido é *Ordem do Eclipse*. Secretamente, ela responde a Ozne.
- **Ameaças crescentes:** ao longo da campanha, o jogador enfrenta ameaças cada vez mais fortes do lado oculto. É isso que faz a dificuldade subir.
- **História:** existe uma campanha principal, mas sem obrigação de terminar. O mundo é aberto, as missões paralelas são opcionais e a dificuldade cresce, obrigando o jogador a se fortalecer.
- **Progressão de classe do mago:** Aprendiz → Iniciado → Conjurador → Mago → Arquimago. Cada classe libera regiões, cartas e capacidade de deck.

### 2.1 Escolas de magia
- **Cada reino tem uma escola de magia**: uma estrutura grande (campus) que é o
  coração da cidade principal do reino.
- **Centro de missões:** o quadro de missões, as aulas (tutoriais), as provas de
  classe e os duelos entre alunos acontecem na escola.
- **Espaços da escola:** salão principal, quadro de missões, salas de aula,
  biblioteca, arena de treino, dormitório/refeitório e a sala do diretor.
- A escola do reino inicial é a **Academia Arcana**. As escolas dos outros reinos
  ficam disponíveis conforme o reino é desbloqueado, cada uma com missões e
  professores do seu elemento.

### 2.2 Crescimento do mago (idade por nível)
O mago do jogador cresce conforme sobe de nível. Faixas propostas:

| Nível | Fase | Papel na escola | Aparência |
|---|---|---|---|
| 1 a 14 | Criança | aluno do 1º ciclo | baixinho, uniforme azul de aluno |
| 15 a 29 | Adolescente | aluno do 2º ciclo | mais alto, uniforme com faixa dourada |
| 30 a 49 | Jovem adulto | **formado** (formatura no nível 30) | altura adulta, manto de mago com capa |
| 50+ | Adulto | mestre | manto roxo e dourado, cajado |

- A **formatura** (nível 30) é um evento da história: libera o casamento e a
  casa própria ampliada.
- As classes do mago (Aprendiz → Arquimago) continuam existindo e acompanham
  essas fases.


## 3. Reinos e mapa
- **Reinos:** Fogo, Água, Floresta, Neve, Pântano, Vento e Pedra.
- **Reino inicial:** o jogador escolhe uma **criatura inicial** (a principal de cada reino), e o reino dela vira a sua terra natal.
- **Ordem da campanha:** depende da escolha inicial. O **último reino** a ser conquistado é o reino que mais vence o tipo escolhido (veja a tabela em 4.5).
  - Exemplo: quem escolhe Fogo termina pelo reino da Água.
- Cada reino tem **espécies típicas** do seu elemento.
- **Desbloqueio:** as regiões se conectam e vão abrindo conforme a campanha avança, da mais fraca para a mais forte.
- **Região de Minas:** uma área dedicada à mineração (ver seção 6).
- **Cidades e vilas:** bem estruturadas, com NPCs, lojas e missões.
- **Movimento:** clicar no ponto de destino ou usar as setas/WASD.
- **Névoa de guerra:** sim. O custo técnico é leve (ver seção 13).

## 4. Criaturas (Místicos)
- **Nome do grupo:** *Místicos*.
- **Quantidade:** cerca de 80 espécies base. Com as evoluções, chega a uns 200.
- **Evolução:** algumas espécies evoluem até 2 vezes e outras não evoluem.
- **Raras de nível 50 ou mais:** espécies sem evolução, muito difíceis de derrotar, que só aparecem a partir do nível 50 do jogador.
- **Lendárias:** só aparecem **depois do nível 50**. Podem surgir em qualquer lugar do mapa, sem seguir a ordem normal de spawn. São muito difíceis de vencer e de capturar, e as cartas do jogador fazem a diferença.
- **Elementos:** um por reino (Fogo, Água, Floresta, Neve, Pântano, Vento e Pedra). **[EM ABERTO]** Raio, Luz, Sombra e outros extras (veja P2).
- **Duplo elemento:** uma criatura pode ter 2 elementos.
- **Habilidades:** normalmente 2. Algumas criaturas têm apenas 1, muito forte. Existe um item para trocar habilidades.
- **Estilo visual:** desenho no estilo "anime de criaturas", mas original e mais trabalhado. Você vai criar parte das criaturas pessoalmente.

### 4.1 Atributos e qualidade
- **Atributos base da espécie:** HP, ATK e DEF, mais o dano de cada habilidade.
- **IV (qualidade individual):** HP, ATK e DEF. de 0 a 15 cada, com uma nota geral de 0% a 100%.
  - O IV é fixo: a mesma criatura mantém o mesmo IV, mas o nível do encontro se ajusta ao jogador.
  - O jogador analisa o IV para decidir qual criatura vale a pena evoluir.
- **Poder:** um número que resume a força da criatura. chamado *PM (Poder Místico)*.
  - Ele aumenta gastando um recurso de fortalecimento, obtido em missões e capturas.
- **Raridade de aparição:** define o quanto a criatura é rara de encontrar, não o quanto é forte. Comum, Incomum, Rara, Épica e Lendária.
- **Estatísticas por criatura:** vitórias, derrotas, batalhas, data e local de captura.

### 4.2 Evolução
- Exige uma **pedra do elemento** da criatura, obtida ao derrotar criaturas daquele elemento ou em missões, **ou** uma **pedra universal**, mais rara e válida para qualquer elemento.
- Também exige **fragmentos da espécie**, obtidos ao capturar e batalhar.
- **Varia por espécie:** algumas pedem só pedra, outras pedem pedra e fragmentos. Espécies mais raras têm requisitos mais difíceis.

### 4.3 Companheiro (buddy)
- O jogador escolhe uma criatura para andar com ele pelo mapa.
- O companheiro ganha nível ao acompanhar o jogador e ao batalhar.

### 4.3.1 Criação (filhotes)
- Na **Creche dos Místicos** (Raiz do Elo), um macho e uma fêmea da mesma linha botam ovos enquanto o mago anda.
  O filhote herda 2 dos 3 IVs dos pais (ver seção 10).

### 4.4 Encontros
- **Como acontecem:** encontros aleatórios ao andar pelas áreas, como nos RPGs clássicos.
  - Dentro do mundo, as criaturas existem "em outro plano" e não aparecem no mapa, mas os magos sentem a presença delas.
- **Percepção:** um atributo do jogador. Quanto maior, mais encontros e mais fortes eles são.
- **Equilíbrio:** a força de uma espécie não depende da região. A diferença está nos tipos e no nível, que se ajusta ao jogador.

### 4.5 Tabela de tipos
Cada elemento vence 2 elementos e perde para outros 2, sem empates mútuos. A roda é Fogo → Floresta → Neve → Pântano → Vento → Água → Pedra → Fogo, e cada um vence os 2 seguintes.

| Elemento | Forte contra | Fraco contra | Último reino da campanha |
|---|---|---|---|
| Fogo | Floresta, Neve | Água, Pedra | Água |
| Floresta | Neve, Pântano | Fogo, Pedra | Pedra |
| Neve | Pântano, Vento | Fogo, Floresta | Fogo |
| Pântano | Vento, Água | Floresta, Neve | Floresta |
| Vento | Água, Pedra | Neve, Pântano | Neve |
| Água | Pedra, Fogo | Pântano, Vento | Pântano |
| Pedra | Fogo, Floresta | Vento, Água | Vento |

- **Multiplicadores:** ×2 contra um tipo vulnerável, ×0,5 contra um tipo resistente.
- **Duplo elemento:** os multiplicadores se multiplicam. Por exemplo, um golpe que é forte contra os dois elementos causa ×4.
- **Ordem da campanha:** o reino natal vem primeiro, depois os reinos que o tipo inicial vence, depois os neutros. O reino "nêmesis" fica por último.

## 5. Batalha
- **Formato:** o jogador escolhe 3 criaturas e enfrenta uma criatura selvagem, um mago NPC ou um chefe.
- **Ordem de turno:** aleatória.
- **Ações no turno:** usar uma habilidade da criatura **ou** trocar de criatura. A carta é uma **ação extra**.
- **Vantagem de tipo:** um multiplicador de dano. O dano aumenta contra um tipo vulnerável e diminui contra um tipo resistente.
- **Itens dentro da batalha:** não podem ser usados. Reviver e cura acontecem só fora do combate.
- **Chefes:** deixam cartas, criaturas especiais e materiais.

### 5.1 Cartas de mago
- **Deck:** o jogador monta um deck. Em cada turno, uma carta é sorteada.
  - Se não quiser a carta sorteada, o jogador pode **descartá-la** e sortear outra automaticamente.
  - A carta descartada não volta naquela batalha.
- **Mana:** cada carta custa mana de acordo com o nível e o impacto. A mana enche a cada turno.
  - começa com 3, ganha +2 por turno e tem máximo de 10.
- **Depois da batalha:** as cartas usadas voltam ao deck. As cartas têm raridade e arte própria e formam um álbum para colecionar.
- **Tipos de carta:**
  - **Fortalecimento:** aumenta ATK, DEF ou velocidade.
  - **Enfraquecimento:** diminui atributos do inimigo.
  - **Reforço:** coloca temporariamente uma criatura extra em campo.
  - **Fusão de elemento:** dá a uma criatura um segundo elemento temporário.
    - Exemplo: Fogo + Raio. Contra Água, o raio dá choque, e o confronto que estava perdido fica equilibrado.
  - **Aprisionamento:** se a criatura for derrotada, vai direto para o inventário (ver 7). É rara, mas acessível.
- **Inimigos da campanha também usam cartas.** Chefes e magos renegados têm decks próprios.
- **Magos rivais (NPCs):** simulam jogadores reais enquanto não existe multiplayer. Têm nome, time, deck e estilo, e ficam mais fortes conforme o jogador avança pelos reinos.
- **Começo do jogo:** quase nenhuma carta. O tutorial ensina o uso, e o jogador vai conseguindo mais cartas aos poucos.
- **Verso das cartas:** um design próprio do jogo, com moldura ornamentada e um símbolo místico central. Ele remete ao clima de jogos de duelo de cartas, sem copiar o verso de nenhum jogo existente.
- **[EM ABERTO]** Limite de cartas por batalha e efeitos de status.

## 6. Mineração
- **Minério principal:** **Aço Negro**, a moeda principal do jogo.
- **Como funciona:** o jogador clica numa pedra de mineração e o personagem bate com uma picareta.
  - Cada batida leva cerca de 7 segundos e dá uma **quantidade fixa** de Aço Negro.
  - Cada batida também tem chance de dar itens extras.
- **Cada pedra tem um número de batidas** (por exemplo, 104/125). Quando chega ao fim, a pedra se esgota e só renasce depois de um tempo de recarga.
- **Tipos de pedra** (os números são para balancear depois):

| Pedra | Tamanho | Onde aparece | Batidas | Aço Negro por batida | Recarga | Chance de item raro |
|---|---|---|---|---|---|---|
| Branca | pequena | região inicial | ~60 | 1 | 5 min | muito baixa |
| Verde | pequena | região inicial | ~90 | 2 | 8 min | baixa |
| Azul | média | regiões médias | ~125 | 4 | 15 min | média |
| Vermelha | grande, muito cobiçada | regiões avançadas | ~190 | 7 | 25 min | alta |
| Amarela | alta, a mais forte | regiões finais e pontos especiais | ~340 | 12 | 30 min | muito alta |

- **Itens que a mineração pode dar:** reviver, poções, pedras de evolução (elementais e universal), materiais raros e cartas.
- **Pontos especiais:** desbloqueáveis e "dignos de batalha": é preciso vencer um guardião para dominá-los.
- **O jogador precisa estar perto** da pedra para minerar.

## 7. Captura
- Ao vencer, a criatura fica **enfraquecida** e o jogador pode tentar capturá-la com um **selo**.
- **A chance de captura depende de:** raridade da criatura, nível do selo e HP restante.
- **Se falhar:** pode tentar de novo. Depois de **3 falhas, a criatura foge**.
  - **Exceção:** se uma carta de Aprisionamento foi usada na batalha, a captura é garantida.
- **Selos:** Cobre, Prata, Ouro, Arcano e Primordial (do mais fraco ao mais forte).

## 8. Itens
- **Poção:** cura uma criatura fora do combate.
- **Reviver:** recupera uma criatura caída, só fora do combate.
- **Selos de captura**
- **Pedras de evolução:** uma para cada elemento, mais a universal.
- **Fragmentos da espécie**
- **Recurso de fortalecimento:** aumenta o PM das criaturas.
- **Item de troca de habilidade**
- **Arbustos de coleta:** pontos de coleta espalhados pelo mapa. Dão **ingredientes** para fabricar poções e itens de reviver mais específicos, além de **itens de atributo**, que aumentam os atributos do mago (ver 9.1).
- **Minérios e materiais diferentes:** também servem para melhorar a casa. Isso será detalhado depois.

## 9. Economia
- **Aço Negro (moeda comum):** vem de mineração, missões, chefes, batalhas e capturas. É usado na loja, na casa e nas melhorias.
- **Moeda rara:** *Essência Arcana*. É escassa e vem de chefes, conquistas e missões grandes. Compra itens valiosos, como cartas raras, a pedra universal e melhorias especiais da casa.

## 9.1 Atributos do mago
O mago fica mais forte por dois caminhos:
- **Pontos** ganhos ao subir de nível e de classe.
- **Itens raros de atributo**, vindos dos arbustos, de chefes e de missões.

| Atributo | O que faz | Exemplo de item que aumenta |
|---|---|---|
| **Percepção** | mais encontros, encontros mais fortes e raros, enxerga pontos de coleta escondidos | Flor da Visão |
| **Arcano** | mais mana máxima e mais mana por turno | Orvalho Arcano |
| **Sabedoria** | deck maior e mais descartes por batalha | Folha Antiga |
| **Vínculo** | mais chance de captura, mais XP para o companheiro, mais chance de filhotes | Raiz do Elo |
| **Vigor** | minera mais rápido e anda mais rápido no mapa | Musgo Rubro |
| **Fortuna** | mais chance de itens raros na mineração e nos arbustos | Trevo Dourado |
| **Liderança** | pequeno bônus de atributos para as criaturas em batalha | Pena do Comando |

## 10. Casa do jogador (base)
- O protagonista é órfão: começa num **quarto pequeno** (cedido pela escola) e
  conquista a própria casa com o tempo.
- É o ponto de retorno quando o jogador é derrotado.
- **Casa personalizável:** o jogador compra móveis e decorações com Aço Negro
  (e itens raros com a moeda escassa) e **posiciona cada um onde quiser** no
  modo Decorar. A disposição fica salva.
- Ela **cresce** com melhorias, liberando cômodos e funções:
  - depósito de itens
  - estábulo (detalhado abaixo)
  - mesa de cartas para montar decks
  - forja para picaretas melhores, que mineram mais rápido
  - cômodos da família (depois do casamento)

### 10.2 Casamento e família (a partir do nível 30)
- Depois da formatura (nível 30), o jogador pode **se casar** com um personagem
  do mundo, após uma sequência de missões de amizade.
- **Família:** o casal pode ter filhos, que crescem com o tempo e moram na casa.
- Detalhes (quem pode casar, o que os filhos fazem, se lutam ou ajudam) estão no
  **Questionário 5**.

### 10.1 Estábulo
- Funciona como uma "bolsa" de criaturas. O estábulo é **melhorado** para caber mais criaturas.
- **Conforto:** criaturas com mais conforto têm mais chance de gerar filhotes e de produzir pequenos bônus.
- **Filhotes:** herdam parte do IV dos pais. Isso dá motivo para procurar e cruzar boas criaturas.
- **Decoração temática:** elementos visuais para o jogador personalizar a casa e o estábulo e se divertir decorando.

## 11. Morte e derrota
- **Derrota na campanha:** o jogador volta para a casa e **não perde itens**.
- **[EM ABERTO]** A ideia da mochila no chão foi suspensa e será reavaliada. Uma alternativa mais leve: no mundo aberto, perder uma parte do Aço Negro que está sendo carregado.

## 12. Missões e registro
- **Tipos de missão:**
  - história principal
  - missões paralelas
  - capturar
  - derrotar chefes
  - minerar
  - explorar
  - entregar itens
  - dominar pontos especiais
  - enfrentar a Ordem do Eclipse
- **Diário do Mago:** registra tudo o que o jogador fez, como capturas, batalhas, minério total, missões concluídas, tempo de jogo e conquistas.

## 12.1 Interface
- Menus **interativos, modernos e chamativos**, com animações suaves, ícones claros e cores fortes por elemento.

### 12.2 Tela da criatura (referência de layout: tela de detalhes estilo jogo de captura mobile)
- **Topo:** a criatura em destaque, sobre um fundo com a cor do elemento dela.
  - Um **arco de progresso** em volta mostra o nível atual em relação ao máximo.
  - O número de **PM** aparece no alto do arco.
  - Há uma **estrela de favorito**.
- **Cartão abaixo:**
  - nome, com opção de dar um apelido
  - barra de HP
  - elemento(s), peso e altura
  - avaliação do IV
- **Recursos:** fragmentos da espécie e recurso de fortalecimento. Inclui o botão **Fortalecer** com o custo visível e o botão **Evoluir** com os requisitos.
- **Extras:**
  - habilidades
  - estatísticas (vitórias, derrotas e batalhas)
  - data e local de captura
  - botão "tornar companheiro"

### 12.3 Tela de combate (referência de layout: batalha em 3ª pessoa estilo jogo de captura mobile)
- **Primeiro plano:** a sua criatura, vista de costas.
- **Ao fundo:** a criatura inimiga, ou o mago inimigo ao lado dela.
- **Painéis no topo:**
  - nome de cada lado, com o PM
  - indicadores do time (3 marcadores, cheios ou apagados conforme o Místico cai)
  - mana atual
- **Barras de HP:** flutuam acima de cada criatura.
- **Parte de baixo:**
  - botões das habilidades
  - a **carta sorteada**, com o custo de mana e os botões "usar" e "descartar"
  - um atalho para trocar de criatura no canto
- **Efeitos:** golpes com animação na cor do elemento, mais textos de "super eficaz" e "pouco eficaz".
- O primeiro protótipo (prototipo/batalha.html) já tem as regras. O visual será migrado para este layout.

## 13. Decisões técnicas
- **Motor: Godot 4.8** com GDScript.
  - É gratuito e próprio para 2D.
  - Exporta para PC (Windows, Linux e Mac), celular (Android e iOS) e navegador.
- **Regras separadas do desenho:** a lógica do jogo (batalha, captura, economia) fica em scripts próprios, sem depender das telas. Isso facilita testar, balancear e, no futuro, levar as regras para um servidor no multiplayer.
- **Dados em arquivos JSON** (pasta `data/`): criaturas, cartas, pedras e missões. Você pode criar e editar criaturas sem mexer no código.
- **Mapa:** TileMapLayer do próprio Godot, dividido por regiões e carregado por partes, para suportar um mapa grande com leveza.
- **Névoa de guerra:** uma grade de "visitado/não visitado" salva junto com o progresso.
- **Save (v1):** arquivo local no computador (`user://`), com backup por exportação.
- **Save (futuro):** salva na nuvem, com conta, quando existir multiplayer.
- **Protótipo HTML (prototipo/batalha.html):** foi um teste rápido das regras. A versão oficial é o projeto Godot.

## 14. Primeira versão jogável (proposta de escopo)
1. Uma região do reino inicial, com uma vila pequena e uma área de mina com pedras brancas e verdes.
2. Ozne dando o tutorial.
3. Cerca de 10 criaturas temporárias de 3 ou 4 elementos.
4. Batalha 3 contra 1 com vantagem de tipo, mana e cerca de 12 cartas.
5. Captura com 2 tipos de selo.
6. Mineração com Aço Negro e drops.
7. Uma casa simples e o save.

---

## Pendências para o Questionário 2
- **P2.** Existem elementos além dos 7 reinos, como Raio, Luz, Sombra ou Arcano? Raio apareceu no exemplo de carta de fusão.
- **P4.** Limite de cartas por batalha e efeitos de status (queimado, congelado, envenenado…).
- **P6.** Estilo de arte: pixel art ou desenho? Como você vai me passar as criaturas que criar?
- **P7.** Nome do jogo, nome do mundo e aprovação dos nomes marcados como.
- **P8.** Aprovar a tabela de tipos (4.5) e os atributos do mago (9.1).
