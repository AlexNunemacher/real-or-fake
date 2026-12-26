# How to build a map piece (for helpers)

Read first: `../../Style Guide.md`, then `Kit.luau` (the header explains the API), then `Shop.luau` (the quality bar). For small props look at the top of `Stall.luau`, for figures at `Folk.luau`.

## Files here
| File | What it is |
|---|---|
| `Kit` | Building blocks: boxes, text, letters, awnings, lamps, trees |
| `Layout` | Where everything stands, and the ways the visitors walk (`WALK`) |
| `Items<Family>` (12 files, three for the cars) | The 47 collectibles. How to build one: `HOW TO BUILD ITEMS.md` |
| `ItemKit`, `Shapes` | The builder for collectibles, and the curved shapes they are made of |
| `Studs` | Lays the studs on a collectible: it finds the faces of a shape and gives each one its own row of whole studs (one picture for all items) |
| `Bake`, `Thin`, `Hidden` | Melt a finished item into three copies: big (hand, stage, roofs), light (shelves) and one single piece for players who are far away. `Hidden` finds the triangles that nobody can ever see, `Thin` takes some away on the light copy. A full build also writes down what the copies are made of (`ServerStorage.Collectibles.Recipes`), so the running game can build them in a thousandth of a second |
| `Collection` | Loads all collectibles, puts them on shelves and stands, and fills `ServerStorage.Collectibles` with a finished copy of each |
| `Publish`, `ShapeIds` | Upload the curved shapes to Roblox, and the list of their numbers. See "Shapes" below |
| `ShopStall`, `Shop`, `ShopBoutique`, `ShopGallery` | The player shop, level 1 (Stall), 2 (Corner Shop), 3 (Boutique), 4 (Gallery). Same plot, same marker names, same ways for the customers. Shelf places: 4, 8, 12, 16. Show stands: 0, 2, 3, 4. Level 1 has no `BrowseSpot`, `PedestalSlot` or `DoorBack`. Level 2 stands on the map, the others wait in `ServerStorage.ShopLevels` |
| `ShopParts` | What the shops have in common from level 2 on: all places for people and cameras, the things on the counter, and the board with the drawing of the next level (the button BIGGER SHOP hangs on it) |
| `ShopProps` | One big thing in front of every shop: wind-up key, card boxes, duck tub, crown, shoe boxes, toy chest, camera, arcade |
| `Gardens` | The six little gardens between the shops |
| `Folk` | The eight shopkeepers |
| `Visitors` | Animals that stroll around, and the cardboard audience |
| `Arrows` | Purple floor arrows for the bell |
| `Boards` | Leaderboards, Guidebook, market map, Wanted board, the stand THROW STUFF! (`extras`) and the board NEXT 5 ITEMS (`tonight`) |
| `ShowThings` | What the game code brings along: roses, confetti and tomatoes to throw, the glowing OPEN sign and the golden name frames |
| `GameCode` | Puts the game code (`Studio/Game`) and the things it copies (figures, light items, `ShowThings`) into the place. `Install` calls it |
| `StyleShop` | The paint shop. Its first name was Style Shop, in the code it still has it |
| `Ground`, `Stage`, `Landmark`, `Stall`, `Arrival`, `FakeOfDay`, `Decor`, `Corners`, `Town`, `Nature`, `Moon` | The other pieces |
| `Light` | The three looks: Day, Bell, Night |
| `Build` | Puts the pieces into `Workspace.Map` |
| `Install` | Outer walls, scripts, streaming, light, camera-proof plates (`solids`), fewer shadows (`shadows`), then the flicker repair |
| `Check` | Finds flickering faces and cut studs, repairs flicker, finds holes in the outer walls and places where players get stuck, measures walking times |
| `Reload` | Loads all files from disk into Studio and rebuilds the pieces you name |
| `Film` | Films the collectibles while they move, in the running game, one family after the other, also before their shapes are uploaded. It also counts which moving pieces really move. The steps stand at the top of the file |

