# How to build a collectible (for helpers)

Every item is one Luau function that builds the thing from studded parts, after photos of a real collectible. **The target:** you know at once which real thing it is, it looks half realistic and expensive, and it still belongs in our studded world.

**The quality bar:** `bugnotticharon` in `ItemsCharon.luau` and `grandsekai` in `ItemsWatches.luau`. Read both before you start, and build them once in your lab to see them.

| File | What is in it |
|---|---|
| `ItemKit.luau` | The builder `s` and the materials. Read the header and the function names |
| `Shapes.luau` | Ready shapes and generators for own shapes. Read the header |
| `Items<Family>.luau` | The items, one file per family |
| `Bake.luau`, `Studs.luau`, `Thin.luau`, `Hidden.luau` | **Nothing is shown as you draw it.** They lay the studs on every face and melt everything that moves together into a few pieces. The big copy (about 20 parts, 20 thousand triangles) can show any mixture of mistakes. The light copy for shelves: `{ low = true }`, 4 to 20 pieces. Of a fake there is only a light copy with the wrong color: on a shelf all other mistakes stay hidden, a player has to look at the full item. The far copy: `{ far = true }` adds one more invisible part `Far`, the whole item in 700 to 1,500 triangles. A simple thing gets fewer than a complicated one, so all of them look equally good (`Bake.FAR`). The client script `ItemIdle` shows it instead of the rest when a player is far away (a watch on a shelf from 35 studs, a car on a roof from 100) |
| `../Scripts/ItemMotion.luau` | The small movements. Read the header |
| `../Tools/ItemLab.luau` | Your workbench: builds items far away from the map and reports problems |
| `../Tools/ItemAudit.luau` | Measures the studs of an item, the lab prints its answer. Read the header |
| `../Tools/ItemHoles.luau` | Looks for places where one can see right through an item, and for spots of a wrong color. See section 7 |
| `../Tools/ItemSink.luau` | Finds moving pieces that sink into something at one end of their movement. See section 7 |
| `../Tools/MakeSpots.luau` | Finds the places where a player taps on a mistake, where the marks of the UV lamp lie and where dirt can sit. Needed after **every** change of a shape. The header says how, `merge_spots.pl` puts them into the game |
| `Film.luau` | Films finished items while they move and counts which moving pieces really move (running game, lead only) |
| `../../References/Item Photos/<Item>/` | Photos and `brief.md` with proportions, colors, movement and the four checks. Not on GitHub |

## 1. One item, step by step
1. Read `brief.md` and **look at every photo** (Read tool). Write down the proportions in design units.
2. Write the function in your family file. Biggest shapes first.
3. Build it in the lab, read the report, look at it from the front. Is the silhouette right? If not, fix that first, no details yet.
4. Add details from the photos, most important first (the list in the brief).
5. **Put photo and model side by side** (section 7) and look for differences: proportions, curves, colors, missing details. Fix, build, compare again. At least three rounds.
6. Look at the back, the sides, the top and the shelf copy. Check `fake = "both"` and the movement at three times `t`.
7. Only then start the next item.

```lua
-- ItemsRobots.luau
return function(Items: any)                                                  -- with ": any", or the type checker of Studio takes gigabytes of memory
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G

	-- BOLTBOT: one line that says what it is
	Items.add("boltbot", { name = "Boltbot", family = "Robots", level = "Common", yaw = 20 }, function(s)
		local TEAL = c(24, 150, 146)
		s:box(0, 6, 0, 10, 8, 7, TEAL, "Stud")                                   -- middle x, BOTTOM y, middle z, width, height, depth
		s:sh("dome", 0, 14, 0, 8, 4, 7, TEAL, "Paint")                           -- a ready shape
		s:mesh("boltbot.hat", function() return G.lathe({ { 4, 0 }, { 4, 0.6 }, { 2, 2 }, { 0, 2 } }) end, TEAL, "Paint", { at = CF(0, 18, 0) })
		local rivets = s:check("count", 6, 5)                                     -- real one: 6, a fake: 5
		for i = 1, rivets do s:ball(-4 + 8 * (i - 1) / (rivets - 1), 13, 3.5, 0.7, c(142, 147, 156), "Chrome") end
		local head = s:limb("Head", CF(0, 14, 0), "turn y 9 7")                   -- moves: joint, then the movement
		head:ball(-1.5, 3, 3, 1.6, s:check("color", c(222, 36, 44), c(255, 140, 30)), "Gloss")
	end)
end
```

