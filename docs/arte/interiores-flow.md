# Interiores: pedidos para o Google Flow

Gerado por `ferramentas/gerar_interiores_doc.py`. Plano de jogo: `docs/briefings/interiores.md`.

## Como usar

1. Gere no Google Flow, um pedido por vez. As cascas de sala saem em 16:9; as folhas de móveis em 1:1.
2. Casca = só a sala vazia (chão, paredes, janelas). Os móveis vêm das folhas 3x3 com fundo verde #00FF00, separados, para o jogo ordenar a profundidade e deixar o jogador andar atrás e na frente deles.
3. Comece pela Escola do Fogo (saguão, sala e pátio) e pelas 3 folhas de móveis comuns: é o modelo que o Claude do PC monta primeiro.
4. Para as outras 6 escolas, anexe a casca do Fogo já pronta e peça 'same layout, new theme' para manter a mesma planta.
5. Me mande as imagens aqui com o nome do pedido; eu converto e envio ao GitHub.

## Móveis comuns

3 folhas de 9 móveis usadas em todas as escolas

### Móveis da escola (1/3)

Folha comum a todas as escolas (a cor de madeira e metal fica neutra para servir a todos os reinos).

Arquivo: `obj_int_escola_1_*.png` → `misticos cenario moveis imagem.png escola_1 <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: student desk with an open book, student chair, teacher's desk with a crystal ball, tall bookshelf full of books, short bookshelf with scrolls, standing rune blackboard on wheels, globe of the seven kingdoms on a stand, potted magic plant, wooden bench.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Móveis da escola (2/3)

Folha comum a todas as escolas (a cor de madeira e metal fica neutra para servir a todos os reinos).

Arquivo: `obj_int_escola_2_*.png` → `misticos cenario moveis imagem.png escola_2 <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: alchemy table with flasks, bubbling cauldron, shelf of colorful potions, ingredient barrels, herb drying rack, pedestal with a floating crystal, bunk bed with a quilt, wooden wardrobe, round rug with a rune pattern.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Móveis da escola (3/3)

Folha comum a todas as escolas (a cor de madeira e metal fica neutra para servir a todos os reinos).

Arquivo: `obj_int_escola_3_*.png` → `misticos cenario moveis imagem.png escola_3 <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: mission board with pinned notes, trophy cabinet, armillary sphere, stack of old books, reading lectern with a big book, magic lamp post, training dummy made of straw, rack with practice wands, notice stand.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

## Escola do Fogo

Prof. Brann · saguão, sala, pátio de duelos, ginásio e móveis do tema

### Escola do Fogo: Saguão

Casca 40x22 tiles. Professor da escola: Prof. Brann.

Arquivo: `int_fogo_saguao.png` → `misticos cenario sala imagem.png int_fogo_saguao 40 22`

```
Pixel-art RPG interior: the GRAND ENTRANCE HALL of a magic school: a wide hall with a central rune circle in the floor, a large statue niche of the element's guardian creature on the back wall, two staircases going up at the back corners, a mission board alcove on the back wall. Theme: fogo element school. Materials and colors: black obsidian floor tiles with thin glowing orange lava cracks, dark red-brown brick walls, polished brass trims, crimson banners. Built-in fixtures: huge forge fireplace, iron braziers on the walls, dragon head statues carved in the wall, arched windows showing a volcano. Lighting: warm orange light. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola do Fogo: Sala de aula / biblioteca / laboratório

Casca 26x15 tiles. Professor da escola: Prof. Brann.

Arquivo: `int_fogo_sala.png` → `misticos cenario sala imagem.png int_fogo_sala 26 15`

```
Pixel-art RPG interior: a CLASSROOM of a magic school: back wall with a big slate blackboard area and tall windows, wooden floor area for desks, wall bookshelves built into the side walls (this same shell is reused for the library, the alchemy lab and the teacher's office). Theme: fogo element school. Materials and colors: black obsidian floor tiles with thin glowing orange lava cracks, dark red-brown brick walls, polished brass trims, crimson banners. Built-in fixtures: huge forge fireplace, iron braziers on the walls, dragon head statues carved in the wall, arched windows showing a volcano. Lighting: warm orange light. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola do Fogo: Pátio de duelos

Casca 40x22 tiles. Professor da escola: Prof. Brann.

Arquivo: `int_fogo_patio.png` → `misticos cenario sala imagem.png int_fogo_patio 40 22`

```
Pixel-art RPG interior: an INDOOR DUELING COURT of a magic school: a large rectangular battle floor in the middle with a glowing 3x3 + 3x3 battle grid painted on it (two facing squares of 3x3 tiles), low stone benches for students along the side walls, the element's banners hanging from the back wall, a judge's balcony on the back wall. Theme: fogo element school. Materials and colors: black obsidian floor tiles with thin glowing orange lava cracks, dark red-brown brick walls, polished brass trims, crimson banners. Built-in fixtures: huge forge fireplace, iron braziers on the walls, dragon head statues carved in the wall, arched windows showing a volcano. Lighting: warm orange light. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Ginásio de batalha do reino (fogo)

Casca 40x22 tiles. Onde acontece a Liga do Reino.

Arquivo: `int_fogo_arena.png` → `misticos cenario sala imagem.png int_fogo_arena 40 22`