**Rebuild (lead only), with the Studio tool `execute_luau` (Edit):**
```lua
task.wait(2) -- the files on disk must be finished first
local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Builder/Reload.luau", true)
local r = require(m)({ "Stalls" })   -- nil instead of the list = rebuild everything
return r .. "\n" .. require(game.ServerStorage.MapBuilder.Install).run()
```
- Always run `Install` after rebuilding pieces: it repairs flicker and sets up things that move.
- **Everything (`nil`) takes about two minutes, too long for one call of the tool.** Put it into `task.spawn(function() ... shared.report = ... end)`, and read `shared.report` with a second call.
- Start the file server first: `Studio/Tools/serve.ps1`, port 8766. One is enough.
- Not in the command bar: Studio shows a paste warning there that only a person may confirm.

## Two copies of the place, keep them the same
| Copy | Rebuild |
|---|---|
| Local file `Studio/Real or Fake.rbxl` (it is in the GitHub repo) | As above, then `Ready.save()` (`Studio/Tools/Ready.luau`: takes out what tests and playtests have left, compares every script with the disk), then `save_place` |
| Roblox version (private game, Team Create) | The tool may not read `localhost` there, so everything goes over by copy and paste, see below. `save_place` at the end |

**The finished build into the Roblox version** (5 minutes, needs the mouse. The best way after a full build, because both copies are the same down to the last part):
1. Local place, built and saved: write down what `require(game.ServerStorage.MapBuilder.Check).same()` says. Select `workspace.Map` and, in `ServerStorage`, `ShopLevels`, `Collectibles` and `MapBuilder` (by script, with `Selection:Set`). Edit, Copy.
2. Close it, open the Roblox place in the same Studio. Make an empty folder in `ServerStorage` and select it. Edit, Paste Into.
3. Count what came: every folder must have as many things as in the local place. Only then delete the four old ones, move the new ones to their places and delete the empty folder.
4. `require(game.ServerStorage.MapBuilder.Install).run()`. It puts the market's scripts and the whole game code in place, out of `MapBuilder`. It also makes the stud pictures of special sizes, because they do not come along with a copy.
5. `Check.same()` again: every line must be the same as in the local place. Then `save_place`, and play one minute there.

**Changed scripts into the Roblox version** (the normal way, no copy and paste, no mouse):
1. `perl Studio/Tools/changes_for_roblox.pl <commit>` in the folder `Real or Fake`. The commit is the one whose scripts the Roblox version has now. It writes a small script with only the changed lines: `Studio/Export/changes_for_roblox.luau`.
2. Run its text in the Roblox version with `execute_luau`. Every script is checked: it is only changed when length and check number are the ones of the file on the disk. The game code (`Studio/Game`) goes the same way and is put in place at once.
3. More than about 40,000 letters? Then add a number: `perl Studio/Tools/changes_for_roblox.pl <commit> 30000` writes small packets instead, `Studio/Export/packets/01.luau`, `02.luau` and so on. Run the text of each one, in any order, several helpers can share the work. A packet with a typing mistake changes nothing and says so, then run it again. After the last one put everything in place, once:
```lua
local B = game.ServerStorage.MapBuilder:Clone()  -- a copy, because Studio remembers what it has loaded once
return require(B.Install).scripts(), require(B.GameCode).scripts()
```
   To try the packets first: run them in the local place on a clone of `MapBuilder`, as long as it still has the scripts of that commit.
4. The proof: run the text of `Studio/Tools/Proof.luau` in the Roblox version. Its answer is so long that the Studio tool writes it into a file. `perl Studio/Tools/proof.pl <that file>` compares every script there with the files on this PC.