## 2. Space and size
- x = right, y = up, z = towards the viewer. **Left and right are what the viewer sees.** The item stands on y = 0, its middle is x = 0, z = 0.
- Make an item 14 to 24 units tall or long (cars and shoes 24 to 28 long).
- **The studs come by themselves:** 13 along the longest side of an item. `row = 22` in the head of an item (`Items.add`) makes them smaller, for things with many narrow panels like the cars, and for the cards. Take 13 whenever it looks good: big studs look like our market.
- Cars and shoes lie along X with the nose at **-X**, so the viewer sees their left side.
- `yaw` in `Items.add` = the turn that shows the best side in the shop.
- Budget: up to **100 parts** (cars 140), 30 moving parts, 6 words, 4 see-through parts, 40 own shapes, 30 thousand triangles. Many small things of one color go into **one** mesh with `G.spin` or `G.join` (rivets, spokes, teeth, stitches).

## 3. The builder `s`
| Call | Makes |
|---|---|
| `s:box(cx, y0, cz, sx, sy, sz, col, mat, o)` | Box, y0 = bottom |
| `s:part(cf, sx, sy, sz, col, mat, o)` | Box around cf, may be turned |
| `s:wedge(cx, y0, cz, sx, sy, sz, yaw, col, mat)` / `s:wedgeCF(cf, sx, sy, sz, ...)` | Slope: high at the back (-Z), low at the front when yaw = 0 |
| `s:cyl(cx, y0, cz, d, h, ...)` / `s:cylZ(cx, cy, cz, d, len, ...)` / `s:cylX(...)` / `s:cylCF(cf, d, len, ...)` | Cylinder standing / facing the viewer / lying across / long axis = X of cf |
| `s:ball(cx, cy, cz, d, ...)` | Ball |
| `s:beam(p0, p1, w, h, ...)` | Straight bar between two points |
| `s:sh(shape, cx, y0, cz, sx, sy, sz, ..., { turn = rx(20) })` | Ready shape stretched to this size, y0 = bottom **before** the turn |
| `s:shCF(shape, cf, sx, sy, sz, ...)` | Ready shape around cf. Best for turned ones |
| `s:mesh(name, draw, col, mat, { at, size, crease })` | Own shape, `draw` returns a mesh from `G`. It lands exactly where it was drawn, moved by `at` |
| `s:studded(name, draw, col, mat, { paint })` | The same for a painted body: `paint = function(point) return color end`. The part itself is then white |
| `s:text(cf, w, h, "WORDS", { color, stroke = false, pad = 0, font })` | Painted words, face +Z of cf. Lift them 0.02 to 0.07 above the surface: less is swallowed, more hovers in front of it |
| `s:pixels(rows, colors, cf, px, depth, mat)` | Picture from little blocks |
| `s:around(cf, "z", n, function(sub, i, angle) ... end)` | n pieces in a circle |
| `s:turn(cf)` | The same builder, but turned or moved: draw a tilted dial or an arm as if it stood straight |
| `s:limb(name, jointCF, idle)` | A piece that moves. **Everything in it is drawn relative to the joint** |
| `s:check(kind, real, fake)` | See section 6 |

`o` (last argument): `t` = transparency, `crease` = edges sharper than this many degrees stay sharp (only shapes), `name`.

**Ready shapes:** quarter, cove, hump, oval, ovalsoft, egg, pillow, soft, dome, nose, knob, taper80/60/40, cone, hip80/60, ring90/80/60, torus, torusfat, arch, bow, fender, hex, oct, gem, gemtop, drop, star, heart, knurl, cog, leaf, petal, horn, elbow, tire. What each looks like is written behind it in `Shapes.luau`. Round ones stand on Y: turn them with `rx(90)` to face the viewer.

