# Expansão de golpes e efeitos (todas as criaturas)

Gerado por `ferramentas/gerar_golpes_expansao.py`. Dados prontos em `golpes-expansao.json`,
no mesmo formato de `jogo/data/golpes.json`. Não muda os golpes que já existem: só acrescenta.

Resumo:

- **18 estados novos** (o jogo hoje usa 5 nos golpes: queimadura, veneno, congelado, cego, atordoado)
- **46 golpes gerais novos** (6 por elemento e 4 neutros)
- **24 golpes de classe** (dragão, lutador, inseto)
- **49 golpes-assinatura**, um por linha de espécie, aprendido na forma final
- **18 combinações de espécie** e **6 combinações de classe**

## 1. Estados novos

| Estado | O que faz | Como aparece |
|---|---|---|
| Encharcado | Recebe +25% de dano de Neve e de golpes de choque; −10% de velocidade. | gotas pingando |
| Enraizado | Não pode ser trocado e perde a esquiva; −20% de velocidade. | raízes nos pés |
| Sangramento | Perde 5% do HP por turno; dobra se usar golpe corpo a corpo. | marcas vermelhas |
| Paralisia | 25% de chance de perder a ação no turno. | faíscas amarelas |
| Sono | Perde as ações até levar dano ou passar 2 turnos. | Zzz flutuando |
| Confusão | 30% de chance de acertar a si mesmo com metade do poder. | estrelinhas girando |
| Medo | ATK −25% e não usa golpes de carga. | gota de suor e tremor |
| Marcado | Recebe +25% de dano de todos os golpes. | alvo vermelho no chão |
| Maldição | Curas viram dano pela metade do valor. | névoa roxa |
| Enlameado | Precisão −25%. | manchas de lama |
| Provocado | Só pode atacar quem o provocou. | veia de raiva |
| Reflexo | Devolve 30% do dano recebido ao atacante. | brilho espelhado |
| Fúria | ATK +40%, DEF −25%. | aura vermelha |
| Foco | O próximo golpe é crítico garantido. | olhos brilhando |
| Barreira elemental | Anula o próximo golpe de um elemento escolhido. | escudo da cor do elemento |
| Petrificado | DEF +60%, mas perde 1 ação. | corpo cinza de pedra |
| Carga | O próximo golpe de Água ou Vento causa +50%. | faíscas em volta |
| Névoa | 50% de esquiva por 1 turno. | corpo meio transparente |

Interações de elemento (deixam a batalha mais estratégica):

- **Encharcado + golpe de Neve** → +25% (e Avalanche Branca +50%).
- **Encharcado + golpe de Vento com choque** → +50% (Raio da Tempestade, Tempestade Viva).
- **Enraizado + Chão de Lava** → dano dobrado.
- **Envenenado + Lodo Eterno** → dano dobrado.
- **Carga** guarda energia para o próximo golpe de Água ou Vento (+50%).

## 2. Golpes gerais novos