**Only the scripts, but all of them** (about 3 minutes, needs the mouse. Quicker when nearly every script has changed):
1. Local place: `Reload` with `{}`. It loads every file into `ServerStorage.MapBuilder`, also the texts of the market's scripts (`MapBuilder.Scripts`) and of the whole game code (`MapBuilder.Code`). Select this one folder, Edit, Copy.
2. Close it, open the Roblox place. Make an empty folder in `ServerStorage` and select it. Edit, Paste Into Selected.
3. Delete the old `MapBuilder`, move the new one to its place, delete the empty folder. Only new copies count, Studio remembers old ones.

**When you build in both copies, build everything in one go** (`nil`, no names). Piece by piece, some parts end up hundredths of a stud apart, because the flicker repair then moves them in another order. After a full build both maps are exactly the same.

- Order: file on disk, local place, Roblox place, then GitHub: `git add -- <the files>`, `git commit`, `git -c credential.helper=manager push` in the folder `Real or Fake`.
- Without the file server, `Install` takes the game scripts from `MapBuilder.Scripts` and says so.
- Changing only looks? Never publish by accident: saving is enough while the game is private.
- The GitHub repo is public (the owner switched it on 2026-12-23). No private data in files, and commit with the no-reply address of GitHub.

## Shapes (the curved parts of the collectibles)
A curved shape is drawn by code. In the building mode of Studio you see it at once, but such a shape is not saved with the place and the running game does not show it. So every shape is uploaded to Roblox once and gets a number. The list is `ShapeIds.luau`, one line per shape: name, number, a check number of the drawing, size and middle. When a drawing changes, its check number changes too and the shape has to be uploaded again.

- **While building** (Edit) every shape is drawn and compared with its check number, so a changed drawing is noticed at once.
- **In the running game nothing is drawn.** `Shapes` takes number, size and middle from the list. So a changed drawing that is not uploaded yet still shows its old form there, and a new one is a plain block with a warning in the output.
- **The game itself is stricter:** when only one shape of an item is missing, also one that only a fake needs, it does not show this item at all (`Server/Models.luau`), because a plain block looks like a mistake. So upload all of them before you test or publish.

**After changing or adding collectibles:**
1. Local place: load the files (`Reload` with `{}`), copy `ServerStorage.MapBuilder` into the Roblox version (see "Scripts into the Roblox version"). Uploading only works there, a local file may not upload.
2. Roblox version, with `execute_luau`:
```lua
local Publish = require(game.ServerStorage.MapBuilder.Publish)
task.spawn(function() shared.up = Publish.all(1500) end)  -- draws one item after the other and uploads what is new. Too long for one call of the tool
return Publish.state()      -- how far it is, as often as you like. shared.up says at the end if it is finished. If not, start it again: it goes on where it stopped
return Publish.text(1)      -- the new ShapeIds file in pages of 90000 letters: 1, 2, ...
```
   The report says how many are left and what went wrong. The list is kept in the place all the time (`ShapeIdsNow`), so a broken connection costs nothing.