**Own shapes, which one for what:**
| You need | Take |
|---|---|
| Car, cabin, shoe, long animal | `G.shell` from lines read off a side photo, then panels on it with `.pair` and `.panel` |
| Body with changing cross sections (teddy, dinosaur, leg) | `G.hull` |
| Anything turned (lens, dial ring, bottle, hat, crown band) | `G.lathe` |
| Flat outline with thickness (plate, symbol, letter, hand of a watch) | `G.extrude` with `bevel`, with a hole `G.frame` |
| Pipe, seam, cord, stitching, wire | `G.tube` |
| Thin panel on a curved body | `G.skin` |
| Pattern on a round plate | `G.disc` |
| Soft cube to ball | `G.super` |
| The same thing on both sides | `G.both`, in a circle `G.spin` |
| Many small things with different colors in one part | `G.tint` |
| Two-tone paint with an exact line, an opening in a thin panel | `G.split` |

- **Names of own shapes are unique in the whole game:** `"boltbot.hat"`. The same drawing may use the same name again. **Another drawing needs another name**, also for the fake: `n == 6 and "boltbot.rivets" or "boltbot.rivets.fake"`.

- **A big drawing that you need more than once** goes into a table from `Items.memory()`, never into a plain `{}`. The uploader empties these tables between two versions of an item. With a plain table it does not notice that one name stands for two drawings, and the game then shows the wrong one.
- No random numbers and no clock in a drawing, it must come out the same every time.
- **The running game does not draw** (it reads number, size and middle of a shape from the list of uploads). So everything expensive belongs INTO the draw function of `s:mesh`, not beside it. If a helper of your own must know something about a drawing before it can place a part, ask the list first: `Shapes.known(name)` gives size and middle.
- **A flat piece that is open at the back** (a label, a print, a white outline) must be drawn at z = 0 or in front of it, then moved with `at`. Drawn behind z = 0 the kit takes its front for its back, and it is invisible from the front.
- **Two sheets on top of each other** (smooth panel over another one) need the same rows and columns, otherwise the lower one pokes through.
- **A lining behind a shiny edge** (the red leather in a silver door) ends 0.07 before the edge. If both end in the same place, spots of the lining shine through.
- `G.skin` lifts a panel in the direction the surface looks. It finds that out from points close by, so a list that you read in steps has no direction and the panel goes the wrong way. Read values in between too (`lerp`).

**Several colors in one shape.** A shape may bring its own color for every triangle. `G.tint({ { mesh, color }, { mesh, color, crease }, ... })` puts many small colored pieces into one part: eyes, pictures on a screen, badges, flowers, stripes, a whole cockpit. Instead of a color you may give a `function(point)`. The part itself is then white (`c(255, 255, 255)`), because its color is multiplied with the ones in the shape. It saves parts, survives the upload, and the light shelf copy keeps the colors. (The older `tint` in `Items.card`, `Items.handheld` and `Items.crown` does the same.)

**How the studs get onto an item** (`Studs.luau`, nothing to do for you). The studs are a picture, and every face of the drawing gets its own cut of it with whole studs:
- A flat face: as many whole studs as fit. A slope gets rows along the slope, a plate that is turned in its own plane gets turned rows. A cylinder: rows around it. A ball: six fields. Any other round body: an even grid from each of the six sides, it changes sides along a clean line, and each side has whole studs up to this line.
- **What still cuts studs in half:** a face with a crooked border (a wing, a flame, a sole), and a body that slowly turns from one side to the next. Draw it in simple pieces that touch, like stones in a wall: closed wedges and belts, each one with room for whole studs. The report says how many are cut (CUT).
- Faces that hang together and look the same way are ONE field. So one body in one shape looks calmer than the same body in five shapes, and a face with a hole in it keeps even rows.
- **Words:** the studs under painted words and raised letters are left out, whole studs only. Raised letters stay plain. A shape counts as letters when its name has one of these in it: name, title, word, letter, number, oneof, hundred, sign, hit, power. Never give another shape such a name.
- Faces narrower than 0.4 of a stud stay plain, up to 0.8 they get smaller studs.
- **Never model studs yourself** and never cut a body into cells for them: two patterns run through each other then.

**Cutting along a line.** `local inside, outside = G.split(mesh, function(p) return distance end)`: above 0 is inside. The Charon's blue and dark blue paint is one skin cut exactly along its silver C, and the openings over the engine are cut out of the roof the same way.

