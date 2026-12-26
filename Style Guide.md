---
tags: [design, style]
game: "Real or Fake"
date: 2026-12-25
status: in use
---
# Real or Fake: Style Guide
Back to [[Game Plan]] · Built with this → [[Map]] · Target look → [[2026-12-23 Studded Style Target]]

> **One line:** a bright toy town made of studded blocks. Bold colors, thick shapes, crisp studs, soft shadows.

This covers the **map, the models and the UI**. Everything is our own: textures, models, signs.

## 1. The ten rules
1. **1 stud = 1 bump.** Build on a 1-stud grid. Whole-number sizes always show whole studs. Use 0.5 only for thin trims.
2. **Studs are the material, not an add-on.** One family of stud materials, colored with `Part.Color`. No loose stud pictures on parts.
3. **Everything has studs** (your wish, 2026-12-25): walls, trims, small things, pigeons, collectibles, even dirt. On a small part the studs are smaller, and only whole ones are shown. Smooth are only things that are no material: glass, eyes, lenses, clock faces, screens, lamps and printed words. They must stay easy to read.
4. **Layer everything.** Base, body, trim, cap. Each layer steps out 0.5 to 1 stud. A flat wall is never finished.
5. **Three tones per object:** main color, a darker one (x0.72) and one accent (gold or white).
6. **Thick and chunky.** Nothing structural thinner than 1 stud. Thin pieces only as trims.
7. **Dark ink outline behind big letters.** Letters are 3D blocks, five blocks high.
8. **Big shapes first.** You must know what it is from 100 studs away.
9. **Room first, props second.** Streets and gaps between buildings are at least 26 studs wide. No props in the middle of a walking path. But no bare floor longer than about 26 studs either.
10. **No real brand names, logos or characters. Nothing that looks like a casino.** No chips, dice, playing cards, jackpots, slot machines.

## 2. Materials
| Name | Use for |
|---|---|
| `Plain` | Almost everything: walls, posts, props, letters |
| `Plaza` | The market square floor. Warm two-tone tiles |
| `Tile` | Grass and colored floors. Two-tone checker |
| `Brick` | Outside walls |
| `Plank` | Wooden floors, doors, the stage deck |
| `Roof` | Sloped roofs |
| `Stone` | Paths, bases, steps |
| `Leaf` | Trees, hedges, hills |
| `Snow` | White studs for a Christmas version. Not used yet |
| `PlainMid` | `Plain` at 1.5 size, for letters built from big blocks (REAL and FAKE at the gate) |
| `PlainBig`, `BrickBig`, `RoofBig`, `StoneBig`, `LeafBig`, `TileBig` | Same pictures at double size, only for far-away or very large things |
| `Fit` (old name `Smooth`) | Trims, cloth tips, small and odd sizes. The kit picks the stud size of which only whole studs fit on the part |
| `StudItem...`, `StudExact...` | Made by the kit for `Fit` parts and for words made of blocks: the same stud in other sizes |
| `Flat` | Really smooth. Only for the shadow behind a word or a glint on a window |
| `Neon` | Only things that shine: lamps, lit windows, screens, the OPEN sign, the two big stamps, the two buttons at the Fake of the Day, the glow of the moon |
| `Glass` | Windows, used sparingly |

Texture source: `Art/Stud Textures/make_studs.ps1` draws all of them.

## 3. Colors
| Group | Colors (RGB) |
|---|---|
| Ground | plaza 244 214 166 · stone 196 198 222 · grass 112 200 84 · dirt 168 112 72 |
| Building | cream 255 243 220 · white 255 252 246 · brick 226 112 66 · wood 182 114 64 |
| Dark metal | navy 46 48 86, used instead of black |
| Accent | gold 244 166 42 (the sun makes it look brighter and more yellow) |
| **REAL** | green 66 208 92 |
| **FAKE** | red 242 60 70 |
| Auction | royal purple 112 66 204 · curtain 222 44 72 · gold |
| Lamps | light 255 190 110 · glowing glass 172 118 82, because Neon shines about twice as bright as its color |
| Shops | red 238 66 72 · orange 255 138 44 · yellow 255 196 46 · green 72 198 92 · teal 32 196 188 · blue 58 132 255 · purple 146 90 242 · pink 255 112 182 |

- **Rarity tags** (small, on price tags and in menus): Common gray 150 156 172 · Rare blue 58 132 255 · Epic purple 146 90 242 · Legendary gold 244 166 42 · Mythic pink 255 112 182. Always with the word on it. There is no green level, because of the next rule.
- Green and red mean REAL and FAKE. Always pair them with a word or a shape, for color-blind players. The stamp of a player is always green or red too. Only its frame gets the color of the Eye Rank.
- Purple and gold together belong to the auction. The CROWN shop is the only building that may use the pair too, in a lighter purple. Everywhere else only in small details, like the badge on the photo spot.
- Never use pure black, pure grey or pure white.

## 4. Models and items
**The map** is built from boxes, wedges and cylinders on the grid. Rounder shapes are made in steps.