3. A page is so long that Claude's tool writes it straight into a file in its folder `tool-results`. Put the pages together into `Studio/Builder/ShapeIds.luau`. Every page starts and ends with a mark, so nothing gets lost.
4. Rebuild everything in both copies. The report must have the line "every curved shape is uploaded" (it stands just above "made now").
- **The first big upload** (2026-12-24): 2,253 shapes, the parts that only fakes have included. 2,236 of them went up in one go in 15 minutes, four at a time, without an error. Roblox showed no limit for this kind of upload. Only one Studio at a time, two are too much for the memory. All drawings at once are too much as well (2026-12-25: Studio took 1.5 GB more), so `Publish.all` forgets every drawing as soon as it is uploaded.
- **Only one item has changed a little** (2026-12-26, the third eye of the first robot)? Then nothing is built again: load the changed scripts into the Roblox version, there `local B = game.ServerStorage.MapBuilder:Clone(); shared.up = require(B.Publish).one("boltbot")` in a `task.spawn`, take the changed lines of `B.ShapeIds` into `Studio/Builder/ShapeIds.luau` on this PC (the local place reads it from there, and without that line the old form comes back) and into `MapBuilder.ShapeIds` of the Roblox version, and write its recipes new if their texts have changed: `require(B.Bake).write("boltbot", folder)`, then the texts in `ServerStorage.Collectibles.Recipes` with the same names get the new ones. Models that stand on the map keep their old form until the next full build.
- **Later changes are quick:** on the same day 146 new and changed shapes went up in 66 seconds. `Publish.all` finds them by itself. An old drawing stays in the account, it is only not used any more.
- **Only the copies for far away have changed** (`Bake.FAR`, the shapes `far.<item>`)? Then nothing has to be built again. Steps 1 to 3 as above, load the new list (`Reload` with `{}`), and swap them where they stand, in both copies of the place:
```lua
local Items = require(game.ServerStorage.MapBuilder.Collection)
for _, root in { workspace.Map, game.ServerStorage.ShopLevels, game.ServerStorage.Collectibles, game.ReplicatedStorage.GameAssets } do print(root.Name, Items.refar(root)) end
```
- **Only the name of a shape changes, not its drawing?** Then nothing is uploaded: change the name in `ShapeIds.luau`, keep the lines sorted, and do the same in the Roblox version by code. `changes_for_roblox.pl` leaves this file out. Compare length and check number of both at the end.
- **Not uploaded yet?** The collectibles look right while you build. After closing and opening the place their curved parts are plain blocks. Nothing is lost: build everything again (`nil`) and `Install`, that takes two minutes and needs no file server when you call `require(game.ServerStorage.MapBuilder.Build).run(nil)`.
- **Are the shapes on Roblox really the right ones?** Compared once for every one of them: load each one back with `AssetService:CreateEditableMeshAsync` and compare its number of triangles, area, middle and color with `Publish.collect()`. A shape comes back turned by 180 degrees and shrunk into a cube of size 1.
- To see them move in the running game before the upload: `Film.luau`. Uploaded ones: `F.show(what, color, true)`.

**For the game code (running game, server side):**
```lua
local mb = game.ServerStorage.MapBuilder
local Kit, Items, Shapes = require(mb.Kit), require(mb.Collection), require(mb.Shapes)
task.spawn(Shapes.warm)      -- once when the server starts: loads all shapes, takes about 15 seconds. Everything else can run meanwhile
-- a big model for the inspection table or the stage. What the fake gets wrong is chosen one by one: count, color, label, seams
Items.place(Kit.new("Table", parent, CFrame.new()), "boltbot", CFrame.new(0, 3, 0), 6, 7, 6, { full = true, fake = { label = true } })
-- a small copy for a shelf: the same without full
Items.place(Kit.new("Shelf", parent, CFrame.new()), "boltbot", CFrame.new(0, 3, 0), 3.4, 3.2, 2.9, { fake = { color = true } })
```
- After `warm` one big model takes about 0.01 seconds, a fake or a real one. Before it, the first of a kind waits for its shapes.
- **A copy for a shelf** takes about 0.002 seconds. A fake looks like the real one there, only a wrong color can be seen. For count, name and seams a player has to look at the big model.
- Finished real ones are there too, to clone: `ServerStorage.Collectibles.Shelf.Robots.Boltbot`, and the big ones in `Collectibles.Full`.
- **Test game code with a real `Script`,** not with the tool `execute_luau`. The tool has the rights of Studio and may do things that a game may not (for example read the pictures of a material: that stopped the whole builder in the running game, and the tool did not show it). In a running playtest, on the server side: make a `Script`, set its `Source`, put it into `ServerScriptService`, and let it write its result into an attribute of `workspace`. It is gone when the playtest stops.
- The uploads belong to the owner of the game and cost nothing.