**Simpler for the light copy.** `s.rec` is set only while the light shelf copy is being drawn: `if s.rec then` leave out stitches, tiny rivets and the like. Never use it for anything the full model needs.
- **Keep at least one movement in it,** one you can see from the front. Players see the shelf copies most of the time.
- **An open hollow** (a cockpit, a trunk) can lie inside out, because the kit turns a drawing round when most of it looks to its middle. Draw it with `pit` and put `shaded(...)` around it, both are in `ItemsCarsRare.luau`. For a whole cabin or trunk look at `rolls2.cabin` and `rolls2.trunk` there: they are drawn far above the car and moved back at the end.

**Tools other families have made,** open the top of the file to see how they are used:
| Where | What |
|---|---|
| `Items.card` (`ItemsCards.luau`) | `smooth` soft outline through a few points, `puff` cushion with this outline (creatures, petals, clouds), `patch` colored field that lies on a cushion (belly, mouth, pupil), `cap` piece of a ball (eyes, lids), `band` flat line with sharp corners, `letters` raised letters and numbers |
| `Items.handheld` (`ItemsHandhelds.luau`) | `slab` case with round edges, `outline`, `plate`, `pix` pixel picture as one shape, `letters` with own colors, `knob`, `plus` |
| `Items.crown` (`ItemsCrowns.luau`) | things on a ring: `at`, `wrap`, `circle`, `row`, `beads`, `cushion`, `seam`, `tassels`, `glitter`. **Rich gold and stones:** draw a piece flat, `tint` gives it its tones and bends it onto the ring (`ringAt`) or the cap (`capAt`); `gold`, `gilt`, `jewel`, `pearl`, `pea`, `rope`, `layers`, `strip`. The header of the file explains it |
| `Items.car` (`ItemsCars.luau`) | `shell`, `pair`, `wheel`. At the top of the file tools for real cabins: `ribs` body from your own cross sections, `net` and `finder` sheets through measured points, `rounded`, `holed`, `plate`, `wire`, `bumper`. **To save triangles:** `hollow`, `lid`, `inner`, `seen` throw away what nobody sees. `pile` many pieces with own colors in one shape, `polish` chrome with a bright top, a dark line and a darker lower half |
| `ItemsCarsRare.luau` | For bodies with real openings: `hide` a car skin with holes for wheels, lamps and vents (its last value is the collar, a strip inside every opening: always add it, or one looks in under the skin), `dent` and `pit` hollows behind them, `rim` the edge of a panel as a line, `strip` a bar on a round wall, `shaded` keeps an open hollow the right way round |
| `Items.watch` (`ItemsWatches.luau`) | **Metal that looks like metal:** `paint` gives every triangle its own tone, `turned` a polished ring with bright and dark fields, `polish` round bars and crowns, `relief` flat pieces with lit edges. Also `mix`, `digits`, `blade` (hands), `strap` (bracelet) |

## 4. Look
**Everything has the studs of the market, that is the owner's rule.** Plain are only things that nobody could read any more with studs on them: words, the picture on a screen, the face of a clock, eyes, lenses, window glass. Thin edges, wires and rivets are plain by themselves.

| Material | For |
|---|---|
| `Stud`, `Smooth` | Dull, with studs: plastic, cloth, fur, wood, leather, rubber |
| `Paint`, `Gloss`, `Chrome` | Shiny, with studs: paint, lacquer, enamel, steel, gold |
| `Flat` | Dull and **never** studded: a picture on a screen, a printed picture, the face of a clock |
| `Glossy` | Shiny and **never** studded: eyes, lenses, the glass of a watch. With `t = 0.6` window glass |
| `Neon` | Only real lights, never studded. It shines about twice as bright as its color, take a darker one |

Clear plastic (a card case, a see-through toy) is `Smooth` or `Gloss` with `t = 0.7`: it gets studs too.

**Colors come out brighter in the game than you write them.** Take them darker than on the photo:
steel 142 147 156 · light steel 172 177 185 · dark steel 104 109 120 · gold 222 158 52 · deep gold 196 128 24 · rose gold 206 128 98 · navy 14 34 92 · blue paint 20 92 196 · red paint 176 20 26 · black 20 21 26 · white 236 232 224.
Never pure black or pure white. Large light parts: stay below 240.