| Golpe | Elemento | Poder | Faixa | Efeito |
|---|---|---|---|---|
| Cinza Cegante | fogo | 40 | basico | Nuvem de cinza: 40% de deixar o alvo enlameado. |
| Brasa Teimosa | fogo | 58 | medio | Queima por mais tempo: 40% de queimadura por 4 turnos. |
| Fúria Vulcânica | fogo | 30 | medio | O usuário entra em Fúria por 3 turnos. |
| Chão de Lava | fogo | 62 | medio | Lava sobe do chão; quem estiver Enraizado leva o dobro. |
| Erupção Tardia | fogo | 110 | forte | Carrega 1 turno e explode; ignora escudo. |
| Sol Poente | fogo | 90 | forte | Mais forte quanto menos HP o alvo tiver (até +50%). |
| Névoa Salgada | agua | — | medio | O usuário fica em Névoa (50% de esquiva) por 1 turno. |
| Onda Encharcante | agua | 55 | medio | Deixa o alvo Encharcado por 3 turnos. |
| Redemoinho | agua | 45 | medio | Prende o alvo: Enraizado por 2 turnos. |
| Gota Espelho | agua | — | medio | Reflexo por 2 turnos. |
| Pressão Abissal | agua | 95 | forte | Esmaga: −20% de DEF no alvo por 3 turnos. |
| Chuva de Maré | agua | 70 | forte | Cura 25% do dano causado ao time inteiro. |
| Pólen Sonolento | floresta | — | medio | 60% de fazer o alvo dormir. |
| Raízes Presas | floresta | 40 | basico | Enraiza o alvo por 3 turnos. |
| Espinho Marcador | floresta | 35 | basico | Marca o alvo por 2 turnos. |
| Casca Grossa | floresta | — | medio | DEF +40% por 3 turnos e cura 10%. |
| Seiva Curativa | floresta | — | medio | Cura 30% de um aliado. |
| Árvore Desaba | floresta | 105 | forte | Uma árvore inteira cai; 30% de atordoar. |
| Sopro Gélido | neve | 48 | medio | Velocidade do alvo −30% por 3 turnos. |
| Chuva de Pingentes | neve | 18 | medio | 3 a 5 acertos; cada um pode causar sangramento (10%). |
| Espelho de Gelo | neve | — | medio | Barreira contra o próximo golpe de Fogo ou Água. |
| Nevasca Cega | neve | 55 | medio | 40% de cegar. |
| Zero Absoluto | neve | 100 | forte | Congela com 35% de chance; o usuário perde 1 turno depois. |
| Avalanche Branca | neve | 85 | forte | Mais forte se o alvo estiver Encharcado (+50%). |
| Lama Grudenta | pantano | 42 | basico | Enlameia o alvo por 3 turnos. |
| Gás do Brejo | pantano | 30 | medio | 50% de confusão. |
| Miasma | pantano | 50 | medio | Veneno forte (8%) e Maldição por 2 turnos. |
| Boca do Atoleiro | pantano | 75 | forte | Engole o alvo: Enraizado e −20% de velocidade. |
| Sanguessuga | pantano | 55 | medio | Drena 50% do dano causado. |
| Lodo Eterno | pantano | 95 | forte | Dobra o dano se o alvo estiver envenenado. |
| Rajada Ensurdecedora | vento | 45 | medio | 40% de medo. |
| Vento Cortante | vento | 50 | medio | 30% de sangramento; alta chance de crítico. |
| Ciclone Puxador | vento | 40 | basico | Tira escudos e buffs de DEF do alvo. |
| Estática | vento | 35 | basico | 30% de paralisia e o usuário ganha Carga. |
| Raio da Tempestade | vento | 100 | forte | Dano +50% em alvo Encharcado; 20% de paralisia. |
| Olho do Furacão | vento | — | medio | Age primeiro por 3 turnos e ganha Foco. |
| Pele de Pedra | pedra | — | medio | Petrifica a si mesmo: DEF +60%, perde 1 ação. |
| Estilhaço | pedra | 22 | medio | 2 a 4 acertos, 20% de sangramento. |
| Provocação Rochosa | pedra | 20 | basico | Provoca o alvo por 2 turnos. |
| Terremoto | pedra | 90 | forte | Atinge todos os inimigos em campo; não acerta quem voa. |
| Meteorinho | pedra | 75 | forte | Cai do céu: 30% de atordoar. |
| Cristal Espelho | pedra | — | medio | Reflexo de 40% por 2 turnos. |
| Olhar Firme | neutro | — | basico | Ganha Foco: próximo golpe é crítico. |
| Grito de Guerra | neutro | — | medio | Time inteiro ATK +15% por 3 turnos. |
| Troca Rápida | neutro | 30 | basico | Ataca e troca de lugar com um aliado no mesmo turno. |
| Proteger | neutro | — | medio | Anula todo dano neste turno; falha se usado 2 vezes seguidas. |

## 3. Golpes de classe

### Dragao