```
Pixel-art RPG interior: the BATTLE GYM of the kingdom: a big arena floor in the middle with a glowing battle grid of two facing 3x3 squares, a raised stone border around the arena, tiered audience stands on the back wall and the upper corners, the champion's throne balcony at the center of the back wall, giant element banners, entrance corridor at the bottom. Theme: fogo element school. Materials and colors: black obsidian floor tiles with thin glowing orange lava cracks, dark red-brown brick walls, polished brass trims, crimson banners. Built-in fixtures: huge forge fireplace, iron braziers on the walls, dragon head statues carved in the wall, arched windows showing a volcano. Lighting: warm orange light. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola do Fogo: móveis do tema

Folha 3x3 com fundo verde, só com peças deste elemento.

Arquivo: `obj_int_fogo_*.png` → `misticos cenario moveis imagem.png fogo <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: iron brazier with flames, obsidian dragon statue, lava fountain basin, anvil, crimson banner on a pole, brass lantern, basket of fire crystals, red cushioned chair, burning candle stand. Theme colors: black obsidian floor tiles with thin glowing orange lava cracks, dark red-brown brick walls, polished brass trims, crimson banners.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

## Escola da Água

Profa. Maré · saguão, sala, pátio de duelos, ginásio e móveis do tema

### Escola da Água: Saguão

Casca 40x22 tiles. Professor da escola: Profa. Maré. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_agua_saguao.png` → `misticos cenario sala imagem.png int_agua_saguao 40 22`

```
Pixel-art RPG interior: the GRAND ENTRANCE HALL of a magic school: a wide hall with a central rune circle in the floor, a large statue niche of the element's guardian creature on the back wall, two staircases going up at the back corners, a mission board alcove on the back wall. Theme: água element school. Materials and colors: white marble floor with turquoise mosaic tiles, pale blue walls, silver trims, deep blue banners with wave symbols. Built-in fixtures: indoor water channels along the walls, a wall fountain, shell-shaped wall lamps, round windows showing the sea, coral decorations. Lighting: cool aqua light with soft water reflections. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Água: Sala de aula / biblioteca / laboratório