- **Studs need calm surfaces:** flat or gently bent. Zigzags and deep grooves look like a tire tread. If the real thing has fine ribs there (a lens ring, a knurl), leave them, they are too narrow for studs.
- **The same color looks lighter in `Flat` and `Glossy` than in the materials with studs** (the picture of the studs is about 7 % darker). Two panels of one color: take the plain one 7 to 10 % darker. Silver with studs also looks darker than you think, take it 10 to 20 % lighter.
- `Chrome` alone reads as light gray. A bright top, a thin dark line and a darker lower half look like metal, a black rubber line beside it helps too.
- **No black for a reflection on a steel edge:** it looks like a missing piece. Take dark steel.
- **Three tones per item** plus one accent. Shadow lines (thin dark gaps between panels, `out = 0.03`) make it look real.
- **Layers:** body, panel, trim, detail. Each layer lies 0.05 to 0.3 higher. Two faces in one plane flicker, also when they have the same color, because their studs run through each other. The lab reports it as DOUBLE.
- Everything touches something. Nothing sinks completely into another part (wasted) and no holes or gaps where the photo has none.
- Look at it from all sides: it will turn in the player's hand. The back needs its own details.
- No real logos, names, characters or copied artwork. Our own names and simple own symbols.

## 5. Movement
Slight and slow, fitting the real thing. One main movement and one or two small ones. **Never** bouncing all over.
- `s:limb(name, joint, idle)`, moves separated by `;`. Limbs can sit in limbs (hand on arm).
- `turn AXIS DEGREES TIME [WAVE] [PHASE]`, `slide AXIS UNITS TIME ...`, `spin AXIS TIME`, `tick AXIS STEPS TIME`, `glow LOW TIME`, `frame NUMBER COUNT TIME`.
- Waves: `sine` both ways, `up` one way and back, `pulse` one short move then rest, `hold` goes there and stays a while, `shake` quick wiggles then rest. PHASE 0 to 1.
- Good sizes: head turn 5 to 9 degrees in 5 to 8 s, breathing slide 0.15 to 0.25 units in 4 s, tail or ear 6 to 10 degrees with `pulse`, second hand one turn in 40 to 60 s.
- Clockwise for the viewer (axis z) = **negative** time.
- Leave a little overlap at the joint, so no gap opens at the largest swing. A `glow` or `frame` piece needs no joint: `s:limb("Lamps", nil, "glow 0.45 5 up")`.
- Moving parts stay few: under 30.

## 6. Real or fake: the four visible checks
Every item has exactly these four, the brief says what they are. Each stands for one mistake a fake can have:
`s:check("count", 6, 5)` · `s:check("color", REAL, FAKE)` · `s:check("label", "BOLTBOT", "BOLTB0T")` · `s:check("seams", 0, 6)` (for example degrees of a crooked seam).
- It gives back the first value for a real one, the second for a fake. Call it once per kind and keep the value.
- **A player must be able to see it** when the item fills the screen, but not from three steps away. Things to count are at least 0.5 units big, stand apart and have a clear contrast.
- The fake must not have holes or floating parts.