## Scripts (`Studio/Scripts`)
| File | Lands in | Job |
|---|---|---|
| `Loading.client` | ReplicatedFirst | The first picture with the name of the game, until everything is loaded (at most 40 seconds) |
| `MarketLife.client` | StarterPlayerScripts | Light, clock, moon, arrows, water, pigeons, balloons, shops that build themselves |
| `MarketFolk.client` | StarterPlayerScripts | Shopkeepers, visitors, cardboard audience |
| `ShopCamera.client` | StarterPlayerScripts | Starts the game with the camera 16 studs away and brings it closer inside shops (rooms are listed in `Layout.ROOMS`) |
| `ItemIdle.client` | StarterPlayerScripts | Lets the collectibles move a little (watch hands, wheels, heads). Only those near the camera |
| `ItemMotion` | ReplicatedStorage | The movements themselves. What moves is written on the item (attribute `Idle`) |
| `MarketTools` | ReplicatedStorage | Small helpers for the client scripts |

## Figures that move
- A figure is one Model with its pivot between the feet, looking to the front.
- Limbs are child Models: `Body`, `Head`, `ArmL`, `ArmR`, `LegL`, `LegR`, `Tail`, `Spin`. Each has its pivot in the joint. Put every part you can see into a limb, because loose parts stay behind when the figure moves. A cardboard guest is different: it moves as one piece and has only the child Model `Paddle`.
- L and R are as seen by somebody who stands in front of the figure.
- Tag it `Folk` (shopkeeper), `Visitor` or `Cutout`, and `MarketFolk` moves it.
- Texts that change by themselves: tag `AuctionWord` (the word above the countdown), `AuctionCountdown`, `AuctionTime`, `AuctionTitle`, `AuctionLine`. `MarketLife` writes them. The game code writes on all other signs (`Client/World.luau`, the screens of the stage: `Client/Stage.luau`). A name plate of a Mythic (tag `MythicName`, attribute `Item`) says COMING SOON until its weekly drop.

## Your module
- One file in this folder, for example `Stage.luau`. It returns a table with a `build(parent, originCF, opts)` function. A new file is not loaded by itself: add its name to `FILES` in `Reload.luau` and in `Studio/Tools/Lab.luau`, and give it a line in `Build.ORDER` and `Build.PIECES` in `Build.luau`.
- Start with `local Kit = require(script.Parent.Kit)`.
- Local space: **x = right, y = up, z = towards the viewer. The front faces +Z.** y = 0 is the ground.
- Positions and sizes are whole numbers wherever a studded material shows. Only trims use 0.5.
- **No half studs:** `Kit` looks at every box. When a row of studs would end in the middle of a stud, the box gets the next stud size that fits, and may grow or shrink by up to 0.09 studs. Bricks, planks, tiles, roofs and leaves are not changed: give those whole sizes. `Check.studs` lists what is still cut.
- `b:box(cx, y0, cz, sx, sy, sz, ...)` uses the centre in x/z and the BOTTOM in y. With an odd size, a whole-number centre puts the edges on .5: that is fine for free-standing things.
- Never set physics by hand. `solid = false` for decoration, `solid = true` for things players bump into. Walk-through props are bad: give every prop one solid core.
- Two faces must never lie in exactly the same plane (they flicker). Offset one by at least 0.05.
- Use `b:sub("Name", cf)` to group parts, `b:marker(...)` for places the game code needs, `b:camera(name, from, to)` for camera places. A marker for an item gets the attribute `Scale`, but only as a hint: the game takes the size from `Config.ROOM`.
- **Room:** the owner wants an airy map. Streets and the gaps between shops are 26 wide, all distances are in `Layout`. The whole market grows from there.
- **Fill a wide place with a picture on the ground** (`Decor`: paint splashes, chalk games), not with things in the way. No ropes across a street: they hang in the players' cameras. About 15 studs before every shop door stay empty.
- **Letters:** `b:text(cf, w, h, str, {...})` picks its own sharpness. For a painted word give at least 1.1 studs of height, for a street sign 2 or more. Block letters: `b:letters`, but not with blocks under half a stud: Roblox stops drawing them from far away.
- Price tags: `Kit.priceTag(b, x, y0, z, w, h, size)`. The yellow sign SOON! for a thing that gets its job with an update: `Kit.soon(b, cf, k)`, k = 1 is 2.2 wide. Awnings: option `edge = "round"`, `"square"` or `"point"`. `tips` = round tips per stripe, `flap` = how far the cloth hangs down before the tips. Check that it does not cover the face of whoever stands behind it.
- **Big plates (over about 2 x 2.5 studs) become solid** in `Install`, because the camera only stops at solid parts. Put the attribute `Soft` on a part or model that must stay soft.
- **Backs count.** If players can walk behind it, it needs a finished back.
- Lines players look along stay free: spawn to stage, bid stands to host, screens and item.
- Things that move: put them in their own `b:sub(...)`, add a tag, and let `Studio/Scripts/MarketLife.client.luau` move them on every player's own device.