**The collectibles** are half realistic, but still studded:
- **Each one is built from photos of a real collectible:** its proportions, its colors, and the details people know it by. Then it gets its own name, its own signs, and four places where a fake can be wrong.
- **Real curves, covered with studs.** The same clean stud as on the market lies on every face, also on chrome and on the backs. Smooth stay only glass, eyes, lenses, clock faces, screens and printed words.
- **Only whole studs.** About 13 fit on the longest side of an item (22 on a car or a card). They follow the curve, and under a word they are left out.
- **Darker colors than on the photo.** The game shows them brighter, and silver or white would burn out.
- Every item must be recognizable as a black silhouette.
- **Something always moves a little:** watch hands, gears, a head, a light. One slow main movement and one small one, never hectic.
- Rivets, buttons and eyes are real shapes, so a wrong one can be spotted.
- **Worn things look used, not broken.** A scratch is a few flat, pointed lines, light and dark side by side. Dirt is a small round stain. Both lie flat on the surface and never hang over an edge: for every item the game knows 14 to 28 places, and how much room there is.
- **Three versions of each:** a full copy (about 20 pieces) for the hand, the stage and the shop roofs, a light copy for shelves, stalls and counters, and a copy in one piece that takes over when you are far away. You don't see the change.
- How to build one: `Studio/Builder/HOW TO BUILD ITEMS.md`. All finished ones: [[Item List]].

### Animals (shopkeepers and visitors)
- Block body, big block head, short legs. Clothes and one thing in the hand tell you their job.
- Eyes: tall dark blocks with one white shine. Readable from 25 studs.
- Brows slant **outwards**. Slanting to the nose looks angry.
- Shopkeepers are 8 to 9 studs tall, visitors about 6, the rooster on the stage 11 to 12.
- Head, arms and tail are separate pieces, so scripts can move them.

## 5. Text and UI
- **World signs:** 3D block letters, or Fredoka One with a thick ink outline.
- **Small words are painted, not built.** Roblox stops drawing very small blocks from far away, so letters made of blocks under half a stud lose pieces.
- **Signs at the spawn** need letters about 1.5 studs high, or they are too small on a phone.
- **UI:** Montserrat Heavy, white, ink outline, slight gradient.
- **Buttons:** a chunky studded plate, a darker lip at the bottom, a light line on top. They press down when tapped.
- **Panels:** dark navy see-through plate with a studded colored header.
- **Paper touches:** price tags, stamps and receipts stay, drawn in the same thick outline.
- Smallest text in menus on a phone: 14 px. Smallest button: 44 px. Signs in the world may be smaller, because you can walk closer.
- Only beside an item, where room is short, letters may be 13 px high and the small WRONG! buttons of the tools 28 px.
- **The game helps with one voice:** a cream plate with a magnifying glass, one sentence of at most 8 words, and one white hand with a yellow frame. The small tab says what it is: "1 / 3" in the lesson, "TIP" later. Never two helpers at once.
- **What comes by itself waits its turn.** Messages, new ranks, windows and tips stand in one line, the important one first. Nothing ever covers a stamp.
- **Computer bidders wear a small teal plate BOT.** Players see at once who is real. Whoever loses is never named, there is only a number.
- **The two upper corners belong to Roblox:** the chat on the left, the list of players on the right, and both lie over everything of ours. On a computer our big buttons stand in the lower corners. On phones and tablets they stand in the upper half, because the thumbs are below. While a window or an item is open, chat and list fold away.
- **The stamp card:** a guess that was right is a golden stamp with an eye, a wrong one is brown. Never green or red, that would be the answer.

## 6. Light
| Preset | When | Feel |
|---|---|---|
| **Day** | Shop time | Bright and saturated, soft shadows with a hint of violet |
| **Bell** | 15 seconds before the auction | Golden light |
| **Night** | Auction and results | Deep blue sky with a moon, warm lamps, light beams on the stage |

- Sun comes from the south-west, so shop fronts and the stage face the light.
- Lamps glow in every look, but only light the ground at Night.
- All three looks are in `Studio/Builder/Light.luau`.

## 7. Speed
- Small decoration never collides, never casts a shadow and is never touchable. The building kit does this by itself.
- Few lights, no light shadows.
- One material family, so the phone draws many blocks at once.
- Numbers and limits: see [[Map]].

## 8. Check list for every new place
Score each from 0 to 10. Under 8 means: fix it.
1. **Studs:** on every surface, 1 per stud. Smaller ones on small parts.
2. **Clean studs:** none cut, stretched or flickering. `Check.studs` counts them.
3. **Floor:** you can count the 4x4 tiles, paths have edges.
4. **Depth:** 4 or more steps on every front.
5. **Joints:** every post has a foot and a cap, every roof an edge.
6. **Color:** one main color per shop, plus cream and gold.
7. **Daylight:** fronts are lit, shadows are blue, nothing burns out.
8. **First view:** the stage in the middle, the bell above it, 6 or more shops recognizable.
9. **Signs:** readable on a phone, none on top of another.
10. **Airy but not empty:** streets and gaps 26 wide, paths clear, no bare patch much bigger than that.
11. **Edge:** no empty sky below the horizon, three heights in the skyline.
12. **Auction:** the stage is the brightest place, and you still see the studs.
13. **Camera:** stand on every player spot with the player's camera (16 studs behind the head). No wall, shelf or sign may stand in front of it.
14. **Names stay clear:** no rope, lamp or flag crosses a name, seen from the arrival and from the street.

## 9. How we build
- All pieces are scripts in `Studio/Builder/`. `Kit.luau` holds the materials, colors and shared parts.
- Change a script, run it, and the piece is rebuilt. Nothing is placed by hand.
- `Studio/Tools/serve.ps1` lets Studio read these scripts.
- `Studio/Tools/Lab.luau` builds a second market far away, to try a change first.
