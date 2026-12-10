# Roteiro de desenvolvimento

Legenda: ✅ pronto · 🔨 em andamento · ⬜ a fazer

## Fase 0: fundação
- ✅ Documento de design (docs/GDD.md)
- ✅ Questionários 1 a 4 (Q1 respondido; Q2, Q3 e Q4 aguardando respostas)
- ✅ Projeto Godot 4.5 criado, com dados em JSON e regras separadas das telas
- ✅ Testes automáticos (regras de batalha, sistemas, tela)

## Fase 1: núcleo jogável (regras)
- ✅ Tabela de tipos circular com 7 elementos e duplo elemento (×4 / ×0,25)
- ✅ Batalha 3 contra 1: ordem sorteada, golpes, troca, mana, cartas sorteadas e descarte
- ✅ Cartas: fortalecer, enfraquecer, cura, reforço, fusão elemental, aprisionamento
- ✅ Captura com selos (Cobre, Prata e Ouro), 3 tentativas e fuga
- ✅ Mineração: 5 pedras, batidas, Aço Negro fixo por batida, drops, recarga
- ✅ Progressão: XP, nível, fortalecer (Pó Arcano + fragmentos), evolução por espécie
- ✅ Classes do mago, atributos, pontos por nível
- ✅ Ordem da campanha pelo elemento inicial (nêmesis por último)
- ✅ Encontros conforme a Percepção, lendárias só depois do nível 50
- ✅ Save e load (inventário, estábulo, diário)
- ⬜ Efeitos de status (aguardando Q2-18)
- ⬜ Batalha contra magos NPC (3 contra 3, com cartas do inimigo)
- ⬜ Filhotes no estábulo (herança de IV)
- ⬜ Missões (motor de objetivos e recompensas)

## Fase 2: telas
- 🔨 Tela de batalha (versão com arte temporária pronta)
- ✅ Tela de detalhes da criatura (GDD 12.2): arco de nível, PM, IV, Fortalecer, Evoluir, companheiro, estatísticas
- ⬜ Estábulo e coleção (filtros por elemento, PM e IV)
- ⬜ Montagem de deck e álbum de cartas
- ⬜ Bestiário
- ⬜ Diário do Mago (estatísticas)
- ⬜ Menu principal, novo jogo, escolha da criatura inicial com Ozne

## Fase 3: mundo
- ⬜ Mapa do primeiro reino (TileMap), movimento por clique e WASD
- ⬜ Encontros na grama alta
- ⬜ Pedras de mineração no mapa, com animação de picareta
- ⬜ Arbustos de coleta
- ⬜ Névoa de guerra
- ⬜ Vila com NPCs e Ozne (diálogos)
- ⬜ Casa do jogador

## Fase 4: conteúdo
- ⬜ Criaturas reais (a partir das fichas do Q3)
- ⬜ Arte final (estilo definido no Q2)
- ⬜ 7 reinos, guardiões e a Ordem do Eclipse
- ⬜ Campanha completa e confronto com Ozne

## Fase 5: polimento e plataformas
- ⬜ Sons e música
- ⬜ Exportação para PC
- ⬜ Versão para celular (controles de toque e interface maior)
- ⬜ Multiplayer (futuro, com servidor)