## Checks (after every bigger change)
```lua
local Check = require(game.ServerStorage.MapBuilder.Check)
print(Check.leaks())                            -- ways out of the market, traps, and the bare lane behind the shops. All must say 0
print(Check.levels())                           -- the same with the shops of level 1, 3 and 4 standing there. Flicker must say 0 here too
print(Check.views())                            -- does something hide the player from the normal camera? About 2 of 100 views is fine
print(Check.walkways())                         -- does anything stand in the visitors' way? Must say 0
print(Check.flicker(workspace.Map, 0.12, 25, true))  -- must say 0 after Install
for _, h in game.ServerStorage.ShopLevels:GetChildren() do print(h.Name, h:GetAttribute("Level"), Check.flicker(h, 0.12, 25, true)) end  -- must say 0 too
print(Check.studs(workspace.Map))               -- which big surfaces have no studs? Only glass, water, light, words and thin trims may be in this list
print(Check.count(workspace.Map))               -- parts and shadows per piece
print(Check.same())                             -- one number for every piece. Run it in both copies: equal lines mean equal maps
print(Check.ways())                             -- walking times. Only in a running playtest, on the server side
print(Check.fakes())                            -- builds every item with every mixture of mistakes, big and small, and compares them: does each mistake show where it should? Only in a running playtest, on the server side. 30 seconds
```
- **Path finder:** `AgentCanJump` must stay on (the default). Without it, it finds no way up to the stage, although real players walk up both stairs without jumping.
- **Light: look at it at graphics levels 21, 10, 4 and 1** in a running playtest: `settings().Rendering.QualityLevel = Enum.QualityLevel.Level04`. Weak phones add all lamps up, so white parts burn out there first. The values that hold: `Kit.LIGHT` 0.53, bloom threshold 1.5 by day, 1.6 at the bell, 2 at night. Set the level back to `Automatic` afterwards.
- **Check every place where a player stands with the player's own camera**: 16 studs behind the head, 3 studs above it (`Check.views()`). A wall, a shelf or a sign must not stand there. Where the room behind a player is short, add the place to `Layout.ROOMS`: there the camera comes closer.
- **A solid wall right behind the player is better than an open one with posts.** The camera stops at the wall and the view is free. Thin posts do not stop it, they stand in the picture (that is why two stalls have a closed side towards the street).
- **Never remove the invisible block over the shop roofs** (`Install.walls`, "Roofs"). Players could climb up and fall into the closed lane behind the shops.
- **The gaps beside the shops** are open gardens. At the back of each one stands a wall you can see and an invisible one. Both must stay, also when a shop of another level stands there.
- **Upright round things** (`b:cyl`) are always turned the same way, so their studs look raised. A round floor made in another way can look as if its studs were pressed in.