Só dragões aprendem. Os Sopros deixam o dragão atacar com qualquer elemento, que é a marca da classe.

| Golpe | Elemento | Poder | Efeito |
|---|---|---|---|
| Sopro Ígneo | fogo | 70 | Sopro de dragão: 30% de queimadura. |
| Sopro Abissal | agua | 70 | Sopro de dragão: deixa Encharcado. |
| Sopro Verdejante | floresta | 70 | Sopro de dragão: drena 30%. |
| Sopro Glacial | neve | 70 | Sopro de dragão: 20% de congelar. |
| Sopro Pantanoso | pantano | 70 | Sopro de dragão: veneno. |
| Sopro de Tempestade | vento | 70 | Sopro de dragão: 25% de paralisia. |
| Sopro Rochoso | pedra | 70 | Sopro de dragão: −15% DEF. |
| Rugido Ancestral | neutro | — | Todos os inimigos com Medo por 2 turnos. |
| Dança Dracônica | neutro | — | ATK e velocidade +25% por 3 turnos. |
| Escamas Reluzentes | neutro | — | Barreira elemental contra o último elemento que o atingiu. |
| Cauda Martelo | neutro | 80 | Golpe de cauda: 30% de atordoar. |
| Mergulho Celeste | vento | 115 | Sobe no turno 1 (não pode ser atingido) e mergulha no turno 2. |

### Lutador

Só lutadores aprendem. Golpes físicos, muitos com combo: cada golpe de lutador seguido aumenta +10% o próximo.

| Golpe | Elemento | Poder | Efeito |
|---|---|---|---|
| Jab Rápido | neutro | 30 | Nunca erra; age primeiro. |
| Gancho | neutro | 60 | 30% de atordoar. |
| Chute Giratório | neutro | 65 | Alta chance de crítico. |
| Agarrão | neutro | 55 | Enraiza o alvo (não foge, sem esquiva) por 2 turnos. |
| Contra-ataque | neutro | — | Se for atingido por corpo a corpo neste turno, devolve o dobro. |
| Concentração | neutro | — | Foco e ATK +20% por 2 turnos. |
| Rajada de Punhos | neutro | 15 | 4 a 6 socos. |
| Golpe Final | neutro | 120 | Só pode ser usado se o alvo estiver abaixo de 30% do HP. |

### Inseto

Só insetos sem evolução aprendem. Compensam com golpes rápidos e efeitos fortes.

| Golpe | Elemento | Poder | Efeito |
|---|---|---|---|
| Enxame | neutro | 12 | 5 a 8 acertos pequenos. |
| Ferrão Paralisante | neutro | 45 | 50% de paralisia. |
| Muda de Casca | neutro | — | Remove todos os estados ruins e cura 20%. |
| Voo Zumbido | vento | 50 | Age primeiro e 30% de confusão. |

## 4. Golpe-assinatura de cada linha

Cada linha de espécie tem um golpe só dela, aprendido quando chega na **forma final** (linhas sem evolução
aprendem no nível 30). Exclusivo: nenhum item ensina para outra espécie. Recarga de 2 turnos.