Casca 26x15 tiles. Professor da escola: Profa. Maré. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_agua_sala.png` → `misticos cenario sala imagem.png int_agua_sala 26 15`

```
Pixel-art RPG interior: a CLASSROOM of a magic school: back wall with a big slate blackboard area and tall windows, wooden floor area for desks, wall bookshelves built into the side walls (this same shell is reused for the library, the alchemy lab and the teacher's office). Theme: água element school. Materials and colors: white marble floor with turquoise mosaic tiles, pale blue walls, silver trims, deep blue banners with wave symbols. Built-in fixtures: indoor water channels along the walls, a wall fountain, shell-shaped wall lamps, round windows showing the sea, coral decorations. Lighting: cool aqua light with soft water reflections. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Água: Pátio de duelos

Casca 40x22 tiles. Professor da escola: Profa. Maré. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_agua_patio.png` → `misticos cenario sala imagem.png int_agua_patio 40 22`

```
Pixel-art RPG interior: an INDOOR DUELING COURT of a magic school: a large rectangular battle floor in the middle with a glowing 3x3 + 3x3 battle grid painted on it (two facing squares of 3x3 tiles), low stone benches for students along the side walls, the element's banners hanging from the back wall, a judge's balcony on the back wall. Theme: água element school. Materials and colors: white marble floor with turquoise mosaic tiles, pale blue walls, silver trims, deep blue banners with wave symbols. Built-in fixtures: indoor water channels along the walls, a wall fountain, shell-shaped wall lamps, round windows showing the sea, coral decorations. Lighting: cool aqua light with soft water reflections. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Ginásio de batalha do reino (agua)

Casca 40x22 tiles. Onde acontece a Liga do Reino. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_agua_arena.png` → `misticos cenario sala imagem.png int_agua_arena 40 22`

```
Pixel-art RPG interior: the BATTLE GYM of the kingdom: a big arena floor in the middle with a glowing battle grid of two facing 3x3 squares, a raised stone border around the arena, tiered audience stands on the back wall and the upper corners, the champion's throne balcony at the center of the back wall, giant element banners, entrance corridor at the bottom. Theme: água element school. Materials and colors: white marble floor with turquoise mosaic tiles, pale blue walls, silver trims, deep blue banners with wave symbols. Built-in fixtures: indoor water channels along the walls, a wall fountain, shell-shaped wall lamps, round windows showing the sea, coral decorations. Lighting: cool aqua light with soft water reflections. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Água: móveis do tema

Folha 3x3 com fundo verde, só com peças deste elemento.

Arquivo: `obj_int_agua_*.png` → `misticos cenario moveis imagem.png agua <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: small round fountain, aquarium tank with tiny fish, coral pot, giant shell seat, blue crystal lamp, water jar, boat-shaped bookshelf, anchor statue, rain barrel. Theme colors: white marble floor with turquoise mosaic tiles, pale blue walls, silver trims, deep blue banners with wave symbols.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

## Escola da Floresta

Prof. Silvo · saguão, sala, pátio de duelos, ginásio e móveis do tema

### Escola da Floresta: Saguão

Casca 40x22 tiles. Professor da escola: Prof. Silvo. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_floresta_saguao.png` → `misticos cenario sala imagem.png int_floresta_saguao 40 22`

```
Pixel-art RPG interior: the GRAND ENTRANCE HALL of a magic school: a wide hall with a central rune circle in the floor, a large statue niche of the element's guardian creature on the back wall, two staircases going up at the back corners, a mission board alcove on the back wall. Theme: floresta element school. Materials and colors: living wood plank floor with moss between the boards, walls made of huge tree trunks, green leaf banners. Built-in fixtures: tree trunk columns with branches across the ceiling, hanging vines, mushroom lamps, greenhouse windows, a small indoor pond. Lighting: green sunlight filtered through leaves. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Floresta: Sala de aula / biblioteca / laboratório

Casca 26x15 tiles. Professor da escola: Prof. Silvo. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_floresta_sala.png` → `misticos cenario sala imagem.png int_floresta_sala 26 15`

```
Pixel-art RPG interior: a CLASSROOM of a magic school: back wall with a big slate blackboard area and tall windows, wooden floor area for desks, wall bookshelves built into the side walls (this same shell is reused for the library, the alchemy lab and the teacher's office). Theme: floresta element school. Materials and colors: living wood plank floor with moss between the boards, walls made of huge tree trunks, green leaf banners. Built-in fixtures: tree trunk columns with branches across the ceiling, hanging vines, mushroom lamps, greenhouse windows, a small indoor pond. Lighting: green sunlight filtered through leaves. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Floresta: Pátio de duelos

Casca 40x22 tiles. Professor da escola: Prof. Silvo. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_floresta_patio.png` → `misticos cenario sala imagem.png int_floresta_patio 40 22`

```
Pixel-art RPG interior: an INDOOR DUELING COURT of a magic school: a large rectangular battle floor in the middle with a glowing 3x3 + 3x3 battle grid painted on it (two facing squares of 3x3 tiles), low stone benches for students along the side walls, the element's banners hanging from the back wall, a judge's balcony on the back wall. Theme: floresta element school. Materials and colors: living wood plank floor with moss between the boards, walls made of huge tree trunks, green leaf banners. Built-in fixtures: tree trunk columns with branches across the ceiling, hanging vines, mushroom lamps, greenhouse windows, a small indoor pond. Lighting: green sunlight filtered through leaves. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Ginásio de batalha do reino (floresta)

Casca 40x22 tiles. Onde acontece a Liga do Reino. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_floresta_arena.png` → `misticos cenario sala imagem.png int_floresta_arena 40 22`

```
Pixel-art RPG interior: the BATTLE GYM of the kingdom: a big arena floor in the middle with a glowing battle grid of two facing 3x3 squares, a raised stone border around the arena, tiered audience stands on the back wall and the upper corners, the champion's throne balcony at the center of the back wall, giant element banners, entrance corridor at the bottom. Theme: floresta element school. Materials and colors: living wood plank floor with moss between the boards, walls made of huge tree trunks, green leaf banners. Built-in fixtures: tree trunk columns with branches across the ceiling, hanging vines, mushroom lamps, greenhouse windows, a small indoor pond. Lighting: green sunlight filtered through leaves. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Floresta: móveis do tema

Folha 3x3 com fundo verde, só com peças deste elemento.

Arquivo: `obj_int_floresta_*.png` → `misticos cenario moveis imagem.png floresta <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: mushroom lamp, hollow log seat, flower pot with glowing flowers, bird house, wooden owl statue, small sapling in a pot, vine arch, basket of fruits, moss-covered stone. Theme colors: living wood plank floor with moss between the boards, walls made of huge tree trunks, green leaf banners.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

## Escola da Neve

Profa. Hela · saguão, sala, pátio de duelos, ginásio e móveis do tema

### Escola da Neve: Saguão

Casca 40x22 tiles. Professor da escola: Profa. Hela. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_neve_saguao.png` → `misticos cenario sala imagem.png int_neve_saguao 40 22`

```
Pixel-art RPG interior: the GRAND ENTRANCE HALL of a magic school: a wide hall with a central rune circle in the floor, a large statue niche of the element's guardian creature on the back wall, two staircases going up at the back corners, a mission board alcove on the back wall. Theme: neve element school. Materials and colors: pale blue ice-brick floor, frosted white stone walls, fur rugs built into the floor design, ice-blue banners with snowflakes. Built-in fixtures: fireplace with a cold blue magic flame, crystal chandeliers on the wall, frosted windows showing snowy mountains, icicles on the arches. Lighting: cold blue light with white highlights. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Neve: Sala de aula / biblioteca / laboratório

Casca 26x15 tiles. Professor da escola: Profa. Hela. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_neve_sala.png` → `misticos cenario sala imagem.png int_neve_sala 26 15`

```
Pixel-art RPG interior: a CLASSROOM of a magic school: back wall with a big slate blackboard area and tall windows, wooden floor area for desks, wall bookshelves built into the side walls (this same shell is reused for the library, the alchemy lab and the teacher's office). Theme: neve element school. Materials and colors: pale blue ice-brick floor, frosted white stone walls, fur rugs built into the floor design, ice-blue banners with snowflakes. Built-in fixtures: fireplace with a cold blue magic flame, crystal chandeliers on the wall, frosted windows showing snowy mountains, icicles on the arches. Lighting: cold blue light with white highlights. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Neve: Pátio de duelos

Casca 40x22 tiles. Professor da escola: Profa. Hela. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_neve_patio.png` → `misticos cenario sala imagem.png int_neve_patio 40 22`

```
Pixel-art RPG interior: an INDOOR DUELING COURT of a magic school: a large rectangular battle floor in the middle with a glowing 3x3 + 3x3 battle grid painted on it (two facing squares of 3x3 tiles), low stone benches for students along the side walls, the element's banners hanging from the back wall, a judge's balcony on the back wall. Theme: neve element school. Materials and colors: pale blue ice-brick floor, frosted white stone walls, fur rugs built into the floor design, ice-blue banners with snowflakes. Built-in fixtures: fireplace with a cold blue magic flame, crystal chandeliers on the wall, frosted windows showing snowy mountains, icicles on the arches. Lighting: cold blue light with white highlights. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Ginásio de batalha do reino (neve)

Casca 40x22 tiles. Onde acontece a Liga do Reino. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_neve_arena.png` → `misticos cenario sala imagem.png int_neve_arena 40 22`

```
Pixel-art RPG interior: the BATTLE GYM of the kingdom: a big arena floor in the middle with a glowing battle grid of two facing 3x3 squares, a raised stone border around the arena, tiered audience stands on the back wall and the upper corners, the champion's throne balcony at the center of the back wall, giant element banners, entrance corridor at the bottom. Theme: neve element school. Materials and colors: pale blue ice-brick floor, frosted white stone walls, fur rugs built into the floor design, ice-blue banners with snowflakes. Built-in fixtures: fireplace with a cold blue magic flame, crystal chandeliers on the wall, frosted windows showing snowy mountains, icicles on the arches. Lighting: cold blue light with white highlights. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Neve: móveis do tema

Folha 3x3 com fundo verde, só com peças deste elemento.

Arquivo: `obj_int_neve_*.png` → `misticos cenario moveis imagem.png neve <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: ice sculpture of an owl, snow-covered barrel, fur armchair, cold blue fire brazier, crystal lamp, sled, frozen bookshelf, snowman statue, chest with frost. Theme colors: pale blue ice-brick floor, frosted white stone walls, fur rugs built into the floor design, ice-blue banners with snowflakes.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

## Escola do Pântano

Prof. Lodo · saguão, sala, pátio de duelos, ginásio e móveis do tema

### Escola do Pântano: Saguão

Casca 40x22 tiles. Professor da escola: Prof. Lodo. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_pantano_saguao.png` → `misticos cenario sala imagem.png int_pantano_saguao 40 22`

```
Pixel-art RPG interior: the GRAND ENTRANCE HALL of a magic school: a wide hall with a central rune circle in the floor, a large statue niche of the element's guardian creature on the back wall, two staircases going up at the back corners, a mission board alcove on the back wall. Theme: pântano element school. Materials and colors: dark wet wooden planks on stilts, patches of murky green water with lily pads, mossy stone walls, olive banners. Built-in fixtures: giant roots coming through the walls, green glowing lanterns, a bubbling cauldron niche, windows showing misty mangroves. Lighting: eerie green light with soft fog. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola do Pântano: Sala de aula / biblioteca / laboratório

Casca 26x15 tiles. Professor da escola: Prof. Lodo. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_pantano_sala.png` → `misticos cenario sala imagem.png int_pantano_sala 26 15`

```
Pixel-art RPG interior: a CLASSROOM of a magic school: back wall with a big slate blackboard area and tall windows, wooden floor area for desks, wall bookshelves built into the side walls (this same shell is reused for the library, the alchemy lab and the teacher's office). Theme: pântano element school. Materials and colors: dark wet wooden planks on stilts, patches of murky green water with lily pads, mossy stone walls, olive banners. Built-in fixtures: giant roots coming through the walls, green glowing lanterns, a bubbling cauldron niche, windows showing misty mangroves. Lighting: eerie green light with soft fog. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola do Pântano: Pátio de duelos

Casca 40x22 tiles. Professor da escola: Prof. Lodo. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_pantano_patio.png` → `misticos cenario sala imagem.png int_pantano_patio 40 22`

```
Pixel-art RPG interior: an INDOOR DUELING COURT of a magic school: a large rectangular battle floor in the middle with a glowing 3x3 + 3x3 battle grid painted on it (two facing squares of 3x3 tiles), low stone benches for students along the side walls, the element's banners hanging from the back wall, a judge's balcony on the back wall. Theme: pântano element school. Materials and colors: dark wet wooden planks on stilts, patches of murky green water with lily pads, mossy stone walls, olive banners. Built-in fixtures: giant roots coming through the walls, green glowing lanterns, a bubbling cauldron niche, windows showing misty mangroves. Lighting: eerie green light with soft fog. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Ginásio de batalha do reino (pantano)

Casca 40x22 tiles. Onde acontece a Liga do Reino. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_pantano_arena.png` → `misticos cenario sala imagem.png int_pantano_arena 40 22`

```
Pixel-art RPG interior: the BATTLE GYM of the kingdom: a big arena floor in the middle with a glowing battle grid of two facing 3x3 squares, a raised stone border around the arena, tiered audience stands on the back wall and the upper corners, the champion's throne balcony at the center of the back wall, giant element banners, entrance corridor at the bottom. Theme: pântano element school. Materials and colors: dark wet wooden planks on stilts, patches of murky green water with lily pads, mossy stone walls, olive banners. Built-in fixtures: giant roots coming through the walls, green glowing lanterns, a bubbling cauldron niche, windows showing misty mangroves. Lighting: eerie green light with soft fog. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola do Pântano: móveis do tema

Folha 3x3 com fundo verde, só com peças deste elemento.

Arquivo: `obj_int_pantano_*.png` → `misticos cenario moveis imagem.png pantano <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: lily pad stepping stone, bubbling green cauldron, frog statue, root chair, jar with glowing eels, rope lantern, rowboat bench, basket of mushrooms, carnivorous plant pot. Theme colors: dark wet wooden planks on stilts, patches of murky green water with lily pads, mossy stone walls, olive banners.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

## Escola do Vento

Profa. Brisa · saguão, sala, pátio de duelos, ginásio e móveis do tema

### Escola do Vento: Saguão

Casca 40x22 tiles. Professor da escola: Profa. Brisa. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_vento_saguao.png` → `misticos cenario sala imagem.png int_vento_saguao 40 22`

```
Pixel-art RPG interior: the GRAND ENTRANCE HALL of a magic school: a wide hall with a central rune circle in the floor, a large statue niche of the element's guardian creature on the back wall, two staircases going up at the back corners, a mission board alcove on the back wall. Theme: vento element school. Materials and colors: white and pale gold stone floor with spiral wind patterns, tall open arches showing blue sky and clouds, light cloth banners. Built-in fixtures: wind chimes, feather-shaped wall ornaments, a big round window with a compass rose, floating cloth curtains. Lighting: bright clear daylight. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola do Vento: Sala de aula / biblioteca / laboratório

Casca 26x15 tiles. Professor da escola: Profa. Brisa. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_vento_sala.png` → `misticos cenario sala imagem.png int_vento_sala 26 15`

```
Pixel-art RPG interior: a CLASSROOM of a magic school: back wall with a big slate blackboard area and tall windows, wooden floor area for desks, wall bookshelves built into the side walls (this same shell is reused for the library, the alchemy lab and the teacher's office). Theme: vento element school. Materials and colors: white and pale gold stone floor with spiral wind patterns, tall open arches showing blue sky and clouds, light cloth banners. Built-in fixtures: wind chimes, feather-shaped wall ornaments, a big round window with a compass rose, floating cloth curtains. Lighting: bright clear daylight. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola do Vento: Pátio de duelos

Casca 40x22 tiles. Professor da escola: Profa. Brisa. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_vento_patio.png` → `misticos cenario sala imagem.png int_vento_patio 40 22`

```
Pixel-art RPG interior: an INDOOR DUELING COURT of a magic school: a large rectangular battle floor in the middle with a glowing 3x3 + 3x3 battle grid painted on it (two facing squares of 3x3 tiles), low stone benches for students along the side walls, the element's banners hanging from the back wall, a judge's balcony on the back wall. Theme: vento element school. Materials and colors: white and pale gold stone floor with spiral wind patterns, tall open arches showing blue sky and clouds, light cloth banners. Built-in fixtures: wind chimes, feather-shaped wall ornaments, a big round window with a compass rose, floating cloth curtains. Lighting: bright clear daylight. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Ginásio de batalha do reino (vento)

Casca 40x22 tiles. Onde acontece a Liga do Reino. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_vento_arena.png` → `misticos cenario sala imagem.png int_vento_arena 40 22`

```
Pixel-art RPG interior: the BATTLE GYM of the kingdom: a big arena floor in the middle with a glowing battle grid of two facing 3x3 squares, a raised stone border around the arena, tiered audience stands on the back wall and the upper corners, the champion's throne balcony at the center of the back wall, giant element banners, entrance corridor at the bottom. Theme: vento element school. Materials and colors: white and pale gold stone floor with spiral wind patterns, tall open arches showing blue sky and clouds, light cloth banners. Built-in fixtures: wind chimes, feather-shaped wall ornaments, a big round window with a compass rose, floating cloth curtains. Lighting: bright clear daylight. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola do Vento: móveis do tema

Folha 3x3 com fundo verde, só com peças deste elemento.

Arquivo: `obj_int_vento_*.png` → `misticos cenario moveis imagem.png vento <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: wind chime stand, feather fan, kite on a stand, cloud-shaped cushion, weather vane, telescope, harp of the wind, white bird cage, paper lantern. Theme colors: white and pale gold stone floor with spiral wind patterns, tall open arches showing blue sky and clouds, light cloth banners.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

## Escola da Pedra

Prof. Dorn · saguão, sala, pátio de duelos, ginásio e móveis do tema

### Escola da Pedra: Saguão

Casca 40x22 tiles. Professor da escola: Prof. Dorn. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_pedra_saguao.png` → `misticos cenario sala imagem.png int_pedra_saguao 40 22`

```
Pixel-art RPG interior: the GRAND ENTRANCE HALL of a magic school: a wide hall with a central rune circle in the floor, a large statue niche of the element's guardian creature on the back wall, two staircases going up at the back corners, a mission board alcove on the back wall. Theme: pedra element school. Materials and colors: carved sandstone and granite floor, massive stone block walls with glowing amber crystal veins, brown banners with mountain symbols. Built-in fixtures: huge carved pillars, rune tablets on the wall, mining rails entering from a side tunnel, amber torches. Lighting: warm amber torchlight. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Pedra: Sala de aula / biblioteca / laboratório

Casca 26x15 tiles. Professor da escola: Prof. Dorn. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_pedra_sala.png` → `misticos cenario sala imagem.png int_pedra_sala 26 15`

```
Pixel-art RPG interior: a CLASSROOM of a magic school: back wall with a big slate blackboard area and tall windows, wooden floor area for desks, wall bookshelves built into the side walls (this same shell is reused for the library, the alchemy lab and the teacher's office). Theme: pedra element school. Materials and colors: carved sandstone and granite floor, massive stone block walls with glowing amber crystal veins, brown banners with mountain symbols. Built-in fixtures: huge carved pillars, rune tablets on the wall, mining rails entering from a side tunnel, amber torches. Lighting: warm amber torchlight. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Pedra: Pátio de duelos

Casca 40x22 tiles. Professor da escola: Prof. Dorn. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_pedra_patio.png` → `misticos cenario sala imagem.png int_pedra_patio 40 22`

```
Pixel-art RPG interior: an INDOOR DUELING COURT of a magic school: a large rectangular battle floor in the middle with a glowing 3x3 + 3x3 battle grid painted on it (two facing squares of 3x3 tiles), low stone benches for students along the side walls, the element's banners hanging from the back wall, a judge's balcony on the back wall. Theme: pedra element school. Materials and colors: carved sandstone and granite floor, massive stone block walls with glowing amber crystal veins, brown banners with mountain symbols. Built-in fixtures: huge carved pillars, rune tablets on the wall, mining rails entering from a side tunnel, amber torches. Lighting: warm amber torchlight. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Ginásio de batalha do reino (pedra)

Casca 40x22 tiles. Onde acontece a Liga do Reino. Anexe a casca do Fogo da mesma sala e acrescente no início: 'Same room layout as the attached image, new theme:'.

Arquivo: `int_pedra_arena.png` → `misticos cenario sala imagem.png int_pedra_arena 40 22`

```
Pixel-art RPG interior: the BATTLE GYM of the kingdom: a big arena floor in the middle with a glowing battle grid of two facing 3x3 squares, a raised stone border around the arena, tiered audience stands on the back wall and the upper corners, the champion's throne balcony at the center of the back wall, giant element banners, entrance corridor at the bottom. Theme: pedra element school. Materials and colors: carved sandstone and granite floor, massive stone block walls with glowing amber crystal veins, brown banners with mountain symbols. Built-in fixtures: huge carved pillars, rune tablets on the wall, mining rails entering from a side tunnel, amber torches. Lighting: warm amber torchlight. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Escola da Pedra: móveis do tema

Folha 3x3 com fundo verde, só com peças deste elemento.

Arquivo: `obj_int_pedra_*.png` → `misticos cenario moveis imagem.png pedra <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: crystal cluster, mine cart with ore, carved stone golem statue, stone table, pickaxe rack, amber lamp, rune tablet on a stand, boulder seat, chest of gems. Theme colors: carved sandstone and granite floor, massive stone block walls with glowing amber crystal veins, brown banners with mountain symbols.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

## Outros prédios

15 interiores: raids, lojas, museu, mina, masmorra e a torre final

### Santuário das Fendas (raids): sala

Casca 40x22 tiles.

Arquivo: `int_fendas.png` → `misticos cenario sala imagem.png int_fendas 40 22`

```
Pixel-art RPG interior: the RIFT SANCTUARY where raids start: a circular hall with a huge glowing rune map of the seven kingdoms engraved in the floor center, a tall stone portal arch on the back wall with a swirling violet rift inside, seven pillars each with an element crystal, a mural of defeated legendary creatures carved on the back wall (silhouettes only), dark violet and gold palette. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Santuário das Fendas (raids): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_fendas_*.png` → `misticos cenario moveis imagem.png fendas <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: raid seal pedestal, apprentice training dummy, treasure chest with gold trim, rune lectern with a rift scroll, crystal brazier, bench for apprentices, banner stand with a star emblem, stand of capture seals, map table with small flags.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Mercado de selos e itens: sala

Casca 26x15 tiles.

Arquivo: `int_mercado.png` → `misticos cenario sala imagem.png int_mercado 26 15`

```
Pixel-art RPG interior: a cozy MAGIC SHOP: long wooden counter area against the back wall, shelves with jars and boxes built into the walls, hanging herbs from the ceiling beams, a shop window by the door. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Mercado de selos e itens: móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_mercado_*.png` → `misticos cenario moveis imagem.png mercado <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: shop counter with a scale, display shelf of capture seals, barrel of potions, crate of berries, glass display case, hanging sign stand, sack of seeds, cash box, basket of revive feathers.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Ferreiro (picaretas e Aço Negro): sala

Casca 26x15 tiles.

Arquivo: `int_ferreiro.png` → `misticos cenario sala imagem.png int_ferreiro 26 15`

```
Pixel-art RPG interior: a BLACKSMITH workshop: big stone forge with bellows on the back wall, tools hanging on the walls, soot-dark stone floor, a pile of black steel ore in a corner. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Ferreiro (picaretas e Aço Negro): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_ferreiro_*.png` → `misticos cenario moveis imagem.png ferreiro <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: anvil, quenching water barrel, pickaxe display rack, grindstone, crate of black steel ore, workbench with hammers, furnace cart, armor stand, chest of metal ingots.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Alquimista (poções e frutas): sala

Casca 26x15 tiles.

Arquivo: `int_alquimista.png` → `misticos cenario sala imagem.png int_alquimista 26 15`

```
Pixel-art RPG interior: an ALCHEMIST shop: shelves of glowing bottles on the back wall, a big brewing alcove, dried plants hanging, purple and green light. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Alquimista (poções e frutas): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_alquimista_*.png` → `misticos cenario moveis imagem.png alquimista <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: alchemy still with tubes, cauldron with green brew, fruit basket with rare magic fruits, shelf of potions, mortar and pestle table, jar with a floating eye plant, ingredient drawer cabinet, potion display rack, round rug with an alchemy symbol.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Casa das Cartas (envelopes e deck): sala

Casca 26x15 tiles.

Arquivo: `int_cartas.png` → `misticos cenario sala imagem.png int_cartas 26 15`

```
Pixel-art RPG interior: a CARD HOUSE for magic cards: walls covered in framed giant card art (abstract magic symbols, no text), velvet purple and gold, a glass case along the back wall. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Casa das Cartas (envelopes e deck): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_cartas_*.png` → `misticos cenario moveis imagem.png cartas <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: card counter with a card stack, display case of rare cards, deck-building table with cards spread out, booster pack chest, card album on a lectern, armchair, card shuffling machine, golden card trophy, lamp with a card-shaped shade.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Loja de Móveis (decoração da casa): sala

Casca 26x15 tiles.

Arquivo: `int_moveis.png` → `misticos cenario sala imagem.png int_moveis 26 15`

```
Pixel-art RPG interior: a FURNITURE SHOP: showroom with sample corners of different styles along the walls (cozy, royal, nature, crystal), wallpaper samples on the back wall, wooden floor. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Loja de Móveis (decoração da casa): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_moveis_*.png` → `misticos cenario moveis imagem.png moveis <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: royal canopy bed, cozy armchair, crystal chandelier floor lamp, bookcase with plants, aquarium cabinet, trophy shelf, rug roll display, grandfather clock, fireplace screen.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Joalheria das Pedras (pedras de evolução): sala

Casca 26x15 tiles.

Arquivo: `int_joalheria.png` → `misticos cenario sala imagem.png int_joalheria 26 15`

```
Pixel-art RPG interior: a GEM SHOP: dark blue velvet walls, glass display niches in the back wall with colored stones, golden lamps. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Joalheria das Pedras (pedras de evolução): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_joalheria_*.png` → `misticos cenario moveis imagem.png joalheria <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: glass case with seven elemental stones, scale for gems, universal evolution stone on a pedestal, jeweler's desk with a lens, safe box, crystal tree decoration, cushion display with a gem, rack of rings, chest of uncut stones.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Santuário de Cura: sala

Casca 26x15 tiles.

Arquivo: `int_cura.png` → `misticos cenario sala imagem.png int_cura 26 15`

```
Pixel-art RPG interior: a HEALING SANCTUARY: a sacred healing fountain built into the back wall, white stone and soft green, stained glass window with a leaf, calm light. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Santuário de Cura: móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_cura_*.png` → `misticos cenario moveis imagem.png cura <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: healing bed for creatures, herbal medicine cabinet, revive feather vase, basin of healing water, prayer cushion, small fountain, potted healing herbs, nurse desk, bandage shelf.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Creche dos Místicos (ovos e filhotes): sala

Casca 26x15 tiles.

Arquivo: `int_creche.png` → `misticos cenario sala imagem.png int_creche 26 15`

```
Pixel-art RPG interior: a CREATURE NURSERY: soft pastel walls with painted clouds, round windows, warm wooden floor, a glass incubator alcove on the back wall. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Creche dos Místicos (ovos e filhotes): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_creche_*.png` → `misticos cenario moveis imagem.png creche <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: egg incubator with a glowing egg, nest basket, toy ball, feeding trough, soft cushion bed for small creatures, growth chart board (no text), bottle rack, rocking chair, toy box.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Museu das Lendas (troféus e bestiário): sala

Casca 40x22 tiles.

Arquivo: `int_museu.png` → `misticos cenario sala imagem.png int_museu 40 22`

```
Pixel-art RPG interior: a MUSEUM HALL OF LEGENDS: tall marble columns, display alcoves on the back wall with empty pedestals waiting for statues, a long red carpet in the middle, skylight windows, golden frames on the walls (abstract art, no text). EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Museu das Lendas (troféus e bestiário): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_museu_*.png` → `misticos cenario moveis imagem.png museu <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: empty statue pedestal with a gold plate, glass display case with a fossil, framed creature painting (silhouette), trophy cup on a stand, velvet rope posts, rare-color creature figurine in a glass dome, ancient book on a stand, museum bench, giant egg replica.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Observatório (previsões e céu): sala

Casca 26x15 tiles.

Arquivo: `int_observatorio.png` → `misticos cenario sala imagem.png int_observatorio 26 15`

```
Pixel-art RPG interior: an OBSERVATORY room at the top of a tower: a domed ceiling opening to a starry night sky on the back wall, star maps painted on the walls, deep blue and silver. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Observatório (previsões e céu): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_observatorio_*.png` → `misticos cenario moveis imagem.png observatorio <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: giant brass telescope, star globe, astrolabe table, chart desk with scrolls, crystal orb on a stand, stool, moon phase clock, shelf of star charts, small rift detector with a needle.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Taverna da Guilda (missões e rumores): sala

Casca 26x15 tiles.

Arquivo: `int_taverna.png` → `misticos cenario sala imagem.png int_taverna 26 15`

```
Pixel-art RPG interior: a cozy GUILD TAVERN: big stone fireplace on the back wall, wooden beams, a long bar along one side wall, mission notice wall. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 26 tiles wide and 15 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Taverna da Guilda (missões e rumores): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_taverna_*.png` → `misticos cenario moveis imagem.png taverna <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: round tavern table with mugs, wooden stool, bar counter section, barrel tap, card game table with chips, mission notice board, lute on a stand, hanging lantern, crate of supplies.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Mina profunda (andares de mineração): sala

Casca 40x22 tiles.

Arquivo: `int_mina.png` → `misticos cenario sala imagem.png int_mina 40 22`

```
Pixel-art RPG interior: a DEEP MINE CAVERN floor: rough dark rock walls, wooden support beams, mine rail tracks crossing the floor, a ladder hole down in one corner, veins of glowing blue and yellow crystals in the walls, very dark with pools of lantern light. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 3 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Mina profunda (andares de mineração): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_mina_*.png` → `misticos cenario moveis imagem.png mina <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: small white ore rock, green ore rock, blue ore rock, red ore rock, tall yellow ore rock, mine cart, lantern on a post, support beam, pile of rubble.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Covil da Ordem do Eclipse (masmorra): sala

Casca 40x22 tiles.

Arquivo: `int_eclipse.png` → `misticos cenario sala imagem.png int_eclipse 40 22`

```
Pixel-art RPG interior: the hidden LAIR of a dark mage order: black stone halls, violet and crimson banners with an eclipse symbol (a black circle inside a golden ring), cages built into the walls, a ritual circle in the floor, cold purple torches. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Covil da Ordem do Eclipse (masmorra): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_eclipse_*.png` → `misticos cenario moveis imagem.png eclipse <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: ritual altar, dark crystal pylon, locked cage, map table with plans, weapon rack with staffs, eclipse banner stand, crate of stolen seals, prisoner chain post, dark throne.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Torre de Ozne (batalha final): sala

Casca 40x22 tiles.

Arquivo: `int_torre_ozne.png` → `misticos cenario sala imagem.png int_torre_ozne 40 22`

```
Pixel-art RPG interior: the TOP OF THE ARCHMAGE'S TOWER for the final battle: a round open platform under a stormy violet sky, floating broken stone rings around it, a giant open grimoire carved in the floor as the battle grid, seven broken element pillars, golden and violet palette. EMPTY ROOM SHELL ONLY: draw the floor, the walls, windows, doors, columns, stairs and fixtures that are built into the walls (fireplace, wall shelves, banners, wall lamps, windows). The BACK WALL fills the top 4 tiles of the image; side walls are thin borders on the left and right; the EXIT DOOR is an opening centered on the bottom edge. The middle of the floor stays free (loose furniture, tables, chairs and people are added later as separate sprites). Composition: wide 16:9 image, the room fills the whole image edge to edge, about 40 tiles wide and 22 tiles tall, no outer background, no frame.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```

### Torre de Ozne (batalha final): móveis

Folha 3x3 com fundo verde.

Arquivo: `obj_int_torre_ozne_*.png` → `misticos cenario moveis imagem.png torre_ozne <9 nomes>`

```
Sprite sheet of 9 separate objects for a top-down 3/4 pixel-art RPG interior, arranged in a 3x3 grid with generous empty space between them, each object complete and not touching the others or the edges, all at the SAME pixel scale (one floor tile = 16x16 pixels: a chair is about 1 tile, a table 2 tiles wide, a bookshelf 2 tiles wide and 3 tiles tall), seen from the front in 3/4 view. Plain flat pure GREEN background #00FF00, no floor, no cast shadow on the background, no text. Objects, in reading order: floating spell book, broken pillar piece, golden staff on a stand, star crystal, archmage throne, magic hourglass, pedestal with the sealed grimoire, violet brazier, ring of floating runes.

Art style (follow strictly): interior for a classic 2D pixel-art RPG, crisp pixel art built on a 16x16 pixel tile grid, top-down 3/4 view (the back wall is seen from the front, the floor is seen from above at a slight angle), no isometric diamond grid, no vanishing-point perspective. Limited palette of 24-32 colors, clean dark outlines, 2-3 shading tones per material, warm light from windows, lamps and magic crystals drawn as simple lighter pixel areas. Rich but readable: every material has a clear texture pattern (planks, tiles, bricks, carpet), small decorative details placed with intention, no noise. Forbidden: 3D render, photorealism, painterly or watercolor look, blur, glow bloom, characters, creatures, text, letters, numbers, logos, UI, watermark. Must be an ORIGINAL design: do not copy rooms from any existing game.
```