## Small helpers (`Studio/Tools`)
| File | What it does |
|---|---|
| `serve.ps1` | The little file server Studio reads the files from (port 8766). It stops when you open `http://localhost:8766/__stop` |
| `Lab.luau` | A second market far away from the real one, to try changes. See below |
| `ItemLab.luau` | Workbench for collectibles. See `HOW TO BUILD ITEMS.md` |
| `ShopLab.luau` | Workbench for the player shops: builds some of them side by side and checks places, ways, camera, shelves, studs and flicker |
| `ItemAudit.luau` | Measures how much of a collectible has studs, and finds pressed studs and two faces in one plane |
| `ItemSink.luau` | Finds moving pieces that sink into something. See `HOW TO BUILD ITEMS.md` |
| `lab.sh`, `lint.pl`, `GameLab.luau` | The test bench for the game code. See `Studio/Game/HOW THE GAME CODE WORKS.md`, section 3 |
| `ScreenLab.luau` | Shows a window of the game in Edit, with example data, also as big as on a phone |
| `ItemPhotos.luau` | Photo studio: every collectible in its own booth, same light, same view. Gives back the camera places |
| `ItemHoles.luau` | Looks at every collectible from ten sides for thin cracks and spots of a wrong color. See `HOW TO BUILD ITEMS.md`, section 7 |
| `item_sheets.sh` | Makes one picture sheet out of those photos, with name and level (needs ffmpeg). Result: `Art/Items` |
| `Ready.luau` | The local place in one step: `Ready.play()` before a playtest (newest files in, no sound, on request a simulated phone), `Ready.save()` before saving, `Ready.weak()` a weak phone, `Ready.slow()` a bad network. The last two stay in Studio until you switch them off, so read the head first. `Ready.play({ friends = 2 })` starts a server with two real players |
| `FriendLab.luau` | The hand for such a server: what each player sees, presses, sends in, calls and bids. It starts three more Studio programs and needs nearly all memory of this PC for a moment. How to: its first lines, and `Studio/Game/HOW THE GAME CODE WORKS.md`, section 3 |
| `changes_for_roblox.pl` | Writes only the changed lines of the scripts, for the Roblox version, on request in small packets. See "Two copies of the place" |
| `Proof.luau`, `proof.pl` | Compare all scripts of the Roblox version with the files on this PC, by length and check number |
| `photos.pl` | Looked for the reference photos. The photos stay on the PC |
| `MakeSpots.luau`, `merge_spots.pl` | Find the places of the mistakes on every collectible and put them into `Studio/Game/Shared/Spots.luau`. Needed after every change of a shape. See `HOW TO BUILD ITEMS.md` |
| `PagePictures.luau` | Builds the things and scenes for the pictures of the Roblox page. With a simulated screen of 1920 x 1080 Studio captures them in full size, how that goes stands in its first lines. Never save the place while one stands there |
| `page_stitch.py`, `page_words.ps1` | The first one puts a page picture together from single things, like stickers: rays behind, white lines, shadows (`icon_a`, `icon_b`, `icon_c`, `question`, `spot`, `stamp`, `shop`, `market`). The second one writes the big words in the letters of the game. How to: first lines of both files |
| `PlayLab.luau` | Eyes for a playtest through the tools: reads the screen as text, says where the hand of the lesson points (`P.help`), writes down what a player sees and when (`P.diary`), measures loudness, triangles and speed. `P.tour()` measures the seven places of `Map.md`, chapter 5 |
| `TypeTest.luau` | Finds the file on which the type checker of Studio never ends. Only for the day when Studio suddenly takes gigabytes. Never in the game itself, see its head |

## Try a change without touching the real map
```lua
local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/Lab.luau", true); print(require(m)())
```
- Builds a second market at (1400, 0, 900) from the files on disk, in about 80 seconds (most of it for the collectibles). `require(m)({ "Stalls" })` rebuilds one piece.
- A full test build (without a list) also replaces `ServerStorage.Collectibles`. **Never delete that folder:** the game builds its items from it. If you tried changed collectibles, build the real market again afterwards.
- `require(m)("remove")` takes it away. **Do that before you press play or save.**