| Forma final | Golpe | Elemento | Poder | Efeito | Animação |
|---|---|---|---|---|---|
| brasoberano | **Coroa de Brasas** | fogo | 100 | Queima 3 turnos e o time ganha +15% ATK. | coroa de fogo sobre o usuário e raio em leque |
| glaciomar | **Maré Congelante** | agua | 100 | Encharca e 30% de congelar. | onda que congela no ar e despenca |
| silvanteon | **Bosque Sagrado** | floresta | 95 | Cura o time 15% e enraíza o alvo. | árvores brotam em volta da arena |
| monturrak | **Montanha Viva** | pedra | 105 | Petrifica a si mesmo depois do golpe (DEF +60%). | uma montanha sobe embaixo do alvo |
| ciclonarca | **Ciclone Rei** | vento | 100 | Tira escudos e buffs; 30% de confusão. | tornado gigante atravessa a tela |
| nevascor | **Inverno Eterno** | neve | 100 | Muda o clima para Nevasca por 3 rodadas. | a arena vira tempestade de neve |
| mangrakor | **Manguezal Faminto** | pantano | 100 | Veneno e enraizado; drena 30%. | raízes de mangue saem da lama |
| fornatatu | **Bola de Magma** | fogo | 95 | Enrola-se e rola: cada vez que usar seguido, +25% de dano. | tatu vira bola incandescente e quica |
| guarabraseiro | **Uivo do Cerrado** | fogo | 95 | Queima e Medo em todos os inimigos. | uivo que incendeia o capim da arena |
| lumefogo | **Lanterna da Noite** | fogo | 85 | Cega 2 turnos e o usuário ganha Foco. | luz forte que pisca 3 vezes |
| asavulpe | **Rabo de Cometa** | fogo | 95 | Atravessa a arena: age primeiro e ignora esquiva. | rastro de fogo como cometa |
| rubroclavo | **Clava Vulcânica** | fogo | 110 | Atordoa 40% e quebra escudo. | a cauda em brasa desce como martelo |
| botareu | **Canto do Boto** | agua | 85 | Confusão em todos os inimigos e cura o time 10%. | ondas rosas de som |
| carapacal | **Pinça Esmagadora** | agua | 100 | Enraíza e −25% DEF. | pinça gigante fecha no alvo |
| medusar | **Véu Urticante** | agua | 80 | Paralisia 40% e veneno. | tentáculos de luz caem sobre o alvo |
| musgareu | **Sono da Floresta** | floresta | 70 | Faz dormir todos os inimigos (50%) e cura 20%. | musgo e flores cobrem a arena |
| tucanopla | **Bico Tropical** | floresta | 100 | Crítico alto e Marca o alvo. | bico colorido brilhando em mergulho |
| mantifolha | **Lâminas de Folha** | floresta | 22 | 4 a 6 cortes, sangramento. | folhas afiadas em X |
| corujaurora | **Asas da Aurora** | neve | 95 | Cura o time 15% e cega os inimigos. | aurora colorida desce do céu |
| lebrevasta | **Salto Nevado** | neve | 90 | Age primeiro e 30% de congelar. | salto altíssimo e queda com nuvem de neve |
| morsaglacio | **Presas de Iceberg** | neve | 105 | Sangramento e −20% velocidade. | presas de gelo enormes |
| cururei | **Coaxo Real** | pantano | 90 | Medo e veneno em todos. | ondas de som verdes e gotas de veneno |
| sucuriao | **Abraço Constritor** | pantano | 100 | Enraíza 3 turnos e dano extra a cada turno preso. | cobra enrola o alvo |
| libelodo | **Voo Rasante** | pantano | 80 | Age primeiro, sempre acerta. | rastro azul em zigue-zague |
| colibrelio | **Mil Batidas** | vento | 12 | 6 a 10 bicadas, cada uma pode queimar. | o beija-flor vira borrão de fogo |
| noctivento | **Eco da Noite** | vento | 85 | Cega e Confunde. | anéis de som roxos |
| vendarisco | **Vendaval Planado** | vento | 95 | Sobe no vento e mergulha; ignora barreira. | esquilo some e desce em espiral |
| jabutita | **Casco Montanha** | pedra | — | DEF +80% por 3 turnos e Reflexo 30%. | casco cresce e vira montanha |
| tamandurocha | **Língua de Rocha** | pedra | 90 | Puxa o alvo: Marca e −20% DEF. | língua comprida de pedra |
| escarabrilho | **Rolo de Sol** | pedra | 85 | Rola uma bola de fogo e pedra: queimadura e atordoar 20%. | bola dourada rolando |
| vulcassoco | **Soco Vulcão** | fogo | 110 | Queima e quebra escudo. | punho de magma explode em coluna |
| titamurro | **Queda de Montanha** | pedra | 110 | Agarra e derruba: atordoa 40%. | titã ergue o alvo e bate no chão |
| maregolpe | **Chute Maremoto** | agua | 100 | Encharca e age primeiro. | chute giratório levanta onda |
| carvalhaco | **Palma da Floresta** | floresta | 95 | Empurra: o alvo perde a próxima ação 30% e o usuário cura 15%. | palma aberta solta folhas em leque |
| gelochute | **Lâmina de Inverno** | neve | 100 | Sangramento e congelar 20%. | chute voador com rastro de gelo |
| capivarao | **Resgate das Águas** | agua | 90 | Cura o time 25% e Encharca os inimigos. | onda calma carrega os aliados |
| trimoreal | **Mordida Tripla** | pantano | 35 | Exatamente 3 mordidas, cada uma de um elemento (pântano, água, veneno). | três cabeças mordem em sequência |
| mantarau | **Lança-Filhotes** | vento | 30 | 2 filhotes voam como flechas e voltam: 2 acertos e Marca. | filhotes de arraia disparados |
| martelorroc | **Jato Sônico** | pedra | 115 | Age primeiro; o estrondo dá Medo. | o dragão some e o estrondo chega depois |
| jacarirrei | **Rolo da Morte** | fogo | 110 | Enraíza e queima. | jacaré gira com o alvo na boca |
| pangolaco | **Torre Blindada** | pedra | — | Escudo de 40% do HP e Reflexo 30%. | escamas se fecham como torre |
| urubrasal | **Chama Violeta** | fogo | 110 | Queimadura que dobra de dano no 3º turno. | fogo violeta em espiral |
| teiurax | **Corrida Ancestral** | floresta | 100 | Age primeiro e todos os aliados ganham velocidade. | corrida tão rápida que vira borrão verde |
| trovaque | **Tempestade Viva** | agua | 110 | Paralisia 30% em todos e +50% em alvo Encharcado. | raios caem por toda a arena |
| geodraco | **Prisma Cortante** | pedra | 100 | Sangramento e Reflexo para o usuário. | luz quebra em 7 raios de cristal |
| abissomante | **Luz Hipnótica** | agua | 90 | Sono 50% e Marca. | a lanterna gira e a tela escurece |
| rabiolorde | **Rabiola de Fogo** | vento | 95 | 3 cortes da rabiola, cada um pode queimar. | rabiola em chamas chicoteia |
| templodraco | **Ruína Desperta** | pedra | 105 | Pilares caem; o time ganha Barreira. | colunas do templo despencam |
| eclipsar | **Eclipse Total** | pantano | 110 | Cega todos e aplica Maldição. | o sol negro cobre a arena |