## 7. Lab, pictures, comparing
```lua
local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/ItemLab.luau", true)
return require(m)({ key = "robots", files = { "ItemsRobots" }, items = { "boltbot" }, x = 4000 })
```
- With the Studio tool `execute_luau`, `datamodel_type = "Edit"`. **Own key and own x**, at least 400 studs away from others. Your plot is emptied on every run.
- **Never put scripts into the game for a test** (ServerStorage, Workspace ...). Studio checks every new script in the background and loses about 700 MB of memory for each set, after 15 sets the PC is full. The lab keeps its scripts outside, in `shared.rofLabs["<key>"]`: `require(shared.rofLabs["robots"].Shapes)`.
- "point ... is at nan": a calculation gave no number (a power or root of a negative number, 0 / 0, `.Unit` of a zero vector). Such a shape would freeze Studio for everybody, so the lab stops before it.
- More options: `t = 3` shows the movement at second 3, `fake = "both"` puts the real one next to a fake with all four mistakes (each with its own shelf copy), `small = false` leaves out the shelf copy, `clear = true` takes everything away. `swap = { Bake = "Export/next/Bake" }` takes that file instead of the real one, to try a change of the kit without disturbing others.
- The report names size, parts, triangles, problems and camera places. Fix every PROBLEM, CLASH, FLOATING and DOUBLE, or know why it is right. **STUDS** says how much of what one can see carries studs and which plain parts are the largest ones: is every name in that list plain for a reason? **BAD** are studs that are pulled long or pressed together, up to 2 % is fine. **CUT** are studs that an edge cuts through: up to 15 % looks clean, shoes with their many crooked parts have 20 to 28 %.
- `check = false` leaves the measuring out (faster, for a second look at a picture). `far = true` also shows the far copy.
- Picture: `screen_capture` with `camera_position` and `look_at_position` from the report. It also saves the picture as a file and tells you the path. Words are often missing in the first picture after a build, take a second one. Thin white lines across a picture are an outline that Studio draws, not a fault of the model.
- **Holes and spots:** the tool looks at the item from all sides, square by square (a square is 0.04 units). A crack is a place where one can look right through between two pieces. A crumb is a tiny spot of another color, nearly as high as the surface around it. Real openings (handles, laces, the lilies of a crown) and small drawings are reported too, so look at each place before you change something. All 47 items take 40 seconds.
```lua
local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/ItemHoles.luau", true)
return require(m)(shared.rofLabs["robots"])({ "boltbot" })        -- your lab. (..., true) looks at the fake with all four mistakes
```
- **Moving pieces that sink into something:** a name tag that swings into a head, a buckle that dips into a paw. By eye one sees that only in the right second, so the tool carries every moving piece to every end of its movement and measures. `FREE` = at rest there is air between the two, in the movement one goes into the other: nearly always a mistake. `joint` = stuck into each other at rest as well (an arm in its shoulder), normal. Look at a picture before you change something, a lot of it happens where nobody can see it.
```lua
local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/ItemSink.luau", true)
return require(m)(shared.rofLabs["teddies"])({ "beanyprincess" }, false)        -- your lab. true looks at the fake with all four mistakes
```
- **Side by side** (photo left, model right), then look at it with the Read tool. Take the same view as the photo:
```bash
ffmpeg -y -v error -i "photo.jpg" -i "capture.jpg" -filter_complex "[0:v]scale=-2:720[a];[1:v]crop=iw*0.6:ih*0.9,scale=-2:720[b];[a][b]hstack" "side_by_side.jpg"
```
- Look close up too. Things to look for: two patterns of studs that run through each other, studs that are cut or stretched, flicker, gaps, parts poking through, words that do not fit or cannot be read, colors that glow or look gray.

## 8. Rules for working together
- Only change **your** family file and your own lab. `Kit`, `ItemKit`, `Shapes`, `ItemMotion`, `ItemLab` and the files of others stay as they are. A tool you miss goes into your own file, and you report it.
- Do not start play mode, do not save the place, do not touch the map, the materials or other plots, do not restart the file server.
- Many helpers share one Studio: keep runs short, build only the item you work on. If a call fails with a timeout, wait a little and try again.
- **"The requested studio_id is not connected":** the lead has reopened the place to free memory (every picture leaves about 15 MB behind in Studio). Nothing is lost, your file is on disk. Load `mcp__Roblox_Studio__list_roblox_studios` with ToolSearch, take the id of `Real or Fake.rbxl`, build your lab again and go on. If no Studio is listed, wait 30 seconds and look again.
- Use absolute paths. The folder names contain spaces.
- A finished item stays finished: after your last change, build it once more and look at it.

## 9. Finished when
1. A stranger would name the real thing from the front picture and from the shelf copy.
2. The five most important details of the brief are there and sit in the right place.
3. Proportions are within about 5 % of the photo.
4. Studs are clean and cover everything that may carry them, metal looks like metal, nothing glows by accident.
5. All sides look finished.
6. The report shows no problem, all four checks are visible, the fake looks right too.
7. Something moves, slowly, and it fits. On the shelf copy too.