## Try it in Studio
1. The local file server must be running on `http://localhost:8766/` (folder `Real or Fake`). The lead starts it, see Rebuild above. One is enough, so do not start another one.
2. Studio tools: load with ToolSearch `select:mcp__Roblox_Studio__execute_luau,mcp__Roblox_Studio__screen_capture`. Always pass the studio_id you were given and `datamodel_type = "Edit"`.
3. Build ONLY inside your own plot (you get a plot centre). Put everything in one Folder in Workspace named `Plot_<YourName>`. Clear that folder before each rebuild. Never touch anything else in the place.

```lua
local H = game:GetService("HttpService")
-- never put test scripts into the game (Workspace, ServerStorage ...): Studio checks each new script in the background and
-- loses about 700 MB of memory for every set. After 15 sets the PC is full. A folder without a parent works just as well
shared.rofLabs = shared.rofLabs or {}
local folder = shared.rofLabs["<YourName>"] or Instance.new("Folder")
folder.Name = "Lab_<YourName>"; shared.rofLabs["<YourName>"] = folder; folder:ClearAllChildren()
for _, n in { "Kit", "Layout", "Landmark", "ShopProps", "<YourModule>" } do -- everything your module needs
	local m = Instance.new("ModuleScript"); m.Name = n
	m.Source = H:GetAsync("http://localhost:8766/Studio/Builder/" .. n .. ".luau", true); m.Parent = folder
end
local Kit = require(folder.Kit)
local plot = workspace:FindFirstChild("Plot_<YourName>") or Instance.new("Folder")
plot.Name = "Plot_<YourName>"; plot.Parent = workspace; plot:ClearAllChildren()
local O = CFrame.new(PLOT_X, 0, PLOT_Z)
Kit.new("Ground", plot, O):box(0, -1, 0, 100, 1, 100, Kit.C.plaza, "Plaza")
local before = Kit.made
-- not for Ground, Decor, Corners, Town, Nature, Moon, Arrows, Visitors: their build takes no position, so they would
-- land on top of the real market. Use Lab.luau for them
require(folder.<YourModule>).build(plot, O, {})
return "parts: " .. (Kit.made - before)
```

4. Take screenshots with `screen_capture` (give every capture its own capture_id, pass camera_position and look_at_position). Look from: far away (90 studs), player height (camera 6-9 studs up, 15-25 studs away), close up, both sides, and from behind if players can see the back.
5. "did not complete within 15000 ms" means another helper is taking a picture. Try again. The first picture right after a rebuild can miss painted texts: take it again.
   In a running playtest a capture with a camera position jumps there for one frame, so signs can be empty or old. For a true picture hold the camera there and capture without a position:
   `_G.view = CFrame.lookAt(from, to); game:GetService("RunService"):BindToRenderStep("HoldView", Enum.RenderPriority.Last.Value, function() workspace.CurrentCamera.CFrame = _G.view end)`, wait 2 seconds, capture.
   **Sharp pictures for the notes** (1473 x 875 instead of 866 x 582), in building mode: `local s = game:GetService("StudioDeviceSimulatorService"); s:SetDeviceAsync("xbox"); s:SetResolutionAsync(1286, 764)`, afterwards `s:StopSimulationAsync()`. It also sets the graphics level to 12, so never measure the speed with it. Thin white lines come from Studio's hover box: `settings().Studio["Show Hover Over"] = false`, afterwards `true`.
6. Fix what looks wrong and repeat. At least three rounds. Be your own harshest critic.
7. Do not save the place, do not press play, do not change Lighting, MaterialService or other people's files. The lead does that.

## What a finished piece looks like
- Readable from 100 studs away, and rewarding from 10 studs away.
- Layers: base, body, trim, cap. Main colour, darker tone, one accent.
- No floating parts, no gaps, no flicker, no cut-off studs on big visible faces.
- Nothing you could copy from a real brand. Nothing that looks like a casino.
- Inside its part budget.