## 5. Combinações de espécie

Quando as duas espécies estão em campo juntas (qualquer forma da linha), aparece o botão de **golpe em dupla**.
Usa a ação dos dois no turno e gasta o medidor de convergência como os combos que já existem.
Cada forma acima da 1ª soma +10% ao poder. Pensado para a batalha estratégica 3x3.

| Dupla | Golpe | Elemento | Poder | Efeito | Animação |
|---|---|---|---|---|---|
| brasoberano + fornatatu | **Fornalha Rolante** | fogo | 140 | Queima todos e quebra escudos. | o tatu vira bola de fogo e é chutado pela raposa |
| guarabraseiro + asavulpe | **Matilha de Fogo** | fogo | 140 | Medo e queimadura em todos. | lobo e raposa correm em círculo de fogo |
| botareu + capivarao | **Rio Encantado** | agua | 130 | Cura 30% o time e encharca os inimigos. | rio rosa e verde atravessa a arena |
| carapacal + morsaglacio | **Iceberg Blindado** | neve | 140 | Escudo no time e congela 30%. | pinça ergue um iceberg e a morsa o empurra |
| musgareu + jabutita | **Ilha Viva** | floresta | 130 | Time ganha DEF +40% e regenera 10% por 3 turnos. | as costas dos dois viram uma ilha florida |
| tucanopla + colibrelio | **Revoada Tropical** | vento | 140 | 8 a 12 bicadas coloridas. | bando de aves cruza a tela |
| corujaurora + constelobo | **Noite Polar** | neve | 160 | Cega todos e o time ganha Foco. | céu estrelado com aurora |
| sucuriao + cururei | **Predador do Brejo** | pantano | 140 | Enraíza e envenena forte. | sapo prende com a língua e a cobra enrola |
| noctivento + eclipsar | **Asas da Meia-Noite** | pantano | 150 | Maldição e confusão em todos. | morcegos e sombra cobrem tudo |
| tamandurocha + escarabrilho | **Formigueiro Dourado** | pedra | 130 | Marca e sangramento. | chão abre e cospe pedras douradas |
| lebrevasta + vendarisco | **Corrida do Vento Branco** | neve | 130 | Os dois agem primeiro por 2 turnos. | dois borrões branco e azul em zigue-zague |
| vulcassoco + titamurro | **Dupla Pancada** | pedra | 160 | Atordoa 50% e quebra escudo. | um segura o alvo, o outro soca |
| maregolpe + gelochute | **Chute Glacial Duplo** | neve | 150 | Congela 40%. | dois chutes giratórios em X de água e gelo |
| carvalhaco + silvanteon | **Bosque Marcial** | floresta | 140 | Cura o time 20% e enraíza. | o monge e o cervo fazem as árvores lutarem |
| trovaque + medusar | **Tempestade Elétrica do Mar** | agua | 150 | Paralisia em todos e dano dobrado em Encharcados. | água-viva acende e o dragão solta os raios |
| rabiolorde + ciclonarca | **Festa no Céu** | vento | 150 | Tira buffs e queima. | pipas de fogo no meio do tornado |
| templodraco + cronocasco | **Era Antiga** | pedra | 170 | O inimigo perde a ação e o time cura 20%. | templo e ampulheta brilham juntos |
| heptarion + *dragao | **Revoada Dracônica** | neutro | 180 | Golpe com o elemento mais forte contra o alvo. | o dragão lendário lidera uma revoada |

### Combinações de classe (valem para qualquer espécie da classe)

| Quando | Golpe | Efeito |
|---|---|---|
| 2 dragões em campo | **Sopro Duplo** | Os dois sopram juntos: poder 140 no melhor elemento de cada um. |
| dragão + lutador | **Montaria de Guerra** | O lutador salta das costas do dragão: poder 150 e atordoa 30%. |
| 2 lutadores em campo | **Combo de Arena** | Cada golpe de lutador soma +15% ao próximo, até +60%. |
| 2 insetos em campo | **Enxame Duplo** | 10 a 14 acertos pequenos. |
| macho e fêmea da mesma espécie | **Laço de Família** | O próximo golpe de qualquer um dos dois tem +25% e cura 10%. |
| mesma linha, formas diferentes | **Mestre e Aprendiz** | A forma menor ganha +30% de ATK enquanto a maior estiver em campo. |

## Pedido para o Claude do PC

```
Leia docs/briefings/golpes-expansao.md e implemente a expansão de golpes (só acrescentar, nada removido):
1. Os estados novos em batalha.gd, cada um com ícone e cor no painel da criatura e teste.
2. Os golpes gerais e de classe de docs/briefings/golpes-expansao.json em jogo/data/golpes.json, e distribua
   em 'aprende' de cada espécie conforme o elemento (dragões aprendem os Sopros de todos os elementos).
3. Os golpes-assinatura, ligados à forma final de cada linha (cadastre as espécies novas que faltam).
4. As combinações de espécie e de classe junto das sinergias/convergências que já existem.
5. Animação por tipo de golpe em efeitos_batalha; as assinaturas e combos com animação própria.
6. Rode as 300 batalhas simuladas antes e depois e me mostre a taxa de vitória; ajuste poder se passar de 5 pontos.
7. misticos testes, misticos prints, commit e push.
```
